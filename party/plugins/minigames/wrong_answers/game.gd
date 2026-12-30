extends MeatArena
## WRONG ANSWERS ONLY (1v3), ported from the first MEAT PARTY. The one is in the control room
## and sees which wire is safe (only on their screen). The three are at the panel. Each round
## the Controller CALLS a colour by standing on it (the truth, or not), then the three each
## stand at a wire; at the bell everyone cuts. A wrong wire bites (a third bite kills). The
## panel wins if most of their cuts were right; the Controller wins if they weren't.

const ROUNDS := 5
const PICK := 7.0
const SHOW := 2.5
const COLS := [Color(0.9, 0.15, 0.1), Color(0.2, 0.45, 0.95), Color(0.95, 0.85, 0.2)]
const NAMES := ["RED", "BLUE", "YELLOW"]

var round_n := 0
var phase := 0
var phase_t := 0.0
var safe := 0
var call := -1
var right := 0
var wrong := 0
var bites := {}
var wires: Array = []
var buttons: Array = []
var _call_light: MeshInstance3D
var _safe_label: Label3D


func duration() -> float: return ROUNDS * (PICK + SHOW) + 1.0


func camera_at() -> Array: return [Vector3(0, 8.5, 7.5), Vector3(0, 0, -0.3)]


func controller() -> Node3D:
	return players.filter(func(q): return q.team == 1)[0]


func start_points() -> Array:
	return [Vector3(-1.5, 0, 1.6), Vector3(0, 0, 1.6), Vector3(1.5, 0, 1.6), Vector3(3.8, 0, -1.6)]


func build() -> void:
	box(Vector3(11, 0.3, 7), Vector3(0, -0.15, 0), pbr("concrete_floor_02", 0.5, Color(0.6, 0.58, 0.56)))
	# the panel
	box(Vector3(5.5, 2.0, 0.4), Vector3(-1.0, 1.0, -1.6), pbr("metal_plate", 0.8, Color(0.5, 0.5, 0.55)))
	for i in 3:
		var x := -2.6 + i * 1.6
		wires.append(Vector3(x, 0, -0.6))
		pad(Vector3(x, 0, -0.6), COLS[i], 0.5)
		var w := StandardMaterial3D.new()
		w.albedo_color = COLS[i]
		box(Vector3(0.12, 1.2, 0.12), Vector3(x, 1.0, -1.35), w)
	# the control room (glass box on the right)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 0.9, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box(Vector3(0.1, 2.2, 3.5), Vector3(2.6, 1.1, -0.9), glass)
	label3d("CONTROL ROOM", Vector3(4.0, 2.6, -2.6), 48, Color(0.9, 0.2, 0.1))
	for i in 3:
		var pos := Vector3(3.3 + i * 0.85, 0, -0.4)
		buttons.append(pos)
		pad(pos, COLS[i], 0.35)
	var lm := StandardMaterial3D.new()
	lm.emission_enabled = true
	lm.albedo_color = Color.BLACK
	_call_light = cylinder(0.35, 0.2, Vector3(-1.0, 2.3, -1.4), lm)
	_call_light.rotation.x = PI / 2
	label3d("THE CALL", Vector3(-1.0, 2.9, -1.4), 36)
	_safe_label = label3d("", Vector3(4.0, 2.0, -2.6), 56)
	for p in players:
		bites[p.info.player_id] = 0
	if multiplayer.is_server():
		_next_round()


func _next_round() -> void:
	round_n += 1
	phase = 0
	phase_t = 0.0
	safe = rng.randi() % 3
	call = -1
	banner("ROUND %d" % round_n, 1.2)
	var c := controller()
	if c.info.is_ai():
		c.data["lie"] = rng.randf() < 0.6
	else:
		_tell_safe.rpc_id(c.info.addr.peer_id, safe)
	lobby.broadcast(_client_round.bind(round_n))
	_client_round(round_n)


