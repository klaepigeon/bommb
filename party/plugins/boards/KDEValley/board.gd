extends MeatBoard
## ROT VALLEY: Super Tux Party's KDE Valley, reskinned. Same spaces and paths; the grass
## is dead, the path is muddy, the lake is red, the trees are bare, there are graves and
## the two dragons are old and skinned. They still fly you to the Dead Rat, but they're
## not careful about where they drop you.

signal animation_finished
signal walking_finished

enum State {
	None,
	Fly_out,
	Fly_in,
	WALK_DRAGON
}

const MUSIC := "res://assets_mp/opengameart/music/ambient-horror-track-01/ambient_horror_track01.ogg"
const GRAVES := "res://assets_mp/kenney/graveyard-kit/Models/"
const GRAVE_PROPS := ["gravestone-cross", "gravestone-bevel", "gravestone-round", "gravestone-broken",
	"gravestone-wide", "gravestone-decorative", "grave", "coffin-old", "cross-wood", "candle",
	"lantern-candle", "pumpkin-carved", "rocks", "debris", "trunk", "pine-crooked", "pine-fall-crooked"]
## one in this many dragon rides ends with the dragon letting go
const DROP_CHANCE := 0.2

var player_to_animate: Node3D
var next_space: NodeBoard
var state: int = State.None
var destination: Vector3

var dragon: Node3D
var start: Vector3
var end: Vector3
var time: float
var duration: float


func _ready() -> void:
	rng.seed = 666
	_reskin_world()
	_graveyard()
	$AudioStreamPlayer.stop()
	$AudioStreamPlayer.autoplay = false
	_play_music(MUSIC)
	_meat_ready()


func _reskin_world() -> void:
	# sky: low, bruised, overcast
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.09, 0.06, 0.07)
	ps.sky_horizon_color = Color(0.36, 0.18, 0.14)
	ps.ground_bottom_color = Color(0.05, 0.04, 0.04)
	ps.ground_horizon_color = Color(0.25, 0.13, 0.1)
	ps.sun_angle_max = 8.0
	sky.sky_material = ps
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.22, 0.13, 0.11)
	e.fog_density = 0.012
	e.glow_enabled = true
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.75
	e.adjustment_contrast = 1.1
	_use_environment(e)
	$DirectionalLight3D.light_color = Color(1.0, 0.72, 0.6)
	$DirectionalLight3D.light_energy = 0.9

	# the landscape: dead grass, mud, rock
	# matched by the texture each surface used (grass, dirt, rock)
	var by_name := {
		"grass": _pbr("forrest_ground_01", 0.25),
		"dirt": _pbr("brown_mud_leaves_01", 0.4),
		"rock": _pbr("aerial_rocks_02", 0.2),
	}
	for mi in $kdevalley2.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			var tex: Texture2D = mat.albedo_texture if mat is BaseMaterial3D else null
			var mname := tex.resource_path.get_file() if tex else ""
			for k in by_name:
				if mname.contains(k):
					mi.set_surface_override_material(i, by_name[k])

	# the lake: thick and red
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.28, 0.02, 0.03)
	water.metallic = 0.3
	water.roughness = 0.08
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color.a = 0.92
	$Water.set_surface_override_material(0, water)

	# the trees: bare and black
	var bark := _pbr("weathered_brown_planks", 0.8).duplicate()
	bark.albedo_color = Color(0.25, 0.2, 0.19)
	for t in $Decoration.get_children():
		if t is MeshInstance3D:
			t.material_override = bark
			t.scale.y *= 1.15

	# the dragons: old, skinned, wet
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.55, 0.16, 0.14)
	skin.roughness = 0.35
	skin.metallic_specular = 0.8
	for d in find_children("Dragon", "Node3D", true, false):
		for mi in d.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _rot_overlay()


func _rot_overlay() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.06, 0.05, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.3
	return m


## graves, coffins and candles scattered off the path
func _graveyard() -> void:
	var spaces: Array = $Nodes.get_children()
	var placed := 0
	var tries := 0
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for s in spaces:
		lo = Vector3(minf(lo.x, s.position.x), 0, minf(lo.z, s.position.z))
		hi = Vector3(maxf(hi.x, s.position.x), 0, maxf(hi.z, s.position.z))
	var grime := StandardMaterial3D.new()
	grime.albedo_color = Color(0.12, 0.09, 0.07, 0.6)
	grime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grime.roughness = 1.0
	while placed < 70 and tries < 2000:
		tries += 1
		var p := Vector3(rng.randf_range(lo.x - 6, hi.x + 6), 0, rng.randf_range(lo.z - 6, hi.z + 6))
		var near_space := INF
		var y := 0.0
		for s in spaces:
			var d: float = Vector2(s.position.x - p.x, s.position.z - p.z).length()
			if d < near_space:
				near_space = d
				y = s.position.y
		if near_space < 2.2 or near_space > 7.0:
			continue
		var hit := _ground_y(p)
		if is_nan(hit):
			continue
		var id: String = GRAVE_PROPS[rng.randi() % GRAVE_PROPS.size()]
		var scene: PackedScene = load(GRAVES + "GLB format/%s.glb" % id) if ResourceLoader.exists(GRAVES + "GLB format/%s.glb" % id) else null
		if scene == null:
			continue
		var n: Node3D = scene.instantiate()
		add_child(n)
		n.position = Vector3(p.x, hit, p.z)
		n.rotation.y = rng.randf() * TAU
		n.rotation.z = rng.randf_range(-0.12, 0.12)
		n.scale = Vector3.ONE * rng.randf_range(1.1, 1.8)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = grime
		placed += 1


