shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// Painted cumulus: three flat tones, a bright edge toward the light, and a
// flash from inside for thunderheads. "have" below 1 dissolves it.

#include "res://shaders/skyglow.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 lit : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.74, 0.93, 1.0);
uniform vec4 rim_col : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec3 light_dir = vec3(0.4, 0.7, 0.3);
uniform float haze_d = 0.003;
uniform float have = 1.0;
uniform float flash = 0.0;
uniform vec3 flash_at = vec3(0.0);

varying vec3 wpos;
varying vec3 wnrm;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (have < 0.99) {
		ivec2 b = ivec2(FRAGCOORD.xy) % 4;
		if (have * 1.05 < (BAYER[b.y * 4 + b.x] + 0.5) / 16.0) {
			discard;
		}
	}
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 n = normalize(wnrm);
	vec2 nz = texture(noise_tex, wpos.xz * 0.011 + wpos.y * 0.017).rg - 0.5;
	float k = dot(n, light_dir) * 0.62 + n.y * 0.42 + nz.x * 0.22 + nz.y * 0.16;
	float tone = smoothstep(-0.38, -0.30, k) * 0.40 + smoothstep(-0.04, 0.04, k) * 0.38 + smoothstep(0.36, 0.44, k) * 0.22;
	vec3 col = mix(shade.rgb, lit.rgb, tone);
	// Light creeping round the edge when the sun is behind.
	float edge = smoothstep(0.52, 0.80, 1.0 - max(dot(n, v), 0.0));
	float behind = smoothstep(0.1, 0.9, dot(-v, light_dir));
	col = mix(col, max(col, rim_col.rgb), edge * smoothstep(-0.35, 0.25, n.y) * (0.08 + behind * 0.72));
	if (flash > 0.001) {
		float near = 1.0 / (1.0 + pow(distance(wpos, flash_at) / 14.0, 2.0));
		col += vec3(0.62, 0.72, 1.0) * flash * near * (0.55 + 0.75 * smoothstep(0.0, 0.2, nz.x + nz.y + 0.12));
	}
	float dist = distance(CAMERA_POSITION_WORLD, wpos);
	ALBEDO = mix(col, haze_col(-v), 1.0 - exp(-dist * haze_d));
}
