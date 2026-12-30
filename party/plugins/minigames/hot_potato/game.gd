extends MeatArena
## HOT POTATO (FFA), ported from the first MEAT PARTY. A ticking lump of meat. Whoever holds
## it shoves someone to pass it on (it can't come straight back). Nobody knows the fuse.
## Whoever's holding it when it goes is out; a new one starts with someone else.

var holder := -1
var fuse := 0.0
var _from := -1
var _potato: Node3D
var _tick_t := 0.0


func duration() -> float: return 60.0


func camera_at() -> Array: return [Vector3(0, 9.5, 7.0), Vector3(0, 0, 0.3)]


func build() -> void:
	meat_pit()
	cylinder(4.2, 0.4, Vector3(0, -0.2, 0), pbr("large_floor_tiles_02", 0.5, Color(0.7, 0.62, 0.6)))
	_potato = Node3D.new()
	add_child(_potato)
	var m := meat_material(Color("5a0a10"), Color("b0404a"), Color("e8b8a8"))
	m.emission_enabled = true
	m.emission = Color(0.5, 0.05, 0.02)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.5
	mi.mesh = sm
	mi.material_override = m
	_potato.add_child(mi)
	var wick := cylinder(0.03, 0.25, Vector3(0, 0.3, 0), pbr("rusty_metal_04"), _potato)
	wick.rotation.z = 0.4


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() < 4.2


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	var v := Vector2(pos.x, pos.z)
	if v.length() > 3.95:
		v = v.normalized() * 3.95
	return Vector3(v.x, pos.y, v.y)


func speed_of(p: Node3D) -> float:
	return 1.12 if p.info.player_id == holder else 1.0


func _new_potato() -> void:
	var a := alive()
	if a.size() <= 1:
		return
	holder = a[rng.randi() % a.size()].info.player_id
	_from = -1
	fuse = rng.randf_range(6.0, 13.0)


func server_tick(dt: float) -> void:
	if holder < 0:
		_new_potato()
		return
	fuse -= dt
	if fuse <= 0.0:
		for p in players:
			if p.info.player_id == holder:
				lobby.broadcast(_boom.bind(p.position))
				_boom(p.position)
				kill(p, "crush")
		holder = -1


@rpc func _boom(at: Vector3) -> void:
	DeathFx.spray(self, at + Vector3(0, 1, 0), Vector3(0, 1, 0), 90)
	DeathFx.pool(self, at, 1.4, 1.0)


func on_push(from: Node3D, to: Node3D) -> void:
	# the shove is decided where the pusher is moved; tell the server who got it
	send(_pass.bind(from.info.player_id, to.info.player_id))
	if multiplayer.is_server():
		_pass(from.info.player_id, to.info.player_id)


@rpc("any_peer") func _pass(from: int, to: int) -> void:
	if not multiplayer.is_server() or from != holder or to == _from:
		return
	_from = from
	holder = to


func hz_state() -> Array:
	return [holder, fuse]


func apply_hz(s: Array) -> void:
	holder = s[0]
	fuse = s[1]


func client_tick(dt: float) -> void:
	_potato.visible = false
	for p in players:
		if p.info.player_id == holder and not p.out:
			_potato.visible = true
			_potato.position = _potato.position.lerp(p.position + Vector3(0, 1.9, 0), minf(1.0, dt * 14.0))
	# it ticks faster as the fuse runs down (nobody sees the number)
	_tick_t -= dt
	var rate := clampf(fuse / 6.0, 0.15, 1.0)
	if _tick_t <= 0.0 and _potato.visible:
		_tick_t = 0.6 * rate
		sfx("sound-effects-pack/Owlish Media Sound Effects/Human/click-finger-snap.ogg", -10.0)
		_potato.scale = Vector3.ONE * 1.25
	_potato.scale = _potato.scale.lerp(Vector3.ONE, minf(1.0, dt * 8.0))


func ai(p: Node3D, _dt: float) -> Dictionary:
	var id: int = p.info.player_id
	if id == holder:
		# chase the nearest one you didn't get it from
		var best: Node3D = null
		for q in alive():
			if q != p and q.info.player_id != _from and (best == null or q.position.distance_to(p.position) < best.position.distance_to(p.position)):
				best = q
		if best:
			return {"dir": toward(p, best.position, 0.0), "push": best.position.distance_to(p.position) < 1.1}
		return {}
	# run from the holder
	for q in alive():
		if q.info.player_id == holder:
			var away := Vector2(p.position.x - q.position.x, p.position.z - q.position.z)
			if away.length() < 3.5:
				var dir := away.normalized()
				# don't run off the edge: slide round it
				if Vector2(p.position.x, p.position.z).length() > 3.3:
					dir = dir.rotated(PI / 2) * 0.9 - Vector2(p.position.x, p.position.z).normalized() * 0.4
				return {"dir": dir * [0.75, 0.9, 1.0][clampi(p.ai_difficulty, 0, 2)]}
	return {"dir": _wander(p) * 0.5}


func score_text(id: int) -> String:
	return "HOLDING IT" if id == holder else ""
