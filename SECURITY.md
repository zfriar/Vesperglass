# Security policy

Vesperglass is a single-player game with no servers, accounts or network
features, but the repository, its CI and the published browser build are still
worth keeping safe.

## Reporting a vulnerability

Please report privately: use **[Report a vulnerability](https://github.com/zfriar/Vesperglass/security/advisories/new)**
on the repository's Security tab (GitHub private vulnerability reporting).
Do not open a public issue for a security problem.

Useful things to include: what is affected (the game, the browser build on the
docs site, a workflow, a tool in `tools/`), how to reproduce it, and what an
attacker could do with it.

This is a hobby project maintained by one person, so there is no fixed response
time; expect an acknowledgement within a week or two. Fixes land on `main` and
the browser build is redeployed from it.

## Supported versions

Only the latest `main` (and the browser build published from it) is
supported. There are no released versions yet.

## What the repository already does

- Secret scanning with push protection, and gitleaks over the full history on
  every pull request.
- Local hooks that block secrets and personal data before a commit is made
  (`make hooks`).
- GitHub Actions pinned to full commit SHAs, a read-only default token, and
  Dependabot alerts and updates.
- `main` changes only through reviewed pull requests with passing checks.

See [ADR 0009](docs/adr/0009-feature-branches-and-local-gates.md) for the
details.
