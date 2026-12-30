extends MeatArena
## MEAT GRINDER (FFA), ported from the first MEAT PARTY. A conveyor belt runs into a
## grinder; walk against it. TEETH ride the belt: grab them. Presses come down across one
## half of the belt or the other (they glow red first): be somewhere else. Shove people back
## toward the grinder. Most TEETH when the belt stops; the grinder takes whoever reaches it.

const BELT := 1.3
const HALF_W := 6.0
const HALF_D := 2.4
const GRINDER_X := -5.7
const WARN := 1.3
const SLAM := 0.7

var presses: Array = []   # {x, lane, period, phase}
var pickups: Array = []   # Vector3, server side; mirrored to screens
var _spawn := 0.0
var _belt_mat: StandardMaterial3D
var _press_nodes: Array = []
var _warn_nodes: Array = []
var _teeth_nodes: Array = []
var _blades: Array = []


func duration() -> float: return 32.0


func start_points() -> Array:
	return [Vector3(1.5, 0, -1.6), Vector3(2.2, 0, -0.5), Vector3(2.9, 0, 0.6), Vector3(3.6, 0, 1.7)]


func camera_at() -> Array: return [Vector3(-0.6, 9.5, 8.6), Vector3(-0.6, 0, 0.3)]


func belt() -> float:
	return BELT + (0.6 if t > duration() * 0.5 else 0.0)


func build() -> void:
	meat_pit()
	_belt_mat = pbr("metal_plate", 0.6, Color(0.55, 0.5, 0.48))
	_belt_mat.uv1_world_triplanar = false
	box(Vector3(HALF_W * 2, 0.3, HALF_D * 2), Vector3(0, -0.15, 0), _belt_mat)
	var rail := pbr("rusty_metal_02", 0.8)
	for z in [-HALF_D - 0.15, HALF_D + 0.15]:
		box(Vector3(HALF_W * 2, 0.5, 0.3), Vector3(0, 0.1, z), rail)
	# the grinder: a black mouth with turning blades
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.05, 0.05)
	box(Vector3(1.6, 3.0, HALF_D * 2 + 1.2), Vector3(GRINDER_X - 1.2, 1.2, 0), pbr("rust_coarse_01", 0.6))
	box(Vector3(0.6, 0.6, HALF_D * 2), Vector3(GRINDER_X - 0.6, -0.3, 0), dark)
	var steel := pbr("metal_plate", 1.0, Color(0.85, 0.85, 0.9))
	for z in [-1.6, -0.5, 0.6, 1.7]:
		var b := cylinder(0.32, 0.9, Vector3(GRINDER_X - 0.35, 0.05, z), steel)
		b.rotation.x = PI / 2
		_blades.append(b)
	label3d("THE GRINDER", Vector3(GRINDER_X - 1.2, 3.1, 0), 72, Color(0.85, 0.15, 0.1))
	# three presses, each over one half of the belt
	for x in [-2.6, 0.6, 3.6]:
		var lane := rng.randi_range(0, 1)
		presses.append({"x": x, "lane": lane, "period": rng.randf_range(3.4, 4.6), "phase": rng.randf() * 3.0})
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1.0, 0.1, 0.05, 0.0)
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.emission_enabled = true
	red.emission = Color(1.0, 0.1, 0.05)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for pr in presses:
		var z := _lane_z(pr)
		var head := box(Vector3(1.4, 0.8, HALF_D), Vector3(pr.x, 3.2, z), pbr("rusty_metal_04", 0.7))
		box(Vector3(0.3, 4.0, 0.3), Vector3(0, 2.2, 0), pbr("rusty_metal_04", 0.7), head)
		_press_nodes.append(head)
		var w := box(Vector3(1.4, 0.02, HALF_D), Vector3(pr.x, 0.02, z), red.duplicate())
		_warn_nodes.append(w)


func _lane_z(pr: Dictionary) -> float:
	return -HALF_D / 2.0 if pr.lane == 0 else HALF_D / 2.0


## 0 up, 1 warning, 2 down
func press_phase(pr: Dictionary) -> int:
	var c := fmod(t + pr.phase, pr.period / (1.25 if t > duration() * 0.5 else 1.0))
	var per: float = pr.period / (1.25 if t > duration() * 0.5 else 1.0)
	if c > per - SLAM:
		return 2
	if c > per - SLAM - WARN:
		return 1
	return 0


