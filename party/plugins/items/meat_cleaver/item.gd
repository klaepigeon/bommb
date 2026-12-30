extends Item
## Take a swing at whoever has the most TEETH (that isn't you): 5 of them come out.

func _init() -> void:
	super(TYPES.ACTION, "Meat Cleaver")
	is_consumed = true
	can_be_bought = true
	item_cost = 4

func get_description() -> String:
	return "Take a swing at whoever has the most TEETH. Five of them come out, and they're yours. Then roll."

func activate(player: Node3D, controller: Node3D):
	var best: Node3D = null
	for p in controller.players:
		if p != player and (best == null or p.cookies > best.cookies):
			best = p
	if best == null:
		return
	var k := mini(5, best.cookies)
	best.cookies -= k
	player.cookies += k
