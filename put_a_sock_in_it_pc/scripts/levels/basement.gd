extends Level
## The Basement (docs/BASEMENT.md): Chapter 2, optional. The lift's B button, once the lift
## runs, goes down to where the building's water is handled: a pump hall with the tethered one
## chained in the middle of it, a boiler room that's only there in the dark, a flooded tunnel
## with hangers in its ceiling, and a storeroom at the end of it with a fuse, shells and a
## battery in it. Back up in the lift, the building's as he left it.
##
##   A  the lift (x 0..4, z 0..4)
##   B  the pump hall (x 4..16, z -4..8): the tethered one's bolt at its centre; the pressure
##      panel (three valves, three gauges) on the north wall; the winch (east wall), the pump
##      (south wall); the door to C, held shut by the pressure
##   C  the boiler room (x 4..9, z 8..13): no light. In the torch beam, and only there: a table
##      with the pump's crank on it, chairs, a photograph, someone sitting
##   D  the tunnel (x 16..34, z 0.8..3.2), waist-deep until the pump's run; three hangers
##   E  the storeroom (x 34..38, z -1..5)
##   F  the coal cellar (x 31..41, z 5..16), through E: figures that only move while nothing sees
##      them (the Lab's Still); a lamp that sags; a box of rounds and something of his at the far end
##
## Puzzles: the gauges (each valve turns a quarter at a time, three positions; each gauge reads
## two valves added; all three in the green opens C); the chain (the winch takes it in, two
## turns, so the middle valve can be reached); the water (the crank from C, fitted to the pump,
## drains the tunnel). Every way through has more than one answer: the tethered one can be
## killed instead of reeled in; the hangers can be set off with a thrown thing, shot, or waded
## past while they're down.
##
## Placeholder writing only (the photograph is the authors' to write).

const CEIL := 2.6
const ANCHOR := Vector3(10, 0, 2)
const LEASH := 4.5
const VALVES := [Vector3(6, 1.1, -3.85), Vector3(10, 1.1, -3.85), Vector3(14, 1.1, -3.85)]
const TARGET := [2, 3, 3]       # gauge A = v1 + v2, B = v2 + v3, C = v1 + v3; the green on each
const WATER_UP := 0.9
const HANGERS := [Vector3(21, 0, 2.0), Vector3(26, 0, 2.0), Vector3(30.5, 0, 2.0)]

var tethered: Tethered
var hangers: Array = []
var valves := [0, 0, 0]
var solved := false
var leash := LEASH
var water := WATER_UP           # the tunnel's water level (world y)
var _water_mesh: MeshInstance3D
var _needles: Array = []        # [Node3D] per gauge
var _readouts: Array = []       # [Label3D] per gauge (Handy)
var _turning := false
var _door_c: MeshInstance3D
var _door_c_body: StaticBody3D
var dark_things: Array = []     # [{node, at, solid}]: only there in the beam
var sitter: FleshBody
var _sit_chairs := [Vector3(5.2, 0, 12.2), Vector3(8.2, 0, 11.6), Vector3(6.8, 0, 10.0), Vector3(5.4, 0, 9.4)]
var _sit_i := 0
var _sit_lit := false
var _echoes: Array = []         # [{t, at}] late steps in the tunnel
var echo_noises := 0
var _t := 0.0
var _drip_t := 2.0

