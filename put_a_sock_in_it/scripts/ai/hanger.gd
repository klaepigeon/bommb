class_name Hanger
extends Node3D
## The hanger (docs/BASEMENT.md): something folded up against the ceiling of a low tunnel,
## hanging by its ankles from a mass of growth, arms down. It's blind. A noise under it (or
## within `reach` of the point under it) and it drops: the whole length of it, fast, arms first,
## and anything there is grabbed and hurt. Then it hangs there for a while, slack and open to a
## blow or a shot, before it hauls itself back up. Things thrown under it set it off as well as
## footsteps: that's the way past. Killed, it drops for good.

signal dropped(h: Hanger)
signal died(h: Hanger)

var ceiling := 2.6              # world y of the ceiling it hangs from
var reach := 0.9                # how near under it a noise has to be
var hp := 45.0
var dead := false
var state := "up"               # up, dropping, down, rising
var player: Player
var level: Node
var body: FleshBody
var _hit: StaticBody3D
var _t := 0.0
var drops := 0                  # (the test counts them)
var grabbed := false

const UP_Y := 0.0               # its feet at the ceiling, folded up against it
const DOWN_Y := -0.5            # let down on the growth, stretched out: head near the floor

func _ready() -> void:
	add_to_group("inhabitant")
	body = FleshBody.new({"model": "laundress", "height": 1.9})
	add_child(body)
	body.rotation.x = PI            # upside down, feet to the ceiling
	body.snap = 6.0
	body.position.y = UP_Y
	_fold(true)
	# the growth it hangs from
	var g := MeshInstance3D.new(); g.mesh = Build.box_mesh(Vector3(0.8, 0.25, 0.8)); g.material_override = Tex.mat("flesh_dark", 1.0, {"pulse": 0.01})
	add_child(g); g.position.y = -0.12
	_hit = StaticBody3D.new(); _hit.collision_layer = 8; _hit.collision_mask = 0; add_child(_hit)
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.4; cs.shape = cap
	_hit.add_child(cs)
	if not Game.noise.is_connected(_on_noise): Game.noise.connect(_on_noise)

func _exit_tree() -> void:
	if Game.noise.is_connected(_on_noise): Game.noise.disconnect(_on_noise)

func _fold(up: bool) -> void:
	if up:
		body.pose = {"hip_l": Vector3(-0.5, 0, 0.1), "hip_r": Vector3(-0.5, 0, -0.1), "kn_l": Vector3(0.9, 0, 0), "kn_r": Vector3(0.9, 0, 0),
			"spine": Vector3(-0.35, 0, 0), "chest": Vector3(-0.2, 0, 0), "sh_l": Vector3(-0.3, 0, 0.35), "sh_r": Vector3(-0.3, 0, -0.35), "head": Vector3(-0.3, 0, 0)}
	else:
		body.pose = {"sh_l": Vector3(0.3, 0, 0.5), "sh_r": Vector3(0.3, 0, -0.5), "el_l": Vector3(-0.4, 0, 0), "el_r": Vector3(-0.4, 0, 0), "head": Vector3(-0.5, 0, 0), "jaw": Vector3(0.5, 0, 0)}

func _on_noise(pos: Vector3, loud: float) -> void:
	if dead or state != "up" or loud < 0.05: return
	var d := Vector2(pos.x - global_position.x, pos.z - global_position.z).length()
	if d <= reach + loud * 0.6: drop()

func drop() -> void:
	if dead or state != "up": return
	state = "dropping"; drops += 1
	dropped.emit(self)
	Sfx.play_at("flesh_tear", global_position + Vector3(0, -0.5, 0), 0.0, 0.7)
	Sfx.play_at("marta_scream", global_position + Vector3(0, -1.0, 0), -6.0, 1.3)
	_fold(false)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(body, "position:y", DOWN_Y, 0.28)
	await tw.finished
	if dead or not is_inside_tree(): return
	state = "down"; _t = 3.5
	Sfx.play_at("thud", global_position + Vector3(0, -2.0, 0), -2.0, 0.6)
	# whatever's under it
	if player and not player.hidden_in:
		var pd := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		if pd < 1.0:
			grabbed = true
			player.hurt(0.4, global_position + Vector3(0, -2.0, 0))
			player.shake(0.06, 0.6)
			Game.fear = minf(1.0, Game.fear + 0.35)

func _process(delta: float) -> void:
	# its hit box follows the body
	_hit.position.y = body.position.y - 0.95
	if dead: return
	if state == "down":
		_t -= delta
		body.rotation.z = sin(Time.get_ticks_msec() * 0.002) * 0.08
		if _t <= 0.0: _rise()

func _rise() -> void:
	state = "rising"; grabbed = false
	Sfx.play_at("squelch", global_position + Vector3(0, -1.0, 0), -6.0, 0.6)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(body, "position:y", UP_Y, 2.5)
	await tw.finished
	if dead or not is_inside_tree(): return
	_fold(true)
	state = "up"

func melee_hit(dmg: float, from: Vector3, _knock: float, _by = null) -> void:
	take_hit(dmg, from)

func shot(point: Vector3, dir: Vector3) -> void:
	take_hit(22.0, point - dir)

func take_hit(dmg: float, _from: Vector3) -> void:
	if dead: return
	Sfx.play_at("bone_crack", body.global_position, -4.0, randf_range(0.7, 1.0))
	hp -= dmg * (1.0 if state == "down" or state == "dropping" else 0.4)     # folded up, it's mostly growth
	if state == "up": drop()
	if hp <= 0.0: die()

func die() -> void:
	if dead: return
	dead = true; state = "dead"
	Sfx.play_at("flesh_tear", body.global_position, 0.0, 0.5)
	_hit.collision_layer = 0
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(body, "position:y", DOWN_Y - 0.3, 0.4)
	tw.tween_property(body, "rotation:x", PI * 0.5, 0.5)
	if player: Skills.award("feed", 1, "")
	died.emit(self)
