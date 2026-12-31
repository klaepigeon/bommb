class_name WorldGoal
extends Node3D
## A state of the world someone wants (docs/TOWN.md). The immersive-sim rule: the game checks
## what is true, never how it got that way, so every solution the mechanics allow is a solution.
## Nothing here knows about any intended answer: a weight goal is met by furniture, by a pile of
## books, by Kurt standing on it; a light goal by the torch, a carried lamp, a door opened onto a
## lit street; a "she's gone" goal by a thrown bottle, a gunshot elsewhere, wounding her, or
## leading her off and doubling back.
##
## Each goal measures itself every half second (`progress`, 0..1) and is `met` once it has
## stayed at 1 for `hold` seconds. `met` latches (a citizen who's been helped stays helped).
## Kinds (make with the static builders):
##   weight    an area: total mass inside (props, furniture, Kurt at 80 kg) >= kg
##   light     a point: how lit it is (every light that reaches it unoccluded, the torch's beam) >= lux
##   away      a point: Marta further than r (and not hunting toward it) for `hold` s
##   blocked   a doorway (a rectangle in a wall): the share of it physically filled >= fraction
##   delivered a node (a prop): within r of a point (carried there, thrown there, knocked off a ledge onto it)

signal changed(goal: WorldGoal)
signal achieved(goal: WorldGoal)

var kind := ""
var params := {}
var progress := 0.0
var met := false
var hold := 1.0
var level: Node
var _held_for := 0.0
var _t := 0.0

static func weight(at: Vector3, size: Vector3, kg: float) -> WorldGoal:
	var g := WorldGoal.new(); g.kind = "weight"; g.params = {"size": size, "kg": kg}; g.position = at; g.hold = 1.5
	return g

static func light(at: Vector3, lux: float, hold_s := 2.0) -> WorldGoal:
	var g := WorldGoal.new(); g.kind = "light"; g.params = {"lux": lux}; g.position = at; g.hold = hold_s
	return g

## `with_player`: only counts while Kurt is within this distance (someone has to be there to say it's safe).
static func away(at: Vector3, r: float, hold_s := 6.0, with_player := 0.0) -> WorldGoal:
	var g := WorldGoal.new(); g.kind = "away"; g.params = {"r": r, "with": with_player}; g.position = at; g.hold = hold_s
	return g

## `across`: the doorway's width axis; the doorway is w wide and h tall, centred at `at` (bottom middle).
static func blocked(at: Vector3, across: Vector3, w: float, h: float, fraction := 0.55) -> WorldGoal:
	var g := WorldGoal.new(); g.kind = "blocked"; g.params = {"across": across.normalized(), "w": w, "h": h, "f": fraction}
	g.position = at; g.hold = 1.0
	return g

static func delivered(thing: Node3D, at: Vector3, r := 1.4) -> WorldGoal:
	var g := WorldGoal.new(); g.kind = "delivered"; g.params = {"thing": thing, "r": r}; g.position = at; g.hold = 0.6
	return g

func _physics_process(delta: float) -> void:
	if met: return
	_t -= delta
	if _t > 0.0: return
	_t = 0.5
	var p := clampf(measure(), 0.0, 1.0)
	if absf(p - progress) > 0.01: progress = p; changed.emit(self)
	_held_for = _held_for + 0.5 if p >= 1.0 else 0.0
	if _held_for >= hold:
		met = true; progress = 1.0
		achieved.emit(self)

## 0..1: how true it is now.
func measure() -> float:
	match kind:
		"weight": return _mass_inside() / float(params.kg)
		"light": return light_at(self, global_position) / float(params.lux)
		"away": return _away()
		"blocked": return _blocked() / float(params.f)
		"delivered": return _delivered()
	return 0.0

