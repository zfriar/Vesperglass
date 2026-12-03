# ADR 0009: Feature branches, gated locally before CI sees them

- **Status:** accepted
- **Date:** 2026-12-02
- **Specs:** QA-5, QA-6, QA-7, SEC-2, SEC-4, SEC-5, PUB-1
- **Amended:** 2026-12-02 (the GitHub ruleset; agents may push branches and open pull requests), 2026-12-02 (hardening the public repository)

## Context
Until now everything was committed straight to `main` (ADR 0001's plan until a
first tag). The repository is now public, CI and the docs site deploy from
`main`, and a red `main` means a broken play page. The maintainer asked to move
to feature branches now and to make sure CI and the docs site always pass.

## Decision
- **Feature branches from now on,** before the first tag: `feat/...`,
  `fix/...`, `docs/...`. Each is squash-merged into `main` through a pull
  request, so `main` has one commit per feature.
- **Three versioned git hooks** (`make hooks` installs them from `tools/hooks/`):
    - **pre-commit:** the leak scan of the staged diff, then only the `make`
      targets the staged files can affect (Godot tests for scenes and scripts,
      lessons for `prototype/`, Python tests for tools, the strict docs build
      for markdown). Fast enough to commit often.
    - **commit-msg:** a one-line Conventional Commit subject.
    - **pre-push:** `make ci`, everything the CI and docs workflows run, on
      exactly the commit being pushed (clean tree required), plus a leak scan
      and an identity check of every outgoing commit. It refuses a push to
      `main`: `main` changes only by squash merge.
- **CI stays the authority.** The hooks are a fast local copy of it; GitHub
  enforces the rest (see the amendment below).

## Consequences
- A red CI run should only come from what local runs cannot see (runner
  images, gitleaks rules, Pages settings).
- A push costs about a minute locally (`make test` is most of it).
- The hooks can be skipped with `--no-verify`; that is a deliberate act, and CI
  still catches it before merge.
- The hooks bind only machines that ran `make hooks`; the ruleset below binds
  every push.

## Amendment (2026-12-02): the ruleset, and who publishes

**A GitHub ruleset named `main`** (free on a public repository) now guards the
default branch, so the policy no longer rests on one machine's hooks:

| Rule | Effect |
| --- | --- |
| Pull request required | `main` changes only through a PR; 0 approvals, so the maintainer can merge their own |
| Squash merge only | one commit per PR on `main`, titled by the PR's Conventional Commit title |
| Required checks | `godot`, `cpp`, `python`, `leaks` (ci workflow) and `build` (docs workflow) must pass |
| Non-fast-forward blocked | no force-push to `main` |
| Deletion blocked | `main` cannot be deleted |

The docs `deploy` job is deliberately **not** required: it is skipped on every
pull request, and a required check that never runs would block every merge.
Checks are matched by job name, so renaming a job in a workflow means updating
the ruleset in the same change.

**Agents may now push feature branches and open pull requests** (the
maintainer granted `git push -u origin <branch>` and set up `gh`). An agent
still never pushes to `main`, never force-pushes and never changes repository
settings unasked; it merges a pull request only when the maintainer asks and
the required checks are green. The ruleset makes the first two impossible
rather than merely forbidden.

## Amendment (2026-12-02): hardening the public repository

The repository is public, so anyone can open a pull request, and every
workflow runs code from the repository with a token. The aim: nothing reaches
`main` without the maintainer's review and green CI, and a compromised action,
dependency or fork cannot quietly gain write access.

**Review without locking the maintainer out.** On GitHub a bypass skips a
*whole* ruleset, required checks included, so review and CI live in separate
rulesets:

| Ruleset | Rules | Bypass |
| --- | --- | --- |
| `main` | PR required, squash only, checks `godot`, `cpp`, `python`, `leaks`, `build`, `pr-title`; no force-push or deletion | none: CI always applies |
| `main-review` | 1 approval, code-owner review (`.github/CODEOWNERS`: `* @zfriar`), stale approvals dismissed on push, review threads resolved | repository admins, only when merging a pull request |
| `release-tags` | `v*` tags cannot be created, moved or deleted | repository admins, always |

The maintainer cannot approve their own pull requests, so they (and an agent
merging at their request) merge with the admin bypass, `gh pr merge --admin`;
CI is still required. Outside contributors and Dependabot need an approving
review from the maintainer.

**The squash commit is the pull request.** Merges are squash only, the commit
subject is the PR title and its message the PR body, and merged branches are
deleted. The `pr-title` check (`tools/check_pr.py`) holds the title to a
Conventional Commit of 3+ words within 90 characters and the body to a template
with its Evidence filled in. The title and body are untrusted input: the
workflow passes them in environment variables, never interpolated into the
shell.

**Supply chain and tokens.**

- Every action is pinned to a full commit SHA (with its version as a comment),
  and the repository requires it; Dependabot opens grouped weekly updates for
  actions and the Python dev tools, plus security updates and alerts.
  The requirement reaches inside composite actions too: `upload-pages-artifact`
  v3 called `upload-artifact@v4` by tag and was refused, so an action is only
  usable from a release that pins its own dependencies (v4.0.0 does).
- The default `GITHUB_TOKEN` is read-only; only the Pages deploy job gets
  `pages: write` and `id-token: write`. Checkouts do not persist credentials.
  Actions cannot approve pull requests.
- Workflows on pull requests from outside contributors wait for the
  maintainer's approval before they run.
- Secret scanning with push protection, on top of gitleaks and the local hooks.
- `SECURITY.md` asks for private reports through GitHub's private
  vulnerability reporting, so no email address is published.

All of it is free on a public repository. `tools/check_repo_settings.sh`
reads every setting back and fails on any drift; run it after changing
settings or renaming a workflow job.