func build() -> void:
	add_to_group("level")
	var e := env.environment
	e.ambient_light_color = Color("2a2e2b"); e.ambient_light_energy = 0.6
	e.fog_enabled = true; e.fog_light_color = Color("0a0c0b"); e.fog_density = 0.07
	var conc := Tex.mat("concrete", 0.5)
	var wallm := Tex.mat("concrete", 0.5, {"tint": Color(0.7, 0.72, 0.68)})
	var floor_m := Tex.mat("metlakh", 0.8, {"tint": Color(0.6, 0.6, 0.55)})
	var ceil_m := Tex.mat("plaster", 0.6, {"tint": Color(0.5, 0.5, 0.48)})
	# A, the lift
	_room(0, 4, 0, 4, floor_m, ceil_m, wallm, {"e": [2.0, 1.6]})
	Build.box(world, Vector3(0.06, 1.1, 2.0), Vector3(0.06, 2.2, 1.9), Tex.mat("metal", 2.0, {"tint": Color(0.55, 0.55, 0.5)}), false)
	LabKit.lamp(world, Vector3(2, CEIL - 0.15, 2), Color("e8f0d0"), 1.3, 6.0)
	var up := Use.make(world, Vector3(0.25, 1.1, 2.0), Vector3(0.4, 2.2, 1.9), func(): return "The lift: up", func(_p): leave())
	up.name = "LiftUp"
	# B, the pump hall
	_room(4, 16, -4, 8, floor_m, ceil_m, wallm, {"w": [2.0, 1.6], "e": [2.0, 2.4], "s": [6.0, 1.0]})
	for p in [Vector3(7, CEIL - 0.15, -1), Vector3(13, CEIL - 0.15, 5), Vector3(13, CEIL - 0.15, -1)]:
		LabKit.lamp(world, p, Color("d8e0c8"), 1.5, 9.0)
	for x in [5.0, 9.0, 13.0]:
		Build.box(world, Vector3(x, CEIL - 0.25, 2.0), Vector3(0.18, 0.18, 12.0), Tex.mat("gunmetal", 3.0), false)     # pipes overhead
	_panel()
	var wr := Prop.make(world, Vector3(5.0, 0.05, -3.2), Vector3(0.36, 0.05, 0.08), Tex.mat("gunmetal", 2.0), "pipe wrench", 1.6, 0.6)
	wr.name = "Wrench"
	_winch()
	_pump()
	# C's door, held shut by the pressure
	_door_c = Build.box(world, Vector3(6.0, 1.05, 8.0), Vector3(1.0, 2.1, 0.08), Tex.mat("paint_door", 1.0, {"tint": Color(0.5, 0.55, 0.5)}))
	_door_c_body = _door_c.get_child(0)
	var dc := Use.make(world, Vector3(6.0, 1.05, 7.75), Vector3(1.0, 2.1, 0.3),
		func(): return "" if solved else "The door (the pressure's holding it)", func(_p): Sfx.play("door_rattle", -4.0))
	dc.name = "DoorC"
	# C, the boiler room: dark
	_room(4, 9, 8, 13, floor_m, ceil_m, wallm, {"n": [6.0, 1.0]})
	Build.box(world, Vector3(7.6, 1.0, 12.3), Vector3(1.6, 2.0, 1.2), Tex.mat("gunmetal", 1.0))     # the boiler: always there
	_dark_room()
	# D, the tunnel, and E, the store
	_tunnel(floor_m, wallm)
	_room(34, 38, -1, 5, floor_m, ceil_m, wallm, {"w": [2.0, 2.4], "s": [36.0, 1.0]})
	LabKit.lamp(world, Vector3(36, CEIL - 0.15, 2), Color("ffd9a8"), 0.7, 5.0)
	_store()
	_cellar(wallm, ceil_m)
	LabKit.bake_nav(world)
	_people()
	_restore()
	player.position = Vector3(1.4, 0, 2.0)
	player.set_view(-PI * 0.5, 0.0)
	player.step_hook = _step
	socko.visible = true

## A room's floor, ceiling and walls, with doorways: sides n/s (z0/z1) and w/e (x0/x1), each
## [centre along the wall, width].
func _room(x0: float, x1: float, z0: float, z1: float, fm: Material, cm: Material, wm: Material, gaps := {}) -> void:
	var c := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	Build.box(world, c + Vector3(0, -0.05, 0), Vector3(x1 - x0, 0.1, z1 - z0), fm)
	Build.box(world, c + Vector3(0, CEIL + 0.05, 0), Vector3(x1 - x0, 0.1, z1 - z0), cm)
	_wall(Vector2(x0, z0), Vector2(x1, z0), gaps.get("n", []), wm)
	_wall(Vector2(x0, z1), Vector2(x1, z1), gaps.get("s", []), wm)
	_wall(Vector2(x0, z0), Vector2(x0, z1), gaps.get("w", []), wm)
	_wall(Vector2(x1, z0), Vector2(x1, z1), gaps.get("e", []), wm)

func _wall(a: Vector2, b: Vector2, gap: Array, wm: Material) -> void:
	var along_x := absf(b.x - a.x) > 0.01
	var lo := a.x if along_x else a.y
	var hi := b.x if along_x else b.y
	var segs := [[lo, hi]]
	if not gap.is_empty():
		segs = [[lo, float(gap[0]) - float(gap[1]) * 0.5], [float(gap[0]) + float(gap[1]) * 0.5, hi]]
		# over the doorway
		var mid: float = float(gap[0])
		var over := Vector3(mid, 2.25 + (CEIL - 2.25) * 0.5, a.y) if along_x else Vector3(a.x, 2.25 + (CEIL - 2.25) * 0.5, mid)
		Build.box(world, over, Vector3(float(gap[1]), CEIL - 2.25, 0.2) if along_x else Vector3(0.2, CEIL - 2.25, float(gap[1])), wm)
	for s in segs:
		var l: float = float(s[1]) - float(s[0])
		if l < 0.01: continue
		var m: float = (float(s[0]) + float(s[1])) * 0.5
		if along_x: Build.box(world, Vector3(m, CEIL * 0.5, a.y), Vector3(l, CEIL, 0.2), wm)
		else: Build.box(world, Vector3(a.x, CEIL * 0.5, m), Vector3(0.2, CEIL, l), wm)

