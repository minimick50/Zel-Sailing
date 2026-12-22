// The colour distance fades to. The sky just above the horizon and the far sea
// both use this, so no line shows where they meet.
uniform vec4 haze : source_color = vec4(0.6, 0.75, 0.93, 1.0);
// Low light spilling along the horizon under the sun or moon. a = how much.
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.5, 0.0);
uniform vec3 glow_dir = vec3(1.0, 0.0, 0.0);

vec3 haze_col(vec3 dir) {
	float k = max(dot(normalize(vec3(dir.x, 0.0001, dir.z)), glow_dir), 0.0);
	float k4 = k * k * k * k;
	return mix(haze.rgb, glow.rgb, glow.a * (k4 * 0.45 + k4 * k4 * k4 * 0.55));
}
