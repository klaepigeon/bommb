extends SceneTree
func _init() -> void:
	for path in OS.get_cmdline_user_args():
		var n: Node = load(path).instantiate()
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var names := []
		for i in sk.get_bone_count():
			names.append(sk.get_bone_name(i))
		print("BONES ", path.get_file(), " ", sk.get_path(), " ", names.size(), ": ", ", ".join(names.slice(0, 12)))
		var ap = n.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			var a: Animation = ap[0].get_animation(ap[0].get_animation_list()[1])
			print("TRACKS ", a.track_get_path(0), " | ", a.track_get_path(3))
	quit()