# ------------------------------------------------------------------ the pressure panel
func _panel() -> void:
	var letters := ["A", "B", "C"]
	for i in 3:
		var at: Vector3 = VALVES[i]
		# the wheel
		var wheel := Node3D.new(); wheel.name = "Wheel%d" % i; world.add_child(wheel); wheel.position = at
		var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.12; tm.outer_radius = 0.17
		ring.mesh = tm; ring.material_override = Tex.mat("cloth_red", 1.0); wheel.add_child(ring); ring.rotation.x = PI * 0.5
		for k in 2:
			var spoke := MeshInstance3D.new(); spoke.mesh = Build.box_mesh(Vector3(0.3, 0.025, 0.025)); spoke.material_override = Tex.mat("cloth_red", 1.0)
			wheel.add_child(spoke); spoke.rotation.z = PI * 0.5 * k
		Build.box(world, at + Vector3(0, 0, -0.08), Vector3(0.08, 0.08, 0.16), Tex.mat("gunmetal", 1.0), false)
		var idx := i
		var u := Use.make(world, at + Vector3(0, 0, 0.15), Vector3(0.5, 0.5, 0.3),
			func(): return "" if solved or _turning else "Turn the valve (%d of 3)" % (valves[idx] + 1), func(_p): turn(idx))
		u.name = "Valve%d" % i
		# the gauge above it: a dial, a green band at its target, a needle
		var g := at + Vector3(0, 0.75, 0.0)
		var dial := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.2; cm.bottom_radius = 0.2; cm.height = 0.04
		dial.mesh = cm; dial.material_override = Tex.mat("enamel", 1.0); world.add_child(dial)
		dial.position = g; dial.rotation.x = PI * 0.5
		var band := MeshInstance3D.new(); band.mesh = Build.box_mesh(Vector3(0.07, 0.03, 0.01))
		band.material_override = Tex.mat("enamel", 1.0, {"tint": Color(0.3, 0.8, 0.35), "emission": Vector3(0.2, 0.6, 0.25)})
		world.add_child(band)
		var ang := _needle_angle(TARGET[i])
		band.position = g + Vector3(sin(ang) * 0.15, cos(ang) * 0.15, 0.03); band.rotation.z = -ang
		var piv := Node3D.new(); world.add_child(piv); piv.position = g + Vector3(0, 0, 0.035)
		var nd := MeshInstance3D.new(); nd.mesh = Build.box_mesh(Vector3(0.015, 0.16, 0.01)); nd.material_override = Tex.mat("black", 1.0)
		piv.add_child(nd); nd.position.y = 0.07
		_needles.append(piv)
		LabKit.label(world, g + Vector3(0, 0.3, 0.02), 0.0, letters[i], 28, Color(0.8, 0.78, 0.7))
		var ro := LabKit.label(world, g + Vector3(0, -0.28, 0.02), 0.0, "", 22, Color(0.75, 0.85, 0.75))
		_readouts.append(ro)
	_gauges(true)

static func _needle_angle(v: float) -> float:
	return lerpf(-2.2, 2.2, v / 4.0)

func reading(i: int) -> int:
	match i:
		0: return valves[0] + valves[1]
		1: return valves[1] + valves[2]
	return valves[0] + valves[2]

func _gauges(instant := false) -> void:
	for i in 3:
		var a := _needle_angle(reading(i))
		if instant: (_needles[i] as Node3D).rotation.z = -a
		else: create_tween().set_trans(Tween.TRANS_ELASTIC).tween_property(_needles[i], "rotation:z", -a, 1.2)
		(_readouts[i] as Label3D).text = ("%d / %d" % [reading(i), TARGET[i]]) if Skills.has("m_handy") else ""

func turn(i: int) -> void:
	if solved or _turning: return
	_turning = true
	var secs := 1.2 / Game.stat("work_speed")
	Sfx.play_at("metal", VALVES[i], -6.0, 0.6)
	Game.make_noise(VALVES[i], 0.25)
	var w: Node3D = world.get_node("Wheel%d" % i)
	var tw := create_tween(); tw.tween_property(w, "rotation:z", w.rotation.z - PI * 0.5, secs)
	await tw.finished
	if not is_inside_tree(): return
	valves[i] = (valves[i] + 1) % 3
	Game.flags["bm_valves"] = valves.duplicate()
	_gauges()
	_turning = false
	if range(3).all(func(k): return reading(k) == TARGET[k]): open_c()

func open_c() -> void:
	if solved: return
	solved = true; Game.set_flag("bm_pressure")
	Sfx.play_at("whoosh", Vector3(6, 1.5, 8), 0.0, 0.5)
	Sfx.play_at("door_creak", Vector3(6, 1.0, 8), -2.0, 0.8)
	_door_c_body.collision_layer = 0
	var tw := create_tween(); tw.tween_property(_door_c, "rotation:y", -PI * 0.55, 1.2).set_trans(Tween.TRANS_SINE)
	_door_c.position.x -= 0.0
	hud.hint("Something lets go behind the wall. A door's open.", 4.0)

