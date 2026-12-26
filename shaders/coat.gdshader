shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// Rain gear. `wet` is a gameplay clue: beads, running streaks and gloss against dull, dusty cloth.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D print_tex : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 tint : source_color = vec3(0.7, 0.45, 0.08);
uniform float print_scale = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
varying vec3 op; varying vec3 on;


void vertex() { op = VERTEX; on = NORMAL; }

void fragment() {
	vec3 n1 = tri(noise_tex, op * 1.7, on).rgb;
	float grain = tri(noise_tex, op * 7.0, on).b;
	vec3 c = tint * (0.72 + 0.56 * n1.r);
	if (print_scale > 0.0) { c *= tri(print_tex, op * print_scale, on).rgb; }
	vec3 dusty = mix(c, vec3(dot(c, vec3(0.33))) * 0.72 + vec3(0.105, 0.095, 0.080), 0.52 + 0.30 * smoothstep(0.4, 0.7, n1.g));
	vec4 d = tri(drops_tex, op * 2.4, on);
	vec4 run = tri(drops_tex, op * vec3(2.0, 0.55, 2.0) + vec3(0.0, TIME * 0.045, 0.0), on);
	float bead = max(d.b, run.a * 0.55 * d.a) * wet;
	ALBEDO = mix(dusty, c * 0.70, wet) * (0.92 + 0.16 * grain);
	ROUGHNESS = mix(mix(0.93, 0.27 + 0.12 * n1.g, wet), 0.05, bead);
	SPECULAR = mix(0.12, 0.62, wet);
	vec3 b = (tri(noise_tex, op * 6.0, on).rgb - 0.5) * 0.16 + tri_bump(drops_tex, op * 2.4, on) * d.b * wet * 1.8;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * b * (FRONT_FACING ? 1.0 : -1.0));
	if (!FRONT_FACING) { ALBEDO *= 0.32; ROUGHNESS = 0.9; }
}
