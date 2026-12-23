shader_type spatial;
render_mode cull_back;
// One of a shoal. COLOR is its first colour and INSTANCE_CUSTOM its second (and, in alpha, how far through
// a wag it started); which goes where is in the points' own colour, handed over as UV2 by shoal.gd.
global uniform float sea_light;
global uniform sampler2D noise_rg : filter_linear, repeat_enable;
varying vec3 a;
varying vec3 b;
varying vec3 world;

void vertex() {
	float ph = TIME * 9.0 + INSTANCE_CUSTOM.a * 40.0;
	// The nose hardly moves. The tail does all the work.
	float back = clamp((VERTEX.z + 0.12) / 0.36, 0.0, 1.0);
	VERTEX.x += sin(ph - back * 2.4) * 0.055 * back * back + sin(ph) * 0.006;
	a = COLOR.rgb;
	b = INSTANCE_CUSTOM.rgb;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = mix(a, b, step(0.5, UV2.x)) * UV2.y;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	EMISSION = col * (0.16 + 0.35 * up * sea_light);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += (smoothstep(-0.25, 0.5, ndl) * 0.75 + 0.10) * mix(0.55, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
