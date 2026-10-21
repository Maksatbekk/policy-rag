import sys
from rag.index import search

query = " ".join(sys.argv[1:]) or "How many credits do graduate students need to be full-time?"
print(f"Q: {query}")
for h in search(query):
    print(f"\n{h['score']:.3f}  {h['section']}  (p.{h['pages']})  [{h['chunk_id']}]")
    print("   " + h["text"][:200].replace("\n", " ") + "...")
