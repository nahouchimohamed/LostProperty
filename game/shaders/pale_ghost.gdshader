shader_type spatial;
// The pale customer: her own texture drained of colour and cooled, darker in the creases, with a cold
// wet sheen at the edges that catches the shop's strip lights. Made in code for this game (no AI).

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(0.80, 0.86, 0.92);
uniform float pallor : hint_range(0.0, 1.0) = 0.9;
uniform float sheen : hint_range(0.0, 2.0) = 0.7;

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// lift the light parts towards bone white, push the dark parts down: hollow, bloodless
	float shaped = smoothstep(0.05, 0.85, l);
	vec3 g = mix(c, vec3(shaped), pallor) * tint;
	ALBEDO = g;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.55, 0.66, 0.78) * edge * sheen;
	ROUGHNESS = 0.45;
	SPECULAR = 0.6;
}
