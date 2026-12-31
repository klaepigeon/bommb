extends MeatArena
## THE SEARCH (FFA), ported from the first MEAT PARTY's board event. It's sold as a race: the
## showroom is dark, scraps of paper are hidden in it, whoever finds most wins. It isn't one.
## The scraps are one torn note. At the end each finder chooses in secret (the pick menu) to
## KEEP their scraps (2 TEETH each, banked straight away) or LAY THEM ON THE TABLE. If every
## scrap was found and everyone holding one laid it down, the note is whole and EVERYONE gets
## a DEAD RAT, far more than the race was ever worth (and the game's a draw). One keeper and
## it stays torn; then it's the keepers who rank. The words on the scraps say as much.

const WORDS := ["NOBODY", "WINS", "ALONE.", "PUT US", "BACK", "TOGETHER."]
const SEARCH := 28.0
const REVEAL := 5.0
const SEE := 1.9

var scraps: Array = []   # [x, z, finder id or -1]
var phase := 0           # 0 search, 1 choosing, 2 reveal
var phase_t := 0.0
var whole := false
var keepers: Array = []
var _scrap_nodes: Array = []
var _note: Label3D
var _lanterns := {}
var _furniture: Array = []   # where things could be hidden (the bots look round these)


func duration() -> float: return SEARCH + 16.0 + REVEAL


func camera_at() -> Array: return [Vector3(0, 10.5, 6.5), Vector3(0, 0, 0.3)]


func env_colour() -> Color:
	return Color(0.02, 0.015, 0.015)


func build() -> void:
	box(Vector3(11, 0.3, 8), Vector3(0, -0.15, 0), pbr("wood_floor_deck", 0.5, Color(0.35, 0.28, 0.25)))
	var M := "res://assets_mp/polyhaven/models/"
	var furniture := [["Sofa_01/Sofa_01_1k.gltf", Vector3(-3.2, 0, -2.2), 1.0, 0.0], ["sofa_02/sofa_02_1k.gltf", Vector3(3.0, 0, -2.3), 1.0, 0.0],
		["ArmChair_01/ArmChair_01_1k.gltf", Vector3(-3.8, 0, 1.8), 1.0, 2.2], ["modern_arm_chair_01/modern_arm_chair_01_1k.gltf", Vector3(3.8, 0, 1.9), 1.0, -2.2],
		["Ottoman_01/Ottoman_01_1k.gltf", Vector3(0.0, 0, -0.4), 1.0, 0.0], ["Rockingchair_01/Rockingchair_01_1k.gltf", Vector3(-1.5, 0, 2.6), 1.0, 3.0],
		["treasure_chest/treasure_chest_1k.gltf", Vector3(1.8, 0, 2.7), 0.8, 0.3], ["wooden_crate_01/wooden_crate_01_1k.gltf", Vector3(0.4, 0, -3.0), 1.0, 0.5]]
	for f in furniture:
		prop(M + f[0], f[1], f[2], f[3])
		_furniture.append(Vector2(f[1].x, f[1].z))
	# the table in the middle, where the note goes
	box(Vector3(1.6, 0.06, 0.9), Vector3(0, 0.75, 0.9), pbr("wood_table_worn", 0.6))
	_note = label3d("", Vector3(0, 1.5, 0.9), 56, Color(0.95, 0.9, 0.75))
	for p in players:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.5)
		l.light_energy = 1.6
		l.omni_range = SEE + 0.6
		l.position = Vector3(0, 1.6, 0)
		p.add_child(l)
		_lanterns[p.info.player_id] = l
	if multiplayer.is_server():
		var spots := []
		for f in furniture:
			spots.append(Vector2(f[1].x, f[1].z) + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.5, 0.5)))
		spots.shuffle()
		for k in WORDS.size():
			scraps.append([spots[k].x, spots[k].y, -1])


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.x = clampf(pos.x, -5.0, 5.0)
	pos.z = clampf(pos.z, -3.6, 3.6)
	return pos


func speed_of(_p: Node3D) -> float:
	return 1.0 if phase == 0 else 0.0


func found_by(id: int) -> int:
	return scraps.filter(func(s): return s[2] == id).size()


func server_tick(dt: float) -> void:
	phase_t += dt
	if phase == 0:
		for p in alive():
			for s in scraps:
				if s[2] == -1 and Vector2(s[0] - p.position.x, s[1] - p.position.z).length() < 0.55:
					s[2] = p.info.player_id
					add_score(p, 1)
		if phase_t >= SEARCH or scraps.all(func(s): return s[2] != -1):
			phase = 1
			phase_t = 0.0
			var holders := alive().filter(func(p): return found_by(p.info.player_id) > 0)
			if holders.is_empty():
				_reveal_now()
			else:
				open_menu("YOUR SCRAPS?", ["KEEP (2 TEETH EACH)", "LAY THEM ON THE TABLE"])
				# nothing to choose for anyone who found nothing
				for p in alive():
					if found_by(p.info.player_id) == 0:
						_menu_pick(p.info.player_id, 1)
	elif phase == 1 and phase_t >= 12.0:
		for p in alive():
			if not menu_picks.has(p.info.player_id):
				_menu_pick(p.info.player_id, 0)


