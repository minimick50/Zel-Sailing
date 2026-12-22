shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back, shadows_disabled;
// The dark water at the bottom of a pit, with a foam rim and light moving on it.

#include "res://shaders/dg_noise.gdshaderinc"

uniform vec4 deep : source_color = vec4(0.02, 0.13, 0.20, 1.0);
uniform vec4 lit : source_color = vec4(0.10, 0.52, 0.60, 1.0);
uniform vec4 foam : source_color = vec4(0.75, 0.95, 0.96, 1.0);
uniform vec2 half_size = vec2(9.5, 3.5);
uniform vec4 falls = vec4(99.0, 0.0, 99.0, 0.0);   // two (x, z) places where water lands
uniform vec4 glow_at = vec4(0.0, 0.0, 1.0, 0.0);   // x, z, radius, strength

varying vec2 lp;

void vertex() {
	lp = VERTEX.xz;
	VERTEX.y += (sin(VERTEX.x * 0.9 + TIME * 1.1) + sin(VERTEX.z * 1.3 - TIME * 0.9)) * 0.05;
}

void fragment() {
	float edge = min(half_size.x - abs(lp.x), half_size.y - abs(lp.y));
	float c = dg_caustic(lp * 0.55, TIME * 0.8);
	float g = glow_at.w * smoothstep(glow_at.z, 0.0, length(lp - glow_at.xy));
	vec3 col = mix(deep.rgb, lit.rgb, clamp(0.16 + 0.30 * dg_noise(lp * 0.4 + TIME * 0.1) + g, 0.0, 1.0));
	col += lit.rgb * c * (0.45 + g);
	float w = dg_noise(lp * 2.2 + vec2(TIME * 0.3, -TIME * 0.2));
	float rim = smoothstep(0.55, 0.40, edge + w * 0.35) * smoothstep(0.25, 0.5, w + 0.2);
	float d = min(length(lp - falls.xy), length(lp - falls.zw));
	float churn = smoothstep(1.9, 0.5, d + w * 0.9);
	float rings = smoothstep(0.80, 0.95, sin(d * 5.0 - TIME * 5.0 + w * 2.0)) * smoothstep(5.0, 1.5, d);
	col = mix(col, foam.rgb, clamp(rim * 0.8 + churn + rings * 0.5, 0.0, 1.0));
	ALBEDO = col;
}