# ------------------------------------------------------------------ the chain and the winch
func _winch() -> void:
	var at := Vector3(15.85, 1.1, -2.0)
	Build.box(world, at, Vector3(0.2, 0.5, 0.5), Tex.mat("gunmetal", 1.0), false)
	var drum := Node3D.new(); drum.name = "Drum"; world.add_child(drum); drum.position = at + Vector3(-0.25, 0, 0)
	var dm := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.18; cm.bottom_radius = 0.18; cm.height = 0.4
	dm.mesh = cm; dm.material_override = Tex.mat("metal", 1.0); drum.add_child(dm); dm.rotation.x = PI * 0.5
	var lug := MeshInstance3D.new(); lug.mesh = Build.box_mesh(Vector3(0.06, 0.4, 0.06)); lug.material_override = Tex.mat("gunmetal", 1.0)
	drum.add_child(lug); lug.position.z = 0.22
	LabKit.label(world, at + Vector3(-0.12, 0.45, 0), -PI * 0.5, "CHAIN", 24, Color(0.8, 0.78, 0.7))
	var u := Use.make(world, at + Vector3(-0.3, 0, 0), Vector3(0.4, 0.6, 0.7),
		func(): return "" if _turning or not tethered or tethered.dead or leash <= 2.01 else "Wind the winch in", func(_p): wind())
	u.name = "Winch"

func wind() -> void:
	if _turning or leash <= 2.01: return
	_turning = true
	var secs := 2.5 / Game.stat("work_speed")
	Game.make_noise(Vector3(15.6, 1.0, -2.0), 0.5)
	Sfx.play_at("lift_grind", Vector3(15.6, 1.0, -2.0), -6.0, 1.4)
	var d: Node3D = world.get_node("Drum")
	var tw := create_tween(); tw.tween_property(d, "rotation:z", d.rotation.z + TAU * 2.0, secs)
	tw.parallel().tween_method(func(v): set_leash(v), leash, maxf(2.0, leash - 1.25), secs)
	await tw.finished
	if not is_inside_tree(): return
	_turning = false
	Game.flags["bm_leash"] = leash
	if leash <= 2.01: hud.hint("As far as it goes.", 3.0)

func set_leash(v: float) -> void:
	leash = v
	if tethered: tethered.reel_to(v)

# ------------------------------------------------------------------ the pump and the water
func _pump() -> void:
	var at := Vector3(12.0, 0.6, 7.7)
	Build.box(world, at, Vector3(1.2, 1.2, 0.5), Tex.mat("gunmetal", 1.0))
	Build.box(world, at + Vector3(0.75, 0.3, 0), Vector3(0.3, 0.1, 0.1), Tex.mat("metal", 1.0), false)
	var u := Use.make(world, at + Vector3(0, 0.3, -0.35), Vector3(1.2, 0.8, 0.3), _pump_prompt, func(_p): pump())
	u.name = "Pump"

func _pump_prompt() -> String:
	if Game.flag("bm_drained") or _turning: return ""
	if Game.count("crank") > 0 or Game.flag("bm_crank_fitted"): return "Crank the pump"
	return "The pump (its handle's gone)"

func pump() -> void:
	if Game.flag("bm_drained") or _turning: return
	if not Game.flag("bm_crank_fitted"):
		if not Game.take_item("crank"): Sfx.play("dry_fire", -8.0); return
		Game.set_flag("bm_crank_fitted")
	_turning = true
	Game.make_noise(Vector3(12, 1, 7.5), 0.45)
	Sfx.play_at("washer", Vector3(12, 1, 7.5), -4.0, 0.6)
	await get_tree().create_timer(3.0 / Game.stat("work_speed")).timeout
	if not is_inside_tree(): return
	_turning = false
	Game.set_flag("bm_drained")
	Sfx.play_at("drip", Vector3(24, 0.5, 2), 0.0, 0.5)
	var tw := create_tween(); tw.tween_property(self, "water", 0.05, 8.0).set_trans(Tween.TRANS_SINE)
	hud.hint("Somewhere, water going down a drain.", 4.0)

func _tunnel(fm: Material, wm: Material) -> void:
	var x0 := 16.0; var x1 := 34.0; var z0 := 0.8; var z1 := 3.2
	var c := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	Build.box(world, c + Vector3(0, -0.05, 0), Vector3(x1 - x0, 0.1, z1 - z0), Tex.mat("concrete", 0.5, {"tint": Color(0.45, 0.48, 0.44)}))
	Build.box(world, c + Vector3(0, CEIL + 0.05, 0), Vector3(x1 - x0, 0.1, z1 - z0), Tex.mat("mould", 1.0))
	Build.box(world, Vector3(c.x, CEIL * 0.5, z0 - 0.1), Vector3(x1 - x0, CEIL, 0.2), wm)
	Build.box(world, Vector3(c.x, CEIL * 0.5, z1 + 0.1), Vector3(x1 - x0, CEIL, 0.2), wm)
	for x in [19.0, 24.0, 29.0, 33.0]:
		LabKit.lamp(world, Vector3(x, CEIL - 0.12, 1.0), Color("b8c8b0"), 0.9, 5.0)
	var wm2 := StandardMaterial3D.new(); wm2.albedo_color = Color(0.16, 0.2, 0.15, 0.72)
	wm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; wm2.roughness = 0.05; wm2.metallic_specular = 0.9
	_water_mesh = MeshInstance3D.new(); _water_mesh.mesh = Build.box_mesh(Vector3(x1 - x0 - 0.4, 0.02, z1 - z0))
	_water_mesh.material_override = wm2; _water_mesh.name = "Water"
	world.add_child(_water_mesh); _water_mesh.position = Vector3(c.x - 0.2, water, c.z)
	# things to throw: bricks by the way in
	for i in 4:
		var b := Prop.make(world, Vector3(15.0 - i * 0.35, 0.1, 0.6 + (i % 2) * 0.3), Vector3(0.22, 0.07, 0.11), Tex.mat("cloth_red", 4.0, {"tint": Color(0.6, 0.35, 0.3)}), "brick", 2.2, 0.8)
		b.name = "Brick%d" % i

