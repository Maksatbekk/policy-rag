import re
import anthropic
from rag.config import ANTHROPIC_API_KEY, LLM_MODEL
from rag.index import hybrid_search

TOP_K = 5
MIN_SCORE = 0.35  # placeholder: will be tuned on the evaluation set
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

_client = anthropic.Anthropic(api_key=ANTHROPIC_API_KEY)


def format_passages(hits):
    return "\n\n".join(
        f"[{i}] (Section {h['section']}, p.{h['pages']})\n{h['text']}"
        for i, h in enumerate(hits, start=1)
    )


def refusal(reason, top_score, hits):
    return {"answer": REFUSAL, "refused": True, "reason": reason,
            "top_score": top_score, "citations": [], "retrieved": hits}


def answer(question):
    hits = hybrid_search(question, k=TOP_K)
    top_score = max((h["score"] for h in hits), default=0.0)

    # Refusal layer 1: retrieval confidence too low -> don't call the LLM
    if top_score < MIN_SCORE:
        return refusal("low_retrieval_score", top_score, hits)

    msg = _client.messages.create(
        model=LLM_MODEL,
        max_tokens=500,
        system=SYSTEM,
        messages=[{"role": "user",
                   "content": f"Passages:\n\n{format_passages(hits)}\n\nQuestion: {question}"}],
    )
    text = msg.content[0].text.strip()

    # Refusal layer 2: the LLM found nothing relevant in the passages
    if text.startswith("NOT_FOUND"):
        return refusal("not_in_passages", top_score, hits)

    used = sorted({int(n) for n in re.findall(r"\[(\d+)\]", text) if 1 <= int(n) <= len(hits)})
    citations = [{"n": n, "section": hits[n - 1]["section"], "pages": hits[n - 1]["pages"],
                  "chunk_id": hits[n - 1]["chunk_id"]} for n in used]
    return {"answer": text, "refused": False, "reason": None,
            "top_score": top_score, "citations": citations, "retrieved": hits}
