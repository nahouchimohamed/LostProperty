// Writing in blood on a wall or glass (images from tools/make_blood_writing.py), on a quad just off the surface.
// Lit by the scene like the wall under it (no glow in the dark): the wet parts are glossy and catch the light
// on their raised edges. `progress` 0..1 makes it "run": the letters appear left to right (0..0.15), then the
// drips run down (to 1). Leave it 1 for writing that is already there; game/scripts/lp_blood_writing.gd animates it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform sampler2D blood_tex : source_color, filter_linear_mipmap, repeat_disable;
// r = when the pixel appears (0..1), g = how wet it is, b = a soft height
uniform sampler2D data_tex : filter_linear_mipmap, repeat_disable;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float bump = 1.2;
uniform float darken : hint_range(0.0, 1.0) = 1.0;  // < 1 for a little darker (dim places read better)

void fragment() {
	vec4 c = texture(blood_tex, UV);
	vec3 d = texture(data_tex, UV).rgb;
	float shown = clamp((progress - d.r) / 0.012 + 0.5, 0.0, 1.0);
	float a = c.a * shown;
	if (a < 0.01) {
		discard;
	}
	ALBEDO = c.rgb * darken;
	ALPHA = a;
	ROUGHNESS = mix(0.9, 0.22, d.g);
	SPECULAR = 0.15 + 0.3 * d.g;  // dry film hardly shines; wet blood does
	METALLIC = 0.0;
	// the edges of the blood stand a little off the surface: a normal from the soft height
	vec2 px = 1.0 / vec2(textureSize(data_tex, 0));
	float hl = texture(data_tex, UV - vec2(px.x, 0.0)).b;
	float hr = texture(data_tex, UV + vec2(px.x, 0.0)).b;
	float hu = texture(data_tex, UV - vec2(0.0, px.y)).b;
	float hd = texture(data_tex, UV + vec2(0.0, px.y)).b;
	vec3 n = normalize(vec3((hl - hr) * bump, (hd - hu) * bump, 1.0));
	NORMAL_MAP = n * 0.5 + 0.5;
}
