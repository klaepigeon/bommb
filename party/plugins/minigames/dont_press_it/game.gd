extends MeatArena
## DON'T PRESS IT (co-op: the Butcher's or GNU's game), ported from the first MEAT PARTY.
## A machine on the table: three wires, two buttons, two levers, a crank, and the big red
## button. It lights up one instruction at a time; stand at that part and press. The machine
## won't take two steps running from the same hands (a STRIKE, and it doesn't say whose).
## PULL BOTH LEVERS needs two of you at once. CRANK IT: hold. WAIT: nobody touch anything.
## Wrong part: a strike. Three strikes or the clock and it goes off. The red button: it goes off.

const STEPS := 9
const R := 1.9
## station -> [label, colour]
const PARTS := [
	["RED WIRE", Color(0.9, 0.12, 0.1)], ["BLUE WIRE", Color(0.2, 0.4, 0.95)], ["YELLOW WIRE", Color(0.95, 0.85, 0.2)],
	["GREEN BUTTON", Color(0.2, 0.85, 0.3)], ["WHITE BUTTON", Color(0.95, 0.95, 0.95)],
	["LEFT LEVER", Color(0.6, 0.6, 0.65)], ["RIGHT LEVER", Color(0.6, 0.6, 0.65)], ["CRANK", Color(0.7, 0.45, 0.2)],
]
const RED_BUTTON := 8

var spots: Array = []
var steps: Array = []     # [kind, station]: kind "part", "levers", "crank", "wait"
var step := 0
var strikes := 0
var last_hands := -1
var step_t := 0.0
var crank := 0.0
var lever := {}           # station -> [t, id]
var boom := false
var _instr: Label3D
var _lights: Array = []
var _part_nodes: Array = []


func duration() -> float: return 55.0


func camera_at() -> Array: return [Vector3(0, 8.5, 6.5), Vector3(0, 0.3, 0)]


func start_points() -> Array:
	return [Vector3(-3, 0, 2.6), Vector3(-1, 0, 3.0), Vector3(1, 0, 3.0), Vector3(3, 0, 2.6)]


func build() -> void:
	box(Vector3(10, 0.3, 8), Vector3(0, -0.15, 0), pbr("concrete_floor_02", 0.5, Color(0.55, 0.52, 0.5)))
	cylinder(1.25, 0.9, Vector3(0, 0.45, 0), pbr("rusty_metal_02", 0.8, Color(0.5, 0.45, 0.42)))
	for i in PARTS.size():
		var a := -PI / 2 + (i + 0.5) * TAU / (PARTS.size() + 1)
		var at := Vector3(cos(a) * R, 0, sin(a) * R)
		spots.append(at)
		pad(at, PARTS[i][1] * 0.6, 0.42)
		var m := StandardMaterial3D.new()
		m.albedo_color = PARTS[i][1]
		var knob := box(Vector3(0.2, 0.25, 0.2), Vector3(cos(a) * 1.15, 1.0, sin(a) * 1.15), m)
		_part_nodes.append(knob)
		var l := label3d(PARTS[i][0], at + Vector3(0, 0.15, 0) + at.normalized() * 0.6, 40, PARTS[i][1])
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.x = -PI / 2
	# the red button, on the far side
	var a2 := -PI / 2
	var rb := Vector3(cos(a2) * R, 0, sin(a2) * R)
	spots.append(rb)
	pad(rb, Color(0.6, 0.0, 0.0), 0.42)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.9, 0.0, 0.0)
	rm.emission_enabled = true
	rm.emission = Color(0.5, 0, 0)
	cylinder(0.22, 0.15, Vector3(0, 0.98, -1.0), rm)
	label3d("DON'T PRESS IT", rb + Vector3(0, 1.4, -0.3), 36, Color(1, 0.15, 0.1))
	_instr = label3d("", Vector3(0, 2.6, 0), 90, Color(0.95, 0.9, 0.6))
	for k in 3:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.15, 0.1, 0.1)
		lm.emission_enabled = true
		lm.emission = Color.BLACK
		_lights.append(cylinder(0.12, 0.1, Vector3(-0.4 + k * 0.4, 0.95, 0.85), lm))
	if multiplayer.is_server():
		var prev := ""
		for k in STEPS:
			var r := rng.randf()
			var s: Array
			if r < 0.5 or k == 0:
				s = ["part", rng.randi() % 5]
			elif r < 0.68:
				s = ["levers", 5]
			elif r < 0.84:
				s = ["crank", 7]
			else:
				s = ["wait", -1]
			if s[0] == prev and s[0] != "part":
				s = ["part", rng.randi() % 5]
			prev = s[0]
			steps.append(s)