func in_tunnel(p: Vector3) -> bool:
	return p.x > 16.0 and p.x < 34.0 and p.z > 0.7 and p.z < 3.3

# ------------------------------------------------------------------ C: only there in the dark
func _dark_room() -> void:
	_dark(Vector3(6.4, 0.38, 11.0), Vector3(1.4, 0.76, 0.8), Tex.mat("wood", 1.0))
	for c in _sit_chairs:
		_dark(c + Vector3(0, 0.23, 0), Vector3(0.45, 0.46, 0.45), Tex.mat("wood_light", 1.0))
	var crank := _dark(Vector3(6.2, 0.8, 11.0), Vector3(0.4, 0.05, 0.05), Tex.mat("metal", 1.0), false)
	crank.node.name = "Crank"
	var photo := _dark(Vector3(6.8, 0.77, 10.9), Vector3(0.12, 0.01, 0.09), Tex.mat("enamel", 1.0), false)
	if not Game.flag("bm_crank"):
		var u := Use.make(world, Vector3(6.2, 0.85, 11.0), Vector3(0.5, 0.3, 0.4),
			func(): return "Take the crank" if crank.node.visible and not Game.flag("bm_crank") else "",
			func(_p):
				Game.set_flag("bm_crank"); Game.add_item("crank"); Sfx.play("pickup", -4.0)
				dark_things.erase(crank); crank.node.queue_free())
		u.name = "TakeCrank"
	else:
		dark_things.erase(crank); crank.node.queue_free()
	var pu := Use.make(world, Vector3(6.8, 0.8, 10.9), Vector3(0.3, 0.2, 0.3),
		func(): return "A photograph" if photo.node.visible else "", func(_p): _photo())
	pu.name = "Photo"
	sitter = FleshBody.new({"model": "caretaker", "height": 1.7})
	world.add_child(sitter); sitter.snap = 20.0
	sitter.pose = {"hip_l": Vector3(-1.5, 0, 0), "hip_r": Vector3(-1.5, 0, 0), "kn_l": Vector3(1.5, 0, 0), "kn_r": Vector3(1.5, 0, 0), "head": Vector3(0.5, 0, 0)}
	sitter.visible = false
	_seat(0)

func _dark(at: Vector3, size: Vector3, m: Material, solid := true) -> Dictionary:
	var mi := Build.box(world, at, size, m, solid)
	var cs: CollisionShape3D = null
	if solid: cs = mi.find_children("*", "CollisionShape3D", true, false)[0]
	var d := {"node": mi, "at": at, "solid": cs}
	dark_things.append(d)
	return d

func _seat(i: int) -> void:
	_sit_i = i
	var c: Vector3 = _sit_chairs[i]
	sitter.position = c + Vector3(0, -0.25, 0)
	var to := player.global_position - c
	sitter.rotation.y = atan2(-to.x, -to.z)

func in_beam(pt: Vector3) -> bool:
	if not player.torch_on or not player.torch or player.torch.light_energy < 0.3: return false
	var t: Node3D = player.torch
	var d := pt - t.global_position
	return d.length() < 10.0 and (-t.global_transform.basis.z).dot(d.normalized()) > cos(deg_to_rad(20.0))

func _photo() -> void:
	if not Game.flag("bm_photo"):
		Game.set_flag("bm_photo"); Game.run.memories += 1
		Skills.award("memory", 1, "a photograph")
	Sfx.play("paper", -4.0)
	NoteReader.open(self, Skills.PLACEHOLDER, {"ink": Color("2a2a2a"), "font_size": 24})

# ------------------------------------------------------------------ E: the store
func _store() -> void:
	Build.box(world, Vector3(37.5, 0.5, 2.0), Vector3(0.8, 1.0, 3.0), Tex.mat("wood", 1.0))     # a bench
	for k in [["fuse", Vector3(37.4, 1.05, 1.0), "Take the fuse", "fuse", 1], ["shells", Vector3(37.4, 1.05, 2.0), "Take the shells", "shells", 2],
			["battery", Vector3(37.4, 1.05, 3.0), "Take the battery", "battery", 1]]:
		var key: String = k[0]
		if Game.flag("bm_took_" + key): continue
		var mi := Build.box(world, k[1], Vector3(0.15, 0.08, 0.1), Tex.mat("cardboard" if key != "fuse" else "enamel", 1.0), false)
		var item: String = k[3]; var n: int = k[4]
		var u := Use.make(world, k[1], Vector3(0.4, 0.3, 0.4), func(): return "" if Game.flag("bm_took_" + key) else String(k[2]),
			func(_p):
				Game.set_flag("bm_took_" + key)
				if item == "battery": Game.torch_charge = 1.0
				else: Game.add_item(item, n)
				Sfx.play("pickup", -4.0); mi.queue_free())
		u.name = "Take_" + key

