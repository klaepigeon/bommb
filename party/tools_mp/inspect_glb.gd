extends SceneTree
## Prints a model's node tree and its animations: godot --headless -s res://tools_mp/inspect_glb.gd -- res://path.glb
func _init() -> void:
	var path: String = OS.get_cmdline_user_args()[0]
	var n: Node = load(path).instantiate()
	_walk(n, 0)
	for ap in n.find_children("*", "AnimationPlayer", true, false):
		var names: PackedStringArray = (ap as AnimationPlayer).get_animation_list()
		print("ANIMS ", names.size(), ": ", ", ".join(names))
	quit()

func _walk(n: Node, d: int) -> void:
	if d < 4:
		print("  ".repeat(d), n.name, " (", n.get_class(), ")")
	for c in n.get_children():
		_walk(c, d + 1)
