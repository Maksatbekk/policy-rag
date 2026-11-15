import sys
from rag.generate import answer

question = " ".join(sys.argv[1:]) or "How many credits do graduate students need to be full-time?"
r = answer(question)

print(f"\nQ: {question}")
print("\nRetrieved:")
for i, h in enumerate(r["retrieved"], start=1):
    print(f"  [{i}] {h['score']:.3f}  {h['section']}  (p.{h['pages']})")
print(f"\nA: {r['answer']}")
if r["refused"]:
    print(f"\n(refused: {r['reason']}, top score {r['top_score']:.3f})")
else:
    print("\nSources:")
    for c in r["citations"]:
        print(f"  [{c['n']}] NAU Catalog \u00a7{c['section']}, p.{c['pages']}")
if "model" in r:
    print(f"\n(model: {r['model']}, LLM time: {r['llm_seconds']}s)")
if r.get("calendar_mode"):
    print("(calendar question: the model saw only the matching calendar lines)")
if r.get("problems"):
    print(f"(safeguard: {r['safeguard']} -> {r['problems']})")