## the landscape's height under a point (a ray down through the imported terrain)
func _ground_y(p: Vector3) -> float:
	var best := NAN
	for mi in $kdevalley2.find_children("*", "MeshInstance3D", true, false):
		var faces: PackedVector3Array = mi.get_meta("faces") if mi.has_meta("faces") else PackedVector3Array()
		if faces.is_empty():
			faces = mi.mesh.get_faces()
			var xf: Transform3D = mi.global_transform
			for i in faces.size():
				faces[i] = xf * faces[i]
			mi.set_meta("faces", faces)
		var from := p + Vector3(0, 100, 0)
		for i in range(0, faces.size(), 3):
			var r = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
			if r != null and (is_nan(best) or r.y > best):
				best = r.y
	return best


func _process(delta: float):
	match state:
		State.WALK_DRAGON:
			time += delta
			time = min(time, duration)
			dragon.position = start * (1 - time/duration) + end * (time/duration)
			if time == duration:
				start = Vector3()
				end = Vector3()
				time = 0
				duration = 0
				state = State.None
				walking_finished.emit()
		State.Fly_out:
			if player_to_animate.position.y < player_to_animate.space.position.y + 5:
				player_to_animate.position.y += 10 * delta
			else:
				state = State.Fly_in
				player_to_animate.position = next_space.position
				destination = player_to_animate.position
				player_to_animate.position += Vector3(0, 5, 0)
				$Controller.camera_focus = next_space
				next_space = null
		State.Fly_in:
			if player_to_animate.position.y > destination.y:
				player_to_animate.position.y -= 10 * delta
			else:
				player_to_animate.position = destination
				state = State.None
				player_to_animate = null
				destination = Vector3()
				animation_finished.emit()


func handle_event(player: Node3D, space: NodeBoard):
	var event_name := "KDE_VALLEY_DRAGON_NAME"
	var icon := "res://plugins/boards/KDEValley/dragons/%s_icon.png" % space.name
	var text := "KDE_VALLEY_TAKE_TO_CAKE"

	$SpeechDialog.show_accept_dialog(event_name, icon, text, player.info.player_id)
	if not await $SpeechDialog.dialog_option_taken:
		$Controller.board_continue()
		return

	var drop := rng.randf() < DROP_CHANCE
	$Controller.lobby.broadcast(_dragon_animation.bind(player.info.player_id, get_path_to(space), drop))
	await _dragon_animation(player.info.player_id, get_path_to(space), drop)


@rpc func _dragon_animation(id: int, node: String, drop: bool):
	var player = $Controller.get_player_by_player_id(id)
	var space = get_node(node)
	var dragon_anim: AnimationPlayer =\
		space.get_node("Dragon/AnimationPlayer")
	dragon_anim.play("walk")

	dragon = space.get_node("Dragon")
	var start_transform: Transform3D = dragon.transform

	start = dragon.position
	var d: Vector3 = player.position - dragon.position
	end = player.position - d.normalized() * 0.3
	var dir: Vector3 = (end - start).normalized()
	duration = (end - start).length() * 0.5
	dragon.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
	state = State.WALK_DRAGON
	await self.walking_finished

	dragon_anim.play("fly_start")

	await get_tree().create_timer(0.5).timeout
	var target_space = $Controller.get_cake_space()
	if drop:
		# it lets go somewhere along the way
		var all: Array = $Nodes.get_children().filter(func(n): return n is NodeBoard and n.is_visible_space() and n != space)
		target_space = all[rng.randi() % all.size()]
	next_space = target_space
	player_to_animate = player
	state = State.Fly_out

	$Controller.camera_focus = space

	await self.animation_finished

	dragon.transform = start_transform
	dragon_anim.play("fly_end")
	dragon = null

	if multiplayer.is_server():
		player.teleport_to(target_space)
		if drop:
			await _say(player, "Halfway there, the dragon loses interest in {player} and lets go.")
			await _death(player, "fall")
		else:
			await $Controller.buy_cake(player)
		await get_tree().create_timer(0.5).timeout
		$Controller.board_continue()
