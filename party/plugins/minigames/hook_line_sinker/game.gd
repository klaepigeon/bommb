extends MeatArena
## HOOK, LINE AND SINKER (FFA), ported from the first MEAT PARTY. A vat of offal, a crane
## each. Your hook swings over the vat on its own; HOLD to let the line down, LET GO to reel
## it up. Snag something and reel it to the top to bank it: TEETH (1), gold teeth (3), a jar
## (5, heavy: reels slowly). Don't snag the JAWS (they bite: you drop it all, lose TEETH and
## can't move the line for a moment). When the vat flickers, get your line out: the cable in
## there goes live, and a line in the offal is a dead puppet.

const VAT_W := 7.0
const DEPTH := 3.0
const SURFACE := 0.0
const SPARK_WARN := 1.3
const SPARK_LEN := 1.0
## kind -> [value, reel speed, colour]
const KINDS := {
	"tooth": [1, 1.0, Color(0.95, 0.92, 0.82)],
	"gold": [3, 0.85, Color(1.0, 0.8, 0.2)],
	"jar": [5, 0.45, Color(0.6, 0.75, 0.5)],
	"jaws": [0, 1.0, Color(0.3, 0.05, 0.05)],
}

var hooks := {}      # id -> {x, depth, caught, stun}
var items: Array = []  # [kind, x, depth, lane]
var _spark_t := -10.0
var _next_spark := 7.0
var _lanes := {}
var _hook_nodes := {}
var _line_nodes := {}
var _item_nodes: Array = []
var _surface: MeshInstance3D


func duration() -> float: return 40.0


func camera_at() -> Array: return [Vector3(0, 9.0, 6.0), Vector3(0, -1.2, 0.2)]


func _lane_z(lane: int) -> float:
	return -2.1 + lane * 1.4


func start_points() -> Array:
	return [Vector3(-VAT_W / 2 - 0.9, 0, _lane_z(0)), Vector3(-VAT_W / 2 - 0.9, 0, _lane_z(1)),
		Vector3(-VAT_W / 2 - 0.9, 0, _lane_z(2)), Vector3(-VAT_W / 2 - 0.9, 0, _lane_z(3))]


func build() -> void:
	var lane := 0
	for p in players:
		_lanes[p.info.player_id] = lane
		hooks[p.info.player_id] = {"x": 0.0, "depth": 0.0, "caught": "", "stun": 0.0}
		lane += 1
	var steel := pbr("rusty_metal_02", 0.6, Color(0.35, 0.3, 0.3))
	# the vat: four walls (the near one low), so you can see down into it
	box(Vector3(VAT_W + 0.6, DEPTH + 0.4, 0.3), Vector3(0, -DEPTH / 2 - 0.2, -3.15), steel)
	box(Vector3(VAT_W + 0.6, 0.5, 0.3), Vector3(0, -0.05, 3.15), steel)
	for x in [-VAT_W / 2 - 0.15, VAT_W / 2 + 0.15]:
		box(Vector3(0.3, DEPTH + 0.4, 6.6), Vector3(x, -DEPTH / 2 - 0.2, 0), steel)
	var offal := meat_material(Color("2a0a06"), Color("5a2a14"), Color("8a6a3a"))
	offal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	offal.albedo_color = Color(1, 1, 1, 0.55)
	_surface = box(Vector3(VAT_W, 0.05, 6.0), Vector3(0, SURFACE - 0.05, 0), offal)
	var inside := StandardMaterial3D.new()
	inside.albedo_color = Color(0.12, 0.05, 0.03)
	box(Vector3(VAT_W, 0.1, 6.0), Vector3(0, -DEPTH - 0.1, 0), inside)
	box(Vector3(2.0, 0.3, 6.4), Vector3(-VAT_W / 2 - 1.0, -0.15, 0), pbr("concrete_floor_02", 0.6))
	for p in players:
		var z := _lane_z(_lanes[p.info.player_id])
		box(Vector3(VAT_W + 1.2, 0.12, 0.12), Vector3(0.3, 2.6, z), pbr("rusty_metal_04", 1.0))
		var h := tooth()
		h.scale = Vector3.ONE * 0.6
		var hk := cylinder(0.08, 0.2, Vector3.ZERO, pbr("metal_plate", 1.0))
		_hook_nodes[p.info.player_id] = hk
		var line := cylinder(0.015, 1.0, Vector3.ZERO, pbr("metal_plate", 1.0, Color(0.3, 0.3, 0.3)))
		_line_nodes[p.info.player_id] = line
		h.queue_free()
	for k in 14:
		_spawn_item()


func _spawn_item() -> void:
	var r := rng.randf()
	var kind := "tooth" if r < 0.55 else ("gold" if r < 0.75 else ("jar" if r < 0.87 else "jaws"))
	items.append([kind, rng.randf_range(-VAT_W / 2 + 0.5, VAT_W / 2 - 0.5), rng.randf_range(0.5, DEPTH - 0.2), rng.randi() % maxi(1, players.size())])


