extends Node3D
## A meat puppet dies (the board's death: the animation and DeathFx) and is photographed.
## -- --out=DIR --who=Ham --how=shot|machine|trapdoor
func _ready() -> void:
	var out := "user://death_test"
	var who := "Ham"
	var how := "shot"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--who="): who = a.substr(6)
		if a.begins_with("--how="): how = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.35, 0.33, 0.32)
	floor_mi.material_override = fm
	add_child(floor_mi)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(1.8, 1.6, 2.4)
	cam.look_at(Vector3(0, 0.4, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.07, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.4, 0.4)
	we.environment = e
	add_child(we)
	var p: Node3D = load("res://plugins/characters/%s/character.tscn" % who).instantiate()
	add_child(p)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(out + "/0_alive.png")
	# what the board's _client_death does
	if how == "shot" or how == "machine":
		DeathFx.spray(self, p.position + Vector3(0, 0.7, 0), Vector3(0, 1, 0.3), 50)
	if how == "machine":
		DeathFx.slab(self, p.position, Vector3(1.0, 0.5, 1.0), Color("2c2c32"), 6.0, 0.18)
	DeathFx.pool(self, p.position, 0.8, 1.8)
	p.play_animation("death")
	for i in [0.25, 0.8, 2.2]:
		await get_tree().create_timer(i if i == 0.25 else i - 0.25 if i == 0.8 else i - 0.8).timeout
		get_viewport().get_texture().get_image().save_png(out + "/%s_%.2f.png" % [how, i])
	get_tree().quit()
