# Vesperglass Keep

## Mood board

Open [the Vesperglass Keep mood board](assets/moodboard.png) for the visual
reference sheet. The direction is **Tide-Gothic Cartography**: an original
fortress of black saltstone, worn brass, tidal glass, and oxblood enamel. It
borrows broad genre ingredients—gothic scale, expedition readability, and
hard-edged military construction—without reproducing any existing game's
characters, emblems, or recognizable locations.

In one line: **gritty fantasy meets steampunk.** Surfaces are worn, stained,
chipped and weathered, never clean or toy-like. Brass, gears, rivets, pipes,
gauges and wrought iron carry the machinery of the Keep, the Seamfinder lens
and Alis's gloves, alongside the gothic stone.

The signature shape is the **Fourfold Rose**: four colored glass petals around
an empty center. It is the Keep's heraldry and a visual shorthand for the
fourth axis. The Seamfinder HUD uses the same cross-and-diamond geometry to
show that it can map only the thief's current slice, not reveal the whole
four-dimensional structure at once.

### Palette and materials

| Use | Color |
| --- | --- |
| Shadow / deep water | `#111c29` |
| Keep stone | `#253544` |
| Weathered brass | `#bd9b68` |
| Tidal glass | `#317b82` |
| Oxblood enamel | `#a44d62` |
| Lantern / relic light | `#d9c99f` |

Use sharp vertical silhouettes, pointed arches, thick buttresses, and narrow
windows. Keep surfaces matte and worn; reserve bright color for glass,
important interactables, and the Seamfinder's slice feedback. Brass should be
weathered and rough rather than polished or self-illuminating. Avoid generic
neon, smooth sci-fi corridors, and familiar franchise iconography.
The palette swatches are how surfaces *look* by night, not their albedos: the
saltstone texture is plausible slate (about 0.1 linear) and the stone and floor
tints are neutral, so light, not a blue tint, makes the Keep read deep and
coastal. Spec 011 measures this against the mood board.

### Lighting and atmosphere

Surfaces are physically plausible mid-dark albedos lit by the world, not
self-illuminated: this is what lets the scene hold contrast.

- **Moon**: one cool, shadow-casting directional light, aimed from the moon in
  the baked sky (`MOON_AZIMUTH_DEG` / `MOON_ELEVATION_DEG` in `main.gd` and
  `tools/gen_sky.py`; change both together). The gallery's open rib vault casts
  striped moon shadows across the floor.
- **Warm pools**: candles, chandeliers, sconces and lanterns are emissive flames
  with flickering warm omni lights. Keep them localized; never scatter them as
  bright yellow highlights.
- **Glass**: stained glass is drawn unshaded so candle and moon light never
  bleach it; each pane keeps its true jewel color. It throws a faint moonlight
  shaft that starts in front of the glass, and a colored pool on the floor.
  Tide-glass stays teal. Bloom is reserved for true highlights (flames,
  lanterns): `tonemap_white` is raised so highlights roll off, not clip.
- **Grade**: filmic tonemap, bloom, mild contrast and saturation, and teal fog
  matched to the sky's horizon so distant geometry dissolves into the haze.
  Fog must not cover the sky (`fog_sky_affect = 0`).
- **Ghost geometry** is translucent teal glass with glowing edges, as on the
  mood board's "Ghost Geometry" legend.

### Environment asset kit

- [Title key art](assets/sprites/vesperglass_title.png): original moonlit view
  of the Keep on its promontory, with the glowing Fourfold rose window,
  crimson banners, mist, and the moon's reflection on the black tide.
- [Moonlit sky](assets/sky/vesperglass_sky.png): baked storm-cloud panorama
  with stars and a moon in a clearing, rim-lighting the cloud edges.
- [Stained-glass window](assets/sprites/stained_window.png): pointed lancet
  with a Fourfold Rose oculus; emissive in-game.
- [Fourfold Rose](assets/sprites/fourfold_rose.svg): original stained-glass
  window for the Keep's galleries.
