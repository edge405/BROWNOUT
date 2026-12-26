shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley;
// Rosa. `seen` fades her out wherever there is light; she carries a little cold light of her own.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.75, 0.78, 0.80);
uniform float seen : hint_range(0.0, 1.0) = 1.0;
uniform float glow = 0.35;
uniform float flow = 1.0;
varying vec3 op;

void vertex() {
	op = VERTEX;
	float low = smoothstep(1.1, 0.1, VERTEX.y) * flow;
	VERTEX.x += sin(TIME * 0.9 + VERTEX.y * 4.0) * 0.035 * low;
	VERTEX.z += cos(TIME * 0.7 + VERTEX.y * 3.0 + VERTEX.x * 5.0) * 0.045 * low;
}

void fragment() {
	float n = texture(noise_tex, op.xy * 1.6 + vec2(0.0, TIME * 0.03)).r;
	float hem = mix(1.0, smoothstep(0.02, 0.42, op.y + (n - 0.5) * 0.35), flow);
	ALBEDO = tint * COLOR.rgb * (0.7 + 0.5 * n);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = tint * COLOR.rgb * vec3(0.62, 0.80, 1.0) * glow * (0.35 + 0.9 * rim);
	ROUGHNESS = 0.55;
	ALPHA = clamp(seen * hem, 0.0, 1.0);
}
