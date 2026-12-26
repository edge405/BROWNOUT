shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Skin stretched between bones: thin enough to glow when lit from behind. UV and UV2.x hold where it was made.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.4, 0.2, 0.18);
uniform float wet : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	vec2 at = vec2(UV.x, -UV.y);
	float n = texture(noise_tex, at * 1.3).r;
	float fine = texture(noise_tex, at * 7.0).b;
	float v = texture(noise_tex, at * vec2(0.55, 0.9) + 0.3).g;
	float w = texture(noise_tex, at * vec2(1.7, 1.3) + 0.7).r;
	float vein = max(smoothstep(0.022, 0.004, abs(v - 0.5)), 0.6 * smoothstep(0.016, 0.003, abs(w - 0.5)));
	float torn = smoothstep(0.70, 0.74, texture(noise_tex, at * 1.9 + 0.15).b) * step(0.95, COLOR.r);
	if (torn > 0.5) { discard; }
	ALBEDO = tone * COLOR.rgb * (0.45 + 0.7 * n + 0.2 * fine) * (1.0 - 0.55 * vein);
	ROUGHNESS = mix(0.8, 0.34 + 0.2 * fine, wet); SPECULAR = 0.45;
	BACKLIGHT = tone * vec3(1.5, 0.42, 0.30) * (1.0 - vein * 0.8) * COLOR.r;
	NORMAL = normalize(NORMAL + (texture(noise_tex, at * 5.0).rgb - 0.5) * 0.35);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.4;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
