extends MeatArena
## PICK YOUR POISON (FFA), ported from the first MEAT PARTY. A row of bottles, one more than
## there are of you. THE CURE (5 TEETH), tonics (2), poisons (a retch and -2), and from the
## second round a RAT POISON (dead). Stand at a bottle before the bell; nobody shares (first
## there has it). Then everyone drinks. Once a game, press at a bottle to read its label
## (only you see it). Three rounds.

const ROUNDS := 3
const PICK := 8.0
const REVEAL := 3.5
## kind -> [label, colour, teeth]
const KINDS := {
	"cure": ["THE CURE", Color(0.3, 1.0, 0.4), 5],
	"tonic": ["TONIC", Color(0.4, 0.6, 1.0), 2],
	"poison": ["POISON", Color(0.6, 0.9, 0.2), -2],
	"rat": ["RAT POISON", Color(0.9, 0.1, 0.1), 0],
}
## what you drank stays with you on the board: [roll modifier, turns, note]
const AFTER := {
	"cure": [3, 1, "+3 NEXT ROLL"],
	"tonic": [1, 2, "+1 FOR 2 ROLLS"],
	"poison": [-2, 2, "-2 FOR 2 ROLLS"],
	"rat": [0, 0, ""],
}

var round_n := 0
var phase := 0          # 0 picking, 1 revealing
var phase_t := 0.0
var bottles: Array = []   # kinds, server only until the reveal
var spots: Array = []
var claimed := {}        # bottle -> player id
var revealed: Array = []  # kinds shown on every screen at the reveal
var _peeked := {}
var _bottle_nodes: Array = []
var _labels: Array = []


func duration() -> float: return ROUNDS * (PICK + REVEAL) + 1.0


func camera_at() -> Array: return [Vector3(0, 6.5, 6.5), Vector3(0, 0.5, -0.5)]


func start_points() -> Array:
	return [Vector3(-2.4, 0, 2.0), Vector3(-0.8, 0, 2.0), Vector3(0.8, 0, 2.0), Vector3(2.4, 0, 2.0)]


func build() -> void:
	box(Vector3(10, 0.3, 7), Vector3(0, -0.15, 0), pbr("wood_floor_deck", 0.5, Color(0.55, 0.45, 0.4)))
	var n := players.size() + 1
	box(Vector3(n * 1.3 + 0.6, 0.9, 0.9), Vector3(0, 0.45, -1.6), pbr("wood_table_worn", 0.8))
	for i in n:
		var x := (i - (n - 1) / 2.0) * 1.3
		spots.append(Vector3(x, 0, -0.7))
		pad(Vector3(x, 0, -0.7), Color(0.4, 0.35, 0.3), 0.45)
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3(x, 0.9, -1.6)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.5, 0.4, 0.35, 0.8)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.1
		cylinder(0.12, 0.45, Vector3(0, 0.22, 0), glass, b)
		cylinder(0.05, 0.18, Vector3(0, 0.54, 0), glass, b)
		_bottle_nodes.append(b)
		var l := label3d("?", Vector3(x, 1.95, -1.6), 40)
		_labels.append(l)
	if multiplayer.is_server():
		_new_round()


func _new_round() -> void:
	round_n += 1
	phase = 0
	phase_t = 0.0
	claimed.clear()
	var n := players.size() + 1
	bottles = ["cure"]
	if round_n >= 2:
		bottles.append("rat")
	while bottles.size() < n:
		bottles.append("tonic" if rng.randf() < 0.45 else "poison")
	bottles.shuffle()
	lobby.broadcast(_client_round.bind(round_n))
	_client_round(round_n)


@rpc func _client_round(r: int) -> void:
	round_n = r
	phase = 0
	phase_t = 0.0
	claimed.clear()
	revealed.clear()
	for l in _labels:
		l.text = "?"
		l.modulate = Color(0.9, 0.8, 0.6)
	if not multiplayer.is_server():
		banner("ROUND %d: PICK A BOTTLE" % r, 1.6)


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.x = clampf(pos.x, -4.6, 4.6)
	pos.z = clampf(pos.z, -1.0, 3.0)
	return pos


func server_tick(dt: float) -> void:
	phase_t += dt
	if phase == 0:
		for p in alive():
			var s := station_of(p, spots, 0.45)
			var id: int = p.info.player_id
			# let go of a bottle you've walked away from
			for b in claimed.keys():
				if claimed[b] == id and b != s:
					claimed.erase(b)
			if s >= 0 and not claimed.has(s):
				claimed[s] = id
		if phase_t >= PICK:
			# whoever didn't pick gets one of what's left
			for p in alive():
				if not claimed.values().has(p.info.player_id):
					var free := []
					for i in bottles.size():
						if not claimed.has(i):
							free.append(i)
					claimed[free[rng.randi() % free.size()]] = p.info.player_id
			phase = 1
			phase_t = 0.0
			lobby.broadcast(_reveal.bind(bottles, claimed))
			_reveal(bottles, claimed)
			for b in claimed:
				var who: Node3D = null
				for p in players:
					if p.info.player_id == claimed[b]:
						who = p
				if who == null or who.out:
					continue
				match bottles[b]:
					"rat":
						kill(who, "poison")
					_:
						add_score(who, KINDS[bottles[b]][2])
						_carry(who.info.player_id, bottles[b])
	elif phase_t >= REVEAL:
		if round_n < ROUNDS and alive().size() > 1:
			_new_round()