- [Seam Banner](assets/sprites/seam_banner.png): the Keep's own four-petal
  heraldic banner (crimson cloth, brass rod, fringe); lit, not glowing.
  The original [vector banner](assets/sprites/seam_banner.svg) is kept as a
  fallback.
- [Bell Ledger](assets/sprites/bell_ledger.svg): an in-world diagram linking
  the Keep's silent bell to the four resonance notes.
- Saltstone (`assets/textures/saltstone_*.png`): tileable PBR set (albedo,
  normal, roughness) of hand-cut ashlar: courses of varying height, blocks
  proud of a raked mortar bed on their own slightly tilted planes, arrises from
  crisp to worn, hairline cracks and pale salt crust. `saltstone_macro.png`
  lays 12.5 m of soot, damp and salt bloom over it. `shaders/stone.gdshader`
  then gives every block, in every copy of the tile, its own tone, plane and
  dressed face (`saltstone_ids.png` finds the block, `saltstone_face.png` is
  the face), so the bond repeats as real masonry does and the stones do not
  ([ADR 0011](docs/adr/0011-stone-shader-per-block-variation.md)).
- Keep mosaic (`keep_mosaic_*.png`): tesserae floor with the Fourfold Rose and
  brass inlay, reserved for the gallery and extraction route.
- Vault enamel (`vault_enamel_*.png`): oxblood enamel panels in riveted brass
  frames with craquelure; includes a metallic map.
- Brass (`brass_*.png`): hammered, patinated brass for trim and fixtures.
- Tide (`tide_normal.png`): choppy swell normals for the animated black tide.
- All of the above are generated by the scripts in `tools/` (`make art`).
- The game builds pointed arches, buttresses, candle sconces, three
  four-candle chandeliers, freestanding warm-lit candelabra, glass museum
  vitrines with placards, and named artifact models—the Folded Heart, fourfold
  seals, preservation vial, and Ward bell—from original procedural 3D meshes.
- The architecture now layers in shallow wall pilasters, a ribbed vault,
  brass window tracery, and a Fourfold Rose relief over the doorless vault.
  The Ward's three slowly turning seam-cross-sections are decorative and
  collision-free; they are attached to the architecture rather than floating
  as unrelated sky ornaments.
- The Bell's Throat reads as a complete, clouded tidal-glass sphere held by
  three cool-toned meridians inset beneath its surface and a carved saltstone
  cradle. The top silhouette stays clear of protruding hoops and bright-gold
  trim. Its displayed sphere and collision shape share the same slice radius.
- The Bell chamber is framed by paired pointed recesses with muted tidal-glass
  cartography, carved slice registers, and floor index marks. This gives the
  set-piece a distinct architectural room without adding blocking geometry.
- The sphere's broad middle slice exposes the seal and the first line of its
  inscription. Jumping into the high slice contracts the cross-section, resolves
  the eastern saltstone shelf and exit landing, and reveals a second line that
  addresses Alis. The change in geometry is the narrative reveal.
- Chapter exits are pointed saltstone folds with inset brass reveals, a
  restrained tidal-glass aperture, a worn threshold, and the Fourfold Rose.
  Their lintel inscriptions carry a different story beat in each chapter;
  all trim remains decorative and non-colliding.
- A clouded dusk sky, black tide, watchtower silhouettes, and stone piers
  ground the gallery in Vesperglass's coastal fortress setting instead of
  leaving it isolated against empty space. Pointed seaward arches now tie the
  piers into a visible undercroft; the watchtowers have lancet windows,
  crenellated crowns, and subtle animated tide reflections.
- The Keep now looks out across the Farshore Archipelago: low-poly saltstone
  islands with ruined quarters and tide beacons, distant lantern causeways,
  and a broken pointed-arch breakwater. These skyline layers establish the
  larger coastal world while remaining scenic and non-colliding.
- Decorative masonry, wall sprites, lanterns, and relic plinths have no
  collision. Only explicitly slice-aware traversal geometry blocks the thief.

## What to expect in the demo

- **First person:** the mouse looks, WASD moves, Space or J jumps. Alis's
  gloved hands and the Seamfinder on her left wrist are always in view.