func on_menu_done() -> void:
	if phase == 1:
		_reveal_now()


func _reveal_now() -> void:
	close_menu()
	phase = 2
	phase_t = 0.0
	keepers.clear()
	for p in alive():
		var id: int = p.info.player_id
		if found_by(id) > 0 and menu_picks.get(id, 0) == 0:
			keepers.append(id)
	whole = keepers.is_empty() and scraps.all(func(s): return s[2] != -1)
	var laid := []
	for i in scraps.size():
		if scraps[i][2] != -1 and not scraps[i][2] in keepers:
			laid.append(i)
	for ps in lobby.playerstates:
		var id: int = ps.info.player_id
		if whole:
			ps.cakes += 1
		elif id in keepers:
			ps.cookies += 2 * found_by(id)
	# the ranking: the note made whole is a draw; otherwise the keepers' scraps count
	for p in players:
		score[p.info.player_id] = found_by(p.info.player_id) if p.info.player_id in keepers else 0
	lobby.broadcast(_client_reveal.bind(whole, laid, keepers))
	_client_reveal(whole, laid, keepers)


@rpc func _client_reveal(w: bool, laid: Array, keep: Array) -> void:
	phase = 2
	whole = w
	keepers = keep
	var words := []
	for i in WORDS.size():
		words.append(WORDS[i] if i in laid else "____")
	_note.text = " ".join(words.slice(0, 3)) + "\n" + " ".join(words.slice(3))
	_note.modulate = Color(0.4, 1.0, 0.5) if w else Color(0.95, 0.9, 0.75)
	banner("THE NOTE IS WHOLE: A DEAD RAT EACH" if w else ("IT STAYS TORN" if not keep.is_empty() else "NOT EVERY SCRAP WAS FOUND"), 3.5)
	for p in players:
		if p.out:
			continue
		if w:
			p._act("happy", 3.0)
		elif p.info.player_id in keep:
			p._act("pickup", 1.5)


func over() -> bool:
	return phase == 2 and phase_t >= REVEAL


func hz_state() -> Array:
	return [scraps.duplicate(true), phase, phase_t]


func apply_hz(s: Array) -> void:
	scraps = s[0]
	phase = s[1]
	phase_t = s[2]


func client_tick(_dt: float) -> void:
	while _scrap_nodes.size() < scraps.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.88, 0.75)
		m.emission_enabled = true
		m.emission = Color(0.3, 0.28, 0.2)
		var b := box(Vector3(0.32, 0.02, 0.22), Vector3.ZERO, m)
		b.rotation.y = _scrap_nodes.size() * 1.3
		_scrap_nodes.append(b)
	for i in scraps.size():
		var s: Array = scraps[i]
		var seen := false
		for p in players:
			if not p.out and Vector2(s[0] - p.position.x, s[1] - p.position.z).length() < SEE:
				seen = true
		_scrap_nodes[i].visible = s[2] == -1 and seen and phase == 0
		_scrap_nodes[i].position = Vector3(s[0], 0.03, s[1])


func _update_hud() -> void:
	super()
	if phase == 0:
		_clock.text = str(maxi(0, ceili(SEARCH - phase_t)))
	elif phase == 1:
		_clock.text = str(maxi(0, ceili(12.0 - phase_t)))
	else:
		_clock.text = ""


func score_text(id: int) -> String:
	var n := found_by(id)
	return "%d SCRAP%s" % [n, "" if n == 1 else "S"] if n > 0 else ""


func ai(p: Node3D, _dt: float) -> Dictionary:
	if phase != 0:
		return {}
	# search: go and look round the furniture, nearest unvisited first
	var pp := Vector2(p.position.x, p.position.z)
	for s in scraps:
		if s[2] == -1 and pp.distance_to(Vector2(s[0], s[1])) < SEE:
			return {"dir": toward(p, Vector3(s[0], 0, s[1]), 0.0)}
	var visited: Array = p.data.get("visited", [])
	var best := Vector2.INF
	for v in _furniture:
		if not v in visited and pp.distance_to(v) < pp.distance_to(best):
			best = v
	if best == Vector2.INF or pp.distance_to(best) < 0.6:
		if best != Vector2.INF:
			visited.append(best)
			p.data["visited"] = visited
		return {"dir": _wander(p)}
	return {"dir": toward(p, Vector3(best.x, 0, best.y), 0.2)}


func ai_pick(p: Node3D, _options: Array) -> int:
	# a bot lays its scraps down if every scrap was found, mostly; a greedy one keeps them
	var all_found := scraps.all(func(s): return s[2] != -1)
	var trust: float = [0.5, 0.7, 0.85][clampi(p.ai_difficulty, 0, 2)]
	return 1 if all_found and rng.randf() < trust else (1 if rng.randf() < 0.3 else 0)
