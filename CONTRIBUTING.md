# Contributing

Vesperglass is a work in progress. Development is spec-first: read
[specs/README.md](specs/README.md) before changing behaviour.

## Branches and history

- **Before the first tag:** commit directly to `main`.
- **After the first tag:** work on a feature branch (`feat/...`, `fix/...`) and
  **squash and merge** into `main`. One feature, one commit on `main`.
- Keep `main` linear and green: every commit passes `make test`.

## Commits

Conventional Commits, one line, plain:

```
fix(hud): stack notices and subtitles upward
feat(tools): add viewpoint capture script
```

Types in use: `feat`, `fix`, `test`, `docs`, `build`, `ci`, `chore`, `refactor`, `perf`.

## Before you commit

```sh
make hooks   # once: install the pre-commit secret and personal-info scan
make test    # Godot import, scene boots, smoke and traversal tests
make learn   # C++ learning-track lessons
make shots   # only for look changes; add a before/after contact sheet
```

Never commit secrets or personal information (emails, home paths, tokens).
Use your GitHub noreply address as the commit email for this repository:
`git config user.email "<id>+<user>@users.noreply.github.com"`.

## Assets

All art and audio are original and procedural. Change the generators in
`tools/` and run `make art`; do not import third-party assets.