# ------------------------------------------------------------------ the measures
func _mass_inside() -> float:
	var space := get_world_3d().direct_space_state
	var sh := BoxShape3D.new(); sh.size = params.size
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh
	q.transform = Transform3D(Basis(), global_position + Vector3(0, (params.size as Vector3).y * 0.5, 0))
	var kg := 0.0
	var seen := {}
	for hit in space.intersect_shape(q, 64):
		var c: Object = hit.collider
		if seen.has(c): continue
		seen[c] = true
		if c is RigidBody3D: kg += (c as RigidBody3D).mass
		elif c is CharacterBody3D and (c as Node).is_in_group("player"): kg += 80.0
	return kg

## How lit a point is, in rough lux: every Light3D that reaches it, unoccluded, plus the torch's
## beam if it falls there. (Static: other systems can ask too: citizens afraid of the dark, Marta.)
static func light_at(from: Node3D, p: Vector3) -> float:
	var space := from.get_world_3d().direct_space_state
	var total := 0.0
	for l in from.get_tree().root.find_children("*", "Light3D", true, false):
		var lt := l as Light3D
		if not lt.visible or lt.light_energy <= 0.0 or not lt.is_inside_tree(): continue
		var lp := lt.global_position
		var d := lp.distance_to(p)
		var rng := 0.0
		if lt is OmniLight3D: rng = (lt as OmniLight3D).omni_range
		elif lt is SpotLight3D:
			var sl := lt as SpotLight3D
			rng = sl.spot_range
			var ang := rad_to_deg((-sl.global_basis.z).angle_to((p - lp).normalized()))
			if ang > sl.spot_angle: continue
		else: continue
		if d >= rng: continue
		# (from the point toward the light, stopping short of it: lanterns and the torch sit inside
		# their own colliders, the lamp's glass, Kurt's capsule)
		var to_l := (lp - p).normalized()
		if d > 0.6:
			var q := PhysicsRayQueryParameters3D.create(p + to_l * 0.1, lp - to_l * 0.45)
			var pl := from.get_tree().get_first_node_in_group("player")
			if pl is CollisionObject3D: q.exclude = [(pl as CollisionObject3D).get_rid()]
			if not space.intersect_ray(q).is_empty(): continue
		var k := 1.0 - d / rng
		total += lt.light_energy * k * k * 10.0
	return total

func _away() -> float:
	var w: float = params.get("with", 0.0)
	if w > 0.0:
		var pl: Node3D = level.get("player") if level else null
		if pl == null or pl.global_position.distance_to(global_position) > w: return 0.0
	var m: Node3D = level.get("marta") if level else null
	if m == null or not is_instance_valid(m) or not m.is_inside_tree() or not m.visible: return 1.0
	var r: float = params.r
	var d := Vector2(m.global_position.x - global_position.x, m.global_position.z - global_position.z).length()
	return clampf(d / r, 0.0, 1.0) if d < r else 1.0

## The share of the doorway that rays through it can't cross (anything solid that isn't wall: a
## wardrobe, a stack of chairs, a door taken off its hinges).
func _blocked() -> float:
	var space := get_world_3d().direct_space_state
	var across: Vector3 = params.across
	var normal := across.cross(Vector3.UP).normalized()
	var w: float = params.w; var h: float = params.h
	var hits := 0; var n := 0
	for iu in 5:
		for iv in 6:
			# up to head height: a barricade is what stops a body, not what fills the lintel
			var o := global_position + across * lerpf(-w * 0.42, w * 0.42, iu / 4.0) + Vector3.UP * lerpf(0.1, minf(h, 1.7) - 0.1, iv / 5.0)
			var q := PhysicsRayQueryParameters3D.create(o - normal * 0.6, o + normal * 0.6)
			q.exclude = []
			var r := space.intersect_ray(q)
			n += 1
			if not r.is_empty() and (r.collider is RigidBody3D or (r.collider as Node).is_in_group("barricade")): hits += 1
	return float(hits) / float(n)

func _delivered() -> float:
	var t: Node3D = params.thing
	if t == null or not is_instance_valid(t): return 0.0
	var d := t.global_position.distance_to(global_position)
	return 1.0 if d <= float(params.r) else clampf(1.0 - (d - float(params.r)) / 10.0, 0.0, 0.95)
