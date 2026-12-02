import time

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app import auth


@pytest.fixture
def client(tmp_path, monkeypatch):
    monkeypatch.setattr(auth, "DB_PATH", tmp_path / "test.db")
    auth.init_db()
    app = FastAPI()
    app.include_router(auth.router)
    return TestClient(app)


def register(client, email="max@example.com", password="correct-horse", name="Max"):
    return client.post("/auth/register", json={"email": email, "password": password, "name": name})


def bearer(token):
    return {"Authorization": f"Bearer {token}"}


def test_register_returns_token_that_works(client):
    r = register(client)
    assert r.status_code == 201
    me = client.get("/auth/me", headers=bearer(r.json()["token"]))
    assert me.status_code == 200 and me.json()["email"] == "max@example.com"


def test_duplicate_email_is_rejected_case_insensitively(client):
    register(client)
    assert register(client, email="MAX@example.com").status_code == 409


def test_short_password_and_bad_email_are_rejected(client):
    assert register(client, password="short").status_code == 422
    assert register(client, email="not-an-email").status_code == 422


def test_login_with_wrong_password_or_unknown_email_gives_same_error(client):
    register(client)
    wrong = client.post("/auth/login", json={"email": "max@example.com", "password": "wrong-password"})
    unknown = client.post("/auth/login", json={"email": "nobody@example.com", "password": "correct-horse"})
    assert wrong.status_code == unknown.status_code == 401
    assert wrong.json() == unknown.json()


def test_login_then_logout_invalidates_token(client):
    register(client)
    token = client.post("/auth/login", json={"email": "max@example.com", "password": "correct-horse"}).json()["token"]
    assert client.post("/auth/logout", headers=bearer(token)).status_code == 204
    assert client.get("/auth/me", headers=bearer(token)).status_code == 401


def test_password_is_not_stored_in_plain_text(client):
    register(client)
    with auth.db() as con:
        stored = con.execute("SELECT password_hash FROM users").fetchone()[0]
    assert "correct-horse" not in stored and stored.startswith("$2")


def test_expired_session_is_rejected(client, monkeypatch):
    token = register(client).json()["token"]
    monkeypatch.setattr(time, "time", lambda: 10 ** 12)   # far in the future
    assert client.get("/auth/me", headers=bearer(token)).status_code == 401


def test_history_is_private_to_each_user(client):
    alice = register(client, email="alice@example.com").json()
    bob = register(client, email="bob@example.com").json()
    auth.save_history(alice["user"]["id"], "Q from Alice", {"answer": "A", "refused": False})
    assert len(client.get("/history", headers=bearer(alice["token"])).json()) == 1
    assert client.get("/history", headers=bearer(bob["token"])).json() == []


def test_history_list_and_delete(client):
    me = register(client).json()
    uid, h = me["user"]["id"], bearer(me["token"])
    auth.save_history(uid, "first", {"answer": "1", "refused": False})
    auth.save_history(uid, "second", {"answer": "2", "refused": False})
    items = client.get("/history", headers=h).json()
    assert [i["question"] for i in items] == ["second", "first"]      # newest first
    assert items[0]["response"]["answer"] == "2"
    assert client.delete(f"/history/{items[0]['id']}", headers=h).status_code == 204
    assert len(client.get("/history", headers=h).json()) == 1
    assert client.delete("/history", headers=h).status_code == 204
    assert client.get("/history", headers=h).json() == []


def test_history_requires_login(client):
    assert client.get("/history").status_code == 401
    assert client.get("/history", headers=bearer("made-up-token")).status_code == 401
