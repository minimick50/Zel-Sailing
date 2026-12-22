shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Low mist on standing cards: thick at the foot, drifting along the wall.

#include "res://shaders/dg_noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.4, 0.5, 0.6, 1.0);
uniform float strength = 0.4;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = wpos.x + wpos.z;
	float n = dg_noise(vec2(s * 0.55 + TIME * 0.09, wpos.y * 1.1 - TIME * 0.04)) * 0.65 + dg_noise(vec2(s * 1.4 - TIME * 0.13, wpos.y * 2.3)) * 0.35;
	float up = 1.0 - UV.y;
	float ends = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	ALBEDO = tint.rgb;
	ALPHA = smoothstep(up * 0.9, up * 0.9 + 0.45, n) * ends * smoothstep(1.0, 0.55, up) * strength;
}
