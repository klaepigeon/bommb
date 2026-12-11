extends Node
## Screenshot a scene: godot res://tools_mp/shot.tscn -- --scene=res://... --out=file.png --wait=6
func _ready() -> void:
	var scene := "res://client/menus/main_menu.tscn"
	var out := "user://shot.png"
	var wait := 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="): scene = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--wait="): wait = float(a.substr(7))
	get_tree().root.add_child.call_deferred(load(scene).instantiate())
	await get_tree().create_timer(wait).timeout
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
