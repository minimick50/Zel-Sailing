shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

#include "res://shaders/ghost_core.gdshaderinc"

// The crew: solid at the edges, nearly gone in the middle, fading to mist at the feet.
uniform float floor_y = 0.0;

void fragment() {
	vec4 slot = pal[clamp(int(COLOR.r * 15.9375), 0, 15)];
	if (slot.a < 0.5) {
		discard;
	}
	float rim;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 col = haunt(COLOR.rgb, NORMAL, VIEW, wn, rim);
	float feet = smoothstep(0.0, 1.3, wpos.y - floor_y + (vnoise(wpos * 2.5 - vec3(0.0, TIME, 0.0)) - 0.5) * 0.7);
	// Two lit sockets where the face was (UVs run from the middle of it).
	float eye = 0.0;
	if (abs(UV.x) < 1.0) {
		vec2 q = vec2(abs(UV.x) - 0.106, UV.y + abs(abs(UV.x) - 0.106) * 0.25) / vec2(0.052, 0.046);
		eye = 1.0 - smoothstep(0.75, 0.95, length(q));
		col *= 0.55 + 0.45 * smoothstep(1.2, 2.2, length(q));
	}
	ALBEDO = mix(col + edge.rgb * 0.10, mix(edge.rgb, vec3(1.0), 0.65), eye);
	ALPHA = max(clamp(0.42 + rim * 0.55, 0.0, 1.0) * feet, eye);
}
