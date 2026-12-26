shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform float amount = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.26, 1.0);
	float n = texture(noise_tex, UV * vec2(1.4, 0.7)).r;
	// Two pools, one under each sleeve, plus scattered beads.
	float pool = max(1.0 - length((p - vec2(0.52, 0.0)) * vec2(1.6, 2.3)), 1.0 - length((p + vec2(0.52, 0.0)) * vec2(1.6, 2.3)));
	float m = smoothstep(0.62, 0.66, pool + (n - 0.5) * 0.9 + amount * 0.38);
	vec4 d = texture(drops_tex, UV * vec2(2.2, 1.0));
	float bead = d.b * smoothstep(0.1, 0.6, amount) * smoothstep(0.52, 0.30, length(UV - 0.5));
	ALBEDO = vec3(0.03, 0.025, 0.02);
	ALPHA = max(m * 0.42, bead * 0.35);
	ROUGHNESS = 0.14; SPECULAR = 0.6;
	NORMAL_MAP = vec3(mix(vec2(0.5) + (n - 0.5) * 0.05, d.rg, bead * (1.0 - m)), 1.0);
}
