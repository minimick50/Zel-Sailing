shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Slow rings spreading over the ground from the middle of a flat quad.
uniform vec4 tint : source_color = vec4(0.36, 1.0, 0.82, 1.0);
uniform float strength = 0.6;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float k = fract(TIME * 0.28);
	float ring = 1.0 - smoothstep(0.0, 0.05 + k * 0.05, abs(r - k * 0.95));
	float k2 = fract(TIME * 0.28 + 0.5);
	ring = max(ring * (1.0 - k), (1.0 - smoothstep(0.0, 0.05 + k2 * 0.05, abs(r - k2 * 0.95))) * (1.0 - k2));
	ALBEDO = tint.rgb;
	ALPHA = clamp((ring * 0.7 + exp(-r * 4.5) * 0.45) * strength, 0.0, 1.0) * (1.0 - smoothstep(0.9, 1.0, r));
}
