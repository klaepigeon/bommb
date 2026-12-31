extends MeatArena
## ORGAN TRAIL (2v2), ported from the first MEAT PARTY's surgery special. Two operating
## tables; on each, one of you is the SURGEON and one the PATIENT (strapped down, awake).
## He names an organ. The surgeon goes through it in stages:
##   LOCATE   three spots along the body, each labelled; press at the one he named
##   INCISE   a needle sweeps a gauge: press while it's in the mark, three times
##   EXTRACT  hold to pull; the force climbs; let go in the green (past it, it tears)
##   PRESENT  three jars on the shelf; press at the right one
## The PATIENT holds ACTION to keep still: let go and the mark shrinks and the force shakes.
## A wrong spot, a missed cut, a tear, a wrong jar: a SLIP. Three slips and the patient dies
## (that team loses). First organ in its jar wins; at the bell, the furthest along.

const ORGANS := ["HEART", "LIVER", "KIDNEY", "LUNG", "EYE", "SPLEEN"]
const TABLE_X := [-2.6, 2.6]
const STAGES := ["LOCATE", "INCISE", "EXTRACT", "PRESENT"]

var organ := 0
var st := [{}, {}]      # per team: stage, cuts, slips, force, win_at, spots, jars
var winner := -1
var _bars: Array = [[], []]   # per team: [bg, window, needle]
var _stage_labels: Array = []
var _spot_labels: Array = [[], []]
var _jar_labels: Array = [[], []]
var _organ_label: Label3D


func duration() -> float: return 60.0


func camera_at() -> Array: return [Vector3(0, 8.0, 6.8), Vector3(0, 0.4, 0.2)]


func surgeon(team: int) -> Node3D:
	var ps := players.filter(func(q): return q.team == team)
	return ps[0] if ps.size() > 0 else null


func patient(team: int) -> Node3D:
	var ps := players.filter(func(q): return q.team == team)
	return ps[1] if ps.size() > 1 else null


func start_points() -> Array:
	return [Vector3(TABLE_X[0], 0, 1.4), Vector3(TABLE_X[0], 0, 0), Vector3(TABLE_X[1], 0, 1.4), Vector3(TABLE_X[1], 0, 0)]


func spot_pos(team: int, k: int) -> Vector3:
	return Vector3(TABLE_X[team] - 0.9 + k * 0.9, 0, 0.95)


func jar_pos(team: int, k: int) -> Vector3:
	return Vector3(TABLE_X[team] - 0.9 + k * 0.9, 0, -1.6)


func build() -> void:
	box(Vector3(11, 0.3, 7), Vector3(0, -0.15, 0), pbr("large_floor_tiles_02", 0.6, Color(0.7, 0.75, 0.72)))
	box(Vector3(11, 3, 0.3), Vector3(0, 1.5, -2.9), pbr("white_plaster_02", 0.5, Color(0.6, 0.65, 0.62)))
	var steel := pbr("metal_plate", 1.0, Color(0.75, 0.78, 0.8))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.85, 0.75, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for team in 2:
		var x: float = TABLE_X[team]
		box(Vector3(2.4, 0.08, 0.8), Vector3(x, 0.85, 0), steel)
		for dx in [-1.0, 1.0]:
			box(Vector3(0.08, 0.85, 0.08), Vector3(x + dx, 0.42, 0), steel)
		box(Vector3(2.8, 0.1, 0.5), Vector3(x, 0.9, -2.1), pbr("wood_table_worn", 0.6))
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 3.0, 0.2)
		lamp.light_color = Color(0.9, 1.0, 0.95)
		lamp.light_energy = 2.0
		lamp.omni_range = 5
		add_child(lamp)
		for k in 3:
			pad(spot_pos(team, k), Color(0.3, 0.6, 0.5), 0.32)
			var l := label3d("", spot_pos(team, k) + Vector3(0, 0.05, 0.45), 44, Color(0.9, 1, 0.9))
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.rotation.x = -PI / 2
			_spot_labels[team].append(l)
			cylinder(0.16, 0.42, jar_pos(team, k) + Vector3(0, 1.16, -0.5), glass)
			pad(jar_pos(team, k), Color(0.5, 0.5, 0.3), 0.32)
			_jar_labels[team].append(label3d("", jar_pos(team, k) + Vector3(0, 1.8, -0.5), 40, Color(0.95, 0.9, 0.6)))
		# the gauge over the table
		var bg := StandardMaterial3D.new()
		bg.albedo_color = Color(0.1, 0.05, 0.05)
		var win := StandardMaterial3D.new()
		win.albedo_color = Color(0.2, 0.9, 0.3)
		win.emission_enabled = true
		win.emission = Color(0.1, 0.5, 0.15)
		var nd := StandardMaterial3D.new()
		nd.albedo_color = Color(1, 0.9, 0.8)
		nd.emission_enabled = true
		nd.emission = Color(1, 0.9, 0.8)
		_bars[team] = [box(Vector3(2.2, 0.18, 0.05), Vector3(x, 2.3, 0), bg), box(Vector3(0.4, 0.2, 0.06), Vector3(x, 2.3, 0.01), win), box(Vector3(0.05, 0.3, 0.07), Vector3(x, 2.3, 0.02), nd)]
		_stage_labels.append(label3d("", Vector3(x, 3.1, 0.3), 44, Color(0.95, 0.85, 0.5)))
	_organ_label = label3d("", Vector3(0, 2.6, -1.5), 80, Color(0.9, 0.15, 0.1))
	if multiplayer.is_server():
		organ = rng.randi() % ORGANS.size()
		for team in 2:
			st[team] = {"stage": 0, "cuts": 0, "slips": 0, "force": 0.0, "win": rng.randf_range(0.2, 0.8),
				"spots": _three(organ), "jars": _three(organ), "held": false, "seed": rng.randf() * 10.0}