func instruction(s: Array) -> String:
	match s[0]:
		"part":
			return ("CUT THE " if s[1] < 3 else "PRESS THE ") + PARTS[s[1]][0]
		"levers":
			return "PULL BOTH LEVERS"
		"crank":
			return "CRANK IT"
		_:
			return "WAIT"


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	var v := Vector2(pos.x, pos.z)
	if v.length() < 1.45:
		v = v.normalized() * 1.45
	pos.x = clampf(v.x, -4.6, 4.6)
	pos.z = clampf(v.y, -3.6, 3.6)
	return pos


func on_action(p: Node3D) -> bool:
	var s := station_of(p, spots, 0.45)
	if s < 0:
		return true
	send(_touch.bind(p.info.player_id, s))
	if multiplayer.is_server():
		_touch(p.info.player_id, s)
	return true


func action_cooldown(_p: Node3D) -> float:
	return 0.4


@rpc("any_peer") func _touch(id: int, s: int) -> void:
	if not multiplayer.is_server() or boom or step >= steps.size() or not started:
		return
	if s == RED_BUTTON:
		_go_off("SOMEBODY PRESSED IT")
		return
	if s == 7:
		return  # the crank is held, not pressed
	var cur: Array = steps[step]
	match cur[0]:
		"part":
			if s != cur[1]:
				_strike()
			elif id == last_hands:
				_strike()
			else:
				_advance(id)
		"levers":
			if s != 5 and s != 6:
				_strike()
				return
			if id == last_hands:
				_strike()
				return
			lever[s] = [t, id]
			var o := 11 - s
			if lever.has(o) and t - lever[o][0] < 0.8 and lever[o][1] != id:
				_advance(id)
			elif lever.has(o) and lever[o][1] == id:
				_strike()
		"wait":
			_strike()
		"crank":
			_strike()


func _strike() -> void:
	strikes += 1
	lever.clear()
	lobby.broadcast(_client_strike.bind(strikes))
	_client_strike(strikes)
	if strikes >= 3:
		_go_off("THREE STRIKES")


@rpc func _client_strike(n: int) -> void:
	strikes = n
	sfx("doors/door_slam.ogg" if false else SQUISH[1], 0.0)
	if not multiplayer.is_server():
		banner("STRIKE %d" % n, 0.8)


func _advance(id: int) -> void:
	last_hands = id
	step += 1
	step_t = 0.0
	crank = 0.0
	lever.clear()
	sfx(PICKUP, -4.0)
	if step >= steps.size():
		banner("DEFUSED", 2.5)
		for p in alive():
			add_score(p, 5)


func _go_off(why: String) -> void:
	if boom:
		return
	boom = true
	banner(why, 2.0)
	for p in alive():
		kill(p, "boom")


func server_tick(dt: float) -> void:
	if boom or step >= steps.size():
		return
	step_t += dt
	var cur: Array = steps[step]
	if cur[0] == "wait" and step_t >= 3.0:
		_advance(last_hands)  # nobody's hands: the next step can be anyone's
		last_hands = -1
	elif cur[0] == "crank":
		var anyone := false
		for p in alive():
			if p.holding and station_of(p, spots, 0.45) == 7:
				if p.info.player_id == last_hands:
					_strike()
					return
				anyone = true
				crank += dt
				if crank >= 2.0:
					_advance(p.info.player_id)
					return
		if not anyone:
			crank = maxf(0.0, crank - dt * 0.5)
	if t >= duration() - 0.1:
		_go_off("OUT OF TIME")


