extends SceneTree
## The town woven through the maze (docs/TOWN.md): every citizen's goal met by more than one
## means, because the game checks what's true, not how. And 48's door opens only when all five
## have been helped.
##   godot --headless --path . -s tools/town_test.gd
var game
var fails := 0
var L

func _check(ok: bool, what: String) -> void:
	printerr(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails += 1

func _until(cond: Callable, secs: float, what: String) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if cond.call(): _check(true, what); return
		await physics_frame
	_check(false, what + " (timed out)")

func _load() -> void:
	for cid in ["citizen_a", "citizen_b", "citizen_c", "citizen_d", "citizen_e"]: game.flags.erase("town_" + cid)
	for i in 5:
		game.change_level("flesh47", {"card": false, "fade": 0.01})
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000 and (game.level == null or game.level_id != "flesh47" or game.busy): await process_frame
		if game.level and game.level_id == "flesh47": break
	L = game.level
	for i in 30: await physics_frame
	L.set_cutscene(false)
	L.marta.active = false
	L.marta.global_position = L.centre(L.maze.exit) + Vector3(0, 0, 0)

func _cit(id: String):
	for c in L.citizens: if c.id == id: return c
	return null

func _initialize() -> void:
	await process_frame
	game = root.get_node("Game")
	Engine.time_scale = 4.0
	# ---- pass 1: one set of means
	await _load()
	_check(L.citizens.size() == 5, "five citizens in the town")
	_check(L.exit_door.locked, "48's door starts locked")
	var streets := 0
	for y in L.maze.h: for x in L.maze.w: if L.maze.theme[Vector2i(x, y)] in L.TOWN: streets += 1
	_check(streets >= 15, "the town is woven through it (%d street/square cells)" % streets)
	# light: relight the lamp
	var a = _cit("citizen_a")
	var lamp = null; var bd := 1e9
	for g in L.gas_lamps:
		var dd: float = g.global_position.distance_to(a.global_position)
		if not g.lit and dd < bd: bd = dd; lamp = g
	_check(lamp != null, "citizen_a's lamp is out")
	var lux0: float = WorldGoal.light_at(a.goal, a.goal.global_position)
	_check(lux0 < 7.0 * 0.7, "citizen_a starts in the dark (%.1f of 7: windows and fill don't solve it)" % lux0)
	if lamp: lamp.light()
	await _until(func(): return a.is_helped(), 20.0, "light: relighting the lamp helps citizen_a")
	# weight: Kurt and one heavy crate on the plate
	var c = _cit("citizen_c")
	var crate = _nearest_crate(c.goal.global_position, true)
	crate.global_position = c.goal.global_position + Vector3(0.3, 0.5, 0); crate.wake()
	L.player.global_position = c.goal.global_position + Vector3(-0.35, 0.05, 0)
	await _until(func(): return c.is_helped(), 20.0, "weight: Kurt + a heavy crate on the plate helps citizen_c")
	# away: she's far off and Kurt is with them
	var b = _cit("citizen_b")
	L.player.global_position = b.global_position + Vector3(0.8, 0.05, 0.0)
	await _until(func(): return b.is_helped(), 30.0, "away: Marta far off, Kurt there, helps citizen_b")
	# blocked: two heavy crates shoved into the doorway
	var d = _cit("citizen_d")
	var gp: Vector3 = d.goal.global_position; var ac: Vector3 = d.goal.params.across
	var w: float = d.goal.params.w
	var k := 0
	for cr in _crates_near(d.global_position, 8.0):
		if k >= 4: break
		cr.global_position = gp + ac * lerpf(-w * 0.25, w * 0.25, k % 2) + Vector3(0, 0.4 + (0.8 if k >= 2 else 0.0), 0); cr.wake(); k += 1
	if w > 2.0:
		# a wide opening: more stuff (a wardrobe's worth)
		for j in 4:
			L._crate(gp + ac * lerpf(-w * 0.45, w * 0.45, j / 3.0) + Vector3(0, 0.8 * (j % 2), 0), true)
	await _until(func(): return d.is_helped(), 20.0, "blocked: crates in the doorway help citizen_d")
	# delivered: knock it off the shelf with a thrown crate, then carry it over
	var e = _cit("citizen_e")
	var radio = e.goal.params.thing
	var p0: Vector3 = radio.global_position
	# thrown from the middle of the shelf's cell, at it
	var to_c: Vector3 = L.centre(L.cell_of(p0)) - Vector3(p0.x, 0, p0.z); to_c.y = 0; to_c = to_c.normalized()
	var cc: Vector3 = p0 + to_c * 1.8 + Vector3(0, -0.3, 0)
	var thrown = L._crate(cc - Vector3(0, 0.25, 0), false)
	thrown.global_position = cc
	thrown.wake(); thrown.linear_velocity = (p0 - cc).normalized() * 10.0 + Vector3(0, 1.0, 0)
	await _until(func(): return not radio.freeze and radio.global_position.y < p0.y - 0.5, 10.0, "delivered: a thrown crate knocks the radio off the shelf")
	radio.global_position = e.global_position + Vector3(0.4, 1.0, 0.4); radio.linear_velocity = Vector3.ZERO
	await _until(func(): return e.is_helped(), 20.0, "delivered: the radio brought to citizen_e helps them")
	await _until(func(): return not L.exit_door.locked, 5.0, "all five helped: 48's door opens")
	# ---- she's bound by the same physics: crates are in her way
	await _marta_and_things(d)
	# ---- pass 2: other means for the same goals
	await _load()
	_check(L.exit_door.locked, "a fresh town: locked again")
	a = _cit("citizen_a")
	# the torch, held on them long enough
	L.player.global_position = a.global_position + (a.global_transform.basis.z * -2.2) + Vector3(0, 0.05, 0)
	L.player.toggle_torch(true)
	var aim_at: Vector3 = a.global_position + Vector3(0, 1.0, 0)
	await _until(func(): _aim(L.player, aim_at); return a.is_helped(), 40.0, "light: the torch held on citizen_a works too")
	L.player.toggle_torch(false)
	c = _cit("citizen_c")
	# no Kurt: crates alone (two heavy + three light = 126 kg)
	var j := 0
	for cr in _crates_near(c.goal.global_position, 30.0):
		if j >= 5: break
		cr.global_position = c.goal.global_position + Vector3((j % 3 - 1) * 0.42, 0.5 + (j / 3) * 0.9, 0); cr.wake(); j += 1
	L.player.global_position = c.goal.global_position + Vector3(2.5, 0.05, 0)
	await _until(func(): return c.is_helped(), 25.0, "weight: crates alone on the plate work too")
	e = _cit("citizen_e")
	radio = e.goal.params.thing
	await _climb_for(radio)
	# shot down: the pistol's impulse (as Pistol does: wake + impulse)
	var from: Vector3 = L.centre(L.cell_of(radio.global_position)) + Vector3(0, 1.6, 0)
	radio.shot(radio.global_position, (radio.global_position - from).normalized())
	await _until(func(): return radio.global_position.y < 1.0, 10.0, "delivered: shot off the shelf, it falls")
	printerr("TOWN fails=%d" % fails)
	quit()

func _marta_and_things(d) -> void:
	var m = L.marta
	L.player.global_position = L.centre(L.maze.start) + Vector3(0, 0.05, 0)
	# a light crate in a straight run: she shoves it out of her way
	var run = null
	for y in L.maze.h:
		for x in L.maze.w:
			var c := Vector2i(x, y)
			for dd in [Vector2i(1, 0), Vector2i(0, 1)]:
				if run == null and L.maze.inside(c + dd * 2) and L.maze.is_open(c, c + dd) and L.maze.is_open(c + dd, c + dd * 2) \
						and not L.maze.safe.has(c) and not L.maze.safe.has(c + dd) and not L.maze.safe.has(c + dd * 2) \
						and c.distance_to(L.maze.start) > 4: run = [c, dd]
	_check(run != null, "a straight run to test her in")
	if run == null: return
	var c0: Vector2i = run[0]; var dv: Vector2i = run[1]
	var cr = L._crate(L.centre(c0 + dv) + Vector3(0, 0.3, 0), false)
	var at0: Vector3 = cr.global_position
	m.global_position = L.centre(c0); m.active = true
	m.set_state("investigate"); m.go_to(L.centre(c0 + dv * 2))
	await _until(func(): return cr.global_position.distance_to(at0) > 0.4, 12.0, "Marta shoves a light crate in her way (it's not a ghost to her)")
	# citizen_d's barricade: she doesn't walk through it, she has to slam it
	var out_dir: Vector3 = d.goal.global_position - d.global_position; out_dir.y = 0; out_dir = out_dir.normalized()
	# a proper barricade: a heavy crate in the doorway, two more braced behind it (whatever pass 1
	# left there moved off first). Loose crates she just shoves into the room, as she should.
	for old in _crates_near(d.goal.global_position, 2.5): old.global_position = L.centre(L.maze.start) + Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1))
	for j in 3:
		L._crate(d.goal.global_position - out_dir * (0.05 + j * 0.82) - Vector3(0, d.goal.global_position.y, 0), true)
	for i in 30: await physics_frame
	var slams := [0]
	var on_noise := func(pos: Vector3, loud: float): if loud >= 1.0 and pos.distance_to(d.goal.global_position) < 3.0: slams[0] += 1
	game.noise.connect(on_noise)
	m.global_position = d.goal.global_position + out_dir * 2.2; m.global_position.y = 0.0
	m.set_state("investigate"); m.go_to(d.global_position)
	# (she's kept on it, the way a chase keeps her on him: re-targeted every second)
	var t0 := Time.get_ticks_msec(); var through := false; var last := -1
	while Time.get_ticks_msec() - t0 < 2500:
		await physics_frame
		if m.global_position.distance_to(d.global_position) < 1.0: through = true
	_check(not through, "the barricade holds her at first")
	await _until(func():
		var sec := int((Time.get_ticks_msec() - t0) / 1000)
		if sec != last:
			last = sec
			if m.state != "investigate" or m._pi >= m._path.size(): m.set_state("investigate"); m.go_to(d.global_position)
		return slams[0] > 0, 25.0, "held up by a braced barricade, she slams it (a loud noise at the doorway)")
	if slams[0] == 0: printerr("  (she ended at ", m.global_position, ", state ", m.state, "; citizen at ", d.global_position, ")")
	game.noise.disconnect(on_noise)
	m.active = false