# ------------------------------------------------------------------ F: the coal cellar
## Four figures among the coal heaps, and they only move while nothing sees them: not in his view,
## behind a heap or a pillar, or unlit (the cellar's one lamp sags every so often, over a second
## and a half, never a flicker; the torch is the other light). Seen, they're stone. Unseen, a new
## pose and nearer. One that reaches him knocks him down and they all go back.
const CELLAR_START := [Vector3(33.0, 0, 13.5), Vector3(39.0, 0, 14.0), Vector3(33.5, 0, 9.0), Vector3(39.5, 0, 8.5)]
const STILL_POSES := [
	{"sh_l": Vector3(1.3, 0, -0.2), "sh_r": Vector3(1.3, 0, 0.2), "head": Vector3(0.1, 0, 0)},
	{"sh_r": Vector3(2.6, 0, 0.3), "el_r": Vector3(0.6, 0, 0), "head": Vector3(-0.3, 0.4, 0.2)},
	{"head": Vector3(0.5, 0, 0.6), "neck": Vector3(0.3, 0, 0.3), "sh_l": Vector3(0, 0, -1.2), "sh_r": Vector3(0, 0, 1.2)},
	{"spine": Vector3(0.6, 0, 0), "sh_l": Vector3(1.6, 0, 0), "sh_r": Vector3(1.6, 0, 0), "kn_l": Vector3(-0.5, 0, 0), "kn_r": Vector3(-0.5, 0, 0)},
]
var still_figs: Array = []
var _cellar_lamp: OmniLight3D
var _cellar_lamp2: OmniLight3D
const CELLAR_E := 2.4
var cellar_k := 1.0
var _sag_t := 8.0
var _still_path := {}
var _still_repath := {}
var still_moved := 0.0
var _still_reset := false

func _cellar(wallm: Material, ceil_m: Material) -> void:
	var fm := Tex.mat("concrete", 0.5, {"tint": Color(0.55, 0.52, 0.5)})
	_room(31, 41, 5, 16, fm, ceil_m, wallm, {"n": [36.0, 1.0]})
	var coal := Tex.mat("black", 1.0)
	for h in [[Vector3(33.5, 0.45, 11.0), Vector3(2.4, 0.9, 1.6)], [Vector3(38.5, 0.55, 11.5), Vector3(2.0, 1.1, 2.2)], [Vector3(36.0, 0.35, 8.5), Vector3(1.6, 0.7, 1.2)]]:
		Build.box(world, h[0], h[1], coal)
	for x in [34.0, 38.0]: Build.box(world, Vector3(x, CEIL * 0.5, 13.0), Vector3(0.5, CEIL, 0.5), Tex.mat("concrete", 0.5))
	_cellar_lamp = LabKit.lamp(world, Vector3(36.0, CEIL - 0.15, 8.5), Color("ffd9a8"), CELLAR_E, 7.5)
	_cellar_lamp2 = LabKit.lamp(world, Vector3(36.0, CEIL - 0.15, 13.8), Color("ffcf98"), CELLAR_E, 7.5)
	# at the far end: a box of rounds, and something of his
	if not Game.flag("bm_took_rounds"):
		var mi := Build.box(world, Vector3(36.0, 0.08, 15.4), Vector3(0.14, 0.08, 0.1), Tex.mat("cardboard", 1.0), false)
		var u := Use.make(world, Vector3(36.0, 0.15, 15.4), Vector3(0.4, 0.3, 0.4), func(): return "" if Game.flag("bm_took_rounds") else "Take the box of rounds",
			func(_p): Game.set_flag("bm_took_rounds"); Game.add_item("ammo", 4); Sfx.play("pickup", -4.0); mi.queue_free())
		u.name = "Take_rounds"
	var sh := Build.box(world, Vector3(36.7, 0.06, 15.4), Vector3(0.12, 0.1, 0.24), Tex.mat("wood", 1.0), false)
	var su := Use.make(world, Vector3(36.7, 0.15, 15.4), Vector3(0.4, 0.3, 0.4), func(): return "A shoe, a child's", func(_p): _shoe())
	su.name = "Shoe"
	sh.name = "ShoeMesh"
	if Game.flag("bm_cellar_done"): return
	for i in CELLAR_START.size():
		var f := FleshBody.new({"model": ["caretaker", "laundress", "rearranger", "cook"][i], "height": 1.85})
		world.add_child(f); f.snap = 0.0
		still_figs.append(f)
	_still_place()

func _still_place() -> void:
	for i in still_figs.size():
		var f: FleshBody = still_figs[i]
		f.position = CELLAR_START[i]; f.rotation.y = randf() * TAU
		f.pose = STILL_POSES[i % STILL_POSES.size()].duplicate()
		_still_path.erase(f)

