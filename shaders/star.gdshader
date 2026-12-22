shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Stars: big ones are four-pointed, small ones are dots. Each twinkles in its own time.
uniform float strength = 0.0;
uniform vec3 moon_v = vec3(0.0, 1.0, 0.0);

varying float lit;
varying float kind;
varying vec3 tint;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 view_at = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec3 dir = normalize(at - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	float tw = 0.72 + 0.28 * sin(TIME * (1.2 + INSTANCE_CUSTOM.x * 2.6) + INSTANCE_CUSTOM.x * 40.0);
	kind = INSTANCE_CUSTOM.y;
	lit = strength * tw * smoothstep(0.03, 0.22, dir.y);
	lit *= 1.0 - smoothstep(0.9975, 0.9985, dot(dir, moon_v));
	tint = mix(vec3(1.0, 0.90, 0.74), vec3(0.74, 0.86, 1.0), INSTANCE_CUSTOM.z);
	POSITION = PROJECTION_MATRIX * vec4(view_at + vec3(VERTEX.xy * size * (0.85 + 0.15 * tw), 0.0), 1.0);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float l = length(p);
	float dot_ = 1.0 - smoothstep(0.45, 0.95, l);
	float spike = 1.0 - smoothstep(0.0, 0.10, p.x * p.y * 2.6 + max(p.x, p.y) * 0.075 - 0.028);
	float four = max(spike * (1.0 - smoothstep(0.5, 1.0, l)), 1.0 - smoothstep(0.10, 0.24, l)) + exp(-l * 5.0) * 0.35;
	ALBEDO = tint;
	ALPHA = clamp(mix(dot_, four, kind) * lit, 0.0, 1.0);
}
