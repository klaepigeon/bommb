extends MeatArena
## LAST MAN BREATHING (Duel), ported from the first MEAT PARTY. A sealed room. Now and then
## the vents hiss green and the air turns foul. HOLD the button to hold your breath: it uses
## up your lungs (faster if you move); clean air fills them. Breathe the gas and it hurts.
## A fan in the room keeps a pocket of clean air, and it moves. Last one breathing wins.

const LUNGS := 100.0
const HEALTH := 100.0
const WARN := 1.4

var foul := false
var _warn_t := -10.0
var _next := 3.0
var lungs := {}
var health := {}
var fan := Vector2.ZERO
var _fan_target := Vector2.ZERO
var _gas: MeshInstance3D
var _fan_node: Node3D
var _vents: Array = []


func duration() -> float: return 40.0


func camera_at() -> Array: return [Vector3(0, 9.0, 6.5), Vector3(0, 0, 0.4)]


func start_points() -> Array:
	return [Vector3(-2.5, 0, 0), Vector3(2.5, 0, 0)]


func build() -> void:
	for p in players:
		lungs[p.info.player_id] = LUNGS
		health[p.info.player_id] = HEALTH
	box(Vector3(9, 0.3, 6), Vector3(0, -0.15, 0), pbr("floor_tiles_02", 0.6, Color(0.55, 0.6, 0.55)))
	var wall := pbr("painted_plaster_wall", 0.5, Color(0.5, 0.55, 0.5))
	for z in [-3.1, 3.1]:
		box(Vector3(9.4, 2.4, 0.2), Vector3(0, 1.2, z), wall)
	for x in [-4.6, 4.6]:
		box(Vector3(0.2, 2.4, 6.4), Vector3(x, 1.2, 0), wall)
	for k in 4:
		var v := box(Vector3(0.8, 0.4, 0.1), Vector3(-3 + k * 2, 1.8, -3.0), pbr("rusty_metal_04", 1.0))
		_vents.append(v)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.35, 0.9, 0.2, 0.0)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_gas = box(Vector3(9, 1.8, 6), Vector3(0, 0.9, 0), gm)
	_fan_node = Node3D.new()
	add_child(_fan_node)
	var clean := StandardMaterial3D.new()
	clean.albedo_color = Color(0.7, 0.9, 1.0, 0.25)
	clean.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clean.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cylinder(0.9, 0.02, Vector3(0, 0.02, 0), clean, _fan_node)
	cylinder(0.08, 2.2, Vector3(0, 1.1, 0), pbr("metal_plate"), _fan_node)
	for k in 3:
		var blade := box(Vector3(0.9, 0.03, 0.18), Vector3(0, 2.2, 0), pbr("metal_plate"), _fan_node)
		blade.rotation.y = k * TAU / 3


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.x = clampf(pos.x, -4.2, 4.2)
	pos.z = clampf(pos.z, -2.7, 2.7)
	return pos


func speed_of(p: Node3D) -> float:
	return 0.7 if p.holding else 1.0


func in_clean(p: Node3D) -> bool:
	return Vector2(p.position.x, p.position.z).distance_to(fan) < 0.9


func server_tick(dt: float) -> void:
	_next -= dt
	if not foul and _next <= WARN and _warn_t < t - WARN - 0.2:
		_warn_t = t
	if _next <= 0.0:
		foul = not foul
		_next = rng.randf_range(4.0, 6.5) if foul else rng.randf_range(2.5, 4.0)
	if fan.distance_to(_fan_target) < 0.1 or rng.randf() < dt * 0.15:
		_fan_target = Vector2(rng.randf_range(-3.3, 3.3), rng.randf_range(-2.0, 2.0))
	fan = fan.move_toward(_fan_target, dt * 0.9)
	for p in alive():
		var id: int = p.info.player_id
		if p.holding and lungs[id] > 0.0:
			lungs[id] = maxf(0.0, lungs[id] - dt * (16.0 + (9.0 if p.velocity.length() > 0.5 else 0.0)))
		elif foul and not in_clean(p):
			health[id] -= dt * 30.0
			lungs[id] = minf(LUNGS, lungs[id] + dt * 10.0)
		else:
			lungs[id] = minf(LUNGS, lungs[id] + dt * 28.0)
		if health[id] <= 0.0:
			kill(p, "gas")


func winner_team() -> int:
	var a := players.filter(func(q): return q.team == 0 and not q.out).size()
	var b := players.filter(func(q): return q.team == 1 and not q.out).size()
	if a != b:
		return 0 if a > b else 1
	var ha: float = health[players.filter(func(q): return q.team == 0)[0].info.player_id]
	var hb: float = health[players.filter(func(q): return q.team == 1)[0].info.player_id]
	return -1 if absf(ha - hb) < 1.0 else (0 if ha > hb else 1)


func hz_state() -> Array:
	return [foul, _warn_t, lungs, health, fan]


func apply_hz(s: Array) -> void:
	foul = s[0]
	_warn_t = s[1]
	lungs = s[2]
	health = s[3]
	fan = s[4]


func client_tick(dt: float) -> void:
	var m: StandardMaterial3D = _gas.material_override
	var target := 0.45 if foul else (0.12 * (0.5 + 0.5 * sin(t * 20.0)) if t - _warn_t < WARN else 0.0)
	m.albedo_color.a = lerpf(m.albedo_color.a, target, minf(1.0, dt * 4.0))
	_fan_node.position = Vector3(fan.x, 0, fan.y)
	for c in _fan_node.get_children():
		if c.position.y > 2.0:
			c.rotate_y(dt * 12.0)
	for p in players:
		if not p.out and foul and not p.holding and not in_clean(p) and rng.randf() < dt * 3.0:
			p._act("hit", 0.3)


func ai(p: Node3D, _dt: float) -> Dictionary:
	var id: int = p.info.player_id
	var warned := t - _warn_t < WARN
	var dir := toward(p, Vector3(fan.x, 0, fan.y), 0.3)
	var hold := false
	if foul and not in_clean(p):
		hold = lungs[id] > 5.0
		if hold and Vector2(p.position.x, p.position.z).distance_to(fan) > 2.5:
			dir *= 0.5
	elif not foul and not warned:
		dir *= 0.5
	var e := _near_enemy(p, 1.1)
	return {"dir": dir, "hold": hold, "push": e != null and in_clean(e) and rng.randf() < 0.08}


func score_text(id: int) -> String:
	return "LUNGS %d  HEALTH %d" % [roundi(lungs.get(id, 0.0)), maxi(0, roundi(health.get(id, 0.0)))]
