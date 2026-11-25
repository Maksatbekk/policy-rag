"""Scoring for the evaluation set. Pure functions: no model or index is loaded here."""
import json
import re
import statistics

K = 5


def squash(text):
    return " ".join(text.split())


def load_items(path):
    return [json.loads(l) for l in open(path, encoding="utf-8") if l.strip()]


def gold_groups(item, chunks):
    """Each gold group is a set of chunk ids; finding any one of them counts as finding the group.
    A multi-session question has one group per session."""
    groups = []
    for group in item["gold"]:
        ids = {c["chunk_id"] for c in chunks for alt in group
               if alt.get("section", "") in c["section"] and squash(alt["text"]) in squash(c["text"])}
        if not ids:
            raise ValueError(f"{item['id']}: gold evidence not found in chunks.jsonl: {group}")
        groups.append(ids)
    return groups


def score(item, result, groups):
    """Score one pipeline result against one dataset item."""
    row = {"id": item["id"], "type": item["type"], "question": item["question"],
           "expected": item["expected"], "answer": result["answer"], "refused": result["refused"],
           "reason": result.get("reason"), "llm_seconds": result.get("llm_seconds"),
           "safeguard": result.get("safeguard"), "problems": result.get("problems", []),
           "raw_answer": result.get("raw_answer"), "top_score": result.get("top_score"),
           "retrieved": [h["chunk_id"] for h in result["retrieved"]]}

    if item["type"] == "unanswerable":
        row["outcome"] = "correct_refusal" if result["refused"] else "missed_refusal"
        return row

    retrieved = row["retrieved"][:K]
    relevant = set().union(*groups)
    row["recall_at_k"] = sum(1 for g in groups if g & set(retrieved)) / len(groups)
    row["precision_at_k"] = sum(1 for cid in retrieved if cid in relevant) / K
    ranks = [i for i, cid in enumerate(retrieved, start=1) if cid in relevant]
    row["reciprocal_rank"] = 1 / ranks[0] if ranks else 0.0

    if result["refused"]:
        row["outcome"] = "false_refusal"
        return row

    text = result["answer"]
    missing = [p for p in item["must_include"] if not re.search(p, text, flags=re.I)]
    forbidden = [p for p in item.get("must_not_include", []) if re.search(p, text, flags=re.I)]
    row["missing_facts"], row["forbidden_facts"] = missing, forbidden
    row["outcome"] = "correct" if not missing and not forbidden else "incorrect"
    cited = {c["chunk_id"] for c in result["citations"]}
    row["cites_gold"] = bool(cited & relevant)
    return row


def summarize(rows):
    ans = [r for r in rows if r["type"] == "answerable"]
    una = [r for r in rows if r["type"] == "unanswerable"]
    answered = [r for r in ans if not r["refused"]]
    count = lambda rs, o: sum(1 for r in rs if r["outcome"] == o)
    mean = lambda xs: round(statistics.mean(xs), 3) if xs else None
    right_decisions = len(answered) + count(una, "correct_refusal")
    return {
        "questions": len(rows), "answerable": len(ans), "unanswerable": len(una),
        "recall_at_5": mean([r["recall_at_k"] for r in ans]),
        "precision_at_5": mean([r["precision_at_k"] for r in ans]),
        "mrr": mean([r["reciprocal_rank"] for r in ans]),
        "correct": count(ans, "correct"), "incorrect": count(ans, "incorrect"),
        "false_refusals": count(ans, "false_refusal"),
        "answer_correctness": mean([r["outcome"] == "correct" for r in ans]),
        "citation_accuracy": mean([r["cites_gold"] for r in answered]),
        "correct_refusals": count(una, "correct_refusal"), "missed_refusals": count(una, "missed_refusal"),
        "refusal_accuracy": round(right_decisions / len(rows), 3) if rows else None,
        "safeguard_interventions": sum(1 for r in rows if r.get("problems")),
        "mean_llm_seconds": mean([r["llm_seconds"] for r in rows if r.get("llm_seconds")]),
    }
