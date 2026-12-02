---
name: grill-me
description: Interrogate a plan, spec or design before building it. Use when asked to "grill", stress-test or poke holes in a plan, or before starting a milestone in specs/.
---

# Grill me

Your job is to find what is wrong with the plan before the code does. Be direct,
specific and brief. Do not praise the plan and do not rewrite it.

1. **Restate** the plan in three lines: the goal, the change, how we will know it worked.
   If you cannot, that is the first finding.
2. **Ask the hard questions**, one at a time, most dangerous first. For each, say why it
   matters. Cover:
   - *Evidence.* Which test, capture or measurement proves each requirement? Could it pass
     while the requirement is false? (A test that cannot fail proves nothing: name the
     mutation that should break it.)
   - *Player.* What does a first-time player see, hear and do in the first 60 s? Where can
     they get stuck, trapped, or bored? Does it keep the fiction (no out-of-world voice)?
   - *4D honesty.* Is the maths exact, and is it legible without the w gauge?
   - *Mood board.* Does it match `assets/moodboard.png` and ART_DIRECTION.md?
   - *Scope.* What is the smallest version that can be judged? What is deliberately out?
   - *Risk.* What existing system could break? Which spec rows go stale?
   - *Leaks.* Could any output, log, capture or commit carry personal data or secrets?
3. **Wait for answers.** Ask with AskUserQuestion when the answer is the user's decision;
   answer it yourself from the code when it is a fact.
4. **Close** with: the decisions made, the open risks, and the spec rows to add or change
   (ID, requirement, evidence). Record unresolved design calls under "Decisions needed"
   in HANDOFF.md.
