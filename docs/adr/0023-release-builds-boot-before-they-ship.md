# ADR 0023: Release builds are exported by CI and boot before they ship

- **Status:** accepted
- **Date:** 2026-12-10
- **Specs:** 020 (SHIP-7)

## Context
Until now the game ran only from the Godot editor or from `make godot`. A
player needs a build they can download and run. An exported build is not the
same as the project in the editor:

- The export copies only the files its filter selects. A script that the
  filter leaves out is not there, and every scene that uses it fails to load.
- Some command-line options of the editor are not in release builds. In
  Godot 4.7, `--scene` is not available in the official release templates, so
  a check cannot open a chapter with it.
- The tests run the project, not the build. They cannot find either problem.

## Decision
1. **Two builds: Linux x86_64 and Windows x86_64.** Each is one file with the
   game's pack embedded (`binary_format/embed_pck`). macOS waits until the
   build can be signed and notarized: an unsigned macOS build does not open
   without steps that we do not want to ask of a player.
2. **The export leaves out the dev folders only:** `tests/`, `tools/`,
   `prototype/`, `cpp_learning/`, `docs/`, `specs/`, `shots/`, `build/`,
   `site/` and the mood board. `agents/` is game code (the Warden, the Wrack
   Kites) and is shipped.
3. **The export templates are pinned.** `make templates` downloads the
   templates of the editor's version and checks the archive against the
   SHA-512 that Godot publishes. The value is in the `Makefile`.
4. **Each build boots before it ships.** `tools/release_boot_check.sh` runs a
   build headless into the title screen, then into each chapter. Each run must
   exit 0, write no error or warning to its log, and (for a chapter) write the
   line `Vesperglass <version>: <chapter> ready`. The game writes this line in
   real play at the start of a chapter; it also helps with bug reports.
5. **A launch option opens a chapter:** `-- --chapter <stage>`. The title
   screen starts that chapter as CONTINUE does. An unknown stage is ignored.
   The option gives nothing that the chapter's save does not.
6. **The boot check never touches the player's data.** It sets
   `XDG_DATA_HOME` (Linux) and `APPDATA` (Windows) to a temporary folder.
   `make test` does the same for its scene boots, which are also real play.
7. **CI does the release.** `.github/workflows/release.yml` runs on a `v*`
   tag: export on Linux, boot the Linux build there, boot the Windows build on
   a Windows runner, then attach both zips to a GitHub release. Only the last
   job can write to the repository. The tag must equal
   `application/config/version`. A pull request that changes the export runs
   the same jobs without the release.

## Consequences
- The first run of the boot check failed: the first filter left out
  `agents/`, and no scene that uses the Warden loaded. This is the class of
  fault the check is for.
- The builds are large (Linux about 97 MB, Windows about 132 MB). Most of
  that is the engine. A smaller build (a custom template without unused
  modules) is possible later.
- The builds are not signed. Windows SmartScreen can warn about them.
- The boot check proves that each chapter loads and runs for 600 frames with
  no error. It does not prove that a chapter can be finished: the traversal
  bots do that in the project, not in the build.
