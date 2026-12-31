extends SceneTree
## Lists flat47.glb's nodes: room, centre, size, triangles, texture, extras kind (for dressing).
func _initialize() -> void:
	var lv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/flat47/level.json"))
	var n: Node3D = (load("res://assets/flat47/flat47.glb") as PackedScene).instantiate()
	root.add_child(n)
	await process_frame
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var ab := m.global_transform * m.get_aabb()
		var c := ab.get_center()
		var room := "?"
		for r in lv.rooms:
			var b = lv.rooms[r]
			if c.x >= b.x0 and c.x <= b.x1 and c.z >= b.z0 and c.z <= b.z1: room = r
		var mat := m.mesh.surface_get_material(0) as BaseMaterial3D
		var tex := (mat.albedo_texture.resource_path.get_file() if mat and mat.albedo_texture else "-") if mat else "-"
		if tex == "": tex = str(mat.albedo_texture.resource_name) if mat and mat.albedo_texture else "-"
		var kind = m.get_meta("extras", {}).get("kind", "") if m.has_meta("extras") else ""
		if m.get_parent() and m.get_parent().has_meta("extras"): kind = m.get_parent().get_meta("extras").get("kind", kind)
		var t := 0
		for i in m.mesh.get_surface_count(): t += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("N|%s|%s|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%d|%s|%s" % [m.name, room, c.x, c.y, c.z, ab.size.x, ab.size.y, ab.size.z, t, tex, kind])
	quit()
