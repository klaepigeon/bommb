extends SceneTree
## The PC build's people at PlayStation budgets (assets/people_psx), on the PS1 shader, on the
## low-res dithered screen, lit by one lamp with a real shadow: front, faces, three-quarter.
##   xvfb-run godot --rendering-driver vulkan --path . -s tools/psx_people_view.gd -- out=<dir>
var out := "user://psx_people"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var root3 := Node3D.new(); root.add_child(root3)
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; root3.add_child(we)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.03, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.35, 0.36, 0.42); e.ambient_light_energy = 0.5
	PCLook.apply(e, {"vfog": false})
	var floor := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(8, 8); floor.mesh = pm
	floor.material_override = Tex.mat("parquet", 1.4, {"world_uv": true}); root3.add_child(floor)
	var key := OmniLight3D.new(); key.light_color = Color("ffd2a0"); key.light_energy = 3.0; key.omni_range = 9; key.shadow_enabled = true
	root3.add_child(key); key.position = Vector3(1.2, 2.5, 1.8)
	var x := -0.5
	for n in ["kurt", "marta"]:
		var s: PackedScene = load("res://assets/people_psx/%s.glb" % n)
		var p := s.instantiate(); root3.add_child(p); p.position = Vector3(x, 0, 0)
		PSXPerson.dress(p)
		x += 1.0
	printerr("PEOPLE OK"); PCLook.screen(root3)
	var cam := Camera3D.new(); root3.add_child(cam); cam.fov = 40
	for v in [["front", Vector3(0, 1.0, 4.2), Vector3(0, 0.95, 0)], ["faces", Vector3(0.0, 1.55, 1.6), Vector3(0, 1.5, 0)], ["three", Vector3(2.4, 1.4, 2.6), Vector3(0, 0.9, 0)]]:
		cam.position = v[1]; cam.look_at(v[2]); printerr("VIEW ", v[0])
		for i in 12: await process_frame
		root.get_viewport().get_texture().get_image().save_png(out.path_join(v[0] + ".png"))
	quit()
