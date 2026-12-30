shader_type spatial;
// The PC build's room walls (docs/PC.md): two real PBR materials, one below a painted line and
// one above (the Soviet dado: oil paint to shoulder height, whitewash or wallpaper over it), a
// thin painted stripe between, mapped in world space on whichever wall plane the face is on (so
// the export's UVs don't matter). Floors and ceilings use plain StandardMaterial3Ds.
render_mode cull_back;
uniform sampler2D lo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lo_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lo_rough : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lo_tint : source_color = vec4(1.0);
uniform float lo_scale = 0.5;
uniform sampler2D hi_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hi_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hi_rough : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 hi_tint : source_color = vec4(1.0);
uniform float hi_scale = 0.5;
uniform float split = 1.5;          // m above the floor (0: all upper)
uniform float floor_y = 0.0;
uniform vec4 stripe : source_color = vec4(0.25, 0.22, 0.2, 1.0);
uniform float stripe_w = 0.02;
uniform float grime = 0.35;         // darker near the floor, where hands and mops go
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// along the wall: x for walls facing z, z for walls facing x
	float along = abs(wn.z) > abs(wn.x) ? wp.x : wp.z;
	float h = wp.y - floor_y;
	bool lower = h < split;
	vec2 uv = vec2(along, -wp.y);
	vec3 alb; vec3 nrm; float rgh;
	if (lower) {
		vec2 u = uv * lo_scale;
		alb = texture(lo_albedo, u).rgb * lo_tint.rgb; nrm = texture(lo_normal, u).rgb; rgh = texture(lo_rough, u).g;
	} else {
		vec2 u = uv * hi_scale;
		alb = texture(hi_albedo, u).rgb * hi_tint.rgb; nrm = texture(hi_normal, u).rgb; rgh = texture(hi_rough, u).g;
	}
	if (split > 0.0 && abs(h - split) < stripe_w) { alb = stripe.rgb; rgh = 0.5; }
	alb *= mix(1.0 - grime, 1.0, smoothstep(0.0, 0.6, h));
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	ROUGHNESS = rgh;
}
