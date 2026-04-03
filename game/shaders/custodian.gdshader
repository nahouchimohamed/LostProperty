shader_type spatial;
// The Custodian: something that was a man once. Dead grey skin, two black holes where the eyes were with
// blood run down from them, a mouth hanging open far too wide, black and wet, blood down the chin and the
// front of its shirt; its clothes rotten black, stiff with old stains; long fingers dark with blood.
// Made in code for this game (no AI). Positions are metres in its own space (feet at 0, +forward along
// fwd_axis); the face settings are fitted to the scientist_psx model in the Custodian's pose.

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform float height = 2.3;
uniform vec3 fwd_axis = vec3(0.0, -1.0, 0.0);
// the face: its middle (across, up), how far its head is rolled over (radians), the eyes either side
uniform vec2 face_c = vec2(0.0, 2.0);
uniform float face_roll = 0.0;
uniform float eye_dx = 0.05;
uniform float eye_up = 0.04;
uniform vec2 socket_size = vec2(0.026, 0.02);
// the mouth, below the eyes: a tall gaping hole
uniform float mouth_down = 0.07;
uniform vec2 mouth_size = vec2(0.03, 0.06);

varying vec3 wpos;
varying vec3 lpos;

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
	mat3 b = mat3(MODEL_MATRIX);
	mat3 rot = mat3(normalize(b[0]), normalize(b[1]), normalize(b[2]));
	lpos = transpose(rot) * (wpos - NODE_POSITION_WORLD);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float y = wpos.y - NODE_POSITION_WORLD.y;
	float h = y / height;
	vec2 fl = vec2(lpos.x, dot(lpos, fwd_axis));  // (across, forward)
	float front = smoothstep(-0.01, 0.02, fl.y);
	// face space: rolled with the head
	vec2 q = vec2(fl.x, y) - face_c;
	float cr = cos(-face_roll);
	float sr = sin(-face_roll);
	q = vec2(q.x * cr - q.y * sr, q.x * sr + q.y * cr);

	// skin and cloth: tell them apart by how bright the original texture is (the shirt is light, skin mid)
	vec3 dead = vec3(0.055, 0.057, 0.05) * (0.6 + 0.5 * l) * (0.8 + 0.4 * vnoise(wpos.xy * 18.0 + wpos.z * 13.0));
	float big = vnoise(wpos.xy * 6.0 + wpos.z * 4.0);
	float fine = vnoise(wpos.xy * 50.0 + wpos.z * 37.0);
	vec3 rot_cloth = mix(vec3(0.018, 0.016, 0.014), vec3(0.04, 0.033, 0.026), big) * (0.7 + 0.5 * fine);
	float body = step(0.06, h) * (1.0 - step(0.85, h));
	vec3 base = mix(dead, rot_cloth, body);
	base *= 1.0 - 0.5 * smoothstep(0.2, 0.0, h);  // feet in the dark

	// eyes: holes, with a raw red rim and runs of blood down the cheeks
	vec2 qe = vec2(abs(q.x) - eye_dx, q.y - eye_up);
	float e = length(qe / socket_size);
	float socket = (1.0 - smoothstep(0.8, 1.0, e)) * front;
	float rim = (1.0 - smoothstep(1.0, 1.7, e)) * front;
	float wav = 0.006 * (vnoise(vec2(q.y * 25.0, sign(q.x))) - 0.5);
	float run = mix(0.07, 0.13, step(0.0, q.x));
	float tw = mix(0.003, 0.006, clamp(-(q.y - eye_up) / run, 0.0, 1.0));
	float tears = (1.0 - smoothstep(tw, tw * 1.6, abs(qe.x + wav))) * front * step(-run, q.y - eye_up) * step(q.y - eye_up, 0.0);
	// the mouth: a long black hole, its lips raw, blood pouring from it down the chin and the chest
	vec2 qm = vec2(q.x, q.y + mouth_down);
	float m = length(qm / mouth_size);
	float mouth = (1.0 - smoothstep(0.8, 1.0, m)) * front;
	float lips = (1.0 - smoothstep(1.0, 1.5, m)) * front;
	float pour_w = 0.012 + 0.03 * clamp(-qm.y / 0.6, 0.0, 1.0) * vnoise(vec2(qm.y * 6.0, 1.7));
	float px = fl.x - face_c.x + 0.025 * (vnoise(vec2(qm.y * 9.0, 4.0)) - 0.5);
	float pour = (1.0 - smoothstep(pour_w, pour_w * 1.7, abs(px))) * front
		* step(y, face_c.y - mouth_down) * smoothstep(face_c.y - mouth_down - 0.8, face_c.y - mouth_down - 0.4, y);
	// hands: long fingers dark with it
	float r = length(lpos.xz);
	float hands = 0.0;
	float spat = step(0.9, vnoise(wpos.xz * 40.0 + wpos.y * 30.0)) * body;
	float blood = clamp(max(max(tears, rim), max(max(lips, pour), max(hands * 0.9, spat))), 0.0, 1.0);

	vec3 red = mix(vec3(0.09, 0.004, 0.004), vec3(0.16, 0.008, 0.01), fine);
	vec3 col = mix(base, red, blood);
	col = mix(col, vec3(0.005, 0.0, 0.0), max(socket, mouth));
	ALBEDO = col;
	ROUGHNESS = mix(0.97, 0.45, blood);
	SPECULAR = mix(0.08, 0.3, blood);
}
