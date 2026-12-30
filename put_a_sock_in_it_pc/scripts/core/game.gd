extends Node
## The game's state and its level changes (autoload "Game").
##
## Levels are separate scenes, not one seamless world. Between them: the outgoing level plays a
## cutscene that ends in black, the next level loads behind a loading card on that black, and the
## incoming level opens on its own cutscene from black. The player never sees a cut to a menu.
##
## State that crosses levels (flags, inventory, the pistol, memories) lives here and is saved at
## each level's start (a checkpoint), so dying in a level restarts that level as you entered it.

signal level_started(id: String)
## Something made a sound the infected can hear: where, and how loud (0 a breath .. 1 a gunshot).
signal noise(pos: Vector3, loudness: float)

const LEVELS := {
	"flat47": {"scene": "res://scenes/levels/flat47.tscn", "title": "Flat 47", "sub": "Kerzhansk, 1996"},
	"flesh47": {"scene": "res://scenes/levels/maze47.tscn", "title": "Flat 47", "sub": "again"},
	"flat48": {"scene": "res://scenes/levels/flat48.tscn", "title": "Flat 48", "sub": ""},
	"lobby": {"scene": "res://scenes/levels/lobby.tscn", "title": "The Lobby", "sub": "Chapter 2"},
	"cathedral": {"scene": "res://scenes/levels/cathedral.tscn", "title": "Flat 27", "sub": ""},
	"basement": {"scene": "res://scenes/levels/basement.tscn", "title": "The Basement", "sub": ""},
	# development only (docs/LAB.md): reached from the title's LAB button with DevOverlay.wanted()
	"lab": {"scene": "res://scenes/levels/lab/lab.tscn", "title": "The Lab", "sub": "development"},
	"lab_sandbox": {"scene": "res://scenes/levels/lab/lab_sandbox.tscn", "title": "AI Sandbox", "sub": "the Lab"},
	"lab_echo": {"scene": "res://scenes/levels/lab/lab_echo.tscn", "title": "Echo", "sub": "the Lab"},
	"lab_mirror": {"scene": "res://scenes/levels/lab/lab_mirror.tscn", "title": "Mirror", "sub": "the Lab"},
	"lab_still": {"scene": "res://scenes/levels/lab/lab_still.tscn", "title": "Still", "sub": "the Lab"},
	"lab_through": {"scene": "res://scenes/levels/lab/lab_through.tscn", "title": "Through", "sub": "the Lab"},
	"lab_breath": {"scene": "res://scenes/levels/lab/lab_breath.tscn", "title": "Breath", "sub": "the Lab"},
	"lab_dark": {"scene": "res://scenes/levels/lab/lab_dark.tscn", "title": "Dark", "sub": "the Lab"},
	"lab_long": {"scene": "res://scenes/levels/lab/lab_long.tscn", "title": "Long", "sub": "the Lab"},
	"lab_late": {"scene": "res://scenes/levels/lab/lab_late.tscn", "title": "Late", "sub": "the Lab"},
	"lab_stairs": {"scene": "res://scenes/levels/lab/lab_stairs.tscn", "title": "Stairs", "sub": "the Lab"},
}
const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.json"

