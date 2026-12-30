extends SceneTree
## Every PlayStation-budget prop (assets/psx_props/<name>/<name>.glb, .obj or .fbx) on the PS1
## shader and screen, in a grid under one lamp, with its triangle count.
##   xvfb-run godot --rendering-driver vulkan --path . -s tools/psx_props_view.gd -- out=<dir>
var out := "user://psx_props"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var root3 := Node3D.new(); root.add_child(root3)
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; root3.add_child(we)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.08, 0.08, 0.1)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.5, 0.55); e.ambient_light_energy = 0.45
	PCLook.apply(e, {"vfog": false})
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.light_energy = 0.8; sun.shadow_enabled = true
	root3.add_child(sun)
	var names: Array = []
	for d in DirAccess.get_directories_at("res://assets/psx_props"): names.append(d)
	names.sort()
	var cols := 8
	var i := 0
	for n in names:
		var p := PSXProp.make(n)
		if p == null: continue
		root3.add_child(p)
		var ab := PSXProp.bounds(p)
		var s := 1.4 / maxf(0.05, maxf(ab.size.x, maxf(ab.size.y, ab.size.z)))
		p.scale = Vector3.ONE * s
		p.position = Vector3((i % cols) * 2.0, -ab.position.y * s, (i / cols) * 2.2) - Vector3(ab.get_center().x, 0, ab.get_center().z) * s
		var l := Label3D.new(); l.text = "%s %d" % [n, PSXProp.tris(p)]; l.font_size = 40; l.pixel_size = 0.004
		l.position = Vector3((i % cols) * 2.0, -0.15, (i / cols) * 2.2 + 0.8); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root3.add_child(l)
		i += 1
	var cam := Camera3D.new(); root3.add_child(cam); cam.fov = 50
	var rows := int(ceil(i / float(cols)))
	cam.look_at_from_position(Vector3(cols - 1.0, 6.0 + rows * 1.6, rows * 2.2 + 4.5), Vector3(cols - 1.0, 0, rows * 1.1 - 0.5))
	for k in 12: await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.path_join("props.png"))
	quit()
