shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Standing water on a stone floor: deeper round the walls, broken up in the middle.

#include "res://shaders/dg_noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.05, 0.30, 0.36, 1.0);
uniform vec4 gleam : source_color = vec4(0.55, 1.0, 0.96, 1.0);
uniform vec2 half_size = vec2(7.0, 7.0);
uniform float wet = 0.45;        // how much of the floor is under water
uniform float shine = 0.35;

varying vec3 wpos;
varying vec2 lp;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX.xz;
}

void fragment() {
	float edge = min(half_size.x - abs(lp.x), half_size.y - abs(lp.y));
	float n = dg_noise(wpos.xz * 0.42) * 0.65 + dg_noise(wpos.xz * 1.1 + 7.0) * 0.35;
	float level = n + smoothstep(2.6, 0.0, edge) * 0.38 - (1.0 - wet);
	float body = smoothstep(0.0, 0.03, level);
	float rim = body * smoothstep(0.075, 0.03, level);
	float c = dg_caustic(wpos.xz * 0.75, TIME * 0.55);
	float skim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = tint.rgb;
	EMISSION = gleam.rgb * (c * shine * 0.5 + rim * 0.22 + skim * 0.10) * body;
	ALPHA = body * (0.50 + skim * 0.25);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}

void light() {
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += smoothstep(0.25, 0.5, s) * ATTENUATION * LIGHT_COLOR * 0.35;
}