var flags := {}
var memories := 0               # Memory nodes unlocked (the dialogue's memory branches test this)
var skills := {}                # unlocked skill ids (Skills)
## One pool for both trees (docs/SKILLS.md): every point spent on getting himself back is one not
## spent on the thing in him, and the other way about. Earned from what brings something back to
## him, from the infection growing, and from what he kills (it feeds).
var points := 0
## This run, for the demo's end screen: seconds played, times she caught him, times he hid,
## times he put her down (stunned), memories found. Not saved: a run is a sitting.
var run := {"time": 0.0, "caught": 0, "hid": 0, "stuns": 0, "memories": 0}
var demo_over := false
## How characters stand with Kurt (docs/DIALOGUE.md): who -> {suspicion, hostility, trust,
## threatened, offended, lied, known: [facts], approach: {approach: count}, disposition}. Real
## game state, saved; never shown as a meter. Dialogue's "do" changes it; disposition() reads it.
var rel := {}          # the title shows the end-of-demo panel once, after the last card
var demo := {}                  # data/demo.json
var fear := 0.0                 # 0..1: Kurt's nerve (scripts/player/nerve.gd); not saved, he calms down between
var torch_charge := 1.0         # 0..1: the torch's battery (saved)
var strain := 0.0               # 0..1: what the powers have taken out of him (refills)
var inventory := {}             # item id -> count
var pistol := {"have": false, "mag": 0}
var chapter := 1
## Papa's sawn-off (Flat 48): two barrels, loaded or not; shells are inventory "shells".
## Only one gun is out at a time: pistol.drawn / shotgun.drawn, cycled by "holster".
var shotgun := {"have": false, "loaded": 0, "drawn": false}
var level_id := ""
var level: Node = null
var settings := {"sensitivity": 1.0, "invert_y": false, "touch_scale": 1.0, "touch_opacity": 0.55,
	"force_touch": false, "volume": 0.8, "post_fx": true, "shadows": true, "reduce_flashing": true, "wobble": 0.0, "sway": true, "hitstop": true, "settings_rev": 2,
	"fullscreen": true, "vsync": true, "fov": 72.0, "render_scale": 0.5, "max_fps": 0, "keys": {}}

## Keyboard actions a player can rebind in Pause > Controls, in the order they're listed.
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "sprint", "crouch", "interact",
	"torch", "reload", "throw", "holster", "power", "skills", "lean_left", "lean_right", "hold_breath", "inspect", "skip"]
const ACTION_NAMES := {"move_forward": "Forward", "move_back": "Back", "move_left": "Left", "move_right": "Right",
	"sprint": "Run", "crouch": "Crouch", "interact": "Use", "torch": "Torch", "reload": "Reload", "throw": "Throw",
	"holster": "Holster / change gun", "power": "Power", "skills": "Skills", "lean_left": "Lean left",
	"lean_right": "Lean right", "hold_breath": "Hold breath", "inspect": "Turn over", "skip": "Hurry dialogue"}
var _default_keys := {}
var busy := false               # a level change is under way

var _loading: CanvasLayer
var _black: ColorRect
var _card: VBoxContainer
var _title: Label
var _sub: Label
var _dots: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	if not OS.has_feature("editor"): apply_display()
	apply_render()   # the tools and Play-in-editor keep their window
	_build_loading()
	_setup_input()
	var dj = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo.json")) if FileAccess.file_exists("res://data/demo.json") else null
	demo = dj if typeof(dj) == TYPE_DICTIONARY else {}
	apply_wobble.call_deferred()     # the title scene, once it's in
	if OS.get_cmdline_user_args().has("--smoke"): _smoke.call_deferred()

## `<game> --headless -- --smoke` (tools/build_pc.sh): the exported build loads every chapter level
## in turn, runs each for a few seconds, prints SMOKE OK and quits. Catches what only breaks in an
## export (a resource left out, a path that only resolved in the editor).
var _smoking := false

func _smoke() -> void:
	_smoking = true
	for id in ["flat47", "flesh47", "flat48", "lobby", "basement", "cathedral"]:
		await get_tree().create_timer(0.5).timeout
		while busy: await get_tree().process_frame
		change_level(id, {"card": false, "fade": 0.05})
		await get_tree().process_frame
		while busy: await get_tree().process_frame
		if not (level and is_instance_valid(level) and level_id == id):
			print("SMOKE FAIL ", id); get_tree().quit(1); return
		for i in 240: await get_tree().process_frame
		print("SMOKE level ", id, " ok")
	print("SMOKE OK")
	get_tree().quit(0)

## Kurt's numbers, as the skill trees have changed them (1.0: as he is). Read by melee and the
## rest; the trees set `stats`.
var stats := {}
func stat(k: String) -> float:
	return float(stats.get(k, 1.0))

func make_noise(pos: Vector3, loudness: float) -> void:
	noise.emit(pos, loudness)

