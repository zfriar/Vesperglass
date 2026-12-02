# 008 Quality, safety and publishing

The repository will be public. These rules hold for every change.

## Testing

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| QA-1 | **Unit tests** cover the pure maths: slice intersection, column-vs-box overlap, sheared/drifting motion (GDScript), and the 4D model (C++ lessons). | `tests/unit_test.gd`, `make learn` | proposed |
| QA-2 | **Integration tests** run real scenes end to end: smoke checks, input-driven traversal, scene boots with a clean console. | `make test` | verified |
| QA-3 | **Property-based tests** check invariants over many generated cases, with a fixed seed so failures reproduce: rotations preserve length and compose orthonormally; a block never becomes active inside the player; column overlap implies box overlap; image statistics are bounded. GDScript uses a seeded generator; C++ uses Catch2 `GENERATE(random(...))`; Python tools use Hypothesis. | `tests/property_test.gd`, lessons, `tools/tests/` | proposed |
| QA-4 | Every acceptance criterion names the test that proves it; a spec row cannot be `verified` without one (or an explicit review note). | review | verified |

## Never leak

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| SEC-1 | No secrets or personal information in any tracked file, commit message or author field: no personal emails, home paths, usernames, tokens, keys, machine names. Commits use the GitHub noreply address. | `tools/hooks/pre-commit`, CI secret scan | proposed |
| SEC-2 | A local pre-commit hook scans the staged diff and blocks a commit that matches a secret or PII pattern. | `make hooks` | proposed |
| SEC-3 | CI runs a secret scanner over the full history on every push and pull request. | `.github/workflows/ci.yml` | proposed |
| SEC-4 | Agents never push, add remotes or open pull requests; the maintainer publishes. | process | verified |

## Publishing

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| PUB-1 | CI (GitHub Actions) runs `make test` with a pinned headless Godot, the C++ lessons, and the Python tool tests. | `.github/workflows/ci.yml` | proposed |
| PUB-2 | A docs site (MkDocs Material on GitHub Pages) publishes README, specs, art direction, the learning track and HANDOFF; C++ API docs come from Doxygen. | `mkdocs.yml`, `.github/workflows/docs.yml` | proposed |
| PUB-3 | The README states the project is a work in progress (not a release), and CONTRIBUTING describes the branch policy. | `README.md`, `CONTRIBUTING.md` | verified |
