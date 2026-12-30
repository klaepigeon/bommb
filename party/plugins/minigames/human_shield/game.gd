extends MeatArena
## HUMAN SHIELD (2v2), ported from the first MEAT PARTY. Each pair has a lane and a pile of
## parcels. The first of the pair carries, the other shields. Darts fly across from the wall
## guns; a dart in the carrier sends the parcel back to the start (and hurts), a dart in the
## shield just hurts. Deliver to the far end; most parcels when time's up wins.

const LEN := 14.0
const LANE_W := 2.6
const DART_SPEED := 9.0

var darts: Array = []      # [x, z, dir(+1/-1)]
var delivered := [0, 0]
var _fire := 1.0
var _dart_nodes: Array = []
var _parcel_nodes := {}


func duration() -> float: return 40.0


func camera_at() -> Array: return [Vector3(0, 12.5, 8.5), Vector3(0, 0, 0.6)]


func _lane_z(team: int) -> float:
	return -LANE_W * 0.75 if team == 0 else LANE_W * 0.75


func start_points() -> Array:
	return [Vector3(-LEN / 2 + 0.6, 0, _lane_z(0) - 0.5), Vector3(-LEN / 2 + 1.2, 0, _lane_z(0) + 0.5),
		Vector3(-LEN / 2 + 0.6, 0, _lane_z(1) - 0.5), Vector3(-LEN / 2 + 1.2, 0, _lane_z(1) + 0.5)]


func is_carrier(p: Node3D) -> bool:
	return players.filter(func(q): return q.team == p.team)[0] == p


func build() -> void:
	meat_pit()
	box(Vector3(LEN + 2, 0.3, LANE_W * 3.2), Vector3(0, -0.15, 0), pbr("concrete_floor_02", 0.5, Color(0.7, 0.65, 0.62)))
	var wall := pbr("cracked_concrete_wall", 0.4, Color(0.5, 0.42, 0.4))
	for z in [-LANE_W * 1.65, LANE_W * 1.65]:
		box(Vector3(LEN + 2, 1.2, 0.3), Vector3(0, 0.5, z), wall)
		for k in 5:
			cylinder(0.12, 0.5, Vector3(-LEN / 2 + 2.5 + k * 2.4, 0.8, z * 0.95), pbr("rusty_metal_04", 1.0)).rotation.x = PI / 2
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 1.0, 0.3)
	green.emission_enabled = true
	green.emission = Color(0.2, 1.0, 0.3)
	box(Vector3(0.3, 0.05, LANE_W * 3), Vector3(LEN / 2, 0.03, 0), green)
	box(Vector3(LEN + 2, 0.06, 0.08), Vector3(0, 0.03, 0), pbr("rusty_metal_02"))
	for p in players:
		if is_carrier(p):
			var parcel := box(Vector3(0.45, 0.35, 0.45), Vector3(0, 1.55, 0), pbr("weathered_brown_planks", 1.0, Color(0.8, 0.6, 0.5)), p)
			_parcel_nodes[p.info.player_id] = parcel


func clamp_pos(p: Node3D, pos: Vector3) -> Vector3:
	var lz := _lane_z(p.team)
	pos.z = clampf(pos.z, lz - LANE_W / 2 + 0.25, lz + LANE_W / 2 - 0.25)
	pos.x = clampf(pos.x, -LEN / 2, LEN / 2 + 0.3)
	return pos


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func speed_of(p: Node3D) -> float:
	return 0.75 if is_carrier(p) else 1.0


func over() -> bool:
	return false


func server_tick(dt: float) -> void:
	_fire -= dt
	if _fire <= 0.0:
		_fire = rng.randf_range(0.25, 0.55)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		darts.append([rng.randf_range(-LEN / 2 + 2.0, LEN / 2 - 1.0), -side * LANE_W * 1.55, side])
	for i in range(darts.size() - 1, -1, -1):
		var d: Array = darts[i]
		d[1] += d[2] * DART_SPEED * dt
		var hit := false
		for p in players:
			if absf(p.position.x - d[0]) < 0.35 and absf(p.position.z - d[1]) < 0.3:
				hit = true
				lobby.broadcast(_client_hit.bind(p.info.player_id, is_carrier(p)))
				_client_hit(p.info.player_id, is_carrier(p))
				break
		if hit or absf(d[1]) > LANE_W * 1.7:
			darts.remove_at(i)
	for p in players:
		if is_carrier(p) and p.position.x >= LEN / 2:
			delivered[p.team] += 1
			add_score(p, 1)
			lobby.broadcast(_client_back.bind(p.info.player_id))
			_client_back(p.info.player_id)


@rpc func _client_hit(id: int, carrier: bool) -> void:
	sfx(SQUISH[1], -8.0)
	for p in players:
		if p.info.player_id == id:
			DeathFx.spray(self, p.position + Vector3(0, 1.0, 0), Vector3(0, 1, 0), 12)
			p._act("hit", 0.5)
			if carrier:
				_client_back(id)


## the carrier goes back to the start (a new parcel, or after a dart)
@rpc func _client_back(id: int) -> void:
	for p in players:
		if p.info.player_id == id and p.is_mine():
			p.position.x = -LEN / 2 + 0.6
			p.knock = Vector3.ZERO


func winner_team() -> int:
	if delivered[0] == delivered[1]:
		return -1
	return 0 if delivered[0] > delivered[1] else 1


func hz_state() -> Array:
	return [darts.duplicate(true), delivered]


func apply_hz(s: Array) -> void:
	darts = s[0]
	delivered = s[1]


func client_tick(dt: float) -> void:
	if started and not finished:
		for d in darts:
			d[1] += d[2] * DART_SPEED * dt
	while _dart_nodes.size() < darts.size():
		var n := cylinder(0.03, 0.5, Vector3.ZERO, pbr("metal_plate", 1.0, Color(0.9, 0.9, 1.0)))
		n.rotation.x = PI / 2
		_dart_nodes.append(n)
	for i in _dart_nodes.size():
		_dart_nodes[i].visible = i < darts.size()
		if i < darts.size():
			_dart_nodes[i].position = Vector3(darts[i][0], 1.0, darts[i][1])


func ai(p: Node3D, _dt: float) -> Dictionary:
	var mate: Node3D = players.filter(func(q): return q.team == p.team and q != p)[0]
	if is_carrier(p):
		# go when the shield is beside you, on the gun side
		var dir := Vector2(1.0, 0.0)
		for d in darts:
			if absf(d[0] - p.position.x - 0.6) < 0.6 and signf(p.position.z - d[1]) == d[2] and absf(d[1] - p.position.z) < 2.0:
				dir.x = -0.4
		return {"dir": dir, "push": false}
	# the shield: stand between the carrier and the darts coming
	var side := -1.0
	for d in darts:
		if absf(d[0] - mate.position.x) < 1.5:
			side = -d[2]
			break
	var target := mate.position + Vector3(0.5, 0, side * 0.55)
	return {"dir": toward(p, target, 0.1), "push": false}


func score_text(id: int) -> String:
	for p in players:
		if p.info.player_id == id:
			return ("CARRIER  " if is_carrier(p) else "SHIELD  ") + str(delivered[p.team])
	return ""
