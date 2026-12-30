extends MeatArena
## RUN FOR YOUR LIFE (FFA), ported from the first MEAT PARTY. A corridor. The hooks come down
## it behind you, faster all the time; blades sweep across it. TEETH on the floor. First to
## the end wins (then the order you got out in); whoever the hooks catch is out.

const LENGTH := 46.0
const HALF_W := 1.9
const BLADES := [9.0, 15.0, 21.0, 27.5, 33.0, 39.0]

var hooks_x := -5.0
var finish_order: Array = []
var pickups: Array = []
var _blade_nodes: Array = []
var _teeth_nodes: Array = []
var _hook_wall: Node3D
var _cam_x := 0.0


func duration() -> float: return 45.0


func start_points() -> Array:
	return [Vector3(0, 0, -1.2), Vector3(0, 0, -0.4), Vector3(0, 0, 0.4), Vector3(0, 0, 1.2)]


func camera_at() -> Array: return [Vector3(-3.5, 7.0, 6.0), Vector3(2.5, 0, 0)]


func hooks_speed() -> float:
	return 1.4 + t * 0.07


func blade_z(i: int) -> float:
	return sin(t * (1.3 + i * 0.17) + i * 1.7) * (HALF_W - 0.2)


func build() -> void:
	meat_pit(Vector2(120, 30))
	var floor_m := pbr("concrete_floor_worn_001", 0.5, Color(0.6, 0.55, 0.52))
	box(Vector3(LENGTH + 10, 0.3, HALF_W * 2), Vector3(LENGTH / 2 - 3, -0.15, 0), floor_m)
	var wall := pbr("cracked_concrete_wall", 0.4, Color(0.55, 0.45, 0.42))
	for z in [-HALF_W - 0.2, HALF_W + 0.2]:
		box(Vector3(LENGTH + 10, 2.2, 0.4), Vector3(LENGTH / 2 - 3, 1.0, z), wall)
	# the way out
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 1.0, 0.3)
	green.emission_enabled = true
	green.emission = Color(0.2, 1.0, 0.3)
	box(Vector3(0.3, 0.05, HALF_W * 2), Vector3(LENGTH, 0.03, 0), green)
	label3d("EXIT", Vector3(LENGTH + 0.5, 2.6, 0), 96, Color(0.3, 1.0, 0.4))
	# blades on arms
	var steel := pbr("metal_plate", 1.0, Color(0.9, 0.9, 0.95))
	for i in BLADES.size():
		var b := box(Vector3(0.12, 0.7, 0.7), Vector3(BLADES[i], 0.45, 0), steel)
		box(Vector3(0.08, 2.0, 0.08), Vector3(0, 1.3, 0), pbr("rusty_metal_04"), b)
		_blade_nodes.append(b)
	# the hooks: a wall of chains and meat hooks
	_hook_wall = Node3D.new()
	add_child(_hook_wall)
	var chain := pbr("rusty_metal_04", 1.5)
	for k in 9:
		var z := -HALF_W + k * (HALF_W * 2 / 8.0)
		cylinder(0.04, 2.4, Vector3(0, 1.4, z), chain, _hook_wall)
		var hook := cylinder(0.09, 0.4, Vector3(0, 0.2, z), steel, _hook_wall)
		hook.rotation.z = 0.6
	# teeth along the way
	for k in 22:
		pickups.append(Vector3(rng.randf_range(4.0, LENGTH - 2.0), 0.2, rng.randf_range(-HALF_W + 0.3, HALF_W - 0.3)))
	for q in pickups:
		_teeth_nodes.append(tooth())
	music("res://assets_mp/opengameart/music/horror-loop/horror_loop.mp3.ogg", -8.0)


func clamp_pos(p: Node3D, pos: Vector3) -> Vector3:
	pos.z = clampf(pos.z, -HALF_W + 0.25, HALF_W - 0.25)
	pos.x = clampf(pos.x, hooks_x - 0.5, LENGTH + 1.0)
	return pos


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	return pos.x > -8.0


