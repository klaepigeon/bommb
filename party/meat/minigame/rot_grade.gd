extends Node
class_name RotGrade
## Puts Super Tux Party's own minigames through MEAT PARTY's look without touching their
## scenes: a darker, desaturated, red-shifted grade with fog, the lights gone sickly, and a
## film of grain and vignette over the screen. The lobby adds it to any minigame that isn't
## a MeatArena.

const OVERLAY := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = fract(sin(dot(SCREEN_UV * 900.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 d = SCREEN_UV - 0.5;
	float v = smoothstep(0.85, 0.25, length(d));
	c = mix(c, c * vec3(1.05, 0.82, 0.78), 0.6);
	c *= mix(0.35, 1.0, v);
	c += (g - 0.5) * 0.06;
	COLOR = vec4(c, 1.0);
}
"""


func _ready() -> void:
	await get_tree().process_frame
	var root := get_parent()
	for n in root.find_children("*", "WorldEnvironment", true, false):
		_grade((n as WorldEnvironment).environment)
	for n in root.find_children("*", "Camera3D", true, false):
		var c := n as Camera3D
		if c.environment:
			_grade(c.environment)
	if root.find_children("*", "WorldEnvironment", true, false).is_empty():
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_COLOR
		we.environment.background_color = Color(0.08, 0.03, 0.03)
		_grade(we.environment)
		root.add_child(we)
	for n in root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		l.light_color = l.light_color * Color(1.0, 0.78, 0.7)
		l.light_energy *= 0.8
	var layer := CanvasLayer.new()
	layer.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = OVERLAY
	rect.material = m
	layer.add_child(rect)
	root.add_child(layer)


func _grade(e: Environment) -> void:
	if e == null:
		return
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.65
	e.adjustment_contrast = 1.15
	e.adjustment_brightness = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color(0.25, 0.06, 0.05)
	e.fog_density = clampf(e.fog_density, 0.006, 0.01)
	e.ambient_light_color = e.ambient_light_color * Color(1.0, 0.7, 0.65)
	if e.background_mode == Environment.BG_SKY and e.sky and e.sky.sky_material is ProceduralSkyMaterial:
		var s := e.sky.sky_material as ProceduralSkyMaterial
		s.sky_top_color = Color(0.12, 0.03, 0.03)
		s.sky_horizon_color = Color(0.35, 0.1, 0.08)
		s.ground_horizon_color = Color(0.2, 0.06, 0.05)
	e.glow_enabled = true
	e.glow_intensity = 0.6
