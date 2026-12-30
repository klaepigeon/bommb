extends SceneTree
## Kurt's hand goes to what he uses (Hands.reach): taking a brick, turning a valve, trying a door;
## it reaches out, takes its pose, comes back; not with a gun out.
##   xvfb-run godot --rendering-driver opengl3 --path . -s tools/reach_test.gd -- out=<dir>
var fails := 0
var game
var out := "user://reach_test"

func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	game = root.get_node("Game")
	game.flags = {}; game.inventory = {}
	game.change_level("basement", {"card": false, "fade": 0.01})
	while game.busy or game.level == null or game.level_id != "basement": await process_frame
	await _wait(0.8)
	var L = game.level; game._black.visible = false; L.set_cutscene(false)
	var P = L.player
	var H = L.hands
	game.pistol = {"have": false, "mag": 0, "drawn": false}; game.shotgun = {"have": false, "loaded": 0, "drawn": false}
	# a brick: take
	var b: Node3D = L.world.get_node("Brick0")
	await _aim(P, Vector3(b.global_position.x + 0.9, 0, b.global_position.z + 0.2), b.global_position)
	_check(P.target == b, "looking at the brick")
	var r0: int = H.reaches
	P._interact()
	await _wait(0.12)
	_check(H.reaches == r0 + 1 and H.state == "reach" and H._reach_kind == "take", "taking it: the hand goes to it (%s)" % H._reach_kind)
	await _wait(0.15)
	_shot("reach_take.png")
	_check(H.arm.pose_name == "pinch", "  fingers closing on it")
	await _wait(0.8)
	_check(H.state == "idle" and P.held == b, "  and back, holding it")
	P._drop()
	await _wait(0.5)
	# a valve: press
	var v: Vector3 = L.VALVES[0]
	await _aim(P, Vector3(v.x, 0, v.z + 0.9), v)
	P._interact()
	await _wait(0.3)
	_check(H._reach_kind == "press" and H.arm.pose_name == "flat", "the valve: a flat hand on it")
	_shot("reach_press.png")
	await _wait(1.5)
	# C's door: door
	await _aim(P, Vector3(6.0, 0, 7.0), Vector3(6.0, 1.05, 7.9))
	P._interact()
	await _wait(0.3)
	_check(H._reach_kind == "door" and H.arm.pose_name == "grip", "a door: a grip on it")
	_shot("reach_door.png")
	await _wait(1.0)
	# gun out: no reach
	game.pistol = {"have": true, "mag": 4, "drawn": true}
	var r1: int = H.reaches
	P._interact()
	await _wait(0.2)
	_check(H.reaches == r1, "with the gun out, the hand stays on the gun")
	print("REACH_TEST fails=%d" % fails)
	quit()

func _aim(P, at: Vector3, look: Vector3) -> void:
	P.global_position = at
	await _wait(0.1)
	var d: Vector3 = look - P.cam.global_position
	P.set_view(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.3)

func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails += 1

func _wait(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0: await process_frame
