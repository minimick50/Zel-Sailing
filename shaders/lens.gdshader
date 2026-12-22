shader_type canvas_item;
// The photo mode's filters, over whatever's on screen.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform int kind = 0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 soft(vec2 uv, vec2 px, float r) {
	vec3 sum = texture(screen, uv).rgb * 2.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.39996;
		float d = r * sqrt((float(i) + 0.5) / 12.0);
		sum += texture(screen, uv + vec2(cos(a), sin(a)) * d * px).rgb;
	}
	return sum / 14.0;
}

float edge(vec2 uv, vec2 px) {
	float a = luma(texture(screen, uv + vec2(px.x, 0.0)).rgb) - luma(texture(screen, uv - vec2(px.x, 0.0)).rgb);
	float b = luma(texture(screen, uv + vec2(0.0, px.y)).rgb) - luma(texture(screen, uv - vec2(0.0, px.y)).rgb);
	return length(vec2(a, b));
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	float scale = max(1.0, 1.0 / px.y / 1080.0);
	vec3 c = texture(screen, uv).rgb;
	float far = length((uv - 0.5) * vec2(1.2, 1.0));
	if (kind == 1) {
		// Late afternoon, whatever the time.
		c = pow(c, vec3(0.92, 1.0, 1.14)) * vec3(1.10, 1.0, 0.84);
		c = mix(c, c * c * (3.0 - 2.0 * c), 0.35);
		c += vec3(0.10, 0.05, 0.0) * smoothstep(0.7, 0.0, uv.y) * 0.6;
	} else if (kind == 2) {
		// A page out of a storybook: flat washes, inked edges, paper showing through.
		vec3 s = soft(uv, px, 5.0 * scale);
		float l = luma(s);
		vec3 flat_ = s * ((floor(l * 6.0) + 0.75) / 6.0) / max(l, 0.02);
		c = mix(s, flat_, 0.55);
		c = mix(vec3(luma(c)), c, 1.18);
		float ink = smoothstep(0.10, 0.34, edge(uv, px * 1.4 * scale));
		c = mix(c, vec3(0.16, 0.10, 0.12), ink * 0.72);
		float paper = grain(uv / px / (2.0 * scale)) * 0.05 + 0.975;
		c *= paper * vec3(1.02, 1.0, 0.95);
		c = mix(c, vec3(0.97, 0.93, 0.84), smoothstep(0.56, 0.68, far) * 0.9);
	} else if (kind == 3) {
		// Found in a drawer.
		float l = luma(c);
		l = l * l * (3.0 - 2.0 * l);
		c = mix(vec3(0.17, 0.10, 0.07), vec3(0.98, 0.90, 0.74), l);
		c += (grain(uv / px / scale) - 0.5) * 0.07;
		c *= 1.0 - 0.62 * smoothstep(0.38, 0.78, far);
	} else if (kind == 4) {
		// Pen and ink.
		float l = luma(c);
		float ink = smoothstep(0.05, 0.22, edge(uv, px * 1.2 * scale));
		vec2 p = uv / px / scale;
		float hatch = 1.0;
		if (l < 0.55) { hatch = min(hatch, step(0.32, fract((p.x + p.y) / 7.0))); }
		if (l < 0.30) { hatch = min(hatch, step(0.36, fract((p.x - p.y) / 6.0))); }
		float v = min(hatch, 1.0 - ink);
		c = mix(vec3(0.10, 0.09, 0.14), vec3(0.97, 0.94, 0.87), v);
	} else if (kind == 5) {
		// Half remembered.
		vec3 s = soft(uv, px, 16.0 * scale);
		c = 1.0 - (1.0 - c) * (1.0 - s * 0.62);
		c = mix(c, vec3(1.0, 0.86, 0.92), 0.08);
	} else if (kind == 6) {
		// Cold snap.
		c = pow(c, vec3(1.12, 1.0, 0.90)) * vec3(0.88, 1.0, 1.14);
		c = mix(vec3(luma(c)), c, 0.78);
		c = mix(c, vec3(0.90, 0.96, 1.0), smoothstep(0.52, 0.95, far) * 0.55);
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
