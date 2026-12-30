extends Level
## The Lab: DARK (docs/LAB.md). An experiment: a room that's only there in the dark. With the
## lamps on it's an empty box. Off, the torch finds furniture, a door that wasn't there and
## someone sitting; only what's in the beam is there at all (you walk into a table you can see,
## not one you can't). The one sitting moves one chair nearer each time the beam leaves them.
## The way out is the door that's only there in the dark.

const SIZE := 10.0
const CHAIRS := [Vector3(-3.4, 0, -3.6), Vector3(3.2, 0, -2.4), Vector3(-3.0, 0, 1.2), Vector3(1.6, 0, 0.6), Vector3(-1.0, 0, 2.8)]
var lamps_on := true
var _lamps: Array = []
var things: Array = []          # [{node, at (Vector3), solid (CollisionShape3D or null)}]: the dark set
var sitter: FleshBody
var chair_i := 0                # which chair they're in
var _was_lit := false           # the beam was on them last frame
var door_found := false
var done := false

func build() -> void:
	add_to_group("level")
	var e := env.environment
	e.ambient_light_color = Color("1c1a18"); e.ambient_light_energy = 0.25
	e.fog_density = 0.02
	LabKit.room(world, Vector3.ZERO, SIZE, SIZE, 3.0, Tex.mat("wallpaper_bed", 1.0), Tex.mat("parquet", 1.5))
	for p in [Vector3(-2.5, 2.8, -2.5), Vector3(2.5, 2.8, 2.5)]:
		_lamps.append(LabKit.lamp(world, p, Color("ffe2b8"), 1.5, 9.0))
	# the switch, by the way in
	Build.box(world, Vector3(1.2, 1.3, SIZE * 0.5 - 0.02), Vector3(0.1, 0.15, 0.05), Tex.mat("enamel", 1.0), false)
	var sw := Use.make(world, Vector3(1.2, 1.3, SIZE * 0.5 - 0.2), Vector3(0.4, 0.4, 0.3),
		func(): return "Lights off" if lamps_on else "Lights on", func(_p): set_lamps(not lamps_on))
	sw.name = "Switch"
	LabKit.portal(world, Vector3(0, 0, SIZE * 0.5 - 0.05), PI, "LAB", "lab")
	# the dark set: a table, a wardrobe, chairs, and the door in the far wall
	_thing(Vector3(0.6, 0.38, -1.0), Vector3(1.6, 0.76, 0.9), Tex.mat("wood", 1.0))
	_thing(Vector3(-SIZE * 0.5 + 0.35, 1.0, -1.5), Vector3(0.6, 2.0, 1.4), Tex.mat("wood", 1.0))
	_thing(Vector3(SIZE * 0.5 - 0.4, 0.45, 2.0), Vector3(0.7, 0.9, 1.8), Tex.mat("fabric", 1.0))
	for c in CHAIRS:
		_thing(c + Vector3(0, 0.23, 0), Vector3(0.45, 0.46, 0.45), Tex.mat("wood_light", 1.0))
		_thing(c + Vector3(0, 0.75, -0.2), Vector3(0.45, 0.6, 0.06), Tex.mat("wood_light", 1.0), false)
	var door := _thing(Vector3(0, 1.05, -SIZE * 0.5 + 0.06), Vector3(1.0, 2.1, 0.08), Tex.mat("door_padded", 1.0), false)
	door.node.name = "DarkDoor"
	var u := Use.make(world, Vector3(0, 1.05, -SIZE * 0.5 + 0.25), Vector3(1.0, 2.1, 0.4),
		func(): return "Through (back to the Lab)" if _shows(door) else "",
		func(_p): done = true; Game.change_level("lab", {"card": false, "fade": 0.5}))
	u.name = "Out"
	sitter = FleshBody.new({"model": "caretaker", "height": 1.7})
	world.add_child(sitter); sitter.snap = 20.0
	sitter.pose = {"hip_l": Vector3(-1.5, 0, 0), "hip_r": Vector3(-1.5, 0, 0), "kn_l": Vector3(1.5, 0, 0), "kn_r": Vector3(1.5, 0, 0), "head": Vector3(0.5, 0, 0)}
	_seat(0)
	player.position = Vector3(-1.2, 0, SIZE * 0.5 - 1.2)
	player.set_view(0.0, 0.0)
	socko.visible = true
	set_lamps(true)

func _thing(at: Vector3, size: Vector3, m: Material, solid := true) -> Dictionary:
	var mi := Build.box(world, at, size, m, solid)
	var cs: CollisionShape3D = null
	if solid:
		for n in mi.find_children("*", "CollisionShape3D", true, false): cs = n; break
	var d := {"node": mi, "at": at, "solid": cs}
	things.append(d)
	return d

func _seat(i: int) -> void:
	chair_i = i
	var c: Vector3 = CHAIRS[i]
	sitter.position = c + Vector3(0, -0.25, 0.05)
	sitter.rotation.y = atan2(-(player.position - c).x, -(player.position - c).z)

func set_lamps(on: bool) -> void:
	lamps_on = on
	Sfx.play("switch", -6.0)
	for l in _lamps: (l as OmniLight3D).light_energy = 1.5 if on else 0.0

## In the torch's beam (and the lamps off): the only way any of it is there.
func in_beam(pt: Vector3) -> bool:
	if lamps_on or not player.torch_on or not player.torch or player.torch.light_energy < 0.3: return false
	var t: Node3D = player.torch
	var d := pt - t.global_position
	return d.length() < 12.0 and (-t.global_transform.basis.z).dot(d.normalized()) > cos(deg_to_rad(20.0))

func _shows(d: Dictionary) -> bool:
	return bool(d.node.visible)

func _process(delta: float) -> void:
	super._process(delta)
	if cutscene or done: return
	for d in things:
		var on := in_beam(d.at)
		d.node.visible = on
		if d.solid: (d.solid as CollisionShape3D).disabled = not on
	var lit := in_beam(sitter.global_position + Vector3(0, 0.9, 0))
	sitter.visible = lit
	if lit and not door_found and _shows(things.back()): door_found = true
	# the beam's just left them: when it comes back they're a chair nearer
	if _was_lit and not lit:
		var me := player.global_position
		var best := chair_i
		for i in CHAIRS.size():
			if i != chair_i and (CHAIRS[i] as Vector3).distance_to(me) < (CHAIRS[best] as Vector3).distance_to(me): best = i
		if best != chair_i:
			_seat(best)
			Sfx.play_at("creak", CHAIRS[best], -8.0, 0.8)
	_was_lit = lit

func begin() -> void:
	set_cutscene(false)
	await Game.fade(0.0, 0.6)
	hud.hint("An empty room. It's only there in the dark: the switch is by the door. %s: torch." % Game.key_name("torch"), 6.0)
