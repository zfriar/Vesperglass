# Integration guides

Step-by-step recipes for how major features are built here, for future
developers (human or agent). Each guide is a sequence of blocks: do one, check
it, move on. Each one links its spec and ADR.

| Guide | When you need it |
| --- | --- |
| [How the game works](architecture.md) | A map of the code: scenes, slices, one physics frame, the warden, the change pipeline |
| [Prove a route with the traversal bots](prove-a-route.md) | Any new or changed walkable route |
| [Ship a change to the look](ship-a-look-change.md) | Lighting, materials, art, HUD visuals |
| [Add a room to the hub](add-a-hub-room.md) | New rooms, doors, gates and stairs in the Prologue hub |
| [Roof a level and add a hall](roof-a-level.md) | Declare open air, add a vaulted hall to the Index, frame its gates |
| [Move code out of main.gd](move-code-out-of-main.md) | Split a chapter, kit or system out of `main.gd` with no change in behavior |
| [Wear a place](wear-a-place.md) | Decay, lost stones and cobwebs that vary per place and never repeat with a tile |
| [Stand it on the sea](stand-it-on-the-sea.md) | Foundations, footings, the rock, thick walls, pilasters and the far Keep at true scale: nothing on the air, nothing above the water |
| [Engrave a clue](engrave-a-clue.md) | A puzzle clue as a diagram in the world, with its numbers in the field log |
| [The math of Vesperglass](the-math.md) | Learning the 4D geometry and the warden's reasoning, idea by idea |
