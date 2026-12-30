extends Item
## Hang it over a space. Whoever lands there is hooked: 8 TEETH fall out (yours now) and
## they're slow getting free (-3 on their next roll).

func _init() -> void:
	super(TYPES.PLACABLE, "Butcher's Hook")
	is_consumed = true
	can_be_bought = true
	item_cost = 6

func get_description() -> String:
	return "Hang it over a space. Whoever lands there is hooked: 8 TEETH fall out (yours), and their next roll is 3 short."

func activate_trap(from_player: Node3D, trap_player: Node3D, _controller: Node3D):
	var k := mini(8, from_player.cookies)
	from_player.cookies -= k
	trap_player.cookies += k
	from_player.add_roll_modifier(-3, 1)
	return true
