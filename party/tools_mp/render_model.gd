extends Node
## Renders a model to a PNG: -- --model=res://... --out=file.png [--dist=2.5]
func _ready() -> void:
	var model := ""
	var out := "user://model.png"
	var dist := 2.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="): model = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--dist="): dist = float(a.substr(7))
	var vp := SubViewport.new()
	vp.size = Vector2i(800, 600)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var m: Node3D = load(model).instantiate()
	vp.add_child(m)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.position = Vector3(dist * 0.7, dist * 0.6, dist * 0.7)
	cam.look_at(Vector3(0, 0.2, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 30, 0)
	vp.add_child(l)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.15, 0.12, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.5, 0.5)
	we.environment = e
	vp.add_child(we)
	for i in 8:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out)
	get_tree().quit()
