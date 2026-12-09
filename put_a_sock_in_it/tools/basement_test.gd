extends SceneTree
## The basement (docs/BASEMENT.md): the lift's B; the tethered one held by its chain and the
## winch; the gauges; the dark boiler room and its crank; the pump and the water; the hangers
## (a noise under one, a man under it, a shot); the late steps; the store; back up in the lift.
## The two new nodes (Handy, Gills).
##   xvfb-run godot --rendering-driver opengl3 --path . -s tools/basement_test.gd -- out=<dir>
var fails := 0
var game
var S
var out := "user://basement_test"

func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	game = root.get_node("Game")
	S = load("res://scripts/core/skills.gd")
	game.flags = {}; game.inventory = {}; game.skills = {}; game.points = 0
	S.apply()
	var L = await _go("basement")
	var P = L.player
	_check(L.tethered != null and L.hangers.size() == 3, "the tethered one and three hangers")
	_shot("lift.png")
	# ---- the chain
	var T = L.tethered
	_check(T.clamp_to_leash(L.ANCHOR + Vector3(9, 0, 0)).distance_to(L.ANCHOR) <= L.LEASH + 0.01, "nothing it wants is past its chain")
	P.global_position = Vector3(10.0, 0, -3.3); P.set_view(PI, 0.0)          # at the middle valve, facing it
	T.awareness = 1.0; T.target = P; T.objective = "attack"
	await _wait(3.0)
	var far: float = (T.global_position - L.ANCHOR).length()
	_check(far <= L.LEASH + 0.05, "set on him, it's held at the end of its chain (%.2f m)" % far)
	_shot("chain.png")
	P.health = 1.0
	P.global_position = Vector3(15.3, 0, -2.0)
	L.wind(); await _until(func(): return not L._turning, 8.0)
	L.wind(); await _until(func(): return not L._turning, 8.0)
	_check(absf(L.leash - 2.0) < 0.05 and absf(T.leash - 2.0) < 0.05, "two turns of the winch: 2 m of chain")
	await _wait(1.5)
	_check((T.global_position - L.ANCHOR).length() <= 2.05, "  it's pulled in to the bolt")
	_check(L.world.get_node("Winch").get_prompt() == "", "  and that's as far as it goes")
	# ---- the gauges
	P.global_position = Vector3(10.0, 0, -3.3)
	_check(L.world.get_node("DoorC").get_prompt() != "", "C's door held shut")
	for k in [0, 1]: L.turn(k); await _until(func(): return not L._turning, 4.0)
	_check(not L.solved, "  (1, 1, 0): not yet")
	for k in [2, 2]: L.turn(k); await _until(func(): return not L._turning, 4.0)
	P.global_position = Vector3(10.0, 0, -1.6); P.set_view(0.0, 0.1); await _wait(1.3)
	_check(L.solved and L.reading(0) == 2 and L.reading(1) == 3 and L.reading(2) == 3, "(1, 1, 2): every gauge in the green, the door's open")
	_shot("panel.png")
	# ---- C, in the dark
	P.global_position = Vector3(6.0, 0, 8.6); P.set_view(PI, -0.25)
	await _wait(0.3)
	var crank: Dictionary = L.dark_things.filter(func(d): return d.node.name == "Crank")[0]
	_check(not crank.node.visible and L.world.get_node("TakeCrank").get_prompt() == "", "no torch: nothing on the table, nothing to take")
	P.toggle_torch(true)
	var d: Vector3 = crank.at - P.cam.global_position
	P.set_view(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.4)
	_check(crank.node.visible and L.world.get_node("TakeCrank").get_prompt() != "", "the torch on it: the crank's there")
	_shot("dark.png")
	L.world.get_node("TakeCrank").interact(P)
	_check(game.count("crank") == 1, "  taken")
	var pts0: int = game.points
	L._photo()
	await _wait(0.3)
	for n in L.find_children("*", "NoteReader", true, false): n.close()
	_check(game.points == pts0 + 1, "the photograph: a point")
	P.toggle_torch(false)
	# ---- the pump and the water
	P.global_position = Vector3(18.0, 0, 2.0); await _wait(0.4)
	_check(P.wade > 0.5, "the tunnel: waist-deep (wade %.2f)" % P.wade)
	P.global_position = Vector3(12.0, 0, 7.0)
	L.pump(); await _until(func(): return game.flag("bm_drained"), 8.0)
	_check(game.flag("bm_crank_fitted") and game.count("crank") == 0, "the crank fitted to the pump")
	await _until(func(): return L.water < 0.1, 12.0)
	_check(L.water < 0.1, "  and the water goes down (%.2f)" % L.water)
	# ---- the hangers
	P.global_position = Vector3(17.0, 0, 2.0); P.set_view(-PI * 0.5, 0.05); await _wait(0.4)
	_shot("tunnel.png")
	var H = L.hangers[0]
	game.make_noise(Vector3(H.global_position.x + 0.3, 0, 2.0), 0.6)
	await _wait(0.5)
	_check(H.state == "down" and H.drops == 1, "a noise under it: it drops")
	_check(not H.grabbed, "  nobody under it: nothing grabbed")
	await _until(func(): return H.state == "up", 9.0)
	_check(H.state == "up", "  and hauls itself back up")
	P.health = 1.0
	var H2 = L.hangers[1]
	P.global_position = Vector3(H2.global_position.x, 0, 2.0); P.set_view(-PI * 0.5, 0.0)
	await _wait(0.2)
	game.make_noise(P.global_position, 0.2)
	await _wait(0.6)
	_check(H2.grabbed and P.health < 0.7, "a man under it: grabbed and hurt (%.2f)" % P.health)
	P.global_position = Vector3(H2.global_position.x - 2.2, 0, 2.0); P.set_view(-PI * 0.5, 0.0)
	await _wait(0.3)
	_shot("hanger.png")
	for i in 3: H2.shot(H2.body.global_position, Vector3.DOWN)
	_check(H2.dead and game.flag("bm_dead_hanger1"), "shot while it's down: dead")
	P.health = 1.0
	# ---- the late steps
	var e0: int = L._echoes.size()
	L._step("step_concrete", -14.0, Vector3(25, 0, 2), 0.18)
	_check(L._echoes.size() == e0 + 1, "a step in the tunnel is heard again later")
	await _wait(2.8)
	_check(L._echoes.size() == e0, "  two and a half seconds later")
	_check(L.echo_noises > 0, "  and it's a noise again: the ceiling hears it")
	# ---- the store
	for k in ["fuse", "shells", "battery"]: L.world.get_node("Take_" + k).interact(P)
	_check(game.count("fuse") == 1 and game.count("shells") == 2, "the store: a fuse, shells, a battery")
	# ---- the wrench
	var W = L.world.get_node_or_null("Wrench")
	var WP = load("res://scripts/combat/weapons.gd")
	_check(W != null and WP.class_of(W.label, W.mass) == "tool", "a pipe wrench in the hall: a tool to hit with")
	# ---- the coal cellar
	_check(L.still_figs.size() == 4, "the cellar: four of them among the coal")
	P.global_position = Vector3(36.0, 0, 6.0); P.set_view(0.0, 0.0)   # facing north, away from them
	L.cellar_k = 1.0; L._sag_t = 99.0
	var m0: float = L.still_moved
	await _wait(0.6)
	_check(L.still_moved > m0 + 0.3, "  his back to them: they come (%.2f m)" % (L.still_moved - m0))
	P.set_view(PI, 0.0)
	await _wait(0.15)
	var seen_at := {}
	for f in L.still_figs: if L.still_seen(f): seen_at[f] = f.global_position
	await _wait(0.5)
	var moved_seen := 0.0
	for f in seen_at: if L.still_seen(f): moved_seen = maxf(moved_seen, (f.global_position as Vector3).distance_to(seen_at[f]))
	_shot("cellar.png")
	_check(seen_at.size() > 0, "  turned round: he sees %d of them" % seen_at.size())
	_check(moved_seen < 0.01, "  and what he sees doesn't move (%.3f m)" % moved_seen)
	L.cellar_k = 0.1
	var m2: float = L.still_moved
	await _wait(0.4)
	_check(L.still_moved > m2 + 0.2, "  the lamp sags: in the dark they come anyway")
	L.cellar_k = 1.0
	var F0 = L.still_figs[0]
	F0.global_position = P.global_position + Vector3(0, 0, 0.5)
	P.set_view(0.0, 0.0)
	await _until(func(): return L._still_reset, 2.0)
	_check(L._still_reset, "  one reaches him: knocked down")
	await _until(func(): return not L._still_reset, 4.0)
	_check(P.global_position.z < 5.0 and (L.still_figs[0].global_position as Vector3).distance_to(L.CELLAR_START[0]) < 0.1, "  and back to the door, and they're back where they were")
	P.global_position = Vector3(36.0, 0, 15.0)
	L.world.get_node("Take_rounds").interact(P)
	_check(game.count("ammo") >= 4, "the far end: a box of rounds")
	var pts1: int = game.points
	L.world.get_node("Shoe").interact(P)
	await _wait(0.2)
	game._black.visible = false
	for c in L.get_children(): if c.has_method("close"): c.close()
	_check(game.points == pts1 + 1 and game.flag("bm_cellar_done") and L.still_figs.is_empty(), "  a child's shoe: a point, and they're done")
	P.global_position = Vector3(36.0, 0, 3.0)
	# ---- the nodes
	game.points = 10
	for id in ["m_1", "m_2", "m_3", "m_handy", "s_lungs", "s_regrow", "s_gills"]: S.unlock(id)
	_check(S.has("m_handy") and S.has("s_gills"), "Handy and Gills can be bought")
	L._gauges(true)
	_check((L._readouts[0] as Label3D).text == "2 / 2", "Handy: the gauges read out")
	_check(game.stat("work_speed") == 2.0 and game.stat("wade_ease") > 0.5, "  valves twice as fast; water hardly slows him")
	# ---- back up
	L.leave()
	await _until(func(): return game.level_id == "lobby" and not game.busy, 40.0)
	await _wait(1.5)
	var LB = game.level
	_check(game.level_id == "lobby", "the lift up: the lobby")
	_check(LB.player.global_position.distance_to(Vector3(LB.lift.position.x, 0, LB.lift.position.z)) < 0.8, "  and he's in the lift")
	_check(LB.lift.car.get_node_or_null("LiftB") != null, "the lift has its B button")
	_shot("back.png")
	print("BASEMENT_TEST fails=%d" % fails)
	quit()

func _go(id: String):
	game.change_level(id, {"card": false, "fade": 0.01})
	var t0 := Time.get_ticks_msec()
	while not (game.level != null and is_instance_valid(game.level) and game.level_id == id and not game.busy) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	await _wait(0.6)
	var L = game.level
	game._black.visible = false
	L.set_cutscene(false)
	_check(L != null and game.level_id == id, id + " loads")
	return L

func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func _until(f: Callable, secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < secs * 1000.0: await process_frame

func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails += 1

func _wait(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0: await process_frame
