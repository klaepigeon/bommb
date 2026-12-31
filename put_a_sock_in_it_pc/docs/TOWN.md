# Behind the hole: the town and the maze, one place

Chapter 1's second half was first a town in the spirit of Hello Neighbor 3: avoid Marta while
solving citizens' puzzles to get out. It later became a maze built from Flat 47. Now the maze
swallows the town (`scripts/levels/maze47.gd`, level id `flesh47`).

## The weave

- **The grid:** 12 by 10 cells of 3 m (`Maze`, `town = true`). Zones are grown from seeds: the
  flat's six rooms, three street seeds and one square seed. The way through alternates street
  stretches and hall stretches, so a cobbled lane turns a corner into her kitchen.
- **Street and square cells:**
  - No ceiling: the night over them.
  - Cobbles underfoot.
  - House fronts 6.2 m tall: ochre render over a slate plinth, two storeys of windows (mostly
    dark, a few lit), a cornice.
  - Square cells open onto each other to make a plaza.
- **Where a street meets a room:** the wall between them gets a house door, and you step from the
  lane into the flat.
- **Gas lamps** (`GasLamp`):
  - Real shadows; some lamps are out.
  - Kurt can light them or turn them down.
  - A thrown thing, a shot or a blow breaks one, and that's loud.
- **The church dome** hangs over the roofs, always the same distance away (it is moved with Kurt).
- Marta hunts all of it, as before. The safe rooms and checkpoints are unchanged.

## Citizens: the immersive-sim rule

Puzzles follow Tears of the Kingdom's rule: **any solution the mechanics allow is a solution.** A
citizen wants one state of the world (`WorldGoal`), and the game checks only whether it is true,
never how it came about. There is no intended answer in the code.

| citizen | goal | some of the ways |
|---|---|---|
| citizen_a (street) | **light** where they stand (≥ 8, held 8 s) | relight their lamp; hold the torch on them; open a door onto a lit street; carry light there |
| citizen_b (room) | **away**: Marta further than 14 m for 10 s, with Kurt beside them | lure her with a thrown bottle or a gunshot elsewhere; wound her; lead her off and double back; wait it out |
| citizen_c (room) | **weight**: 120 kg on the iron plate | Kurt (80) plus a heavy crate; five crates without him; anything heavy enough |
| citizen_d (dead end) | **blocked**: their one way in at least half filled | shove the heavy crates in; stack the light ones; anything solid |
| citizen_e (room) | **delivered**: their radio, hung 3.9 m up a house front a few cells off, brought to them | climb on a crate, barrel or cart and take it; knock it down with a thrown thing; shoot it down; then carry or throw it over |

The goals cover any means because the systems do:
- `Prop` is real physics: lifted, thrown, pushed, stacked.
- Anything thrown that lands hard calls `struck` on what it hit, the same hook as `shot`
  (weapons) and `melee_hit` (fists).
- Noise is a world event Marta hears.
- `WorldGoal.light_at` measures every light that actually reaches a point, the torch included.

Marta is bound by the same physics (`MartaHunter._lean_on_things`):
- She collides with furniture-layer props and leans into whatever is in her way: 380 N, or 620 N
  on Kurt's trail. A light crate slides; two heavy ones braced in a doorway hold.
- After 3.5 s held up, she slams it. Everything she's touching jumps, and the noise is as loud as
  noise gets.
- So a barricade buys time, not safety, and the slam tells everything nearby where she is.
- A citizen's goal latches once met, so her breaking in later doesn't undo the help.

Her map of the maze (`Maze47.nav_grid`) used to close every doorway. Two causes:
- The lintel over each door was counted as a floor-plan solid.
- Doorways are 1 m wide and centred between the grid's 0.5 m points, so with a 0.28 m wall
  margin no point fell inside one.

She could reach 2 of 120 cells. With both fixed she reaches all of them except the safe rooms,
which are closed to her on purpose. `tools/nav_check.gd` flood-fills her grid and reports what
she can reach, so this can't come back unnoticed.

The street clutter is all tools as well:
- Barrels: 35 kg, roll when knocked over.
- Sacks: 25 kg, carried, quiet when they land.
- Handcarts: 70 kg, shoved, and Kurt can stand on one.
- A dry fountain in the square: solid, so she paths round it.

Citizen E's radio hangs from an iron bracket at 3.9 m on a house front. It was on a 2.2 m shelf
first, but Kurt reaches 2.1 m from eye height (1.62 m), so he could take it from the floor and
there was no puzzle. Now it's out of reach from the cobbles and in reach from anything he stands
on, and it hangs in the open, so throws and shots still work.

The town's light is also measured:
- Lit windows spill warm light onto the cobbles. They're kept under the shadow threshold.
- Citizen A has a faint cold fill so they can be made out in the dark.
- Together these give about 0.9 of the 7 Citizen A wants. The test checks they don't solve it.

When all five are helped, 48's door opens. Each citizen sets `town_<id>` when helped.

## Placeholders

The citizens are bodies only. MakeHuman CC0 at PS1 budget: about 1,460 triangles and one 128 px
page each (`tools/people_pc/people_specs.py`, `make_psx_people.py`). They have generated voice
blips (`Sfx`, `v_citizen_*`).

Their names, who they are and every line they speak are for Ki or Jules. The dialogue entries are
in `data/dialogue/town.json` (`<id>_ask`, `_hint`, `_thanks`, `_after`), and each one is the
placeholder.

## Tests

`tools/town_test.gd` checks the following:
- There are five citizens, the town is woven through the grid, and the door starts locked.
- Every goal is met by one set of means.
- 48's door opens.
- On a fresh load, the same goals are met by other means: the torch instead of the lamp, crates
  without Kurt, shot down instead of knocked down.
- The radio is out of reach from the cobbles; on a crate, after a mantle, he takes it.
- Marta shoves a light crate out of her way. A real barricade holds her at first, then she slams
  it.
