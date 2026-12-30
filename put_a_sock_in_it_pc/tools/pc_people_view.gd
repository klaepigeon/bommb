extends SceneTree
## The PC build's MakeHuman people, lit like a room (Forward+): front and three-quarter.
##   xvfb-run godot --path . -s tools/pc_people_view.gd -- out=<dir>
var out := "user://pc_people"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var root3 := Node3D.new(); root.add_child(root3)
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; root3.add_child(we)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.05, 0.05, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.3, 0.32, 0.36); e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var key := OmniLight3D.new(); key.light_color = Color("ffd2a0"); key.light_energy = 4.0; key.omni_range = 10; key.shadow_enabled = true
	root3.add_child(key); key.position = Vector3(1.4, 2.4, 2.0)
	var rim := OmniLight3D.new(); rim.light_color = Color("8fa8c8"); rim.light_energy = 2.0; rim.omni_range = 8
	root3.add_child(rim); rim.position = Vector3(-1.8, 2.0, -1.5)
	var x := -0.5
	for n in ["kurt", "marta"]:
		var s: PackedScene = load("res://assets/people_pc/%s.glb" % n)
		var p := s.instantiate(); root3.add_child(p); p.position = Vector3(x, 0, 0)
		x += 1.0
	var cam := Camera3D.new(); root3.add_child(cam); cam.fov = 40
	for v in [["front", Vector3(0, 1.0, 4.2), Vector3(0, 0.95, 0)], ["faces", Vector3(0.0, 1.55, 1.6), Vector3(0, 1.5, 0)], ["three", Vector3(2.4, 1.4, 2.6), Vector3(0, 0.9, 0)]]:
		cam.position = v[1]; cam.look_at(v[2])
		for i in 12: await process_frame
		root.get_viewport().get_texture().get_image().save_png(out.path_join(v[0] + ".png"))
	quit()