## The one input map every platform shares. The touch overlay presses these same actions.
func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL], "interact": [KEY_E], "reload": [KEY_R],
		"skip": [KEY_SPACE], "mantle": [KEY_SPACE], "pause": [KEY_ESCAPE, KEY_P], "inspect": [KEY_Q], "torch": [KEY_F], "fire": [], "throw": [KEY_G], "holster": [KEY_H], "skills": [KEY_TAB, KEY_K], "power": [KEY_T], "lean_left": [KEY_Z], "lean_right": [KEY_X], "hold_breath": [KEY_B], "look_left": [], "look_right": [], "look_up": [], "look_down": []}
	var pad := {"mantle": JOY_BUTTON_A, "interact": JOY_BUTTON_A, "crouch": JOY_BUTTON_B, "reload": JOY_BUTTON_X, "skip": JOY_BUTTON_Y,
		"pause": JOY_BUTTON_START, "sprint": JOY_BUTTON_LEFT_STICK, "torch": JOY_BUTTON_RIGHT_SHOULDER,
		"throw": JOY_BUTTON_LEFT_SHOULDER, "holster": JOY_BUTTON_DPAD_UP, "skills": JOY_BUTTON_BACK, "power": JOY_BUTTON_DPAD_DOWN,
		"hold_breath": JOY_BUTTON_RIGHT_STICK, "lean_left": JOY_BUTTON_DPAD_LEFT, "lean_right": JOY_BUTTON_DPAD_RIGHT}
	var axes := {"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0], "move_left": [JOY_AXIS_LEFT_X, -1.0],
		"move_right": [JOY_AXIS_LEFT_X, 1.0], "look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0], "fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "inspect": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.25)
		for k in keys[a]:
			var ev := InputEventKey.new(); ev.physical_keycode = k; InputMap.action_add_event(a, ev)
		if pad.has(a):
			var jb := InputEventJoypadButton.new(); jb.button_index = pad[a]; InputMap.action_add_event(a, jb)
		if axes.has(a):
			var ja := InputEventJoypadMotion.new(); ja.axis = axes[a][0]; ja.axis_value = axes[a][1]; InputMap.action_add_event(a, ja)
	for a in REBINDABLE: _default_keys[a] = keys[a][0]
	apply_keys()
	var lmb := InputEventMouseButton.new(); lmb.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("fire", lmb)
	var rmb := InputEventMouseButton.new(); rmb.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("inspect", rmb)
	var mmb := InputEventMouseButton.new(); mmb.button_index = MOUSE_BUTTON_MIDDLE; InputMap.action_add_event("throw", mmb)

# ------------------------------------------------------------------ flags and inventory
func rel_of(who: String) -> Dictionary:
	if not rel.has(who):
		rel[who] = {"suspicion": 0.0, "hostility": 0.0, "trust": 0.0, "threatened": false, "offended": false,
			"lied": false, "known": [], "approach": {}, "disposition": "unknown"}
	return rel[who]

## What someone's attitude to Kurt comes to, from the numbers (and kept on the record):
## hostile (threatened him, or hostility 4+), suspicious (suspicion 4+), cooperative (trust 3+ and
## not suspicious), else neutral. Deceived: they trust him on a lie (lied, and not yet found out).
func disposition(who: String) -> String:
	var r := rel_of(who)
	var d := "neutral"
	if bool(r.threatened) or float(r.hostility) >= 4.0: d = "hostile"
	elif float(r.suspicion) >= 4.0: d = "suspicious"
	elif float(r.trust) >= 3.0: d = "deceived" if bool(r.lied) else "cooperative"
	r["disposition"] = d
	return d

## Which gun is out: "pistol", "shotgun" or "" (his fists).
func gun_out() -> String:
	if shotgun.get("have", false) and shotgun.get("drawn", false): return "shotgun"
	if pistol.get("have", false) and pistol.get("drawn", true): return "pistol"
	return ""

## "holster": pistol, then the shotgun (if he has it), then his fists, round again.
func cycle_gun() -> void:
	var order := []
	if pistol.get("have", false): order.append("pistol")
	if shotgun.get("have", false): order.append("shotgun")
	order.append("")
	var i := order.find(gun_out())
	var next: String = order[(i + 1) % order.size()]
	pistol.drawn = next == "pistol"
	shotgun.drawn = next == "shotgun"

