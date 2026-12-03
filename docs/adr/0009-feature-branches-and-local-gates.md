# ADR 0009: Feature branches, gated locally before CI sees them

- **Status:** accepted
- **Date:** 2026-12-02
- **Specs:** QA-5, QA-6, SEC-2, SEC-4, PUB-1
- **Amended:** 2026-12-02 (the GitHub ruleset; agents may push branches and open pull requests)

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

