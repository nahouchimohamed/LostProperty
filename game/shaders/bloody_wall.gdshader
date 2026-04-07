shader_type spatial;
// The walls under the shop: old tiles (or plaster), grimy and water-stained, with blood on them:
// runs of it dripping down from about head height, smears and hand-wide wipes at hand height, spatters,
// and pools of it dried black along the bottom. Some stretches are clean, some are soaked. Everything is
// worked out from the world position (triplanar), so long walls never repeat the same way.
// Made in code for this game (no AI); the tile and plaster textures are sourced (see docs/ASSETS.md).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal = false;
// the shape of the long runs: a photographed streak mask (ambientCG Leaking004, CC0)
uniform sampler2D streak_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float normal_depth = 1.2;
uniform vec3 tint : source_color = vec3(0.62, 0.6, 0.52);
uniform float tex_scale = 0.55;
// the floor the walls stand on (world height), and how much blood there is overall (0 to 1)
uniform float floor_y = -3.2;
uniform float amount : hint_range(0.0, 1.0) = 0.7;
// 1 for a floor: dark stains and pools, no drips
uniform float is_floor = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.13 + 7.1) * 0.3 + vnoise(p * 4.7 + 3.3) * 0.15;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	TANGENT = normalize(vec3(0.0, 0.0, -1.0) * abs(NORMAL.x) + vec3(1.0, 0.0, 0.0) * abs(NORMAL.y) + vec3(1.0, 0.0, 0.0) * abs(NORMAL.z));
	BINORMAL = normalize(vec3(0.0, 1.0, 0.0) * abs(NORMAL.x) + vec3(0.0, 0.0, -1.0) * abs(NORMAL.y) + vec3(0.0, 1.0, 0.0) * abs(NORMAL.z));
}