## three organ names, one of them the one wanted, shuffled
func _three(want: int) -> Array:
	var o := [want]
	while o.size() < 3:
		var k := rng.randi() % ORGANS.size()
		if not k in o:
			o.append(k)
	o.shuffle()
	return o


func needle(team: int) -> float:
	# ping-pong across the gauge, 0..1
	var s: float = st[team].get("seed", 0.0)
	var v := fmod((t + s) * 0.9, 2.0)
	return v if v < 1.0 else 2.0 - v


func window_w(team: int) -> float:
	var pt := patient(team)
	var still: bool = pt != null and not pt.out and pt.holding
	return 0.2 if still else 0.1


func speed_of(p: Node3D) -> float:
	return 0.0 if p == patient(p.team) else 1.0


func height_at(p: Node3D, _pos: Vector3) -> float:
	return 0.95 if p == patient(p.team) else 0.0


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func clamp_pos(p: Node3D, pos: Vector3) -> Vector3:
	if p == patient(p.team):
		return Vector3(TABLE_X[p.team], pos.y, 0)
	var x: float = TABLE_X[p.team]
	pos.x = clampf(pos.x, x - 1.6, x + 1.6)
	pos.z = clampf(pos.z, -1.9, 2.6)
	if absf(pos.z) < 0.6 and absf(pos.x - x) < 1.3:
		pos.z = 0.6 if pos.z >= 0 else -0.6
	return pos


func on_action(p: Node3D) -> bool:
	if p == surgeon(p.team):
		send(_act_request.bind(p.info.player_id))
		if multiplayer.is_server():
			_act_request(p.info.player_id)
	return true


func action_cooldown(_p: Node3D) -> float:
	return 0.25


@rpc("any_peer") func _act_request(id: int) -> void:
	if not multiplayer.is_server() or winner >= 0 or not started:
		return
	var team := -1
	for k in 2:
		var s := surgeon(k)
		if s and s.info.player_id == id:
			team = k
	if team < 0:
		return
	var p := surgeon(team)
	var d: Dictionary = st[team]
	match d.stage:
		0:
			var k := station_of(p, [spot_pos(team, 0), spot_pos(team, 1), spot_pos(team, 2)], 0.35)
			if k < 0:
				return
			if d.spots[k] == organ:
				_next_stage(team)
			else:
				_slip(team)
		1:
			var n := needle(team)
			if absf(n - d.win) <= window_w(team) / 2.0:
				d.cuts += 1
				d.win = rng.randf_range(0.15, 0.85)
				lobby.broadcast(_client_cut.bind(team))
				_client_cut(team)
				if d.cuts >= 3:
					_next_stage(team)
			else:
				_slip(team)
		3:
			var k := station_of(p, [jar_pos(team, 0), jar_pos(team, 1), jar_pos(team, 2)], 0.35)
			if k < 0:
				return
			if d.jars[k] == organ:
				winner = team
				d.stage = 4
				banner("IN THE JAR", 2.0)
			else:
				_slip(team)


func _next_stage(team: int) -> void:
	st[team].stage += 1
	st[team].force = 0.0
	sfx(PICKUP, -4.0)


func _slip(team: int) -> void:
	st[team].slips += 1
	st[team].force = 0.0
	lobby.broadcast(_client_slip.bind(team))
	_client_slip(team)
	if st[team].slips >= 3:
		var pt := patient(team)
		if pt and not pt.out:
			kill(pt, "saw")
		winner = 1 - team


@rpc func _client_cut(team: int) -> void:
	var pt := patient(team)
	if pt:
		DeathFx.spray(self, pt.position + Vector3(0, 0.3, 0), Vector3(0, 1, 0), 8)
	sfx(SQUISH[1], -8.0)


@rpc func _client_slip(team: int) -> void:
	var pt := patient(team)
	if pt:
		DeathFx.spray(self, pt.position + Vector3(0, 0.3, 0), Vector3(0, 1, 0.3), 25)
		pt._act("hit", 0.6)
	sfx(SQUISH[2], -2.0)


