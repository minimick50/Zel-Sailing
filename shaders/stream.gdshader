shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// Fresh water. UV.x goes across it, UV.y along it in metres, and COLOR.r says how steep it is:
// flat water ripples, steep water goes white. COLOR.g is 1 along the edges. With no flow it's a tarn.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float flow = 1.0;
uniform float across = 4.0;
uniform vec4 deep : source_color = vec4(0.12, 0.40, 0.48, 1.0);
uniform vec4 lit : source_color = vec4(0.30, 0.64, 0.66, 1.0);
global uniform vec4 sea_foam;
varying float steep;
varying float side;

void vertex() {
	steep = COLOR.r;
	side = COLOR.g;
	VERTEX.y += 0.03 * sin(UV.y * 1.7 - TIME * 3.0 * flow + UV.x * 5.0);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * across, UV.y);
	float run = TIME * flow * mix(0.9, 5.5, steep);
	float a = texture(noise_tex, vec2(p.x * 0.10, p.y * mix(0.07, 0.022, steep)) - vec2(0.0, run * mix(0.07, 0.022, steep)) + vec2(TIME * 0.006, 0.0)).b;
	float b = texture(noise_tex, vec2(p.x * 0.27, p.y * mix(0.19, 0.05, steep)) - vec2(0.31, run * mix(0.19, 0.05, steep)) - vec2(TIME * 0.009, 0.0)).g;
	float n = a * 0.62 + b * 0.38;
	vec3 col = mix(deep.rgb, lit.rgb, smoothstep(0.32, 0.72, n));
	float rim = flow > 0.0 ? smoothstep(0.40, 0.50, abs(UV.x - 0.5) + (n - 0.5) * 0.16) : smoothstep(0.80, 0.86, side + (n - 0.5) * 0.10);
	float white = max(rim * 0.75, smoothstep(0.80, 0.90, n) * 0.55);
	white = max(white, steep * smoothstep(0.38, 0.62, n));
	float day = dot(sea_foam.rgb, vec3(0.333));
	ALBEDO = mix(col * (0.30 + 0.75 * day), sea_foam.rgb, white);
}
