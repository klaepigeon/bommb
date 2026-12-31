class_name MeatBoard
extends Node3D
## What every MEAT PARTY board shares: the host's announcements, deaths and ghosts.
## A board extends this, calls _meat_ready() from _ready(), and calls _death(player, how)
## from its events ("shot", "machine", "fall" or anything else for a plain death).

const HOST := "CONTEXT_SPEAKER_SARA"
const HOST_ICON := "res://common/scenes/board_logic/controller/icons/sara.png"

const PH := "res://assets_mp/polyhaven/"

var rng := RandomNumberGenerator.new()
var _mats := {}


func _meat_ready() -> void:
	rng.randomize()
	if multiplayer.is_server():
		get_tree().create_timer(1.5).timeout.connect(_show_ghosts)


## a Poly Haven texture as a world-space triplanar material (no UVs needed)
func _pbr(id: String, scale := 1.0) -> StandardMaterial3D:
	var key := "%s@%s" % [id, scale]
	if _mats.has(key):
		return _mats[key]
	var base := PH + "textures/%s/%s_" % [id, id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(base + "diff_1k.jpg")
	if ResourceLoader.exists(base + "nor_gl_1k.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(base + "nor_gl_1k.jpg")
	if ResourceLoader.exists(base + "rough_1k.jpg"):
		m.roughness_texture = load(base + "rough_1k.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	_mats[key] = m
	return m


## the board's look: the controller's camera carries its own environment, which would win
## over a WorldEnvironment, so the board's goes on the camera too
func _use_environment(e: Environment) -> void:
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var cam: Camera3D = get_node_or_null("Controller/Camera3D")
	if cam:
		cam.environment = e


func _play_music(path: String, volume_db := -8.0) -> void:
	var ap := AudioStreamPlayer.new()
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	ap.stream = s
	ap.volume_db = volume_db
	ap.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	ap.autoplay = true
	add_child(ap)


## the host announces; it is a plain line on screen (the Caller doesn't talk)
func _say(player: Node3D, text: String) -> void:
	var dlg = $Controller.get_node("Screen/SpeechDialog")
	dlg.show_dialog(HOST, HOST_ICON, text, player.info.player_id, {"player": player.info.name})
	await dlg.dialog_finished


# --- the Cage (red squares) ----------------------------------------------------------
## A punishment square. The Caller doesn't decide: the Cage does. His head of dice spins
## and whatever comes up is what happens. Mostly it hurts; once in a while it kills.

const PUNISHMENTS := [
	["a broken finger", "-2 to the next two rolls"],
	["the collection plate", "TEETH"],
	["a dose of something", "-1 to the next three rolls"],
	["the drain", "TEETH, to whoever's last"],
	["the Cage's favourite", "death"],
]


func punish(player: Node3D) -> void:
	var r := rng.randi_range(0, 99)
	var k := 0 if r < 25 else (1 if r < 55 else (2 if r < 75 else (3 if r < 92 else 4)))
	$Controller.lobby.broadcast(_client_cage.bind(player.info.player_id, k))
	await _client_cage(player.info.player_id, k)
	match k:
		0:
			player.add_roll_modifier(-2, 2)
			await _say(player, "THE CAGE: %s. {player}'s next two rolls are 2 short." % PUNISHMENTS[k][0].to_upper())
		1:
			var n := mini(player.cookies, 4 + $Controller.lobby.turn / 3)
			player.cookies -= n
			await _say(player, "THE CAGE: THE COLLECTION PLATE. {player} puts in %d TEETH." % n)
		2:
			player.add_roll_modifier(-1, 3)
			await _say(player, "THE CAGE: A DOSE OF SOMETHING. {player} feels slow for three rolls.")
		3:
			var last: Node3D = null
			for p in $Controller.players:
				if p != player and (last == null or p.cookies < last.cookies):
					last = p
			var n := mini(player.cookies, 5)
			player.cookies -= n
			if last:
				last.cookies += n
			await _say(player, "THE CAGE: THE DRAIN. %d of {player}'s TEETH go to %s." % [n, last.info.name if last else "nobody"])
		4:
			await _say(player, "THE CAGE: ITS FAVOURITE. {player} doesn't get up.")
			await _death(player, "cage")


## the dice tumble over the player for a moment before the Cage decides
@rpc func _client_cage(id: int, k: int) -> void:
	var p: Node3D = $Controller.get_player_by_player_id(id)
	if p == null:
		return
	var dice := []
	for i in 9:
		var d := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * 0.22
		d.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.88, 0.78)
		m.emission_enabled = true
		m.emission = Color(0.4, 0.05, 0.02) * (2.0 if k == 4 else 0.6)
		d.material_override = m
		add_child(d)
		d.global_position = p.global_position + Vector3(0, 2.2, 0)
		dice.append(d)
	var tw := create_tween().set_parallel()
	for i in dice.size():
		var a := TAU * i / dice.size()
		tw.tween_property(dice[i], "global_position", p.global_position + Vector3(cos(a) * 0.9, 1.4 + 0.4 * sin(a * 3.0), sin(a) * 0.9), 0.5)
		tw.tween_property(dice[i], "rotation", Vector3(rng.randf() * 12, rng.randf() * 12, rng.randf() * 12), 1.4)
	await get_tree().create_timer(1.4).timeout
	var tw2 := create_tween().set_parallel()
	for d in dice:
		tw2.tween_property(d, "global_position", p.global_position + Vector3(0, 0.3, 0), 0.25)
		tw2.tween_property(d, "scale", Vector3.ONE * 0.01, 0.25)
	await tw2.finished
	for d in dice:
		d.queue_free()
	var model: Node3D = p.get_node_or_null("Model")
	if model and model.has_method("play_animation") and k != 4:
		model.play_animation("hit")


# --- deaths and ghosts --------------------------------------------------------------
# The dead stay on the board as ghosts. A ghost doesn't roll: on its turn it scavenges,
# haunts the leader, or, once it has enough TEETH, buys its way back into a body. The
# resurrection squares bring one back for free. The list lives on the lobby, which
# outlasts the board scene between minigames.
const COME_BACK := 15
const GHOST_TINT := Color(0.35, 1.0, 0.45)


func _ghosts() -> Dictionary:
	var lobby: Node = $Controller.lobby
	if not lobby.has_meta("mp_ghosts"):
		lobby.set_meta("mp_ghosts", {})
	return lobby.get_meta("mp_ghosts")


func is_ghost(player: Node3D) -> bool:
	return _ghosts().has(player.info.player_id)


## the controller asks this at the start of each turn
func takes_turn(player: Node3D) -> bool:
	return is_ghost(player)


func special_turn(player: Node3D) -> void:
	$Controller.camera_focus = player
	_show_ghosts()
	var ctl = $Controller
	if player.cookies >= COME_BACK:
		if await ctl.ask_yes_no("The ghost of {player} has %d TEETH. Pay %d to climb back into a body?" % [player.cookies, COME_BACK], {"player": player.info.name}):
			player.cookies -= COME_BACK
			await _revive(player, "{player} pays the toll and crawls back into the meat at the start.")
			return
	var leader: Node3D = null
	for p in ctl.players:
		if p != player and not is_ghost(p) and (leader == null or p.cookies > leader.cookies):
			leader = p
	if leader != null and leader.cookies > 0 and await ctl.ask_yes_no("Haunt %s? (No: scavenge the floor for TEETH.)" % leader.info.name):
		var k := mini(rng.randi_range(2, 5), leader.cookies)
		leader.cookies -= k
		player.cookies += k
		$Controller.lobby.broadcast(_client_haunt.bind(leader.info.player_id))
		_client_haunt(leader.info.player_id)
		await _say(player, "Something cold breathes on %s. %d TEETH fall out of their mouth and the ghost of {player} takes them." % [leader.info.name, k])
	else:
		var k := rng.randi_range(2, 4)
		player.cookies += k
		await _say(player, "The ghost of {player} drifts through the park and finds %d TEETH in the dirt." % k)


func _death(player: Node3D, how: String) -> void:
	var id: int = player.info.player_id
	$Controller.lobby.broadcast(_client_death.bind(id, how))
	await _client_death(id, how)
	# a Lazarus Rat in the pocket dies instead
	for it in player.items:
		if it.name == "Lazarus Rat":
			player.remove_item(it)
			$Controller.lobby.broadcast(_client_get_up.bind(id))
			_client_get_up(id)
			await _say(player, "Something in {player}'s pocket squeals and goes still. The LAZARUS RAT died instead. {player} gets back up.")
			return
	player.cookies = player.cookies / 2
	_ghosts()[id] = true
	_show_ghosts()
	await _say(player, "{player} is dead. Half the TEETH are gone, and the ghost stays where it fell. Ghosts don't roll: they scavenge, they haunt, and with %d TEETH they can buy a body back." % COME_BACK)


func _revive(player: Node3D, text: String) -> void:
	_ghosts().erase(player.info.player_id)
	player.teleport_to($Nodes.get_child(0))
	_show_ghosts()
	await _say(player, text)


## everyone's ghost state, to every screen (called again whenever it changes)
func _show_ghosts() -> void:
	var ids: Array = _ghosts().keys()
	$Controller.lobby.broadcast(_client_ghosts.bind(ids))
	_client_ghosts(ids)


@rpc func _client_ghosts(ids: Array) -> void:
	for p in $Controller.players:
		var g: bool = ids.has(p.info.player_id)
		var model: Node3D = p.get_node_or_null("Model")
		if model == null:
			continue
		if g == model.has_meta("ghost"):
			continue
		if g:
			model.set_meta("ghost", true)
			var over := StandardMaterial3D.new()
			over.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			over.albedo_color = Color(GHOST_TINT, 0.7)
			for m in model.find_children("*", "GeometryInstance3D", true, false):
				m.transparency = 0.45
				m.material_overlay = over
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tw := model.create_tween().set_loops()
			tw.tween_property(model, "position:y", 0.55, 1.4).set_trans(Tween.TRANS_SINE)
			tw.tween_property(model, "position:y", 0.3, 1.4).set_trans(Tween.TRANS_SINE)
			model.set_meta("ghost_tween", tw)
			if model.has_method("play_animation"):
				model.play_animation("idle")
		else:
			model.remove_meta("ghost")
			if model.has_meta("ghost_tween"):
				(model.get_meta("ghost_tween") as Tween).kill()
				model.remove_meta("ghost_tween")
			model.position.y = 0.0
			for m in model.find_children("*", "GeometryInstance3D", true, false):
				m.transparency = 0.0
				m.material_overlay = null
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


@rpc func _client_get_up(id: int) -> void:
	var p: Node3D = $Controller.get_player_by_player_id(id)
	var model: Node3D = p.get_node_or_null("Model") if p else null
	if model and model.has_method("play_animation"):
		model.play_animation("idle")


@rpc func _client_haunt(id: int) -> void:
	var p: Node3D = $Controller.get_player_by_player_id(id)
	if p == null:
		return
	var model: Node3D = p.get_node_or_null("Model")
	if model and model.has_method("play_animation"):
		model.play_animation("hit")
		get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(model): model.play_animation("idle"))


@rpc func _client_death(id: int, how: String) -> void:
	var p: Node3D = $Controller.get_player_by_player_id(id)
	if p == null:
		return
	var model := p.get_node_or_null("Model")
	var at: Vector3 = p.position
	if how == "shot" or how == "machine":
		DeathFx.spray(self, at + Vector3(0, 0.7, 0), Vector3(0, 1, 0.3), 50)
	if how == "machine":
		DeathFx.slab(self, at, Vector3(1.0, 0.5, 1.0), Color("2c2c32"), 6.0, 0.18)
	if how == "fall":
		DeathFx.spray(self, at + Vector3(0, 0.2, 0), Vector3(0, 1, 0), 70)
	DeathFx.pool(self, at, 0.8, 1.8)
	if model and model.has_method("play_animation"):
		model.play_animation("death")
	await get_tree().create_timer(2.4).timeout
