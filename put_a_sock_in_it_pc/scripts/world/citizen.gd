class_name Citizen
extends Node3D
## Someone stranded in the town behind the hole (docs/TOWN.md). Each wants one state of the world
## (a WorldGoal) and doesn't care how it comes about. Helped, they give Kurt one of the things the
## way out needs. Who they are and what they say is for Ki or Jules: their lines live in
## data/dialogue/town.json under "<id>_ask", "<id>_hint", "<id>_thanks", "<id>_after"
## (placeholders for now).
##
## A PlayStation-budget body (assets/people_psx/<id>.glb, PSXPerson), stood in a natural pose from
## the rig's T-pose, breathing; turns to Kurt when he's close; cowers when Marta is near (and goes
## quiet: talking to them then is a whisper that doesn't carry).

signal helped(c: Citizen)

var id := ""
var goal: WorldGoal
var body: Node3D
var level: Node
var _sk: Skeleton3D
var _rest := {}            # bone -> local rest rotation (Quaternion)
var _t := 0.0
var _cower := 0.0
var _turn := 0.0
var talk: Hotspot

static func make(level_: Node, id_: String, at: Vector3, facing: float, g: WorldGoal) -> Citizen:
	var c := Citizen.new(); c.id = id_; c.level = level_; c.goal = g
	c.name = "Citizen_" + id_
	c.position = at; c.rotation.y = facing
	return c

func _ready() -> void:
	body = PSXPerson.make(id)
	add_child(body)
	body.rotation.y = PI          # (MakeHuman faces +Z; the game's people face -Z)
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		_sk = sks[0]
		for i in _sk.get_bone_count(): _rest[_sk.get_bone_name(i)] = _sk.get_bone_rest(i).basis.get_rotation_quaternion()
	if goal:
		goal.level = level
		if not goal.is_inside_tree(): level.world.add_child(goal) if level.get("world") else get_parent().add_child(goal)
		goal.achieved.connect(_on_met)
	talk = Hotspot.make(self, global_position + Vector3(0, 0.95, 0), Vector3(0.7, 1.8, 0.7), "Talk", func(_p = null): _talk())
	set_meta("noise_ignore", true)

## Has Kurt helped them already (this run or a saved one)?
func is_helped() -> bool: return Game.flag("town_" + id)

func _talk() -> void:
	var quiet := _cower > 0.5
	var key := id + ("_after" if is_helped() else ("_hint" if goal and goal.progress > 0.2 else "_ask"))
	if not Dialogue.has(key): key = id + "_ask"
	Dialogue.play(key)
	if not quiet: Game.make_noise(global_position, 0.25)     # voices carry; Marta hears talk

func _on_met(_g: WorldGoal) -> void:
	if is_helped(): return
	Game.set_flag("town_" + id)
	if Dialogue.has(id + "_thanks"): Dialogue.play(id + "_thanks")
	helped.emit(self)

func _process(delta: float) -> void:
	_t += delta
	var player: Node3D = level.get("player") if level else null
	var marta: Node3D = level.get("marta") if level else null
	# cower when she's close
	var want_cower := 0.0
	if marta and is_instance_valid(marta) and marta.visible and marta.global_position.distance_to(global_position) < 9.0: want_cower = 1.0
	_cower = lerpf(_cower, want_cower, 1.0 - exp(-3.0 * delta))
	# turn to Kurt when he's close (and she isn't)
	var want_turn := 0.0
	if player and player.global_position.distance_to(global_position) < 4.5 and _cower < 0.5:
		var d := to_local(player.global_position)
		want_turn = clampf(atan2(-d.x, -d.z), -1.4, 1.4)
	_turn = lerp_angle(_turn, want_turn, 1.0 - exp(-4.0 * delta))
	body.rotation.y = PI + _turn
	_pose()

# ------------------------------------------------------------------ pose (no animation clips: built from the rest)
## Rotate a bone by `b`, a rotation in the body's space applied to its rest pose (so "arm down"
## means the same on every MakeHuman rig). Against the parent's rest, not its pose: simple, and
## no stale reads mid-update.
func _rot_body(bone: String, b: Basis) -> void:
	var i := _sk.find_bone(bone)
	if i < 0: return
	var p := _sk.get_bone_parent(i)
	var parent_g := _sk.get_bone_global_rest(p).basis.orthonormalized() if p >= 0 else Basis()
	var want_g := b * (parent_g * Basis(_rest[bone]))
	_sk.set_bone_pose_rotation(i, (parent_g.inverse() * want_g).get_rotation_quaternion())

func _pose() -> void:
	if _sk == null: return
	var br := sin(_t * TAU / 3.6)
	var c := _cower
	var X := Vector3.RIGHT; var Z := Vector3.BACK
	_rot_body("spine_01", Basis(X, 0.04 * br + c * 0.35))
	_rot_body("spine_02", Basis(X, c * 0.25))
	_rot_body("neck_01", Basis(X, c * 0.3))
	_rot_body("head", Basis(Vector3.UP, sin(_t * 0.3) * 0.08))
	# arms down at the sides from the T, a little forward; cowering, up toward the face
	_rot_body("upperarm_l", Basis(X, -0.12 - c * 0.9) * Basis(Z, -(1.25 - c * 0.6)))
	_rot_body("upperarm_r", Basis(X, -0.12 - c * 0.9) * Basis(Z, 1.25 - c * 0.6))
	_rot_body("lowerarm_l", Basis(X, -0.15 - c * 1.6))
	_rot_body("lowerarm_r", Basis(X, -0.15 - c * 1.6))
	# knees bend when cowering
	_rot_body("thigh_l", Basis(X, -c * 0.9)); _rot_body("thigh_r", Basis(X, -c * 0.9))
	_rot_body("calf_l", Basis(X, c * 1.6)); _rot_body("calf_r", Basis(X, c * 1.6))
	body.position.y = -c * 0.35
