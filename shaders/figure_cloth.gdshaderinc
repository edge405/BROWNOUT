#include "res://shaders/common.gdshaderinc"
// Clothes of every figure. UV and UV2.x hold where the cloth sat when it was made, so patterns move with it.
// `wet` is a gameplay clue: beads, running streaks and dark gloss against dull, dusty cloth.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D print_tex : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 tint : source_color = vec3(0.7, 0.45, 0.08);
uniform float print_scale = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float rubber : hint_range(0.0, 1.0) = 0.0; // 0 woven, 1 raincoat vinyl
uniform float dirt : hint_range(0.0, 1.0) = 0.15;
varying vec3 at; varying vec3 on;

#ifdef FADE
#include "res://shaders/fade.gdshaderinc"
#endif
uniform float sway = 0.0; // loose hems
void vertex() {
	float loose = smoothstep(1.0, 0.1, VERTEX.y) * sway;
	VERTEX += vec3(sin(TIME * 0.9 + VERTEX.y * 4.0 + VERTEX.z * 5.0), 0.0, cos(TIME * 0.7 + VERTEX.y * 3.0 + VERTEX.x * 6.0)) * loose;
	 at = vec3(UV.x, UV2.x, -UV.y); on = NORMAL;
#ifdef FADE
	spot = VERTEX;
#endif
}

void fragment() {
#ifdef FADE
	if (veil(FRAGCOORD.xy, noise_tex) < 0.0) { discard; }
#endif
	vec3 n1 = tri(noise_tex, at * 1.7, on).rgb;
	float grain = tri(noise_tex, at * 9.0, on).b;
	vec3 c = tint * COLOR.rgb * (0.80 + 0.40 * n1.r);
	if (print_scale > 0.0) { c *= tri(print_tex, at * print_scale, on).rgb; }
	float low = smoothstep(0.75, 0.15, at.y);
	c = mix(c, vec3(0.16, 0.125, 0.09), dirt * (0.55 * low + 0.35 * smoothstep(0.50, 0.75, tri(noise_tex, at * 0.45, on).g)));
	vec3 dry = mix(c, vec3(dot(c, vec3(0.33))) * 0.80 + vec3(0.03, 0.027, 0.022), 0.34);
	vec3 soaked = c * mix(0.46, 0.78, rubber);
	vec4 d = tri(drops_tex, at * 4.6, on);
	vec4 run = tri(drops_tex, at * vec3(2.0, 0.55, 2.0) + vec3(0.0, TIME * 0.045, 0.0), on);
	float bead = max(d.b, run.a * 0.55 * d.a) * wet * mix(0.25, 1.0, rubber);
	ALBEDO = mix(dry, soaked, wet) * (0.93 + 0.14 * grain);
	ROUGHNESS = mix(mix(mix(0.94, 0.62, rubber), mix(0.52, 0.24, rubber) + 0.14 * n1.g, wet), 0.05, bead);
	SPECULAR = mix(mix(0.12, 0.3, rubber), 0.55, wet);
	vec3 b = (tri(noise_tex, at * 6.0, on).rgb - 0.5) * mix(0.20, 0.12, rubber) + tri_bump(drops_tex, at * 4.6, on) * d.b * wet * rubber * 1.2;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * b * (FRONT_FACING ? 1.0 : -1.0));
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = c * mix(0.05, 0.18, rubber);
	if (!FRONT_FACING) { ALBEDO *= 0.4; ROUGHNESS = 0.9; }
#ifdef FADE
	EMISSION += ALBEDO * vec3(0.62, 0.82, 1.0) * cold * (0.30 + 1.3 * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0));
#endif
}
