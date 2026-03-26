shader_type spatial;
// The pale customer: an ordinary woman, a shade too pale, until you look at her face: her eyes are
// gone, two dark sockets with blood run down her cheeks. Red on her fingertips, a few dark drops on
// her hem. Made in code for this game (no AI). Heights in metres above the shop floor (she only ever
// stands on it). The eye settings are fitted to the secretary_psx face in the pale pose.

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(0.93, 0.93, 0.95);
uniform float pallor : hint_range(0.0, 1.0) = 0.35;
uniform float height = 1.63;
// her eyes, gone: empty sockets, blood run down from each like tears.
// Eye height above the floor and distance of each eye from the middle of her face, in metres.
uniform float eye_y = 1.488;
uniform float eye_dx = 0.036;
// the middle of her face sits a little to one side of her body (her head is tilted)
uniform float eye_cx = -0.024;
uniform vec2 socket_size = vec2(0.016, 0.0095);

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
	float front = step(0.0, lpos.z);
	float ex = abs(lpos.x - eye_cx) - eye_dx;          // across, from the nearer eye
	float ey = wpos.y - eye_y;                // up, from the eyes
	float e = length(vec2(ex / socket_size.x, ey / socket_size.y));
	float socket = (1.0 - smoothstep(0.75, 1.0, e)) * front;
	float rim = (1.0 - smoothstep(1.0, 1.6, e)) * front;
	// a line of blood from each socket down the cheek, wavering, longer on one side
	float wav = 0.006 * (vnoise(vec2(wpos.y * 30.0, sign(lpos.x - eye_cx))) - 0.5);
	float run = mix(0.05, 0.09, step(eye_cx, lpos.x));
	float w = mix(0.0018, 0.0032, clamp(-ey / run, 0.0, 1.0));
	float trickle = (1.0 - smoothstep(w, w * 1.6, abs(ex + wav))) * front * step(-run, ey) * step(ey, 0.0);
	// fingertips: the very ends of her hanging hands
	float fingers = smoothstep(0.17, 0.2, r) * step(0.36, h) * (1.0 - step(0.4, h)) * 0.85;
	// a few drops on the hem
	float drops = step(0.93, vnoise(wpos.xz * 45.0 + wpos.y * 25.0)) * step(0.36, h) * (1.0 - step(0.5, h));
	float blood = clamp(max(max(trickle, rim), max(fingers, drops)), 0.0, 1.0);

	vec3 red = vec3(0.24, 0.01, 0.015);
	ALBEDO = mix(mix(skin, red, blood), vec3(0.015, 0.004, 0.004), socket);
	ROUGHNESS = mix(0.65, 0.3, blood);
	SPECULAR = 0.5;
}
