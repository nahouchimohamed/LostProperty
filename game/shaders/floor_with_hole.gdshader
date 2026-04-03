shader_type spatial;
render_mode cull_disabled;
// A floor that stops at a hole: the same look as a plain world-triplanar material (albedo, roughness and
// normal textures, or just a colour), but nothing is drawn inside the rectangle `hole` (world x0, z0, x1, z1).
// Used where the street's road and the shop's walkway run flat over the stairwell under the Lost Property room.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D texture_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_textures = false;
uniform float roughness = 0.8;
uniform float normal_scale = 1.0;
uniform vec3 uv1_scale = vec3(1.0);
uniform vec4 hole = vec4(0.0);

varying vec3 tri_pos;
varying vec3 tri_w;
varying vec3 wpos;

vec4 tri(sampler2D t, vec3 w, vec3 p) {
	vec4 s = vec4(0.0);
	s += texture(t, p.xy) * w.z;
	s += texture(t, p.xz) * w.y;
	s += texture(t, p.zy * vec2(-1.0, 1.0)) * w.x;
	return s;
}

void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(0.0, 0.0, -1.0) * abs(NORMAL.x) + vec3(1.0, 0.0, 0.0) * abs(NORMAL.y) + vec3(1.0, 0.0, 0.0) * abs(NORMAL.z);
	TANGENT = normalize(TANGENT);
	BINORMAL = vec3(0.0, 1.0, 0.0) * abs(NORMAL.x) + vec3(0.0, 0.0, -1.0) * abs(NORMAL.y) + vec3(0.0, 1.0, 0.0) * abs(NORMAL.z);
	BINORMAL = normalize(BINORMAL);
	tri_w = abs(n);
	tri_w /= dot(tri_w, vec3(1.0));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tri_pos = wpos * uv1_scale * vec3(1.0, -1.0, 1.0);
}

void fragment() {
	if (wpos.x > hole.x && wpos.x < hole.z && wpos.z > hole.y && wpos.z < hole.w) {
		discard;
	}
	if (use_textures) {
		ALBEDO = albedo.rgb * tri(texture_albedo, tri_w, tri_pos).rgb;
		ROUGHNESS = roughness * tri(texture_roughness, tri_w, tri_pos).r;
		NORMAL_MAP = tri(texture_normal, tri_w, tri_pos).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	} else {
		ALBEDO = albedo.rgb;
		ROUGHNESS = roughness;
	}
}
