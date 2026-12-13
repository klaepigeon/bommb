extends Node
## Builds the MEAT PARTY meat puppets as Super Tux Party character plugins
## (plugins/characters/<Name>/character.tscn + icon.png + splash.png) from Quaternius's CC0
## Universal Animation Library mannequins. Run with a display (it renders the icons):
##   xvfb-run godot --rendering-driver opengl3 res://tools_mp/make_puppets.tscn

const UAL1 := "res://assets_mp/quaternius/ual/AnimationLibrary_Godot_Standard.glb"   # male mesh + 46 anims, skeleton at Rig/
const UAL2 := "res://assets_mp/quaternius/ual/UAL2_Standard.glb"                     # 43 anims, skeleton at Armature/
const FEMALE := "res://assets_mp/quaternius/ual/Mannequin_F.glb"                     # female mesh, skeleton at Armature/
const OUT := "res://assets_mp/quaternius/"
const HEIGHT := 1.05   # board-sized, like Super Tux Party's characters

## Super Tux Party's animation names (and MEAT PARTY's extras) -> [library, source animation, loops]
const MAP := {
	"idle": [1, "Idle", true], "walk": [1, "Walk", true], "run": [1, "Jog_Fwd", true], "sprint": [1, "Sprint", true],
	"punch": [1, "Punch_Jab", false], "kick": [1, "Push", false], "jump": [1, "Jump", false], "happy": [1, "Dance", true],
	"sad": [1, "Crouch_Idle", true], "stun": [1, "Hit_Head", false], "carry": [1, "Walk", true], "run-carry": [1, "Jog_Fwd", true],
	"death": [1, "Death01", false], "hit": [1, "Hit_Chest", false], "knockback": [1, "Hit_Chest", false],
	"sit": [1, "Sitting_Idle", true], "talk": [1, "Idle_Talking", true], "interact": [1, "Interact", false], "pickup": [1, "PickUp_Table", false],
	"crouch": [1, "Crouch_Idle", true], "swim": [1, "Swim_Fwd", true], "roll": [1, "Roll", false], "throw": [1, "Spell_Simple_Shoot", false],
	"get_up": [1, "Jump_Land", false], "yes": [1, "Interact", false], "consume": [1, "Interact", false], "slide": [1, "Roll", false],
	"fix": [1, "Fixing_Kneeling", true], "sword": [1, "Sword_Attack", false], "aim": [1, "Pistol_Aim_Neutral", true], "shoot": [1, "Pistol_Shoot", false],
}
## (the second library and the female mannequin are on another skeleton: they come in once
## they're retargeted through a BoneMap; until then everyone is on the first rig)

## The four puppets: name, mesh, meat (dark, mid, fat), build (width, height)
const PUPPETS := [
	["Ham", "male", Color("7a1420"), Color("d9707a"), Color("f2d2c6"), Vector2(1.05, 1.0)],
	["Gristle", "male", Color("8a5a50"), Color("e0b4a4"), Color("fbefe2"), Vector2(0.82, 1.1)],
	["Offal", "male", Color("3a0812"), Color("8c2234"), Color("c98a8a"), Vector2(1.0, 0.95)],
	["Brisket", "male", Color("4a1c10"), Color("a0503a"), Color("e8c0a0"), Vector2(1.25, 0.9)],
]


func _ready() -> void:
	var libs := {"Rig": _library("Rig")}
	for skel in libs:
		ResourceSaver.save(libs[skel], OUT + "puppet_anims_%s.res" % skel.to_lower())
	for p in PUPPETS:
		await _make(p, libs)
	print("PUPPETS DONE")
	get_tree().quit()


