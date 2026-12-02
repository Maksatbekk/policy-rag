"""Removes personal information from a question before it is searched, sent to the LLM or saved.

Policy questions never need it: the catalog rule is the same for every student. The patterns
are deliberately narrow so ordinary questions ("9 credit hours", "the 15th class day",
"CS 5300", "December 4") pass through unchanged.
"""
import re

# Order matters: the specific patterns run before the general "long number" one.
_PATTERNS = [
    ("[email removed]", re.compile(r"\b[\w.+-]+@[\w-]+(?:\.[\w-]+)+\b")),
    ("[SSN removed]", re.compile(r"\b\d{3}-\d{2}-\d{4}\b")),
    ("[phone removed]", re.compile(r"(?<!\w)(?:\+?1[\s.-]?)?\(?\d{3}\)?[\s.-]\d{3}[\s.-]\d{4}\b")),
    # "student ID 20231234", "my ID is 1234567", "student number: A00123456"
    ("[student ID removed]", re.compile(
        r"\b(?:student\s*(?:id|number|no\.?|#)|\bid)\s*(?:is|:|#|=)?\s*[A-Za-z]?\d{4,}\b",
        re.IGNORECASE)),
    # any other run of 7+ digits (IDs, card or account numbers); no policy needs one
    ("[number removed]", re.compile(r"\b\d{7,}\b")),
]


def redact(text):
    """Returns (cleaned text, list of what was removed, e.g. ["email"])."""
    found = []
    for label, pattern in _PATTERNS:
        text, n = pattern.subn(label, text)
        if n:
            found.append(label[1:-9])   # "[email removed]" -> "email"
    return text, found
