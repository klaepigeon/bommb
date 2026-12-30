extends MeatArena
## SPIN CYCLE (FFA), ported from the first MEAT PARTY. Inside an industrial washing drum. It
## turns and carries you up the side; run against it to stay near the bottom. Too high and
## you lose your footing and come down hard (BALANCE goes; at nothing you're out). The drum
## REVERSES (the lights stutter first) and speeds up; loose bricks tumble down from the top
## (watch for the shadow).
##
## The floor is the drum's curve, seen end on: x is round the drum, z along it.

const R := 4.0
const FALL_AT := 1.15          # radians from the bottom
const DEPTH := 2.6
const REVERSE_WARN := 1.5
const BALANCE := 4

var dir_sign := 1.0
var spin := 0.9
var _next_reverse := 6.0
var _warn_t := -10.0
var bricks: Array = []      # [x, z, t_land]
var balance := {}
var _drum: Node3D
var _lights: Array = []
var _brick_nodes: Array = []
var _shadow_nodes: Array = []


func duration() -> float: return 35.0


func camera_at() -> Array: return [Vector3(0, 3.4, 9.5), Vector3(0, 1.4, 0)]


func env_colour() -> Color: return Color(0.04, 0.04, 0.05)


func start_points() -> Array:
	return [Vector3(-1.2, 0, -0.8), Vector3(1.2, 0, -0.8), Vector3(-0.4, 0, 0.8), Vector3(0.4, 0, 0.8)]


## x is where you are across the drum (as seen on screen); the floor curves up to the sides
func _angle(x: float) -> float:
	return asin(clampf(x / R, -1.0, 1.0))


func height_at(_p: Node3D, pos: Vector3) -> float:
	return R - sqrt(maxf(0.0, R * R - pos.x * pos.x))


func build() -> void:
	for p in players:
		balance[p.info.player_id] = BALANCE
	_drum = Node3D.new()
	_drum.position = Vector3(0, R, 0)
	add_child(_drum)
	var steel := pbr("metal_plate", 0.7, Color(0.75, 0.75, 0.8))
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	# the drum: steel slats round the inside, with holes, so you can see it turn
	var n := 28
	for i in n:
		var a := TAU * i / n
		var slat := box(Vector3(TAU * R / n * 0.86, 0.12, DEPTH * 2 + 0.4), Vector3(sin(a), -cos(a), 0) * (R + 0.06), steel, _drum)
		slat.rotation.z = a
	# the back wall and the door seal
	var back := cylinder(R + 0.3, 0.2, Vector3(0, 0, -DEPTH - 0.3), pbr("rusty_metal_02", 0.6), _drum)
	back.rotation.x = PI / 2
	var ring := TorusMesh.new()
	ring.inner_radius = R - 0.05
	ring.outer_radius = R + 0.45
	var mi := MeshInstance3D.new()
	mi.mesh = ring
	mi.rotation.x = PI / 2
	mi.position = Vector3(0, R, DEPTH + 0.3)
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.08, 0.08, 0.09)
	rubber.roughness = 0.6
	mi.material_override = rubber
	add_child(mi)
	for k in 3:
		var l := OmniLight3D.new()
		l.position = Vector3((k - 1) * 2.4, R * 1.6, 0)
		l.omni_range = 7
		l.light_color = Color(0.85, 0.9, 1.0)
		l.light_energy = 1.4
		add_child(l)
		_lights.append(l)
	music("res://assets_mp/opengameart/music/creepy/CrEEP.ogg", -10.0)


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.z = clampf(pos.z, -DEPTH + 0.3, DEPTH - 0.3)
	pos.x = clampf(pos.x, -R * sin(FALL_AT) - 0.15, R * sin(FALL_AT) + 0.15)
	return pos


func drift(p: Node3D) -> Vector3:
	# the drum carries you up its side; more the higher you are
	return Vector3(dir_sign * spin * R * 0.42 * (1.0 + absf(_angle(p.position.x)) * 0.25), 0, 0)


