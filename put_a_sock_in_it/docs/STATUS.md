# Status

What actually works, checked by the tools in `tools/` (run with
`xvfb-run godot --rendering-driver opengl3 --path . -s tools/<name>.gd`):

| Tool | Checks | Last result |
|---|---|---|
| `parse_all.gd` | every script compiles | 0 bad |
| `walkthrough.gd` | **plays the chapter like a person**: walks with the move key along routes planned on the flat's grid, turns to face things, presses interact only when the prompt is right, opens doors it walks into; reports where it gets stuck and what it's touching. Front door → Marta → waking → the jammed door → the wardrobe → the drawer and pistol → the balcony and back → the hole → copies A, B, C → 48 | 0 fails |
| `playthrough.gd` | the whole chapter beat by beat, with screenshots: knock, door, "Christ", seeing Marta, her lines, the throw, waking, Socko, the locked door, the wardrobe, cross-eyes, the pistol and firing it, the balcony, a random conversation, crawling in, the loading card, level 2's arrival, the encounter, the hunt, being caught and the restart, the exit and the card | 0 fails |
| `hunt_test.gd` | Marta (in copy B): hears and investigates, gives up, sees standing / not crouched at range, stunned by a bullet, hunts again more suspicious, searches and returns to patrol | 0 fails |
| `build_apk.sh` | exports and verifies the signed APK | signed |
| `basement_test.gd` | the basement: the chain and the winch, the gauges, the dark room's crank, the pump and the water, the hangers (a noise, a man under one, a shot), the late steps, the store, the wrench, the coal cellar's figures (unseen they come, seen they don't, the lamps sag, caught and reset, the rounds and the shoe), Handy and Gills, back up into the lobby's lift | 0 fails |
| `reach_test.gd` | Kurt's hand goes to what he uses: takes a brick, presses a valve, grips a door; not with a gun out | 0 fails |
| `build_pc.sh` | exports Windows and Linux (x86_64) to `dist/*.zip`; boots the Linux export headless through all five chapter levels | SMOKE OK |
| `pc_test.gd` | PC behaviour: no touch buttons unless touched, a key puts them away, focus loss pauses, F11 / Alt+Enter, the pause menu's Fullscreen box; field of view, resolution, frame cap, rebinding keys | 0 fails |
| `touch_test.gd` | stick walks, right-half drag looks, both at once, USE presses interact | 0 fails |
| `melee_test.gd` | through the real inputs: a punch shoves a loose thing; blows cost stamina; hold for a heavy blow; a hammer wears a hit at a time; a jar breaks into a shard he keeps; a chair breaks into a leg; throw; pistol drawn shoots, holstered punches; blows take Marta's poise, she comes for him, a heavy axe blow stuns her | 0 fails |
| `skills_test.gd` | the one pool and the lean; prerequisites; Memory nodes open the memory branches; Sinew, Lungs; telekinesis pulls a thing into his hand; the choice UI (greyed locked options, [Memory] / [Telepathy] tags, picking); telepathy; the skills screen; Breach through a cracked wall (not without it); the shove; Coup de Grace, and her coming back further along in the next copy | 0 fails |
| `flash_test.gd` | photosensitivity: renders the flickering scenes and counts brightness flashes per screen quadrant (WCAG general-flash rule, simplified) | 0 fails (≤ 1 flash/s) |
| `socko_view.gd`, `marta_view.gd`, `marta_stages.gd`, `scare_view.gd`, `hunter_pose.gd`, `landing_view.gd`, `note_view.gd`, `beauty.gd`, `title_shot.gd` | render characters, Marta's poses, the stairwell and doors, Sonya's note and fixed views for judging the look | |
| `flat48_test.gd` | Flat 48: the blocks, the note wall, LOBBY, the gun safe, the figures | 0 fails |
| `chapter2_test.gd` | the super's conversation five ways and what it leaves; maintenance, the breaker, the fuses, the lift, the boiler, the crowbar and hatch, the meat on the stairs, the bath; the inhabitants on their own; a checkpoint restoring the building; 27's door into the cathedral | 0 fails |
| `cathedral_test.gd` | the looping nave; the bells wrong and right; walking it backwards; meeting STIGMATA; the nail (hammer, three strikes), pulling the nails, leaving; the door ending the chapter | 0 fails |
| `skills2_test.gd` | the trees in Chapter 2: Read People, a point from the letters, the shove / Coup de Grace / Feed on an inhabitant, telepathy, Throw Voice, Shade, Regrowth, Locksmith, First Aid | 0 fails |
| `hide2_test.gd` | Chapter 2 hiding: the six wardrobes; seen getting in (dragged out); unseen (lost, unhurt); the listener and his held breath | 0 fails |
| `systems_test.gd`, `stability_test.gd` | the nerve, hiding, the torch battery; frame-to-frame stability (no flicker, no jitter) | 0 fails |
| `perf_view.gd` | draw calls / objects / triangles at spots in a level | cathedral ≤ 200 draw calls, lobby ≤ 262 |
| `bake_audio.gd` | synthesises every sound into `assets/audio/` | |

## Implemented

- Flat 47, the flesh maze, Flat 48, the lobby and the cathedral, with loading cards between them; the crawl cutscene runs into the load.
- The whole authored script for Flat 47, the maze encounter, and random conversations A, B, C
  (C's memory branch reads `Game.memories`).
- Kurt: walk, limited-stamina run, trained crouch, head bob, footsteps that make noise, carrying,
  turning over and throwing physics objects, interaction prompts.
- Socko on Kurt's left hand: holds (out, facing Kurt, at his forehead, low), arm lag when turning,
  emotions, gestures (recoil, tilt, nod, bounce, point, shake), mouth driven by his syllables,
  cross-eyed, idle eye wandering, the divided-attention glance at something he wants noticed.
- Marta seated (Flat 47) and hunting (level 2): patrol, investigate noise, chase on sight, search,
  stun when shot, catch -> restart from checkpoint.
- The stairwell (`Stairwell`): tiled floor, green dado and whitewash with grime and peeling,
  graffiti, the meter cabinet and its wires to a caged dying bulb, an iron rail over the well, the
  stair down jammed with furniture, a night window on the half-landing below; shared by both levels.
- Doors built as geometry (`DoorLeaf`): quilted leatherette front doors (47, 48) with studs,
  piping, peephole, locks and number plates; panelled painted interior doors (glazed where
  the export had glass); through the flat's material converter, so they flesh over in level 2.
- Sonya's note, half under her bed in Flat 47 (`NoteReader` shows readable paper; sets
  `flags.read_pembis`).
- Melee (docs/MELEE.md): Kurt's rigged right arm on screen (IK from the shoulder), jabs and
  haymakers, swinging anything he can pick up; twelve weapon classes with damage, reach, speed,
  shove, stamina cost, noise and durability; things break (glass into a shard, a chair into a leg);
  durability on the HUD; holstering the pistol for fists; throw on its own button. Marta's poise:
  flinches, and stuns when it's gone.
- Kurt's body when he looks down (coat, legs, shoes), walking and crouching with him.
- Two skill trees (docs/SKILLS.md): Memory (memory points from their things) and Infection (skill
  points from the flesh); a skills screen; powers on one button (telekinesis, a shove, telepathy)
  drawing on strain; Breach walls; Coup de Grace. Dialogue choices with [Memory] / [Telepathy]
  options (an example conversation, placeholder text only).
- The opening scare (docs/SCARE.md): murmuring before she's seen, silence when she is; dead
  still, head bowed under her hair; changes while Kurt isn't looking; her voice from under the
  hair; the head coming up and on too far, her good eye finding him; dead air while her jaw
  unhinges; the bulb popping and her at his face when the light comes back.
- Marta changes between sightings (`MartaSeated.stage` 0/1/2: the table, copy B, copy C) and
  Socko remarks on it each time; her empty chair after the blackout gets a comment too.
- Socko on Sonya's story: "This is the absolute height of literature!"
- Marta's voice (creaking fry, scream, cracks, sniffing, rattling breath) and animation: seated
  life and lunge; on her feet a dragging walk, scuttling chase, sniff and over-rotated head,
  listening crouch, slow tilt on meeting Kurt, reeling when shot.
- Pistol: 8-round magazine, 4 to start, 6 more in level 2; recoil, flash, hit marks, reload,
  inspection, every shot is a noise she hears.
- Doors (open, locked, blocked from outside), drawers, a pushable wardrobe, pickups, physics props
  whose landings are noises (distractions).
- Touch controls (multi-touch, resizable, fade-able, movable, saved), gamepad, keyboard and mouse
  through one input map. Pause menu with settings. Title with Continue / New game.
- Saving: a checkpoint at the start of each level (flags, inventory, pistol, memories).

## Fixed by the walkthrough (things teleporting tests never saw)

- The exported doors and drawers swung on screen but their collision never moved (their physics
  update was never switched on): the front door blocked the doorway open or shut.
- The landing wall's opening was centred on the door's hinge, not the doorway.
- Small loose things were put on the furniture layer (stopping Kurt) instead of underfoot.
- Doors left half open stood across the hall; they now open fully to the wall.
- Where Marta threw him was a pocket boxed in by furniture; he now lands on open floor.
- The pushed wardrobe slid into the only way out of the living room; it now goes into the corner.
- A disabled interaction box (the wardrobe's) still caught the crosshair, hiding "Crawl in".
- He couldn't step up anything (the balcony is 12 cm below the flat): he now steps up 30 cm.
- 25 cm rubble and overhead debris no longer block; he shoves loose chairs he walks into.

## Look (third pass)

- **The flat** is the JS version's apartment (`ExportedFlat`): its textures, painted relief and
  roughness through `shaders/world.gdshader` (unfiltered, vertex-snapped, specular calmed so it
  doesn't sparkle on a phone); collision and footstep surfaces from its room plan; its lights as
  Fittings, switched on only near Kurt (the phone renderer lights a mesh with at most 8); its
  doors, drawers and 145 loose things given behaviours (their descriptions kept).
- **Marta** is the old model: the grin, the teeth, the slid eye, the mould, the coral through her
  and the chair. The hunter is the same model standing (`MartaSeated.new(true)`).
- **Kurt's hand** (the old arm) reaches for her face across the table.
- **Level 2** is the same flat, blue like the hole, with `flesh` turned up in the shader: paint and paper with meat
  coming through, veins, wet, breathing; plus strands, lumps, coral, goo and pulsing glands.
- Every procedural box used to be inside out (wound the wrong way for Godot): fixed.

## Atmosphere (proof of concept / tech)

- **Screen** (`shaders/post.gdshader`, `Fx`): grain heavier in the shadows, vignette, 15-bit
  colour with ordered dither, colour fringing, colour drain, picture tearing, a concussed double
  image, a heartbeat at the edges, a colour wash. Driven by the story (the grab tears the picture
  and slows time; waking is doubled and drained, clearing over 16 s; the hole goes blue) and by
  Marta's distance in the flesh flat. Off in Pause > Film effects.
- **Light** (`Fitting`): each fitting has a character (old bulb, dying, fluorescent strike and
  stutter with its buzz, candle, TV, the flesh's shared heartbeat); the building's supply sags
  now and then and every mains light dims together; fixtures glow with their light; wall
  switches; shadows from her lamp (the coral up the wall), the landing bulb, the torch.
- **Torch** (F / RB / LIGHT): shadowed, its beam visible in the dust, swinging a little behind
  the view; it fails as Marta gets close, and she can see it from further away.
- **Air** (`Air`): dust that only shows where light falls; visible light cones.
- **Sound** (`Sfx`, baked by `tools/bake_audio.gd` into `assets/audio/`): a reverb bus sized per
  level, walls muffle what's behind them, footsteps per floor (wood with creaking boards, lino,
  tile, concrete, rug, flesh), Kurt panting after a run, and an ambience director: drips, the
  fridge, the fluorescent buzz, the receiver off the hook, the TV hiss, flies round Marta,
  someone walking about upstairs, the pipes (knock on the radiator: something answers), the
  building groaning, a siren far off, wind in her papers moving the curtains. In the flesh:
  a heartbeat that rises as she nears, whispers and groans behind the walls, knocking at her
  front doors (try one: something knocks back), goo dripping from the glands.
- **Dressing**: curtains, radiator, telephone, a clock stopped at 4:17, photographs (one frame
  empty), TV snow, the icon's red lamp; in the flesh, her wallpaper giving way to meat the
  deeper you go, ribs over the corridors, veins up the walls, strands from the ceiling, goo.
- **Title**: a live scene: Socko on a hand under a dying bulb, looking about, and at you.

## Partially implemented / placeholder

- **Writing.** Every placeholder ("neenor neenor…") is the authors' to write. That covers the Memory nodes' texts, Flat 48, and some of Flat 47. Chapter 2's and 27's lines are drafts in the script's voice, for Jules and ki to rewrite.
- **Voices** are synthesised babble under subtitles, not recordings. Every sound is synthesised and baked.
- **Kurt's body:** his right hand now reaches for what he uses (`Hands.reach`: a grip and push on doors, a grip and pull on drawers, fingers closing on what he takes, a flat press on switches, valves and buttons), but there is no full-body animation for climbing, crawling or ladders.
- **Inhabitants' faces:** they're masks (docs/PEOPLE.md). The jaw moves with speech, but there's no lip shape.
- Marta can't be killed outright, by design: she reforms in the next copy.

## Android

`dist/PutASockInIt.apk` (arm64 + armv7, OpenGL ES 3, signed; `tools/build_apk.sh`). Built and
its signature verified here; **not yet run on a phone** (no device in this environment).

## Flat 48

Built (docs/FLAT48.md): the maze's end leads into it. The draft flat, the blocks and the note wall,
Papa's gun safe and the sawn-off, and the three figures and their mannequins. Every line and tag is
a placeholder. Once every name has been tried, LOBBY appears on the wall; carried back across the landing
to 47's balcony and stuck on "outside", outside becomes the building's lobby, and Chapter 2.
`tools/flat48_test.gd`: 0 fails.

## The Lab (development only)
- A hub and six experiments: Still (figures that move only unseen, honest sight checks, lamp sags and the torch), Through (both doorways open on the same room, seamless, with someone one room along), Breath (a meat room that closes in while he stands still: shaders/breath.gdshader). The first three: reached from the title's Lab (dev) button in debug/--dev builds only: AI Sandbox (spawn any inhabitant, toggle hostility, lights, time, freeze), Echo (a dark maze seen only by sound, a blind listener hunting it), Mirror (a reflected camera and render layers: a figure only in the mirror, Kurt with no reflection). See docs/LAB.md; tools/lab_test.gd passes.
- tools/parse_all.gd now walks every folder under scripts/ (it used to miss chapter2/, ai/ and lab/).

## The Basement (optional, Chapter 2)

docs/BASEMENT.md: the lift's B button. Two new kinds of thing (the tethered one on its chain, the
hangers in the tunnel ceiling), three puzzles (the gauges, the winch, the pump and the water), the
Lab's Dark and Late used in earnest, a scare in the lobby lift, two new skill nodes (Handy, Gills).
Placeholder writing.

## Known issues

- Test runs report a few leaked ObjectDB instances and resources at exit (they quit mid-level). This is harmless.
- **Not yet played by hand, and not on a phone.** That's everything from Flat 48 on.
- The cathedral shows about 100k triangles from the narthex, most of them the 17 bodies hanging in the vault (on coarser LODs). It needs measuring on a phone.

## Chapter 2: The Lobby, and Flat 27

The lobby: docs/CHAPTER2.md and docs/DIALOGUE.md. It's entered from the lobby that 47's balcony
becomes. It has:

- the three-floor building, and the ten inhabitants with their own objectives (biomechanical, PS1-style models with coral through all of them; docs/PEOPLE.md)
- the super's conversation: five approaches, with consequences that last
- the lift, fuses, mains, boiler, ladder, vent and meat puzzles, with more than one way past each
- the wife's story, told through the environment
- Socko's suggestions and his anger
- Kurt's health
- hiding in six wardrobes (see the Hiding section in CHAPTER2.md)
- the dark Chapter 2 sound
- the developer overlay

Flat 27 (docs/CATHEDRAL.md) is the impossible cathedral: the looping nave, and the bells or the
backwards way through it. STIGMATA asks for the last nail. Drive it, take him down, or leave. The
chapter ends through the door behind the altar, and the demo's end screen says what Kurt did.

The skill trees (docs/SKILLS.md) share one pool of points. The powers work on the inhabitants, and
points are earned in the lobby and in 27.
