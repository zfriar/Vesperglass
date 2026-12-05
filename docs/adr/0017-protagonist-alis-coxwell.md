# ADR 0017: The protagonist is Alis Coxwell

- **Status:** accepted
- **Date:** 2026-12-04
- **Specs:** 000 (vision), STO-1..4

## Context
The maintainer asked for the protagonist's name to be a vague nod to the
mathematicians who worked in four dimensions, and to read as gritty fantasy
meets steampunk (the mood board's genre) rather than as a maths joke.
"Sera Vey" referred to nothing.

## Decision
She is **Alis Coxwell**.
- *Coxwell* echoes H.S.M. Coxeter, the twentieth century's master of
  polytopes and their symmetry groups, on an English trade-name ending: it
  reads like a guild locksmith or a Victorian engineer.
- *Alis* hints at Alicia Boole Stott, who taught herself to see four
  dimensions and built 3D sections of 4D polytopes by hand: slice by slice,
  as the Seamfinder does.

Neither nod is spelled out in the game.

### Rejected
- **Alis Schläfe** (after Ludwig Schläfli): briefly committed, never pushed.
  *Schläfe* is everyday German for the temple of the head, one letter from
  *schlafe* ("I sleep"); German-speaking players would read the word, not
  the nod.
- **Alis Stottlemere**, **Alis Quatern** (Hamilton's quaternions) and
  **Alis Brougham** (the bridge where Hamilton carved them): too long, too
  openly mathematical, and too easy to mispronounce, in that order.

## Consequences
- Code, tests, specs, guides and the README say Alis. Identifiers follow the
  story (`sera_w` is now `alis_w`). The player's costume node is
  `Alis Coxwell`.
- The devlog and older ADRs say Alis too, each with a note that it was
  written when she was Sera. (Amended 2026-12-05: they first kept "Sera" as a
  record of their time, but the maintainer found it read as an error on the
  docs site.)
- Her pronouns stay she/her.
