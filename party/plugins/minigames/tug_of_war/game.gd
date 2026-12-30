extends MeatArena
## TUG OF WAR (2v2), ported from the first MEAT PARTY. A rope over a pit. Press on the BEAT
## to pull (the ring flashes; the closer to the beat, the harder the pull). Off the beat and
## you slip (your pair gives ground). Drag the other pair into the pit; the further side
## wins if time runs out.

const BEAT := 0.65
const WINDOW := 0.16
const EDGE := 3.0

var rope := 0.0           # + toward team 1's side (team 0 winning drags it to -)
var _ring: MeshInstance3D
var _rope_node: Node3D
var _last_press := {}


func duration() -> float: return 30.0


func camera_at() -> Array: return [Vector3(0, 6.5, 8.0), Vector3(0, 0.6, 0)]


func _spot(p: Node3D) -> Vector3:
	var mates := players.filter(func(q): return q.team == p.team)
	var k := mates.find(p)
	var side := -1.0 if p.team == 0 else 1.0
	return Vector3(rope + side * (2.0 + k * 1.1), 0, 0)


func start_points() -> Array:
	return [Vector3(-2, 0, 0), Vector3(-3.1, 0, 0), Vector3(2, 0, 0), Vector3(3.1, 0, 0)]


func build() -> void:
	meat_pit(Vector2(40, 30), -3.0)
	var plat := pbr("weathered_planks", 0.6)
	box(Vector3(6, 0.4, 3), Vector3(-5.5, -0.2, 0), plat)
	box(Vector3(6, 0.4, 3), Vector3(5.5, -0.2, 0), plat)
	label3d("THE PIT", Vector3(0, -1.0, 1.0), 72, Color(0.85, 0.15, 0.1))
	_rope_node = Node3D.new()
	add_child(_rope_node)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.55, 0.42, 0.28)
	rm.roughness = 0.9
	var r := cylinder(0.05, 12.0, Vector3(0, 0.9, 0), rm, _rope_node)
	r.rotation.z = PI / 2
	var flag := StandardMaterial3D.new()
	flag.albedo_color = Color(0.9, 0.1, 0.05)
	box(Vector3(0.1, 0.4, 0.3), Vector3(0, 0.75, 0), flag, _rope_node)
	var ring_m := StandardMaterial3D.new()
	ring_m.albedo_color = Color(1, 0.85, 0.3, 0.0)
	ring_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring = cylinder(0.6, 0.02, Vector3(0, 2.4, 0), ring_m)
	_ring.rotation.x = PI / 2


## how close to a beat (0 off, 1 on it)
func on_beat() -> float:
	var ph := fmod(t, BEAT)
	var d := minf(ph, BEAT - ph)
	return clampf(1.0 - d / WINDOW, 0.0, 1.0)


## planted at the rope: the button pulls, the stick does nothing
func speed_of(_p: Node3D) -> float:
	return 0.0


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func on_action(p: Node3D) -> bool:
	var q := on_beat()
	send(_pull.bind(p.info.player_id, q))
	if multiplayer.is_server():
		_pull(p.info.player_id, q)
	p._act("kick", 0.3)
	return true


@rpc("any_peer") func _pull(id: int, q: float) -> void:
	if not multiplayer.is_server() or not started or finished:
		return
	if _last_press.get(id, -1.0) > t - BEAT * 0.5:
		return
	_last_press[id] = t
	var team := 0
	for p in players:
		if p.info.player_id == id:
			team = p.team
	var side := -1.0 if team == 0 else 1.0
	rope += side * (0.34 * q if q > 0.0 else -0.1)


func server_tick(_dt: float) -> void:
	if absf(rope) >= EDGE:
		var loser := 1 if rope < 0 else 0
		for p in alive():
			if p.team == loser:
				kill(p, "fall")


func over() -> bool:
	return absf(rope) >= EDGE


func winner_team() -> int:
	if absf(rope) < 0.15:
		return -1
	return 0 if rope < 0 else 1


func hz_state() -> Array:
	return [rope]


func apply_hz(s: Array) -> void:
	rope = s[0]


func client_tick(dt: float) -> void:
	_rope_node.position.x = lerpf(_rope_node.position.x, rope, minf(1.0, dt * 8.0))
	var m: StandardMaterial3D = _ring.material_override
	m.albedo_color.a = on_beat() * 0.9
	_ring.scale = Vector3.ONE * (1.0 + on_beat() * 0.6)
	for p in players:
		if p.out or not p.is_mine():
			continue
		var s := _spot(p)
		p.position.x = lerpf(p.position.x, s.x, minf(1.0, dt * 6.0))
		p.position.z = 0.0
		p._facing = PI / 2 if p.team == 0 else -PI / 2


func _server_process(dt: float) -> void:
	super(dt)
	for p in players:
		if not p.out and p.is_mine():
			p.position.x = lerpf(p.position.x, _spot(p).x, minf(1.0, dt * 6.0))
			p.position.z = 0.0
			p._facing = PI / 2 if p.team == 0 else -PI / 2


func action_cooldown(_p: Node3D) -> float:
	return 0.3


func ai(p: Node3D, _dt: float) -> Dictionary:
	# a bot picks, once a beat, how close to it it'll press
	var beat_n := floori((t + BEAT / 2) / BEAT)
	if p.data.get("beat", -1) != beat_n:
		var skill: float = [0.5, 0.7, 0.85][clampi(p.ai_difficulty, 0, 2)]
		p.data["beat"] = beat_n
		p.data["aim"] = rng.randf_range(skill, 1.0) if rng.randf() < 0.85 else 0.0
		p.data["done"] = false
	var press: bool = not p.data["done"] and p.data["aim"] > 0.0 and on_beat() >= p.data["aim"] - 0.02
	if press:
		p.data["done"] = true
	return {"push": press}


func score_text(_id: int) -> String: return ""
