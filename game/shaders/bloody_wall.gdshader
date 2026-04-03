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

	vec3 fresh = vec3(0.32, 0.015, 0.02);
	vec3 old = vec3(0.12, 0.02, 0.015);
	float blood = 0.0;
	float wet = 0.0;
	if (is_floor < 0.5) {
		// drips: thin runs from a start height down to where they gave out
		float col = floor(u * 4.0);
		float has = step(0.55, hash(vec2(col, 3.1))) * zone;
		float x0 = (col + 0.2 + 0.6 * hash(vec2(col, 7.7))) / 4.0;
		float top = 1.1 + 0.8 * hash(vec2(col, 1.9));
		float rlen = 0.3 + 1.2 * hash(vec2(col, 5.3));
		float wav = 0.004 * (vnoise(vec2(h * 14.0, col)) - 0.5);
		float wid = mix(0.022, 0.004, clamp((top - h) / rlen, 0.0, 1.0));
		float drip = (1.0 - smoothstep(wid, wid * 1.8, abs(u - x0 + wav))) * step(h, top) * step(top - rlen, h) * has;
		// a bead at the end of each run
		float bead = (1.0 - smoothstep(0.008, 0.013, length(vec2(u - x0 + wav, (h - (top - rlen)) * 0.8)))) * has;
		// smears and wipes at hand height: dragged sideways
		float sm = fbm(vec2(u * 1.6, h * 5.5)) * smoothstep(0.65, 1.0, h) * smoothstep(1.75, 1.35, h);
		float smear = smoothstep(0.62, 0.7, sm) * zone;
		float streak = smear * (0.55 + 0.45 * vnoise(vec2(u * 2.0, h * 60.0)));
		// a spatter: fine drops thrown around the smears
		float sp = step(0.86, vnoise(vec2(u * 70.0, h * 70.0))) * smoothstep(0.5, 0.62, sm) * zone;
		blood = max(max(drip, bead), max(streak, sp));
		// dried black along the foot of the wall
		blood = max(blood, smoothstep(0.12, 0.0, h) * smoothstep(0.5, 0.7, fbm(vec2(u * 2.5, 1.0))) * zone);
		wet = max(drip, bead);
	} else {
		// on the floor: old dark stains, and here and there a pool with a drag mark through it
		float st = fbm(wpos.xz * 0.9);
		float pool = smoothstep(0.66, 0.7, fbm(wpos.xz * 1.7 + 11.0)) * zone;
		float drag = smoothstep(0.6, 0.66, fbm(vec2(wpos.x * 0.6, wpos.z * 6.0))) * smoothstep(0.45, 0.6, fbm(wpos.xz * 0.5 + 3.0)) * zone;
		base *= 1.0 - 0.35 * smoothstep(0.45, 0.8, st);
		blood = max(pool, drag * 0.8);
		wet = pool;
	}
	vec3 red = mix(old, fresh, wet * 0.7 + 0.15);
	ALBEDO = mix(base, red, clamp(blood, 0.0, 1.0));
	ROUGHNESS = mix(rgh, 0.25, clamp(blood * (0.4 + 0.6 * wet), 0.0, 1.0));
	SPECULAR = 0.3;
}
