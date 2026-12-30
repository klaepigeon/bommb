class_name PSXPerson
## A person at PlayStation budget (assets/people_psx: ~1,400 triangles, one 128 px page, a
## 53-bone rig; tools/people_pc/make_psx_people.py) put on the PS1 shader: unfiltered,
## vertex-snapped, affine. Skinning still runs on the GPU, so they move like a modern rig
## would let them, which a PS1 couldn't (the late-90s look, the newer tricks).

static func dress(person: Node, opts := {}) -> void:
	for mi in person.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			var sm := ShaderMaterial.new(); sm.shader = Tex.PS1
			sm.set_shader_parameter("albedo_tex", src.albedo_texture if src else null)
			sm.set_shader_parameter("affine", Tex.AFFINE)
			if opts.has("tint"): sm.set_shader_parameter("albedo_color", opts.tint)
			m.set_surface_override_material(i, sm)

## Loads and dresses a person by name.
static func make(name: String, opts := {}) -> Node3D:
	var p: Node3D = (load("res://assets/people_psx/%s.glb" % name) as PackedScene).instantiate()
	dress(p, opts)
	return p
