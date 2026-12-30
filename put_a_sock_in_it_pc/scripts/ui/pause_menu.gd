class_name PauseMenu
extends CanvasLayer
## Pause: resume, settings (look speed, volume, invert, the touch controls' size, opacity and
## layout), restart from the last checkpoint, back to the title. Big touch-friendly rows.

var touch: TouchControls
var _root: Control
var _box: VBoxContainer
var _checks := {}
var _help: Label
var _help_pad := ""

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = ColorRect.new(); (_root as ColorRect).color = Color(0, 0, 0, 0.72)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var sc := ScrollContainer.new(); sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 80; sc.offset_right = -80; sc.offset_top = 40; sc.offset_bottom = -40
	_root.add_child(sc)
	_box = VBoxContainer.new(); _box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 12)
	sc.add_child(_box)
	_title("PAUSED")
	_button("Resume", close)
	_slider("Look sensitivity", 0.2, 3.0, "sensitivity")
	_slider("Volume", 0.0, 1.0, "volume")
	_check("Invert look", "invert_y")
	_check("Touch controls", "force_touch")
	_check("Reduce flashing (recommended)", "reduce_flashing")
	_check("Camera sway (breathing, landing)", "sway")
	_check("Hit-stop", "hitstop")
	_slider("PS1 wobble", 0.0, 1.0, "wobble")
	_check("Film effects (grain, dither)", "post_fx")
	_check("Shadows", "shadows")
	_slider("Field of view", 60.0, 100.0, "fov")
	_slider("Resolution (lower: chunkier)", 0.25, 1.0, "render_scale", Game.apply_render)
	if not OS.has_feature("mobile"):
		_check("Fullscreen (F11)", "fullscreen", Game.apply_display)
		_check("Vsync", "vsync", Game.apply_display)
		_fps_cap()
	_slider("Button size", 0.6, 1.8, "touch_scale")
	_slider("Button opacity", 0.15, 1.0, "touch_opacity")
	_button("Move buttons", func(): close(); if touch: touch.editing = true)
	_button("Reset buttons", func(): if touch: touch.reset_layout())
	if not OS.has_feature("mobile"): _controls()
	_button("Restart from checkpoint", func(): close(); Game.restart_level())
	_button("Quit to title", func(): close(); Game.to_title())
	var help := Label.new(); _help = help
	_help_pad = "Gamepad: sticks · A use · B crouch · X reload · Y hurry · RB torch · RT hit / fire · LB throw · D-pad up holster · D-pad down power · Back skills · LT turn over · L3 run · R3 hold breath · D-pad left / right lean · Start pause"
	_help_text()
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 16); help.add_theme_color_override("font_color", Color("9a917e"))
	_box.add_child(help)
	visible = false

func _title(t: String) -> void:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color("d8cdb4")); _box.add_child(l)

func _button(t: String, cb: Callable) -> void:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb); _box.add_child(b)

func _slider(t: String, lo: float, hi: float, key: String, then := Callable()) -> void:
	var h := HBoxContainer.new()
	var l := Label.new(); l.text = t; l.custom_minimum_size = Vector2(260, 0); l.add_theme_font_size_override("font_size", 22)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 0.01; s.value = float(Game.settings[key])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.custom_minimum_size = Vector2(0, 48)
	s.value_changed.connect(func(v):
		Game.settings[key] = v; Game.save_settings()
		if then.is_valid(): then.call())
	h.add_child(l); h.add_child(s); _box.add_child(h)

func _check(t: String, key: String, then := Callable()) -> void:
	var c := CheckButton.new(); c.text = t; c.button_pressed = bool(Game.settings[key])
	c.add_theme_font_size_override("font_size", 22); c.custom_minimum_size = Vector2(0, 52)
	c.toggled.connect(func(v):
		Game.settings[key] = v; Game.save_settings()
		if then.is_valid(): then.call())
	_checks[key] = c
	_box.add_child(c)

const FPS_CAPS := [0, 30, 60, 120, 144, 240]

func _fps_cap() -> void:
	var h := HBoxContainer.new()
	var l := Label.new(); l.text = "Frame rate cap"; l.custom_minimum_size = Vector2(260, 0); l.add_theme_font_size_override("font_size", 22)
	var o := OptionButton.new(); o.add_theme_font_size_override("font_size", 22); o.custom_minimum_size = Vector2(200, 48)
	for c in FPS_CAPS: o.add_item("None" if c == 0 else str(c))
	o.selected = maxi(0, FPS_CAPS.find(int(Game.settings.get("max_fps", 0))))
	o.item_selected.connect(func(i): Game.settings.max_fps = FPS_CAPS[i]; Game.save_settings(); Game.apply_render())
	h.add_child(l); h.add_child(o); _box.add_child(h)

## Keyboard: one row per action, click its key, press the new one (Esc cancels).
var _key_btns := {}
var _waiting := ""

func _controls() -> void:
	var l := Label.new(); l.text = "Keys (click one, then press the new key; Esc cancels)"
	l.add_theme_font_size_override("font_size", 22); l.add_theme_color_override("font_color", Color("d8cdb4"))
	_box.add_child(l)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 16)
	for a in Game.REBINDABLE:
		var n := Label.new(); n.text = Game.ACTION_NAMES[a]; n.add_theme_font_size_override("font_size", 20)
		n.custom_minimum_size = Vector2(220, 0)
		var b := Button.new(); b.custom_minimum_size = Vector2(150, 44); b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): _waiting = a; _refresh_keys(); b.text = "..."); b.name = "Key_" + a
		_key_btns[a] = b
		g.add_child(n); g.add_child(b)
	_box.add_child(g)
	_button("Default keys", func(): Game.reset_keys(); _refresh_keys())
	_refresh_keys()

func _refresh_keys() -> void:
	for a in _key_btns:
		_key_btns[a].text = OS.get_keycode_string(Game.key_for(a))
	_help_text()

## The keyboard line of the help, from the keys as bound now.
func _help_text() -> void:
	if not _help: return
	var k := func(a): return Game.key_name(a)
	var mv := "%s%s%s%s" % [k.call("move_forward"), k.call("move_left"), k.call("move_back"), k.call("move_right")]
	_help.text = ("Keyboard: %s move · mouse look · %s use / drop · %s run · %s crouch · %s torch · LMB hit / fire (hold: heavy) · %s or MMB throw · %s holster · %s power · %s skills · RMB or %s turn over · %s / %s lean · %s hold breath · %s reload · %s hurry dialogue · 1-4 choose · Esc pause\n" % [
		mv, k.call("interact"), k.call("sprint"), k.call("crouch"), k.call("torch"), k.call("throw"), k.call("holster"), k.call("power"),
		k.call("skills"), k.call("inspect"), k.call("lean_left"), k.call("lean_right"), k.call("hold_breath"), k.call("reload"), k.call("skip")]) + _help_pad

func _input(e: InputEvent) -> void:
	if _waiting == "" or not visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
		if k != KEY_ESCAPE and k != KEY_P and k != KEY_F11: Game.bind_key(_waiting, k)
		_waiting = ""; _refresh_keys()
		get_viewport().set_input_as_handled()

func open() -> void:
	if Game.busy: return
	for k in _checks: _checks[k].set_pressed_no_signal(bool(Game.settings[k]))
	_refresh_keys()   # F11 changes one behind its back
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	visible = false
	get_tree().paused = false

func _unhandled_input(e: InputEvent) -> void:
	if _waiting != "": return
	if e.is_action_pressed("pause"):
		if touch and touch.editing: touch.editing = false; touch._save_layout(); return
		if visible: close()
		else: open()
		get_viewport().set_input_as_handled()