@rpc func _client_round(r: int) -> void:
	round_n = r
	phase = 0
	phase_t = 0.0
	call = -1


@rpc func _tell_safe(s: int) -> void:
	_safe_label.text = "SAFE: " + NAMES[s]
	_safe_label.modulate = COLS[s]


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(p: Node3D, pos: Vector3) -> Vector3:
	if p.team == 1:
		pos.x = clampf(pos.x, 2.9, 5.2)
		pos.z = clampf(pos.z, -2.5, 0.7)
	else:
		pos.x = clampf(pos.x, -4.8, 2.4)
		pos.z = clampf(pos.z, -1.2, 3.0)
	return pos


func server_tick(dt: float) -> void:
	phase_t += dt
	if phase == 0:
		var b := station_of(controller(), buttons, 0.35)
		if b >= 0:
			call = b
		if phase_t >= PICK:
			phase = 1
			phase_t = 0.0
			var bitten := []
			for p in alive():
				if p.team != 0:
					continue
				var w := station_of(p, wires, 0.5)
				if w == safe:
					right += 1
				else:
					wrong += 1
					bitten.append(p.info.player_id)
					bites[p.info.player_id] += 1
					if bites[p.info.player_id] >= 3:
						kill(p, "shock")
			lobby.broadcast(_cut.bind(safe, bitten))
			_cut(safe, bitten)
	elif phase_t >= SHOW and round_n < ROUNDS and not over():
		_next_round()


@rpc func _cut(s: int, bitten: Array) -> void:
	_safe_label.text = ""
	banner("THE SAFE WIRE WAS " + NAMES[s], 1.8)
	for p in players:
		if p.info.player_id in bitten and not p.out:
			p._act("hit", 0.8)
			DeathFx.spray(self, p.position + Vector3(0, 1.0, 0), Vector3(0, 1, 0), 14)


func over() -> bool:
	return players.filter(func(q): return q.team == 0 and not q.out).is_empty() or (round_n >= ROUNDS and phase == 1 and phase_t >= SHOW)


func winner_team() -> int:
	if right == wrong:
		return -1
	return 0 if right > wrong else 1


func hz_state() -> Array:
	return [phase, phase_t, call, right, wrong]


func apply_hz(s: Array) -> void:
	phase = s[0]
	phase_t = s[1]
	call = s[2]
	right = s[3]
	wrong = s[4]


func client_tick(_dt: float) -> void:
	var m: StandardMaterial3D = _call_light.material_override
	m.emission = COLS[call] if call >= 0 else Color.BLACK


func _update_hud() -> void:
	super()
	if phase == 0:
		_clock.text = str(maxi(0, ceili(PICK - phase_t)))


func ai(p: Node3D, _dt: float) -> Dictionary:
	if p.team == 1:
		var want := safe
		if p.data.get("lie", false):
			want = (safe + 1 + rng.randi() % 2) % 3 if not p.data.has("lie_to") else p.data["lie_to"]
			p.data["lie_to"] = want
		if phase == 1:
			p.data.erase("lie_to")
		return {"dir": toward(p, buttons[want], 0.05)}
	# the panel: trust the call, mostly; doubt grows with every bite
	if phase != 0:
		return {}
	var trust := 0.75 - wrong * 0.08
	if not p.data.has("r") or p.data["r"] != round_n:
		p.data["r"] = round_n
		p.data["trusts"] = rng.randf() < trust
		p.data["guess"] = rng.randi() % 3
	var w: int = call if call >= 0 and p.data["trusts"] else p.data["guess"]
	if call >= 0 and not p.data["trusts"] and w == call:
		w = (call + 1) % 3
	return {"dir": toward(p, wires[w], 0.1) if phase_t > 1.5 else Vector2.ZERO}


func score_text(id: int) -> String:
	for p in players:
		if p.info.player_id == id:
			if p.team == 1:
				return "THE CONTROLLER"
			return "BITES %d" % bites.get(id, 0)
	return ""
