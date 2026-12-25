shader_type spatial;
render_mode cull_back;
// One lump of a blast, or of smoke. It boils while it's hot, goes from white through orange to soot as it cools, and comes
// apart in holes at the end instead of shrinking away.
uniform float heat = 1.0;      // over 1 is fresh, 0 is only smoke
uniform float gone = 0.0;      // how much of it's come apart
uniform float seed = 0.0;
uniform vec4 soot : source_color = vec4(0.24, 0.23, 0.26, 1.0);
global uniform sampler2D noise_rg : filter_linear, repeat_enable;
varying vec3 at;

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec2 uv = i.xy + vec2(37.0, 17.0) * i.z + f.xy;
	vec2 two = textureLod(noise_rg, (uv + 0.5) / 256.0, 0.0).rg;
	return mix(two.x, two.y, f.z);
}

float lump(vec3 d) {
	vec3 roll = vec3(seed * 7.0, seed * 3.0 - TIME * (0.25 + 0.9 * heat), seed * 11.0) + 40.0;
	return 0.72 + 0.62 * vnoise(d * 1.55 + roll) + 0.26 * vnoise(d * 3.7 + roll * 1.3);
}

void vertex() {
	vec3 d = normalize(VERTEX);
	at = d;
	vec3 a = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(d, a);
	vec3 p0 = d * lump(d);
	vec3 da = normalize(d + a * 0.09);
	vec3 db = normalize(d + b * 0.09);
	VERTEX = p0;
	vec3 n = normalize(cross(da * lump(da) - p0, db * lump(db) - p0));
	// (Leaning out a little, always: two that point opposite ways have a nothing between them, and that one pixel
	// gets into the glow and whites out the screen.)
	NORMAL = normalize((dot(n, d) < 0.0 ? -n : n) + d * 0.35);
}

void fragment() {
	vec3 roll = vec3(seed * 5.0, seed * 9.0 - TIME * 0.7, seed * 2.0) + 60.0;
	float n = vnoise(at * 2.3 + roll) * 0.65 + vnoise(at * 5.6 + roll * 1.4) * 0.35;
	if (gone > 0.0 && vnoise(at * 2.9 + seed * 13.0 + 20.0) * 0.7 + vnoise(at * 7.0 + seed * 4.0 + 9.0) * 0.3 < gone * 1.05 - 0.05) {
		discard;
	}
	// Hottest where it faces you: that's the thick of it.
	float hot = heat * (0.50 + 0.85 * n) + (heat > 0.05 ? 0.22 * (dot(NORMAL, VIEW) - 0.6) : 0.0);
	vec3 fire = mix(vec3(0.62, 0.11, 0.05), vec3(0.98, 0.38, 0.09), smoothstep(0.30, 0.36, hot));
	fire = mix(fire, vec3(1.0, 0.70, 0.20), smoothstep(0.52, 0.58, hot));
	fire = mix(fire, vec3(1.0, 0.95, 0.66), smoothstep(0.82, 0.90, hot));
	float lit = smoothstep(0.18, 0.23, hot);
	ALBEDO = soot.rgb * (0.78 + 0.44 * n) * (1.0 - lit);
	EMISSION = fire * lit;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float on = smoothstep(-0.10, 0.10, ndl) * 0.65 + smoothstep(0.35, 0.55, ndl) * 0.35;
		DIFFUSE_LIGHT += mix(vec3(0.50, 0.52, 0.72), vec3(1.10, 1.06, 1.0), on * smoothstep(0.3, 0.6, ATTENUATION)) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(-0.2, 0.4, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
