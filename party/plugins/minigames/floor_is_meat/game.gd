extends MeatArena
## FLOOR IS MEAT (FFA), ported from the first MEAT PARTY. A floor of steel plates over a pit
## of meat. One by one the plates go: each glows red and shakes, then drops; later whole
## rows. Shove whoever's next to you off their plate. Fall in and you're out. Last on their
## feet wins, or everyone still up when the time's out.

const COLS := 7
const ROWS := 5
const TILE := 1.25
const WARN := 1.6

var plates: Array = []      # per plate: 0 up, 1 shaking, 2 gone
var _since: Array = []      # time each plate started shaking
var _next := 2.5
var _nodes: Array = []
var _mats: Array = []


func duration() -> float: return 40.0


func camera_at() -> Array: return [Vector3(0, 9.5, 6.8), Vector3(0, 0, 0.4)]


func start_points() -> Array:
	return [_centre(1, 1), _centre(5, 1), _centre(1, 3), _centre(5, 3)]


func _centre(c: int, r: int) -> Vector3:
	return Vector3((c - (COLS - 1) / 2.0) * TILE, 0, (r - (ROWS - 1) / 2.0) * TILE)


func _index_at(pos: Vector3) -> int:
	var c := roundi(pos.x / TILE + (COLS - 1) / 2.0)
	var r := roundi(pos.z / TILE + (ROWS - 1) / 2.0)
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return -1
	var local := Vector2(pos.x, pos.z) - Vector2(_centre(c, r).x, _centre(c, r).z)
	if absf(local.x) > TILE * 0.5 or absf(local.y) > TILE * 0.5:
		return -1
	return r * COLS + c


func build() -> void:
	meat_pit()
	for i in COLS * ROWS:
		plates.append(0)
		_since.append(0.0)
		var m := pbr("metal_plate", 0.8, Color(0.7, 0.68, 0.66))
		m.emission_enabled = true
		m.emission = Color(1.0, 0.08, 0.04)
		m.emission_energy_multiplier = 0.0
		var n := box(Vector3(TILE - 0.08, 0.25, TILE - 0.08), _centre(i % COLS, i / COLS) - Vector3(0, 0.125, 0), m)
		_nodes.append(n)
		_mats.append(m)
	# hooks hanging over the pit
	var chain := pbr("rusty_metal_04", 1.0)
	for k in 6:
		var x := rng.randf_range(-6, 6)
		var z := rng.randf_range(-4.5, 4.5)
		if absf(x) < 4.6 and absf(z) < 3.4:
			continue
		cylinder(0.04, 6.0, Vector3(x, 3.0, z), chain)


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	var i := _index_at(pos)
	return i >= 0 and plates[i] != 2


func server_tick(_dt: float) -> void:
	# shaking plates drop
	for i in plates.size():
		if plates[i] == 1 and t - _since[i] >= WARN:
			plates[i] = 2
	_next -= _dt
	if _next <= 0.0:
		var up := []
		for i in plates.size():
			if plates[i] == 0:
				up.append(i)
		# later, whole rows (or columns) go
		var many := t > duration() * 0.45 and rng.randf() < 0.35
		if many and up.size() > 8:
			var row := rng.randi() % ROWS
			for c in COLS:
				var i := row * COLS + c
				if plates[i] == 0 and rng.randf() < 0.85:
					_shake(i)
		elif up.size() > 3:
			_shake(up[rng.randi() % up.size()])
		_next = lerpf(1.6, 0.55, clampf(t / duration(), 0.0, 1.0))


func _shake(i: int) -> void:
	plates[i] = 1
	_since[i] = t


func hz_state() -> Array:
	return plates.duplicate()


func apply_hz(s: Array) -> void:
	for i in s.size():
		if s[i] == 1 and plates[i] != 1:
			_since[i] = t
		plates[i] = s[i]


func client_tick(dt: float) -> void:
	for i in _nodes.size():
		var n: Node3D = _nodes[i]
		var base := _centre(i % COLS, i / COLS) - Vector3(0, 0.125, 0)
		match plates[i]:
			0:
				n.position = base
				_mats[i].emission_energy_multiplier = 0.0
			1:
				var k := clampf((t - _since[i]) / WARN, 0.0, 1.0)
				n.position = base + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * 0.04 * k
				_mats[i].emission_energy_multiplier = (0.5 + 0.5 * sin(t * 25.0)) * (0.5 + k * 2.0)
			2:
				n.position.y = maxf(n.position.y - dt * 9.0, -6.0)
				_mats[i].emission_energy_multiplier = 0.0


func ai(p: Node3D, _dt: float) -> Dictionary:
	# head for the safest standing plate nearby (up, far from shaking ones, toward the middle)
	var here := _index_at(p.position)
	var best := here
	var best_s := -INF
	for i in plates.size():
		if plates[i] != 0:
			continue
		var c := _centre(i % COLS, i / COLS)
		var s := -c.distance_to(p.position) * 0.6 - c.length() * 0.25
		for j in plates.size():
			if plates[j] != 0 and _centre(j % COLS, j / COLS).distance_to(c) < TILE * 1.1:
				s -= 0.6
		for q in alive():
			if q != p and q.position.distance_to(c) < 0.8:
				s -= 1.0
		if s > best_s:
			best_s = s
			best = i
	var dir := Vector2.ZERO
	if best >= 0:
		dir = toward(p, _centre(best % COLS, best / COLS), 0.2)
	var e := _near_enemy(p, 1.1)
	return {"dir": dir, "push": e != null and rng.randf() < 0.05}


func score_text(_id: int) -> String: return ""
