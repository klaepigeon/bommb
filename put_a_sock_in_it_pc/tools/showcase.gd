extends SceneTree
## Screenshots to show people: one or more per level at 1920x1080, Socko on Kurt's hand, the HUD
## and subtitles hidden. Under Vulkan:
##   xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver vulkan --path . -s tools/showcase.gd -- out=<dir> [prefix=<name>]
var out := "user://showcase"
var prefix := "shot"
var game
var n := 0

func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("prefix="): prefix = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1920, 1080)
	game = root.get_node("Game")
	for id in ["flat47", "flesh47", "flat48", "lobby", "cathedral", "basement"]:
		var L = await _load(id)
		if L == null: printerr("SHOW skip ", id); continue
		if id == "flesh47": await _town(L)
		else: await _spawn_view(L, id)
	printerr("SHOWCASE_DONE ", n)
	quit()

func _load(id: String):
	game.change_level(id, {"card": false, "fade": 0.01})
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 180000 and (game.level == null or game.level_id != id or game.busy): await process_frame
	if game.level == null or game.level_id != id: return null
	for i in 30: await process_frame
	return game.level

func _quiet(L) -> void:
	if L.has_method("set_cutscene"): L.set_cutscene(false)
	if L.get("hud"): L.hud.visible = false
	var dl = root.get_node("Dialogue")
	for c in dl.get_children(): if "visible" in c: c.visible = false
	var s = L.get("socko")
	if s:
		s.visible = true; s.hold = "out"

func _aim(p, at: Vector3) -> void:
	var d: Vector3 = at - p.cam.global_position
	p._yaw = atan2(-d.x, -d.z); p._pitch = atan2(d.y, Vector2(d.x, d.z).length()); p._apply_view()

func _shot(L, label: String, emotion := "neutral", look := "ahead") -> void:
	_quiet(L)
	var s = L.get("socko")
	if s: s.emotion = emotion; s.look = look
	for i in 40:
		_quiet(L)
		await process_frame
	n += 1
	var path := out.path_join("%s_%02d_%s.png" % [prefix, n, label])
	root.get_viewport().get_texture().get_image().save_png(path)
	printerr("SHOW ", path)

func _spawn_view(L, id: String) -> void:
	# the level's own opening view, a moment in
	var m = L.get("marta")
	await _shot(L, id, "curious" if id != "cathedral" else "nervous")

func _town(L) -> void:
	var p = L.player
	var m = L.marta
	m.active = false
	# a lit street: the lamp cell with the most town neighbours
	var best = null; var bn := -1
	for g in L.gas_lamps:
		if not g.lit: continue
		var c: Vector2i = L.cell_of(g.global_position)
		var k := 0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if L.maze.inside(c + d) and L.maze.is_open(c, c + d) and L.maze.theme[c + d] in L.TOWN: k += 1
		if k > bn: bn = k; best = g
	if best:
		var c: Vector2i = L.cell_of(best.global_position)
		var away := Vector3.ZERO
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if L.maze.inside(c + d) and L.maze.is_open(c, c + d) and L.maze.theme[c + d] in L.TOWN: away = Vector3(d.x, 0, d.y); break
		p.global_position = L.centre(c) + away * 2.6 + Vector3(0, 0.05, 0)
		_aim(p, best.global_position + Vector3(0, 2.0, 0) - away * 1.0)
		await _shot(L, "town_lamp", "curious")
		# Marta, down the lane
		m.visible = true
		m.global_position = L.centre(c) - away * 0.2
		m.look_at(Vector3(p.global_position.x, m.global_position.y, p.global_position.z), Vector3.UP, true)
		_aim(p, m.global_position + Vector3(0, 1.3, 0))
		await _shot(L, "town_marta", "nervous", "marta")
		m.global_position = Vector3(-50, 0, -50)
	# citizens
	for cid in ["citizen_c", "citizen_e"]:
		for cz in L.citizens:
			if cz.id != cid: continue
			var f: Vector3 = cz.global_position - cz.global_transform.basis.z * 2.3
			p.global_position = Vector3(f.x, 0.05, f.z)
			_aim(p, cz.global_position + Vector3(0, 1.2, 0))
			await _shot(L, cid, "curious")
	# the square, if there is one
	for y in L.maze.h:
		for x in L.maze.w:
			var c := Vector2i(x, y)
			if L.maze.theme[c] == "square":
				p.global_position = L.centre(c) + Vector3(1.2, 0.05, 1.2)
				_aim(p, L.centre(c) + Vector3(-2.0, 1.6, -2.0))
				await _shot(L, "town_square", "happy")
				return
