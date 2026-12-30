class_name PCLook
## The PC build's look (docs/PC.md): a late-90s console picture, not a modern one with a filter.
## The art is built to PlayStation budgets (small unfiltered texture pages, hundreds of
## triangles, vertex snap, affine warp: shaders/ps1.gdshader), and the frame is drawn at about
## 240 lines, cut to 15-bit colour with an ordered dither and shown whole-pixel
## (addons/lowbit_ps1_look, MIT). On top, the things that hardware couldn't do: real-time soft
## shadows from every lamp and the torch, volumetric fog the light shafts cut through, mirrors,
## impossible rooms. No SSAO, no GI, no reflections: those would read as a modern engine.

## A player setting, looked up at run time (tool scripts run before the Game autoload exists).
static func _setting(k: String, d: Variant) -> Variant:
	var ml := Engine.get_main_loop() as SceneTree
	var g: Node = ml.root.get_node_or_null("Game") if ml else null
	if g == null: return d
	return (g.get("settings") as Dictionary).get(k, d)

static func apply(e: Environment, opts := {}) -> void:
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = float(opts.get("exposure", 1.0))
	e.ssao_enabled = false; e.ssil_enabled = false; e.sdfgi_enabled = false; e.ssr_enabled = false
	# volumetric fog in place of the old distance fog: lamps light it, the torch cuts a beam in it
	e.fog_enabled = false
	e.volumetric_fog_enabled = bool(_setting("vfog", true)) and bool(opts.get("vfog", true))
	e.volumetric_fog_density = float(opts.get("fog", 0.02))
	e.volumetric_fog_albedo = opts.get("fog_col", Color(0.75, 0.75, 0.78))
	e.volumetric_fog_anisotropy = 0.45
	e.volumetric_fog_length = 24.0
	e.volumetric_fog_temporal_reprojection_enabled = true
	e.glow_enabled = true; e.glow_intensity = 0.3; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.2

## The low-resolution, 15-bit, dithered screen (about 240 lines whatever the window).
static func screen(level: Node) -> void:
	if not bool(_setting("lowres", true)): return
	var lb := LowbitPS1Look.new()
	var st := LowbitPS1Settings.new()
	var h := float(DisplayServer.window_get_size().y) if DisplayServer.get_name() != "headless" else 720.0
	st.pixel_size = maxi(1, int(round(h / float(_setting("lines", 240)))))
	st.reduce_colors = true; st.color_levels = 32
	st.dither_enabled = true; st.dither_strength = 0.7
	lb.settings = st
	lb.name = "PS1Screen"
	level.add_child(lb)
