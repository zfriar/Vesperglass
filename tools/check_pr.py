#!/usr/bin/env python3
"""Pull request title and body check (specs/008-quality.md QA-7, ADR 0009).

The squash merge uses the PR title as the commit subject and the PR body as
its message, so both must be fit for `main`:

- title: a one-line Conventional Commit, `type(scope): summary`, the same
  pattern as the commit-msg hook; at least three words of summary (accurate)
  and at most 90 characters (with GitHub's " (#123)" it stays within the
  hook's 100);
- body: written from one of the templates, with its Evidence section filled in.

Run in CI with the title and body in environment variables, never interpolated
into the shell: PR_TITLE, PR_BODY, PR_AUTHOR. Bots that write their own bodies
(Dependabot) are held to the title rule only.
"""
import os
import re
import sys

TYPES = "feat|fix|test|docs|build|ci|chore|refactor|perf|style|revert"
TITLE = re.compile(rf"^({TYPES})(\([a-z0-9._/-]+\))?!?: (\S.*)$")
MAX_TITLE = 90
MIN_SUMMARY_WORDS = 3
BOTS = {"dependabot[bot]"}


def title_problems(title: str) -> list[str]:
    problems = []
    if "\n" in title or "\r" in title:
        return ["the title must be one line"]
    match = TITLE.match(title)
    if not match:
        problems.append(f"the title must be `type(scope): summary` with type one of {TYPES.replace('|', ', ')}")
    elif len(match.group(3).split()) < MIN_SUMMARY_WORDS:
        problems.append(f"the summary needs at least {MIN_SUMMARY_WORDS} words to say what changed")
    if len(title) > MAX_TITLE:
        problems.append(f"the title is {len(title)} characters; keep it within {MAX_TITLE}")
    return problems


def evidence_section(body: str) -> str:
    """The text under `## Evidence` up to the next heading, comments removed."""
    without_comments = re.sub(r"<!--.*?-->", "", body, flags=re.DOTALL)
    match = re.search(r"^##\s+Evidence\s*$(.*?)(?=^##\s|\Z)", without_comments, flags=re.MULTILINE | re.DOTALL)
    return match.group(1).strip() if match else ""


def body_problems(body: str) -> list[str]:
    if not re.search(r"^##\s+Evidence\s*$", body, flags=re.MULTILINE):
        return ["the body must follow a pull request template (bug, feature or docs) with an `## Evidence` section"]
    evidence = evidence_section(body)
    if not re.search(r"\w", evidence):
        return ["the `## Evidence` section is empty: say what proves the change works"]
    return []


def problems(title: str, body: str, author: str) -> list[str]:
    found = title_problems(title)
    if author not in BOTS:
        found += body_problems(body)
    return found


def main() -> int:
    found = problems(os.environ.get("PR_TITLE", ""), os.environ.get("PR_BODY", ""),
                     os.environ.get("PR_AUTHOR", ""))
    for problem in found:
        print(f"check_pr: {problem}")
    if not found:
        print("check_pr: title and body are ready to squash-merge.")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