func flag(k: String) -> bool:
	return flags.get(k, false)

func set_flag(k: String, v := true) -> void:
	flags[k] = v

func add_item(id: String, n := 1) -> void:
	inventory[id] = inventory.get(id, 0) + n

func take_item(id: String, n := 1) -> bool:
	if inventory.get(id, 0) < n:
		return false
	inventory[id] -= n
	if inventory[id] <= 0:
		inventory.erase(id)
	return true

func count(id: String) -> int:
	return inventory.get(id, 0)

## Phones always; on PC only when chosen in Pause, or while the last thing touched was the screen
## (a touchscreen laptop shows the buttons once it's touched, and drops them at the next key, click
## or pad press). Merely having a touchscreen used to put them up and stop the mouse being captured.
func uses_touch() -> bool:
	return settings.force_touch or OS.has_feature("mobile") or _touched

var _touched := false

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_touched = true
	elif _touched and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		_touched = false
	if e is InputEventKey and e.pressed and not e.echo and not OS.has_feature("mobile"):
		if e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed):
			settings.fullscreen = not bool(settings.fullscreen); apply_display(); save_settings()
			get_viewport().set_input_as_handled()

## PC: losing the window (alt-tab, a notification stealing focus) pauses the game, as leaving the
## app does on a phone, so he isn't caught while nobody's looking.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if level and is_instance_valid(level) and not busy and "pause" in level and level.pause and not level.pause.visible:
			if not ("cutscene" in level and level.cutscene):
				level.pause.open()

## The key on an action: the player's own, else the default. Only the first key is rebound
## (arrows, Ctrl and the like stay as second keys).
func key_for(a: String) -> int:
	return int(settings.keys.get(a, _default_keys.get(a, KEY_NONE)))

## What to call an action's key in a hint ("E", "F", "Tab"): the player's own binding.
func key_name(a: String) -> String:
	return OS.get_keycode_string(key_for(a))

func bind_key(a: String, k: int) -> void:
	# a key does one thing: whatever had it gets this action's old key
	var old := key_for(a)
	for b in REBINDABLE:
		if b != a and key_for(b) == k: settings.keys[b] = old
	settings.keys[a] = k
	apply_keys(); save_settings()

func reset_keys() -> void:
	settings.keys = {}; apply_keys(); save_settings()

func apply_keys() -> void:
	for a in REBINDABLE:
		if not InputMap.has_action(a) or not _default_keys.has(a): continue
		var first: InputEventKey = null
		for ev in InputMap.action_get_events(a):
			if ev is InputEventKey: first = ev; break
		if first: first.physical_keycode = key_for(a) as Key

## Window mode and vsync (desktop only; a phone is always full screen).
func apply_display() -> void:
	if OS.has_feature("mobile") or DisplayServer.get_name() == "headless": return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(settings.get("fullscreen", true)) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(settings.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)

## Render scale and the frame cap (every platform; a phone keeps 0.5 unless changed).
func apply_render() -> void:
	get_viewport().scaling_3d_scale = clampf(float(settings.get("render_scale", 0.5)), 0.25, 1.0)
	Engine.max_fps = int(settings.get("max_fps", 0))

# ------------------------------------------------------------------ new game, continue, save
func new_game() -> void:
	run = {"time": 0.0, "caught": 0, "hid": 0, "stuns": 0, "memories": 0}
	flags = {}; memories = 0; inventory = {}; pistol = {"have": false, "mag": 0, "drawn": true}; shotgun = {"have": false, "loaded": 0, "drawn": false}
	skills = {}; points = 0; strain = 0.0; fear = 0.0; torch_charge = 1.0; rel = {}
	Skills.apply()
	change_level("flat47", {"fade": 1.5, "card": false})

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func continue_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		new_game(); return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or not LEVELS.has(d.get("level", "")):
		new_game(); return
	_restore(d)
	change_level(d.level, {"checkpoint": true})

