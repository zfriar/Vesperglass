"""Tests for the pull request title and body check (specs/008-quality.md QA-7)."""
from hypothesis import given, strategies as st

import check_pr

GOOD_BODY = "## What it adds\nA thing.\n\n## Evidence\n- `make ci` green\n\n## Checklist\n- [x] done\n"


def test_good_titles_pass():
    for title in ["perf(hub): share one key light per cluster of candles",
                  "docs: explain the slice rule",
                  "feat(warden)!: plan patrols from belief"]:
        assert check_pr.title_problems(title) == [], title


def test_bad_titles_fail():
    for title in ["Update stuff", "feat(hub) missing colon here", "feature(hub): not a type here",
                  "fix(hub): typo", "fix(Hub): capital scope here", "docs:  leading space here",
                  "docs(site): " + "word " * 30]:
        assert check_pr.title_problems(title), title


def test_body_needs_filled_evidence():
    assert check_pr.body_problems(GOOD_BODY) == []
    assert check_pr.body_problems("Just a description.")
    assert check_pr.body_problems("## Evidence\n<!-- Tests, captures, measurements. -->\n\n## Checklist\n- [ ] x\n")
    assert check_pr.body_problems("## Evidence\n\n## Checklist\n- [x] ok\n")


def test_dependabot_is_held_to_the_title_only():
    title = "ci(deps): bump the actions group with 2 updates"
    assert check_pr.problems(title, "Bumps actions/checkout.", "dependabot[bot]") == []
    assert check_pr.problems(title, "Bumps actions/checkout.", "someone")
    # The title rule still binds bots: their title becomes the commit on main.
    assert check_pr.problems("Bump actions/checkout from 4 to 5", "Bumps it.", "dependabot[bot]")


@given(st.sampled_from(check_pr.TYPES.split("|")),
       st.from_regex(r"[a-z0-9]{1,8}", fullmatch=True),
       st.lists(st.from_regex(r"[a-z]{1,8}", fullmatch=True), min_size=3, max_size=8))
def test_conventional_titles_within_the_limit_pass(kind, scope, words):
    title = f"{kind}({scope}): {' '.join(words)}"
    assert check_pr.title_problems(title) == []


@given(st.text(min_size=1))
def test_a_title_with_a_line_break_never_passes(text):
    assert check_pr.title_problems("docs(site): add three words\n" + text)


@given(st.integers(min_value=check_pr.MAX_TITLE + 1, max_value=300))
def test_overlong_titles_fail(length):
    title = ("docs(site): " + "long words " * 40)[:length].ljust(length, "x")
    assert len(title) == length
    assert check_pr.title_problems(title)


@given(st.text(alphabet=st.characters(blacklist_categories=("Cs",)), max_size=200))
def test_evidence_is_only_what_sits_under_its_heading(other):
    # Text outside the Evidence section never counts as evidence.
    body = f"## What it adds\n{other.replace('#', '')}\n\n## Evidence\n<!-- fill me -->\n"
    assert check_pr.body_problems(body)
