shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/ghost_core.gdshaderinc"

void fragment() {
	float rim;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = haunt(COLOR.rgb, NORMAL, VIEW, wn, rim);
}