func _snapshot() -> Dictionary:
	return {"level": level_id, "flags": flags.duplicate(true), "memories": memories,
		"skills": skills.keys(), "points": points, "torch_charge": torch_charge,
		"inventory": inventory.duplicate(true), "pistol": pistol.duplicate(true), "shotgun": shotgun.duplicate(true), "rel": rel.duplicate(true)}

func _restore(d: Dictionary) -> void:
	flags = d.get("flags", {}).duplicate(true)
	memories = int(d.get("memories", 0))
	skills = {}
	for k in d.get("skills", []): skills[String(k)] = true
	# (saves from before the trees shared a pool had two: they're one now)
	points = int(d.get("points", int(d.get("memory_points", 0)) + int(d.get("skill_points", 0)))); torch_charge = float(d.get("torch_charge", 1.0)); fear = 0.0
	Skills.apply()
	inventory = {}
	for k in d.get("inventory", {}): inventory[k] = int(d.inventory[k])
	var p: Dictionary = d.get("pistol", {})
	pistol = {"have": bool(p.get("have", false)), "mag": int(p.get("mag", 0)), "drawn": bool(p.get("drawn", true))}
	rel = (d.get("rel", {}) as Dictionary).duplicate(true)
	var sg: Dictionary = d.get("shotgun", {})
	shotgun = {"have": bool(sg.get("have", false)), "loaded": int(sg.get("loaded", 0)), "drawn": bool(sg.get("drawn", false))}
	if shotgun.drawn: pistol.drawn = false

var _checkpoint := {}
## Called by a level once its opening has played: what a restart returns to.
func checkpoint() -> void:
	_checkpoint = _snapshot()
	if _smoking: return              # (the build's boot check never touches a real save)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_checkpoint))

## Kurt died: back to the level's checkpoint, through the loading card.
func restart_level() -> void:
	if not _checkpoint.is_empty():
		_restore(_checkpoint)
	change_level(level_id, {"checkpoint": true})

## The end of what's built: fade out, the next chapter's card, back to the title.
func end_chapter(title: String, sub: String) -> void:
	busy = true
	await _fade(1.0, 1.5)
	Dialogue.stop(); Sfx.stop_loops()
	_title.text = title; _sub.text = sub; _dots.text = ""
	_card.modulate.a = 0.0; _card.visible = true
	var tw := create_tween(); tw.tween_property(_card, "modulate:a", 1.0, 1.2)
	await get_tree().create_timer(4.0).timeout
	var tw2 := create_tween(); tw2.tween_property(_card, "modulate:a", 0.0, 1.0)
	await tw2.finished
	_card.visible = false
	busy = false
	await to_title()

func reset_save() -> void:
	if has_save(): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func to_title() -> void:
	get_tree().paused = false
	busy = true
	await _fade(1.0, 0.5)
	if level: level.queue_free(); level = null
	Dialogue.stop()
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().process_frame
	await _fade(0.0, 0.5)
	busy = false

# ------------------------------------------------------------------ level changes
## Go to a level. The screen is assumed to be on its way to black already if the outgoing level
## ended on a cutscene; otherwise it fades. opts: card (show the title card, default true),
## checkpoint (start from the level's checkpoint instead of its opening), fade (seconds).
func change_level(id: String, opts := {}) -> void:
	if busy: return
	busy = true
	get_tree().paused = false
	var info: Dictionary = LEVELS[id]
	await _fade(1.0, opts.get("fade", 0.6))
	Dialogue.stop()
	var show_card: bool = opts.get("card", true)
	if show_card:
		_title.text = info.title; _sub.text = info.sub
		var tw := create_tween(); _card.modulate.a = 0.0; _card.visible = true
		tw.tween_property(_card, "modulate:a", 1.0, 0.6)
	var t0 := Time.get_ticks_msec()
	ResourceLoader.load_threaded_request(info.scene)
	while ResourceLoader.load_threaded_get_status(info.scene) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_tick_dots(); await get_tree().process_frame
	var packed: PackedScene = ResourceLoader.load_threaded_get(info.scene)
	Sfx.stop_loops()
	if level: level.queue_free(); level = null
	if get_tree().current_scene and get_tree().current_scene.name != "Levels":
		get_tree().current_scene.queue_free()
	await get_tree().process_frame
	level_id = id
	level = packed.instantiate()
	level.set_meta("from_checkpoint", opts.get("checkpoint", false))
	get_tree().root.add_child(level)
	apply_wobble()
	get_tree().current_scene = level
	# levels build their geometry in _ready; give it a few frames to settle (and the card time
	# to be read) before the curtain lifts
	for i in 3: _tick_dots(); await get_tree().process_frame
	var min_ms := 2200 if show_card else 600
	while Time.get_ticks_msec() - t0 < min_ms:
		_tick_dots(); await get_tree().process_frame
	if show_card:
		var tw := create_tween(); tw.tween_property(_card, "modulate:a", 0.0, 0.5)
		await tw.finished
		_card.visible = false
	busy = false
	level_started.emit(id)
	if level.has_method("begin"):
		level.begin()
	else:
		await _fade(0.0, 1.0)

