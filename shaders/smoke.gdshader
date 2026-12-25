shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One puff from a chimney, a funnel or the end of a gun: a lumpy thing with the light on one side of it, that spreads as it
// goes and wears through. For particles: how old each one is comes along with it.
uniform vec4 tint : source_color = vec4(0.85, 0.85, 0.86, 0.8);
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
	vec2 p = (UV * 2.0 - 1.0) / mix(0.62, 1.0, sqrt(age));
	float t = TIME * 0.22;
	float big = vnoise(vec3(p * 1.35 + seed * 7.3 + 30.0, seed * 3.1 + t));
	float fine = vnoise(vec3(p * 3.1 + seed * 5.1 + 60.0, seed * 2.3 + t * 1.7));
	float thick = 0.80 - dot(p, p) * 1.15 + (big - 0.5) * 1.0 + (fine - 0.5) * 0.42 - age * 0.55;
	// Which way it's facing, from how it thickens across the screen.
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	vec2 over = vec2(dFdx(thick), dFdy(thick));
	float area = px.x * py.y - px.y * py.x;
	vec2 lean = vec2(over.x * py.y - over.y * px.y, over.y * px.x - over.x * py.x) / (abs(area) < 1e-9 ? 1e-9 : area);
	NORMAL = normalize(vec3(clamp(-lean.x, -4.0, 4.0), clamp(lean.y, -4.0, 4.0), 1.1));
	ALBEDO = tint.rgb * COLOR.rgb * (0.86 + 0.28 * fine);
	float edge = max(abs(dot(UV * 2.0 - 1.0, vec2(0.0))), max(abs(UV.x * 2.0 - 1.0), abs(UV.y * 2.0 - 1.0)));
	ALPHA = tint.a * COLOR.a * smoothstep(0.0, 0.09 + 0.22 * age, thick) * smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.72, 1.0, age)) * (1.0 - smoothstep(0.92, 1.0, edge));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float on = smoothstep(-0.15, 0.15, ndl) * 0.60 + smoothstep(0.35, 0.60, ndl) * 0.40;
		DIFFUSE_LIGHT += mix(vec3(0.52, 0.55, 0.72), vec3(1.10, 1.06, 1.0), on) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(-0.2, 0.4, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
