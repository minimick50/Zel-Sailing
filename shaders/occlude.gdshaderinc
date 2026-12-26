// Dissolves geometry that sits between the camera and the player,
// so palm trees and pillars never hide the hero.
global uniform vec3 player_pos;

const float BAYER4[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

// `up` is how much it faces the sky if it's land, or -9 if it isn't. The camera keeps itself off the land, so land only goes when it's
// right between the two of you: there's nothing behind it but sea.
bool occluding(vec3 wpos, vec3 cam, vec2 frag, float up) {
	vec3 target = player_pos + vec3(0.0, 1.0, 0.0);
	vec3 seg = target - cam;
	float len = length(seg);
	if (len < 2.0) {
		return false;
	}
	vec3 dir = seg / len;
	float along = dot(wpos - cam, dir);
	float near_cam = 1.0 - smoothstep(0.7, 1.5, length(wpos - cam));
	float floor_ = smoothstep(0.35, 0.6, up);
	near_cam *= step(up, -5.0);
	float fade = near_cam;
	if (along > 0.0 && along < len - 1.6 && wpos.y > player_pos.y + 0.1 && wpos.y > cam.y + dir.y * along - mix(0.9, -0.15, floor_)) {
		// A hole for him to be seen through, and it's narrower at your end, or a cliff beside the camera would go as well.
		float r = up > -5.0 ? mix(0.15, 1.3, along / len) : mix(1.3, 1.8, along / len);
		float dist = length(wpos - cam - dir * along);
		// Its feet stay put, and it comes in over half a metre, not at a line.
		float feet = smoothstep(0.1, 0.8, wpos.y - player_pos.y) * smoothstep(0.0, 0.35, wpos.y - (cam.y + dir.y * along - mix(0.9, -0.15, floor_)));
		fade = max(fade, (1.0 - smoothstep(r * 0.5, r, dist)) * feet);
	}
	ivec2 p = ivec2(frag) % 4;
	float threshold = (BAYER4[p.y * 4 + p.x] + 0.5) / 16.0;
	return fade * 0.85 > threshold;
}
