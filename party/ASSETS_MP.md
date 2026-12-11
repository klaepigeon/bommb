# MEAT PARTY: free asset library

Everything here is free to use in a commercial game. **CC0** means public domain: no credit
required (crediting is still nice). Fonts are SIL OFL or Apache 2.0 (free to use and ship;
keep the licence file next to the font). This file lists what is already in the project
(`assets_mp/`) and what still has to be downloaded by hand in a browser (those sites don't
allow scripted downloads).

> Super Tux Party's own art (`assets/`, `plugins/`) has mixed licences, some needing credit or
> share-alike: see `licenses/LICENSE-ART.md`. Our own additions live in `assets_mp/` so the two
> never mix.

## Already in the project (`assets_mp/`)

| Folder | Source | Licence | What | Use in MEAT PARTY |
|---|---|---|---|---|
| `polyhaven/textures/` | [Poly Haven](https://polyhaven.com) | CC0 | 26 PBR materials at 1K (colour, normal, roughness, ARM): laminate_floor_02, wood_table_001, concrete_floor_worn_001, wood_table_worn, painted_plaster_wall, marble_01, metal_plate, weathered_brown_planks, green_metal_rust, wood_cabinet_worn_long, rust_coarse_01, white_plaster_02, rusty_metal_02, concrete_floor_02, floor_tiles_06, granite_tile, wood_floor_deck, weathered_planks, concrete_layers_02, cracked_concrete_wall, rusty_metal_04, stone_tiles_02, rustic_stone_wall_02, large_floor_tiles_02, grey_plaster, floor_tiles_02 | the slaughterhouse: rusted metal, dirty tile, concrete, grates |
| `polyhaven/hdris/` | Poly Haven | CC0 | 8 HDR skies/interiors at 1K: abandoned_hall_01, burnt_warehouse, abandoned_tiled_room, boiler_room, concrete_tunnel_02, abandoned_factory_canteen_02, abandoned_factory_canteen_01, abandoned_games_room_01 | lighting and reflections for the venue, the board, arenas |
| `polyhaven/models/` | Poly Haven | CC0 | 30 glTF models at 1K: sofa_02, Lantern_01, wine_bottles_01, Barrel_01, sofa_03, chess_set, modern_arm_chair_01, rubber_duck_toy, Sofa_01, outdoor_table_chair_set_01, treasure_chest, GreenChair_01, Ottoman_01, cannon_01, plastic_monobloc_chair_01, ArmChair_01, Rockingchair_01, boombox, brass_candleholders, SchoolChair_01, baseball_01, wooden_crate_01, Barrel_02, wine_barrel_01, mid_century_lounge_chair, barrel_03, BarberShopChair_01, WoodenChair_01, painted_wooden_chair_01, wooden_lantern_01 | props: knives, barrels, chairs, lanterns, cake, the party clutter |
| `ambientcg/` | [ambientCG](https://ambientcg.com) | CC0 | 18 PBR materials at 1K: Metal064, Metal063, Tiles141, Tiles143, Concrete049, Concrete048, Fabric087, Fabric086, Paper006, Paper005, Leather037, Leather038, Plastic013A, Plastic010, Chainmail004, Chainmail001, Fence007A, Fence008A | more surfaces: metal, tiles, concrete, fabric, paper, leather, plastic, chainmail, fences |
| `fonts/` | [Google Fonts](https://fonts.google.com) | OFL / Apache | Creepster, Nosifer, Butcherman, Eater, Rubik Wet Paint (horror display); Bangers, Luckiest Guy (party display); Special Elite, IM Fell English (+SC) (LAST CALL's typewriter and print faces) | titles, banners, HUD |
| `opengameart/sfx/` | [OpenGameArt](https://opengameart.org) | CC0 (checked per page) | ~880 sound effects (OGG): squish/splat (gore), 100 CC0 SFX x2, 50 retro synth SFX, OwlishMedia's impact pack (metal, ceramic, dull hits), sound effects packs 1-2, GUI clicks | gore, hits, footsteps, machines, menus |
| `opengameart/music/` | OpenGameArt | CC0 | 6 loops: Creepy, Horror Loop, Creepy Ambient Loop, Ambient Horror Track 01, Awestruck, Carnival Rides | the venue, the board at night, menus |

Each folder has a `SOURCES.tsv` with the page every asset came from.

## Download by hand (browser), then drop into `assets_mp/`

All CC0 unless marked. These are the best fits for this game; each needs a click on its page.

**Characters and animation (the meat puppets, the full-size characters)**
- Quaternius, [Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html) + [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) + [Library 2](https://quaternius.com/packs/universalanimationlibrary2.html): rigged humans with a large shared animation set. The best base for the puppets.
- Quaternius, [Animated Zombie](https://quaternius.com/packs/animatedzombie.html), [Ultimate Monsters](https://quaternius.com/packs/ultimatemonsters.html)
- KayKit, [Skeletons](https://kaylousberg.itch.io/kaykit-skeletons), [Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) (rigged, animated; check the page's licence line)
- Kenney, [Mini Characters](https://kenney.nl/assets/mini-characters), [Animated Characters](https://kenney.nl/assets/animated-characters-1)
- [Mixamo](https://www.mixamo.com) (free with an Adobe account; not CC0: free to use in games, not to resell as assets): any animation, retargeted to the puppets.

**The venue, the board, the props**
- KayKit, [Halloween Bits](https://kaylousberg.itch.io/halloween-bits), [Mini-Game Variety Pack](https://kaylousberg.itch.io/kay-kit-mini-game-variety-pack), [Restaurant Bits](https://kaylousberg.itch.io/restaurant-bits)
- Kenney, [Graveyard Kit](https://kenney.nl/assets/graveyard-kit), [Food Kit](https://kenney.nl/assets/food-kit), [Furniture Kit](https://kenney.nl/assets/furniture-kit), [Board Game Pack](https://kenney.nl/assets/boardgame-pack), [Holiday Kit](https://kenney.nl/assets/holiday-kit)
- Quaternius, [Zombie Apocalypse Kit](https://quaternius.com/packs/zombieapocalypsekit.html), [Ultimate Food](https://quaternius.com/packs/ultimatefood.html) (the meat), [Ultimate Furniture](https://quaternius.com/packs/ultimatefurniture.html), [Junk Food](https://quaternius.com/packs/junkfood.html)
- 3Dexter, [Retro Horror Item Kit](https://3dexter.itch.io/retrohorrorkit) (PSX-style horror props)

**UI and PC controls**
- Kenney, [Input Prompts](https://kenney.nl/assets/input-prompts): keyboard, mouse, Xbox/PlayStation/Switch button art for the controls screens.
- Kenney, [UI Pack](https://kenney.nl/assets/ui-pack), [Particle Pack](https://kenney.nl/assets/particle-pack) (blood, smoke, sparks sprites)
- [game-icons.net](https://game-icons.net): 4000+ icons for items and spaces (CC BY 3.0: credit required).

**Audio**
- Kenney, [Interface Sounds](https://kenney.nl/assets/interface-sounds), [Impact Sounds](https://kenney.nl/assets/impact-sounds), [Casino Audio](https://kenney.nl/assets/casino-audio) (dice, chips: the board), [Music Jingles](https://kenney.nl/assets/music-jingles) (win/lose stings)
- [Sonniss GDC game-audio bundles](https://sonniss.com/gameaudiogdc): gigabytes of pro sound effects, royalty-free, no credit (read its licence page: no AI training).
- [Freesound](https://freesound.org) with the CC0 filter (needs a free account).
- OpenGameArt, [Dark Carnival](https://opengameart.org/content/dark-carnival) (CC BY 3.0: credit "Machine"): the creepy fairground the venue needs.

## Rules for adding assets
1. CC0, OFL/Apache, or CC BY (then credit it in `CREDITS_MP.md`). Never "free for personal use" or anything non-commercial.
2. Put it under `assets_mp/<source>/`, add its page to that folder's `SOURCES.tsv`.
3. Super Tux Party's GPL covers the code; it doesn't change an asset's own licence.
