class_name Tex
## Procedural low-resolution textures and the materials made from them. Every surface in the game
## comes from here, painted pixel by pixel at PS1 sizes (32-64 px), sampled without filtering.
## Cached: asking twice for the same material returns the same one.

const PS1 := preload("res://shaders/ps1.gdshader")
const PS1_DOUBLE := preload("res://shaders/ps1_double.gdshader")
static var _tex := {}
static var _mat := {}

## A material for a named surface. `density`: texture repeats per metre.
## PC build (docs/PC.md): the texture is a real CC0 photograph baked down to a PlayStation page
## (assets/psx/<name>.png: 64 or 128 px, 15-bit colour, dithered; tools/assets/bake_psx.py),
## sampled unfiltered through shaders/ps1.gdshader with vertex snap and affine warp. Names with
## no photograph yet fall back to the old painted pages. opts: tint, pulse, emission, rough,
## double, world_uv (bool), lower (name of the page below the dado), lower_tint, split (m).
const AFFINE := 0.35
static func mat(name: String, density := 1.0, opts := {}) -> Material:
	var key := "%s@%.2f@%s" % [name, density, str(opts)]
	if _mat.has(key): return _mat[key]
	var m := ShaderMaterial.new(); m.shader = PS1_DOUBLE if opts.get("double", false) else PS1
	var t := page(name)
	m.set_shader_parameter("albedo_tex", t)
	# a 128 px page covers twice the ground of a 64 px one at the same texel density
	var k := density * (64.0 / float(t.get_width())) if t else density
	m.set_shader_parameter("uv_scale", Vector2(k, k))
	m.set_shader_parameter("affine", AFFINE)
	if opts.has("tint"): m.set_shader_parameter("albedo_color", opts.tint)
	if opts.has("pulse"): m.set_shader_parameter("pulse", opts.pulse)
	if opts.has("emission"): m.set_shader_parameter("emission", opts.emission)
	if opts.has("rough"): m.set_shader_parameter("roughness", opts.rough)
	if opts.get("world_uv", false): m.set_shader_parameter("world_uv", true)
	if opts.has("lower"):
		m.set_shader_parameter("lower_tex", page(opts.lower))
		m.set_shader_parameter("lower_color", opts.get("lower_tint", Color.WHITE))
		m.set_shader_parameter("split", float(opts.get("split", 1.5)))
	m.set_meta("surface", surface_of(name))
	_mat[key] = m
	return m

## The texture page for a name: the baked photograph if there is one, else the painted one.
static func page(name: String) -> Texture2D:
	var p := "res://assets/psx/%s.png" % name
	if ResourceLoader.exists(p): return load(p)
	return tex(name)

## Glow on any material (the old shader's "emission" parameter, or a StandardMaterial3D's).
static func set_glow(m: Material, v: Vector3) -> void:
	if m is ShaderMaterial: (m as ShaderMaterial).set_shader_parameter("emission", v)
	elif m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		var e := maxf(v.x, maxf(v.y, v.z))
		b.emission_enabled = e > 0.0
		b.emission_energy_multiplier = e
		if e > 0.0: b.emission = Color(v.x, v.y, v.z) / e

static func get_glow(m: Material) -> Vector3:
	if m is ShaderMaterial: return (m as ShaderMaterial).get_shader_parameter("emission")
	if m is BaseMaterial3D and (m as BaseMaterial3D).emission_enabled:
		var b := m as BaseMaterial3D
		return Vector3(b.emission.r, b.emission.g, b.emission.b) * b.emission_energy_multiplier
	return Vector3.ZERO

## What a material sounds like underfoot.
static func surface_of(name: String) -> String:
	if name in ["parquet", "wood", "wood_light"]: return "wood"
	if name == "lino": return "lino"
	if name in ["tiles", "enamel"]: return "tile"
	if name in ["concrete", "stairwell", "plaster"]: return "concrete"
	if name in ["rug", "fabric", "fabric_green", "cloth_red", "cardboard"]: return "soft"
	if name.begins_with("flesh") or name == "coral": return "flesh"
	return "wood"

