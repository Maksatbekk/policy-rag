"""Safeguard tests built from the real answers the three models gave on Nov 10, 2026."""
from rag import safeguard as sg

CAL = "1 Graduate Academic Calendar — Fall 2026 (August 19 - December 4) — "
FALL1 = {"section": CAL + "Fall 1 session (August 19 - October 9)", "pages": "11", "chunk_id": "c1",
         "text": 'September 4 Last day to drop a course or withdraw without a "W"\n'
                 "September 7 Labor Day Holiday\n"
                 "September 18 Last day to drop a course or withdraw with a “W”"}
FALL2 = {"section": CAL + "Fall 2 session (October 14- December 4)", "pages": "11, 12", "chunk_id": "c2",
         "text": 'October 23 Last day to drop a course or withdraw without a "W"\n'
                 'November 6 Last day to drop a course or withdraw with a "W"'}
FULL = {"section": CAL + "full-semester courses", "pages": "10", "chunk_id": "c3",
        "text": 'September 4 Last day to drop a course or withdraw without a "W"\n'
                "October 23 Last day to drop a course or withdraw with a “W”"}
HITS = [FALL1, FALL2, FULL]
Q = "What is the last day to drop a class with a W this fall?"


def test_focused_context_keeps_only_the_asked_deadline():
    facts = sg.calendar_facts(Q, HITS)
    assert [f["text"][:12] for f in facts] == ["September 18", "November 6 L", "October 23 L"]


def test_non_calendar_question_is_left_alone():
    assert sg.calendar_facts("How many credits do I need to be full-time?", HITS) is None


def test_qwen_7b_holiday_date_is_caught():
    answer = 'The last day to drop a class with a "W" this fall is September 7 for both the Fall 1 and Fall 2 sessions [1][2].'
    assert sg.date_problems(Q, answer, HITS)


def test_qwen_14b_with_without_mixup_is_caught():
    answer = ('The last day to drop a course or withdraw with a "W" for the Fall 2026 semester is '
              "October 23 for Fall 2 session and September 18 for Fall 1 session [2][1].")
    assert sg.date_problems(Q, answer, HITS)


def test_correct_answer_passes():
    answer = ("It depends on your session:\n"
              "- Fall 1 session (August 19 - October 9): September 18 [1]\n"
              "- Fall 2 session (October 14 - December 4): November 6 [2]\n"
              "- Full-semester courses: October 23 [3]")
    assert sg.date_problems(Q, answer, HITS) == []


def test_uncited_date_is_caught():
    assert sg.date_problems(Q, "The deadline is September 18.", HITS)


def test_wrong_session_is_caught():
    assert sg.date_problems(Q, "For Fall 2 the deadline is September 18 [1].", HITS)


def test_not_covered_answer_counts_as_refusal():
    assert sg.only_says_not_covered(
        "The catalog passages do not specify any discount on parking permits for graduate students. [5]")
    assert not sg.only_says_not_covered(
        "Graduate students need 9 credit hours [5]. The passages do not specify the summer load.")


INSTALLMENTS = [{**FULL, "chunk_id": f"i{n}", "text": f"{m} {n} installment is due for payment plan enrolled students"}
                for n, m in [("Second", "September 17"), ("Third", "October 15"), ("Fourth", "November 16")]]


def test_policy_question_about_installments_skips_calendar_mode():
    # Found on the Nov 24 draft set (d05): the late-fee policy was dropped for installment dates
    assert sg.calendar_facts("What happens if I miss a payment plan installment?", INSTALLMENTS) is None


def test_date_question_about_installments_uses_calendar_mode():
    assert sg.calendar_facts("When is the third installment due for the payment plan?", INSTALLMENTS)


SPRING = "1 Graduate Academic Calendar — Spring 2027 (January 13- May 7) — "
SPRING_HITS = [
    {"section": SPRING + "full-semester courses", "pages": "12", "chunk_id": "s1",
     "text": "March 8 - March 12 Spring Break\nMarch 26 Last day to drop a course or withdraw with a “W”"},
    {"section": SPRING + "Spring 2 session (March 17 - May 7)", "pages": "14", "chunk_id": "s2",
     "text": "March 17 First day of classes"},
]


def test_uncited_session_range_from_title_is_allowed():
    # Real Haiku answer on the Nov 24 draft set (d46), refused before this fix
    answer = ("Spring break for Spring 2027 (full-semester courses) is March 8 - March 12 [1]. The catalog "
              "passages do not specify whether spring break dates differ for the Spring 2 session (March 17 - May 7).")
    assert sg.date_problems("When is spring break in 2027?", answer, SPRING_HITS) == []


def test_uncited_deadline_is_still_caught():
    answer = "Spring break is March 8 - March 12 [1]. The last day to drop with a W is March 26."
    assert sg.date_problems("When is spring break in 2027?", answer, SPRING_HITS)
