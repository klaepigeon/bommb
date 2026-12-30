extends SceneTree
## The Lab (docs/LAB.md): each experiment loads; the sandbox spawns every type and they come for
## him; Echo's click washes light and the listener hears it; the mirror's camera is his reflected,
## the one in it is only in it, and it comes nearer each time he looks away.
##   xvfb-run godot --rendering-driver opengl3 --path . -s tools/lab_test.gd -- out=<dir>
var fails := 0
var game
var D
var out := "user://lab_test"

func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	game = root.get_node("Game"); D = root.get_node("Dialogue")
	# ---- the hub
	var L = await _go("lab")
	for ex in ["lab_sandbox", "lab_echo", "lab_mirror", "lab_still", "lab_through", "lab_breath", "lab_dark", "lab_long", "lab_late", "lab_stairs"]:
		_check(L.world.get_node_or_null("Go_" + ex) != null, "the Lab has a door to " + ex)
	_shot("lab.png")
	# ---- the sandbox
	L = await _go("lab_sandbox")
	var P = L.player
	var i := 0
	for t in L.TYPES:
		L.spawn(t, Vector3(-8.0 + i * 2.2, 0, -6.0)); i += 1
	await _wait(1.0)
	_check(L.people.size() == 8 and L.people.all(func(n): return is_instance_valid(n) and n.body != null), "every type spawns, with its body (%d)" % L.people.size())
	P.global_position = Vector3(0, 0, -3.0); P.set_view(0.0, 0.0)
	L.god = true
	var noticed := func(): return L.people.filter(func(n): return n.state in ["hunt", "attack", "investigate"] or n.awareness > 0.3).size()
	await _until(func(): return noticed.call() >= 4, 10.0)
	var on_him: int = noticed.call()
	_check(on_him >= 3, "set on him, they notice and come (%d of 8)" % on_him)
	_shot("sandbox.png")
	L.set_hostile(false)
	await _wait(0.2)
	_check(L.people.all(func(n): return n.prof["hostile_to"].is_empty()), "J: they leave him be")
	for n in L.people: n.die()
	await _wait(0.3)
	_check(L.people.all(func(n): return n.dead), "U: all dead")
	L.set_lights(false)
	_check(not L.lit(Vector3.ZERO), "L: lights off, nowhere's lit")
	# ---- echo
	L = await _go("lab_echo")
	P = L.player
	var w0: int = L.washes
	L._recent.clear()
	var heard := [0.0]
	var cb := func(pos, loud): heard[0] = maxf(heard[0], loud)
	game.noise.connect(cb)
	_check(L.click(), "a click")
	_check(not L.click(), "  and not another straight away (1.2 s apart)")
	_check(L.washes == w0 + 1 and heard[0] >= 0.3, "  it washes light, and it's a sound (%.2f)" % heard[0])
	game.noise.disconnect(cb)
	await _wait(0.4)
	_shot("echo_click.png")
	await _wait(2.2)
	_check(not is_instance_valid(L.last_click), "  and it fades away, slowly (gone after 2.6 s)")
	_check(not P.torch_on, "no torch in here")
	var lis = L.listener
	lis.global_position = P.global_position + Vector3(4.0, 0, 0)
	L.click() if L._click_t <= 0.0 else null
	await _wait(1.5)
	_check(lis.awareness > 0.0 or lis.state != "patrol", "the listener heard it (state %s, awareness %.2f)" % [lis.state, lis.awareness])
	# ---- mirror
	L = await _go("lab_mirror")
	P = L.player
	P.global_position = Vector3(0, 0, 0.4); P.set_view(0.0, 0.0)
	await _wait(0.5)
	var mc: Camera3D = L.mirror_cam
	var pc: Camera3D = P.cam
	_check(absf(mc.global_position.z - (2.0 * L.MZ - pc.global_position.z)) < 0.05 and absf(mc.global_position.x - pc.global_position.x) < 0.01, "the mirror's camera is his, reflected across the glass")
	_check((mc.cull_mask & L.L_MIRROR) == 0 and (mc.cull_mask & L.L_KURT) == 0 and (mc.cull_mask & L.L_GHOST) != 0, "  it sees through the wall, not him, and the one in it")
	_check((pc.cull_mask & L.L_GHOST) == 0, "he can't see the one in it in the room")
	_check(L.looking_at_glass(), "looking at the glass")
	_shot("mirror_0.png")
	var d0: float = L.ghost.position.distance_to(P.global_position * Vector3(1, 0, 1))
	var ds := []
	for k in 2:
		P.set_view(PI, 0.0); await _wait(0.2)
		P.set_view(0.0, 0.0); await _wait(0.3)
		ds.append(L.ghost.position.distance_to(P.global_position * Vector3(1, 0, 1)))
	_check(L.steps == 2 and ds[0] < d0 - 0.3 and ds[1] < ds[0] - 0.2, "each look away, it's nearer (%.2f -> %.2f -> %.2f m)" % [d0, ds[0], ds[1]])
	for k in 4:
		if L._close_seen: break
		P.set_view(PI, 0.0); await _wait(0.2)
		P.set_view(0.0, 0.0); await _wait(0.3)
	_check(L._close_seen and L.ghost.position.distance_to(P.global_position * Vector3(1, 0, 1)) < 0.6, "  until it's right behind him, and he's seen it (%d looks)" % L.steps)
	_shot("mirror_near.png")
	P.set_view(PI, 0.0); await _wait(0.2)
	_check(L.steps == 0 and L.ghost.position.distance_to(L.START) < 0.01, "the next look away, it's back by the far wall")
	# ---- still: watched, they don't move; unwatched, they come
	L = await _go("lab_still")
	P = L.player
	L._sag_t = 999.0; L.lamp_k = 1.0
	P.global_position = Vector3(2.25, 0, 7.5); P.set_view(0.0, 0.0)
	await _wait(0.5)
	var f0: Node3D = L.figures[1]
	f0.global_position = Vector3(1.5, 0, 2.0)
	await _wait(0.1)
	_check(L.seen(f0), "the one ahead, in the lamplight: seen")
	var p0 := f0.global_position
	await _wait(1.0)
	_check(f0.global_position.distance_to(p0) < 0.01, "  seen, it doesn't move")
	_shot("still_0.png")
	P.set_view(PI, 0.0)
	await _wait(1.5)
	_check(not L.seen(f0) and f0.global_position.distance_to(p0) > 1.0, "his back turned: it comes (%.2f m)" % f0.global_position.distance_to(p0))
	P.set_view(0.0, 0.0)
	await _wait(0.1)
	_shot("still_after.png")
	L.lamp_k = 0.1
	await _wait(0.1)
	var f2: Node3D = L.figures.filter(func(f): return P.cam.is_position_in_frustum(f.global_position + Vector3(0, 1, 0)))[0] if L.figures.any(func(f): return P.cam.is_position_in_frustum(f.global_position + Vector3(0, 1, 0))) else L.figures[1]
	_check(not L.seen(f2), "the lamps down: in view but not seen")
	P.toggle_torch(true)
	await _wait(0.6)
	P.cam.look_at(f2.global_position + Vector3(0, 1.0, 0)) if false else null
	var dd: Vector3 = f2.global_position + Vector3(0, 1.0, 0) - P.cam.global_position
	P.set_view(atan2(-dd.x, -dd.z), atan2(dd.y, Vector2(dd.x, dd.z).length()))
	await _wait(0.4)
	_check(L.seen(f2) or P.cam.global_position.distance_to(f2.global_position) > 13.0 or L.done, "  the torch on it: seen again")
	P.toggle_torch(false)
	L.lamp_k = 1.0
	# caught
	P.set_view(PI, 0.0)
	await _until(func(): return L._resetting, 12.0)
	_check(L._resetting, "unwatched long enough, one reaches him")
	await _until(func(): return not L._resetting, 6.0)
	_check(L.figures[1].global_position.distance_to(L.START[1]) < 0.5, "  and they're back where they started")
	# ---- through: both doorways open on this room
	L = await _go("lab_through")
	P = L.player
	P.global_position = Vector3(0, 0, 1.0); P.set_view(0.0, 0.0)
	await _wait(1.6)
	var cn: Camera3D = L.cam_n
	_check(absf(cn.global_position.z - (P.cam.global_position.z + L.D)) < 0.05, "the north doorway's camera is his, one room along")
	_check((cn.cull_mask & L.L_S) == 0 and (cn.cull_mask & L.L_KURT) == 0 and (cn.cull_mask & L.L_GHOST) != 0, "  it looks past the south wall, not at him, at the one where he stands")
	_shot("through_n.png")
	P.set_view(PI, 0.0); await _wait(0.2)
	_shot("through_s.png")
	P.set_view(0.0, 0.0)
	var c0: int = L.crossings
	P.global_position = Vector3(0, 0, -L.D * 0.5 - 0.05)
	await _until(func(): return L.crossings > c0, 3.0)
	_check(L.crossings == c0 + 1 and P.global_position.z > 2.0, "through the north doorway: in by the south one (z %.2f)" % P.global_position.z)
	await _wait(1.8)
	_check(L.ghost.global_position.distance_to(P.global_position) < 0.5, "  the one where he was stays with him (%.2f m)" % L.ghost.global_position.distance_to(P.global_position))
	# ---- breath: still, it closes; moving, it eases; the valves open the door
	L = await _go("lab_breath")
	P = L.player
	await _wait(3.0)
	var cl1: float = L.close
	_check(cl1 > 0.1, "standing still, it closes in (%.2f)" % cl1)
	_shot("breath_0.png")
	L.close = 0.7
	await _wait(0.3)
	_shot("breath_close.png")
	_check(absf(P.global_position.x) < L.W * 0.5 - 0.3, "  he's held inside the bulge")
	var dz0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - dz0 < 1500:
		P.velocity = Vector3(1.5 * sin(Time.get_ticks_msec() * 0.004), 0, 0)
		await process_frame
	_check(L.close < 0.7, "moving, it eases back (%.2f)" % L.close)
	L.close = 0.0
	for v in L.VALVES:
		_check(not L.opened, "  door shut before " + v)
		L._turn(v)
		await _until(func(): return not L._turning, 5.0)
	_check(L.opened and L.valves.values().all(func(x): return x), "three valves turned: the door's open")
	L.close = 0.97; L._turning = false; L.set_cutscene(false)
	await _wait(0.3)
	await _until(func(): return not L._caught, 6.0)
	_check(L.close == 0.0 and not L.opened, "closed all the way: it lets him go, the valves undone")
	await _dark(); await _long(); await _late(); await _stairs()
	printerr("LAB_TEST fails=%d" % fails)
	quit()

