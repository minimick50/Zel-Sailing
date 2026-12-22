shader_type spatial;
// A ribbon of lightning: UV.x runs across it (-1 to 1), COLOR.a is how strong it is there.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.42, 0.72, 1.0, 1.0);
uniform float life = 1.0;

void fragment() {
	float a = 1.0 - abs(UV.x);
	float core = smoothstep(0.80, 0.90, a);
	float halo = a * a * a * 0.75 + smoothstep(0.62, 0.8, a) * 0.30;
	ALBEDO = (tint.rgb * halo + vec3(0.95, 0.99, 1.0) * core) * COLOR.a * life;
	ALPHA = 1.0;
}
