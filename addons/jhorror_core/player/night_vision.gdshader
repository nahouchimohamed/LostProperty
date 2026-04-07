shader_type canvas_item;
// The camcorder's view: the picture boosted and turned green (night vision), grainy, with faint scan
// lines and a dark round edge. With the battery dead it is a dim, noisy grey picture instead.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float gain = 2.1;          // how much the dark is lifted
uniform float grain = 0.17;
uniform float night_vision = 1.0;  // 1 = green night vision, 0 = plain (battery dead)
uniform float glitch = 0.0;        // 0..1: rolling bars and torn lines (interference)
uniform vec4 tint_dark : source_color = vec4(0.01, 0.06, 0.02, 1.0);
uniform vec4 tint_bright : source_color = vec4(0.62, 1.0, 0.58, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// interference: lines torn sideways, a bright bar rolling down
	float row = floor(uv.y * 180.0);
	float tear = (hash(vec2(row, floor(TIME * 24.0))) - 0.5) * 0.05 * glitch * step(0.82, hash(vec2(row * 0.37, floor(TIME * 9.0))));
	uv.x += tear;
	vec3 c = textureLod(screen_tex, uv, 0.0).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float px = hash(floor(FRAGCOORD.xy / 2.0) + fract(TIME * 13.7) * 91.0);
	if (night_vision > 0.5) {
		l = 1.0 - exp(-l * gain * 3.0);
	} else {
		l = l * 0.75;
	}
	l += (px - 0.5) * grain * (night_vision > 0.5 ? 1.0 : 1.8);
	l *= 0.93 + 0.07 * sin(uv.y * 900.0 + TIME * 6.0);
	float bar = smoothstep(0.0, 0.04, abs(fract(uv.y - TIME * 0.35) - 0.5) - 0.42);
	l += (1.0 - bar) * 0.25 * glitch;
	float d = length((SCREEN_UV - 0.5) * vec2(1.25, 1.0));
	l *= smoothstep(0.86, 0.32, d);
	l = clamp(l, 0.0, 1.0);
	vec3 col = night_vision > 0.5 ? mix(tint_dark.rgb, tint_bright.rgb, l) : vec3(l) * vec3(0.95, 0.97, 1.0);
	COLOR = vec4(col, 1.0);
}
