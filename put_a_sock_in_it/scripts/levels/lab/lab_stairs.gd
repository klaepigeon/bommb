extends Level
## The Lab: STAIRS (docs/LAB.md). An experiment: a stairwell where the floor numbers don't add up.
## Five floors of a switchback stair are built, the same each time; arriving at the landing above
## (or below) puts him back on the middle one, seamlessly, and the numbers painted on the walls
## move on by the stair's own rules:
##   up:   one more, except that above 8 is 1 again
##   down: one less (never below 0), except that below 5 is 9
## The door out is on floor 9, and 9 is only ever below him. You can see the numbers above and
## below from the half-landings, so the rule can be worked out.

const H := 3.0                   # floor to floor
const FLOORS := [-2, -1, 0, 1, 2]
const GOAL := 9
var n := 1                      # the number on the middle floor (the one he's on)
var climbs := 0                 # (moves: the test reads them)
var _labels := {}               # physical floor -> [Label3D]
var done := false

static func up(v: int) -> int: return 1 if v >= 8 else v + 1
static func down(v: int) -> int: return 9 if v == 5 else maxi(0, v - 1)

## The number on physical floor `f` (relative to the one he's on).
func number(f: int) -> int:
	var v := n
	for i in absi(f): v = up(v) if f > 0 else down(v)
	return v

func build() -> void:
	add_to_group("level")
	var e := env.environment
	e.ambient_light_color = Color("2a2a26"); e.ambient_light_energy = 0.45
	e.fog_density = 0.05
	var wall := Tex.mat("stairwell", 1.0)
	var conc := Tex.mat("concrete", 0.6)
	for f in FLOORS: _floor(f, wall, conc)
	# the shaft's walls, top to bottom
	var y0: float = FLOORS[0] * H - 0.2
	var y1: float = (int(FLOORS.back()) + 1) * H
	var hh: float = y1 - y0
	Build.box(world, Vector3(3.25, y0 + hh * 0.5, -0.1), Vector3(6.9, hh, 0.2), wall)
	Build.box(world, Vector3(3.25, y0 + hh * 0.5, 4.1), Vector3(6.9, hh, 0.2), wall)
	Build.box(world, Vector3(-0.1, y0 + hh * 0.5, 2.0), Vector3(0.2, hh, 4.4), wall)
	Build.box(world, Vector3(6.6, y0 + hh * 0.5, 2.0), Vector3(0.2, hh, 4.4), wall)
	Build.box(world, Vector3(3.25, y0 - 0.1, 2.0), Vector3(6.9, 0.2, 4.4), conc)
	Build.box(world, Vector3(3.25, y1 + 0.1, 2.0), Vector3(6.9, 0.2, 4.4), conc)
	_relabel()
	player.position = Vector3(1.0, 0, 1.0)
	player.set_view(-PI * 0.5, 0.0)
	socko.visible = true

func _floor(f: int, wall: Material, conc: Material) -> void:
	var y := f * H
	# the landing (x 0..2) and the half-landing (x 5..6.5) at the turn
	Build.box(world, Vector3(1.0, y - 0.1, 2.0), Vector3(2.0, 0.2, 4.0), conc)
	Build.box(world, Vector3(5.75, y + H * 0.5 - 0.1, 2.0), Vector3(1.5, 0.2, 4.0), conc)
	# up: along z 0..2 from the landing to the half-landing; then back along z 2..4 to the next
	_flight(Vector3(2.0, y, 1.0), Vector3(5.0, y + H * 0.5, 1.0), conc)
	_flight(Vector3(5.0, y + H * 0.5, 3.0), Vector3(2.0, y + H, 3.0), conc)
	# the rail between the flights
	Build.box(world, Vector3(3.5, y + H * 0.5 + 0.2, 2.0), Vector3(3.0, 0.06, 0.06), Tex.mat("gunmetal", 1.0), false)
	Build.box(world, Vector3(3.5, y + H * 0.25, 2.0), Vector3(3.0, H * 0.5 + 0.4, 0.08), Tex.mat("gunmetal", 1.0))
	# the light, the door, and the number, big, on the wall facing the stair
	LabKit.lamp(world, Vector3(1.0, y + 2.6, 2.0), Color("ffd9a8"), 1.0, 5.0)
	Build.box(world, Vector3(0.02, y + 1.05, 3.0), Vector3(0.06, 2.1, 0.95), Tex.mat("door_padded", 1.0), false)
	var big := LabKit.label(world, Vector3(0.03, y + 1.6, 1.2), PI * 0.5, "?", 220, Color(0.85, 0.82, 0.7))
	var mid := LabKit.label(world, Vector3(6.48, y + H * 0.5 + 1.4, 2.0), -PI * 0.5, "?", 90, Color(0.75, 0.72, 0.6))
	_labels[f] = [big, mid]
	var ff := f
	var u := Use.make(world, Vector3(0.2, y + 1.05, 3.0), Vector3(0.4, 2.1, 1.0),
		func(): return "Out (back to the Lab)" if number(ff) == GOAL else "Locked",
		func(_p):
			if number(ff) == GOAL: done = true; Game.change_level("lab", {"card": false, "fade": 0.5})
			else: Sfx.play("door_rattle", -4.0))
	u.name = "Door%d" % (f + 2)

## A flight: visible steps, and a smooth ramp underneath to walk on.
func _flight(a: Vector3, b: Vector3, m: Material) -> void:
	var steps := 10
	var d := b - a
	for i in steps:
		var k := (i + 0.5) / steps
		var top := a.y + d.y * (i + 1) / steps
		var hgt := d.y / steps + 0.3
		Build.box(world, Vector3(a.x + d.x * k, top - hgt * 0.5, a.z), Vector3(absf(d.x) / steps, hgt, 2.0), m, false)
	var sb := StaticBody3D.new(); world.add_child(sb)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new()
	var run := absf(d.x)
	sh.size = Vector3(Vector2(run, d.y).length(), 0.1, 2.0); cs.shape = sh; sb.add_child(cs)
	sb.position = (a + b) * 0.5 + Vector3(0, -0.05, 0)
	sb.rotation.z = atan2(d.y, d.x)
	sb.set_meta("surface", "concrete")

func _relabel() -> void:
	for f in _labels:
		var t := str(number(f))
		for l in _labels[f]: (l as Label3D).text = t

func _process(delta: float) -> void:
	super._process(delta)
	if cutscene or done: return
	var p := player.global_position
	if p.x > 2.0: return            # only on a landing
	if p.y > H - 0.4:
		n = up(n); climbs += 1
		player.global_position.y -= H
		_relabel()
	elif p.y < -H + 0.4:
		n = down(n); climbs += 1
		player.global_position.y += H
		_relabel()

func begin() -> void:
	set_cutscene(false)
	await Game.fade(0.0, 0.6)
	hud.hint("The way out is on floor 9.", 6.0)