void fragment() {
	vec3 bw = pow(abs(wnrm), vec3(4.0));
	bw /= (bw.x + bw.y + bw.z);
	vec3 p = wpos * tex_scale;
	vec3 tex = texture(albedo_tex, p.zy).rgb * bw.x + texture(albedo_tex, p.xz).rgb * bw.y + texture(albedo_tex, p.xy).rgb * bw.z;
	float rgh = texture(rough_tex, p.zy).r * bw.x + texture(rough_tex, p.xz).r * bw.y + texture(rough_tex, p.xy).r * bw.z;
	vec3 base = tex * tint;
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, p.zy).rgb * bw.x + texture(normal_tex, p.xz).rgb * bw.y + texture(normal_tex, p.xy).rgb * bw.z;
		NORMAL_MAP_DEPTH = normal_depth;
	}

	// along the wall (works for walls facing either way) and up from the floor
	float u = mix(wpos.x, wpos.z, step(abs(wnrm.z), abs(wnrm.x)));
	float h = wpos.y - floor_y;
	// how bad this stretch is: some clean, some soaked
	float zone = smoothstep(0.35, 0.75, fbm(vec2(u * 0.18, wpos.x * 0.07 + wpos.z * 0.05)) + (amount - 0.5) * 0.6);

	// grime: darker low down, water stains running from the top
	float low = smoothstep(0.7, 0.0, h) * (0.6 + 0.4 * fbm(vec2(u * 3.0, h * 2.0)));
	float stain = smoothstep(0.55, 0.85, fbm(vec2(u * 2.2, 0.0)) ) * smoothstep(0.0, 1.4, h) * (0.5 + 0.5 * vnoise(vec2(u * 9.0, h * 0.8)));
	base *= 1.0 - 0.45 * low;
	base = mix(base, base * vec3(0.55, 0.5, 0.38), stain * 0.6);

	// Blood is not paint: it soaks into the concrete and darkens it (the wall shows through), it is only
	// thick and glossy where it is fresh, its edges are darker where it dried, and it is never bright red.
	float soak = 0.0;   // soaked into the wall: darkens and reddens what is there
	float thick = 0.0;  // a layer of it standing on the wall: covers, glossy when fresh
	float fresh = 0.0;
	if (is_floor < 0.5) {
		// long runs from up near the ceiling: the shape of real photographed streaks, one panel at a time
		float pw = 1.7;
		float pi = floor(u / pw);
		float on = step(0.3, hash(vec2(pi, 2.3))) * max(zone, 0.5);
		float top = 2.05 + 0.3 * hash(vec2(pi, 8.1));
		vec2 suv = vec2(fract(u / pw) * 0.8 + 0.1 * hash(vec2(pi, 4.4)), clamp((top - h) / (1.5 + 0.7 * hash(vec2(pi, 6.6))), 0.0, 1.0));
		float run = texture(streak_tex, suv).r * step(h, top) * on;
		run *= smoothstep(0.0, 0.06, suv.y) * (0.55 + 0.45 * fbm(vec2(u * 6.0, h * 1.5)));
		soak = max(soak, clamp(run * 1.5, 0.0, 1.0));
		thick = max(thick, smoothstep(0.4, 0.75, run));
		// a few heavy drips that ran on further, ending in a bead
		float col = floor(u * 3.0);
		float has = step(0.6, hash(vec2(col, 3.1))) * zone;
		float x0 = (col + 0.2 + 0.6 * hash(vec2(col, 7.7))) / 3.0;
		float dtop = 1.2 + 0.7 * hash(vec2(col, 1.9));
		float rlen = 0.4 + 1.1 * hash(vec2(col, 5.3));
		float wav = 0.006 * (vnoise(vec2(h * 9.0, col)) - 0.5);
		float wid = mix(0.016, 0.004, clamp((dtop - h) / rlen, 0.0, 1.0));
		float drip = (1.0 - smoothstep(wid * 0.6, wid * 1.6, abs(u - x0 + wav))) * step(h, dtop) * step(dtop - rlen, h) * has;
		float bead = (1.0 - smoothstep(0.006, 0.012, length(vec2(u - x0 + wav, (h - (dtop - rlen) - 0.008) * 0.75)))) * has;
		thick = max(thick, max(drip, bead));
		fresh = max(fresh, max(drip, bead));
		// hands dragged along the wall at hand height: four fingers' worth of streaks fading off sideways
		float hz = step(0.55, hash(vec2(floor(u / 2.3), 9.9))) * zone;
		float hx = fract(u / 2.3);
		float band = smoothstep(1.05, 1.15, h) * smoothstep(1.42, 1.32, h);
		float fingers = smoothstep(0.35, 0.75, sin((h - 1.1) * 95.0) * 0.5 + 0.5);
		float fade = smoothstep(0.85, 0.25, hx) * smoothstep(0.08, 0.16, hx);
		float drag = band * hz * fade * mix(fingers, 1.0, smoothstep(0.25, 0.12, hx)) * (0.5 + 0.5 * vnoise(vec2(u * 30.0, h * 4.0)));
		soak = max(soak, drag);
		thick = max(thick, drag * smoothstep(0.35, 0.15, hx) * 0.9);
		// spatter thrown from somewhere close: drops that thin out away from the middle, a few long ones
		vec2 sc = vec2(floor(u / 1.9) * 1.9 + 0.95, 1.25 + 0.4 * hash(vec2(floor(u / 1.9), 1.1)));
		float sr = length(vec2(u, h) - sc);
		float sz = step(0.45, hash(vec2(floor(u / 1.9), 5.5))) * zone;
		float drops = step(0.9 - 0.25 * smoothstep(0.9, 0.0, sr), vnoise(vec2(u, h) * 85.0)) * smoothstep(0.9, 0.1, sr) * sz;
		thick = max(thick, drops);
		soak = max(soak, smoothstep(0.5, 0.0, sr) * sz * 0.6 * fbm(vec2(u, h) * 9.0));
		// old stains soaked into the foot of the wall, and the water stains everywhere pick up a brown-red
		soak = max(soak, smoothstep(0.35, 0.0, h) * smoothstep(0.45, 0.7, fbm(vec2(u * 2.5, 1.0))) * zone);
		soak = max(soak, stain * 0.35 * zone);
	} else {
		// the floor: old stains soaked in, a few pools, a body-wide drag mark through one
		float st = fbm(wpos.xz * 0.9);
		base *= 1.0 - 0.3 * smoothstep(0.45, 0.8, st);
		float pool = smoothstep(0.64, 0.72, fbm(wpos.xz * 1.5 + 11.0)) * zone;
		float dragf = smoothstep(0.58, 0.68, fbm(vec2(wpos.x * 0.5, wpos.z * 5.0))) * smoothstep(0.45, 0.6, fbm(wpos.xz * 0.5 + 3.0)) * zone;
		soak = max(max(pool, dragf * 0.8), smoothstep(0.55, 0.8, st) * zone * 0.5);
		thick = smoothstep(0.7, 0.95, pool);
		fresh = thick;
	}
	soak = clamp(soak, 0.0, 1.0);
	thick = clamp(thick, 0.0, 1.0);
	// soaked: the wall itself darkened towards a deep brown-red, its texture still there
	vec3 soaked = base * mix(vec3(1.0), vec3(0.3, 0.035, 0.025), soak);
	// the dried rim of every patch is darker than its middle
	float rim = smoothstep(0.15, 0.35, soak) * (1.0 - smoothstep(0.45, 0.8, soak));
	soaked *= 1.0 - 0.35 * rim;
	// standing blood: almost black where it dried, deep red only where it is still wet
	vec3 layer = mix(vec3(0.05, 0.012, 0.01), vec3(0.15, 0.008, 0.008), fresh) * (0.8 + 0.4 * vnoise(vec2(u * 40.0, wpos.y * 40.0)));
	ALBEDO = mix(soaked, layer, thick * 0.92);
	ROUGHNESS = mix(mix(rgh, rgh * 0.9, soak), mix(0.55, 0.12, fresh), thick);
	SPECULAR = mix(0.3, 0.55, thick * fresh);
}
