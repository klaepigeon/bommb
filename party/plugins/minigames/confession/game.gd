extends MeatArena
## CONFESSION (FFA), ported from the first MEAT PARTY. A question about each other. First
## everyone answers in secret (a name, on the pick menu). Then everyone guesses which name
## came up most. Right: 3 TEETH. The name that came up most gets the light on them, and
## nothing else (it's only a question). Three questions; most TEETH wins.

const ROUNDS := 3
const ANSWER := 12.0
const SHOW := 4.0
const QUESTIONS := [
	"WHO WOULD SELL YOU OUT FIRST?",
	"WHO WOULD YOU EAT FIRST?",
	"WHO HAS DONE THIS BEFORE?",
	"WHO IS LYING ABOUT SOMETHING RIGHT NOW?",
	"WHO WOULD LAST LONGEST IN THE GRINDER?",
	"WHO WOULD YOU TRUST WITH THE KNIFE?",
	"WHO SMELLS LIKE THE BASEMENT?",
	"WHO DESERVES TO GO NEXT?",
	"WHO WOULD SURVIVE IF THE LIGHTS WENT OUT?",
	"WHO WOULD HELP HIM?",
]

var round_n := 0
var phase := -1        # 0 answering, 1 guessing, 2 showing
var phase_t := 0.0
var answers := {}
var _questions: Array = []
var _names: Array = []
var _ids: Array = []
var _counts: Array = []
var _lights := {}
var _count_labels := {}


func duration() -> float: return ROUNDS * (ANSWER * 2 + SHOW) + 2.0


func camera_at() -> Array: return [Vector3(0, 2.6, 5.2), Vector3(0, 0.6, 0)]


func start_points() -> Array:
	return [Vector3(-2.4, 0, 0), Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0), Vector3(2.4, 0, 0)]


func build() -> void:
	box(Vector3(9, 0.4, 4), Vector3(0, -0.2, 0), pbr("wood_floor_deck", 0.5, Color(0.4, 0.3, 0.28)))
	box(Vector3(9, 5, 0.3), Vector3(0, 2.5, -1.8), pbr("red_brick_03", 0.5, Color(0.4, 0.3, 0.3)))
	var curtain := StandardMaterial3D.new()
	curtain.albedo_color = Color(0.35, 0.03, 0.04)
	for x in [-4.2, 4.2]:
		box(Vector3(0.6, 5, 0.4), Vector3(x, 2.5, -1.4), curtain)
	for p in players:
		var l := SpotLight3D.new()
		l.position = Vector3(p.position.x, 4.5, 1.2)
		l.light_color = Color(1.0, 0.85, 0.6)
		l.spot_angle = 18
		l.light_energy = 0.0
		l.spot_range = 8
		add_child(l)
		l.look_at(p.position + Vector3(0, 0.8, 0))
		_lights[p.info.player_id] = l
		_count_labels[p.info.player_id] = label3d("", p.position + Vector3(0, 2.3, 0), 80, Color(1, 0.85, 0.4))
		_ids.append(p.info.player_id)
		_names.append(p.info.name)
	if multiplayer.is_server():
		_questions = QUESTIONS.duplicate()
		for k in range(_questions.size() - 1, 0, -1):
			var j := rng.randi() % (k + 1)
			var tmp = _questions[k]
			_questions[k] = _questions[j]
			_questions[j] = tmp


func env_colour() -> Color:
	return Color(0.05, 0.03, 0.03)


func speed_of(_p: Node3D) -> float:
	return 0.0


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func on_action(_p: Node3D) -> bool:
	return true


func _next_round() -> void:
	round_n += 1
	phase = 0
	phase_t = 0.0
	lobby.broadcast(_client_reset)
	_client_reset()
	open_menu(_questions[round_n - 1], _names)


@rpc func _client_reset() -> void:
	for id in _lights:
		_lights[id].light_energy = 0.0
		_count_labels[id].text = ""


func on_menu_done() -> void:
	if phase == 0:
		answers = menu_picks.duplicate()
		_counts = []
		for i in _ids.size():
			_counts.append(0)
		for id in answers:
			_counts[answers[id]] += 1
		phase = 1
		phase_t = 0.0
		open_menu("WHICH NAME CAME UP MOST?", _names)
	elif phase == 1:
		phase = 2
		phase_t = 0.0
		var top: int = _counts.max()
		for p in alive():
			var g: int = menu_picks.get(p.info.player_id, -1)
			if g >= 0 and _counts[g] == top:
				add_score(p, 3)
		close_menu()
		lobby.broadcast(_reveal.bind(_counts))
		_reveal(_counts)


@rpc func _reveal(counts: Array) -> void:
	var top: int = counts.max()
	for i in counts.size():
		var id: int = _ids[i]
		_count_labels[id].text = str(counts[i])
		if counts[i] == top:
			_lights[id].light_energy = 9.0
			for p in players:
				if p.info.player_id == id:
					p._act("sad", 2.0)
	sfx(SQUISH[0], -6.0)


func ai_pick(p: Node3D, options: Array) -> int:
	if phase == 0:
		# not yourself, usually; whoever has the most TEETH, sometimes
		var me := _ids.find(p.info.player_id)
		var k := rng.randi() % options.size()
		if k == me:
			k = (k + 1) % options.size()
		return k
	# a sharp bot reads the room
	var top: int = _counts.max()
	if rng.randf() < [0.35, 0.55, 0.75][clampi(p.ai_difficulty, 0, 2)]:
		return _counts.find(top)
	return rng.randi() % options.size()


func server_tick(dt: float) -> void:
	if phase == -1:
		_next_round()
		return
	phase_t += dt
	if (phase == 0 or phase == 1) and phase_t >= ANSWER:
		# too slow: the machine answers for you
		for p in alive():
			if not menu_picks.has(p.info.player_id):
				_menu_pick(p.info.player_id, rng.randi() % _names.size())
	elif phase == 2 and phase_t >= SHOW and round_n < ROUNDS:
		_next_round()


func over() -> bool:
	return round_n >= ROUNDS and phase == 2 and phase_t >= SHOW


func hz_state() -> Array:
	return [phase, phase_t]


func apply_hz(s: Array) -> void:
	phase = s[0]
	phase_t = s[1]


func _update_hud() -> void:
	super()
	if phase == 0 or phase == 1:
		_clock.text = str(maxi(0, ceili(ANSWER - phase_t)))
	else:
		_clock.text = ""


func ai(_p: Node3D, _dt: float) -> Dictionary:
	return {}
