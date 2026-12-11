# ADR 0027: The Python dev tools need Python 3.12; floors follow the newest releases

- **Status:** accepted
- **Date:** 2026-12-10
- **Specs:** 008 (quality), 020

## Context
The Python tools (art and audio generators, the tool tests, the docs) kept
their floors installable on Python 3.10, the system Python of Ubuntu 22.04.
Most of the stack has left 3.10: numpy 2.3, scipy 1.16, pillow 13,
hypothesis 6.169 and mkdocs-material 9.8 need 3.11, and numpy 2.5 and
scipy 1.18 need 3.12. Each Dependabot update then broke the `python-min` CI
job, and the ignore rules that held the floors back were wrong once
(hypothesis needed 3.11 from 6.169, not 6.170).

## Decision
1. The dev tools need **Python 3.12 or newer**. `python-min` checks the floors
   on 3.12 (Ubuntu 24.04); the `python` job runs the newest, 3.13.
2. The floors follow the newest releases, and Dependabot has no ignore rules.
3. `make venv` builds with `python3.12` and remakes a venv that an older
   Python made. On a 22.04 machine, `uv python install 3.12` gives one in the
   user's home, with no change to the system.
4. `make art` and the shot statistics run in the venv, and `make art`
   installs the Chromium that its playwright version pins.

## Consequences
- A contributor on 22.04 must install a newer Python once.
- The game itself does not use Python; players are not affected.
- The art was regenerated on the new versions and came out byte-for-byte
  the same, so the generators are stable across these versions.