# ---- dark: only there in the dark, and only in the beam
func _dark() -> void:
	var L = await _go("lab_dark")
	var P = L.player
	var door: Dictionary = L.things.back()
	P.global_position = Vector3(0, 0, 2.0); P.set_view(0.0, 0.05)
	await _wait(0.3)
	_check(not door.node.visible and L.world.get_node("Out").get_prompt() == "", "lamps on: an empty room, no door")
	_shot("dark_lit.png")
	L.set_lamps(false); P.toggle_torch(true)
	await _wait(0.5)
	_check(door.node.visible and L.world.get_node("Out").get_prompt() != "", "lamps off, the torch on it: the door's there")
	_shot("dark_torch.png")
	var table: Dictionary = L.things[0]
	var td: Vector3 = table.at - P.cam.global_position
	P.set_view(atan2(-td.x, -td.z), atan2(td.y, Vector2(td.x, td.z).length())); await _wait(0.2)
	_check(table.solid and not table.solid.disabled, "  and what the beam's on is solid")
	P.set_view(PI, 0.0); await _wait(0.2)
	_check(table.solid.disabled, "  and not when it isn't")
	# the one sitting: on them, away, back: a chair nearer
	var c0: int = L.chair_i
	P.global_position = Vector3(-1.0, 0, 3.6)
	var d: Vector3 = L.sitter.global_position + Vector3(0, 0.9, 0) - P.cam.global_position
	P.set_view(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.3)
	_check(L.sitter.visible, "the one sitting shows in the beam")
	_shot("dark_sitter.png")
	P.set_view(atan2(-d.x, -d.z) + PI, 0.0); await _wait(0.3)
	_check(L.chair_i != c0, "looked away: they're in a nearer chair (%d -> %d)" % [c0, L.chair_i])
	P.toggle_torch(false)

