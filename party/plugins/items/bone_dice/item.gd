extends Item
## A die carved out of a knuckle: rolls 1 to 9.

func _init() -> void:
	super(TYPES.DICE, "Bone Dice")
	is_consumed = true
	can_be_bought = true
	item_cost = 3

func get_description() -> String:
	return "A die carved out of somebody's knuckle. Rolls anything from 1 to 9."

func activate(_player: Node3D, _controller: Node3D):
	return (randi() % 9) + 1
