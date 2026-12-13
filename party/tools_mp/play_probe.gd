extends Node
## Starts a real local match (the main menu's Play), fills it with AI, picks the board and
## screenshots the board and whatever comes next. -- --out=DIR --secs=90
var out := "user://play_probe"
const CHARACTER := "Ham"
const BOARD := "Murderland"

func _ready() -> void:
	var secs := 90.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--secs="): secs = float(a.substr(7))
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
			await get_tree().create_timer(0.08).timeout)
	add_child(presser)
	while t < secs:
		await get_tree().create_timer(6.0).timeout
		t += 6.0
		n += 1
		_snap("t%03d" % int(t))
	get_tree().quit()


func _snap(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, tag])
	print("SNAP ", tag)
