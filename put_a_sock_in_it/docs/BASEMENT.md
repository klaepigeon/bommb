# The Basement (Chapter 2, optional)

Reached from the lobby's lift: once the lift runs (mains on, a good fuse in LIFT), the car has a
**B** button on the ground floor. It's its own level (`scripts/levels/basement.gd`,
`scenes/levels/basement.tscn`) with a loading card; the lift's **up** in the basement brings him
back to the ground floor, standing in the car with the doors opening, and the building restored
from its flags as at a checkpoint (its people restart their routines, by design). Dying down here
restarts the basement. Test: `tools/basement_test.gd`.

All writing here is placeholder (the photograph shows `Skills.PLACEHOLDER`).

## The place

| | Where | What |
|---|---|---|
| A | the lift (x 0..4, z 0..4) | the way in and out |
| B | the pump hall (x 4..16, z -4..8) | the tethered one's bolt in the middle; the pressure panel (north wall); the winch (east wall); the pump (south wall); the door to C |
| C | the boiler room (x 4..9, z 8..13) | no light at all, and only there in the dark (below) |
| D | the tunnel (x 16..34, z 0.8..3.2) | waist-deep until the pump's run; three hangers in the ceiling; his steps come back after him |
| E | the storeroom (x 34..38, z -1..5) | a fuse, two shells, a battery; a doorway south to F |
| F | the coal cellar (x 31..41, z 5..16) | four figures among the coal heaps; a box of pistol rounds and a child's shoe at the far end |

A pipe wrench lies by the hall's north wall (a tool: something to hit with).

## The new things in it

**The tethered one** (`scripts/ai/tethered.gd`, `Tethered extends Inhabitant`). Hunter-tall, on
a chain bolted to the floor, with the hunter's senses and blows. Everything it wants is pulled
back inside the circle of its chain; at the end of it, it strains (the links rattle) and can't
come on. A shove or a blow can't push it past the end either. The chain is drawn from the bolt to
its collar, slack along the floor or taut. 160 hp: it can be killed (a point: it feeds), or
reeled in.

**The hangers** (`scripts/ai/hanger.gd`). Blind things folded against the tunnel's ceiling, hung
by their ankles from a growth. A noise under one (within 0.9 m of the spot under it, further the
louder) and it drops the length of itself in a quarter of a second; whoever's under it is grabbed
(0.4 hurt, fear up). It hangs there 3.5 s, open to a blow or a shot (full damage down, 40% folded
up), then hauls itself back up over 2.5 s. Ways past: throw something under it (the bricks by the
tunnel), wait it out while it's down, shoot it, or wade past one that's already dropped. Wading,
his steps are louder (x1.5), so it's hard to sneak.

## The puzzles

- **The gauges.** Three valves (each a quarter-turn at a time, positions 0, 1, 2) and three gauges
  above them: A reads valves 1 + 2, B reads 2 + 3, C reads 1 + 3. Each dial has its green mark
  (A 2, B 3, C 3). All three in the green and the pressure lets go of C's door. The answer is
  (1, 1, 2). Each turn is a small noise. The middle valve is inside the tethered one's reach.
- **The chain.** The winch takes chain in: two turns, 4.5 m to 2 m (each 2.5 s, loud). Reeled in,
  it can't reach the middle valve. Or kill it.
- **The water.** The pump's handle is missing. It's in C, on the table, which is only there in the
  torch beam. Fitted and cranked, the tunnel drains over 8 s.

## Lab tricks, used in earnest

- **Dark** (C): no light; with the torch, only what the beam is on exists (the table, the chairs,
  the crank, a photograph), and is solid. Someone sits in one of the chairs, a chair nearer each
  time the beam leaves them.
- **Still** (F): four figures (the caretaker, the laundress, the rearranger, the cook) that move
  only while nothing sees them. Seen means in his view, not behind a heap or a pillar, and lit:
  within 6 m of one of the cellar's two lamps, or in the torch beam. Every 10 to 16 s the lamps sag
  over a second and a half and stay down for two and a half; while they're down only the torch
  holds them. Unseen they come at 2.4 m/s, and a new pose each time he looks back. One that
  reaches him knocks him down (0.3 hurt) and he wakes at the cellar door with them back where they
  began. They wait while he's outside. Taking the shoe ends them.
- **Late** (D): every step in the tunnel is heard again 2.5 s later, from where he took it.
  It's a noise again then (0.8 as loud): a hanger he's just gone under can drop behind him on his
  own step.

And in the lobby: in the lift between floors (the first ride, then sometimes), the car's bulb
browns out, something knocks three times on the roof of the car and walks off it.

## The new skill nodes

| Node | Tree | Cost | Needs | Does |
|---|---|---|---|---|
| Handy | Memory | 1 | Memory III | valves, winches and the pump go twice as fast (`work_speed`); the gauges show their numbers |
| Gills | Infection | 1 | Regrowth | water slows him a fifth as much (`wade_ease`), and wading makes no more noise than walking |

Points down here: the photograph and the shoe (memory), the tethered one and each hanger (it feeds).

## Flags

`bm_seen`, `bm_valves` [3], `bm_pressure`, `bm_leash`, `bm_crank`, `bm_crank_fitted`, `bm_drained`,
`bm_photo`, `bm_took_fuse|shells|battery|rounds`, `bm_shoe`, `bm_cellar_done`, `bm_dead_tethered`, `bm_dead_hanger0..2`;
`ch2_from_basement` (coming back up), `ch2_lift_knock`.