- **Slice navigation:** Q/E moves Alis through `w`. The lens gives her current
  slice; ghost geometry previews off-slice objects. Only geometry intersecting
  the current slice is solid.
- **A hub with a secret:** from the clerestory roof into the Salt Gallery,
  out through the Orrery Wing, up the bell loft to the Bell's corbel, under
  the oculus to the treasury, and off-route for the optional Curator's
  specimen.
- **Heist objective:** steal the Folded Heart and both resonance seals, then
  reach the extraction fold. Falling restarts the heist and resets its
  objectives, except in the Orrery Wing, which returns her to its last island.
- **Story transition:** completing the heist reveals why the Folded Heart and
  Alis's fourth-dimensional ability matter, then Enter continues into Level
  One; finishing the Ward continues into the Saltbreak Causeway, then the
  Drowned Index. Run `make level-one`, `make level-two`, or `make level-three`
  to launch a chapter directly.

## First-run experience and challenge curve

The project opens on a restrained title briefing for **Vesperglass: The Fourth
Seam**. The backdrop should evoke the Keep at dusk above the black tide, using
pointed silhouettes, worn-brass window light, tide-glass, and displaced
architectural contours to suggest off-slice geometry. Keep a dark reading
field for the controls and a clear **Begin Heist** action. Alis already wears
the Seamfinder; do not make her find a second device.

Play from Alis's eye line. The HUD is a restrained goggle overlay: lens
corners, a Fourfold Rose reticle, a current-slice gauge, and a compact
Parallax Prism panel. The prism pulse is short and local; it labels the
`w`-bands of nearby ghost geometry rather than solving the route.
The Echo Spool preserves a visited cross-section as restrained amber ghostwork;
the Phase Anchor is a small brass-and-tidal-glass field marker with a bearing
readout, and its recall (X) returns her to it. The wrist lens counts what the
satchel holds (chalk sticks, Lures) for the tools she has earned. The M-key
field chart is a surveyor's chart on stained vellum in a walnut-and-brass
case: this slice in iron-gall ink, other slices in red-ocher dashes, unwalked
ground hatched. Only explored space is drawn until a cartography station
downloads the survey, and after the Prologue each station is hidden.
Use H to open a quiet, scrollable field log of recent tutorial and story notices;
important writing should remain readable from the thief's approach, never mirrored.

The Salt Gallery is a required, low-risk calibration. Keep its mosaic floor
continuous beneath the vitrines and candelabra; a full-width partition, not a
missing floor, teaches the first slice change. Its ghosted outline should make
the safe passage legible. The optional Parallax Annex extends beyond a pointed
side doorway: its three raised steps resolve in successive slices and lead to
a survey inscription above the tide. Let the prism expose their `w`-bands, but
leave players to judge the jumps and slice changes. Only after this lesson
should the game expect players to infer slice changes without explicit prompts.
Keep the Curator's specimen off the main route and discoverable from its
silhouette.

Escalate one new demand per chapter, and one new tool: the prologue teaches
shifting with the Prism and then uses it to reveal story; Level One combines
shifting with latch puzzles, timed traversal and the Echo Spool; Level Two
adds tides, the Phase Anchor and Fold Chalk, with a checkpoint before its
hardest crossing; Level Three adds fixed-slice patrols, the Hypersphere Lure,
the Rotor Gauntlet and the campaign's highest failure cost. Each puzzle has a
wrong answer that looks right and fails safely, and hints thin out chapter by
chapter (spec 012 LD-11). State stealth consequences clearly, but let architecture,
patrol rhythms, and environmental clues carry route discovery. Track optional
finds without exposing their locations.

## Level One: The Unwritten Ward

The Ward is a district the Keep's builders removed from their three-dimensional
maps. It should feel like a place that was folded away rather than a new,
unrelated castle: the same saltstone and brass recur, but broken keystones and
misregistered arch crowns interrupt the familiar architecture. The isolated
ring ornaments have been removed.

The three Echo Latches teach recognition, displaced-route navigation, and
convergence across a narrow slice overlap. A high-slice phase baffle forces a
choice between a narrow side passage and a lower-slice route. After the Chord
Gate, the Bell's sweep closes a marked seam on a readable rhythm. Alis must
time the crossing, then jump from the low bridge and shift to high `w` in
midair to land on the raised span. Checkpoints after each latch keep
experimentation from restarting the chapter.