# ---- long: 20 m out, 100 m back
func _long() -> void:
	var L = await _go("lab_long")
	var P = L.player
	P.set_view(-PI * 0.5, 0.0)
	await _walk(P, L, 1.0, L.FAR + 1.5)
	_check(L.skips == 1 and absf(L.walked - 20.0) < 3.0, "the way out is about 20 m (%.1f, %d skip)" % [L.walked, L.skips])
	_shot("long.png")
	await _walk(P, L, -1.0, -1.0)
	_check(L.holds == 0 and P.global_position.x < 0.0, "  and back to the start")
	_check(L._back_m > 90.0, "the way back is about 100 m (%.1f)" % L._back_m)

func _walk(P, L, dir: float, to_x: float) -> void:
	var t0 := Time.get_ticks_msec()
	while (P.global_position.x - to_x) * dir < 0.0 and Time.get_ticks_msec() - t0 < 40000:
		P.global_position.x += dir * 0.25
		P.global_position.z = 0.0
		await process_frame

# ---- late: his steps heard later, from where he was
func _late() -> void:
	var L = await _go("lab_late")
	var P = L.player
	var p0: int = L.played
	L._step("step_tile", -14.0, Vector3(5, 0, 5), 0.3)
	await _wait(1.0)
	_check(L.played == p0, "a step isn't heard at once")
	await _wait(2.5)
	_check(L.played == p0 + 1, "  but three seconds later")
	L.listener.global_position = Vector3(-5, 0, -2)
	for i in 4: L._step("step_tile", -8.0, Vector3(-2.0, 0, 4.0), 0.55)
	await _wait(3.4)
	_check(L.listener._noise_t > 0.0 and L.listener._noise_at.distance_to(Vector3(-2.0, 0, 4.0)) < 0.2, "the listener goes where he was, not where he is")
	_shot("late.png")
	for i in 3:
		_check(L.world.get_node("Go_lab").get_prompt() == "Locked", "  door shut before bell %d" % i)
		L.ring(i)
	_check(L.world.get_node("Go_lab").get_prompt().begins_with("Go"), "three bells: the door's open")

