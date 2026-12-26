shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Skin stretched between bones: thin enough to glow when lit from behind.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D drops_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.4, 0.2, 0.18);
uniform float wet = 0.6;
uniform float pallor = 0.0;
varying vec3 op;

void vertex() { op = VERTEX; }

void fragment() {
	float n = texture(noise_tex, op.xy * 1.3).r;
	float vein = smoothstep(0.46, 0.50, texture(noise_tex, op.xy * 0.9 + 0.3).g) * smoothstep(0.56, 0.50, texture(noise_tex, op.xy * 0.9 + 0.3).g);
	ALBEDO = tone * COLOR.rgb * (0.55 + 0.7 * n) * (1.0 - 0.55 * vein);
	ROUGHNESS = mix(0.8, 0.35, wet);
	BACKLIGHT = tone * vec3(1.3, 0.45, 0.35) * (1.0 - vein * 0.8);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