The last crossing is the Unwritten Approach, the Echo Spool's room: an ink span
rides east as Alis shifts, and of the slabs beyond it the solid one ahead is a
decoy. The true step is a ghost whose slice meets the exit's; spooled, it shows
in amber from the span.

An optional voice ledger addresses Alis by name and says the Folded Heart has
"returned." The ending opens the gate on the sea wall and a causeway of dead beacons, and a second answering
bell, while leaving the client's motive unresolved. Decorative cross-sections
of the Ward's architecture move slowly and never collide; they should read as
misregistered structural echoes, not isolated sky ornaments.

There are no enemies in this level. The obstacles are the Ward's architecture,
the player's understanding of `w`, and the revelation that Alis's client
deliberately sent her to a place that seems to know her.

## Level Two: The Saltbreak Causeway

The causeway turns the Farshore Archipelago from a distant promise into a
playable route. Set it above a visible, rough black tide; make the supporting
piers, cross-ties, and bridge undersides read as one load-bearing structure.
Repeated pointed frames and restrained, weathered brass lead the eye toward
the Outer Beacon. Keep lantern light localized and warm, not scattered as
bright yellow highlights. Slice spans should read clearly as ghost decks
before Alis commits to a jump. The broad tide isle is a quiet checkpoint; the
optional chart belongs on a raised side plinth, not in the mandatory route.

The Fourfold Helix is a single causeway whose visible deck corkscrews in
position and elevation as Alis changes `w`. Repeated pointed frames and
slice-specific pier pairs make the shifting path read as connected
architecture rather than floating platforms. Each jump asks the player to
predict the next cross-section and shift while airborne. The tide isle keeps
this demanding sequence fair with a checkpoint; the optional chart remains a
separate side discovery.

Give the chapter a second vertical read: the Beacon Crown climbs from the
Farshore plinth to a high, slice-changing lookout before dropping back onto
the helix; the Undertide slips below the causeway but remains above the black
tide. Its low parapets, cross-ties, and sparse tide-glass lanterns should read
as an older maintenance road, with the optional tally set into a small register
plaque. Keep the two branches visually distinct from the main helix and
reachable with the same jump-and-shift rules.

Detail the repeated stonework with visible ashlar joints, fitted capitals,
and cross-braced supports; reserve the Fourfold Rose for the gateway and
beacon arches. The Rose is a flush, muted slate-and-glass inlay rather than a
protruding ring or bright gold emblem. Subtle tide-glass edge inlays mark the
helix decks without turning the route into luminous sci-fi platforms. Arch
lights should be paired, narrow tide-glass panes visibly seated in dark
mounting plates on the piers; avoid isolated blue squares in the arch opening,
which can read as floating platforms or pickups.

Off the tide isle, the sealed Sluice Cistern holds the beacon's wick. Its only
way out is the Phase Anchor's recall, and the gangway at its lip rides the
tide, so the mark holds only on the right tide. The undertide is a tide walk:
mid-air shifts between alternating bands while following the tide.

The beacon is the chapter's visual anchor and narrative handoff. It stays dark
until Alis brings the wick. It stands in a walled gallery across a chasm,
reached by a causeway that exists only where a portcullis bars the door; Fold
Chalk, found in a case on the deck, holds one block solid in every slice. The
gallery ends in the beacon stair: of two sliding stairs, the one that starts
on the stair spot looks right, but chalked it ends in the fold's niche and
plugs it; the one to chalk is the stair that ends on the spot. The gallery
is still a blockout for the art round.

Alis should read at a glance as a person equipped for a cold, wet break-in:
layered stormcoat, high collar and hood, fitted gloves, reinforced boots,
cross-body instrument harness, and a distinct wrist-mounted Seamfinder.
Articulated limbs and a restrained walking gait keep her silhouette human
without overpowering the environment.

## Level Three: The Drowned Index

