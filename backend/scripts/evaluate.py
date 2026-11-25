"""Run the evaluation set through the full pipeline and report the metrics.

    python -m scripts.evaluate                       # model from .env
    LLM_PROVIDER=ollama OLLAMA_MODEL=qwen2.5:14b python -m scripts.evaluate
"""
import json
import re
import sys
from datetime import date

from rag import llm
from rag.config import PROCESSED_DIR, REPO_ROOT
from rag.evaluation import gold_groups, load_items, score, summarize
from rag.generate import answer

dataset = REPO_ROOT / "eval" / (sys.argv[1] if len(sys.argv) > 1 else "pilot.jsonl")
items = load_items(dataset)
chunks = load_items(PROCESSED_DIR / "chunks.jsonl")
groups = {it["id"]: gold_groups(it, chunks) for it in items}  # fails early if the dataset is wrong

unverified = [it["id"] for it in items if not it.get("verified")]
if unverified:
    print(f"NOTE: {len(unverified)} questions are not marked as verified against the catalog yet.")

rows = []
for it in items:
    row = score(it, answer(it["question"]), groups[it["id"]])
    rows.append(row)
    extra = f"  recall@5={row['recall_at_k']:.2f}" if "recall_at_k" in row else ""
    print(f"{row['id']}  {row['outcome']:<16}{extra}")

summary = {"model": llm.model_name(), "dataset": dataset.name, "date": str(date.today()), **summarize(rows)}
print("\n===== SUMMARY =====")
for k, v in summary.items():
    print(f"{k:<26}{v}")

problems = [r for r in rows if r["outcome"] in ("incorrect", "false_refusal", "missed_refusal")]
if problems:
    print("\n===== TO REVIEW BY HAND =====")
    for r in problems:
        print(f"\n{r['id']} [{r['outcome']}] {r['question']}")
        print(f"  expected: {r['expected']}")
        print(f"  answer:   {r['answer'][:300]}")
        if r["refused"]:
            print(f"  reason:   {r['reason']}  top_score={r['top_score']:.3f}  problems={r['problems']}")
            if r.get("raw_answer"):
                print(f"  raw:      {r['raw_answer'][:300]}")
        if r.get("missing_facts") or r.get("forbidden_facts"):
            print(f"  missing: {r.get('missing_facts')}  forbidden: {r.get('forbidden_facts')}")

out = REPO_ROOT / "docs" / f"eval-{dataset.stem}-{re.sub(r'[^a-z0-9.]+', '-', llm.model_name().lower())}.json"
out.parent.mkdir(exist_ok=True)
out.write_text(json.dumps({"summary": summary, "rows": rows}, indent=2, ensure_ascii=False), encoding="utf-8")
print(f"\nSaved {out}")