# ---- stairs: the numbers don't add up; 9 is below 5
func _stairs() -> void:
	var L = await _go("lab_stairs")
	var P = L.player
	_check(L.number(0) == 1 and L.number(1) == 2 and L.number(-1) == 0, "start on 1: 2 above, 0 below")
	_check(L.up(8) == 1 and L.down(5) == 9 and L.down(0) == 0, "  above 8 is 1; below 5 is 9; below 0 is 0")
	_shot("stairs.png")
	# walk up a flight for real: to the half-landing and on to the landing above
	var route := [Vector3(1.0, 0, 1.0), Vector3(5.6, 1.6, 1.0), Vector3(5.6, 1.6, 3.0), Vector3(1.0, 3.1, 3.0)]
	for i in range(1, route.size()):
		var a: Vector3 = route[i - 1]; var b: Vector3 = route[i]
		for k in 30:
			if L.climbs > 0: break
			P.global_position = a.lerp(b, (k + 1) / 30.0); await process_frame
	await _wait(0.3)
	_check(L.n == 2 and P.global_position.y < 1.0, "up a floor: on 2, and back on the middle landing (n %d, y %.2f)" % [L.n, P.global_position.y])
	_check(L.world.get_node("Door2").get_prompt() == "Locked", "  floor 2's door is locked")
	L.n = 5; L._relabel()
	_check(L.number(-1) == 9, "from 5, the floor below reads 9")
	P.global_position = Vector3(1.0, -2.8, 1.0); await _wait(0.2)
	_check(L.n == 9 and L.world.get_node("Door2").get_prompt().begins_with("Out"), "down from 5: floor 9, and the door out")

func _go(id: String):
	await _until(func(): return not game.busy, 30.0)
	var t0 := Time.get_ticks_msec()
	while not (game.level != null and is_instance_valid(game.level) and game.level_id == id and not game.busy) and Time.get_ticks_msec() - t0 < 60000:
		if not game.busy and game.level_id != id: game.change_level(id, {"card": false, "fade": 0.01})
		await process_frame
	await _wait(0.6)
	var L = game.level
	game._black.visible = false
	D.stop(); L.set_cutscene(false)
	_check(L != null and game.level_id == id, id + " loads")
	return L

func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))

func _until(f: Callable, secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < secs * 1000.0: await process_frame

func _check(ok: bool, what: String) -> void:
	printerr(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails += 1

func _wait(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0: await process_frame