## Lift or drop the curtain (0 clear, 1 black). Levels use it for their own cutscene fades.
func fade(to: float, secs: float) -> void:
	await _fade(to, secs)

func _fade(to: float, secs: float) -> void:
	_black.visible = true
	var tw := create_tween()
	tw.tween_property(_black, "color:a", to, secs)
	await tw.finished
	if to <= 0.0: _black.visible = false

var _dot_t := 0
func _tick_dots() -> void:
	_dot_t += 1
	_dots.text = ".".repeat(1 + (_dot_t / 20) % 3)

func _build_loading() -> void:
	_loading = CanvasLayer.new(); _loading.layer = 90
	add_child(_loading)
	_black = ColorRect.new(); _black.color = Color(0, 0, 0, 0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.visible = false
	_loading.add_child(_black)
	_card = VBoxContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	_loading.add_child(_card)
	_title = _label(46, Color("d8cdb4")); _sub = _label(20, Color("8a7f6c")); _dots = _label(20, Color("8a7f6c"))
	_card.add_child(_title); _card.add_child(_sub); _card.add_child(_dots)

func _label(size: int, c: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l

# ------------------------------------------------------------------ settings
## The PS1 vertex wobble, for every shader (0 none .. 1 full): a global the shaders read.
func apply_wobble() -> void:
	var w: float = float(settings.get("wobble", 0.5))
	# not a global shader uniform: those live in one big uniform buffer that phone GPU drivers
	# have choked on. Every material carries its own copy; set it on whatever's in the scene
	# (materials are shared, so this touches each once). New levels get it on load.
	var snap := Vector2(320, 180) / maxf(0.05, w) if w > 0.01 else Vector2.ZERO
	var seen := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var mats: Array = [g.material_override]
		if g is MeshInstance3D:
			var mi := g as MeshInstance3D
			for i in mi.get_surface_override_material_count(): mats.append(mi.get_surface_override_material(i))
			if mi.mesh: for i in mi.mesh.get_surface_count(): mats.append(mi.mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and not seen.has(m):
				seen[m] = true
				(m as ShaderMaterial).set_shader_parameter("ps1_snap", snap)

func save_settings() -> void:
	apply_wobble()
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(settings))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, settings.volume)))

func _load_settings() -> void:
	if OS.has_feature("mobile"): settings.shadows = false     # phones: on in Pause if the phone can take it
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			for k in d: if settings.has(k): settings[k] = d[k]
			# rev 2: the PS1 wobble made textures swim; it's off unless chosen again
			if int(d.get("settings_rev", 1)) < 2: settings.wobble = 0.0; settings.settings_rev = 2
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, float(settings.volume))))

## data/demo.json "hide_placeholders": the demo can go out before the writing is in. Placeholder
## lines are skipped and placeholder writing on walls isn't drawn (nothing is written in their place).
func hides_placeholders() -> bool:
	return bool(demo.get("hide_placeholders", false))

static func is_placeholder(t: String) -> bool:
	return t.contains("have to write this later")

func _process(delta: float) -> void:
	if level and is_instance_valid(level) and not get_tree().paused and not busy:
		run.time += delta
