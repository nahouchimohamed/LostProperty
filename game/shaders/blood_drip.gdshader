// Blood running down a wall from writing above it: put it on a QuadMesh just below (or over) the written
// words. Thin drips start at random columns along the top edge, crawl down at their own speed, slow, and
// stop at their own length, each ending in a small bead. `start_time` (seconds, set by the level when the
// writing appears) makes them start then; leave it 0 for drips that are already run.
// Optional `mask_tex`: a texture whose alpha says where along the top the drips may start (the letters).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 blood : source_color = vec4(0.36, 0.02, 0.02, 0.92);
uniform float columns = 60.0;      // possible drip places across the quad
uniform float density : hint_range(0.0, 1.0) = 0.45;  // share of places that drip
uniform float min_len : hint_range(0.0, 1.0) = 0.15;  // shortest drip, as a share of the quad height
uniform float max_len : hint_range(0.0, 1.0) = 0.95;
uniform float width : hint_range(0.05, 1.0) = 0.35;   // drip width inside its column
uniform float speed = 0.08;        // quad heights per second, at the start
uniform float start_time = 0.0;    // -1: fully run at once
uniform float seed = 1.0;
uniform sampler2D mask_tex : hint_default_white, filter_linear;
uniform bool use_mask = false;
uniform float band_strength : hint_range(0.0, 1.0) = 1.0;  // the wet band along the top edge (0: none)
uniform float band_width : hint_range(0.0, 0.3) = 0.04;

float h1(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }

void fragment() {
	float x = UV.x * columns;
	float col = floor(x);
	float fx = fract(x) - 0.5;
	float on = step(h1(col), density);
	if (use_mask) {
		on *= step(0.3, texture(mask_tex, vec2((col + 0.5) / columns, 0.02)).a);
	}
	float len = mix(min_len, max_len, h1(col + 17.0));
	float spd = speed * mix(0.5, 1.5, h1(col + 31.0));
	float t = start_time < 0.0 ? 1e4 : max(TIME - start_time - h1(col + 5.0) * 2.0, 0.0);
	// fast at first, slowing as it runs out
	float run = len * (1.0 - exp(-t * spd / max(len, 0.01) * 2.0));
	float y = UV.y;  // 0 at the top
	float w = width * 0.5 * mix(0.6, 1.0, h1(col + 9.0)) * (1.0 - 0.45 * y / max(run, 0.001));
	float body = step(abs(fx), w) * step(y, run);
	// the bead at the end of the drip
	float bead = step(length(vec2(fx * 1.0, (y - run) * columns * 0.25)), width * 0.55);
	// a ragged wet band along the top edge, where the words were written
	float band = step(y, band_width + 0.03 * h1(col + 3.0)) * step(h1(col + 61.0), band_strength);
	if (use_mask) {
		band *= step(0.3, texture(mask_tex, vec2((col + 0.5) / columns, 0.02)).a);
	}
	float a = max(max(body, bead) * on, band * step(0.15, h1(col + 41.0)));
	if (a < 0.5) {
		discard;
	}
	ALBEDO = blood.rgb * mix(0.75, 1.1, h1(col + 51.0)) * (1.0 - 0.35 * y);
	ALPHA = blood.a;
}
