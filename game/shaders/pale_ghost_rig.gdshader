shader_type spatial;
// The pale woman, animated (the user's Mixamo re-rig of the secretary): an ordinary woman, a shade too
// pale, until you look at her face: her eyes are gone, two dark sockets with blood run down her cheeks.
// Red on her fingertips, dirt and rips in her clothes. Made in code for this game (no AI).
// Unlike pale_ghost.gdshader (the posed figure), the face is placed around her head bone, whose
// world-to-head transform game/scripts/lp_pale_face.gd sets every frame, so it follows every clip and
// every turn of her head. The dirt and rips sit on the texture (UV), so they stay on the cloth as she moves.

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(0.93, 0.93, 0.95);
uniform float pallor : hint_range(0.0, 1.0) = 0.35;
// her height in metres (for the bands: hem, fingertips); she stands on the floor at y = floor_y
uniform float height = 1.63;
uniform float floor_y = 0.0;
// world -> head bone (metres, the head's own axes: +X her left, +Y up, +Z the way her face points)
uniform mat4 head_inv = mat4(1.0);
// her eyes in the head's axes: height above the head bone, how far forward, distance of each from the middle
uniform float eye_y = 0.087;
uniform float eye_z = 0.06;
uniform float eye_dx = 0.035;
uniform float eye_cx = -0.0006;
uniform vec2 socket_size = vec2(0.016, 0.0095);

varying vec3 wpos;
varying vec3 hpos;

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
	hpos = (head_inv * vec4(wpos, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 skin = mix(c, vec3(l), pallor) * tint;

	float h = (wpos.y - floor_y) / height;
	float r = length(wpos.xz - NODE_POSITION_WORLD.xz);
	// the face: only the front of the head, near the eyes
	float front = step(eye_z, hpos.z) * step(length(hpos - vec3(0.0, eye_y, 0.0)), 0.16);
	float ex = abs(hpos.x - eye_cx) - eye_dx;     // across, from the nearer eye
	float ey = hpos.y - eye_y;                     // up, from the eyes
	float e = length(vec2(ex / socket_size.x, ey / socket_size.y));
	float socket = (1.0 - smoothstep(0.75, 1.0, e)) * front;
	float rim = (1.0 - smoothstep(1.0, 1.6, e)) * front;
	// a line of blood from each socket down the cheek, wavering, longer on one side
	float wav = 0.006 * (vnoise(vec2(hpos.y * 30.0, sign(hpos.x - eye_cx))) - 0.5);
	float run = mix(0.05, 0.09, step(eye_cx, hpos.x));
	float w = mix(0.0018, 0.0032, clamp(-ey / run, 0.0, 1.0));
	float trickle = (1.0 - smoothstep(w, w * 1.6, abs(ex + wav))) * front * step(-run, ey) * step(ey, 0.0);
	// fingertips: the very ends of her hanging hands
	float fingers = smoothstep(0.17, 0.2, r) * step(0.36, h) * (1.0 - step(0.4, h)) * 0.85;
	// a few drops on the hem
	float drops = step(0.93, vnoise(UV * 160.0)) * step(0.36, h) * (1.0 - step(0.5, h));
	float blood = clamp(max(max(trickle, rim), max(fingers, drops)), 0.0, 1.0);

	// clothes and legs: filthy and torn, as if she had been lying somewhere a long time
	float body = step(0.08, h) * (1.0 - step(0.83, h));
	float big = vnoise(UV * 22.0);
	float fine = vnoise(UV * 190.0);
	float grime = body * smoothstep(0.35, 0.75, big * 0.7 + fine * 0.3);
	float mud = smoothstep(0.32, 0.1, h) * step(0.06, h) * smoothstep(0.3, 0.6, fine + big * 0.4);
	// rips: ragged holes in the cloth with frayed lighter edges and a scratched wound under some
	float rn = vnoise(UV * vec2(44.0, 30.0)) * 0.8 + fine * 0.2;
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

	// sunken, bruised hollows round the sockets (on the posed figure the tilted head shadowed them)
	float hollow = (1.0 - smoothstep(1.3, 2.7, e)) * front;
	base *= mix(1.0, 0.5, hollow);
	vec3 red = vec3(0.24, 0.01, 0.015);
	ALBEDO = mix(mix(base, red, blood), vec3(0.015, 0.004, 0.004), socket);
	ROUGHNESS = mix(mix(0.65, 0.9, max(grime, mud)), 0.3, blood);
	SPECULAR = 0.5;
}
