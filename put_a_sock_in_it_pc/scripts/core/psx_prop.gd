class_name PSXProp
## A prop at PlayStation budget (assets/psx_props/<name>/: a few hundred triangles and one
## 32-64 px page; tools/assets/psx_model.py, or CC0 PSX props from OpenGameArt) put on the PS1
## shader. make() loads <name>.glb, .obj or .fbx.

static func make(name: String, opts := {}) -> Node3D:
	var base := "res://assets/psx_props/%s/%s" % [name, name]
	var n: Node3D
	for ext in ["glb", "fbx"]:
		if ResourceLoader.exists(base + "." + ext):
			n = (load(base + "." + ext) as PackedScene).instantiate(); break
	if n == null and ResourceLoader.exists(base + ".obj"):
		var mi := MeshInstance3D.new(); mi.mesh = load(base + ".obj"); n = Node3D.new(); n.add_child(mi)
	if n == null: return null
	n.name = name
	# (FBX files bring their author's camera and lamps along)
	for x in n.find_children("*", "Camera3D", true, false) + n.find_children("*", "Light3D", true, false):
		x.get_parent().remove_child(x); x.free()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var sm := ShaderMaterial.new(); sm.shader = Tex.PS1_DOUBLE if opts.get("double", false) else Tex.PS1
			sm.set_shader_parameter("albedo_tex", src.albedo_texture if src else null)
			if src and src.albedo_texture == null: sm.set_shader_parameter("albedo_color", src.albedo_color)
			sm.set_shader_parameter("affine", Tex.AFFINE)
			if opts.has("tint"): sm.set_shader_parameter("albedo_color", opts.tint)
			m.set_surface_override_material(i, sm)
	return n

static func bounds(n: Node3D) -> AABB:
	var ab := AABB(); var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var t := n.global_transform.affine_inverse() * m.global_transform if n.is_inside_tree() else m.transform
		var b := t * m.get_aabb()
		ab = b if first else ab.merge(b); first = false
	return ab

static func tris(n: Node3D) -> int:
	var t := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			t += (idx.size() if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t
