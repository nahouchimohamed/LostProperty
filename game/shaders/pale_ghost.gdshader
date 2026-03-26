shader_type spatial;
// The pale customer: an ordinary woman, a shade too pale, with one thin line of blood running from
// under her hair down the side of her face, red on her fingertips and a few dark drops on her hem.
// Nothing a clerk can quite name. Made in code for this game (no AI). Heights in metres above the
// shop floor (she only ever stands on it).

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(0.93, 0.93, 0.95);
uniform float pallor : hint_range(0.0, 1.0) = 0.35;
uniform float height = 1.63;
// where the trickle runs across her face: metres from the middle of her face (+ = her left)
uniform float trickle_side = 0.03;

varying vec3 wpos;
varying vec3 lpos;  // around her own middle, in her own axes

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
	// her own axes in metres (+Z is the way she faces)
	mat3 b = mat3(MODEL_MATRIX);
	mat3 rot = mat3(normalize(b[0]), normalize(b[1]), normalize(b[2]));
	lpos = transpose(rot) * (wpos - NODE_POSITION_WORLD);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 skin = mix(c, vec3(l), pallor) * tint;

	float h = wpos.y / height;
	float r = length(wpos.xz - NODE_POSITION_WORLD.xz);
	// one thin line, wavering, from the hairline down past the jaw, on the front of her face
	float wav = 0.014 * (vnoise(vec2(wpos.y * 22.0, 1.0)) - 0.5);
	float x = lpos.x - trickle_side + wav;
	float w = mix(0.003, 0.006, smoothstep(0.95, 0.85, h));  // thicker as it runs down
	float trickle = (1.0 - smoothstep(w, w * 1.6, abs(x))) * step(0.0, lpos.z) * step(0.84, h) * (1.0 - step(0.94, h));
	// fingertips: the very ends of her hanging hands
	float fingers = smoothstep(0.17, 0.2, r) * step(0.36, h) * (1.0 - step(0.4, h)) * 0.85;
	// a few drops on the hem
	float drops = step(0.93, vnoise(wpos.xz * 45.0 + wpos.y * 25.0)) * step(0.36, h) * (1.0 - step(0.5, h));
	float blood = clamp(max(trickle, max(fingers, drops)), 0.0, 1.0);

	vec3 red = vec3(0.24, 0.01, 0.015);
	ALBEDO = mix(skin, red, blood);
	ROUGHNESS = mix(0.65, 0.3, blood);
	SPECULAR = 0.5;
}