func _shoe() -> void:
	if not Game.flag("bm_shoe"):
		Game.set_flag("bm_shoe"); Game.run.memories += 1
		Skills.award("memory", 1, "a child's shoe")
		# what took it doesn't need to be quiet now
		Game.set_flag("bm_cellar_done")
		for f in still_figs:
			var tw := create_tween(); tw.tween_property(f, "scale", Vector3(1, 0.02, 1), 2.5).set_trans(Tween.TRANS_SINE)
		still_figs = []
	Sfx.play("paper", -4.0)
	NoteReader.open(self, Skills.PLACEHOLDER, {"ink": Color("2a2a2a"), "font_size": 24})

## The cellar's lamps: lit enough to see by within 6 m of one, unless they've sagged.
func cellar_lit(p: Vector3) -> bool:
	if cellar_k < 0.45: return false
	return p.distance_to(_cellar_lamp.global_position) < 6.0 or p.distance_to(_cellar_lamp2.global_position) < 6.0

func in_cellar(p: Vector3) -> bool:
	return p.x > 31.0 and p.x < 41.0 and p.z > 5.0 and p.z < 16.0

## Is any of it in his view, not behind something, and lit?
func still_seen(f: FleshBody) -> bool:
	var cam := player.cam
	for hgt in [0.3, 1.0, 1.7]:
		var pt := f.global_position + Vector3(0, hgt, 0)
		if not cam.is_position_in_frustum(pt): continue
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, pt, 1, [player.get_rid()]))
		if not hit.is_empty(): continue
		if cellar_lit(pt) or in_beam(pt): return true
	return false

