extends Node
## A board from above (no match): -- --board=KDEValley --out=FILE.png
func _ready() -> void:
	var board := "KDEValley"
	var out := "user://overview.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--board="): board = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
	var b: Node3D = load("res://plugins/boards/%s/board.tscn" % board).instantiate()
	b.get_node("Controller").set_script(null)
	add_child(b)
	await get_tree().create_timer(2.0).timeout
	var lo := Vector3(INF, 0, INF)
	var hi := -lo
	for s in b.get_node("Nodes").get_children():
		lo = lo.min(s.position)
		hi = hi.max(s.position)
	var mid := (lo + hi) / 2.0
	var cam: Camera3D = b.get_node("Controller/Camera3D")
	cam.global_position = mid + Vector3(0, (hi - lo).length() * 0.55, (hi - lo).length() * 0.45)
	cam.look_at(mid)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
