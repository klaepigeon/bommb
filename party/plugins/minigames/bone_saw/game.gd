extends MeatArena
## BONE SAW (FFA), new for MEAT PARTY. A saw blade comes loose and bounces round a tiled room
## off the walls; every few seconds another one does. Wherever a blade cuts the floor TEETH
## pop out. Grab them, shove people into a blade's way. Last one standing, or most TEETH.

const HALF := Vector2(4.6, 3.2)
const BLADE_R := 0.55

var blades: Array = []   # [pos Vector2, vel Vector2]
var pickups: Array = []  # Vector2
var _next_blade := 0.0
var _next_tooth := 1.0
var _blade_nodes: Array = []
var _teeth_nodes: Array = []


func duration() -> float: return 40.0


func camera_at() -> Array: return [Vector3(0, 10.0, 6.5), Vector3(0, 0, 0.3)]


func build() -> void:
	box(Vector3(HALF.x * 2 + 0.6, 0.3, HALF.y * 2 + 0.6), Vector3(0, -0.15, 0), pbr("floor_tiles_06", 0.6, Color(0.75, 0.72, 0.7)))
	var wall := pbr("white_plaster_02", 0.5, Color(0.6, 0.55, 0.5))
	for z in [-HALF.y - 0.3, HALF.y + 0.3]:
		box(Vector3(HALF.x * 2 + 1.2, 0.8, 0.3), Vector3(0, 0.4, z), wall)
	for x in [-HALF.x - 0.3, HALF.x + 0.3]:
		box(Vector3(0.3, 0.8, HALF.y * 2 + 0.6), Vector3(x, 0.4, 0), wall)
	# blood on the tiles from the last lot
	for k in 6:
		DeathFx.pool(self, Vector3(rng.randf_range(-4, 4), 0.01, rng.randf_range(-3, 3)), rng.randf_range(0.3, 0.9), 0.01)
	music("res://assets_mp/opengameart/music/horror-loop/horror_loop.mp3.ogg", -10.0)


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.x = clampf(pos.x, -HALF.x + 0.3, HALF.x - 0.3)
	pos.z = clampf(pos.z, -HALF.y + 0.3, HALF.y - 0.3)
	return pos


func server_tick(dt: float) -> void:
	_next_blade -= dt
	if _next_blade <= 0.0 and blades.size() < 6:
		_next_blade = 6.5
		var a := rng.randf() * TAU
		blades.append([Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), Vector2(cos(a), sin(a)) * rng.randf_range(3.0, 4.2)])
		banner("ANOTHER ONE", 1.0) if blades.size() > 1 else null
	for b in blades:
		b[0] += b[1] * dt
		if absf(b[0].x) > HALF.x - BLADE_R:
			b[1].x = -b[1].x
			b[0].x = signf(b[0].x) * (HALF.x - BLADE_R)
		if absf(b[0].y) > HALF.y - BLADE_R:
			b[1].y = -b[1].y
			b[0].y = signf(b[0].y) * (HALF.y - BLADE_R)
	_next_tooth -= dt
	if _next_tooth <= 0.0 and not blades.is_empty() and pickups.size() < 10:
		_next_tooth = 0.7
		var b: Array = blades[rng.randi() % blades.size()]
		pickups.append(b[0] - b[1].normalized() * 0.9)
	for p in alive():
		var pp := Vector2(p.position.x, p.position.z)
		for b in blades:
			if pp.distance_to(b[0]) < BLADE_R + 0.15:
				kill(p, "saw")
				break
		if p.out:
			continue
		for i in range(pickups.size() - 1, -1, -1):
			if pp.distance_to(pickups[i]) < 0.5:
				pickups.remove_at(i)
				add_score(p, 1)


func hz_state() -> Array:
	return [blades.duplicate(true), pickups.duplicate()]


func apply_hz(s: Array) -> void:
	blades = s[0]
	pickups = s[1]


func client_tick(dt: float) -> void:
	if started and not finished:
		for b in blades:
			b[0] += b[1] * dt
	while _blade_nodes.size() < blades.size():
		var n := Node3D.new()
		add_child(n)
		var disc := cylinder(BLADE_R, 0.05, Vector3.ZERO, pbr("metal_plate", 1.5, Color(0.92, 0.92, 0.97)), n)
		for k in 10:
			var tooth_m := box(Vector3(0.12, 0.05, 0.12), Vector3(cos(k * TAU / 10), 0, sin(k * TAU / 10)) * BLADE_R, pbr("metal_plate", 2.0), disc)
			tooth_m.rotation.y = k * TAU / 10 + PI / 4
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.6, 0.05, 0.05)
		cylinder(BLADE_R * 0.25, 0.07, Vector3.ZERO, red, n)
		_blade_nodes.append(n)
		sfx(SQUISH[0], -12.0)
	for i in _blade_nodes.size():
		_blade_nodes[i].visible = i < blades.size()
		if i < blades.size():
			_blade_nodes[i].position = Vector3(blades[i][0].x, 0.35, blades[i][0].y)
			_blade_nodes[i].rotate_y(dt * 20.0)
	while _teeth_nodes.size() < pickups.size():
		_teeth_nodes.append(tooth())
	for i in _teeth_nodes.size():
		_teeth_nodes[i].visible = i < pickups.size()
		if i < pickups.size():
			_teeth_nodes[i].position = Vector3(pickups[i].x, 0.15 + 0.06 * sin(t * 5.0 + i), pickups[i].y)


func ai(p: Node3D, _dt: float) -> Dictionary:
	var pp := Vector2(p.position.x, p.position.z)
	var dir := Vector2.ZERO
	# go for the nearest tooth
	var best := Vector2.INF
	for q in pickups:
		if pp.distance_to(q) < pp.distance_to(best):
			best = q
	if best != Vector2.INF:
		dir = (best - pp).normalized() * 0.8
	# and away from any blade heading your way
	var react: float = [1.3, 1.8, 2.3][clampi(p.ai_difficulty, 0, 2)]
	for b in blades:
		var soon: Vector2 = b[0] + b[1] * 0.35
		var d := pp - soon
		if d.length() < react:
			dir += d.normalized() * (react - d.length()) * 1.5
			dir += Vector2(-b[1].y, b[1].x).normalized() * signf(Vector2(-b[1].y, b[1].x).dot(d)) * 0.6
	var e := _near_enemy(p, 1.1)
	return {"dir": dir.limit_length(1.0), "push": e != null and rng.randf() < 0.04}