static func tex(name: String) -> Texture2D:
	if _tex.has(name): return _tex[name]
	var img: Image
	match name:
		"wallpaper": img = _wallpaper(Color("8f9a7a"), Color("6d7a5c"), Color("b3a77d"), 11)
		"wallpaper_bed": img = _wallpaper(Color("a08a78"), Color("7d6a5c"), Color("c4a98a"), 23)
		"wallpaper_flesh": img = _flesh_wallpaper()
		"plaster": img = _plaster(Color("c9c2b0"), 3)
		"parquet": img = _parquet()
		"lino": img = _lino()
		"tiles": img = _tiles(Color("c8cfc8"), Color("6f746c"))
		"wood": img = _wood(Color("5a3a24"), 5)
		"wood_light": img = _wood(Color("8a6440"), 9)
		"door_padded": img = _padded()
		"stairwell": img = _stairwell()
		"concrete": img = _plaster(Color("7f7d76"), 41)
		"fabric": img = _fabric(Color("6b4a3a"), Color("8c6a4a"))
		"fabric_green": img = _fabric(Color("4f5a3e"), Color("6c7552"))
		"flesh": img = _flesh(Color("8c3b3b"), Color("c4706a"), 7)
		"flesh_dark": img = _flesh(Color("6a2a2e"), Color("a04a48"), 13)
		"coral": img = _coral()
		"mould": img = _mould()
		"skin": img = _skin()
		"paper_boxes": img = _box_drawing()
		"metal": img = _plaster(Color("5c5f60"), 17)
		"gunmetal": img = _plaster(Color("2a2b2d"), 19)
		"enamel": img = _plaster(Color("d8d6cc"), 29)
		"cloth_red": img = _fabric(Color("6e2a26"), Color("8a3a32"))
		"black": img = _flat(Color("0b0908"))
		"cardboard": img = _cardboard()
		"newspaper": img = _newspaper()
		"sticky": img = _flat(Color("f2dc5a"))
		"glass": img = _flat(Color("8aa0a8"))
		"rug": img = _rug()
		"vinyl": img = _vinyl()
		"metlakh": img = _metlakh()
		"paint_door": img = _paint_door()
		"brass": img = _plaster(Color("b08e48"), 31)
		"glass_reeded": img = _reeded()
		"grime": img = _grime()
		"peel": img = _peel()
		_: img = _flat(Color.MAGENTA)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[name] = t
	return t

# ------------------------------------------------------------------ painters
## Stairwell floor tiles (metlakh): small square ceramic tiles, terracotta with a beige
## border pattern, grout gone black, worn pale where the feet go (1 m of floor).
static func _metlakh() -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(66); var n := _noise(66, 0.05)
	for y in S:
		for x in S:
			var tx := x / 8; var ty := y / 8
			var c := Color("8a4a32")
			if (tx + ty) % 4 == 0 or (tx == 3 and ty % 2 == 0): c = Color("b8a68a")
			c = c.darkened(r.randf() * 0.08 + ((tx * 7 + ty * 13) % 5) * 0.02)
			c = c.lerp(Color("7a7368"), clampf(n.get_noise_2d(x, y) * 0.8 + 0.2, 0.0, 0.6))   # worn
			if x % 8 == 0 or y % 8 == 0: c = Color("2a2420")
			img.set_pixel(x, y, c)
	return img

## Leatherette: near-white so the material's colour sets it; a fine crackle and sheen.
static func _vinyl() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(61); var n := _noise(61, 0.25)
	for y in S:
		for x in S:
			var v := 0.82 + 0.08 * n.get_noise_2d(x, y) + r.randf() * 0.04
			if r.randf() < 0.04: v -= 0.25        # cracks in the plastic
			img.set_pixel(x, y, Color(v, v, v))
	return img

