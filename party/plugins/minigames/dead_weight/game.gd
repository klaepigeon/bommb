extends MeatArena
## DEAD WEIGHT (FFA), ported from the first MEAT PARTY. Everyone has a pressure plate with a
## number on it. Crates lie about. When the clock runs out, each plate has to hold exactly
## its number, or it springs (and takes its owner with it). Walk over a loose crate to pick
## it up (one at a time); ACTION drops it, or takes one off the plate you're on (anyone's).
## There are exactly enough crates for everyone to get it right.

const PLATE_R := 0.8

var targets := {}         # id -> number
var crates: Array = []    # [x, z, carried_by (id or -1), on_plate (id or -1)]
var _plate_pos := {}
var _crate_nodes: Array = []
var _labels := {}


func duration() -> float: return 30.0


func camera_at() -> Array: return [Vector3(0, 10.5, 7.5), Vector3(0, 0, 0.3)]


func start_points() -> Array:
	return [Vector3(-2.2, 0, -1.4), Vector3(2.2, 0, -1.4), Vector3(-2.2, 0, 1.4), Vector3(2.2, 0, 1.4)]


func build() -> void:
	meat_pit()
	box(Vector3(10, 0.3, 7), Vector3(0, -0.15, 0), pbr("concrete_floor_02", 0.5, Color(0.65, 0.6, 0.58)))
	var corners := [Vector3(-3.8, 0, -2.4), Vector3(3.8, 0, -2.4), Vector3(-3.8, 0, 2.4), Vector3(3.8, 0, 2.4)]
	var total := 0
	for k in players.size():
		var id: int = players[k].info.player_id
		var n := rng.randi_range(0, 3)
		targets[id] = n
		total += n
		_plate_pos[id] = corners[k]
		var pm := pbr("metal_plate", 1.0, Color(0.8, 0.75, 0.7))
		cylinder(PLATE_R, 0.08, corners[k] + Vector3(0, 0.04, 0), pm)
		_labels[id] = label3d("%d" % n, corners[k] + Vector3(0, 1.8, 0), 120, Color(0.95, 0.85, 0.4))
		label3d(players[k].info.name, corners[k] + Vector3(0, 1.2, 0), 40)
	if total == 0:
		targets[players[0].info.player_id] = 1
		_labels[players[0].info.player_id].text = "1"
		total = 1
	for k in total:
		crates.append([rng.randf_range(-2.0, 2.0), rng.randf_range(-1.5, 1.5), -1, -1])


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.x = clampf(pos.x, -4.7, 4.7)
	pos.z = clampf(pos.z, -3.2, 3.2)
	return pos


func plate_at(pos: Vector3) -> int:
	for id in _plate_pos:
		if Vector2(pos.x - _plate_pos[id].x, pos.z - _plate_pos[id].z).length() < PLATE_R:
			return id
	return -1


func carrying(id: int) -> int:
	for i in crates.size():
		if crates[i][2] == id:
			return i
	return -1


func on_plate(id: int) -> int:
	var n := 0
	for c in crates:
		if c[3] == id:
			n += 1
	return n


func on_action(p: Node3D) -> bool:
	send(_act_request.bind(p.info.player_id))
	if multiplayer.is_server():
		_act_request(p.info.player_id)
	return true


func action_cooldown(_p: Node3D) -> float:
	return 0.35


@rpc("any_peer") func _act_request(id: int) -> void:
	if not multiplayer.is_server() or finished:
		return
	var p: Node3D = null
	for q in players:
		if q.info.player_id == id:
			p = q
	if p == null or p.out:
		return
	var held := carrying(id)
	var plate := plate_at(p.position)
	if held >= 0:
		crates[held][2] = -1
		crates[held][3] = plate
		var at := p.position
		if plate >= 0:
			var k := on_plate(plate)
			at = _plate_pos[plate] + Vector3(cos(k * 2.1) * 0.35, 0, sin(k * 2.1) * 0.35)
		crates[held][0] = at.x
		crates[held][1] = at.z
	elif plate >= 0:
		for c in crates:
			if c[3] == plate and c[2] == -1:
				c[3] = -1
				c[2] = id
				break


func server_tick(_dt: float) -> void:
	for p in alive():
		var id: int = p.info.player_id
		var held := carrying(id)
		if held >= 0:
			crates[held][0] = p.position.x
			crates[held][1] = p.position.z
			continue
		for c in crates:
			if c[2] == -1 and c[3] == -1 and Vector2(c[0] - p.position.x, c[1] - p.position.z).length() < 0.5:
				c[2] = id
				break
	if t >= duration() - 0.05:
		_judge()


var _judged := false


func _judge() -> void:
	if _judged:
		return
	_judged = true
	for p in alive():
		var id: int = p.info.player_id
		if on_plate(id) == targets[id]:
			add_score(p, 5)
		else:
			kill(p, "crush")


func over() -> bool:
	return false


func hz_state() -> Array:
	return crates.duplicate(true)


func apply_hz(s: Array) -> void:
	crates = s


func client_tick(_dt: float) -> void:
	while _crate_nodes.size() < crates.size():
		_crate_nodes.append(box(Vector3(0.45, 0.45, 0.45), Vector3.ZERO, pbr("wooden_crate_01" if false else "weathered_brown_planks", 1.2, Color(0.8, 0.65, 0.5))))
	for i in crates.size():
		var c: Array = crates[i]
		var y := 1.7 if c[2] != -1 else 0.25
		var target := Vector3(c[0], y, c[1])
		_crate_nodes[i].position = _crate_nodes[i].position.lerp(target, 0.4)
	for id in _labels:
		var n := on_plate(id)
		_labels[id].modulate = Color(0.3, 1.0, 0.4) if n == targets[id] else (Color(1.0, 0.3, 0.2) if n > targets[id] else Color(0.95, 0.85, 0.4))
		_labels[id].text = "%d / %d" % [n, targets[id]]


func ai(p: Node3D, _dt: float) -> Dictionary:
	var id: int = p.info.player_id
	var mine: Vector3 = _plate_pos[id]
	var have := on_plate(id)
	var held := carrying(id)
	if held >= 0:
		if have < targets[id]:
			# take it home and drop it
			return {"dir": toward(p, mine, 0.2), "push": plate_at(p.position) == id}
		# carrying one we don't need: drop it away from the plates
		return {"dir": toward(p, Vector3(0, 0, 0), 0.4), "push": Vector2(p.position.x, p.position.z).length() < 0.6}
	if have > targets[id]:
		return {"dir": toward(p, mine, 0.2), "push": plate_at(p.position) == id}
	if have < targets[id]:
		# the nearest loose crate; or steal one off a plate that has too many (or anyone's)
		var best := Vector3.INF
		for c in crates:
			if c[2] == -1 and c[3] == -1:
				var at := Vector3(c[0], 0, c[1])
				if at.distance_to(p.position) < best.distance_to(p.position):
					best = at
		if best != Vector3.INF:
			return {"dir": toward(p, best, 0.0)}
		for oid in _plate_pos:
			if oid != id and on_plate(oid) > 0 and (on_plate(oid) > targets[oid] or p.ai_difficulty >= 1):
				return {"dir": toward(p, _plate_pos[oid], 0.2), "push": plate_at(p.position) == oid}
	return {"dir": _wander(p) * 0.3}


func score_text(id: int) -> String:
	return ""
