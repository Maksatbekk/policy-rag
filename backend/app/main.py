from contextlib import asynccontextmanager

import logging

from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from app import auth
from rag.generate import answer
from rag.index import get_bm25, get_model


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Load the embedding model and keyword index once at startup,
    # so the first user request isn't slow
    get_model()
    get_bm25()
    auth.init_db()   # creates the accounts database on first start
    yield


app = FastAPI(title="NAU Graduate Policy Assistant API", lifespan=lifespan)

# Only needed if you test with Flutter web; mobile apps don't use CORS
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
app.include_router(auth.router)
log = logging.getLogger("uvicorn.error")


class AskRequest(BaseModel):
    question: str = Field(min_length=3, max_length=500)


class Citation(BaseModel):
    n: int
    section: str
    pages: str
    chunk_id: str


class AskResponse(BaseModel):
    answer: str
    refused: bool
    reason: str | None
    top_score: float
    citations: list[Citation]


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/ask", response_model=AskResponse)
def ask(req: AskRequest, user=Depends(auth.optional_user)):
    question = req.question.strip()
    try:
        result = AskResponse(**answer(question)).model_dump()
    except Exception as e:
        raise HTTPException(status_code=502, detail="Answer generation failed") from e
    # Guests get the same answer; logged-in users also get it saved to their history.
    # A failed save is logged but never costs the user their answer.
    if user:
        try:
            auth.save_history(user["id"], question, result)
        except Exception:
            log.exception("Could not save history")
    return result
