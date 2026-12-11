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
