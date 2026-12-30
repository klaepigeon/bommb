extends MeatArena
## THE LAST SEAT (FFA), ported from the first MEAT PARTY. One chair fewer than there are of
## you. Walk while the music plays; when the ALARM goes, sit (walk into a free chair). Shove
## people out of theirs. When the scramble's over, whoever is standing doesn't leave (the
## floor under them opens). A chair goes and it starts again. Last one sitting wins.

const SCRAMBLE := 3.5
const RADIUS := 1.7
const SEAT_R := 0.55
const MUSIC := "res://assets_mp/opengameart/music/carnival-rides/carnivalrides.ogg"
const SIREN := "sound-effects-pack/Owlish Media Sound Effects/Scifi/siren.ogg"
const CHAIR := "res://assets_mp/polyhaven/models/plastic_monobloc_chair_01/plastic_monobloc_chair_01_1k.gltf"

enum Phase { MUSIC, SCRAMBLE, JUDGE }
var phase := Phase.MUSIC
var phase_t := 0.0
var music_len := 5.0
var chairs: Array = []     # angle per chair
var seated: Dictionary = {}  # chair index -> player id
var _chair_nodes: Array = []
var _track: AudioStreamPlayer
var _alarm_light: OmniLight3D


func duration() -> float: return 75.0


func camera_at() -> Array: return [Vector3(0, 8.5, 6.5), Vector3(0, 0, 0.3)]


func start_points() -> Array:
	return [Vector3(-3, 0, -2.2), Vector3(3, 0, -2.2), Vector3(-3, 0, 2.2), Vector3(3, 0, 2.2)]


func build() -> void:
	meat_pit()
	cylinder(4.4, 0.4, Vector3(0, -0.2, 0), pbr("floor_tiles_06", 0.6, Color(0.75, 0.7, 0.68)))
	var n := players.size() - 1
	for i in n:
		chairs.append(TAU * i / n)
	_alarm_light = OmniLight3D.new()
	_alarm_light.position = Vector3(0, 3.5, 0)
	_alarm_light.omni_range = 10
	_alarm_light.light_color = Color(1, 0.05, 0.02)
	_alarm_light.light_energy = 0.0
	add_child(_alarm_light)
	_spawn_chairs()
	_track = music(MUSIC, -8.0)
	music_len = rng.randf_range(4.0, 8.0)


func _spawn_chairs() -> void:
	for c in _chair_nodes:
		c.queue_free()
	_chair_nodes.clear()
	for a in chairs:
		var pos := Vector3(cos(a), 0, sin(a)) * RADIUS
		var c := prop(CHAIR, pos, 1.0, -a - PI / 2)
		if c == null:
			c = box(Vector3(0.5, 0.5, 0.5), pos + Vector3(0, 0.25, 0), pbr("rusty_metal_02"))
		_chair_nodes.append(c)


func chair_pos(i: int) -> Vector3:
	return Vector3(cos(chairs[i]), 0, sin(chairs[i])) * RADIUS


