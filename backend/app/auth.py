"""Optional accounts: register, log in, and keep chat history on the server.

Guests use /ask exactly as before. A logged-in user sends `Authorization: Bearer <token>`;
their questions and answers are then saved and can be listed with GET /history.

Storage is one SQLite file (users, sessions, history). Passwords are hashed with bcrypt.
Session tokens are random; only their SHA-256 hash is stored, so a copy of the database
cannot be used to log in.
"""
import hashlib
import json
import os
import re
import secrets
import sqlite3
import time
from contextlib import closing
from datetime import datetime, timezone
from pathlib import Path

import bcrypt
from fastapi import APIRouter, Depends, Header, HTTPException
from pydantic import BaseModel, Field

from rag.config import REPO_ROOT

DB_PATH = Path(os.getenv("APP_DB_PATH", REPO_ROOT / "userdata" / "app.db"))
SESSION_SECONDS = 30 * 24 * 3600
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")

SCHEMA = """
CREATE TABLE IF NOT EXISTS users (
    id            INTEGER PRIMARY KEY,
    email         TEXT NOT NULL UNIQUE COLLATE NOCASE,
    name          TEXT,
    password_hash TEXT NOT NULL,
    created_at    REAL NOT NULL
);
CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at REAL NOT NULL
);
CREATE TABLE IF NOT EXISTS history (
    id        INTEGER PRIMARY KEY,
    user_id   INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    question  TEXT NOT NULL,
    response  TEXT NOT NULL,          -- the /ask response as JSON
    asked_at  REAL NOT NULL
);
CREATE INDEX IF NOT EXISTS history_by_user ON history(user_id, asked_at);
"""

# Used to spend the same bcrypt time when an email is unknown, so response time
# does not reveal which emails have accounts
_DUMMY_HASH = bcrypt.hashpw(b"not-a-real-password", bcrypt.gensalt()).decode()


def db():
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    con = sqlite3.connect(DB_PATH)
    con.row_factory = sqlite3.Row
    con.execute("PRAGMA foreign_keys = ON")
    return con


def init_db():
    with closing(db()) as con:
        con.executescript(SCHEMA)
        con.commit()


def _token_hash(token):
    return hashlib.sha256(token.encode()).hexdigest()


def _iso(ts):
    return datetime.fromtimestamp(ts, tz=timezone.utc).isoformat()


def _user_json(row):
    return {"id": row["id"], "email": row["email"], "name": row["name"]}


def _new_session(con, user_id):
    token = secrets.token_urlsafe(32)
    con.execute("INSERT INTO sessions VALUES (?, ?, ?)",
                (_token_hash(token), user_id, time.time() + SESSION_SECONDS))
    return token


# ---------- request / response models ----------

class RegisterRequest(BaseModel):
    email: str = Field(max_length=254)
    password: str = Field(min_length=8, max_length=72)
    name: str | None = Field(default=None, max_length=60)


class LoginRequest(BaseModel):
    email: str = Field(max_length=254)
    password: str = Field(max_length=72)


class User(BaseModel):
    id: int
    email: str
    name: str | None


class AuthResponse(BaseModel):
    token: str
    user: User


# ---------- who is calling ----------

def optional_user(authorization: str | None = Header(default=None)):
    """The logged-in user, or None for guests and invalid/expired tokens."""
    if not authorization or not authorization.lower().startswith("bearer "):
        return None
    token = authorization[7:].strip()
    with closing(db()) as con:
        row = con.execute(
            "SELECT u.* FROM sessions s JOIN users u ON u.id = s.user_id "
            "WHERE s.token_hash = ? AND s.expires_at > ?",
            (_token_hash(token), time.time())).fetchone()
    return _user_json(row) if row else None


def required_user(user=Depends(optional_user)):
    if user is None:
        raise HTTPException(status_code=401, detail="Please log in")
    return user


# ---------- history (also used by /ask) ----------

def save_history(user_id, question, response):
    with closing(db()) as con:
        con.execute("INSERT INTO history (user_id, question, response, asked_at) VALUES (?, ?, ?, ?)",
                    (user_id, question, json.dumps(response, ensure_ascii=False), time.time()))
        con.commit()


# ---------- routes ----------

router = APIRouter()


@router.post("/auth/register", response_model=AuthResponse, status_code=201)
def register(req: RegisterRequest):
    email = req.email.strip().lower()
    if not EMAIL_RE.match(email):
        raise HTTPException(status_code=422, detail="Enter a valid email address")
    if len(req.password.encode()) > 72:
        raise HTTPException(status_code=422, detail="Password is too long")
    name = (req.name or "").strip() or None
    pw_hash = bcrypt.hashpw(req.password.encode(), bcrypt.gensalt()).decode()
    with closing(db()) as con:
        try:
            cur = con.execute("INSERT INTO users (email, name, password_hash, created_at) VALUES (?, ?, ?, ?)",
                              (email, name, pw_hash, time.time()))
        except sqlite3.IntegrityError:
            raise HTTPException(status_code=409, detail="An account with this email already exists")
        token = _new_session(con, cur.lastrowid)
        con.commit()
    return {"token": token, "user": {"id": cur.lastrowid, "email": email, "name": name}}


@router.post("/auth/login", response_model=AuthResponse)
def login(req: LoginRequest):
    with closing(db()) as con:
        row = con.execute("SELECT * FROM users WHERE email = ?", (req.email.strip().lower(),)).fetchone()
        stored = row["password_hash"] if row else _DUMMY_HASH
        ok = bcrypt.checkpw(req.password.encode()[:72], stored.encode())
        if not (row and ok):
            raise HTTPException(status_code=401, detail="Wrong email or password")
        con.execute("DELETE FROM sessions WHERE user_id = ? AND expires_at <= ?", (row["id"], time.time()))
        token = _new_session(con, row["id"])
        con.commit()
    return {"token": token, "user": _user_json(row)}


@router.post("/auth/logout", status_code=204)
def logout(authorization: str = Header(), user=Depends(required_user)):
    with closing(db()) as con:
        con.execute("DELETE FROM sessions WHERE token_hash = ?", (_token_hash(authorization[7:].strip()),))
        con.commit()


@router.get("/auth/me", response_model=User)
def me(user=Depends(required_user)):
    return user


@router.get("/history")
def list_history(limit: int = 100, user=Depends(required_user)):
    limit = max(1, min(limit, 500))
    with closing(db()) as con:
        rows = con.execute("SELECT id, question, response, asked_at FROM history WHERE user_id = ? "
                           "ORDER BY asked_at DESC LIMIT ?", (user["id"], limit)).fetchall()
    return [{"id": r["id"], "question": r["question"], "response": json.loads(r["response"]),
             "asked_at": _iso(r["asked_at"])} for r in rows]


@router.delete("/history", status_code=204)
def clear_history(user=Depends(required_user)):
    with closing(db()) as con:
        con.execute("DELETE FROM history WHERE user_id = ?", (user["id"],))
        con.commit()


@router.delete("/history/{entry_id}", status_code=204)
def delete_entry(entry_id: int, user=Depends(required_user)):
    with closing(db()) as con:
        cur = con.execute("DELETE FROM history WHERE id = ? AND user_id = ?", (entry_id, user["id"]))
        con.commit()
    if cur.rowcount == 0:
        raise HTTPException(status_code=404, detail="Not found")
