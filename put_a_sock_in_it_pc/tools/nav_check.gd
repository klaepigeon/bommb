extends SceneTree
## How much of a level can Marta actually walk to? Flood-fills her grid (MartaHunter.grid) from
## where she stands, and reports the free points she can reach against all the free points.
## Islands she can't reach are listed by where they are. (Every doorway in the maze was once
## closed to her this way, and nothing noticed: see docs/TOWN.md.)
##   godot --headless --path . -s tools/nav_check.gd -- flesh47 flat48
var game

func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty(): ids = ["flesh47", "flat48"]
	var bad := 0
	for id in ids:
		game.change_level(id, {"card": false, "fade": 0.01})
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 90000 and (game.level == null or game.level_id != id or game.busy): await process_frame
		for i in 20: await physics_frame
		var L = game.level
		var m = null
		for n in L.find_children("*", "", true, false):
			if n.get_script() and n.get("grid") is AStarGrid2D and n.has_method("to_cell"): m = n; break
		if m == null:
			printerr("NAVCHECK %s: no Marta with a grid here" % id); continue
		var g: AStarGrid2D = m.grid
		var start: Vector2i = m.to_cell(m.global_position)
		if not g.is_in_boundsv(start) or g.is_point_solid(start): start = m._nearest_free(start)
		var seen := {start: true}
		var q := [start]
		while not q.is_empty():
			var c: Vector2i = q.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if g.is_in_boundsv(n) and not g.is_point_solid(n) and not seen.has(n): seen[n] = true; q.append(n)
		var free := 0
		var islands := {}
		for y in range(g.region.position.y, g.region.end.y):
			for x in range(g.region.position.x, g.region.end.x):
				var c := Vector2i(x, y)
				if g.is_point_solid(c): continue
				free += 1
				if not seen.has(c):
					var w: Vector3 = m.cell_center(c)
					var key := Vector2i(floori(w.x / 3.0), floori(w.z / 3.0))
					islands[key] = int(islands.get(key, 0)) + 1
		var pct := 100.0 * seen.size() / maxf(1.0, free)
		printerr("NAVCHECK %s: she reaches %d of %d free points (%.0f%%)" % [id, seen.size(), free, pct])
		var big := []
		for k in islands: if islands[k] >= 4: big.append([k, islands[k]])
		if not big.is_empty(): printerr("NAVCHECK   unreached patches (3 m squares, points): ", big)
		if pct < 85.0: bad += 1
	printerr("NAVCHECK bad=%d" % bad)
	quit()
