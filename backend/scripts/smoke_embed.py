from sentence_transformers import SentenceTransformer, util
from rag.config import EMBEDDING_MODEL

model = SentenceTransformer(EMBEDDING_MODEL)

query = "How many credits do I need to graduate?"
passages = [
    "Master's students must complete a minimum of 30 semester credit hours.",
    "Students on academic probation must meet with their advisor.",
    "The library is open until midnight during finals week.",
]

q_emb = model.encode(query)
p_embs = model.encode(passages)
scores = util.cos_sim(q_emb, p_embs)[0]

for passage, score in sorted(zip(passages, scores), key=lambda x: -x[1]):
    print(f"{score:.3f}  {passage}")