func over() -> bool:
	return alive().is_empty() or (not steps.is_empty() and step >= steps.size() and _done_t())


var _done_since := -1.0


func _done_t() -> bool:
	if _done_since < 0.0:
		_done_since = t
	return t - _done_since > 2.0


func hz_state() -> Array:
	return [steps, step, strikes, crank, step_t]


func apply_hz(s: Array) -> void:
	steps = s[0]
	step = s[1]
	strikes = s[2]
	crank = s[3]
	step_t = s[4]


func client_tick(_dt: float) -> void:
	if steps.is_empty():
		return
	if step < steps.size():
		var cur: Array = steps[step]
		var txt := instruction(cur)
		if cur[0] == "crank":
			txt += "  %d%%" % int(crank / 2.0 * 100)
		elif cur[0] == "wait":
			txt += "  %d" % ceili(3.0 - step_t)
		_instr.text = "%d/%d  %s" % [step + 1, steps.size(), txt]
		_instr.modulate = Color(0.95, 0.9, 0.6) if cur[0] != "wait" else Color(1, 0.3, 0.2)
		for i in _part_nodes.size():
			var lit: bool = (cur[0] == "part" and cur[1] == i) or (cur[0] == "levers" and (i == 5 or i == 6)) or (cur[0] == "crank" and i == 7)
			_part_nodes[i].scale = Vector3.ONE * (1.6 if lit and fmod(t * 3.0, 1.0) < 0.6 else 1.0)
	else:
		_instr.text = "DEFUSED"
		_instr.modulate = Color(0.3, 1, 0.4)
	for k in 3:
		(_lights[k].material_override as StandardMaterial3D).emission = Color(1, 0.1, 0.05) * 2.0 if k < strikes else Color.BLACK
	if _part_nodes.size() > 7:
		_part_nodes[7].rotation.y += crank * 0.3


func ai(p: Node3D, _dt: float) -> Dictionary:
	if steps.is_empty() or step >= steps.size() or boom:
		return {}
	var id: int = p.info.player_id
	var cur: Array = steps[step]
	if cur[0] == "wait":
		return {"dir": Vector2.ZERO}
	# who does it: the nearest one that isn't the last hands (two for the levers)
	var targets: Array = [cur[1]] if cur[0] != "levers" else [5, 6]
	# (bots only share it out among bots: a human can always step in, but no bot waits on one)
	var free := alive().filter(func(q): return q.info.player_id != last_hands and q.info.is_ai())
	var mine := -1
	var taken := []
	for st in targets:
		var best: Node3D = null
		for q in free:
			if q in taken:
				continue
			if best == null or q.position.distance_to(spots[st]) < best.position.distance_to(spots[st]):
				best = q
		if best != null:
			taken.append(best)
			if best == p:
				mine = st
	if mine < 0:
		# keep out of the way
		var home := Vector3(cos(id * 1.7) * 3.2, 0, sin(id * 1.7) * 2.6)
		return {"dir": toward(p, home, 0.4)}
	var there := station_of(p, spots, 0.45) == mine
	if cur[0] == "crank":
		return {"dir": toward(p, spots[mine], 0.1), "hold": there}
	var slow: float = [1.2, 0.7, 0.4][clampi(p.ai_difficulty, 0, 2)]
	if there and p.data.get("arrived", -1.0) < 0.0:
		p.data["arrived"] = t
	if not there:
		p.data["arrived"] = -1.0
	var ready: bool = there and t - p.data.get("arrived", t) > slow
	if cur[0] == "levers":
		# wait for the other puller to be at their lever too
		var both := 0
		for q in alive():
			var s := station_of(q, spots, 0.45)
			if s == 5 or s == 6:
				both += 1
		ready = ready and both >= 2
	return {"dir": toward(p, spots[mine], 0.1), "push": ready}
