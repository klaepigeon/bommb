extends SceneTree
## Views of the town woven through the maze (docs/TOWN.md): a street, the square, where a lane
## meets a room, a citizen. Under Vulkan:
##   xvfb-run godot --rendering-driver vulkan --path . -s tools/town_view.gd -- out=<dir>
var out := "user://town"
var game
var L

func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	game = root.get_node("Game")
	for i in 5:
		game.change_level("flesh47", {"card": false, "fade": 0.01})
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 120000 and (game.level == null or game.level_id != "flesh47" or game.busy): await process_frame
		if game.level and game.level_id == "flesh47": break
	L = game.level
	for i in 20: await process_frame
	L.set_cutscene(false)
	L.marta.active = false; L.marta.visible = false
	if L.hud: L.hud.visible = false
	if L.socko: L.socko.visible = false
	# a long street run: the street cell with the most street neighbours
	var best_street = null; var bs := -1
	var square = null; var edge = null
	for y in L.maze.h:
		for x in L.maze.w:
			var c := Vector2i(x, y)
			var th: String = L.maze.theme[c]
			if th == "square" and square == null: square = c
			if th == "street":
				var n := 0
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if L.maze.inside(c + d) and L.maze.is_open(c, c + d):
						if L.maze.theme[c + d] in L.TOWN: n += 1
						elif edge == null and L._edge_kind(c, c + d) == "door": edge = [c, c + d]
				if n > bs: bs = n; best_street = c
	var views := []
	if best_street != null:
		var c0: Vector2i = best_street
		var look: Vector3 = L.centre(c0) + Vector3(3, 1.5, 0)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if L.maze.inside(c0 + d) and L.maze.is_open(c0, c0 + d) and L.maze.theme[c0 + d] in L.TOWN: look = L.centre(c0 + d * 2) + Vector3(0, 2.2, 0); break
		views.append(["a_street", L.centre(c0) + Vector3(0, 0, 0), look])
	if square != null: views.append(["b_square", L.centre(square), L.centre(square) + Vector3(3, 3.5, -3)])
	if edge != null: views.append(["c_lane_to_room", L.centre(edge[0]) - Vector3((edge[1] - edge[0]).x, 0, (edge[1] - edge[0]).y) * 0.9, L.centre(edge[1]) + Vector3(0, 1.3, 0)])
	for cit in L.citizens.slice(0, 3):
		var f: Vector3 = cit.global_position + (cit.global_transform.basis.z * -2.4)
		views.append(["d_" + cit.id, Vector3(f.x, 0, f.z), cit.global_position + Vector3(0, 1.3, 0)])
	views.append(["e_up_at_dome", views[0][1], views[0][1] + Vector3(38, 18, -62)])
	for v in views:
		var p = L.player
		p.global_position = v[1]
		var d: Vector3 = (v[2] as Vector3) - (p.global_position + Vector3(0, 1.62, 0))
		p._yaw = atan2(-d.x, -d.z); p._pitch = atan2(d.y, Vector2(d.x, d.z).length()); p._apply_view()
		if L.hud: L.hud.visible = false
		if L.socko: L.socko.visible = false
		var dl = root.get_node("Dialogue")
		if "visible" in dl: dl.visible = false
		for c in dl.get_children(): if "visible" in c: c.visible = false
		for i in 14: await process_frame
		root.get_viewport().get_texture().get_image().save_png(out.path_join(v[0] + ".png"))
		printerr("VIEW ", v[0])
	printerr("TOWN_VIEW_DONE")
	quit()
