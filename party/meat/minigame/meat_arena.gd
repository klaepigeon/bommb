class_name MeatArena
extends Node3D
## The base of MEAT PARTY's arena minigames, as Super Tux Party minigame plugins. The scene
## has Player1..4 (meat/minigame/arena_player.tscn) and this script (or a game's subclass).
## The arena, camera, light and HUD are built here; a game overrides the hooks below.
##
## Who decides what: each puppet is moved by whoever controls it (see arena_player.gd).
## The SERVER's copy of the game runs the clock and the hazards and decides who dies and
## who scores; it sends the hazards' state to the screens ~12 times a second (hz_state /
## apply_hz) and every death and score as it happens.

const MEAT_TEX := "res://assets_mp/polyhaven/textures/"
const FONT := "res://assets_mp/fonts/IMFellEnglishSC-Regular.ttf"
const SFX := "res://assets_mp/opengameart/sfx/"
const SQUISH := ["squish-sounds-effects/squishsplat_impact.mp3", "squish-sounds-effects/squish_03.mp3", "squish-sounds-effects/squish_06.mp3"]
const PICKUP := "squish-sounds-effects/squishpop.mp3"

var lobby: Lobby
var players: Array = []
var started := false
var finished := false
var t := 0.0
var score := {}          # player_id -> int
var _deaths: Array = []  # player ids, first to die first
var _hz_timer := 0.0
var _hud_labels := {}
var _clock: Label
var _msg: Label
var cam: Camera3D
var rng := RandomNumberGenerator.new()


# --- the hooks a game overrides --------------------------------------------------------

func duration() -> float: return 30.0
## build the arena (runs on every copy, same seed)
func build() -> void: _floor_box(Vector3(10, 0.4, 7), "rusty_metal_02")
## where the puppets start
func start_points() -> Array: return [Vector3(-2, 0, -1), Vector3(2, 0, -1), Vector3(-2, 0, 1), Vector3(2, 0, 1)]
## the server's turn: hazards, scoring, deaths
func server_tick(_dt: float) -> void: pass
## every screen's turn: animate things from the latest state
func client_tick(_dt: float) -> void: pass
func hz_state() -> Array: return []
func apply_hz(_s: Array) -> void: pass
## what a bot wants: {"dir": Vector2, "push": bool}
func ai(p: Node3D, _dt: float) -> Dictionary: return {"dir": _wander(p), "push": _near_enemy(p, 1.1) != null and rng.randf() < 0.03}
func drift(_p: Node3D) -> Vector3: return Vector3.ZERO
func speed_of(_p: Node3D) -> float: return 1.0
func ground_at(_p: Node3D, pos: Vector3) -> bool: return absf(pos.x) < 5.0 and absf(pos.z) < 3.5
func height_at(_p: Node3D, _pos: Vector3) -> float: return 0.0
func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3: return pos
func on_push(_from: Node3D, _to: Node3D) -> void: pass
## the action button, on the copy that moves this puppet; return true to use it instead of a shove
func on_action(_p: Node3D) -> bool: return false
func action_cooldown(_p: Node3D) -> float: return 0.9
## for team games: the winning team (0 or 1), -1 a draw, -2 to let the base decide
func winner_team() -> int: return -2
## how a free-for-all ends early (default: one left standing)
func over() -> bool:
	if _survival():
		return alive().is_empty()
	return alive().size() <= (1 if _type() == Lobby.MINIGAME_TYPES.FREE_FOR_ALL or _type() == Lobby.MINIGAME_TYPES.DUEL else 0) or _teams_left() <= 1
## the score label under a name ("" hides it)
func score_text(id: int) -> String: return "%d TEETH" % score.get(id, 0) if score.get(id, 0) > 0 else ""
## the camera
func camera_at() -> Array: return [Vector3(0, 9.5, 7.5), Vector3(0, 0, 0.3)]
func env_colour() -> Color: return Color(0.08, 0.04, 0.04)