func server_tick(dt: float) -> void:
	if winner >= 0:
		return
	for team in 2:
		var d: Dictionary = st[team]
		if d.stage != 2:
			continue
		var s := surgeon(team)
		var pt := patient(team)
		var shaky: bool = pt == null or pt.out or not pt.holding
		if s.holding:
			d.force += dt * (0.55 + (rng.randf_range(-0.6, 0.9) if shaky else 0.0))
			d.held = true
			if d.force > 1.0:
				banner("IT TORE", 1.0)
				_slip(team)
				d.held = false
		elif d.held:
			d.held = false
			if d.force >= 0.62 and d.force <= 0.88:
				_next_stage(team)
			else:
				d.force = 0.0


func over() -> bool:
	return winner >= 0


func winner_team() -> int:
	if winner >= 0:
		return winner
	var a: int = st[0].get("stage", 0) * 10 - st[0].get("slips", 0)
	var b: int = st[1].get("stage", 0) * 10 - st[1].get("slips", 0)
	return -1 if a == b else (0 if a > b else 1)


func hz_state() -> Array:
	return [organ, st.duplicate(true), winner]


func apply_hz(s: Array) -> void:
	organ = s[0]
	st = s[1]
	winner = s[2]


func client_tick(_dt: float) -> void:
	if st[0].is_empty():
		return
	_organ_label.text = "THE " + ORGANS[organ]
	for team in 2:
		var d: Dictionary = st[team]
		var stage: int = d.stage
		var pt := patient(team)
		if pt and pt.has_node("Model"):
			pt.get_node("Model").rotation = Vector3(-PI / 2, 0, 0)
			pt.rotation.y = PI / 2
		_stage_labels[team].text = ("DONE" if stage >= 4 else STAGES[stage]) + "   SLIPS %d/3" % d.slips
		for k in 3:
			_spot_labels[team][k].text = ORGANS[d.spots[k]] if stage == 0 else ""
			_jar_labels[team][k].text = ORGANS[d.jars[k]] if stage == 3 else ""
		var x: float = TABLE_X[team]
		var bars: Array = _bars[team]
		var show := stage == 1 or stage == 2
		for b in bars:
			b.visible = show
		if stage == 1:
			bars[1].scale.x = window_w(team) / 0.4
			bars[1].position.x = x - 1.1 + d.win * 2.2
			bars[2].position.x = x - 1.1 + needle(team) * 2.2
		elif stage == 2:
			bars[1].scale.x = 0.26 * 2.2 / 0.4
			bars[1].position.x = x - 1.1 + 0.75 * 2.2
			bars[2].position.x = x - 1.1 + clampf(d.force, 0, 1) * 2.2


func ai(p: Node3D, _dt: float) -> Dictionary:
	if st[p.team].is_empty():
		return {}
	var team: int = p.team
	var d: Dictionary = st[team]
	if p == patient(team):
		# keep still, mostly; a nervous patient twitches
		return {"hold": rng.randf() > [0.15, 0.07, 0.02][clampi(p.ai_difficulty, 0, 2)]}
	var err: float = [0.25, 0.12, 0.05][clampi(p.ai_difficulty, 0, 2)]
	match d.stage:
		0:
			var k: int = d.spots.find(organ)
			if not p.data.has("pick"):
				p.data["pick"] = k if rng.randf() > err else (k + 1) % 3
			var target := spot_pos(team, p.data["pick"])
			var there := station_of(p, [target], 0.3) == 0
			return {"dir": toward(p, target, 0.05), "push": there and rng.randf() < 0.1}
		1:
			p.data.erase("pick")
			var n := needle(team)
			var aim: float = window_w(team) * (0.3 + err)
			return {"dir": Vector2.ZERO, "push": absf(n - d.win) < aim and rng.randf() < 0.5}
		2:
			if not p.data.has("stop"):
				p.data["stop"] = 0.75 + rng.randf_range(-0.2, 0.2) * (err * 4.0)
			var go: bool = d.force < p.data["stop"]
			if not go:
				p.data.erase("stop")
			return {"dir": Vector2.ZERO, "hold": go}
		3:
			var k: int = d.jars.find(organ)
			if not p.data.has("jar"):
				p.data["jar"] = k if rng.randf() > err else (k + 2) % 3
			var target := jar_pos(team, p.data["jar"])
			var there := station_of(p, [target], 0.3) == 0
			if there and rng.randf() < 0.1:
				var r := {"dir": Vector2.ZERO, "push": true}
				p.data.erase("jar")
				return r
			return {"dir": toward(p, target, 0.05)}
	return {}


func score_text(id: int) -> String:
	for p in players:
		if p.info.player_id == id:
			return "PATIENT" if p == patient(p.team) else "SURGEON"
	return ""
