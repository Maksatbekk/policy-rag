import re
import time
from rag import llm, safeguard
from rag.index import hybrid_search

TOP_K = 5
MIN_SCORE = 0.25  # set from the 76-question evaluation: lowest answerable top score is 0.292;
                  # most unanswerable questions score higher and are refused by the LLM check
REFUSAL = ("I couldn't find this in the NAU catalog, so I can't answer reliably. "
           "Please check with the Registrar's Office.")

SYSTEM = """You answer questions from graduate students at North American University (NAU) using ONLY the catalog passages provided.

Rules:
- Use only facts stated in the passages. Never use outside knowledge or guess.
- Many passages state both undergraduate and graduate rules. Answer with the GRADUATE rule. If the passages only contain an undergraduate rule, say so explicitly.
- After every factual sentence, cite the passage number(s) in square brackets, e.g. [2] or [1][3].
- If the passages answer only part of the question, answer that part and briefly say what the catalog passages do not specify.
- Reply with exactly NOT_FOUND only if no passage is relevant to the question at all.
- Dates and deadlines differ by session (full semester, Fall 1, Fall 2, etc.). If the passages give dates for more than one session, list each one with its session name. Never present one session's dates as the only dates.
- Every sentence that contains a date, number, or deadline must have a citation.
- Write plain text only: no markdown, no bold or headings. For lists, start each line with "- ".
- Be concise: 2-5 sentences, plain language."""


def format_passages(hits):
    return "\n\n".join(
        f"[{i}] (Section {h['section']}, p.{h['pages']})\n{h['text']}"
        for i, h in enumerate(hits, start=1)
    )


def refusal(reason, top_score, hits, extra=None):
    return {"answer": REFUSAL, "refused": True, "reason": reason,
            "top_score": top_score, "citations": [], "retrieved": hits, **(extra or {})}


def cite(text, context):
    used = sorted({int(n) for n in re.findall(r"\[(\d+)\]", text) if 1 <= int(n) <= len(context)})
    return [{"n": n, "section": context[n - 1]["section"], "pages": context[n - 1]["pages"],
             "chunk_id": context[n - 1]["chunk_id"]} for n in used]


def answer(question):
    hits = hybrid_search(question, k=TOP_K)
    top_score = max((h["score"] for h in hits), default=0.0)

    # Refusal layer 1: retrieval confidence too low -> don't call the LLM
    if top_score < MIN_SCORE:
        return refusal("low_retrieval_score", top_score, hits)

    # Safeguard 1: calendar questions get only the matching, session-labeled lines
    facts = safeguard.calendar_facts(question, hits)
    context = facts if facts else hits

    t0 = time.perf_counter()
    text = llm.generate(
        SYSTEM, f"Passages:\n\n{format_passages(context)}\n\nQuestion: {question}"
    ).strip()
    meta = {"model": llm.model_name(), "llm_seconds": round(time.perf_counter() - t0, 2),
            "calendar_mode": bool(facts), "safeguard": "passed", "problems": []}

    # Refusal layer 2: the LLM found nothing relevant (exact format, or in its own words)
    if text.startswith("NOT_FOUND") or safeguard.only_says_not_covered(text):
        # keep the model's own words so a refusal can be checked by hand
        return refusal("not_in_passages", top_score, hits, {**meta, "raw_answer": text})

    # Safeguard 2: every date must match the source it cites
    problems = safeguard.date_problems(question, text, context)
    if problems:
        meta.update(problems=problems)
        if facts:
            meta["safeguard"] = "fallback_to_catalog_lines"
            text = safeguard.fallback_answer(facts)
        else:
            meta["safeguard"] = "refused_unverified_date"
            return refusal("unverified_date", top_score, hits, {**meta, "raw_answer": text})

    return {"answer": text, "refused": False, "reason": None, "top_score": top_score,
            "citations": cite(text, context), "retrieved": hits, **meta}
