shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.62, 0.41, 0.29);
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float pallor : hint_range(0.0, 1.0) = 0.0;
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform float jaw : hint_range(0.0, 1.0) = 0.0;
uniform float smile : hint_range(0.0, 1.0) = 0.0;
varying vec3 op; varying vec3 on;

void vertex() {
	op = VERTEX; on = NORMAL;
	// COLOR.a: upper lid. UV.x: lower jaw. UV.y: mouth corners. Painted by art/sculpt.py.
	vec3 eye = vec3(sign(VERTEX.x) * 0.031, 0.1395, 0.0725);
	float a = blink * COLOR.a * 0.78;
	vec3 r = VERTEX - eye;
	r.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * r.yz;
	VERTEX = eye + r;
	VERTEX.y -= jaw * UV.x * 0.020; VERTEX.z -= jaw * UV.x * 0.006;
	VERTEX += vec3(sign(VERTEX.x) * 0.0065, 0.0085, -0.0035) * smile * UV.y;
}

void fragment() {
	vec3 big = tri(noise_tex, op * 5.0, on).rgb;
	float pore = tri(noise_tex, op * 19.0, on).b;
	vec3 c = tone * COLOR.rgb * (0.80 + 0.40 * big.r);
	c = mix(c, c * vec3(1.10, 0.86, 0.80), smoothstep(0.45, 0.75, big.g));
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(l) * vec3(1.02, 1.10, 1.14) + 0.045, pallor);
	vec4 d = tri(drops_tex, op * 4.2, on);
	float bead = d.b * wet;
	ALBEDO = c * mix(1.0, 0.82, wet) * (0.86 + 0.28 * pore);
	ROUGHNESS = mix(mix(0.60 + 0.25 * pore, 0.40, wet), 0.06, bead);
	SPECULAR = mix(0.42, 0.65, wet);
	vec3 b = (tri(noise_tex, op * 9.0, on).rgb - 0.5) * 0.10 + tri_bump(drops_tex, op * 4.2, on) * bead * 1.5;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * b);
	BACKLIGHT = c * vec3(0.20, 0.07, 0.04);
}