# --- the machinery --------------------------------------------------------------------------

func _enter_tree() -> void:
	lobby = Lobby.get_lobby(self)


func _ready() -> void:
	rng.seed = hash(str(lobby.minigame_state.minigame_teams) + name)
	players = get_children().filter(func(n): return n.is_in_group("players"))
	var teams: Array = lobby.minigame_state.minigame_teams
	var i := 0
	for ti in teams.size():
		for _pid in teams[ti]:
			if i < players.size():
				players[i].team = ti
			i += 1
	var pts := start_points()
	for k in players.size():
		players[k].position = pts[k % pts.size()]
		players[k].floor_y = pts[k % pts.size()].y
		score[players[k].info.player_id] = 0
	_world()
	build()
	_hud()
	var cd := preload("res://common/scenes/countdown/countdown.tscn").instantiate()
	cd.finish.connect(func(): started = true)
	$Screen.add_child(cd)


func _type() -> int:
	return lobby.minigame_state.minigame_type


## the Butcher's and GNU's games: everyone against the room, survive to win
func _survival() -> bool:
	return _type() in [Lobby.MINIGAME_TYPES.NOLOK_SOLO, Lobby.MINIGAME_TYPES.NOLOK_COOP, Lobby.MINIGAME_TYPES.GNU_SOLO, Lobby.MINIGAME_TYPES.GNU_COOP]


func alive() -> Array:
	return players.filter(func(p): return not p.out)


func _teams_left() -> int:
	if _type() == Lobby.MINIGAME_TYPES.FREE_FOR_ALL:
		return 99
	var teams := {}
	for p in alive():
		teams[p.team] = true
	return teams.size()


## send to every other copy (the screens and the server)
func send(c: Callable) -> void:
	lobby.broadcast(c)
	if not multiplayer.is_server():
		var server_in := false
		for pi in lobby.player_info:
			if pi.addr.peer_id == 1:
				server_in = true
		if not server_in:
			c.rpc_id(1)


func _server_process(dt: float) -> void:
	if started and not finished:
		t += dt
		server_tick(dt)
		for p in alive():
			if p.position.y < p.floor_y - 1.5:
				kill(p, "fall")
		_hz_timer -= dt
		if _hz_timer <= 0.0:
			_hz_timer = 0.08
			lobby.broadcast(_hz.bind(t, hz_state()))
		if t >= duration() or over():
			_finish()


func _client_process(dt: float) -> void:
	if started and not finished:
		t += dt
	client_tick(dt)
	_update_hud()


@rpc("unreliable") func _hz(time: float, s: Array) -> void:
	t = time
	apply_hz(s)


# --- deaths, scores, the end (server) -------------------------------------------------

func kill(p: Node3D, how := "") -> void:
	if p.out or not multiplayer.is_server():
		return
	_deaths.append(p.info.player_id)
	p.die(how)
	lobby.broadcast(_client_kill.bind(p.info.player_id, how))


@rpc func _client_kill(id: int, how: String) -> void:
	sfx(SQUISH[rng.randi() % SQUISH.size()], -2.0)
	for p in players:
		if p.info.player_id == id:
			p.die(how)
			var at: Vector3 = p.position
			match how:
				"fall":
					pass
				"crush", "grind", "saw":
					DeathFx.spray(self, at + Vector3(0, 0.6, 0), Vector3(0, 1, 0), 60)
					DeathFx.pool(self, at, 0.9, 1.4)
				_:
					DeathFx.spray(self, at + Vector3(0, 0.8, 0), Vector3(0, 1, 0.2), 35)
					DeathFx.pool(self, at, 0.7, 1.6)


func add_score(p: Node3D, n: int) -> void:
	if not multiplayer.is_server():
		return
	score[p.info.player_id] = maxi(0, score.get(p.info.player_id, 0) + n)
	lobby.broadcast(_client_score.bind(p.info.player_id, score[p.info.player_id]))


