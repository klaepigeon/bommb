extends MeatArena
## THE CONTROLLER (1v3), ported from the first MEAT PARTY. The one runs the machines: their
## puppet floats in the booth above the floor and moves a target; ACTION slams a press down
## on it (it glows first). The three run for the exit across the factory floor. If any one of
## them gets out, the three win; if the presses get them all, or time runs out, the one wins.

const LEN := 16.0
const HALF_W := 4.5
const WARN := 0.7
const COOLDOWN := 1.1
const BOOTH_Y := 3.5

var slams: Array = []        # [x, z, t_hit]
var escaped := false
var _cd := 0.0
var _slam_nodes: Array = []
var _target: MeshInstance3D


func duration() -> float: return 35.0


func camera_at() -> Array: return [Vector3(0, 14.0, 9.5), Vector3(0, 0, 0.8)]


func controller() -> Node3D:
	return players.filter(func(q): return q.team == 1)[0]


func start_points() -> Array:
	return [Vector3(-LEN / 2 + 0.5, 0, -1.5), Vector3(-LEN / 2 + 0.5, 0, 0), Vector3(-LEN / 2 + 0.5, 0, 1.5), Vector3(0, 0, 0)]


func build() -> void:
	meat_pit()
	box(Vector3(LEN + 2, 0.3, HALF_W * 2), Vector3(0, -0.15, 0), pbr("concrete_floor_worn_001", 0.5, Color(0.6, 0.56, 0.54)))
	# crates to hide behind
	for k in 9:
		var x := rng.randf_range(-LEN / 2 + 3, LEN / 2 - 2)
		var z := rng.randf_range(-HALF_W + 0.8, HALF_W - 0.8)
		var c := box(Vector3(1.0, 1.0, 1.0), Vector3(x, 0.5, z), pbr("wood_cabinet_worn_long", 1.0))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1, 1, 1)
		cs.shape = bs
		body.collision_layer = 2
		body.add_child(cs)
		c.add_child(body)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 1.0, 0.3)
	green.emission_enabled = true
	green.emission = Color(0.2, 1.0, 0.3)
	box(Vector3(0.3, 2.4, 1.6), Vector3(LEN / 2 + 0.6, 1.2, 0), green)
	label3d("EXIT", Vector3(LEN / 2 + 0.6, 3.0, 0), 80, Color(0.3, 1.0, 0.4))
	label3d("THE CONTROLLER", Vector3(0, BOOTH_Y + 2.2, -HALF_W), 64, Color(0.9, 0.2, 0.1))
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1, 0.1, 0.05, 0.5)
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.emission_enabled = true
	red.emission = Color(1, 0.1, 0.05)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target = cylinder(0.75, 0.03, Vector3(0, 0.03, 0), red)
	controller().floor_y = BOOTH_Y


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.z = clampf(pos.z, -HALF_W + 0.3, HALF_W - 0.3)
	pos.x = clampf(pos.x, -LEN / 2, LEN / 2 + 0.5)
	return pos


func speed_of(p: Node3D) -> float:
	return 1.5 if p.team == 1 else 1.0


## the Controller's button slams a press on their target
func on_action(p: Node3D) -> bool:
	if p.team != 1:
		return false
	send(_slam_request.bind(Vector2(p.position.x, p.position.z)))
	if multiplayer.is_server():
		_slam_request(Vector2(p.position.x, p.position.z))
	return true


@rpc("any_peer") func _slam_request(at: Vector2) -> void:
	if not multiplayer.is_server() or _cd > 0.0 or finished:
		return
	_cd = COOLDOWN
	slams.append([at.x, at.y, t + WARN])


func server_tick(dt: float) -> void:
	_cd = maxf(0.0, _cd - dt)
	for i in range(slams.size() - 1, -1, -1):
		var s: Array = slams[i]
		if t >= s[2]:
			for p in alive():
				if p.team == 0 and Vector2(p.position.x - s[0], p.position.z - s[1]).length() < 0.85:
					kill(p, "crush")
		if t >= s[2] + 0.5:
			slams.remove_at(i)
	for p in alive():
		if p.team == 0 and p.position.x >= LEN / 2:
			escaped = true


func over() -> bool:
	return escaped or players.filter(func(q): return q.team == 0 and not q.out).is_empty()


func winner_team() -> int:
	return 0 if escaped else 1


func hz_state() -> Array:
	return slams.duplicate(true)


func apply_hz(s: Array) -> void:
	slams = s


func client_tick(dt: float) -> void:
	var c := controller()
	_target.position = Vector3(c.position.x, 0.03, c.position.z)
	while _slam_nodes.size() < slams.size():
		_slam_nodes.append(box(Vector3(1.5, 0.6, 1.5), Vector3.ZERO, pbr("rusty_metal_04", 0.7)))
	for i in _slam_nodes.size():
		var on := i < slams.size()
		_slam_nodes[i].visible = on
		if on:
			var s: Array = slams[i]
			var k := clampf((s[2] - t) / WARN, 0.0, 1.0)
			_slam_nodes[i].position = Vector3(s[0], 0.3 + k * k * 5.0, s[1])


func ai(p: Node3D, _dt: float) -> Dictionary:
	if p.team == 1:
		# lead the runner closest to the exit
		var best: Node3D = null
		for q in alive():
			if q.team == 0 and (best == null or q.position.x > best.position.x):
				best = q
		if best == null:
			return {}
		var lead: Vector3 = best.position + Vector3(0.9, 0, 0)
		var close: bool = Vector2(lead.x - p.position.x, lead.z - p.position.z).length() < 0.6
		return {"dir": toward(p, lead, 0.1), "push": close and rng.randf() < 0.25}
	# runners: for the exit, swerve away from a glowing target
	var dir := Vector2(1.0, sin(t * 1.7 + p.info.player_id * 2.0) * 0.6)
	for s in slams:
		var d := Vector2(p.position.x - s[0], p.position.z - s[1])
		if d.length() < 1.4:
			dir = d.normalized()
	var c := controller()
	var cd := Vector2(p.position.x - c.position.x, p.position.z - c.position.z)
	if cd.length() < 1.2:
		dir += cd.normalized() * 0.8
	return {"dir": dir.normalized() * [0.75, 0.9, 1.0][clampi(p.ai_difficulty, 0, 2)], "push": false}


func score_text(id: int) -> String:
	for p in players:
		if p.info.player_id == id:
			return "THE CONTROLLER" if p.team == 1 else "RUNNER"
	return ""
