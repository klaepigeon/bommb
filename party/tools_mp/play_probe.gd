extends Node
## Starts a real local match (the main menu's Play), fills it with AI, picks the board and
## screenshots the board and whatever comes next. -- --out=DIR --secs=90
var out := "user://play_probe"
const CHARACTER := "Ham"
var BOARD := "Murderland"

func _ready() -> void:
	var secs := 90.0
	var death_at := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--board="): BOARD = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--secs="): secs = float(a.substr(7))
		if a.begins_with("--death="): death_at = float(a.substr(8))
	DirAccess.make_dir_recursive_absolute(out)
	var menu = load("res://client/menus/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(menu)
	await get_tree().create_timer(2.0).timeout
	menu._on_Play_pressed()
	while menu.lobby == null:
		await get_tree().process_frame
	var lobby = menu.lobby
	await get_tree().create_timer(2.0).timeout
	_snap("lobby")
	print("PROBE lobby methods ok; players=", lobby.get("playerlist"))
	# one person, with a character; the server fills the other seats with AI when it starts
	lobby.select_character(0, CHARACTER)
	lobby.select_board(BOARD)
	await get_tree().create_timer(1.0).timeout
	_snap("lobby_full")
	lobby.start()
	var t := 0.0
	var n := 0
	# the person at seat 1 presses OK every so often (dialogs, the dice)
	var presser := Timer.new()
	presser.wait_time = 1.2
	presser.autostart = true
	presser.timeout.connect(func():
		for down in [true, false]:
			var ev := InputEventAction.new()
			ev.action = "player1_ok"
			ev.pressed = down
			Input.parse_input_event(ev)
			await get_tree().create_timer(0.08).timeout
		# the item shop: close any alert, then walk out
		for shop in get_tree().root.find_children("Shop", "Control", true, false):
			if shop.is_visible_in_tree() and shop.has_node("Back"):
				var note = shop.get_node_or_null("Notification")
				if note and note.visible:
					note.hide()
				shop.get_node("Back").pressed.emit()
		# minigame info screens: press Play
		for btn in get_tree().root.find_children("Play", "Button", true, false):
			if btn.is_visible_in_tree() and not btn.disabled:
				btn.pressed.emit()
				break)
	add_child(presser)
	if death_at > 0:
		_force_death.call_deferred(death_at)

	while t < secs:
		await get_tree().create_timer(6.0).timeout
		t += 6.0
		n += 1
		_snap("t%03d" % int(t))
	get_tree().quit()


func _snap(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, tag])
	print("SNAP ", tag)



## Kill player 2 (Offal Bot) and make it a ghost; on the board (the visual side, on this screen) and screenshot it.
func _force_death(at: float) -> void:
	await get_tree().create_timer(at).timeout
	for b in get_tree().root.find_children("*", "Node3D", true, false):
		if b.has_method("_client_death") and b.has_node("Controller"):
			var p = b.get_node("Controller").get_player_by_player_id(2)
			if p:
				b.get_node("Controller").camera_focus = p
			await get_tree().create_timer(1.2).timeout
			b._client_death(2, "shot")
			b._ghosts()[2] = true
			get_tree().create_timer(2.4).timeout.connect(b._show_ghosts)
			await get_tree().create_timer(0.5).timeout
			_snap("death_a")
			await get_tree().create_timer(1.6).timeout
			_snap("death_b")
			return
