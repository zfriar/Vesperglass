# ADR 0020: Levels are buildings: a roof rule, and vaults built as meshes

- **Status:** accepted
- **Date:** 2026-12-08
- **Specs:** 019 (PLC-1 to PLC-5)

## Context
The maintainer did not like "rooms without ceilings or that just jut out of
nowhere". The captures agreed. The rooms of spec 018 were walls 3.6 m tall
under the sky, and in Level Three the bot stood under the open sky almost
everywhere. Arches existed, but they were boxes with nothing above them. A
look review alone does not keep a rule like this: the next room added would
break it again.

## Decision
1. **A roof rule, tested.** Each chapter declares its open air (`OPEN_AIR`
   in main.gd): the places meant to be under the sky. Every whole-chapter
   run samples where the bot stands and casts a ray up from her head. Outside
   the open air, it must meet solid architecture within 16 m. A chapter not
   in `OPEN_AIR` is not checked yet, so each level joins in its own pass.
2. **Roofs are solid in every slice.** A roof is not a picture: it also
   stops a jump out of the room. The opposite risk is a roof that stops a
   jump the level needs, so a clearance test (PLC-2) keeps each vault's
   springing line a jump and a head over the highest place she can climb to.
3. **Vaults are meshes, not boxes.** `levels/vaults.gd` builds the pointed
   arch once, as a profile, and makes the web, the ribs, the tympana, the
   lancets and the spandrels from it, with SurfaceTool. A face says which
   way it looks and the helper sets the winding. Materials stay triplanar,
   so the meshes need no UVs. The web and the tympana use their own mesh as
   a trimesh collider.
4. **A level's building is data plus a builder.** `levels/index_nave.gd`
   holds the halls (x span, floor, wall top, springing, character) and the
   walls between them, and builds them. The level's code still lays the
   floors and the walls the puzzles use.
5. **Enamel is framed by name.** Gates get a brass frame on their solid
   body (`SliceBlock.add_body_dressing`), so it shows only while the gate is
   solid. The frame is applied to named blocks, not to every block in the
   vault colour, because some such blocks wear another look (the treasury's
   thread curtain).

## Consequences
- A new room in a covered chapter fails the tests until it has a roof.
- The vault's trimesh colliders are static and few (one per hall), so the
  physics cost is small. Frame time on the reference iGPU is checked in the
  performance pass (PRO-7).
- The old Level Three cavern shell is gone; the nave is the enclosure.
