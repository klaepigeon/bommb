extends MeatArena
## CLEAVER RAIN (FFA, Duel, 2v2), new for MEAT PARTY. Cleavers drop from the dark; a shadow
## grows on the floor where each will land. It rains harder, and later they come in lines.
## Last standing (last pair standing) wins; if the time runs out, everyone left shares it.

const HALF := 3.6
const FALL := 1.1

var drops: Array = []    # [x, z, t_land]
var _next := 0.8
var _drop_nodes: Array = []
var _shadow_nodes: Array = []


func duration() -> float: return 35.0


func camera_at() -> Array: return [Vector3(0, 9.5, 6.8), Vector3(0, 0, 0.3)]


func build() -> void:
	meat_pit()
	cylinder(HALF + 0.4, 0.4, Vector3(0, -0.2, 0), pbr("wood_table_001", 0.4, Color(0.6, 0.45, 0.38)))
	label3d("THE CHOPPING BLOCK", Vector3(0, 0.1, HALF + 0.9), 56, Color(0.85, 0.2, 0.1)).billboard = BaseMaterial3D.BILLBOARD_DISABLED


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() < HALF + 0.4


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	var v := Vector2(pos.x, pos.z)
	if v.length() > HALF + 0.1:
		v = v.normalized() * (HALF + 0.1)
	return Vector3(v.x, pos.y, v.y)


func server_tick(dt: float) -> void:
	_next -= dt
	if _next <= 0.0:
		_next = lerpf(0.55, 0.12, clampf(t / duration(), 0.0, 1.0))
		if t > duration() * 0.4 and rng.randf() < 0.2:
			# a line of them across the block
			var a := rng.randf() * PI
			for k in range(-4, 5):
				drops.append([cos(a) * k * 0.8, sin(a) * k * 0.8, t + FALL + absf(k) * 0.06])
		else:
			# often right where someone is standing
			var target := Vector2(rng.randf_range(-HALF, HALF), rng.randf_range(-HALF, HALF))
			if rng.randf() < 0.45 and not alive().is_empty():
				var p: Node3D = alive()[rng.randi() % alive().size()]
				target = Vector2(p.position.x, p.position.z) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
			drops.append([target.x, target.y, t + FALL])
	for i in range(drops.size() - 1, -1, -1):
		var d: Array = drops[i]
		if t >= d[2]:
			for p in alive():
				if Vector2(p.position.x - d[0], p.position.z - d[1]).length() < 0.45:
					kill(p, "saw")
		if t >= d[2] + 0.6:
			drops.remove_at(i)


func hz_state() -> Array:
	return drops.duplicate(true)


func apply_hz(s: Array) -> void:
	drops = s


func client_tick(_dt: float) -> void:
	while _drop_nodes.size() < drops.size():
		var c := Node3D.new()
		add_child(c)
		box(Vector3(0.08, 0.5, 0.35), Vector3(0, 0.25, 0), pbr("metal_plate", 1.5, Color(0.9, 0.9, 0.95)), c)
		var handle := StandardMaterial3D.new()
		handle.albedo_color = Color(0.3, 0.18, 0.1)
		box(Vector3(0.07, 0.28, 0.08), Vector3(0, 0.62, -0.05), handle, c)
		_drop_nodes.append(c)
		var sh := StandardMaterial3D.new()
		sh.albedo_color = Color(0, 0, 0, 0.55)
		sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_nodes.append(cylinder(0.4, 0.02, Vector3.ZERO, sh))
	for i in _drop_nodes.size():
		var on := i < drops.size()
		_drop_nodes[i].visible = on
		_shadow_nodes[i].visible = on
		if on:
			var d: Array = drops[i]
			var k := clampf((d[2] - t) / FALL, 0.0, 1.0)
			_drop_nodes[i].position = Vector3(d[0], k * k * 7.0 - 0.05, d[1])
			_drop_nodes[i].rotation.y = d[0] * 3.0
			_shadow_nodes[i].position = Vector3(d[0], 0.02, d[1])
			_shadow_nodes[i].scale = Vector3.ONE * (1.2 - k)


func ai(p: Node3D, _dt: float) -> Dictionary:
	var pp := Vector2(p.position.x, p.position.z)
	var dir := -pp * 0.15
	var react: float = [0.35, 0.6, 0.85][clampi(p.ai_difficulty, 0, 2)]
	for d in drops:
		var left: float = d[2] - t
		if left > 0.0 and left < react + 0.4:
			var v := pp - Vector2(d[0], d[1])
			if v.length() < 0.9:
				dir += v.normalized() * (1.0 - v.length() / 0.9) * 2.0 if v.length() > 0.01 else Vector2(1, 0)
	var e := _near_enemy(p, 1.0)
	return {"dir": dir.limit_length(1.0), "push": e != null and rng.randf() < 0.03}


func score_text(_id: int) -> String: return ""
