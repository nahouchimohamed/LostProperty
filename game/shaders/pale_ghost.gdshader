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
// 1 while her head is turned round on her shoulders (she is walking away, still looking at you)
uniform float head_back = 0.0;
// the way her face points, in the mesh's own axes (the model is stored lying down: its forward is not +Z)
uniform vec3 fwd_axis = vec3(0.0, -1.0, 0.0);
// where her eyes are then (the head sits differently when turned)
uniform float back_eye_y = 1.537;
uniform float back_eye_cx = 0.0;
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
	// her face's own axes: turned round with her head when head_back is set
	vec2 fl = vec2(lpos.x, dot(lpos, fwd_axis));  // (across, forward)
	vec2 fxz = mix(fl, -fl, step(0.5, head_back) * step(0.78, h));
	float front = step(0.0, fxz.y);
	float hb = step(0.5, head_back);
	float cx = mix(eye_cx, back_eye_cx, hb);
	float eyy = mix(eye_y, back_eye_y, hb);
	float ex = abs(fxz.x - cx) - eye_dx;          // across, from the nearer eye
	float ey = wpos.y - eyy;                // up, from the eyes
	float e = length(vec2(ex / socket_size.x, ey / socket_size.y));
	float socket = (1.0 - smoothstep(0.75, 1.0, e)) * front;
	float rim = (1.0 - smoothstep(1.0, 1.6, e)) * front;
	// a line of blood from each socket down the cheek, wavering, longer on one side
	float wav = 0.006 * (vnoise(vec2(wpos.y * 30.0, sign(fxz.x - cx))) - 0.5);
	float run = mix(0.05, 0.09, step(cx, fxz.x));
	float w = mix(0.0018, 0.0032, clamp(-ey / run, 0.0, 1.0));
	float trickle = (1.0 - smoothstep(w, w * 1.6, abs(ex + wav))) * front * step(-run, ey) * step(ey, 0.0);
	// fingertips: the very ends of her hanging hands
	float fingers = smoothstep(0.17, 0.2, r) * step(0.36, h) * (1.0 - step(0.4, h)) * 0.85;
	// a few drops on the hem
	float drops = step(0.93, vnoise(wpos.xz * 45.0 + wpos.y * 25.0)) * step(0.36, h) * (1.0 - step(0.5, h));
	float blood = clamp(max(max(trickle, rim), max(fingers, drops)), 0.0, 1.0);

	// clothes and legs: filthy and torn, as if she had been lying somewhere a long time
	float body = step(0.08, h) * (1.0 - step(0.83, h));
	float big = vnoise(wpos.xy * 7.0 + wpos.z * 5.0);
	float fine = vnoise(wpos.xy * 60.0 + wpos.z * 41.0);
	float grime = body * smoothstep(0.35, 0.75, big * 0.7 + fine * 0.3);
	float mud = smoothstep(0.32, 0.1, h) * step(0.06, h) * smoothstep(0.3, 0.6, fine + big * 0.4);
	// rips: ragged holes in the cloth with frayed lighter edges and a scratched wound under some
	float rn = vnoise(vec2(wpos.x * 14.0 + wpos.z * 11.0, wpos.y * 9.0)) * 0.8 + fine * 0.2;
	float rip_zone = step(0.38, h) * (1.0 - step(0.8, h));
	float hole = rip_zone * smoothstep(0.76, 0.8, rn);
	float fray = rip_zone * smoothstep(0.7, 0.75, rn) * (1.0 - hole);
	vec3 cloth = skin;
	cloth = mix(cloth, cloth * vec3(0.55, 0.48, 0.4), grime * 0.8);          // ground-in dirt
	cloth = mix(cloth, vec3(0.16, 0.12, 0.08), mud * 0.85);                  // dried mud low down
	cloth = mix(cloth, cloth * 1.35 + vec3(0.05), fray * 0.7);               // torn threads
	vec3 under = mix(vec3(0.62, 0.55, 0.52), vec3(0.3, 0.03, 0.03), smoothstep(0.85, 0.9, rn));  // skin, scratched
	cloth = mix(cloth, under * 0.8, hole);
	vec3 base = mix(skin, cloth, body);

	vec3 red = vec3(0.24, 0.01, 0.015);
	ALBEDO = mix(mix(base, red, blood), vec3(0.015, 0.004, 0.004), socket);
	ROUGHNESS = mix(mix(0.65, 0.9, max(grime, mud)), 0.3, blood);
	SPECULAR = 0.5;
}
