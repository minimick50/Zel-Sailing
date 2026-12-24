shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Three strands, laid up right-handed, by somebody in a hurry.
uniform vec3 pale : source_color = vec3(0.86, 0.72, 0.46);
uniform vec3 dark : source_color = vec3(0.46, 0.33, 0.18);
uniform float burn = -1.0;      // how far along the fire's got, or under nothing
uniform float strain = 0.0;
varying vec3 n;

void vertex() {
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float lay = fract(UV.y * 5.0 + UV.x * 1.0);
	float groove = smoothstep(0.0, 0.22, lay) * (1.0 - smoothstep(0.78, 1.0, lay));
	vec3 c = mix(dark, pale, groove);
	c *= 0.62 + 0.38 * smoothstep(-0.5, 0.6, n.y);
	c = mix(c, vec3(0.95, 0.42, 0.28), strain * 0.45);
	if (burn >= 0.0) {
		float d = UV.y - burn;
		if (d < -0.05) {
			discard;
		}
		c = mix(vec3(1.0, 0.72, 0.25), c, smoothstep(0.0, 0.35, d));
		EMISSION = mix(vec3(1.6, 0.7, 0.15), vec3(0.0), smoothstep(-0.05, 0.25, d));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
