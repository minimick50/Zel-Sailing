shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sheets of falling rain on an open cylinder: round the camera for a downpour,
// or hung under a squall and seen from miles off.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.72, 0.80, 0.90, 1.0);
uniform float strength = 0.0;
uniform vec2 tiles = vec2(6.0, 0.9);
uniform float fall = 2.0;
// How far the foot of the sheet is blown aside, in metres (world x, z).
uniform vec2 blown = vec2(0.0);
// 1 = a solid body of rain seen from outside, 0 = a thin veil near the camera.
uniform float body = 0.0;
uniform float near_fade = 3.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos.xz += blown * UV.y * 2.0;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wpos, 1.0));
}

void fragment() {
	float down = clamp(UV.y * 2.0, 0.0, 1.0);
	vec2 q = vec2(down * tiles.y - TIME * fall * tiles.y, UV.x * tiles.x);
	float a = texture(noise_tex, q).a;
	float b = texture(noise_tex, vec2(q.x * 0.7 - TIME * 0.21 * fall, q.y * 1.7 + 0.37)).a;
	float gust = texture(noise_tex, vec2(UV.x * 3.0 + TIME * 0.05, down * 0.5 - TIME * 0.2)).g;
	float streak = smoothstep(0.80, 0.97, a) * 0.6 + smoothstep(0.84, 0.98, b) * 0.4;
	float veil = streak * (0.45 + gust * 0.8);
	float d = distance(CAMERA_POSITION_WORLD, wpos);
	float al;
	if (body > 0.5) {
		float side = abs(dot(normalize(NORMAL), VIEW));
		al = (0.34 + gust * 0.34 + veil * 0.35) * smoothstep(0.05, 0.75, side);
		al *= smoothstep(0.0, 0.06, down) * mix(1.0, 0.72, down);
	} else {
		al = veil * smoothstep(0.0, 0.3, down) * (1.0 - smoothstep(0.75, 1.0, down));
	}
	ALBEDO = tint.rgb;
	ALPHA = clamp(al * strength * smoothstep(near_fade, near_fade * 3.0, d), 0.0, 0.92);
}
