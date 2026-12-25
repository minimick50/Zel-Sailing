shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One lick of flame: pale in the heart of it, orange, and red where it gives out, always climbing and never still. For
// particles, so it comes up, stretches, and is torn to bits by the end.
uniform vec4 tint : source_color = vec4(1.0);
global uniform sampler2D noise_rg : filter_linear, repeat_enable;
varying flat float age;
varying flat float seed;

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec2 uv = i.xy + vec2(37.0, 17.0) * i.z + f.xy;
	vec2 two = textureLod(noise_rg, (uv + 0.5) / 256.0, 0.0).rg;
	return mix(two.x, two.y, f.z);
}

void vertex() {
	mat4 facing = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	facing = facing * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	seed = fract(float(INSTANCE_ID) * 0.6180339) * 9.0;
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * 1.5 + seed * 7.0;
	x += (vnoise(vec3(y * 2.2 - t, seed * 5.0 + 20.0, t * 0.3)) - 0.5) * 0.95 * y;
	float wide = 1.08 * pow(y + 0.015, 0.48) * pow(max(1.0 - y, 0.0), 0.85);
	float in_ = 1.0 - abs(x) / max(wide, 0.001);
	float n = vnoise(vec3(x * 1.7 + seed * 9.0 + 40.0, y * 2.4 - t * 1.4, seed * 3.0 + t * 0.2));
	float heat = in_ * 0.72 + (n - 0.5) * 0.95 + (1.0 - y) * 0.30 - age * 0.70;
	vec3 col = mix(vec3(0.80, 0.13, 0.04), vec3(1.0, 0.42, 0.08), smoothstep(0.14, 0.20, heat));
	col = mix(col, vec3(1.0, 0.74, 0.20), smoothstep(0.38, 0.44, heat));
	col = mix(col, vec3(1.0, 0.96, 0.68), smoothstep(0.66, 0.74, heat));
	ALBEDO = col * tint.rgb;
	ALPHA = tint.a * smoothstep(0.02, 0.07, heat) * step(0.0, in_) * smoothstep(0.0, 0.10, age);
}
