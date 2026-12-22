shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A shaft of wind-light: soft at the sides, two ribbons climbing round it,
// melting into the sky. Lay it on an open cone with the wide end up.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.36, 1.0, 0.82, 1.0);
uniform float strength = 0.6;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float up = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
	float side = abs(dot(normalize(NORMAL), VIEW));
	float body = pow(side, 2.5);
	float a = UV.x + up * 3.0 - TIME * 0.10;
	float ribbon = 1.0 - smoothstep(0.03, 0.16, abs(fract(a * 2.0) - 0.5));
	float veil = texture(noise_tex, vec2(UV.x * 2.0 + TIME * 0.03, up * 1.6 - TIME * 0.12)).g;
	float fade = pow(1.0 - up, 1.7) * smoothstep(0.0, 0.03, up);
	float a_ = (body * (0.30 + veil * 0.35) + ribbon * pow(side, 1.2) * 0.42 * (0.5 + veil)) * fade;
	float d = distance(CAMERA_POSITION_WORLD, wpos);
	ALBEDO = mix(tint.rgb, vec3(0.9, 1.0, 0.97), ribbon * 0.35);
	ALPHA = clamp(a_ * strength * smoothstep(3.0, 12.0, d), 0.0, 1.0);
}
