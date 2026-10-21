import json
import statistics
import sys
from rag.config import PROCESSED_DIR
from rag.chunk import build_chunks, MAX_WORDS
from rag.academic_calendar import build_calendar_chunks

pages = [json.loads(l) for l in open(PROCESSED_DIR / "pages.jsonl", encoding="utf-8")]
blocks = [json.loads(l) for l in open(PROCESSED_DIR / "blocks.jsonl", encoding="utf-8")]

policy_chunks = build_chunks(blocks)
cal_chunks = build_calendar_chunks(pages, blocks)
chunks = policy_chunks + cal_chunks

with open(PROCESSED_DIR / "chunks.jsonl", "w", encoding="utf-8") as f:
    for c in chunks:
        f.write(json.dumps(c, ensure_ascii=False) + "\n")

words = [c["words"] for c in chunks]
print(f"{len(policy_chunks)} policy chunks + {len(cal_chunks)} calendar chunks")
print(f"words per chunk: avg {statistics.mean(words):.0f}, min {min(words)}, max {max(words)}")
print(f"chunks over {MAX_WORDS} words: {sum(w > MAX_WORDS for w in words)}")

arg = " ".join(sys.argv[1:])
if arg == "calendar":
    for c in cal_chunks:
        print(f"{c['chunk_id']}  {c['words']:>3}w  {c['section']}")
elif arg:
    for c in chunks:
        if arg.lower() in c["text"].lower():
            print(f"\n===== {c['chunk_id']} | printed p.{c['pages']} =====")
            print(c["embed_text"])
            break
    else:
        print(f"No chunk contains '{arg}'")