## Every animation renamed and re-pathed onto one skeleton path (the mesh's).
func _library(skel_root: String) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var src := {1: load(UAL1).instantiate().get_node("AnimationPlayer")}
	for target in MAP:
		var m: Array = MAP[target]
		var ap: AnimationPlayer = src[m[0]]
		if not ap.has_animation(m[1]):
			push_warning("missing " + m[1])
			continue
		var a: Animation = ap.get_animation(m[1]).duplicate(true)
		for i in a.get_track_count():
			var path := str(a.track_get_path(i))
			for pre in ["Rig/", "Armature/"]:
				if path.begins_with(pre):
					path = skel_root + "/" + path.substr(pre.length())
			a.track_set_path(i, NodePath(path))
		a.loop_mode = Animation.LOOP_LINEAR if m[2] else Animation.LOOP_NONE
		lib.add_animation(target, a)
		# Super Tux Party's own scenes use both "walk" and "Walk"
		lib.add_animation(target.capitalize().replace(" ", "-"), a)
	return lib


func _meat(dark: Color, mid: Color, fat: Color, seed_v: int) -> StandardMaterial3D:
	var fn := FastNoiseLite.new()
	fn.seed = seed_v
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	var g := Gradient.new()
	g.colors = PackedColorArray([dark, mid, mid.lerp(dark, 0.2), fat, mid])
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.62, 0.7, 0.78])
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = fn
	nt.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_texture = nt
	m.uv1_triplanar = true          # the mannequin's UVs aren't laid out for a texture like this
	m.uv1_scale = Vector3(1.5, 1.5, 1.5)
	m.roughness = 0.38
	m.metallic_specular = 0.7
	m.rim_enabled = true
	m.rim = 0.25
	return m


func _make(p: Array, libs: Dictionary) -> void:
	var pname: String = p[0]
	var dir := "res://plugins/characters/%s/" % pname
	DirAccess.make_dir_recursive_absolute(dir)
	var root := Node3D.new()
	root.name = pname
	root.set_script(load("res://common/scripts/character.gd"))
	var model: Node3D = load(UAL1 if p[1] == "male" else FEMALE).instantiate()
	model.name = "Model"
	root.add_child(model)
	model.owner = root
	var skel_root := "Rig" if p[1] == "male" else "Armature"
	# size it for the board
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var h := mesh.get_aabb().size.y
	var k := HEIGHT / maxf(0.01, h)
	var build: Vector2 = p[5]
	model.scale = Vector3(k * build.x, k * build.y, k * build.x)
	# the meat
	var mat := _meat(p[2], p[3], p[4], pname.hash())
	ResourceSaver.save(mat, dir + "meat.tres")
	mesh.material_override = load(dir + "meat.tres")
	# changes inside an imported model are only saved if the instance is editable
	root.set_editable_instance(model, true)
	# animations: our own player, aimed at the model
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.owner = root
	ap.root_node = NodePath("../Model")
	ap.add_animation_library("", load(OUT + "puppet_anims_%s.res" % skel_root.to_lower()))
	ap.autoplay = "idle"
	# collision, as Super Tux Party's characters have it
	var shape := CollisionShape3D.new()
	shape.name = "Shape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = HEIGHT
	shape.shape = cap
	shape.position = Vector3(0, HEIGHT / 2.0, 0)
	root.add_child(shape)
	shape.owner = root
	root.set("animations", NodePath("AnimationPlayer"))
	root.set("collision_shape", NodePath("Shape3D"))
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, dir + "character.tscn")
	# portraits: rendered from the puppet itself
	await _portrait(dir, root.duplicate(), 0.55, "icon.png")
	await _portrait(dir, root.duplicate(), 1.4, "splash.png")
	root.queue_free()
	print("made ", pname)


func _portrait(dir: String, who: Node3D, dist: float, file: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(who)
	var ap: AnimationPlayer = who.get_node("AnimationPlayer")
	ap.play("happy" if file == "splash.png" else "idle")
	ap.seek(0.6, true)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var look_y := HEIGHT * (0.82 if file == "icon.png" else 0.5)
	cam.position = Vector3(0.25 * dist, look_y + 0.05, dist)
	cam.look_at(Vector3(0, look_y, 0))
	cam.fov = 40.0
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.6
	vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 1.5, -1.0)
	rim.light_color = Color(1.0, 0.4, 0.35)
	rim.light_energy = 2.0
	rim.omni_range = 5.0
	vp.add_child(rim)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.42, 0.42)
	env.environment = e
	vp.add_child(env)
	for i in 6:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(ProjectSettings.globalize_path(dir + file))
	vp.queue_free()
