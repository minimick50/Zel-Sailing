// The colour distance fades to. The sky just above the horizon and the far sea
// both use this, so no line shows where they meet.
uniform vec4 haze : source_color = vec4(0.6, 0.75, 0.93, 1.0);
// Low light spilling along the horizon under the sun or moon. a = how much.
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.5, 0.0);
// The cooler colour of the horizon with your back to the light.
uniform vec4 away : source_color = vec4(0.4, 0.66, 0.93, 1.0);
uniform vec3 glow_dir = vec3(1.0, 0.0, 0.0);

vec3 haze_col(vec3 dir) {
	float d = dot(normalize(vec3(dir.x, 0.0001, dir.z)), glow_dir);
	float k = max(d, 0.0);
	float k4 = k * k * k * k;
	float back = 0.5 - 0.5 * d;
	return mix(mix(haze.rgb, away.rgb, back * back * glow.a * 0.6), glow.rgb, glow.a * (k4 * 0.45 + k4 * k4 * k4 * 0.55));
}