@rpc func _client_score(id: int, v: int) -> void:
	if v > score.get(id, 0):
		sfx(PICKUP, -8.0)
	score[id] = v


## a looping track on this screen (returns the player, to stop or duck it)
func music(path: String, db := -6.0) -> AudioStreamPlayer:
	var ap := AudioStreamPlayer.new()
	if multiplayer.is_server() or not ResourceLoader.exists(path):
		return ap
	var st: AudioStream = load(path)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	ap.stream = st
	ap.volume_db = db
	add_child(ap)
	ap.play()
	return ap


## a sound on this screen (the server's copy has no audio)
func sfx(path: String, db := 0.0) -> void:
	if multiplayer.is_server() or not ResourceLoader.exists(SFX + path):
		return
	var ap := AudioStreamPlayer.new()
	ap.stream = load(SFX + path)
	ap.volume_db = db
	ap.pitch_scale = rng.randf_range(0.9, 1.1)
	add_child(ap)
	ap.play()
	ap.finished.connect(ap.queue_free)


func _finish() -> void:
	finished = true
	lobby.broadcast(_client_finish)
	_client_finish()
	await get_tree().create_timer(3.0).timeout
	var type := _type()
	if _survival():
		var lived := not alive().is_empty()
		if type == Lobby.MINIGAME_TYPES.NOLOK_SOLO or type == Lobby.MINIGAME_TYPES.NOLOK_COOP:
			lobby.minigame_nolok_win() if lived else lobby.minigame_nolok_loose()
		else:
			lobby.minigame_gnu_win() if lived else lobby.minigame_gnu_loose()
		return
	var w := winner_team()
	if w != -2 and type != Lobby.MINIGAME_TYPES.FREE_FOR_ALL:
		if type == Lobby.MINIGAME_TYPES.DUEL:
			if w < 0:
				lobby.minigame_duel_draw()
			else:
				var win := players.filter(func(p): return p.team == w)
				var lose := players.filter(func(p): return p.team != w)
				lobby.minigame_win_by_position([win[0].info.player_id, lose[0].info.player_id])
		elif w < 0:
			lobby.minigame_team_draw()
		else:
			lobby.minigame_team_win(w)
		return
	match type:
		Lobby.MINIGAME_TYPES.TWO_VS_TWO:
			var pts := [0, 0]
			for p in players:
				pts[p.team] += (1000 if not p.out else 0) + score.get(p.info.player_id, 0)
			lobby.minigame_team_win_by_points(pts)
		Lobby.MINIGAME_TYPES.ONE_VS_THREE:
			var team0_alive := players.filter(func(p): return p.team == 0 and not p.out).size()
			var solo_alive := players.filter(func(p): return p.team == 1 and not p.out).size()
			if solo_alive > 0 and team0_alive == 0:
				lobby.minigame_1v3_win_solo_player()
			elif team0_alive > 0 and solo_alive == 0:
				lobby.minigame_1v3_win_team_players()
			else:
				lobby.minigame_1v3_draw()
		_:
			lobby._goto_board(ranking())


## the alive by score (ties share a place), then the dead, last to die first
func ranking() -> Array:
	var living := alive()
	living.sort_custom(func(a, b): return score.get(a.info.player_id, 0) > score.get(b.info.player_id, 0))
	var places := []
	var last := -1
	for p in living:
		var s: int = score.get(p.info.player_id, 0)
		if s == last and not places.is_empty():
			places[-1].append(p.info.player_id)
		else:
			places.append([p.info.player_id])
		last = s
	var dead := _deaths.duplicate()
	dead.reverse()
	for id in dead:
		places.append([id])
	return places


@rpc func _client_finish() -> void:
	finished = true
	_msg.text = "TIME" if t >= duration() - 0.1 else "FINISHED"
	_msg.show()
	for p in alive():
		p.frozen = true
		p._play("happy")
	for p in players:
		if p.out:
			continue


