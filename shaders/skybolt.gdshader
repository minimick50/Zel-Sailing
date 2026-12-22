shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A ribbon that turns to face the camera. NORMAL carries its direction and
// UV2.x its width; UV.x runs across it and UV.y from the cloud to the ground.
uniform float grow = 1.0;
uniform float bright = 1.0;
uniform float seed = 0.0;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dir = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 side = normalize(cross(dir, CAMERA_POSITION_WORLD - at));
	// Never thinner than a few pixels, however far off.
	float w = UV2.x * max(1.0, distance(CAMERA_POSITION_WORLD, at) / 90.0);
	at += side * (UV.x - 0.5) * w * 2.0;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	float s = abs(UV.x - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.055, 0.11, s);
	float halo = pow(1.0 - s, 3.0) * 0.55 + pow(1.0 - s, 9.0) * 0.6;
	float shown = 1.0 - smoothstep(grow - 0.05, grow, UV.y);
	ALBEDO = mix(vec3(0.42, 0.58, 1.0), vec3(1.0), core);
	ALPHA = clamp(max(core, halo) * bright * shown, 0.0, 1.0);
}
