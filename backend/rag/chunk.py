import re

# all-MiniLM-L6-v2 reads at most 256 tokens; ~180 words + header stays under that
MAX_WORDS = 180

# Out of scope for a graduate-policy assistant
# 7.2 Gen Ed, 7.3 Undergrad programs (1.3.x = typo in the catalog TOC),
# 8 Educator certification, 9 Course descriptions, 11 Trustees/admin, 12 Faculty
EXCLUDE = ["1", "1.3", "7.2", "7.3", "8", "9", "11", "12"]


def excluded(section):
    num = section.split()[0]
    return any(num == p or num.startswith(p + ".") for p in EXCLUDE)


def split_sentences(text):
    return re.split(r"(?<=[.!?])\s+(?=[A-Z0-9\u201c\"(])", text)


def pieces(text):
    """Return the paragraph as-is, or split at sentence boundaries if too long."""
    if len(text.split()) <= MAX_WORDS:
        return [text]
    out, cur = [], []
    for s in split_sentences(text):
        if cur and len(" ".join(cur + [s]).split()) > MAX_WORDS:
            out.append(" ".join(cur))
            cur = []
        cur.append(s)
    if cur:
        out.append(" ".join(cur))
    return out


def build_chunks(blocks):
    chunks, cur = [], None
    for b in blocks:
        if b["section"] is None or excluded(b["section"]):
            continue
        for text in hard_split(pieces(b["text"])):
            n = len(text.split())
            if cur is None or cur["section"] != b["section"] or cur["words"] + n > MAX_WORDS:
                if cur:
                    chunks.append(cur)
                cur = {"doc_id": b["doc_id"], "section": b["section"], "pages": [],
                       "pdf_page": b["pdf_page"], "parts": [], "words": 0, "last_heading": None}
            # Keep sub-headings inline so the context travels with the text
            if b["heading"] and b["heading"] != cur["last_heading"]:
                cur["parts"].append(f"[{b['heading']}]")
                cur["last_heading"] = b["heading"]
            if b["printed_page"] and b["printed_page"] not in cur["pages"]:
                cur["pages"].append(b["printed_page"])
            cur["parts"].append(text)
            cur["words"] += n
    if cur:
        chunks.append(cur)

    for i, c in enumerate(chunks):
        c["chunk_id"] = f"{c['doc_id']}-{i:04d}"
        c["text"] = "\n".join(c.pop("parts"))
        c["embed_text"] = f"{c['section']}\n{c['text']}"
        del c["last_heading"]
    return chunks


def hard_split(parts):
    """Last resort: split any piece still over MAX_WORDS into fixed-size word windows."""
    out = []
    for p in parts:
        w = p.split()
        out.extend(" ".join(w[i:i + MAX_WORDS]) for i in range(0, len(w), MAX_WORDS))
    return out
