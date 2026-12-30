extends SceneTree
## The mantle (Player._try_mantle): onto a 0.8 m crate (yes), a 1.9 m wardrobe (no), a 0.8 m
## crate under a low ceiling (no).
##   godot --headless --path . -s tools/mantle_test.gd
var fails := 0

func _box(parent: Node, size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size
	cs.shape = sh; b.add_child(cs); b.position = pos; parent.add_child(b)

func _case(label: String, height: float, ceiling: float, want: bool) -> void:
	var w := Node3D.new(); root.add_child(w)
	_box(w, Vector3(10, 0.2, 10), Vector3(0, -0.1, 0))
	_box(w, Vector3(1.0, height, 1.0), Vector3(0, height * 0.5, -1.0))
	if ceiling > 0.0: _box(w, Vector3(10, 0.2, 10), Vector3(0, ceiling + 0.1, 0))
	var p = load("res://scripts/player/player.gd").new(); w.add_child(p); p.global_position = Vector3(0, 0, 0.0)
	p.controls = true
	for i in 20: await physics_frame
	p._try_mantle()
	for i in 90: await physics_frame
	var up: bool = p.global_position.y > height - 0.05 and p.global_position.z < -0.6
	var ok: bool = up == want
	if not ok: fails += 1
	printerr("%s %s: y=%.2f z=%.2f (want %s)" % ["OK " if ok else "BAD", label, p.global_position.y, p.global_position.z, want])
	w.queue_free()
	await process_frame

func _initialize() -> void:
	await process_frame
	await _case("crate 0.8", 0.8, 0.0, true)
	await _case("table 0.75", 0.75, 0.0, true)
	await _case("wardrobe 1.9", 1.9, 0.0, false)
	await _case("crate under low ceiling", 0.8, 1.5, false)
	printerr("MANTLE fails=%d" % fails)
	quit()
