extends Level
## The Lab: LONG (docs/LAB.md). An experiment: a corridor that's longer walking one way than the
## other. Built 40 m long of identical 5 m bays (the same doors, the same lamp, the same stain),
## with fog thick enough that you never see more than about two bays. Going out (west to east)
## it lets you skip: once he's two bays from the start it moves him four bays on, so the way out
## is 20 m. Coming back it holds you: two bays from the end it moves you four bays back, three
## times over, so the way back is 100 m. Every move is a whole number of bays, with both ends
## out of sight in the fog, so nothing on screen changes. A readout counts the metres walked.

const BAY := 5.0
const BAYS := 8                  # 40 m built
const FAR := BAY * BAYS
const HOLD_BACK := 3             # times the way back is lengthened
var walked := 0.0               # metres walked in the corridor, this way
var heading := 0                # +1 going out (east), -1 coming back
var skips := 0                  # (the test reads these)
var holds := 0
var arrived := false
var _last_x := 0.0
var _back_m := 0.0              # (the last way back, for the test)

func build() -> void:
	add_to_group("level")
	var e := env.environment
	e.ambient_light_color = Color("2a2724"); e.ambient_light_energy = 0.3
	e.fog_enabled = true; e.fog_light_color = Color("0c0b0a"); e.fog_density = 0.32
	var wall_m := Tex.mat("wallpaper", 1.0)
	var floor_m := Tex.mat("lino", 1.0)
	# the corridor, 2 m wide, x from 0 to FAR; a room at each end
	Build.box(world, Vector3(FAR * 0.5, -0.05, 0), Vector3(FAR + 12.0, 0.1, 2.0), floor_m)
	Build.box(world, Vector3(FAR * 0.5, 2.65, 0), Vector3(FAR + 12.0, 0.1, 2.0), Tex.mat("plaster", 1.0))
	for s in [-1, 1]:
		Build.box(world, Vector3(FAR * 0.5, 1.3, s * 1.1), Vector3(FAR, 2.6, 0.2), wall_m)
	for b in BAYS:
		var x := b * BAY + BAY * 0.5
		# the same bay, every time: a door each side, a lamp, a stain, a radiator
		Build.box(world, Vector3(x - 1.2, 1.0, -0.99), Vector3(0.9, 2.0, 0.04), Tex.mat("paint_door", 1.0), false)
		Build.box(world, Vector3(x + 1.0, 1.0, 0.99), Vector3(0.9, 2.0, 0.04), Tex.mat("paint_door", 1.0), false)
		Build.box(world, Vector3(x + 1.8, 0.45, -0.95), Vector3(0.8, 0.5, 0.1), Tex.mat("metal", 1.0), false)
		Build.box(world, Vector3(x - 0.3, 1.6, 0.995), Vector3(0.7, 0.9, 0.01), Tex.mat("mould", 1.0), false)
		LabKit.lamp(world, Vector3(x, 2.45, 0), Color("ffd9a8"), 0.9, 4.5)
	_end_room(-3.0, "START")
	_end_room(FAR + 3.0, "END")
	var u := Use.make(world, Vector3(FAR + 5.8, 1.05, 0), Vector3(0.3, 2.1, 1.0), func(): return "Back to the Lab", func(_p): Game.change_level("lab", {"card": false, "fade": 0.4}))
	u.name = "Back"
	Build.box(world, Vector3(FAR + 5.95, 1.05, 0), Vector3(0.08, 2.1, 1.0), Tex.mat("door_padded", 1.0), false)
	LabKit.label(world, Vector3(FAR + 5.88, 2.3, 0), -PI * 0.5, "LAB", 40)
	player.position = Vector3(-4.0, 0, 0)
	player.set_view(-PI * 0.5, 0.0)     # facing east, down the corridor
	_last_x = player.position.x
	socko.visible = true

func _end_room(x: float, name_: String) -> void:
	Build.box(world, Vector3(x, 1.3, -3.0), Vector3(6.0, 2.6, 0.2), Tex.mat("plaster", 1.0))
	Build.box(world, Vector3(x, 1.3, 3.0), Vector3(6.0, 2.6, 0.2), Tex.mat("plaster", 1.0))
	Build.box(world, Vector3(x, -0.05, 0), Vector3(6.0, 0.1, 6.0), Tex.mat("parquet", 1.0))
	Build.box(world, Vector3(x, 2.65, 0), Vector3(6.0, 0.1, 6.0), Tex.mat("plaster", 1.0))
	var outer := x - 3.0 if x < 0 else x + 3.0
	Build.box(world, Vector3(outer, 1.3, 0), Vector3(0.2, 2.6, 6.0), Tex.mat("plaster", 1.0))
	var inner := x + 3.0 if x < 0 else x - 3.0      # the corridor comes in here, 2 m wide
	for s in [-1, 1]: Build.box(world, Vector3(inner, 1.3, s * 2.0), Vector3(0.2, 2.6, 2.0), Tex.mat("plaster", 1.0))
	LabKit.lamp(world, Vector3(x, 2.4, 0), Color("ffe2b8"), 1.2, 6.0)
	LabKit.label(world, Vector3(x, 2.0, -2.88), 0.0, name_, 56)

func _process(delta: float) -> void:
	super._process(delta)
	if cutscene: return
	var x := player.global_position.x
	var dx := x - _last_x
	_last_x = x
	if x < 0.0 or x > FAR:
		if x > FAR and heading == 1 and not arrived: arrived = true; _readout("The way out: %d m." % roundi(walked))
		if x < 0.0 and heading == -1 and walked > 0.0: _back_m = walked; _readout("The way back: %d m." % roundi(walked))
		heading = 0
		return
	if heading == 0 and absf(dx) > 0.001:
		heading = 1 if dx > 0.0 else -1
		walked = 0.0
	walked += absf(dx)
	# both ends out of sight in the fog, the bays identical: a whole number of bays on, or back
	if heading == 1 and x > 2.0 * BAY and x < 2.0 * BAY + 1.0 and skips == 0:
		_shift(4.0 * BAY); skips += 1
	elif heading == -1 and x < 2.0 * BAY and x > 2.0 * BAY - 1.0 and holds < HOLD_BACK:
		_shift(4.0 * BAY); holds += 1

func _shift(by: float) -> void:
	player.global_position.x += by
	_last_x = player.global_position.x
	for n in [player.held]:
		if n: (n as Node3D).global_position.x += by

func _readout(t: String) -> void:
	hud.hint(t, 5.0)
	if t.begins_with("The way back"): holds = 0; skips = 0

func begin() -> void:
	set_cutscene(false)
	await Game.fade(0.0, 0.6)
	hud.hint("Walk to the END and back again. Count your steps.", 6.0)
