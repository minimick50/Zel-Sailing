shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soft shaft of light on an open cone: y runs from +half (the opening) to -half.

#include "res://shaders/dg_noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.7, 0.85, 1.0, 1.0);
uniform float strength = 0.35;
uniform float half_len = 4.0;
uniform float blades = 0.0;     // shadows of a turning fan, counted round the shaft
uniform float blade_spin = 0.6;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float k = clamp(0.5 - local.y / (half_len * 2.0), 0.0, 1.0);
	float face = pow(abs(dot(normalize(NORMAL), VIEW)), 1.7);
	float ang = atan(local.z, local.x);
	float streak = 0.72 + 0.28 * dg_noise(vec2(ang * 3.0, k * 1.5 - TIME * 0.06)) + 0.18 * dg_noise(vec2(ang * 11.0, k * 0.6 + 4.0));
	float cut = 1.0;
	if (blades > 0.0) {
		cut = 0.35 + 0.65 * smoothstep(-0.25, 0.35, sin(ang * blades + TIME * blade_spin * blades));
	}
	float a = smoothstep(0.0, 0.06, k) * pow(1.0 - k, 1.3) * face * streak * cut * strength;
	ALBEDO = tint.rgb;
	ALPHA = a;
}
