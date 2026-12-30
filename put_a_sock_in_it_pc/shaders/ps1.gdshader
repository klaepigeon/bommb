// World surfaces: unfiltered low-res textures and vertices snapped to a coarse screen grid, so
// geometry swims slightly as you move, like a 1997 console. Optional pulse for living flesh.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 ps1_snap = vec2(0.0);   // the PS1 wobble (Game.apply_wobble sets it on every material); 0 = off
uniform float roughness = 0.95;
uniform vec3 emission = vec3(0.0);
uniform float pulse = 0.0;        // flesh: vertices breathe along their normals
uniform float pulse_speed = 1.3;
uniform bool use_vertex_color = false;
// AoMap (scripts/world/ao_map.gd)
uniform bool ao_on = false;
uniform sampler2D ao_map : filter_linear, repeat_disable, hint_default_white;
uniform vec4 ao_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float ao_floor = 0.0;
uniform float ao_ceil = 2.7;
// PC build (docs/PC.md): affine texture mapping (the PS1 had no perspective correction: textures
// slide and bend across big polygons as you move), world-space UVs for room surfaces, and a
// second page below a painted line (the Soviet dado), so walls don't depend on mesh UVs.
uniform float affine = 0.0;           // 0 perspective-correct .. 1 fully affine
uniform bool world_uv = false;
uniform sampler2D lower_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 lower_color : source_color = vec4(1.0);
uniform float split = 0.0;            // m above floor_y; 0 = one page
uniform float floor_y = 0.0;
uniform vec4 stripe_color : source_color = vec4(0.22, 0.2, 0.18, 1.0);
varying vec3 wpos;
varying vec3 wnrm;
varying vec3 auv;                      // (uv * w, w): divided per pixel, it interpolates affinely


void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (pulse > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += NORMAL * pulse * sin(TIME * pulse_speed + wp.x * 2.1 + wp.y * 1.7 + wp.z * 2.9);
	}
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_snap.x > 0.0) clip.xy = floor(clip.xy / clip.w * ps1_snap * 0.5 + 0.5) / (ps1_snap * 0.5) * clip.w;
	POSITION = clip;
	auv = vec3(UV * clip.w, clip.w);
}

vec2 surface_uv(vec2 uv) {
	if (world_uv) {
		if (abs(wnrm.y) > 0.6) return wpos.xz;
		return vec2(abs(wnrm.z) > abs(wnrm.x) ? wpos.x : wpos.z, -wpos.y);
	}
	return mix(uv, auv.xy / auv.z, affine);
}

void fragment() {
	vec2 suv = surface_uv(UV) * uv_scale;
	float hh0 = wpos.y - floor_y;
	bool low = split > 0.0 && hh0 < split && abs(wnrm.y) < 0.6;
	vec4 t = low ? texture(lower_tex, suv) : texture(albedo_tex, suv);
	vec3 c = t.rgb * (low ? lower_color.rgb : albedo_color.rgb);
	if (split > 0.0 && abs(wnrm.y) < 0.6 && abs(hh0 - split) < 0.025) c = stripe_color.rgb;
	if (use_vertex_color) c *= COLOR.rgb;
	if (ao_on) {
		vec2 aouv = (wpos.xz - ao_rect.xy) / ao_rect.zw;
		if (aouv.x > 0.0 && aouv.y > 0.0 && aouv.x < 1.0 && aouv.y < 1.0) {
			vec2 a = texture(ao_map, aouv).rg;
			float hh = wpos.y - ao_floor;
			c *= mix(1.0, a.r, (1.0 - smoothstep(0.0, 0.75, hh)) * step(-0.15, hh)) * mix(1.0, a.g, smoothstep(ao_ceil - ao_floor - 0.5, ao_ceil - ao_floor, hh));
		}
	}
	ALBEDO = c;
	ROUGHNESS = roughness;
	EMISSION = emission * c;
}
