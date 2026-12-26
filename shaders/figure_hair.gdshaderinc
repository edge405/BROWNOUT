// Cards. UV.x picks a lock of strands, UV.y runs root to tip, COLOR.r varies the shade.
uniform sampler2D strands : filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.025, 0.020, 0.018);
uniform float grey : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float sway = 0.0;
#ifdef FADE
#include "res://shaders/fade.gdshaderinc"
#endif
void vertex() {
	VERTEX += vec3(sin(TIME * 1.3 + COLOR.r * 20.0), 0.0, cos(TIME * 1.1 + COLOR.r * 31.0)) * sway * UV.y * UV.y;
#ifdef FADE
	spot = VERTEX;
#endif
}
void fragment() {
#ifdef FADE
	if (veil(FRAGCOORD.xy, noise_tex) < 0.0) { discard; }
#endif
	vec4 s = texture(strands, UV);
	vec3 c = mix(tint, vec3(0.19, 0.185, 0.18), grey * (0.45 + 0.55 * s.g));
	ALBEDO = c * (0.45 + 1.1 * s.r) * (0.88 + 0.24 * COLOR.r) * mix(1.0, 0.6, wet) * mix(0.6, 1.0, UV.y);
	ALPHA = s.a; ALPHA_SCISSOR_THRESHOLD = 0.32;
	ROUGHNESS = mix(0.52, 0.27, wet); SPECULAR = 0.45;
	ANISOTROPY = 0.7; ANISOTROPY_FLOW = vec2(0.0, 1.0);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.5;
	NORMAL = normalize(NORMAL + (s.r - 0.5) * 0.4 * cross(NORMAL, vec3(0.0, 1.0, 0.0)));
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
#ifdef FADE
	EMISSION += ALBEDO * vec3(0.62, 0.82, 1.0) * cold * (0.30 + 1.3 * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0));
#endif
}