func _still(delta: float) -> void:
	_sag_t -= delta
	if _sag_t <= 0.0:
		_sag_t = randf_range(10.0, 16.0)
		var tw := create_tween()
		tw.tween_property(self, "cellar_k", 0.12, 1.5).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(2.5)
		tw.tween_property(self, "cellar_k", 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	_cellar_lamp.light_energy = CELLAR_E * cellar_k
	_cellar_lamp2.light_energy = CELLAR_E * cellar_k
	if still_figs.is_empty() or _still_reset or cutscene: return
	var me := player.global_position * Vector3(1, 0, 1)
	if not in_cellar(me): return             # (they wait for him)
	for f in still_figs:
		var fig: FleshBody = f
		if still_seen(fig):
			fig.snap = 0.0; _still_path.erase(fig); continue
		if randf() < delta * 1.5: fig.pose = STILL_POSES[randi() % STILL_POSES.size()].duplicate()
		fig.snap = 40.0
		_still_repath[fig] = float(_still_repath.get(fig, 0.0)) - delta
		if not _still_path.has(fig) or _still_repath[fig] <= 0.0:
			_still_repath[fig] = 0.4
			_still_path[fig] = NavigationServer3D.map_get_path(get_world_3d().navigation_map, fig.global_position, me, true)
		var at := fig.global_position * Vector3(1, 0, 1)
		var nxt := me
		for q in _still_path[fig]:
			if (q * Vector3(1, 0, 1)).distance_to(at) > 0.3: nxt = q * Vector3(1, 0, 1); break
		var d := nxt - at
		if d.length() > 0.01:
			var st := d.normalized() * minf(2.4 * delta, d.length())
			fig.global_position += st; still_moved += st.length()
			fig.rotation.y = atan2(-(me - at).x, -(me - at).z)
		if fig.global_position.distance_to(me) < 0.9: _still_caught(fig)

func _still_caught(f: FleshBody) -> void:
	if _still_reset: return
	_still_reset = true
	player.hurt(0.3, f.global_position)
	Sfx.play("thud", -2.0, 0.8)
	set_cutscene(true)
	await Game.fade(1.0, 0.8)
	if not is_inside_tree(): return
	_still_place()
	player.global_position = Vector3(36.0, 0, 3.5); player.set_view(PI, 0.0)
	await Game.fade(0.0, 0.8)
	if not is_inside_tree(): return
	set_cutscene(false)
	_still_reset = false

# ------------------------------------------------------------------ who's down here
func _people() -> void:
	if not Game.flag("bm_dead_tethered"):
		var prof: Dictionary = LabKit.PEOPLE["hunter"].duplicate(true)
		prof["id"] = "tethered"; prof["faction"] = "tethered"; prof["hostile_to"] = ["kurt"]
		prof["hp"] = 160; prof["run"] = 3.2
		prof["body"] = {"model": "hunter", "height": 2.1, "hunch": 0.9}
		prof["sight"] = {"range": 10.0, "cos": 0.3}
		prof["objectives"] = [{"type": "patrol", "points": [ANCHOR + Vector3(-2.5, 0, -1.5), ANCHOR + Vector3(2.0, 0, 2.5), ANCHOR + Vector3(2.5, 0, -2.0)], "wait": 2.5, "weight": 1.0}]
		tethered = Tethered.new(prof); tethered.level = self; tethered.player = player
		tethered.anchor = ANCHOR; tethered.leash = leash
		world.add_child(tethered); tethered.global_position = ANCHOR + Vector3(1.0, 0, 1.0)
		tethered.died.connect(func(_n):
			Game.set_flag("bm_dead_tethered")
			if tethered.last_hit_by == player: Skills.award("feed", 1, ""))
	for i in HANGERS.size():
		if Game.flag("bm_dead_hanger%d" % i): continue
		var h := Hanger.new(); h.player = player; h.level = self; h.ceiling = CEIL
		world.add_child(h); h.global_position = HANGERS[i] + Vector3(0, CEIL, 0)
		var ii := i
		h.died.connect(func(_h): Game.set_flag("bm_dead_hanger%d" % ii))
		hangers.append(h)

func _restore() -> void:
	var v = Game.flags.get("bm_valves", null)
	if typeof(v) == TYPE_ARRAY and (v as Array).size() == 3: valves = [int(v[0]), int(v[1]), int(v[2])]
	if Game.flag("bm_pressure"):
		solved = true; _door_c_body.collision_layer = 0; _door_c.rotation.y = -PI * 0.55
	_gauges(true)
	if Game.flags.has("bm_leash"): set_leash(float(Game.flags.bm_leash))
	if Game.flag("bm_drained"): water = 0.05

# ------------------------------------------------------------------ his steps, the water, the echo
func _step(sound: String, db: float, at: Vector3, loud: float) -> void:
	var wet := in_tunnel(at) and water > 0.3
	if wet:
		Sfx.play("squelch", db + 2.0, randf_range(0.7, 0.9))
		Sfx.play("drip", db - 2.0, randf_range(0.5, 0.7))
		if not Skills.has("s_gills"): loud *= 1.5
	else:
		Sfx.play(sound, db, randf_range(0.9, 1.1))
	Game.make_noise(at, loud)
	# in the tunnel, the same steps again two and a half seconds later, from where he was
	# (and it's a real noise again: what's in the ceiling hears it, after he's gone by)
	if in_tunnel(at): _echoes.append({"t": _t + 2.5, "at": at, "wet": wet, "sound": sound, "db": db, "loud": loud})

func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	while not _echoes.is_empty() and float(_echoes[0].t) <= _t:
		var e: Dictionary = _echoes.pop_front()
		Sfx.play_at("squelch" if e.wet else String(e.sound), e.at, float(e.db) - 2.0, randf_range(0.75, 0.85), 12.0)
		echo_noises += 1
		Game.make_noise(e.at, float(e.get("loud", 0.2)) * 0.8)
	if _water_mesh:
		_water_mesh.position.y = water
		_water_mesh.visible = water > 0.08
	var p := player.global_position
	player.wade = clampf((water - p.y) / WATER_UP, 0.0, 1.0) if in_tunnel(p) else 0.0
	_drip_t -= delta
	if _drip_t <= 0.0:
		_drip_t = randf_range(1.5, 4.0)
		Sfx.play_at("drip", Vector3(randf_range(5, 33), CEIL - 0.1, randf_range(-3, 7)), -10.0, randf_range(0.8, 1.3))
	_dark_update()
	if _cellar_lamp: _still(delta)

func _dark_update() -> void:
	for d in dark_things:
		var on := in_beam(d.at)
		d.node.visible = on
		if d.solid: (d.solid as CollisionShape3D).disabled = not on
	var lit := in_beam(sitter.global_position + Vector3(0, 0.9, 0))
	sitter.visible = lit
	if _sit_lit and not lit:
		var me := player.global_position
		var best := _sit_i
		for i in _sit_chairs.size():
			if i != _sit_i and (_sit_chairs[i] as Vector3).distance_to(me) < (_sit_chairs[best] as Vector3).distance_to(me): best = i
		if best != _sit_i:
			_seat(best)
			Sfx.play_at("creak", _sit_chairs[best], -8.0, 0.8)
	_sit_lit = lit

func lit(p: Vector3) -> bool:
	if p.x < 16.0 and p.z < 8.0: return true          # the hall and the lift are lit
	if in_tunnel(p) or (p.x > 34.0 and p.z < 5.0): return true
	if in_cellar(p): return cellar_lit(p)
	return false

func leave() -> void:
	set_cutscene(true)
	Sfx.play("lift_doors", -2.0)
	Sfx.play("lift_grind", -6.0)
	Game.set_flag("ch2_from_basement")
	Game.change_level("lobby", {"checkpoint": true, "card": false})

func on_player_down() -> void:
	set_cutscene(true)
	Sfx.play("thud", 2.0, 0.6)
	await Game.fade(1.0, 0.8)
	if not is_inside_tree() or Game.level != self: return
	Game.restart_level()

func begin() -> void:
	Sfx.loop("bed", "boiler_loop", -16.0)
	Sfx.set_room(0.6, 0.45, 0.5)
	Fx.reset({"grain": 0.08, "vignette": 0.6, "drain": 0.1})
	Game.chapter = 2
	Game.checkpoint()
	set_cutscene(false)
	await Game.fade(0.0, 1.0)
	if not Game.flag("bm_seen"):
		Game.set_flag("bm_seen")
		objective("The basement. Whatever's down here.")
		hud.hint("Something on a chain. It can only reach so far.", 5.0)
