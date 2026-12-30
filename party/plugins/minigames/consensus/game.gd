extends MeatArena
## THE CONSENSUS (FFA), ported from the first MEAT PARTY. Three doors. Everyone stands at
## one. If you all agree, everyone is paid and it's over (a draw: everyone equal). Every round
## you don't agree costs more: first a bruise, then TEETH, then the door the fewest chose
## opens onto the pit (and whoever chose it goes in).

const VOTE := 7.0
const SHOW := 2.5
const ROUNDS := 5

var round_n := 0
var phase := 0
var phase_t := 0.0
var spots: Array = []
var _doors: Array = []


func duration() -> float: return ROUNDS * (VOTE + SHOW) + 1.0


func camera_at() -> Array: return [Vector3(0, 7.0, 7.5), Vector3(0, 0.5, -0.8)]


func build() -> void:
	box(Vector3(10, 0.3, 7), Vector3(0, -0.15, 0), pbr("large_floor_tiles_02", 0.5, Color(0.6, 0.55, 0.55)))
	box(Vector3(10, 3.5, 0.3), Vector3(0, 1.75, -2.8), pbr("painted_plaster_wall", 0.4, Color(0.55, 0.45, 0.42)))
	var cols := [Color(0.85, 0.2, 0.15), Color(0.85, 0.75, 0.2), Color(0.25, 0.45, 0.85)]
	for i in 3:
		var x := (i - 1) * 3.0
		spots.append(Vector3(x, 0, -1.6))
		pad(Vector3(x, 0, -1.6), cols[i], 0.8)
		var d := box(Vector3(1.4, 2.4, 0.15), Vector3(x, 1.2, -2.6), pbr("weathered_brown_planks", 1.0, cols[i]))
		_doors.append(d)
		label3d(["ONE", "TWO", "THREE"][i], Vector3(x, 2.8, -2.5), 64, cols[i])
	if multiplayer.is_server():
		_next_round()


func _next_round() -> void:
	round_n += 1
	phase = 0
	phase_t = 0.0
	banner("ROUND %d: AGREE ON A DOOR" % round_n, 1.6)


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(_p: Node3D, pos: Vector3) -> Vector3:
	pos.x = clampf(pos.x, -4.6, 4.6)
	pos.z = clampf(pos.z, -2.2, 3.0)
	return pos


func server_tick(dt: float) -> void:
	phase_t += dt
	if phase == 0 and phase_t >= VOTE:
		phase = 1
		phase_t = 0.0
		var votes := {}
		for p in alive():
			var s := station_of(p, spots, 0.8)
			votes[p.info.player_id] = s
		var counts := [0, 0, 0]
		var abstain := []
		for id in votes:
			if votes[id] < 0:
				abstain.append(id)
			else:
				counts[votes[id]] += 1
		if abstain.is_empty() and counts.max() == alive().size():
			for p in alive():
				add_score(p, 5)
			banner("EVERYONE AGREED", 2.0)
			_agreed = true
			return
		# the cost of not agreeing
		var fewest := -1
		for i in 3:
			if counts[i] > 0 and (fewest < 0 or counts[i] < counts[fewest]):
				fewest = i
		var losers := abstain.duplicate()
		for id in votes:
			if votes[id] == fewest and counts.count(counts[fewest]) == 1:
				losers.append(id)
		match round_n:
			1:
				banner("NO AGREEMENT: A BRUISE EACH", 2.0)
				lobby.broadcast(_bruise.bind(votes.keys()))
				_bruise(votes.keys())
			2, 3:
				banner("NO AGREEMENT: THE FEWEST PAY", 2.0)
				for p in alive():
					if p.info.player_id in losers:
						add_score(p, -3)
				lobby.broadcast(_bruise.bind(losers))
				_bruise(losers)
			_:
				banner("NO AGREEMENT: THE DOOR OPENS", 2.0)
				for p in alive():
					if p.info.player_id in losers:
						kill(p, "fall")
	elif phase == 1 and phase_t >= SHOW and not _agreed:
		if round_n < ROUNDS:
			_next_round()


var _agreed := false


@rpc func _bruise(ids: Array) -> void:
	for p in players:
		if p.info.player_id in ids and not p.out:
			p._act("hit", 0.7)
			DeathFx.spray(self, p.position + Vector3(0, 1.2, 0), Vector3(0, 1, 0), 10)


func over() -> bool:
	return _agreed and phase_t > 1.5 or alive().size() <= 1 or (round_n >= ROUNDS and phase == 1 and phase_t >= SHOW)


func hz_state() -> Array:
	return [phase, phase_t]


func apply_hz(s: Array) -> void:
	phase = s[0]
	phase_t = s[1]


func _update_hud() -> void:
	super()
	if phase == 0:
		_clock.text = str(maxi(0, ceili(VOTE - phase_t)))


func ai(p: Node3D, _dt: float) -> Dictionary:
	# go with the crowd: the door most are at (a stubborn bot sometimes holds out)
	var counts := [0, 0, 0]
	for q in alive():
		if q != p:
			var s := station_of(q, spots, 0.8)
			if s >= 0:
				counts[s] += 1
	if not p.data.has("pick") or rng.randf() < 0.01:
		p.data["pick"] = rng.randi() % 3
	var best: int = p.data["pick"]
	if counts.max() > 0 and (phase_t > 2.5 or rng.randf() < 0.5):
		best = counts.find(counts.max())
		if rng.randf() < 0.002 * (3 - p.ai_difficulty):
			p.data["pick"] = rng.randi() % 3
	return {"dir": toward(p, spots[best], 0.3)}