## The climbing solution: out of reach from the cobbles; a crate under it, a mantle, stand, take it.
func _climb_for(radio) -> void:
	var p = L.player
	var hang: Vector3 = radio.global_position
	var cc: Vector3 = L.centre(L.cell_of(hang))
	var away: Vector3 = Vector3(cc.x - hang.x, 0, cc.z - hang.z).normalized()   # from the wall into the street
	# right under it: he can see it but not reach it
	p.global_position = Vector3(hang.x, 0.05, hang.z) + away * 0.45
	p.crouching = false
	for i in 20: _aim(p, hang); await physics_frame
	_check(p.target != radio, "the radio is out of reach from the cobbles (%.2f m above his eyes)" % (hang.y - p.cam.global_position.y))
	# a crate under it (the one he'd have carried over), and up he goes
	var cr = L._crate(Vector3(hang.x, 0, hang.z) + away * 0.35, false)
	for i in 20: await physics_frame
	p.global_position = Vector3(cr.global_position.x, 0.05, cr.global_position.z) + away * 0.75
	for i in 10: _aim(p, Vector3(cr.global_position.x, 0.4, cr.global_position.z)); await physics_frame
	p._yaw = atan2(away.x, away.z); p._pitch = 0.0; p._apply_view()
	p.stamina = 4.0
	for i in 5: await physics_frame
	p._try_mantle()
	for i in 90: await physics_frame
	_check(p.global_position.y > 0.4, "he mantles onto the crate (feet at %.2f)" % p.global_position.y)
	p.crouching = false
	for i in 30: _aim(p, hang); await physics_frame
	_check(p.target == radio, "standing on it, the radio's in reach")
	if p.target == radio: p._interact()
	for i in 5: await physics_frame
	_check(p.held == radio, "and he takes it down")
	if p.held: p.drop_held()
	p.global_position = L.centre(L.maze.start) + Vector3(0, 0.05, 0)
	for i in 10: await physics_frame
	radio.global_position = hang; radio.linear_velocity = Vector3.ZERO; radio.freeze = true

func _aim(p: Node3D, at: Vector3) -> void:
	var d: Vector3 = at - p.cam.global_position
	p._yaw = atan2(-d.x, -d.z); p._pitch = atan2(d.y, Vector2(d.x, d.z).length()); p._apply_view()

func _crates_near(at: Vector3, r: float) -> Array:
	var out := []
	for n in L.world.get_children():
		if n is RigidBody3D and n.get("label") != null and (n.label == "crate" or n.label == "heavy crate") and n.global_position.distance_to(at) < r: out.append(n)
	out.sort_custom(func(x, y): return x.global_position.distance_to(at) < y.global_position.distance_to(at))
	return out

func _nearest_crate(at: Vector3, heavy: bool):
	for cr in _crates_near(at, 40.0):
		if (cr.label == "heavy crate") == heavy: return cr
	return null
