import pytest

from app.privacy import redact


@pytest.mark.parametrize("question", [
    "How many credits do graduate students need to be full-time?",
    "Can I get a refund after the 15th class day?",
    "What is the last day to drop a Fall 2 class with a W?",
    "Is CS 5300 required for the MS in Computer Science?",
    "What happens if my CGPA falls below 3.00?",
    "Can I take 12 credits in Summer 2027?",
    "What's due on December 4, 2026?",
    "Can I repeat a course with an ID grade?",
])
def test_ordinary_policy_questions_are_unchanged(question):
    assert redact(question) == (question, [])


@pytest.mark.parametrize("question, removed, kind", [
    ("My student ID is 20231234, can I drop a class?", "20231234", "student ID"),
    ("student number: A00123456 - am I on probation?", "A00123456", "student ID"),
    ("Email me at max.k@na.edu about graduation", "max.k@na.edu", "email"),
    ("Call 832-555-0147 if I need to withdraw", "832-555-0147", "phone"),
    ("My SSN is 123-45-6789, do I qualify for aid?", "123-45-6789", "SSN"),
    ("Account 98765432 was charged twice", "98765432", "number"),
])
def test_personal_information_is_removed(question, removed, kind):
    cleaned, found = redact(question)
    assert removed not in cleaned
    assert f"[{kind} removed]" in cleaned
    assert found == [kind]
