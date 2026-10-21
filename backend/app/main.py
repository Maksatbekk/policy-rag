from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from rag.generate import answer
from rag.index import get_bm25, get_model


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Load the embedding model and keyword index once at startup,
    # so the first user request isn't slow
    get_model()
    get_bm25()
    yield


app = FastAPI(title="NAU Graduate Policy Assistant API", lifespan=lifespan)

# Only needed if you test with Flutter web; mobile apps don't use CORS
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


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
def ask(req: AskRequest):
    try:
        return answer(req.question.strip())
    except Exception as e:
        raise HTTPException(status_code=502, detail="Answer generation failed") from e
