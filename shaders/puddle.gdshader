shader_type spatial;
// Rainwater in a hollow. flash lights it up when the sky does.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform float flash = 0.0;
uniform vec3 deep : source_color = vec3(0.11, 0.14, 0.21);
uniform vec3 sheen : source_color = vec3(0.42, 0.48, 0.58);

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) + (vnoise(wpos.xz * 1.5) - 0.5) * 0.55;
	float in_ = 1.0 - smoothstep(0.70, 0.73, r);
	if (in_ < 0.02) {
		discard;
	}
	// Rings from the rain.
	vec2 c = wpos.xz * 1.6;
	vec2 id = floor(c);
	float beat = fract(TIME * 0.9 + hash(id));
	float d = length(fract(c) - 0.5);
	float drop = (1.0 - smoothstep(0.02, 0.05, abs(d - beat * 0.45))) * (1.0 - beat);
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = mix(deep, sheen, slant * 0.85);
	col = mix(col, sheen * 1.25, drop * 0.7);
	col = mix(col, sheen * 1.1, (1.0 - smoothstep(0.03, 0.05, abs(r - 0.68))) * 0.6);
	ALBEDO = mix(col, vec3(0.86, 0.96, 1.0), flash);
	ALPHA = in_ * 0.88;
}
