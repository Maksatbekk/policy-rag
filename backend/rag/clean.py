import re

END_PUNCT = (".", ":", ";", "?", "!", "\u201d", '"')
BULLET_RE = re.compile(r"^(\u2022|\u25cf|-|\*|\d+\)|[a-z]\))\s+")
# TOC line: "5.1.4. Course Registration ........ 60"
TOC_RE = re.compile(r"^(\d+(?:\.\d+)*)\.?\s+(.+?)\s*\.{4,}\s*(\d+)$")
# Leading "5.1.4." or lowercase roman numeral "iv" before a heading
LEAD_RE = re.compile(r"^(?:\d+(?:\.\d+)*\.?|[ivx]+\.?)\s+")


def norm(s):
    """Normalize a heading for comparison: drop numbering, case, punctuation."""
    s = LEAD_RE.sub("", s.strip())
    s = re.sub(r"[^a-z0-9 ]", " ", s.lower())
    return " ".join(s.split())


def parse_toc(pages):
    """Read the catalog's table of contents into (number, title, printed page) entries."""
    entries = []
    for p in pages:
        for line in p["text"].splitlines():
            m = TOC_RE.match(line.strip())
            if m:
                num, title, page = m.groups()
                entries.append({"num": num, "page": int(page), "key": norm(title)})
    return entries


def find_section(line, printed_page, toc):
    """Return a section label if this line is a TOC heading near its expected page."""
    if "...." in line or len(line) > 100:
        return None
    key = norm(line)
    if not key:
        return None
    for e in toc:
        if e["key"] == key and (printed_page is None or abs(e["page"] - printed_page) <= 2):
            return f"{e['num']} {LEAD_RE.sub('', line.strip())}"
    return None


def clean_page(text, toc):
    """Turn one page of raw PDF text into section / heading / paragraph blocks."""
    lines = [l.strip() for l in text.splitlines()]
    lines = [l for l in lines if l]

    printed_page = None
    if lines and lines[0].isdigit():
        printed_page = int(lines.pop(0))
    elif lines and lines[-1].isdigit():
        printed_page = int(lines.pop())

    blocks, buf = [], []

    def flush():
        if buf:
            blocks.append({"type": "para", "text": " ".join(buf)})
            buf.clear()

    for line in lines:
        label = find_section(line, printed_page, toc)
        if label:
            flush()
            blocks.append({"type": "section", "text": label})
        elif not buf and len(line) < 70 and line[0].isupper() and not line.endswith(END_PUNCT):
            blocks.append({"type": "heading", "text": line})
        else:
            if BULLET_RE.match(line):
                flush()
            if buf and buf[-1].endswith("-"):
                buf[-1] = buf[-1] + line
            else:
                buf.append(line)
            if line.endswith(END_PUNCT):
                flush()
    flush()
    return printed_page, blocks
