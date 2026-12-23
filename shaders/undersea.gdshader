shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// The top of the sea, from the wrong side: bright overhead, where you can see out, and a wrinkled
// mirror of the deep everywhere else.
uniform vec4 deep : source_color = vec4(0.05, 0.38, 0.50, 1.0);
uniform vec4 bright : source_color = vec4(0.80, 1.0, 0.98, 1.0);
global uniform sampler2D noise_rg : filter_linear, repeat_enable;
varying vec3 world;

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise_rg, (i + f + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 way = normalize(world - eye);
	float n1 = smooth_noise(world.xz * 0.55 + vec2(TIME * 0.45, TIME * 0.12));
	float n2 = smooth_noise(world.zx * 0.85 - vec2(TIME * 0.36, TIME * 0.22));
	float n3 = smooth_noise(world.xz * 2.1 + vec2(-TIME * 0.7, TIME * 0.5));
	float web = 1.0 - smoothstep(0.0, 0.16, abs(n1 - n2));
	float glint = 1.0 - smoothstep(0.0, 0.10, abs(n2 - n3));
	// Looking steeply up you see the sky; at a slant it's all reflection.
	float open = smoothstep(0.52, 0.92, way.y + (n1 - 0.5) * 0.34);
	vec3 col = mix(deep.rgb, bright.rgb * 0.82, open * 0.80);
	col += bright.rgb * (web * (0.20 + 0.45 * open) + glint * 0.12);
	float far = length((world - eye).xz);
	ALBEDO = col;
	ALPHA = 1.0 - smoothstep(26.0, 62.0, far);
}