## Gloss paint gone yellow: brush streaks running down, chips showing the old green and the wood.
static func _paint_door() -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(62); var n := _noise(62, 0.06); var streak := _noise(63, 0.5)
	for y in S:
		for x in S:
			var v := 0.93 + 0.04 * streak.get_noise_2d(x * 0.15, y * 3.0) - 0.05 * absf(n.get_noise_2d(x, y))
			var c := Color(v, v * 0.98, v * 0.92)
			var chip := n.get_noise_2d(x * 3.0 + 50.0, y * 3.0)
			if chip > 0.64: c = Color("5f7a5a")             # the colour it was before
			if chip > 0.74: c = Color("6a4a30")             # down to the wood
			img.set_pixel(x, y, c)
	return img

## Reeded glass: vertical ribs, milky.
static func _reeded() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var v := 0.62 + 0.18 * sin(float(x) * PI / 2.0)
			img.set_pixel(x, y, Color(v * 0.85, v * 0.92, v * 0.95))
	return img

## Grime for decals: dark at the bottom of the texture, fading up in drips.
static func _grime() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var n := _noise(64, 0.08); var fine := _noise(67, 0.3)
	for y in S:
		for x in S:
			var up := 1.0 - (float(y) + 0.5) / S            # 0 at the bottom row
			var reach := 0.35 + 0.3 * n.get_noise_2d(x * 1.5, 0.0)    # how far up it's crept here
			var a := clampf((reach - up) * 2.5 + fine.get_noise_2d(x, y) * 0.35, 0.0, 1.0)
			# dither the edge, so the cut-out reads as a stain and not a bar
			var keep := a > 0.25 + 0.5 * fposmod(float(x * 7 + y * 13) * 0.1618, 1.0)
			img.set_pixel(x, y, Color(0.16, 0.13, 0.09, 1.0 if keep else 0.0))
	return img

## Peeling paint for decals: curling flakes, white edges, the plaster underneath.
static func _peel() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var n := _noise(65, 0.12); var r := _rng(65)
	for y in S:
		for x in S:
			var d := Vector2(x - S * 0.5, y - S * 0.5).length() / (S * 0.5)
			var v := n.get_noise_2d(x, y) + 0.45 - d * 0.7
			var c := Color(0, 0, 0, 0)
			if v > 0.0: c = Color("8f8a7c").darkened(r.randf() * 0.1)       # bare plaster
			if v > 0.0 and v < 0.06: c = Color("e8e4d6")                      # the lifted edge
			img.set_pixel(x, y, c)
	return img

static func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = seed; return r

static func _noise(seed: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new(); n.seed = seed; n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM; n.fractal_octaves = 3
	return n

static func _flat(c: Color) -> Image:
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8); img.fill(c); return img

## Soviet wallpaper: vertical bands with a small repeating diamond, faded, a tide line of damp at
## the top and grime at the bottom (the texture is one metre: bottom of the image is the floor).
static func _wallpaper(base: Color, line: Color, motif: Color, seed: int) -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(seed); var n := _noise(seed, 0.08)
	for y in S:
		for x in S:
			var c := base
			var bx := x % 16
			if bx == 0 or bx == 15: c = c.lerp(line, 0.6)
			var dx := absi((x % 16) - 8); var dy := absi((y % 16) - 8)
			if dx + dy == 4: c = c.lerp(motif, 0.7)
			if dx + dy <= 1: c = c.lerp(line, 0.5)
			c = c.darkened(0.08 * n.get_noise_2d(x, y) + r.randf() * 0.06)
			img.set_pixel(x, y, c)
	return img

static func _flesh_wallpaper() -> Image:
	var img := _wallpaper(Color("9a7a6a"), Color("7a4a42"), Color("c08a7a"), 11)
	var n := _noise(5, 0.09); var v := _noise(77, 0.05)
	for y in 64:
		for x in 64:
			var c := img.get_pixel(x, y)
			var k := clampf(0.5 + n.get_noise_2d(x, y) * 1.4, 0.0, 1.0)
			c = c.lerp(Color("8c3b3b"), k * 0.75)
			var vein := absf(v.get_noise_2d(x * 1.3, y))
			if vein < 0.035: c = c.lerp(Color("4a1a2a"), 0.8)
			img.set_pixel(x, y, c)
	return img

