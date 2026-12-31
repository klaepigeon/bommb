class_name GasLamp
extends Node3D
## A town gas lamp (docs/TOWN.md): an iron post, a glass lantern, a warm flame that lights the
## cobbles and casts real shadows. Some are out. Any of them can be lit (`light`) or put out
## (`douse`) by Kurt; a thrown thing or a shot that hits the lantern breaks it (out for good).
## Marta's eyes see further in their light; citizens afraid of the dark want them lit
## (WorldGoal.light measures whatever light there is, lamps included).

var lit := true
var broken := false
var flame: OmniLight3D
var _glass: MeshInstance3D
var _glass_mat: Material
var _dark_mat: Material
var spot: Hotspot

static func make(parent: Node, at: Vector3, on := true) -> GasLamp:
	var g := GasLamp.new(); g.lit = on; parent.add_child(g); g.position = at
	return g

func _ready() -> void:
	var iron := Tex.mat("gunmetal", 2.0, {"tint": Color(0.35, 0.35, 0.38)})
	Build.box(self, Vector3(0, 1.5, 0), Vector3(0.09, 3.0, 0.09), iron, false)
	Build.box(self, Vector3(0, 0.12, 0), Vector3(0.2, 0.24, 0.2), iron, false)
	Build.box(self, Vector3(0, 3.02, 0), Vector3(0.34, 0.05, 0.34), iron, false)
	Build.box(self, Vector3(0, 3.5, 0), Vector3(0.38, 0.06, 0.38), iron, false)
	_glass_mat = Tex.mat("newspaper", 1.0, {"tint": Color(1.0, 0.8, 0.45), "emission": Vector3(1.6, 1.0, 0.45)})
	_dark_mat = Tex.mat("black", 1.0, {"tint": Color(0.12, 0.12, 0.14)})
	_glass = Build.box(self, Vector3(0, 3.26, 0), Vector3(0.28, 0.42, 0.28), _glass_mat, false)
	flame = OmniLight3D.new(); flame.light_color = Color("ffb868"); flame.omni_range = 8.5; flame.light_energy = 1.7
	flame.omni_attenuation = 1.4
	add_child(flame); flame.position = Vector3(0, 3.1, 0)
	spot = Hotspot.make(self, global_position + Vector3(0, 1.2, 0), Vector3(0.5, 1.6, 0.5), "", func(_p = null): _use())
	spot.prompt = ""
	# the lantern can be hit (thrown things, shots): a small body round the glass
	var hit := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(0.32, 0.46, 0.32)
	cs.shape = sh; hit.add_child(cs); add_child(hit); hit.position = Vector3(0, 3.26, 0)
	_apply()

func _process(_d: float) -> void:
	if spot: spot.prompt = "" if broken else ("Turn the lamp down" if lit else "Light the lamp")

func _use() -> void:
	if broken: return
	if lit: douse()
	else: light()

func light() -> void:
	if broken or lit: return
	lit = true; _apply()
	Sfx.play_at("click", global_position + Vector3(0, 3.0, 0), -6.0, 1.3)
	Game.make_noise(global_position, 0.15)

func douse() -> void:
	if not lit: return
	lit = false; _apply()
	Sfx.play_at("click", global_position + Vector3(0, 3.0, 0), -8.0, 0.7)

## (the weapons, the fists and thrown things all find these up the tree from what they hit)
func shot(_at: Vector3, _dir: Vector3) -> void: smash()
func struck(_by: Node, _speed: float) -> void: smash()
func melee_hit(_dmg: float, _from: Vector3, _knock: float, _by = null) -> void: smash()

func smash(_by = null) -> void:
	if broken: return
	broken = true; lit = false; _apply()
	Sfx.play_at("glass", global_position + Vector3(0, 3.2, 0), 0.0)
	Game.make_noise(global_position, 0.7)

func _apply() -> void:
	flame.visible = lit
	_glass.material_override = _glass_mat if lit else _dark_mat
