extends Item
## Keep it in your pocket. The next time you die, it dies instead, and you're straight back.
## (MeatBoard._death looks for it; using it from the menu just sniffs it and rolls.)

func _init() -> void:
	super(TYPES.ACTION, "Lazarus Rat")
	is_consumed = false
	can_be_bought = true
	item_cost = 8

func get_description() -> String:
	return "Keep it in your pocket. The next time you die, the rat dies instead and you get straight back up. (Picking it here just sniffs it.)"

func activate(_player: Node3D, _controller: Node3D):
	pass
