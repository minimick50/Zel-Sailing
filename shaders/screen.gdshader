shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A sheet of oiled paper with a lamp behind it, and somebody's thumbprint.
uniform vec4 paper : source_color = vec4(0.96, 0.80, 0.50, 1.0);
uniform vec4 rim : source_color = vec4(0.50, 0.22, 0.10, 1.0);
uniform vec2 lamp = vec2(0.5, 0.42);
uniform float glow = 1.0;
global uniform sampler2D noise_rg : filter_linear, repeat_enable;

void fragment() {
	vec2 q = (UV - lamp) * vec2(1.78, 1.0);
	float flick = 0.5 * sin(TIME * 7.3) + 0.3 * sin(TIME * 12.1 + 1.0) + 0.2 * sin(TIME * 21.0);
	float d = length(q) * (1.0 + 0.012 * flick);
	float light = exp(-d * d * 2.1) * (1.0 + 0.035 * flick);
	float fibre = textureLod(noise_rg, UV * vec2(3.1, 0.35), 0.0).r * 0.6 + textureLod(noise_rg, UV * vec2(0.5, 2.4) + 0.3, 0.0).g * 0.4;
	float blotch = textureLod(noise_rg, UV * 0.045 + 0.2, 0.0).r;
	vec3 col = mix(rim.rgb, paper.rgb, clamp(light * 1.15, 0.0, 1.0));
	col *= 0.93 + 0.10 * fibre;
	col *= 0.94 + 0.10 * blotch;
	vec2 e = min(UV, 1.0 - UV) * vec2(1.78, 1.0);
	col *= 0.35 + 0.65 * smoothstep(0.0, 0.14, min(e.x, e.y));
	ALBEDO = col * glow;
}
