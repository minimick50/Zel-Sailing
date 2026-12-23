shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;
// A boat that isn't there: bright round the edges, thin in the middle, with a slow shimmer up it.

uniform float strength = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float bands = 0.5 + 0.5 * sin(at.y * 7.0 - TIME * 2.4);
	ALBEDO = mix(vec3(0.36, 0.82, 0.95), vec3(0.93, 1.0, 1.0), clamp(edge * 1.1 + bands * 0.15, 0.0, 1.0));
	ALPHA = clamp(0.36 + edge * 0.5 + bands * 0.10, 0.0, 0.9) * strength;
}
