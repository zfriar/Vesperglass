# 008 Quality, safety and publishing

The repository will be public. These rules hold for every change.

## Testing

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| QA-1 | **Unit tests** cover the pure maths: slice intersection, column-vs-box overlap, sheared/drifting motion (GDScript), and the 4D model (C++ lessons). | `tests/unit_test.gd`, `make learn` | verified |
| QA-2 | **Integration tests** run real scenes end to end: smoke checks, input-driven traversal, scene boots with a clean console. | `make test` | verified |
| QA-3 | **Property-based tests** check invariants over many generated cases, with a fixed seed so failures reproduce: rotations preserve length and compose orthonormally; a block never becomes active inside the player; column overlap implies box overlap; image statistics are bounded. GDScript uses a seeded generator; C++ uses Catch2 `GENERATE(random(...))`; Python tools use Hypothesis. | `tests/property_test.gd`, lessons, `tools/tests/` | verified (mutation-checked) |
| QA-4 | Every acceptance criterion names the test that proves it; a spec row cannot be `verified` without one (or an explicit review note). | review | verified |
| QA-5 | Local git hooks run what CI runs: pre-commit runs the leak scan and the checks the staged files affect; commit-msg enforces a one-line Conventional Commit; pre-push runs `make ci` on the pushed commit and refuses direct pushes to `main` ([ADR 0009](../docs/adr/0009-feature-branches-and-local-gates.md)). | `make hooks`, `make ci`, hook dry runs | verified (bad subjects and a planted email and credential are rejected; pre-push dry run passes `make ci`) |

## Never leak

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| SEC-1 | No secrets or personal information in any tracked file, commit message or author field: no personal emails, home paths, usernames, tokens, keys, machine names. Commits use the GitHub noreply address. | `tools/hooks/pre-commit`, CI secret scan | verified (full-history pattern scan clean; noreply author) |
| SEC-2 | A local pre-commit hook scans the staged diff (and pre-push every outgoing commit) and blocks a commit that matches a secret or PII pattern. | `make hooks` | verified (`make hooks`; blocks emails, home paths, keys, tokens, non-noreply author) |
| SEC-3 | CI runs a secret scanner over the full history on every push and pull request. | `.github/workflows/ci.yml` | implemented (first push: Godot, C++, leaks pass; Python tools fixed to run the audio check in the venv) |
| SEC-4 | Agents never push, add remotes or open pull requests; the maintainer publishes. | process | verified |

## Publishing

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| PUB-1 | CI (GitHub Actions) runs `make test` with a pinned headless Godot, the C++ lessons, and the Python tool tests. | `.github/workflows/ci.yml` | implemented (first push: Godot, C++, leaks pass; Python tools fixed to run the audio check in the venv) |
| PUB-2 | A docs site (MkDocs Material on GitHub Pages) publishes README, specs, art direction, the learning track and HANDOFF; C++ API docs come from Doxygen. | `mkdocs.yml`, `.github/workflows/docs.yml` | implemented (build passes; deploy needs Pages enabled once: Settings > Pages > Source: GitHub Actions) |
| PUB-4 | The project says plainly it is a Claude-assisted experiment (agentic coding and generative creativity), and the docs site has a dated devlog of how the agents and the human worked: specs, elephant/goldfish memory, skills, bots, and what failed. No personal data in posts. | `docs` devlog section | verified (README "How Vesperglass is made"; dated devlog on the docs site, first entry 2026-12-02) |
| PUB-5 | Every significant decision has an ADR (`docs/adr/`), and every major feature has a block-style integration guide (`docs/guides/`); both are on the docs site. | `docs/`, `make docs` | verified |
| PUB-3 | The README states the project is a work in progress (not a release), and CONTRIBUTING describes the branch policy. | `README.md`, `CONTRIBUTING.md` | verified |
| PUB-6 | The docs site has a "Play in the browser" page running the latest `main` as a single-threaded web export (no cross-origin headers needed on GitHub Pages), rebuilt on every push. | `make web`, `.github/workflows/docs.yml`, the Pages site's `play/` page | implemented (`make web` exports 23 MB of pack + 40 MB of engine; boots to the title and the hub roof in Chrome on WebGL 2; Exit hidden on web) |