static func _plaster(base: Color, seed: int) -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(seed); var n := _noise(seed, 0.12)
	for y in S:
		for x in S:
			img.set_pixel(x, y, base.darkened(0.1 * n.get_noise_2d(x, y) + r.randf() * 0.07))
	return img

static func _parquet() -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(3)
	for y in S:
		for x in S:
			var bx := x / 8; var by := (y + (bx % 2) * 16) / 32
			var plank_seed := bx * 31 + by * 7
			var base := Color("6e4a2c").darkened(fposmod(plank_seed * 0.137, 0.25))
			var grain := sin(x * 1.7 + plank_seed) * 0.04
			var c := base.darkened(grain + r.randf() * 0.05)
			if x % 8 == 0 or (y + (bx % 2) * 16) % 32 == 0: c = c.darkened(0.35)
			img.set_pixel(x, y, c)
	return img

static func _lino() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(8); var n := _noise(8, 0.1)
	for y in S:
		for x in S:
			var chk := ((x / 8) + (y / 8)) % 2 == 0
			var c := Color("9a8f6a") if chk else Color("6f6650")
			img.set_pixel(x, y, c.darkened(0.12 * n.get_noise_2d(x, y) + r.randf() * 0.05))
	return img

static func _tiles(tile: Color, grout: Color) -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(4)
	for y in S:
		for x in S:
			var c := tile if (x % 8 != 0 and y % 8 != 0) else grout
			img.set_pixel(x, y, c.darkened(r.randf() * 0.06))
	return img

static func _wood(base: Color, seed: int) -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(seed); var n := _noise(seed, 0.05)
	for y in S:
		for x in S:
			var g := sin(y * 0.9 + n.get_noise_2d(x, y) * 8.0) * 0.08
			img.set_pixel(x, y, base.darkened(g + r.randf() * 0.04))
	return img

## The front door: brown leatherette padding held by a diamond of upholstery studs.
static func _padded() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(12)
	for y in S:
		for x in S:
			var dx := absi((x % 16) - 8); var dy := absi((y % 16) - 8)
			var c := Color("4a2a1c").darkened(float(dx + dy) * 0.015 + r.randf() * 0.05)
			if dx + dy == 8: c = c.darkened(0.3)
			if (x % 16 == 0 and y % 16 == 0) or (x % 16 == 8 and y % 16 == 8): c = Color("a89a6a")
			img.set_pixel(x, y, c)
	return img

## Stairwell wall: institutional green paint to 1.2 m, whitewash above (2 m texture).
static func _stairwell() -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(14); var n := _noise(14, 0.1)
	for y in S:
		for x in S:
			# walls sample this at 0.25 per metre from the floor up (Build: v = 0.999 - height): row
			# v holds height (0.5 - v) * 2 for v <= 0.5, else 1 + (1 - v) * 2
			var v := (float(y) + 0.5) / S
			var hm := (0.25 - v) * 4.0 if v <= 0.25 else (1.25 - v) * 4.0     # sampled at 0.25 per metre: 4 m tall
			var c := Color("3f6a55") if hm < 1.2 else Color("b9b6a8")
			if absf(hm - 1.2) < 0.04: c = Color("2a3a30")
			img.set_pixel(x, y, c.darkened(0.1 * n.get_noise_2d(x, y) + r.randf() * 0.05))
	return img

static func _fabric(a: Color, b: Color) -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(int(a.r * 999))
	for y in S:
		for x in S:
			var weave := (x + y) % 2 == 0
			var flower := Vector2(x % 16 - 8, y % 16 - 8).length() < 3.5
			var c := (b if flower else a).darkened(0.06 if weave else 0.0)
			img.set_pixel(x, y, c.darkened(r.randf() * 0.06))
	return img

