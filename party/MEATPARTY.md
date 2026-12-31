# MEAT PARTY (PC): the restart

This folder is MEAT PARTY rebuilt on a fork of **Super Tux Party** (Godot, GPL-3), a finished
open-source Mario Party-like. It gives us the party-game structure from day one: lobby,
turn order, dice, board movement and junctions, items and a shop, a host character, the
minigame information screen with a **try (practice) mode**, minigames by type (free-for-all,
2v2, 1v3, duel), rewards screens, local players on keyboard and controllers, AI with
difficulties, and online play through its own server. The old MEAT PARTY (Android) is still
in the repository root, untouched.

**Licence.** The code here is GPL-3 (`licenses/LICENSE`): the game can be sold, but its
source has to be published with it. Super Tux Party's own art has mixed licences
(`licenses/LICENSE-ART.md`); everything we add goes in `assets_mp/` (free assets, see
`ASSETS_MP.md`) and our own code in `meat/`, `tools_mp/`.

**Running it.** Godot 4.7 (the project was made for 4.2; it opens and runs in 4.7) and
**Blender** installed (several models are .blend files Godot imports through Blender: set
Editor Settings > FileSystem > Import > Blender path). Open `project.godot`, press F5.
Headless checks: `godot --headless --import`, then `tools_mp/play_probe.tscn` (starts a real
match with AI and screenshots it).

## What Super Tux Party gives us, and what it becomes

| Super Tux Party | MEAT PARTY |
|---|---|
| Sara, the host who explains things | THE CALLER (silent: he gestures; the minigame screens explain) |
| cookies (currency) | TEETH |
| cake (bought at a moving spot) | DEAD RATS |
| boards as plugins (`plugins/boards/`) | MURDERLAND, built as a board plugin, with the Control System's machines as board events |
| characters as plugins (`plugins/characters/`) | the meat puppets (Quaternius base characters + the shared animation library, see ASSETS_MP.md) |
| minigames as plugins, info screen + try mode | the MEAT PARTY minigames ported one by one; Super Tux Party's own ones reskinned meanwhile |
| items and the shop | MEAT PARTY's items, black market |
| rewards screens | results, then rewards, then the return to the board |
| (nothing) | deaths and ghosts, cheating and suspicion, the Cage, THE SEARCH, ORGAN TRAIL, the escape room |

## Order of work
1. **Rebrand**: title, menus, fonts (`assets_mp/fonts`), palette, the Caller replacing Sara.
2. **Currency and the goal**: Teeth and Dead Rats.
3. **MURDERLAND board** (plugin) with Poly Haven / ambientCG materials, then its machines.
4. **The meat puppets** as characters (needs the Quaternius packs downloaded).
5. **Deaths, ghosts and the death animations**, then cheating/suspicion, THE SEARCH.
6. **Minigames**, ported one at a time, each through Super Tux Party's info/try screen.

## Where it stands

**Boards.** ROT VALLEY (Super Tux Party's KDE Valley, reskinned: dead ground, a red lake,
graves; the Skinned Dragons sometimes drop you) and MURDERLAND. Both extend
`meat/meat_board.gd` (MeatBoard): the host's lines, deaths with blood, **ghosts** (green,
floating; a ghost's turn is scavenge / haunt the leader / pay 15 TEETH to come back; the
resurrection squares bring one back) and the Lazarus Rat.

**Items.** Bone Dice (1-9), Meat Cleaver, Lazarus Rat, Butcher's Hook, plus Super Tux Party's
dice, Lucky Seven and the rat trap (reworded).

**Minigames** (`plugins/minigames/<id>/game.gd`, each a `MeatArena`, `meat/minigame/`):

| game | format | from |
|---|---|---|
| MEAT GRINDER, FLOOR IS MEAT, THE LAST SEAT, RUN FOR YOUR LIFE, SPIN CYCLE | FFA | first MEAT PARTY |
| HOT POTATO, HOOK LINE AND SINKER, DEAD WEIGHT | FFA | first MEAT PARTY |
| PICK YOUR POISON, THE CONSENSUS (choices are places to stand) | FFA | first MEAT PARTY |
| HUMAN SHIELD, BETTER TOGETHER, TUG OF WAR | 2v2 | first MEAT PARTY |
| THE CONTROLLER, WRONG ANSWERS ONLY | 1v3 | first MEAT PARTY |
| LAST MAN BREATHING | duel | first MEAT PARTY |
| CONFESSION (secret answers on the pick menu) | FFA | first MEAT PARTY |
| DON'T PRESS IT | the Butcher's / GNU's co-op | first MEAT PARTY |
| ORGAN TRAIL (surgeon and patient) | 2v2 | first MEAT PARTY |
| THE SEARCH (a race that's a trust test: lay the scraps down and everyone gets a DEAD RAT) | FFA | first MEAT PARTY |
| BONE SAW | FFA | new |
| CLEAVER RAIN | FFA, duel, 2v2 | new |

The survival ones (floor is meat, run for your life, spin cycle, bone saw, cleaver rain) also
play as the Butcher's and GNU's solo/co-op games. Super Tux Party's own twelve minigames are
still in the rotation, renamed (SKULL BOWLING, ESCAPE FROM THE FAT, OFF THE SLAB...) and put
through `meat/minigame/rot_grade.gd` (dark red grade, fog, grain, vignette); their models
and textures are still their own.

Secret choices: `open_menu(prompt, options)` in MeatArena puts a row of cards on screen;
each human picks with left/right and ACTION, bots answer through `ai_pick`, and
`on_menu_done()` fires when everyone's in.

How a port works: the scene is Root + Player1..4 (`tools_mp/make_meat_minigame.py` writes
it, the info JSON and the wording); `game.gd` overrides MeatArena's hooks (`build`,
`server_tick`, `client_tick`, `hz_state`/`apply_hz`, `ai`, `ground_at`, `drift`,
`on_action`, `winner_team`...). Each puppet is moved by whoever controls it; the server's
copy runs hazards and decides deaths. Test one with bots:
`tools_mp/mg_probe.sh <id> <outdir> [FFA|2v2|1v3|Duel|NolokCoop] [secs]`.

**The Cage.** Red squares are punishments: the Cage (a tumble of dice over the player) picks
a broken finger (-2 to two rolls), the collection plate, a dose (-1 to three rolls), the
drain (TEETH to whoever's last) or, rarely, death. PICK YOUR POISON's drinks also stay with
you as roll modifiers. (Debug: `MP_ALL_RED=1` makes every square a red one.)

**Not ported yet:** cheating and suspicion (the Caller watching, getting caught), the
roulette encounter as a minigame (it's a board event on MURDERLAND), injuries as lasting
body damage (they're roll penalties for now). Female and second-library animations still
need retargeting.
