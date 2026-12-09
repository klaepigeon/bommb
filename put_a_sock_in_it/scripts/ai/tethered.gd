class_name Tethered
extends Inhabitant
## The tethered one (docs/BASEMENT.md): a hunter-tall thing on a chain bolted to the floor. It
## has the senses and blows of any of the building's people (Inhabitant), but it can only get as
## far as its chain: everything it wants is pulled back inside the circle, and at the end of the
## chain it strains, the links rattling. A winch on the wall takes the chain in (`reel_to`): a
## slow job, noisy, while it watches him do it.

var anchor := Vector3.ZERO
var leash := 4.5                # metres of chain
var _links: Array = []          # MeshInstance3D, the chain from the bolt to its collar
var straining := false
var _rattle_t := 0.0

const LINKS := 14

func _ready() -> void:
	super._ready()
	var m := Tex.mat("gunmetal", 2.0)
	var root := get_parent()
	for i in LINKS:
		var mi := MeshInstance3D.new(); mi.mesh = Build.box_mesh(Vector3(0.05, 0.05, 0.16)); mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child.call_deferred(mi)
		_links.append(mi)
	var bolt := MeshInstance3D.new(); bolt.mesh = Build.box_mesh(Vector3(0.3, 0.08, 0.3)); bolt.material_override = m
	root.add_child.call_deferred(bolt)
	(func(): bolt.global_position = anchor + Vector3(0, 0.04, 0)).call_deferred()

## Inside the circle: anything further out is the nearest point on its edge.
func clamp_to_leash(p: Vector3) -> Vector3:
	var d := (p - anchor) * Vector3(1, 0, 1)
	if d.length() <= leash: return p
	return anchor + d.normalized() * leash + Vector3(0, p.y - anchor.y, 0)

func _go(p: Vector3, speed: float, delta: float) -> void:
	var c := clamp_to_leash(p)
	straining = c.distance_to(p) > 0.3 and global_position.distance_to(c) < 0.5
	if straining:
		_stop(); _face(p, delta * 6.0)
		return
	super._go(c, speed, delta)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# however it got there (a shove, a blow), the chain holds it
	var c := clamp_to_leash(global_position)
	if c.distance_to(global_position) > 0.01:
		global_position = Vector3(c.x, global_position.y, c.z)
		velocity.x = 0.0; velocity.z = 0.0
	if straining and not dead:
		_rattle_t -= delta
		if _rattle_t <= 0.0:
			_rattle_t = randf_range(0.5, 0.9)
			Sfx.play_at("metal", anchor + (global_position - anchor) * 0.6 + Vector3(0, 0.3, 0), -8.0, randf_range(0.7, 0.9))

func _process(_delta: float) -> void:
	if _links.is_empty() or not is_inside_tree(): return
	# the chain: from the bolt to the collar, sagging along the floor when slack, taut when not
	var collar := (body.at("neck") if body else global_position + Vector3(0, 1.4, 0))
	var a := anchor + Vector3(0, 0.05, 0)
	var span := a.distance_to(collar)
	var slack := clampf(leash + 1.2 - span, 0.0, 3.0)
	for i in _links.size():
		var mi: MeshInstance3D = _links[i]
		if not mi.is_inside_tree(): continue
		var k := (i + 0.5) / _links.size()
		var p := a.lerp(collar, k)
		# slack chain lies on the floor most of the way
		p.y = lerpf(p.y, maxf(0.04, p.y - sin(k * PI) * slack * 0.6), clampf(slack, 0.0, 1.0))
		p.y = maxf(0.03, p.y)
		var nxt := a.lerp(collar, minf(1.0, k + 1.0 / _links.size()))
		mi.global_position = p
		if nxt.distance_to(p) > 0.01: mi.look_at(nxt, Vector3.UP if absf((nxt - p).normalized().y) < 0.95 else Vector3.RIGHT)
		mi.rotate_object_local(Vector3.FORWARD, PI * 0.5 * (i % 2))

## The winch takes chain in: shorter, and it's pulled back to the bolt if it's past the end.
func reel_to(m: float) -> void:
	leash = maxf(0.8, m)