The third chapter carries the mood-board language underground rather than
replacing it: pale, readable saltstone, weathered brass catalog rails,
oxblood phase walls, tide-glass inlays, and warm archive lanterns frame a
serpentine library maze. Shelved folio stacks, hanging beams, and shallow
reflective channels make each turn legible while keeping the palette coastal
and tactile.

The four Wardens use dark archival coats, brass masks, and warm lanterns.
Their off-slice silhouettes remain visible as ghosts, communicating that each
patrol occupies one fixed `w`-slice instead of existing everywhere at once.
The moving phase gate is likewise shown as a ghost when it is outside its
active slice. Its movement and the maze's alternating openings make the
Seamfinder's local cross-section information essential, not decorative.

Each gap in the maze's screens opens only in its warden's slice, so every
warden must be faced in its own band: the North warden by timing its back,
the posted Lower warden with the Seam Echo. In the last bay a phase screen
opens only in the band the sluice warden watches; the Hypersphere Lure, thrown
from above that band, turns it away, and a stone sluice pier by the way in
gives a corner to shift up in unseen. Past it, the archive key hangs in a 4D rotor cradle: two quarter
turns with the Rotor Gauntlet, in the right order, set it down within reach.
Being seen restarts the chapter.

## Story: The Bell Under the Keep

### The thief

**Alis Coxwell** is a jewel thief with the rare ability to step along the fourth
spatial direction. She calls the sensation *the sideways*. It is not
teleportation: Alis changes which three-dimensional slice she occupies, and
the world changes around her. Most people, guards, locks, and machines are
constrained to three dimensions. To them, a wall is simply continuous; Alis
can discover the slice where it ends.

Her **Seamfinder** is a salvaged brass-and-glass instrument built into her
glove and visor. It does not give her the power. It translates that power into
a usable navigation display: current slice, nearby off-slice silhouettes,
and warnings when a shift would place her inside solid geometry. Its limits
matter—Alis can read the local seam, not see every route through the whole
Keep.

### The job

The first chapter takes place in **Vesperglass Keep**, a fortified reliquary
built around a bell that has never been heard ringing. A masked client hires
Alis to steal the **Folded Heart**, an amber relic locked inside the doorless
vault. The client claims it is only a jewel. The Keep's two **resonance seals**
open the vault's ward, and each occupies a different slice. Every door of the
Keep is barred to anyone who walks in three dimensions, which is why the client
needs Alis, and why she comes in from the clerestory roof (spec 012).

Alis's route teaches the player to use the Seamfinder rather than fight:

1. **The Salt Gallery:** The opening title briefing establishes the controls;
   a required, safe phase partition teaches ghost-to-solid slice shifting.
   The optional Parallax Annex uses the Parallax Prism to teach reading nearby
   slice bands; a curator's specimen rewards further exploration.
2. **The Doorless Vault:** The vault walls exist only across a band of `w`.
   Enter through the slice where the wall is absent, shift inside, and take
   the Heart without triggering a conventional lock.
3. **The Bell's Throat:** Cross the changing cross-section of a four-dimensional
   glass sphere to recover the second seal. Its apparent size is a slice, not
   a growing or shrinking physical object.
4. **The Unwritten Exit:** Bring the seals and Heart to the extraction fold.
   As Alis escapes, the Heart sounds a fourth note through the Seamfinder and
   reveals a passage missing from the Keep's official plans.

There are no combat encounters in this first chapter. The Keep is the
opposition: architecture, traversal, and a security system designed by people
who assume every intruder is three-dimensional.

### Larger arc

The client has been collecting artifacts that all contain the same four-note
resonance. The Keep's archives suggest the Folded Heart is not a key but a
piece of a structure that has been deliberately divided across slices. Alis's
power may be connected to that division, but the client knows more about her
than they admit. The prologue's final note exposes the Unwritten Ward; Level
One establishes that the district is active and somehow recognizes Alis.

Later chapters can follow the trail from the Keep into places that were never
built to be seen in one slice. The long-term choice is not simply who owns the
Heart: Alis must decide whether to reunite the divided structure, leave it
safely broken, or use the hidden routes for herself. This is a working story
direction, not fixed canon.
