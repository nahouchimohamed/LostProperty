shader_type spatial;
// Wall material for the apartment model's single outer-wall mesh: a world-space (triplanar)
// plaster texture, plus a box where the wall is cut away to make the balcony doorway.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.8, 0.79, 0.75, 1.0);
uniform float tex_scale = 0.6; // texture repeats per metre
uniform float roughness_value = 0.9;
uniform vec3 cut_min = vec3(0.0);
uniform vec3 cut_max = vec3(0.0);

varying vec3 world_pos;
varying vec3 world_nrm;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

void fragment() {
	if (all(greaterThan(world_pos, cut_min)) && all(lessThan(world_pos, cut_max))) {
		discard;
	}
	vec3 w = pow(abs(world_nrm), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = world_pos * tex_scale;
	ALBEDO = tri(albedo_tex, p, w).rgb * tint.rgb;
	NORMAL_MAP = tri(normal_tex, p, w).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = roughness_value;
}
