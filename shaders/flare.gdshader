shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A lamp's flare, always facing the camera.
uniform vec4 tint : source_color = vec4(1.0, 0.84, 0.5, 1.0);
uniform float strength = 0.0;

void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(c + vec3(VERTEX.xy, 0.6), 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float l = length(p);
	float halo = exp(-l * 5.0) - 0.0067;
	float a = atan(p.y, p.x);
	float ray = pow(abs(cos(a * 3.0 + 0.4)), 24.0) * (1.0 - smoothstep(0.0, 0.85, l)) * 0.4;
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.97, 0.88), exp(-l * 9.0));
	ALPHA = clamp((halo + ray) * strength, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, l));
}