func speed_of(_p: Node3D) -> float:
	return 0.0


func ground_at(_p: Node3D, _pos: Vector3) -> bool:
	return true


func sparking() -> bool:
	return t - _spark_t > SPARK_WARN and t - _spark_t < SPARK_WARN + SPARK_LEN


func warning() -> bool:
	return t - _spark_t <= SPARK_WARN and t - _spark_t >= 0.0


func server_tick(dt: float) -> void:
	_next_spark -= dt
	if _next_spark <= 0.0:
		_spark_t = t
		_next_spark = rng.randf_range(5.5, 9.0)
	for p in alive():
		var id: int = p.info.player_id
		var h: Dictionary = hooks[id]
		h.x = sin(t * (0.9 + id * 0.07) + id * 1.3) * (VAT_W / 2 - 0.4)
		h.stun = maxf(0.0, h.stun - dt)
		var reel: float = KINDS[h.caught][1] if h.caught != "" else 1.0
		if p.holding and h.stun <= 0.0 and h.caught == "":
			h.depth = minf(DEPTH - 0.1, h.depth + dt * 1.6)
		else:
			h.depth = maxf(0.0, h.depth - dt * 2.0 * reel)
		if h.depth <= 0.0 and h.caught != "":
			add_score(p, KINDS[h.caught][0])
			h.caught = ""
		if h.caught == "" and h.depth > 0.2:
			for i in range(items.size() - 1, -1, -1):
				var it: Array = items[i]
				if it[3] == _lanes[id] and absf(it[1] - h.x) < 0.4 and absf(it[2] - h.depth) < 0.35:
					items.remove_at(i)
					_spawn_item()
					if it[0] == "jaws":
						h.stun = 1.6
						add_score(p, -2)
						lobby.broadcast(_bitten.bind(id))
						_bitten(id)
					else:
						h.caught = it[0]
					break
		if sparking() and h.depth > 0.25:
			kill(p, "shock")


@rpc func _bitten(id: int) -> void:
	sfx(SQUISH[2], -4.0)
	for p in players:
		if p.info.player_id == id:
			p._act("hit", 0.6)


func hz_state() -> Array:
	return [hooks.duplicate(true), items.duplicate(true), _spark_t]


func apply_hz(s: Array) -> void:
	hooks = s[0]
	items = s[1]
	_spark_t = s[2]


func client_tick(_dt: float) -> void:
	var m: StandardMaterial3D = _surface.material_override
	if sparking():
		m.emission_enabled = true
		m.emission = Color(0.6, 0.8, 1.0) * (0.5 + 0.5 * sin(t * 60.0))
	elif warning():
		m.emission_enabled = fmod(t * 8.0, 1.0) < 0.3
		m.emission = Color(0.4, 0.6, 1.0) * 0.4
	else:
		m.emission_enabled = false
	for p in players:
		var id: int = p.info.player_id
		var h: Dictionary = hooks.get(id, {"x": 0.0, "depth": 0.0, "caught": ""})
		var z := _lane_z(_lanes[id])
		var hk: Node3D = _hook_nodes[id]
		hk.position = Vector3(h.x, SURFACE + 0.6 - h.depth - 0.6, z)
		var line: MeshInstance3D = _line_nodes[id]
		var top := Vector3(h.x, 2.6, z)
		line.position = (top + hk.position) / 2
		(line.mesh as CylinderMesh).height = top.y - hk.position.y
		if h.caught != "":
			var c: Color = KINDS[h.caught][2]
			var hm := StandardMaterial3D.new()
			hm.albedo_color = c
			hk.material_override = hm
			hk.scale = Vector3.ONE * (2.0 if h.caught == "jar" else 1.4)
		else:
			hk.material_override = pbr("metal_plate", 1.0)
			hk.scale = Vector3.ONE
	while _item_nodes.size() < items.size():
		var n := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		n.mesh = sm
		n.material_override = StandardMaterial3D.new()
		add_child(n)
		_item_nodes.append(n)
	for i in _item_nodes.size():
		var on := i < items.size()
		_item_nodes[i].visible = on
		if on:
			var it: Array = items[i]
			_item_nodes[i].position = Vector3(it[1], SURFACE - it[2], _lane_z(it[3]))
			(_item_nodes[i].material_override as StandardMaterial3D).albedo_color = KINDS[it[0]][2]
			_item_nodes[i].scale = Vector3.ONE * (2.2 if it[0] == "jaws" else (1.6 if it[0] == "jar" else 1.0))


func ai(p: Node3D, _dt: float) -> Dictionary:
	var id: int = p.info.player_id
	var h: Dictionary = hooks[id]
	if warning() or sparking() or h.caught != "":
		return {"hold": false}
	# drop toward the item under the hook's path, if it's not the jaws
	for it in items:
		if it[3] == _lanes[id] and absf(it[1] - h.x) < 0.5:
			if it[0] == "jaws":
				return {"hold": false}
			return {"hold": h.depth < it[2]}
	return {"hold": h.depth > 0.3}
