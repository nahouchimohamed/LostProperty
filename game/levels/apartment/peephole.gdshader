shader_type canvas_item;
// Looking through the door's peephole: a small round fisheye view of a dark, empty corridor.
// Deliberately simple (the real corridor is Part 2): black, a faint ceiling light, grain.

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r = length(uv);
	float lens = smoothstep(0.30, 0.27, r);
	vec2 f = uv * (1.0 + r * 1.6);
	float corridor = 0.035 + 0.05 * smoothstep(0.25, 0.0, abs(f.x)) * smoothstep(-0.2, 0.3, -f.y);
	float lamp = 0.25 * smoothstep(0.06, 0.0, length(f - vec2(0.0, -0.17)));
	float floor_line = 0.02 * step(0.09, f.y) * smoothstep(0.3, 0.0, abs(f.x));
	vec3 c = vec3(0.75, 0.8, 0.7) * (corridor + lamp + floor_line);
	c += (hash(SCREEN_UV * 900.0 + fract(TIME) * 10.0) - 0.5) * 0.04;
	c *= lens * (1.0 - r * 1.8);
	COLOR = vec4(max(c, 0.0), 1.0);
}
