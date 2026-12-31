class_name LedgeProp
extends Prop
## A thing put up out of reach (a shelf, a ledge: docs/TOWN.md). Anything that hits it brings it
## down: a thrown thing (Prop.struck), a shot, a blow. A shot doesn't drive it into the wall behind
## the way a plain push would: it jumps, the way a hit thing on a shelf does, and comes off.

func _ready() -> void:
	super()
	set_meta("struck_wakes", true)

func shot(_at: Vector3, dir: Vector3) -> void:
	wake()
	var away := Vector3(-dir.x, 0, -dir.z).normalized()
	apply_central_impulse((away * 1.6 + Vector3.UP * 2.2 + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))) * mass)
	Sfx.play_at("bullet_hit", global_position, -2.0)

func melee_hit(_dmg: float, from: Vector3, _knock: float, _by = null) -> void:
	shot(global_position, (global_position - from).normalized())

## Hit by a thrown thing: knocked off, like a shot (a plain push would bounce it off the wall
## behind and back onto the shelf).
func struck(by: Node, _speed: float) -> void:
	var v := (by as RigidBody3D).linear_velocity if by is RigidBody3D else Vector3.FORWARD
	shot(global_position, v.normalized())
