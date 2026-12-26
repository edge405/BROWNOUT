shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The wet thing in the middle of a nest: veined skin with something lit moving behind it.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float beat = 0.0;
uniform float hurt = 0.0;
void vertex() {
	float n = textureLod(noise_tex, UV * vec2(2.0, 1.0) + TIME * 0.02, 0.0).r;
	VERTEX += NORMAL * (n - 0.5) * (0.10 + 0.05 * beat);
}
void fragment() {
	float n = texture(noise_tex, UV * vec2(3.0, 2.0)).r;
	float vein = smoothstep(0.10, 0.0, abs(texture(noise_tex, UV * vec2(4.0, 3.0) + 0.3).r - 0.5));
	float inside = texture(noise_tex, UV * vec2(1.5, 1.0) + vec2(TIME * 0.05, TIME * 0.03)).r;
	ALBEDO = mix(vec3(0.34, 0.07, 0.05), vec3(0.62, 0.25, 0.18), n) * (1.0 - vein * 0.6);
	ROUGHNESS = 0.18;
	SPECULAR = 0.7;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = vec3(1.0, 0.22, 0.08) * (0.25 + 1.4 * beat) * smoothstep(0.45, 0.75, inside) + vec3(1.0, 0.5, 0.3) * hurt * 0.8 + vec3(0.5, 0.10, 0.05) * rim * 0.5;
}
