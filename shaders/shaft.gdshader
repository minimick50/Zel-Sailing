shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Daylight, on its way from a window to the floor.
uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float strength = 0.2;

void fragment() {
	float edge = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float along = smoothstep(0.0, 0.10, UV.y) * pow(1.0 - UV.y, 1.35);
	ALBEDO = tint.rgb;
	ALPHA = strength * edge * along;
}
