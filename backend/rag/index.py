import json
import chromadb
from sentence_transformers import SentenceTransformer
from rag.config import PROCESSED_DIR, EMBEDDING_MODEL

COLLECTION = "nau_policies"
CHROMA_DIR = str(PROCESSED_DIR / "chroma")
_model = None


def get_model():
    """Load the embedding model once and reuse it (loading takes a few seconds)."""
    global _model
    if _model is None:
        _model = SentenceTransformer(EMBEDDING_MODEL)
    return _model


def build_index():
    chunks = [json.loads(l) for l in open(PROCESSED_DIR / "chunks.jsonl", encoding="utf-8")]
    client = chromadb.PersistentClient(path=CHROMA_DIR)
    try:
        client.delete_collection(COLLECTION)  # rebuild from scratch every time
    except Exception:
        pass
    col = client.create_collection(COLLECTION, metadata={"hnsw:space": "cosine"})

    embeddings = get_model().encode(
        [c["embed_text"] for c in chunks], normalize_embeddings=True, show_progress_bar=True
    )
    col.add(
        ids=[c["chunk_id"] for c in chunks],
        embeddings=embeddings.tolist(),
        documents=[c["text"] for c in chunks],
        metadatas=[{"doc_id": c["doc_id"], "section": c["section"],
                    "pages": ", ".join(map(str, c["pages"]))} for c in chunks],
    )
    return len(chunks)


def search(query, k=5):
    col = chromadb.PersistentClient(path=CHROMA_DIR).get_collection(COLLECTION)
    q = get_model().encode([query], normalize_embeddings=True).tolist()
    res = col.query(query_embeddings=q, n_results=k)
    hits = []
    for i in range(len(res["ids"][0])):
        meta = res["metadatas"][0][i]
        hits.append({
            "chunk_id": res["ids"][0][i],
            "score": 1 - res["distances"][0][i],  # cosine distance -> similarity
            "section": meta["section"],
            "pages": meta["pages"],
            "text": res["documents"][0][i],
        })
    return hits


# ---------- Hybrid search: dense (embeddings) + sparse (BM25 keywords) ----------
import re
import snowballstemmer
from rank_bm25 import BM25Okapi

# Stemming maps word forms to one root ("auditing", "audited" -> "audit") so a question
# and the catalog match even when they use different forms of the same word.
_stemmer = snowballstemmer.stemmer("english")

STOPWORDS = {"the", "a", "an", "of", "to", "in", "for", "and", "or", "is", "are", "do", "does",
             "i", "my", "me", "can", "what", "how", "if", "be", "on", "with", "at", "by", "it",
             "this", "that", "many", "much", "need", "will", "should", "there"}
_bm25, _chunks = None, None


def tokenize(text):
    tokens = re.findall(r"[a-z0-9]+(?:\.[0-9]+)?", text.lower())
    tokens = [re.sub(r"\.0+$", "", t) for t in tokens]  # "3.00" and "3.0" -> "3"
    # Numbers ("3", "5.1") are kept as-is; only words are stemmed
    return [t if re.search(r"\d", t) else _stemmer.stemWord(t)
            for t in tokens if t not in STOPWORDS]


def get_bm25():
    global _bm25, _chunks
    if _bm25 is None:
        _chunks = [json.loads(l) for l in open(PROCESSED_DIR / "chunks.jsonl", encoding="utf-8")]
        _bm25 = BM25Okapi([tokenize(c["embed_text"]) for c in _chunks])
    return _bm25, _chunks


def hybrid_search(query, k=5, rrf_k=60):
    bm25, chunks = get_bm25()
    dense = search(query, k=len(chunks))  # rank ALL chunks by embedding similarity
    keyword_scores = bm25.get_scores(tokenize(query))
    keyword_rank = sorted(range(len(chunks)), key=lambda i: -keyword_scores[i])

    fused = {}
    for rank, h in enumerate(dense):
        fused[h["chunk_id"]] = fused.get(h["chunk_id"], 0) + 1 / (rrf_k + rank + 1)
    for rank, i in enumerate(keyword_rank):
        cid = chunks[i]["chunk_id"]
        fused[cid] = fused.get(cid, 0) + 1 / (rrf_k + rank + 1)

    by_id = {h["chunk_id"]: h for h in dense}
    top_ids = sorted(fused, key=lambda cid: -fused[cid])[:k]
    return [by_id[cid] for cid in top_ids]