func server_tick(dt: float) -> void:
	spin = minf(0.8 + t * 0.028, 1.75)
	_next_reverse -= dt
	if _next_reverse <= REVERSE_WARN and _warn_t < t - REVERSE_WARN - 0.1:
		_warn_t = t
	if _next_reverse <= 0.0:
		dir_sign = -dir_sign
		_next_reverse = rng.randf_range(4.0, 7.5)
	# bricks: a shadow first, then a brick
	if rng.randf() < dt * (0.9 + t * 0.05):
		bricks.append([rng.randf_range(-R * 0.8, R * 0.8), rng.randf_range(-DEPTH + 0.4, DEPTH - 0.4), t + 1.2])
	for i in range(bricks.size() - 1, -1, -1):
		var b: Array = bricks[i]
		if t >= b[2]:
			for p in alive():
				if Vector2(p.position.x - b[0], p.position.z - b[1]).length() < 0.6:
					_lose(p, "crush")
			bricks.remove_at(i)
	for p in alive():
		if absf(_angle(p.position.x)) > FALL_AT:
			_lose(p, "crush")
			if not p.out:
				lobby.broadcast(_tumble.bind(p.info.player_id))
				_tumble(p.info.player_id)


func _lose(p: Node3D, how: String) -> void:
	balance[p.info.player_id] -= 1
	lobby.broadcast(_client_balance.bind(p.info.player_id, balance[p.info.player_id]))
	if balance[p.info.player_id] <= 0:
		kill(p, how)


@rpc func _client_balance(id: int, v: int) -> void:
	balance[id] = v
	sfx(SQUISH[0], -10.0)


## come down hard: back to the bottom of the drum
@rpc func _tumble(id: int) -> void:
	for p in players:
		if p.info.player_id == id and p.is_mine():
			p.position.x = 0.0
			p.knock = Vector3.ZERO
			p._act("hit", 0.6)


func hz_state() -> Array:
	return [dir_sign, spin, _warn_t, bricks.duplicate(true)]


func apply_hz(s: Array) -> void:
	dir_sign = s[0]
	spin = s[1]
	_warn_t = s[2]
	bricks = s[3]


func client_tick(dt: float) -> void:
	_drum.rotation.z += dir_sign * spin * dt
	var warning := t - _warn_t < REVERSE_WARN
	for l in _lights:
		l.light_energy = (0.3 if fmod(t * 9.0, 1.0) < 0.5 else 1.6) if warning else 1.4
		l.light_color = Color(1.0, 0.3, 0.2) if warning else Color(0.85, 0.9, 1.0)
	while _brick_nodes.size() < bricks.size():
		_brick_nodes.append(box(Vector3(0.5, 0.25, 0.3), Vector3.ZERO, pbr("rustic_stone_wall_02", 1.0)))
		var sh := StandardMaterial3D.new()
		sh.albedo_color = Color(0, 0, 0, 0.6)
		sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var s := cylinder(0.45, 0.02, Vector3.ZERO, sh)
		_shadow_nodes.append(s)
	for i in _brick_nodes.size():
		var on := i < bricks.size()
		_brick_nodes[i].visible = on
		_shadow_nodes[i].visible = on
		if on:
			var b: Array = bricks[i]
			var ground := Vector3(b[0], height_at(null, Vector3(b[0], 0, 0)) + 0.05, b[1])
			var k := clampf((b[2] - t) / 1.2, 0.0, 1.0)
			_brick_nodes[i].position = ground + Vector3(0, k * 6.0, 0)
			_brick_nodes[i].rotation.x += dt * 6.0
			_shadow_nodes[i].position = ground
			_shadow_nodes[i].scale = Vector3.ONE * (1.4 - k)


func ai(p: Node3D, _dt: float) -> Dictionary:
	# run against the drum, harder the higher you are; step out from under a shadow
	var dir := Vector2(-dir_sign * clampf(0.4 + absf(_angle(p.position.x)) * 0.9, 0.0, 1.0), 0)
	if signf(p.position.x) == -dir_sign and absf(p.position.x) > 0.5:
		dir.x = -signf(p.position.x) * 0.3
	for b in bricks:
		if Vector2(p.position.x - b[0], p.position.z - b[1]).length() < 0.9:
			dir.y = signf(p.position.z - b[1]) if p.position.z != b[1] else 1.0
	if t - _warn_t < REVERSE_WARN:
		dir.x *= 0.3
	var e := _near_enemy(p, 1.0)
	return {"dir": dir, "push": e != null and rng.randf() < 0.04}


func score_text(id: int) -> String:
	return "BALANCE " + "|".repeat(maxi(0, balance.get(id, 0)))
