# ADR 0009: Feature branches, gated locally before CI sees them

- **Status:** accepted
- **Date:** 2026-12-02
- **Specs:** QA-5, SEC-2, PUB-1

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
- **CI stays the authority.** The hooks are a fast local copy of it; on GitHub,
  branch protection should require the `ci` checks before a merge.

## Consequences
- A red CI run should only come from what local runs cannot see (runner
  images, gitleaks rules, Pages settings).
- A push costs about a minute locally (`make test` is most of it).
- The hooks can be skipped with `--no-verify`; that is a deliberate act, and CI
  still catches it before merge.
- An agent never pushes or opens pull requests (SEC-4); it prepares the branch
  and the maintainer publishes it.
