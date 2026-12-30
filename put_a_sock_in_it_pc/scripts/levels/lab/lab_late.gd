extends Level
## The Lab: LATE (docs/LAB.md). An experiment: sound that comes from where he was. His footsteps
## are heard three seconds late, from where he stood when he made them, and that is where
## the noise is: the blind listener in here hunts the late ones. So it follows where he's been,
## a few steps behind. Keep moving and it's always behind him. Stop, and his last steps catch up
## with him and so does it. Across the hall: three bells to ring (each a noise where it is, now),
## then the door opens.

const SIZE := 16.0
const DELAY := 3.0
var listener: Inhabitant
var _queue: Array = []          # [{t, sound, db, at, loud}]
var played := 0                 # (late steps heard: the test counts them)
var bells := [false, false, false]
const BELLS := [Vector3(-6.5, 0, -6.5), Vector3(6.5, 0, -6.5), Vector3(6.5, 0, 5.0)]
var _t := 0.0

func build() -> void:
	add_to_group("level")
	var e := env.environment
	e.ambient_light_color = Color("1e1c1a"); e.ambient_light_energy = 0.3
	e.fog_density = 0.04
	LabKit.room(world, Vector3.ZERO, SIZE, SIZE, 3.5, Tex.mat("concrete", 0.6), Tex.mat("metlakh", 1.0))
	for p in [Vector3(-4, 3.3, -4), Vector3(4, 3.3, 4), Vector3(4, 3.3, -4), Vector3(-4, 3.3, 4)]:
		LabKit.lamp(world, p, Color("c8d0ff"), 0.6, 7.0)
	# low walls to go round
	for w in [[Vector3(-2.0, 0.6, -2.5), Vector3(6.0, 1.2, 0.3)], [Vector3(3.0, 0.6, 2.0), Vector3(0.3, 1.2, 5.0)], [Vector3(-4.0, 0.6, 3.5), Vector3(4.0, 1.2, 0.3)]]:
		Build.box(world, w[0], w[1], Tex.mat("concrete", 0.6))
	for i in BELLS.size():
		var at: Vector3 = BELLS[i]
		Build.box(world, at + Vector3(0, 1.2, 0), Vector3(0.3, 0.35, 0.3), Tex.mat("brass", 1.0), false)
		var idx := i
		var u := Use.make(world, at + Vector3(0, 1.2, 0), Vector3(0.6, 0.8, 0.6),
			func(): return "" if bells[idx] else "Ring the bell", func(_p): ring(idx))
		u.name = "Bell%d" % i
	var gate := func(): return bells.all(func(b): return b)
	LabKit.portal(world, Vector3(0, 0, -SIZE * 0.5 + 0.05), 0.0, "LAB", "lab", "rings: 0 of 3", gate)
	LabKit.bake_nav(world)
	var prof: Dictionary = LabKit.PEOPLE["listener"].duplicate(true)
	prof["id"] = "late_listener"; prof["faction"] = "listener"; prof["hostile_to"] = ["kurt"]
	prof["body"]["model"] = "listener"
	prof["objectives"] = [{"type": "patrol", "points": [Vector3(0, 0, 0), Vector3(-5, 0, 5)], "wait": 4.0, "weight": 1.0}]
	listener = Inhabitant.new(prof); listener.level = self; listener.player = player
	world.add_child(listener); listener.global_position = Vector3(0, 0, -5.0)
	player.position = Vector3(0, 0, SIZE * 0.5 - 1.5)
	player.set_view(0.0, 0.0)
	player.step_hook = _step
	socko.visible = true

func _step(sound: String, db: float, at: Vector3, loud: float) -> void:
	_queue.append({"t": _t + DELAY, "sound": sound, "db": db, "at": at, "loud": loud})

func ring(i: int) -> void:
	if bells[i]: return
	bells[i] = true
	Sfx.play_at("bell_dull", BELLS[i] + Vector3(0, 1.2, 0), -4.0, 1.3)
	Game.make_noise(BELLS[i], 0.7)
	var n := bells.count(true)
	var note := world.find_children("*", "Label3D", true, false).filter(func(l): return (l as Label3D).text.begins_with("rings"))
	for l in note: (l as Label3D).text = "rings: %d of 3" % n
	hud.hint("The door's open." if n == 3 else "%d of 3." % n, 3.0)

func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	while not _queue.is_empty() and float(_queue[0].t) <= _t:
		var s: Dictionary = _queue.pop_front()
		Sfx.play_at(String(s.sound), s.at, float(s.db) + 4.0, randf_range(0.9, 1.05), 14.0)
		Game.make_noise(s.at, float(s.loud))
		played += 1

func on_player_down() -> void:
	set_cutscene(true)
	await Game.fade(1.0, 0.6)
	if not is_inside_tree(): return
	Game.change_level("lab_late", {"card": false, "fade": 0.01})

func begin() -> void:
	set_cutscene(false)
	await Game.fade(0.0, 0.6)
	hud.hint("You're heard three seconds late, from where you were. It's blind. Ring the three bells.", 7.0)
