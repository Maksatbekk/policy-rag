import json
import sys
from rag.config import PROCESSED_DIR
from rag.ingest import load_manifest, extract_pages

PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
out_path = PROCESSED_DIR / "pages.jsonl"

all_pages = []
for doc in load_manifest():
    pages = extract_pages(doc)
    all_pages.extend(pages)
    empty = sum(1 for p in pages if len(p["text"].strip()) < 50)
    print(f"{doc['doc_id']}: {len(pages)} pages, {empty} nearly empty")

with open(out_path, "w", encoding="utf-8") as f:
    for p in all_pages:
        f.write(json.dumps(p, ensure_ascii=False) + "\n")
print(f"Wrote {out_path}")

# Optional argument: a page number to print, or a phrase to search for
if len(sys.argv) > 1:
    arg = " ".join(sys.argv[1:])
    if arg.isdigit():
        print(f"\n===== page {arg} =====\n")
        print(all_pages[int(arg) - 1]["text"])
    else:
        hits = [p["page"] for p in all_pages if arg.lower() in p["text"].lower()]
        print(f"\n'{arg}' appears on pages: {hits}")