func under(pr: Dictionary, pos: Vector3) -> bool:
	return absf(pos.x - pr.x) < 0.75 and (pos.z < 0.05 if pr.lane == 0 else pos.z > -0.05)


func drift(_p: Node3D) -> Vector3:
	return Vector3(-belt(), 0, 0)


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	return pos.x > GRINDER_X - 0.6 and absf(pos.z) < HALF_D + 0.4


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.z = clampf(pos.z, -HALF_D + 0.25, HALF_D - 0.25)
	pos.x = minf(pos.x, HALF_W - 0.3)
	return pos


func server_tick(dt: float) -> void:
	_spawn -= dt
	if _spawn <= 0.0:
		_spawn = rng.randf_range(0.5, 0.9)
		pickups.append(Vector3(HALF_W - 0.3, 0.2, rng.randf_range(-HALF_D + 0.4, HALF_D - 0.4)))
	for i in range(pickups.size() - 1, -1, -1):
		pickups[i].x -= belt() * dt
		if pickups[i].x < GRINDER_X:
			pickups.remove_at(i)
	for p in alive():
		if p.position.x < GRINDER_X + 0.1:
			kill(p, "grind")
			continue
		for pr in presses:
			if press_phase(pr) == 2 and under(pr, p.position):
				kill(p, "crush")
				break
		if p.out:
			continue
		for i in range(pickups.size() - 1, -1, -1):
			if Vector2(pickups[i].x - p.position.x, pickups[i].z - p.position.z).length() < 0.6:
				pickups.remove_at(i)
				add_score(p, 1)


func hz_state() -> Array:
	var a := []
	for q in pickups:
		a.append(Vector2(q.x, q.z))
	return a


func apply_hz(s: Array) -> void:
	pickups.clear()
	for v in s:
		pickups.append(Vector3(v.x, 0.2, v.y))


func client_tick(dt: float) -> void:
	_belt_mat.uv1_offset.x += belt() * dt * 0.6 * 0.5
	for b in _blades:
		b.rotate_y(dt * 14.0)
	for i in presses.size():
		var ph := press_phase(presses[i])
		var head: Node3D = _press_nodes[i]
		var target := 0.45 if ph == 2 else (3.0 if ph == 1 else 3.2)
		head.position.y = lerpf(head.position.y, target, minf(1.0, dt * (30.0 if ph == 2 else 5.0)))
		var w: StandardMaterial3D = _warn_nodes[i].material_override
		w.albedo_color.a = (0.35 + 0.3 * sin(t * 30.0)) if ph == 1 else (0.6 if ph == 2 else 0.0)
	while _teeth_nodes.size() < pickups.size():
		_teeth_nodes.append(tooth())
	for i in _teeth_nodes.size():
		var n: Node3D = _teeth_nodes[i]
		n.visible = i < pickups.size()
		if n.visible:
			n.position = pickups[i] + Vector3(0, 0.15 + 0.08 * sin(t * 6.0 + i), 0)
			n.rotation.y += dt * 3.0


func ai(p: Node3D, _dt: float) -> Dictionary:
	# stay away from the grinder, go for the nearest tooth, don't stand under a press
	var target := Vector3(2.5, 0, p.position.z)
	var best := INF
	for q in pickups:
		var d: float = p.position.distance_to(q) + (3.0 if q.x < -3.0 else 0.0)
		if d < best:
			best = d
			target = q
	var dir := toward(p, target)
	if p.position.x < -2.5:
		dir.x = 1.0
	for pr in presses:
		var ph := press_phase(pr)
		var near := absf(p.position.x - pr.x) < 1.3
		if ph >= 1 and near and under(pr, Vector3(pr.x, 0, p.position.z)):
			# get out sideways, into the other half
			dir = Vector2(0.3, 1.0 if pr.lane == 0 else -1.0)
		elif ph >= 1 and near and dir.y != 0 and under(pr, Vector3(pr.x, 0, p.position.z + dir.y)):
			dir.y = 0.0
	var push := false
	var e := _near_enemy(p, 1.2)
	if e and e.position.x < p.position.x and rng.randf() < 0.08:
		push = true
	return {"dir": dir, "push": push}
