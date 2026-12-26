shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Santelmo: a ball of blue-green fire with licks drawn upward.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float power = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y += 0.25;
	float n = texture(noise_tex, vec2(p.x * 0.45, p.y * 0.35 + TIME * 0.42)).r;
	float m = texture(noise_tex, vec2(p.x * 0.9 + 0.3, p.y * 0.7 + TIME * 0.75)).r;
	float up = clamp(-p.y, 0.0, 1.0);
	float r = length(vec2(p.x * (1.0 + up * 1.5), p.y * (1.0 - up * 0.45))) + (n - 0.5) * (0.35 + up * 0.8) + (m - 0.5) * 0.22;
	float body = smoothstep(0.62, 0.05, r);
	float core = smoothstep(0.30, 0.0, r);
	float edge = smoothstep(1.0, 0.7, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	ALBEDO = (vec3(0.02, 0.32, 0.55) * body + vec3(0.25, 1.5, 1.3) * body * body + vec3(1.6, 2.4, 2.2) * core) * edge * power;
	ALPHA = body * edge;
}
