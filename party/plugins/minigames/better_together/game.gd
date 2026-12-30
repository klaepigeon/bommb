extends MeatArena
## BETTER TOGETHER (2v2), ported from the first MEAT PARTY. Chained to your partner: stray too
## far apart and the chain drags you back together. Cross the saws and the holes to the far
## end. If one of you goes in, the chain takes the other. First pair with both across wins.

const LEN := 18.0
const HALF_W := 3.2
const CHAIN := 1.8
const HOLES := [Rect2(-4.5, -3.2, 1.6, 2.6), Rect2(-1.0, 0.4, 1.8, 2.8), Rect2(2.2, -2.6, 1.4, 2.6), Rect2(5.4, -0.6, 1.6, 2.4), Rect2(-1.0, -3.2, 1.0, 1.4)]
const SAWS := [-6.5, -2.4, 0.8, 4.0, 7.2]

var across := {}
var _saw_nodes: Array = []
var _chain_nodes := {}


func duration() -> float: return 45.0


func camera_at() -> Array: return [Vector3(0, 13.0, 8.5), Vector3(0, 0, 0.6)]


func start_points() -> Array:
	return [Vector3(-LEN / 2 + 0.5, 0, -2.2), Vector3(-LEN / 2 + 0.5, 0, -1.2), Vector3(-LEN / 2 + 0.5, 0, 1.2), Vector3(-LEN / 2 + 0.5, 0, 2.2)]


func saw_z(i: int) -> float:
	return sin(t * (1.1 + i * 0.13) + i * 2.1) * (HALF_W - 0.4)


func build() -> void:
	meat_pit(Vector2(60, 30))
	var floor_m := pbr("stone_tiles_02", 0.6, Color(0.65, 0.6, 0.58))
	# the floor, with the holes cut out (a grid of tiles, skipping the holes)
	var step := 0.5
	var x := -LEN / 2 - 1.0
	while x < LEN / 2 + 1.0:
		var z := -HALF_W
		while z < HALF_W:
			var c := Vector3(x + step / 2, 0, z + step / 2)
			if ground_at(null, c):
				box(Vector3(step, 0.3, step), c - Vector3(0, 0.15, 0), floor_m)
			z += step
		x += step
	var steel := pbr("metal_plate", 1.0, Color(0.9, 0.9, 0.95))
	for sx in SAWS:
		var s := cylinder(0.55, 0.06, Vector3(sx, 0.35, 0), steel)
		s.rotation.x = PI / 2
		_saw_nodes.append(s)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 1.0, 0.3)
	green.emission_enabled = true
	green.emission = Color(0.2, 1.0, 0.3)
	box(Vector3(0.3, 0.05, HALF_W * 2), Vector3(LEN / 2, 0.03, 0), green)
	var chain := pbr("rusty_metal_04", 2.0)
	for team in 2:
		var n := cylinder(0.035, 1.0, Vector3.ZERO, chain)
		_chain_nodes[team] = n


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	if absf(pos.z) > HALF_W or pos.x < -LEN / 2 - 1.0 or pos.x > LEN / 2 + 1.0:
		return false
	for h in HOLES:
		if h.has_point(Vector2(pos.x, pos.z)):
			return false
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.z = clampf(pos.z, -HALF_W + 0.2, HALF_W - 0.2)
	pos.x = clampf(pos.x, -LEN / 2 - 0.8, LEN / 2 + 0.8)
	return pos


func mate_of(p: Node3D) -> Node3D:
	return players.filter(func(q): return q.team == p.team and q != p)[0]


func drift(p: Node3D) -> Vector3:
	var m := mate_of(p)
	var d: Vector3 = m.position - p.position
	d.y = 0
	if d.length() > CHAIN:
		return d.normalized() * (d.length() - CHAIN) * 9.0
	return Vector3.ZERO


func server_tick(_dt: float) -> void:
	for p in alive():
		for i in SAWS.size():
			if absf(p.position.x - SAWS[i]) < 0.45 and absf(p.position.z - saw_z(i)) < 0.6:
				kill(p, "saw")
				break
	# the chain takes the partner of anyone who's gone in
	for p in players:
		if p.out and not mate_of(p).out:
			kill(mate_of(p), "fall" if p.falling else "saw")
	for p in alive():
		if p.position.x >= LEN / 2:
			across[p.info.player_id] = true


## a pair both across, or a pair both gone
func _decided() -> int:
	for team in 2:
		var pair := players.filter(func(q): return q.team == team)
		if pair.all(func(q): return across.has(q.info.player_id)):
			return team
		if pair.all(func(q): return q.out):
			return 1 - team
	return -2


func over() -> bool:
	return _decided() != -2


func winner_team() -> int:
	var d := _decided()
	if d != -2:
		return d
	var a := players.filter(func(q): return q.team == 0 and not q.out).size()
	var b := players.filter(func(q): return q.team == 1 and not q.out).size()
	if a != b:
		return 0 if a > b else 1
	# both still in, nobody across: further along wins
	var ax := 0.0
	var bx := 0.0
	for q in players:
		if q.team == 0:
			ax += q.position.x
		else:
			bx += q.position.x
	return -1 if absf(ax - bx) < 0.5 else (0 if ax > bx else 1)


func client_tick(_dt: float) -> void:
	for i in SAWS.size():
		_saw_nodes[i].position.z = saw_z(i)
		_saw_nodes[i].rotate_object_local(Vector3.UP, 0.4)
	for team in 2:
		var pair := players.filter(func(q): return q.team == team)
		var a: Vector3 = pair[0].position + Vector3(0, 0.9, 0)
		var b: Vector3 = pair[1].position + Vector3(0, 0.9, 0)
		var n: MeshInstance3D = _chain_nodes[team]
		n.visible = not pair[0].out and not pair[1].out
		n.position = (a + b) / 2
		(n.mesh as CylinderMesh).height = a.distance_to(b)
		if a.distance_to(b) > 0.01:
			n.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
			n.rotate_object_local(Vector3.RIGHT, PI / 2)


func ai(p: Node3D, _dt: float) -> Dictionary:
	# a few metres ahead, steer around holes and away from the saws; don't outrun the partner
	var m := mate_of(p)
	var dir := Vector2(1.0, (m.position.z - p.position.z) * 0.2)
	var ahead := p.position + Vector3(0.9, 0, 0)
	if not ground_at(p, ahead):
		dir = Vector2(0.15, 1.0 if not ground_at(p, ahead + Vector3(0, 0, -1.2)) else -1.0)
	for i in SAWS.size():
		var dx: float = SAWS[i] - p.position.x
		if dx > 0.0 and dx < 1.3 and absf(saw_z(i) - p.position.z) < 1.4:
			dir.x = -0.2
	if p.position.x - m.position.x > 1.2:
		dir.x = minf(dir.x, 0.0)
	var sloppy: float = [0.7, 0.9, 1.0][clampi(p.ai_difficulty, 0, 2)]
	return {"dir": dir.normalized() * sloppy, "push": false}


func score_text(id: int) -> String:
	return "ACROSS" if across.has(id) else ""