func speed_of(p: Node3D) -> float:
	return 1.15


func server_tick(dt: float) -> void:
	hooks_x += hooks_speed() * dt
	for p in alive():
		if p.data.get("done", false):
			continue
		if p.position.x >= LENGTH:
			p.data["done"] = true
			finish_order.append(p.info.player_id)
			add_score(p, 100 - finish_order.size() * 10)
			lobby.broadcast(_escaped.bind(p.info.player_id))
			_escaped(p.info.player_id)
			continue
		if p.position.x < hooks_x + 0.2:
			kill(p, "saw")
			continue
		for i in BLADES.size():
			if absf(p.position.x - BLADES[i]) < 0.3 and absf(p.position.z - blade_z(i)) < 0.45:
				kill(p, "saw")
				break
		if p.out:
			continue
		for i in pickups.size():
			if pickups[i].y > 0 and Vector2(pickups[i].x - p.position.x, pickups[i].z - p.position.z).length() < 0.55:
				pickups[i].y = -10.0
				add_score(p, 1)


@rpc func _escaped(id: int) -> void:
	for p in players:
		if p.info.player_id == id:
			p.data["done"] = true
			p.frozen = true
			p._act("happy", 999.0)


func over() -> bool:
	for p in alive():
		if not p.data.get("done", false):
			return false
	return true


func hz_state() -> Array:
	var got := []
	for i in pickups.size():
		if pickups[i].y < 0:
			got.append(i)
	return [hooks_x, got]


func apply_hz(s: Array) -> void:
	hooks_x = s[0]
	for i in s[1]:
		pickups[i].y = -10.0


func client_tick(dt: float) -> void:
	if started and not finished:
		hooks_x += hooks_speed() * dt
	_hook_wall.position.x = hooks_x
	for i in BLADES.size():
		_blade_nodes[i].position.z = blade_z(i)
	for i in pickups.size():
		_teeth_nodes[i].visible = pickups[i].y > 0
		_teeth_nodes[i].position = pickups[i] + Vector3(0, 0.1 * sin(t * 5.0 + i), 0)
	# the camera follows the pack (the last one still running, and the leader)
	var xs := []
	for p in alive():
		xs.append(p.position.x)
	if not xs.is_empty():
		var target: float = (xs.min() + xs.max()) / 2.0
		_cam_x = lerpf(_cam_x, target, minf(1.0, dt * 2.0))
	cam.position = Vector3(_cam_x - 3.0, 7.5, 6.5)
	cam.look_at(Vector3(_cam_x + 2.5, 0, 0))


func ai(p: Node3D, _dt: float) -> Dictionary:
	var dir := Vector2(1.0, 0.0)
	# dodge the next blade: wait for it to pass if it's coming at you
	for i in BLADES.size():
		var dx: float = BLADES[i] - p.position.x
		if dx > 0.0 and dx < 1.4:
			var bz := blade_z(i)
			var bz_soon := sin((t + 0.35) * (1.3 + i * 0.17) + i * 1.7) * (HALF_W - 0.2)
			if absf(bz_soon - p.position.z) < 0.8 or absf(bz - p.position.z) < 0.7:
				dir.x = 0.0 if p.position.x - hooks_x > 1.5 else 1.0
			dir.y = signf(p.position.z - bz) * 0.6
			break
	# a tooth just ahead
	for q in pickups:
		if q.y > 0 and q.x > p.position.x and q.x - p.position.x < 1.5:
			dir.y += signf(q.z - p.position.z) * 0.4
			break
	var sloppy: float = [0.85, 0.95, 1.0][clampi(p.ai_difficulty, 0, 2)]
	var e := _near_enemy(p, 1.0)
	return {"dir": dir * sloppy, "push": e != null and e.position.x > p.position.x and rng.randf() < 0.06}


func score_text(id: int) -> String:
	for p in players:
		if p.info.player_id == id and p.data.get("done", false):
			return "ESCAPED"
	return "%d TEETH" % score.get(id, 0) if score.get(id, 0) > 0 else ""