static func _flesh(base: Color, light: Color, seed: int) -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var n := _noise(seed, 0.07); var v := _noise(seed + 50, 0.04); var r := _rng(seed)
	for y in S:
		for x in S:
			var k := clampf(0.5 + n.get_noise_2d(x, y), 0.0, 1.0)
			var c := base.lerp(light, k)
			var vein := absf(v.get_noise_2d(x, y))
			if vein < 0.04: c = c.lerp(Color("3a1430"), 0.7)
			elif vein < 0.07: c = c.lerp(Color("5a2440"), 0.3)
			c = c.darkened(r.randf() * 0.06)
			img.set_pixel(x, y, c)
	return img

static func _coral() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var n := _noise(21, 0.25); var r := _rng(21)
	for y in S:
		for x in S:
			var k := n.get_noise_2d(x, y)
			var c := Color("d8c8b0").lerp(Color("c48a80"), clampf(k + 0.3, 0.0, 1.0))
			if r.randf() < 0.12: c = c.darkened(0.45)   # pores
			img.set_pixel(x, y, c)
	return img

static func _mould() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var n := _noise(31, 0.2); var r := _rng(31)
	for y in S:
		for x in S:
			var k := clampf(0.5 + n.get_noise_2d(x, y), 0.0, 1.0)
			var c := Color("2a3020").lerp(Color("6a7a4a"), k)
			if r.randf() < 0.1: c = Color("c8d0a0")
			img.set_pixel(x, y, c)
	return img

## Marta's skin: grey and waxy, with mould coming through in blooms.
static func _skin() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var n := _noise(41, 0.15); var r := _rng(41)
	for y in S:
		for x in S:
			var k := clampf(0.5 + n.get_noise_2d(x, y) * 1.5, 0.0, 1.0)
			var c := Color("a69a8a").lerp(Color("4a5236"), smoothstep(0.55, 0.9, k))
			img.set_pixel(x, y, c.darkened(r.randf() * 0.08))
	return img

## A sheet of paper covered in boxes drawn inside boxes, in biro, pressed hard.
static func _box_drawing() -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	img.fill(Color("d6cfb8"))
	var r := _rng(47)
	for b in 5:
		var cx := r.randi_range(10, 54); var cy := r.randi_range(10, 54)
		var sz := r.randi_range(8, 14)
		while sz > 1:
			for i in range(-sz, sz + 1):
				for p in [Vector2i(cx + i, cy - sz), Vector2i(cx + i, cy + sz), Vector2i(cx - sz, cy + i), Vector2i(cx + sz, cy + i)]:
					if p.x >= 0 and p.y >= 0 and p.x < S and p.y < S: img.set_pixelv(p, Color("2a2a4a"))
			sz -= r.randi_range(2, 3)
			cx += r.randi_range(-1, 1); cy += r.randi_range(-1, 1)
	return img

static func _cardboard() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(51); var n := _noise(51, 0.2)
	for y in S:
		for x in S:
			var c := Color("9a7a50").darkened(0.08 * n.get_noise_2d(x, y) + r.randf() * 0.05)
			if y % 4 == 0: c = c.darkened(0.05)          # the corrugation showing through
			if absi(y - 16) <= 2: c = Color("b8a888").darkened(r.randf() * 0.05)   # parcel tape
			img.set_pixel(x, y, c)
	return img

static func _newspaper() -> Image:
	var S := 32
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(53)
	for y in S:
		for x in S:
			var c := Color("c8c0a8")
			if y % 3 != 0 and x % 16 > 1 and r.randf() < 0.45: c = Color("6a665c")   # columns of print
			if y < 5: c = Color("3a3a3a") if (x + y) % 3 != 0 else c                 # a headline
			img.set_pixel(x, y, c.darkened(r.randf() * 0.06))
	return img

static func _rug() -> Image:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := _rng(57)
	for y in S:
		for x in S:
			var dx := absi(x - 32); var dy := absi(y - 32)
			var ring := maxi(dx, dy)
			var c := Color("6a1e1e")
			if ring > 28: c = Color("2a1a3a")
			elif ring % 8 < 2: c = Color("b08a4a")
			elif (dx + dy) % 12 < 3: c = Color("2a3a5a")
			img.set_pixel(x, y, c.darkened(r.randf() * 0.1))
	return img
