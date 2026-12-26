// Skin of every figure. UV is the body atlas; vertex alpha is how open the spot is to light.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D form : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D lines : filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.62, 0.41, 0.29);
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float pallor : hint_range(0.0, 1.0) = 0.0;
uniform float age : hint_range(0.0, 1.5) = 0.0;
uniform float sheen : hint_range(0.0, 1.0) = 0.5;

#ifdef FADE
#include "res://shaders/fade.gdshaderinc"
#endif
float relief(vec2 uv) { return texture(lines, uv).r; }

#ifdef FADE
void vertex() { spot = VERTEX; }
#endif
void fragment() {
#ifdef FADE
	if (veil(FRAGCOORD.xy, noise_tex) < 0.0) { discard; }
#endif
	vec3 c = tone * texture(paint, UV).rgb * 4.67; // the paint is centred on mid grey
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(l) * vec3(0.98, 1.05, 1.08) + 0.02, pallor);
	vec3 pore = texture(noise_tex, UV * 26.0).rgb;
	vec2 e = vec2(1.0 / 1024.0, 0.0);
	float h = relief(UV);
	vec2 crease = vec2(relief(UV + e.xy) - h, relief(UV + e.yx) - h) * age * 3.2;
	vec2 grain = (pore.rg - 0.5) * 0.16;
	vec3 drop = texture(drops_tex, UV * 9.0).rgb;
	float bead = drop.b * wet;
	vec3 n = texture(form, UV).rgb * 2.0 - 1.0;
	n.xy = n.xy * 1.15 - vec2(crease.x, -crease.y) + grain + (drop.rg - 0.5) * bead * 1.2;
	NORMAL_MAP = vec3(n.xy * 0.5 + 0.5, 1.0);
	c *= mix(1.0, 0.72 + 0.28 * smoothstep(0.42, 0.60, h), min(age, 1.0));
	ALBEDO = c * mix(1.0, 0.84, wet) * (0.93 + 0.14 * pore.b);
	ROUGHNESS = mix(mix(0.58 - 0.12 * sheen + 0.22 * pore.b, 0.42, wet), 0.10, bead);
	SPECULAR = mix(0.38, 0.6, wet);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.55;
	SSS_STRENGTH = 0.12 * (1.0 - pallor);
	BACKLIGHT = c * vec3(0.14, 0.05, 0.03);
#ifdef FADE
	EMISSION += ALBEDO * vec3(0.62, 0.82, 1.0) * cold * (0.30 + 1.3 * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0));
#endif
}
