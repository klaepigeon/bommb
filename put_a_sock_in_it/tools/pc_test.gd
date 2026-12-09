extends SceneTree
## The PC build's own behaviour: no touch buttons (and the mouse captured) on a PC unless the
## screen is actually touched; a key or click puts the mouse back; losing the window pauses;
## F11 / Alt+Enter flip fullscreen and the pause menu's box follows.
##   xvfb-run godot --rendering-driver opengl3 --path . -s tools/pc_test.gd
var fails := 0
func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.settings.force_touch = false
	var fs0: bool = game.settings.fullscreen
	game.change_level("flesh47", {"card": false, "checkpoint": true, "fade": 0.01})
	while game.busy or game.level == null or not is_instance_valid(game.level): await process_frame
	var F = game.level
	var t0 := Time.get_ticks_msec()
	while not F.player.controls and Time.get_ticks_msec() - t0 < 20000: await process_frame
	await _wait(0.3)
	F.marta.active = false
	_check(not game.uses_touch() and not F.touch.visible, "no touch buttons on a PC")
	var e := InputEventScreenTouch.new(); e.index = 0; e.position = Vector2(900, 300); e.pressed = true
	Input.parse_input_event(e); await process_frame
	e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
	await process_frame
	_check(game.uses_touch() and F.touch.visible, "touching the screen brings them up")
	var k := InputEventKey.new(); k.keycode = KEY_W; k.physical_keycode = KEY_W; k.pressed = true
	Input.parse_input_event(k); await process_frame
	k = k.duplicate(); k.pressed = false; Input.parse_input_event(k)
	await process_frame
	_check(not game.uses_touch(), "a key press puts them away again")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	_check(F.pause.visible and paused, "losing the window pauses")
	F.pause.close(); await process_frame
	_check(not paused, "resume")
	var f := InputEventKey.new(); f.keycode = KEY_F11; f.pressed = true
	Input.parse_input_event(f); await process_frame
	_check(game.settings.fullscreen != fs0, "F11 flips fullscreen")
	var a := InputEventKey.new(); a.keycode = KEY_ENTER; a.alt_pressed = true; a.pressed = true
	Input.parse_input_event(a); await process_frame
	_check(game.settings.fullscreen == fs0, "Alt+Enter flips it back")
	F.pause.open(); await process_frame
	_check(F.pause._checks.has("fullscreen") and F.pause._checks.fullscreen.button_pressed == fs0, "the pause menu shows it")
	F.pause.close()
	game.settings.fullscreen = fs0; game.save_settings()
	# field of view, resolution, frame cap
	game.settings.fov = 95.0; await _wait(1.0)
	_check(F.player.cam.fov > 90.0, "field of view follows the setting (%.0f)" % F.player.cam.fov)
	game.settings.fov = 72.0
	game.settings.render_scale = 0.8; game.settings.max_fps = 60; game.apply_render()
	_check(is_equal_approx(root.scaling_3d_scale, 0.8) and Engine.max_fps == 60, "resolution and frame cap apply")
	game.settings.render_scale = 0.5; game.settings.max_fps = 0; game.apply_render()
	# rebinding: torch onto J, then J lights it and F doesn't
	game.bind_key("torch", KEY_J)
	_check(_pressed("torch", KEY_J) and not _pressed("torch", KEY_F), "torch rebound to J")
	game.bind_key("torch", KEY_E)
	_check(game.key_for("interact") == KEY_J, "taking Use's key gives Use the old one")
	F.pause.open(); await process_frame; F.pause.close()
	_check(game.key_name("interact") == "J" and F.pause._help.text.contains("J use"), "  hints and the help name the new key")
	F.pause.open(); await process_frame
	F.pause._key_btns.reload.pressed.emit()
	var r := InputEventKey.new(); r.physical_keycode = KEY_Y; r.pressed = true
	F.pause._input(r)
	_check(game.key_for("reload") == KEY_Y, "the pause menu rebinds by key press")
	F.pause.close()
	game.reset_keys()
	_check(_pressed("torch", KEY_F) and _pressed("interact", KEY_E), "default keys come back")
	print("PC_TEST fails=%d" % fails)
	quit()
func _pressed(action: String, k: int) -> bool:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true
	return InputMap.event_is_action(e, action, true)
func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails += 1
func _wait(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await process_frame
