shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// Dust going outwards from a bang, or the water: bright and torn at the front, thinning out behind.
uniform vec4 tint : source_color = vec4(1.0, 0.94, 0.80, 0.8);
uniform float seed = 0.0;
global uniform sampler2D noise_rg : filter_linear, repeat_enable;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float torn = textureLod(noise_rg, vec2(a * 0.16 + seed, r * 0.10 + seed * 3.0), 0.0).r;
	float fine = textureLod(noise_rg, vec2(a * 0.55 - seed, r * 0.35), 0.0).g;
	float front = 0.90 + 0.09 * (torn - 0.5);
	float body = smoothstep(front - 0.42, front - 0.02, r) * (1.0 - smoothstep(front - 0.01, front + 0.015, r));
	body *= mix(0.25, 1.0, smoothstep(0.30, 0.62, fine * 0.6 + torn * 0.4 + (r - front + 0.2)));
	ALBEDO = tint.rgb;
	ALPHA = body * tint.a * ALPHA;
}
