shader_type canvas_item;
// Old video camera look: grain, colour loss, ordered dithering, vignette, tint, optional VHS
// smear. Applied to the 3D picture only (UI is drawn on a higher CanvasLayer and stays sharp).
// Low internal resolution comes from Viewport.scaling_3d_scale, set by retro_filter.gd.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float brightness = 1.0;
uniform float contrast = 1.0;
uniform float saturation = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float grain = 0.0;
uniform float dither_levels = 0.0;   // 0 = off, else colour steps per channel (e.g. 32)
uniform float vignette = 0.0;
uniform float chroma_shift = 0.0;    // pixels
uniform float vhs_wobble = 0.0;
uniform float scanlines = 0.0;
uniform float black_lift = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0 - 0.5;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	if (vhs_wobble > 0.0) {
		float line = floor(uv.y / px.y);
		uv.x += (hash(vec2(line * 0.01, floor(TIME * 24.0))) - 0.5) * px.x * vhs_wobble;
		uv.x += sin(uv.y * 40.0 + TIME * 3.0) * px.x * vhs_wobble * 0.3;
	}
	vec3 c;
	if (chroma_shift > 0.0) {
		c.r = texture(screen_tex, uv + vec2(px.x * chroma_shift, 0.0)).r;
		c.g = texture(screen_tex, uv).g;
		c.b = texture(screen_tex, uv - vec2(px.x * chroma_shift, 0.0)).b;
	} else {
		c = texture(screen_tex, uv).rgb;
	}
	c = c * brightness;
	c = (c - 0.5) * contrast + 0.5;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c *= tint;
	c = c * (1.0 - black_lift) + black_lift;
	if (grain > 0.0) {
		float n = hash(FRAGCOORD.xy + fract(TIME * 7.13) * 100.0) - 0.5;
		c += n * grain * (0.6 + 0.4 * (1.0 - l));
	}
	if (scanlines > 0.0) {
		c *= 1.0 - scanlines * 0.5 * (1.0 + sin(FRAGCOORD.y * 3.14159));
	}
	if (vignette > 0.0) {
		vec2 d = SCREEN_UV - 0.5;
		c *= 1.0 - vignette * smoothstep(0.25, 0.75, length(d * vec2(1.1, 1.0)));
	}
	if (dither_levels > 0.0) {
		c += bayer4(FRAGCOORD.xy) / dither_levels;
		c = floor(c * dither_levels + 0.5) / dither_levels;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
