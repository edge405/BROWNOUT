shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Every plant hangs from the foot of its texture cell, so the tip is what the wind moves.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind = 1.0;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = pow(1.0 - UV.y, 1.6) * COLOR.a * wind;
	float t = TIME * 1.1 + at.x * 0.35 + at.z * 0.23;
	float gust = 0.6 + 0.4 * sin(TIME * 0.37 + at.x * 0.06);
	VERTEX += vec3(sin(t) + 0.35 * sin(t * 2.7 + at.y), 0.45 * sin(t * 1.9 + at.x * 2.0), 0.6 * cos(t * 0.8)) * 0.10 * loose * gust;
}
void fragment() {
	vec4 c = texture(sheet, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = mix(0.80, 0.46, smoothstep(0.0, 0.10, c.g - c.r));
	SPECULAR = 0.25;
	BACKLIGHT = c.rgb * 0.22;
}
