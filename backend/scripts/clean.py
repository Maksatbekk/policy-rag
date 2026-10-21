import json
import sys
from rag.config import PROCESSED_DIR
from rag.clean import clean_page, parse_toc, TOC_RE

pages = [json.loads(l) for l in open(PROCESSED_DIR / "pages.jsonl", encoding="utf-8")]
toc = parse_toc(pages)
print(f"{len(toc)} table-of-contents entries found")


def is_toc_page(p):
    return sum(1 for l in p["text"].splitlines() if TOC_RE.match(l.strip())) >= 5


out, orphans, cur = [], [], {}
section, heading, pending = None, None, None


def emit(text, head):
    out.append({**cur, "section": section, "heading": head, "text": text})


def flush_orphans():
    # Consecutive heading-like lines with no paragraph = likely table rows: keep them
    if orphans:
        emit("; ".join(orphans), heading)
        orphans.clear()


for p in pages:
    if is_toc_page(p):
        continue
    printed_page, blocks = clean_page(p["text"], toc)
    cur = {"doc_id": p["doc_id"], "pdf_page": p["page"], "printed_page": printed_page}
    for b in blocks:
        if b["type"] == "section":
            if pending:
                orphans.append(pending)
                pending = None
            flush_orphans()
            section, heading = b["text"], None
        elif b["type"] == "heading":
            if pending:
                orphans.append(pending)
            pending = b["text"]
        else:
            flush_orphans()
            if pending:
                heading, pending = pending, None
            emit(b["text"], heading)
if pending:
    orphans.append(pending)
flush_orphans()

with open(PROCESSED_DIR / "blocks.jsonl", "w", encoding="utf-8") as f:
    for b in out:
        f.write(json.dumps(b, ensure_ascii=False) + "\n")
print(f"{len(out)} blocks written to blocks.jsonl")

arg = sys.argv[1] if len(sys.argv) > 1 else None
if arg == "sections":
    seen = []
    for b in out:
        if b["section"] and b["section"] not in seen:
            seen.append(b["section"])
            print(f"p.{b['printed_page']}  {b['section']}")
elif arg and arg.isdigit():
    for b in out:
        if b["pdf_page"] == int(arg):
            print(f"\n[{b['section']} > {b['heading']} | printed p.{b['printed_page']}]")
            print(b["text"])
