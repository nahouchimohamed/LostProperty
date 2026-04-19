shader_type canvas_item;
// The camcorder's picture. A cheap lens (edges bent outward, red and blue fringes towards the sides, a dark
// round edge), grain and faint scan lines. Normal mode: a slightly washed-out colour picture. Night vision:
// the picture boosted and turned green, with bright lights blooming. `boot` (1 -> 0) is the blink of black
// and static as the camera comes up; `glitch` is interference (torn lines, a rolling bar).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float gain = 2.1;          // how much the dark is lifted in night vision
uniform float grain = 0.17;
uniform float night_vision = 1.0;  // 1 = green night vision, 0 = normal camcorder colour
uniform float glitch = 0.0;        // 0..1
uniform float boot = 0.0;          // 0..1
uniform float lens = 0.08;         // barrel bend
uniform float fringe = 0.004;      // colour fringe at the edges
uniform vec4 tint_dark : source_color = vec4(0.01, 0.06, 0.02, 1.0);
uniform vec4 tint_bright : source_color = vec4(0.62, 1.0, 0.58, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 sample_lens(vec2 uv, float spread) {
	vec2 d = uv - 0.5;
	float r = textureLod(screen_tex, 0.5 + d * (1.0 + spread), 0.0).r;
	float g = textureLod(screen_tex, uv, 0.0).g;
	float b = textureLod(screen_tex, 0.5 + d * (1.0 - spread), 0.0).b;
	return vec3(r, g, b);
}

void fragment() {
	vec2 suv = SCREEN_UV;
	// the lens: bend the picture outward from the middle
	vec2 d = suv - 0.5;
	float r2 = dot(d * vec2(1.3, 1.0), d * vec2(1.3, 1.0));
	// (pulled in a touch at the middle so the corners still land inside the picture)
	vec2 uv = 0.5 + d * (1.0 - lens * 0.5 + lens * 0.7 * r2);
	// interference: lines torn sideways
	float row = floor(uv.y * 180.0);
	float tear = (hash(vec2(row, floor(TIME * 24.0))) - 0.5) * 0.05 * glitch * step(0.82, hash(vec2(row * 0.37, floor(TIME * 9.0))));
	uv.x += tear + (hash(vec2(row, floor(TIME * 30.0))) - 0.5) * 0.02 * boot;
	vec3 c = sample_lens(uv, fringe * (0.3 + r2 * 4.0));
	// glow around bright things (a soft, blurred copy)
	vec3 soft = textureLod(screen_tex, uv, 3.5).rgb;
	float px = hash(floor(FRAGCOORD.xy / 2.0) + fract(TIME * 13.7) * 91.0);
	vec3 col;
	if (night_vision > 0.5) {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		float ls = dot(soft, vec3(0.299, 0.587, 0.114));
		l = 1.0 - exp(-l * gain * 3.0);
		l += max(ls - 0.55, 0.0) * 2.5;  // real lights flare in the boosted picture
		l += (px - 0.5) * grain;
		l *= 0.93 + 0.07 * sin(uv.y * 900.0 + TIME * 6.0);
		col = mix(tint_dark.rgb, tint_bright.rgb, clamp(l, 0.0, 1.0));
	} else {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(l), c, 0.72);                       // a little washed out
		col = col * 0.92 + vec3(0.025, 0.028, 0.035);      // lifted, slightly cold blacks
		col += max(soft - 0.55, vec3(0.0)) * 0.35;         // light glow
		col += (px - 0.5) * grain * 0.6;
		col *= 0.95 + 0.05 * sin(uv.y * 900.0 + TIME * 6.0);
	}
	// a bright bar rolling down during interference
	float bar = smoothstep(0.0, 0.04, abs(fract(uv.y - TIME * 0.35) - 0.5) - 0.42);
	col += (1.0 - bar) * 0.25 * glitch;
	// the dark round edge of the lens, black past the bent edge
	float e = length(d * vec2(1.25, 1.0));
	col *= smoothstep(0.86, 0.34, e);
	col *= step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	// coming on: black with static, clearing
	col = mix(col, vec3(px * 0.5), clamp(boot * 1.4, 0.0, 1.0) * step(0.5, boot) + boot * 0.6 * (1.0 - step(0.5, boot)));
	col *= 1.0 - smoothstep(0.75, 1.0, boot);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
