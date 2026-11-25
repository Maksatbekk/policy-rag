"""Code-level checks around the LLM, so answer safety does not depend on which model writes it.

1. Focused calendar context: for deadline questions, the model gets only the matching
   calendar lines, each labeled with its session, instead of whole calendar chunks.
2. Date verification: every date in the answer must appear in the source it cites, with the
   right session and the right "with / without a W" wording. Otherwise the answer is replaced.
3. Refusal detection: an answer that only says the catalog does not cover the topic is
   treated as a refusal, even if the model did not reply NOT_FOUND.
"""
import re

CALENDAR_PREFIX = "1 Graduate Academic Calendar"
MAX_FACTS = 12

MONTHS = {"jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6,
          "jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12}
DATE_RE = re.compile(
    r"\b(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|"
    r"sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\.?\s+(\d{1,2})\b", re.I)
SESSION_RE = re.compile(r"\b(fall|spring|summer)\s+(\d|i{1,3}|iv|vi?)\b|\bfull[- ]semester\b", re.I)
WITH_W_RE = re.compile(r"\bwith an?\s*[\"“”']?w\b", re.I)
NOT_COVERED_RE = re.compile(
    r"\b(do(?:es)?\s+not|don't|doesn't)\s+(specify|mention|contain|include|provide|address|cover|state)\b"
    r"|\bno\s+(information|mention|details?)\b"
    r"|\bnot\s+(mentioned|specified|covered|stated|addressed)\b", re.I)
DATE_QUESTION_RE = re.compile(
    r"\b(when|deadlines?|dates?|last day|first day|due|what day|until|how long until)\b", re.I)
STOPWORDS = {"the", "a", "an", "of", "to", "in", "for", "and", "or", "is", "are", "do", "does",
             "i", "my", "me", "can", "what", "how", "if", "be", "on", "with", "at", "by", "it",
             "this", "that", "many", "much", "need", "will", "should", "there", "when", "which"}


def tokens(text):
    return {t for t in re.findall(r"[a-z0-9]+", text.lower()) if t not in STOPWORDS}


def find_dates(text):
    return [(MONTHS[m.group(1)[:3].lower()], int(m.group(2))) for m in DATE_RE.finditer(text)]


def units(text):
    """Split an answer into lines and sentences; each unit is checked with its own citations."""
    out = []
    for line in text.splitlines():
        out += [u for u in re.split(r"(?<=[.!?])\s+(?=[A-Z])", line) if u.strip()]
    return out


def norm(text):
    return text.lower().replace("-", " ")


def names_session(name, section):
    """True if the section title names this session ("fall 2" must not match "Fall 2026")."""
    return re.search(r"\b" + re.escape(norm(name)) + r"\b", norm(section)) is not None


def session_label(section):
    """'1 Graduate Academic Calendar — Fall 2026 (...) — Fall 1 session (...)' -> 'Fall 2026 — Fall 1 session'"""
    parts = section.split(" — ")[1:]
    return " — ".join(re.sub(r"\s*\(.*?\)", "", p).strip() for p in parts)


# ---------- 1. focused calendar context ----------

def calendar_facts(question, hits):
    """Return the calendar lines that match the question, or None if this is not a calendar question."""
    # Only questions that ask for a date go to calendar mode. Without this, "What happens if I miss
    # a payment plan installment?" matched the installment due dates, and the policy text that
    # answers it (the $100 late fee) was thrown away.
    if not DATE_QUESTION_RE.search(question):
        return None
    cal_hits = [h for h in hits if h["section"].startswith(CALENDAR_PREFIX)]
    if len(cal_hits) < 3:
        return None
    q = tokens(question)
    scored = []
    for h in cal_hits:
        for line in h["text"].split("\n"):
            scored.append((len(q & tokens(line)), line, h))
    best = max((s for s, _, _ in scored), default=0)
    if best < 3:  # fewer than three question words on any line: let the normal pipeline answer
        return None
    facts = [{**h, "text": line} for s, line, h in scored if s == best]

    # "with a W" and "without a W" deadlines sit on neighbouring lines: keep only the one asked for
    ql = question.lower()
    if "without" in ql:
        facts = [f for f in facts if "without" in f["text"].lower()] or facts
    elif WITH_W_RE.search(ql):
        facts = [f for f in facts if "without" not in f["text"].lower()] or facts
    # if the question names a term ("this fall"), keep only that term
    terms = [t for t in ("fall", "spring", "summer", "winter") if t in tokens(question)]
    if terms:
        facts = [f for f in facts if any(t in norm(session_label(f["section"])) for t in terms)] or facts
    # if the question names a session (e.g. "Fall 1"), keep only that session
    m = SESSION_RE.search(question)
    if m:
        facts = [f for f in facts if names_session(m.group(0), f["section"])] or facts
    return facts[:MAX_FACTS]


def fallback_answer(facts):
    lines = ["Here are the matching entries from the NAU graduate academic calendar:"]
    for i, f in enumerate(facts, start=1):
        lines.append(f"- {session_label(f['section'])}: {f['text']} [{i}]")
    return "\n".join(lines)


# ---------- 2. date verification ----------

def date_problems(question, answer, context):
    """List the reasons the answer's dates cannot be trusted (empty list = verified)."""
    problems = []
    ql = question.lower()
    q_without_w = "without" in ql
    q_with_w = bool(WITH_W_RE.search(ql)) and not q_without_w

    for unit in units(answer):
        dates = find_dates(unit)
        if not dates:
            continue
        cited = [int(n) for n in re.findall(r"\[(\d+)\]", unit) if 1 <= int(n) <= len(context)]
        if not cited:
            # A session's date range quoted as its name ("Spring 2 session (March 17 - May 7)")
            # comes from a section title and is not a deadline; any other uncited date is a problem.
            title_dates = {t for c in context for t in find_dates(c["section"])}
            if not all(d in title_dates for d in dates):
                problems.append(f"uncited date: {unit.strip()[:80]}")
            continue
        sources = [context[n - 1] for n in cited]

        allowed = set()
        for s in sources:
            allowed |= set(find_dates(s["text"])) | set(find_dates(s["section"]))
        for d in dates:
            if d not in allowed:
                problems.append(f"date {d[0]}/{d[1]} is not in the cited source")

        # a session named in the sentence must be the session of a cited source
        for m in SESSION_RE.finditer(unit):
            if not any(names_session(m.group(0), s["section"]) for s in sources):
                problems.append(f"session '{m.group(0)}' does not match the cited source")

        # "with a W" vs "without a W": checked on the exact source line that carries each date
        unit_l = unit.lower()
        wants_without = "without" in unit_l or q_without_w
        wants_with = (bool(WITH_W_RE.search(unit)) and "without" not in unit_l) or q_with_w
        if wants_with or wants_without:
            title_dates = {t for s in sources for t in find_dates(s["section"])}
            for d in dates:
                if d in title_dates:
                    continue  # a session's start/end date quoted from its title
                lines = [l.lower() for s in sources for l in s["text"].split("\n") if d in find_dates(l)]
                if not lines:
                    continue  # only appears in a section title (a session range), or reported above
                if wants_without and not any("without" in l for l in lines):
                    problems.append(f"date {d[0]}/{d[1]} is not a 'without a W' deadline in the cited source")
                elif wants_with and not wants_without and not any(
                        WITH_W_RE.search(l) and "without" not in l for l in lines):
                    problems.append(f"date {d[0]}/{d[1]} is not a 'with a W' deadline in the cited source")
    return problems


# ---------- 3. refusal detection ----------

def only_says_not_covered(answer):
    us = [u for u in units(answer) if u.strip()]
    return bool(us) and all(NOT_COVERED_RE.search(u) for u in us)