## the board's roll modifiers live in the lobby's saved player states
func _carry(id: int, kind: String) -> void:
	var a: Array = AFTER[kind]
	if a[1] <= 0:
		return
	for ps in lobby.playerstates:
		if ps.info.player_id == id:
			ps.roll_modifiers.append([a[0], a[1]])


@rpc func _reveal(kinds: Array, who: Dictionary) -> void:
	phase = 1
	revealed = kinds
	claimed = who
	for i in kinds.size():
		_labels[i].text = KINDS[kinds[i]][0] + ("\n" + AFTER[kinds[i]][2] if AFTER[kinds[i]][2] != "" else "")
		_labels[i].modulate = KINDS[kinds[i]][1]
	for b in who:
		for p in players:
			if p.info.player_id == who[b] and not p.out:
				p._act("consume", 1.2)
				if kinds[b] == "poison":
					get_tree().create_timer(1.0).timeout.connect(func(): p._act("hit", 0.8))
				elif kinds[b] == "cure" or kinds[b] == "tonic":
					get_tree().create_timer(1.0).timeout.connect(func(): p._act("happy", 1.5))


## read the label at your bottle: only you see it, once a game
func on_action(p: Node3D) -> bool:
	var s := station_of(p, spots, 0.45)
	if s < 0 or _peeked.has(p.info.player_id):
		return true
	_peeked[p.info.player_id] = true
	send(_peek.bind(p.info.player_id, s))
	if multiplayer.is_server():
		_peek(p.info.player_id, s)
	return true


@rpc("any_peer") func _peek(id: int, s: int) -> void:
	if not multiplayer.is_server() or phase != 0:
		return
	for p in players:
		if p.info.player_id == id:
			if p.info.is_ai():
				p.data["peek"] = [s, bottles[s]]
			else:
				_peek_result.rpc_id(p.info.addr.peer_id, s, bottles[s])


@rpc func _peek_result(s: int, kind: String) -> void:
	_labels[s].text = KINDS[kind][0] + " (only you)"
	_labels[s].modulate = KINDS[kind][1]


func over() -> bool:
	return alive().size() <= 1 or (round_n >= ROUNDS and phase == 1 and phase_t >= REVEAL)


func hz_state() -> Array:
	return [phase_t, claimed]


func apply_hz(s: Array) -> void:
	phase_t = s[0]
	if phase == 0:
		claimed = s[1]


func client_tick(_dt: float) -> void:
	for i in _bottle_nodes.size():
		var taken := claimed.has(i)
		_bottle_nodes[i].position.y = 0.9 + (0.05 if taken else 0.0)
	if phase == 0:
		_clock_override = maxi(0, ceili(PICK - phase_t))


var _clock_override := -1


func _update_hud() -> void:
	super()
	if _clock_override >= 0 and phase == 0:
		_clock.text = str(_clock_override)


func ai(p: Node3D, _dt: float) -> Dictionary:
	var id: int = p.info.player_id
	if phase != 0:
		return {}
	var mine := -1
	for b in claimed:
		if claimed[b] == id:
			mine = b
	var peek = p.data.get("peek", null)
	# a bot that read a label goes for it if it's good, away from it if it isn't
	if peek != null and peek[1] in ["cure", "tonic"] and (not claimed.has(peek[0]) or claimed[peek[0]] == id):
		return {"dir": toward(p, spots[peek[0]], 0.1)}
	if mine >= 0 and not (peek != null and peek[0] == mine and peek[1] in ["rat", "poison"]):
		if not p.data.has("peek") and rng.randf() < 0.02 * (p.ai_difficulty + 1) and round_n >= 2:
			return {"dir": Vector2.ZERO, "push": true}
		return {"dir": toward(p, spots[mine], 0.1)}
	if not p.data.has("want") or claimed.has(p.data["want"]) and claimed[p.data["want"]] != id:
		var free := []
		for i in spots.size():
			if not claimed.has(i) and not (peek != null and peek[0] == i and peek[1] in ["rat", "poison"]):
				free.append(i)
		p.data["want"] = free[rng.randi() % free.size()] if not free.is_empty() else 0
	return {"dir": toward(p, spots[p.data["want"]], 0.1)}
