shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A cone of lamplight: bright at the lens, soft at the sides, gone at the far end.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.5, 1.0);
uniform float strength = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The side of a cylinder uses V from 0 at its far end to 0.5 at the lens.
	float along = clamp(UV.y * 2.0, 0.0, 1.0);
	float side = pow(abs(dot(normalize(NORMAL), VIEW)), 1.7);
	float motes = 0.75 + 0.5 * (texture(noise_tex, wpos.xz * 0.022 + vec2(TIME * 0.02, wpos.y * 0.05)).g - 0.5);
	float body = pow(along, 1.6) * 0.42 + pow(along, 7.0) * 0.5;
	float near = smoothstep(1.0, 9.0, distance(CAMERA_POSITION_WORLD, wpos));
	ALBEDO = tint.rgb;
	ALPHA = clamp(body * side * motes * strength * near, 0.0, 1.0);
}