func ground_at(_p: Node3D, pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() < 4.4


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	var v := Vector2(pos.x, pos.z)
	if v.length() > 4.1:
		v = v.normalized() * 4.1
	return Vector3(v.x, pos.y, v.y)


func drift(p: Node3D) -> Vector3:
	# while the music plays the floor turns, slowly, and carries you round the chairs
	if phase != Phase.MUSIC:
		return Vector3.ZERO
	var v := Vector2(p.position.x, p.position.z)
	return Vector3(-v.y, 0, v.x) * 0.35


func server_tick(dt: float) -> void:
	phase_t += dt
	match phase:
		Phase.MUSIC:
			if phase_t >= music_len:
				_set_phase(Phase.SCRAMBLE)
		Phase.SCRAMBLE:
			# sit whoever walks into a free chair
			for p in alive():
				if _seat_of(p) >= 0:
					continue
				for i in chairs.size():
					if not seated.has(i) and p.position.distance_to(chair_pos(i)) < SEAT_R:
						seated[i] = p.info.player_id
						_sit(p.info.player_id, i)
						lobby.broadcast(_sit.bind(p.info.player_id, i))
						break
			if phase_t >= SCRAMBLE or seated.size() >= mini(chairs.size(), alive().size()):
				_set_phase(Phase.JUDGE)
		Phase.JUDGE:
			if phase_t < 0.05:
				return
			for p in alive():
				if _seat_of(p) < 0:
					kill(p, "crush")
			if alive().size() > 1:
				chairs.remove_at(rng.randi() % chairs.size())
				var n := chairs.size()
				for i in n:
					chairs[i] = TAU * i / n + rng.randf() * 0.3
				lobby.broadcast(_new_round.bind(chairs))
				_new_round(chairs)
			music_len = rng.randf_range(3.5, 7.5)
			_set_phase(Phase.MUSIC)


func _seat_of(p: Node3D) -> int:
	for i in seated:
		if seated[i] == p.info.player_id:
			return i
	return -1


func _set_phase(ph: int) -> void:
	phase = ph
	phase_t = 0.0
	lobby.broadcast(_client_phase.bind(ph))
	_client_phase(ph)


@rpc func _client_phase(ph: int) -> void:
	phase = ph
	phase_t = 0.0
	if multiplayer.is_server():
		return
	if ph == Phase.SCRAMBLE:
		_track.stream_paused = true
		sfx(SIREN, -4.0)
	elif ph == Phase.MUSIC:
		_track.stream_paused = false


@rpc func _sit(id: int, i: int) -> void:
	seated[i] = id
	for p in players:
		if p.info.player_id == id:
			p.frozen = true
			p.position = chair_pos(i) + Vector3(0, 0.35, 0)
			p.floor_y = 0.35
			p.rotation.y = -chairs[i] - PI / 2 + PI
			p._act("sit", 999.0)


@rpc func _new_round(c: Array) -> void:
	chairs = c
	seated.clear()
	for p in alive():
		p.frozen = false
		p.floor_y = 0.0
		p._lock = 0.0
		p.position = p.position * 1.4
	_spawn_chairs()


func on_push(_from: Node3D, to: Node3D) -> void:
	# shove someone out of their chair
	if not multiplayer.is_server():
		return
	var i := _seat_of(to)
	if i >= 0 and phase == Phase.SCRAMBLE:
		seated.erase(i)
		lobby.broadcast(_unsit.bind(to.info.player_id))
		_unsit(to.info.player_id)


@rpc func _unsit(id: int) -> void:
	for p in players:
		if p.info.player_id == id:
			p.frozen = false
			p.floor_y = 0.0
			p._lock = 0.0
			p.position.y = 0.0


func client_tick(_dt: float) -> void:
	_alarm_light.light_energy = (2.5 + 2.0 * sin(t * 18.0)) if phase == Phase.SCRAMBLE else 0.0


func ai(p: Node3D, _dt: float) -> Dictionary:
	if phase == Phase.MUSIC:
		# stay close to the chairs, drift round with the floor
		var v := Vector2(p.position.x, p.position.z)
		var want := v.normalized() * (RADIUS + 0.9) if v.length() > 0.1 else Vector2(1, 0)
		return {"dir": toward(p, Vector3(want.x, 0, want.y), 0.3), "push": false}
	# the scramble: the nearest free chair; or shove someone out of one
	var best := -1
	var bd := INF
	for i in chairs.size():
		if seated.has(i):
			continue
		var d := p.position.distance_to(chair_pos(i))
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		return {"dir": toward(p, chair_pos(best), 0.0), "push": false}
	var e := _near_enemy(p, 1.6)
	return {"dir": toward(p, e.position, 0.0) if e else Vector2.ZERO, "push": e != null and rng.randf() < 0.3}


func score_text(_id: int) -> String: return ""
