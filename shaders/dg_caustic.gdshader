shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Drawn over a lit surface as its next pass: water light rippling on stone.

#include "res://shaders/dg_noise.gdshaderinc"
#include "res://shaders/occlude.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.35, 0.95, 0.90, 1.0);
uniform float strength = 0.5;
uniform vec4 spot = vec4(0.0, 0.0, 0.0, 12.0);   // world centre and reach

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (occluding(wpos, INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy, -9.0)) {
		discard;
	}
	vec2 p = abs(wnrm.y) > 0.6 ? wpos.xz : (abs(wnrm.x) > abs(wnrm.z) ? wpos.zy : wpos.xy);
	float near = smoothstep(spot.w, spot.w * 0.25, length((wpos - spot.xyz) * vec3(1.0, 0.85, 1.0)));
	ALBEDO = tint.rgb;
	ALPHA = near > 0.0 ? dg_caustic(p * 0.62, TIME * 0.85) * near * strength : 0.0;
}
