shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A hanging curtain of light. UV.x runs along it, UV.y from the hem up.
uniform float strength = 0.0;
uniform float shift = 0.0;
uniform vec3 low_col : source_color = vec3(0.25, 1.0, 0.65);
uniform vec3 high_col : source_color = vec3(0.45, 0.35, 1.0);

float h1(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }

void vertex() {
	float w = UV.x * 9.0 + TIME * 0.12 + shift;
	VERTEX.z += sin(w) * 9.0 + sin(w * 2.3 + TIME * 0.2) * 4.0;
	VERTEX.y += sin(w * 0.7 + 1.0) * 5.0;
}

void fragment() {
	float x = UV.x * 60.0 + shift * 7.0;
	float rays = 0.45 + 0.55 * n1(x + TIME * 0.5) * n1(x * 2.7 - TIME * 0.8) * 1.8;
	float body = smoothstep(0.0, 0.10, UV.y) * pow(1.0 - UV.y, 1.6);
	float ends = smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = mix(low_col, high_col, smoothstep(0.05, 0.75, UV.y));
	ALPHA = clamp(rays * body * ends * strength, 0.0, 1.0);
}
