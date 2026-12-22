shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Falling water: UV.y runs down the sheet.

#include "res://shaders/dg_noise.gdshaderinc"

uniform vec4 deep : source_color = vec4(0.10, 0.42, 0.52, 1.0);
uniform vec4 foam : source_color = vec4(0.80, 0.97, 0.98, 1.0);
uniform float len = 14.0;

void vertex() {
	float k = UV.y;
	VERTEX.x += sin(TIME * 5.0 + k * 14.0) * 0.03 * k;
}

void fragment() {
	float down = UV.y * len;
	float x = UV.x;
	float s1 = dg_noise(vec2(x * 9.0, down * 0.55 - TIME * 5.2));
	float s2 = dg_noise(vec2(x * 21.0 + 5.0, down * 0.9 - TIME * 7.4));
	float streak = s1 * 0.6 + s2 * 0.4;
	float white = smoothstep(0.52, 0.60, streak + UV.y * 0.10);
	float mid = smoothstep(0.36, 0.42, streak);
	vec3 col = mix(deep.rgb * 0.75, deep.rgb * 1.35, mid);
	col = mix(col, foam.rgb, white);
	float side = min(x, 1.0 - x) + (dg_noise(vec2(down * 1.3 - TIME * 5.5, x * 3.0)) - 0.5) * 0.16;
	ALBEDO = col;
	ALPHA = smoothstep(0.02, 0.07, side) * mix(0.78, 0.96, white) * smoothstep(1.0, 0.93, UV.y);
}
