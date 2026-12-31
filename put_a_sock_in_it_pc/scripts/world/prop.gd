class_name Prop
extends RigidBody3D
## A loose thing in the world: a bottle, a pan, a book. Kurt can pick it up, turn it over, throw
## it. When it lands hard it makes a noise the infected can hear: the distraction system is just
## this, physics and ears.

var label := "thing"
var desc := ""               # what you notice turning it over (the exported flat's writing)
var liftable := true
var loud := 0.5             # how much noise a hard landing makes
var _last_hit := 0.0

static func make(parent: Node, pos: Vector3, size: Vector3, mat: Material, label_text: String, mass_kg := 0.5, loudness := 0.5) -> Prop:
	var p := Prop.new(); p.label = label_text; p.mass = mass_kg; p.loud = loudness
	var mi := MeshInstance3D.new(); mi.mesh = Build.box_mesh(size); mi.material_override = mat
	p.add_child(mi)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size; cs.shape = sh
	p.add_child(cs)
	parent.add_child(p); p.global_position = pos
	return p

## Things from the flat start frozen exactly where it put them (books in a bookcase sit inside
## the case's solid box: left to physics they'd be flung out of it, jitter and sink into each
## other). wake() lets physics have it: picking it up, hitting it, shooting it, pulling it.
func wake() -> void:
	if freeze: freeze = false
	sleeping = false

func _ready() -> void:
	# little things (16) don't stop a man walking; furniture (32) stops him but not her: she knows
	# her own flat in the dark, and her path goes round it
	collision_layer = 16 if get_meta("debris", false) else 32
	collision_mask = 1 | 2 | 16 | 32
	contact_monitor = true; max_contacts_reported = 2
	continuous_cd = true
	body_entered.connect(_hit)

## Hit hard by a thrown thing. Things put up out of reach (`struck_wakes`) come down: knocked off
## a shelf is as good as fetched.
func struck(by: Node, _speed: float) -> void:
	if not get_meta("struck_wakes", false): return
	wake()
	if by is RigidBody3D: apply_central_impulse((by as RigidBody3D).linear_velocity * (by as RigidBody3D).mass * 0.6 + Vector3.UP * mass * 0.8)

## (picked up: a thing that brings something back to him is a memory point, once)
func on_picked(_p = null) -> void:
	if has_meta("memory_item") and not Game.flag("mem_" + String(get_meta("memory_item"))):
		Game.set_flag("mem_" + String(get_meta("memory_item")))
		Game.run.memories += 1
		Skills.award("memory", 1)

func get_prompt() -> String:
	return ("Pick up " + label.to_lower()) if liftable else ""

## A prop from the exported flat: its meshes go into a rigid body sized from the export.
static func from_export(n: Node3D, ex: Dictionary) -> Prop:
	var parent := n.get_parent()
	var p := Prop.new(); p.name = String(n.name) + "_body"
	# (decide what it is before it enters the scene: _ready picks its collision layer from this)
	var mass_kg := maxf(0.05, float(ex.get("mass", 1.0)))
	p.set_meta("debris", mass_kg < 4.0)
	parent.add_child(p)
	p.global_transform = n.global_transform
	n.reparent(p, true)
	var size: Array = ex.get("size", []); var centre: Array = ex.get("centre", [0, 0, 0])
	if size.is_empty():
		# no size in the export (the small things): fit the box to the mesh itself, not a 20 cm guess
		var ab := AABB(); var first := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if not m.mesh: continue
			var a: AABB = (p.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			ab = a if first else ab.merge(a); first = false
		if first: ab = AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))
		size = [ab.size.x, ab.size.y, ab.size.z]; centre = [ab.get_center().x, ab.get_center().y, ab.get_center().z]
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new()
	b.size = Vector3(maxf(float(size[0]), 0.03), maxf(float(size[1]), 0.03), maxf(float(size[2]), 0.03)); cs.shape = b
	cs.position = Vector3(centre[0], centre[1], centre[2])
	p.add_child(cs)
	p.mass = maxf(0.05, float(ex.get("mass", 1.0)))
	p.label = ex.get("name", "thing"); p.desc = ex.get("desc", "")
	p.liftable = p.mass <= 12.0
	p.loud = clampf(0.3 + p.mass * 0.1, 0.3, 1.0) if String(ex.get("sound", "")) != "soft" else 0.15
	var pm := PhysicsMaterial.new(); pm.friction = 0.4; pm.bounce = 0.05
	p.physics_material_override = pm
	p.can_sleep = true
	p.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; p.freeze = true
	return p

func _hit(_b: Node) -> void:
	var sp := linear_velocity.length()
	var now := Time.get_ticks_msec() / 1000.0
	if sp > 1.5 and now - _last_hit > 0.25:
		_last_hit = now
		Sfx.play_at("bullet_hit" if loud > 0.6 else "thud", global_position, -10.0 + sp * 1.5, randf_range(1.2, 1.6))
		Game.make_noise(global_position, clampf(loud * sp / 6.0, 0.1, 1.0))
	# a hard hit on something that cares (a lantern, a thing on a ledge): the same hook for every
	# thrown thing, so any throw that lands is a solution (docs/TOWN.md). Not rate-limited like
	# the sound: grazing the shelf first mustn't swallow hitting the thing on it.
	if sp > 1.5:
		var t: Node = _b
		for i in 3:
			if t == null or t.has_method("struck"): break
			t = t.get_parent()
		if t and t.has_method("struck"): t.struck(self, sp)
