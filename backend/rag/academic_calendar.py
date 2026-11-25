import re

CALENDAR_SECTION = "1 ACADEMIC CALENDAR"
MAX_WORDS = 150
MONTHS = "January|February|March|April|May|June|July|August|September|October|November|December"

CAL_RE = re.compile(r"Academic Calendar\s*[\u2013-]\s*(UNDERGRADUATE|GRADUATE)")
TERM_RE = re.compile(r"^(FALL|SPRING|SUMMER\s+[IVX]+)\s+(\d{4})\s*(.*)$")
WINTER_RE = re.compile(r"^Winter Mini Session\s*(.*)$")
SESSION_RE = re.compile(rf"^(Fall|Spring|Summer)\s+(\d)\s+((?:{MONTHS}).*)$")
WEEKS_RE = re.compile(r"^(?:\d+(?:st|nd|rd|th)\s+)?\d+\s+Week Session$")
EVENT_RE = re.compile(rf"^(?:{MONTHS})\b")
RANGE_ONLY_RE = re.compile(rf"^(?:{MONTHS})\s+\d{{1,2}}\s*[\u2013-]\s*(?:{MONTHS})\s+\d{{1,2}}$")


def parse_calendar(pages, pdf_pages):
    """Read calendar pages line by line, grouping events by calendar / term / session."""
    groups, cur = [], None
    cal = term = session = None

    for p in pages:
        if p["page"] not in pdf_pages:
            continue
        lines = [l.strip() for l in p["text"].splitlines() if l.strip()]
        printed = int(lines[0]) if lines and lines[0].isdigit() else None

        for line in lines:
            if line.isdigit():
                continue

            m = CAL_RE.search(line)
            if m:
                cal, term, session, cur = m.group(1).title(), None, None, None
                line = line[m.end():].strip()
                if not line:
                    continue

            tm, wm, sm = TERM_RE.match(line), WINTER_RE.match(line), SESSION_RE.match(line)
            if tm:
                words = tm.group(1).split()  # keep roman numerals uppercase: "Summer IV"
                name = " ".join([words[0].title()] + words[1:]) + f" {tm.group(2)}"
                dates = tm.group(3).strip()
                term, session, cur = name + (f" ({dates})" if dates else ""), None, None
                continue
            if wm:
                dates = wm.group(1).strip()
                term = "Winter Mini Session" + (f" ({dates})" if dates else "")
                session, cur = None, None
                continue
            if sm:
                session = f"{sm.group(1)} {sm.group(2)} session ({sm.group(3).strip()})"
                cur = None
                continue
            if WEEKS_RE.match(line):
                if term:
                    term = f"{term}, {line}"
                cur = None
                continue
            if cal is None:
                continue

            if cur is None:
                cur = {"cal": cal, "term": term, "session": session, "events": [], "pages": []}
                groups.append(cur)
            if printed and printed not in cur["pages"]:
                cur["pages"].append(printed)
            if EVENT_RE.match(line) or not cur["events"]:
                cur["events"].append(line)
            else:
                cur["events"][-1] += " " + line  # wrapped continuation line

    return [g for g in groups if g["events"]]


def label(g, terms_with_sessions):
    parts = [f"{g['cal']} Academic Calendar", g["term"] or ""]
    if g["session"]:
        parts.append(g["session"])
    elif (g["cal"], g["term"]) in terms_with_sessions:
        parts.append("full-semester courses")
    return " \u2014 ".join(p for p in parts if p)


def build_calendar_chunks(pages, blocks, include=("Graduate",)):
    pdf_pages = {b["pdf_page"] for b in blocks if b["section"] == CALENDAR_SECTION}
    groups = parse_calendar(pages, pdf_pages)
    terms_with_sessions = {(g["cal"], g["term"]) for g in groups if g["session"]}
    doc_id = pages[0]["doc_id"]

    chunks = []
    for g in groups:
        if g["cal"] not in include:
            continue
        lab = label(g, terms_with_sessions)
        part = []
        for ev in g["events"] + [None]:  # None = end marker
            if ev is None or (part and len(" ".join(part + [ev]).split()) > MAX_WORDS):
                # Skip a term header whose only line is its date range ("May 17 - June 25"): it has no
                # events, but its "2027" title pulled it into the top 5 and pushed real chunks out.
                if part and not (len(part) == 1 and RANGE_ONLY_RE.match(part[0])):
                    text = "\n".join(part)
                    chunks.append({"doc_id": doc_id, "section": f"1 {lab}", "pages": g["pages"],
                                   "pdf_page": None, "words": len(text.split()),
                                   "text": text, "embed_text": f"{lab}\n{text}"})
                part = []
            if ev is not None:
                part.append(ev)

    for i, c in enumerate(chunks):
        c["chunk_id"] = f"{doc_id}-cal-{i:03d}"
    return chunks