# --- helpers for building ---------------------------------------------------------------

func _world() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = env_colour()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.45, 0.42)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.fog_enabled = true
	e.fog_light_color = env_colour()
	e.fog_density = 0.02
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	var c := camera_at()
	cam.position = c[0]
	cam.look_at(c[1])
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 25, 0)
	sun.light_color = Color(1.0, 0.85, 0.75)
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 5, 0)
	lamp.omni_range = 14
	lamp.light_color = Color(1.0, 0.5, 0.4)
	lamp.light_energy = 1.2
	add_child(lamp)
	var screen := Control.new()
	screen.name = "Screen"
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)


func pbr(id: String, scale := 0.5, tint := Color.WHITE) -> StandardMaterial3D:
	var base := MEAT_TEX + "%s/%s_" % [id, id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(base + "diff_1k.jpg")
	m.albedo_color = tint
	if ResourceLoader.exists(base + "nor_gl_1k.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(base + "nor_gl_1k.jpg")
	if ResourceLoader.exists(base + "rough_1k.jpg"):
		m.roughness_texture = load(base + "rough_1k.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


## raw meat: noise, marbling, wet
static func meat_material(dark := Color("6e1018"), mid := Color("c8505a"), fat := Color("f0c8b8")) -> StandardMaterial3D:
	var g := Gradient.new()
	g.set_color(0, dark)
	g.set_color(1, fat)
	g.add_point(0.55, mid)
	var n := FastNoiseLite.new()
	n.frequency = 0.035
	n.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.color_ramp = g
	tex.seamless = true
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.35
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.4
	return m


func box(size: Vector3, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func cylinder(r: float, h: float, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _floor_box(size: Vector3, tex: String) -> MeshInstance3D:
	return box(size, Vector3(0, -size.y / 2, 0), pbr(tex, 0.5))


## a pit of meat under everything
func meat_pit(size := Vector2(40, 30), y := -3.5) -> void:
	var m := meat_material(Color("2a0508"), Color("6a1a22"), Color("a06a5c"))
	m.uv1_scale = Vector3.ONE * 0.25
	box(Vector3(size.x, 0.5, size.y), Vector3(0, y, 0), m)


## a tooth (the currency), procedural
func tooth(parent: Node = self) -> Node3D:
	var n := Node3D.new()
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.92, 0.82)
	white.roughness = 0.25
	white.emission_enabled = true
	white.emission = Color(0.3, 0.28, 0.2)
	var crown := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.26
	crown.mesh = sm
	crown.material_override = white
	crown.position.y = 0.12
	n.add_child(crown)
	for x in [-0.07, 0.07]:
		var root := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.02
		cm.height = 0.2
		root.mesh = cm
		root.material_override = white
		root.position = Vector3(x, -0.02, 0)
		n.add_child(root)
	parent.add_child(n)
	return n


func label3d(text: String, pos: Vector3, size := 64, col := Color(0.9, 0.8, 0.6)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT)
	l.font_size = size
	l.modulate = col
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)
	return l


func prop(path: String, pos: Vector3, scale := 1.0, rot := 0.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = load(path).instantiate()
	add_child(n)
	n.position = pos
	n.scale = Vector3.ONE * scale
	n.rotation.y = rot
	return n


# --- the pick menu (secret choices: a row of cards, a cursor per local player) ----------
## open_menu(prompt, options) on the server opens it on every screen; each human moves
## with left/right and locks in with ACTION; bots answer through ai_pick(p, options).
## menu_picks (server) fills with player_id -> index; on_menu_done() fires when all are in.

var menu_options: Array = []
var menu_picks := {}
var _menu_cursor := {}
var _menu_box: Control
var _menu_cards: Array = []
var _menu_prompt: Label


func open_menu(prompt: String, options: Array) -> void:
	menu_picks.clear()
	lobby.broadcast(_client_menu.bind(prompt, options))
	_client_menu(prompt, options)
	for p in alive():
		if p.info.is_ai():
			var k: int = ai_pick(p, options)
			get_tree().create_timer(rng.randf_range(0.8, 3.0)).timeout.connect(func(): _menu_pick(p.info.player_id, k))


func ai_pick(_p: Node3D, options: Array) -> int:
	return rng.randi() % options.size()


func on_menu_done() -> void:
	pass


func menu_open() -> bool:
	return not menu_options.is_empty()


func close_menu() -> void:
	lobby.broadcast(_client_menu.bind("", []))
	_client_menu("", [])


@rpc func _client_menu(prompt: String, options: Array) -> void:
	menu_options = options
	_menu_cursor.clear()
	if _menu_box:
		_menu_box.queue_free()
		_menu_box = null
	_menu_cards.clear()
	if options.is_empty():
		return
	var font: Font = load(FONT)
	_menu_box = VBoxContainer.new()
	_menu_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_menu_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu_box.position.y = -110
	_menu_box.alignment = BoxContainer.ALIGNMENT_END
	$Screen.add_child(_menu_box)
	_menu_prompt = Label.new()
	_menu_prompt.text = prompt
	_menu_prompt.add_theme_font_override("font", font)
	_menu_prompt.add_theme_font_size_override("font_size", 40)
	_menu_prompt.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	_menu_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_menu_prompt.add_theme_constant_override("outline_size", 10)
	_menu_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_box.add_child(_menu_prompt)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_menu_box.add_child(row)
	for o in options:
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.05, 0.04, 0.92)
		sb.border_color = Color(0.45, 0.1, 0.08)
		sb.set_border_width_all(4)
		sb.set_content_margin_all(14)
		card.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		card.add_child(v)
		var l := Label.new()
		l.text = str(o)
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var marks := Label.new()
		marks.add_theme_font_override("font", font)
		marks.add_theme_font_size_override("font_size", 20)
		marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marks.custom_minimum_size.x = 150
		v.add_child(marks)
		row.add_child(card)
		_menu_cards.append([card, marks, sb])
	for p in players:
		if p.is_mine() and not p.info.is_ai() and not p.out:
			_menu_cursor[p.info.player_id] = [0, false]
	_draw_menu()


func _draw_menu() -> void:
	for i in _menu_cards.size():
		var names := []
		for id in _menu_cursor:
			if _menu_cursor[id][0] == i:
				var nm := ""
				for p in players:
					if p.info.player_id == id:
						nm = p.info.name
				names.append(nm + (" (LOCKED)" if _menu_cursor[id][1] else ""))
		_menu_cards[i][1].text = "\n".join(names)
		_menu_cards[i][2].border_color = Color(0.95, 0.75, 0.3) if not names.is_empty() else Color(0.45, 0.1, 0.08)


func _menu_input() -> void:
	if not menu_open() or not started or finished:
		return
	for id in _menu_cursor:
		var c: Array = _menu_cursor[id]
		if c[1]:
			continue
		var moved := false
		if Input.is_action_just_pressed("player%d_left" % id):
			c[0] = posmod(c[0] - 1, menu_options.size())
			moved = true
		if Input.is_action_just_pressed("player%d_right" % id):
			c[0] = posmod(c[0] + 1, menu_options.size())
			moved = true
		if Input.is_action_just_pressed("player%d_action1" % id):
			c[1] = true
			moved = true
			send(_menu_pick.bind(id, c[0]))
			if multiplayer.is_server():
				_menu_pick(id, c[0])
		if moved:
			_draw_menu()


@rpc("any_peer") func _menu_pick(id: int, k: int) -> void:
	if not multiplayer.is_server() or not menu_open() or menu_picks.has(id):
		return
	menu_picks[id] = clampi(k, 0, menu_options.size() - 1)
	lobby.broadcast(_client_locked.bind(id))
	_client_locked(id)
	var all := true
	for p in alive():
		if not menu_picks.has(p.info.player_id):
			all = false
	if all:
		on_menu_done()


## everyone sees that someone has answered (not what)
@rpc func _client_locked(id: int) -> void:
	sfx(PICKUP, -10.0)
	for p in players:
		if p.info.player_id == id and not p.out:
			p._act("interact", 0.6)


func _process(_dt: float) -> void:
	_menu_input()


# --- stations (choice games: a choice is a place to stand) ----------------------------

## which of these spots p is standing at (-1: none)
func station_of(p: Node3D, spots: Array, r := 0.7) -> int:
	for i in spots.size():
		var v: Vector3 = spots[i]
		if Vector2(p.position.x - v.x, p.position.z - v.z).length() < r:
			return i
	return -1


## a lit pad on the floor to stand on
func pad(pos: Vector3, col: Color, r := 0.6) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col * 0.4
	return cylinder(r, 0.04, pos + Vector3(0, 0.02, 0), m)


## a big line of text across the screen for a moment (every screen)
@rpc func banner(text: String, secs := 2.0) -> void:
	if multiplayer.is_server():
		lobby.broadcast(banner.bind(text, secs))
		return
	_msg.text = text
	_msg.add_theme_font_size_override("font_size", 64)
	_msg.show()
	get_tree().create_timer(secs).timeout.connect(func():
		if not finished:
			_msg.hide()
			_msg.add_theme_font_size_override("font_size", 120))


# --- bots -------------------------------------------------------------------------------

func _near_enemy(p: Node3D, r: float) -> Node3D:
	for q in alive():
		if q != p and (q.team != p.team or _type() == Lobby.MINIGAME_TYPES.FREE_FOR_ALL) and q.position.distance_to(p.position) < r:
			return q
	return null


func _wander(p: Node3D) -> Vector2:
	if not p.data.has("wander") or rng.randf() < 0.01:
		p.data["wander"] = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * 0.7
	return p.data["wander"]


## steer a bot toward a point (with a little hesitation by difficulty)
func toward(p: Node3D, target: Vector3, slack := 0.15) -> Vector2:
	var d := Vector2(target.x - p.position.x, target.z - p.position.z)
	if d.length() < slack:
		return Vector2.ZERO
	var sloppy: float = [0.55, 0.8, 1.0][clampi(p.ai_difficulty, 0, 2)]
	return d.normalized() * sloppy


# --- the HUD ---------------------------------------------------------------------------

func _hud() -> void:
	var font: Font = load(FONT)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.position.y = 10
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Screen.add_child(row)
	for p in players:
		var l := Label.new()
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
		row.add_child(l)
		_hud_labels[p.info.player_id] = l
	_clock = Label.new()
	_clock.add_theme_font_override("font", font)
	_clock.add_theme_font_size_override("font_size", 44)
	_clock.add_theme_color_override("font_outline_color", Color.BLACK)
	_clock.add_theme_constant_override("outline_size", 10)
	_clock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_clock.position = Vector2(-30, -70)
	$Screen.add_child(_clock)
	_msg = Label.new()
	_msg.add_theme_font_override("font", font)
	_msg.add_theme_font_size_override("font_size", 120)
	_msg.add_theme_color_override("font_color", Color(0.85, 0.12, 0.1))
	_msg.add_theme_color_override("font_outline_color", Color.BLACK)
	_msg.add_theme_constant_override("outline_size", 18)
	_msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg.hide()
	$Screen.add_child(_msg)


func _update_hud() -> void:
	for p in players:
		var l: Label = _hud_labels[p.info.player_id]
		var s := score_text(p.info.player_id)
		l.text = p.info.name + ("  DEAD" if p.out else ("\n" + s if s != "" else ""))
		l.modulate = Color(0.5, 0.5, 0.5) if p.out else Color.WHITE
	_clock.text = str(maxi(0, ceili(duration() - t)))
