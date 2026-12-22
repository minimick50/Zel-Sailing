shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/wave.gdshaderinc"

global uniform float sea_time;
// Foam colour under the present sky, and how much night there is.
global uniform vec4 sea_foam;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// 0 = trail ribbon behind a hull, 1 = collar of foam hugging the waterline.
uniform int mode = 0;
uniform float speed_k = 0.0;
uniform vec4 tint : source_color = vec4(0.55, 0.8, 0.82, 1.0);

varying vec3 wpos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y = wave_h(w.xz, sea_time) + 0.05;
	wpos = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float t = sea_time;
	float lace = texture(noise_tex, wpos.xz * 0.13 + vec2(0.0, t * 0.010)).b * 0.62 + texture(noise_tex, wpos.xz * 0.21 - t * 0.012).r * 0.38;
	float d;
	float tint_a;
	if (mode == 0) {
		float a = UV.y;
		float k = COLOR.a;
		float s = abs(UV.x - 0.5) * 2.0;
		float arm = smoothstep(0.55, 0.85, s) * (1.0 - smoothstep(0.93, 1.0, s));
		float churn = (1.0 - smoothstep(0.1, 0.6 + a * 0.3, s)) * (1.0 - smoothstep(0.0, 0.4, a));
		d = max(arm * (1.0 - a * 0.7), churn) * pow(1.0 - a, 1.3) * k;
		tint_a = (1.0 - smoothstep(0.6, 1.0, s)) * (1.0 - a) * k * 0.22;
	} else {
		float out_ = UV.y;
		float bow = COLOR.r;
		float k = speed_k;
		d = pow(1.0 - out_, 1.4) * (0.42 + k * (0.4 + bow * 0.9));
		d = max(d, (1.0 - smoothstep(0.08, 0.16, out_)) * 0.85);
		tint_a = (1.0 - out_) * 0.18;
	}
	float foam = smoothstep(1.0 - d, 1.0 - d + 0.14, lace);
	// At night the stirred water glows where the plankton is.
	float night = sea_foam.a;
	vec3 glowing = vec3(0.10, 0.85, 0.72);
	vec3 under = mix(tint.rgb * sea_foam.rgb, glowing * 0.55, night * 0.8);
	ALBEDO = mix(under, mix(sea_foam.rgb, glowing * 0.75 + sea_foam.rgb * 0.35, night * 0.6), clamp(foam * 1.3, 0.0, 1.0));
	ALPHA = clamp(max(foam * 0.9, tint_a * (1.0 + night)), 0.0, 0.92);
}
