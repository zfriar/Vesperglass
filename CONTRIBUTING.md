# Contributing

Vesperglass is a work in progress. Development is spec-first: read
[specs/README.md](specs/README.md) before changing behavior.

## Branches and history

- Work on a feature branch (`feat/...`, `fix/...`, `docs/...`) and **squash
  and merge** it into `main` through a pull request. One feature, one commit on
  `main` ([ADR 0009](docs/adr/0009-feature-branches-and-local-gates.md)).
- Keep `main` linear and green: CI must pass before a merge.
- **Pull requests:** pick a template (bug, feature or docs; the default
  template links them) and fill in its Evidence. The title becomes the
  squash commit's subject. Make it a Conventional Commit of 3 or more words
  and 90 characters or fewer. The body becomes the commit's message. The `pr` check enforces both, and
  the maintainer reviews every pull request (`.github/CODEOWNERS`).
- **Security problems:** report them privately, never in an issue
  ([security policy](https://github.com/zfriar/Vesperglass/security/policy)).

## Commits

Conventional Commits, one line, plain:

```
fix(hud): stack notices and subtitles upward
feat(tools): add viewpoint capture script
```

Types in use: `feat`, `fix`, `test`, `docs`, `build`, `ci`, `chore`, `refactor`, `perf`.

## Before you commit

```sh
make hooks   # once: leak scan + affected checks on commit, `make ci` on push
make ci      # everything CI runs (the pre-push hook runs it for you)
make test    # Godot import, scene boots, unit, property, smoke and traversal tests
make docs    # the docs site, with generated API and coverage pages (needs Godot)
make learn   # C++ learning-track lessons
make shots   # only for look changes; add a before/after contact sheet
```

Never commit secrets or personal information (emails, home paths, tokens).
Use your GitHub noreply address as the commit email for this repository:
`git config user.email "<id>+<user>@users.noreply.github.com"`.

## Assets

All art and audio are original and procedural. Change the generators in
`tools/` and run `make art`; do not import third-party assets.
