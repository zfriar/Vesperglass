# ADR 0030: Where builds are published, and whether they are signed

- **Status:** proposed (for the maintainer)
- **Date:** 2026-12-10
- **Specs:** 020 (SHIP-7)

## Context
SHIP-7 publishes unsigned Linux and Windows builds to a GitHub release on a
version tag (ADR 0023). Windows SmartScreen warns about an unsigned build.
An unsigned macOS build does not open without steps we do not want to ask of
a player. The first tag, `v0.5.0`, has not been pushed.

## Options
1. **GitHub releases only** (as built). Free; good for an open-source game in
   progress; few players find it there.
2. **itch.io too**, with `butler` in the release job. Free; a store page for
   players; needs an itch.io account and an API key as a repository secret.
3. **macOS:** sign and notarize (needs an Apple developer account, about
   $99 a year), or do not ship macOS.
4. **Windows signing:** a code-signing certificate removes the SmartScreen
   warning; it costs money every year.

## Recommendation
GitHub only until the arc is built (SHIP-11) and a playtest is planned; then
itch.io. No macOS and no paid signing until there are players to serve.
The maintainer pushes `v0.5.0` when ready (`git tag v0.5.0 && git push
origin v0.5.0`).

## Consequences
Options 2 to 4 need accounts or money, so they are the maintainer's call.
