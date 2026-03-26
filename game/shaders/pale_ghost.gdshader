shader_type spatial;
// The pale customer: her own texture drained to a bloodless grey, and soaked in blood. Blood runs
// from the crown of her head down her face and chest in drips of different lengths, her hands are
// red to the wrist, and her legs are spattered. Wet blood is dark and glossy. Made in code for this
// game (no AI). Heights are in metres above the shop floor (she only ever stands on it).

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(0.80, 0.84, 0.86);
uniform float pallor : hint_range(0.0, 1.0) = 0.85;
uniform float height = 1.63;

varying vec3 wpos;
varying vec3 opos;  // position around her own middle

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	opos = wpos - NODE_POSITION_WORLD;
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 skin = mix(c, vec3(smoothstep(0.04, 0.9, l)), pallor) * tint;

	float h = wpos.y / height;              // 0 at her feet, 1 at the crown
	float r = length(opos.xz);              // distance from her middle
	float ang = atan(opos.z, opos.x);       // around her body
	// drips: narrow columns around the body, each with its own length
	// drips start at her hairline (a wound under the hair) and run down to different lengths;
	// only some columns bleed, and each is thin
	float col = floor(ang * 10.0);
	float bleeds = step(0.35, hash(vec2(col, 11.0)));
	float len = 0.06 + 0.3 * hash(vec2(col, 3.0)) * hash(vec2(col, 7.0));
	float wob = vnoise(vec2(ang * 30.0, wpos.y * 3.0));
	float in_col = smoothstep(0.5, 0.6, wob) * smoothstep(0.2, 0.5, vnoise(vec2(ang * 50.0, wpos.y * 30.0)));
	float drip = bleeds * in_col * step(0.92 - len, h) * (1.0 - step(0.93, h));
	// matted, dried blood in the hair: dark, not red paint
	float crown = 0.6 * smoothstep(0.55, 0.75, vnoise(vec2(ang * 7.0, wpos.y * 9.0))) * step(0.9, h);
	// hands and forearms: well away from her middle, at hip height
	float hands = smoothstep(0.17, 0.21, r) * smoothstep(0.33, 0.4, h) * (1.0 - smoothstep(0.55, 0.6, h));
	// spatter on the legs and hem
	float spots = 0.8 * step(0.88, vnoise(wpos.xz * 30.0 + wpos.y * 18.0)) * (1.0 - smoothstep(0.3, 0.45, h));
	// soaked patches down the front of her clothes, where it ran and spread
	float fine = vnoise(wpos.xy * 40.0 + wpos.z * 17.0);
	float soak = 0.9 * smoothstep(0.7, 0.8, vnoise(vec2(ang * 4.0, wpos.y * 5.0)) + 0.2 * (fine - 0.5)) * step(0.45, h) * (1.0 - step(0.86, h));
	// a smear across the face and throat
	float smear = smoothstep(0.5, 0.62, vnoise(vec2(ang * 5.0 + 2.0, wpos.y * 12.0))) * step(0.82, h) * (1.0 - step(0.9, h));
	float blood = clamp(max(max(max(drip, crown), max(hands, spots)), max(soak, smear)), 0.0, 1.0);

	// fresh blood darker where it pools, a little brighter at the edges
	vec3 red = mix(vec3(0.13, 0.0, 0.005), vec3(0.32, 0.015, 0.02), vnoise(wpos.xy * 25.0));
	red = mix(red, vec3(0.09, 0.02, 0.015), soak * 0.6);  // soaked cloth goes dark, almost brown
	ALBEDO = mix(skin, red, blood);
	ROUGHNESS = mix(0.6, 0.35, blood);
	SPECULAR = mix(0.4, 0.55, blood);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.35, 0.42, 0.5) * edge * 0.35 * (1.0 - blood);
}
