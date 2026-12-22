shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The sweep of a blade: a bright leading edge that thins into brushed streaks.
// UV.x runs along the arc, UV.y from the inner to the outer edge.
uniform float prog = 0.0;
uniform float tail = 0.6;
uniform float fade = 1.0;
uniform vec4 tint : source_color = vec4(0.75, 0.92, 1.0, 1.0);

void fragment() {
	float behind = (prog - UV.x) / tail;
	float on = step(0.0, behind) * step(behind, 1.0);
	float k = clamp(behind, 0.0, 1.0);
	float inner = mix(0.05, 0.86, pow(k, 0.7));
	float cut = smoothstep(inner, inner + 0.05, UV.y) * (1.0 - smoothstep(0.97, 1.0, UV.y));
	float lane = floor(UV.y * 16.0);
	float rag = fract(sin(lane * 91.7 + 3.1) * 43758.5);
	float brush = 1.0 - smoothstep(0.35 + rag * 0.65, 0.42 + rag * 0.65, k);
	ALBEDO = mix(tint.rgb, vec3(1.0), smoothstep(0.62, 0.9, UV.y) * (1.0 - k * 0.6));
	ALPHA = on * cut * brush * fade * tint.a * mix(0.95, 0.45, k);
}
