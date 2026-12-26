shader_type canvas_item;
// Full-screen looks: 1 = security camera, 2 = peering out of a hiding place, 3 = a camera with no signal.
uniform int mode = 0;
uniform sampler2D screen : hint_screen_texture, filter_linear;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float n = h(floor(FRAGCOORD.xy * 0.5) + fract(TIME) * 53.0);
	if (mode == 1) {
		uv.x += 0.0012 * sin(uv.y * 900.0 + TIME * 40.0) + 0.012 * step(0.995, h(vec2(floor(uv.y * 60.0), floor(TIME * 9.0))));
		vec3 c = texture(screen, uv).rgb;
		float l = dot(c, vec3(0.35, 0.5, 0.15));
		l = pow(l * 2.3 + 0.012, 0.80) + (n - 0.5) * 0.10;
		vec2 v = UV - 0.5;
		COLOR = vec4(vec3(0.72, 0.95, 0.85) * l * (0.88 + 0.12 * sin(FRAGCOORD.y * 1.6)) * (1.0 - dot(v, v) * 1.3), 1.0);
	} else if (mode == 3) {
		COLOR = vec4(vec3(0.6, 0.75, 0.7) * n * 0.45, 1.0);
	} else if (mode == 2) {
		// Two boards and a gap between them.
		float gap = smoothstep(0.17, 0.13, abs(UV.x - 0.5 - 0.02 * sin(UV.y * 7.0))) + 0.55 * smoothstep(0.012, 0.004, abs(UV.x - 0.78)) + 0.55 * smoothstep(0.010, 0.004, abs(UV.x - 0.20));
		COLOR = vec4(vec3(0.012, 0.009, 0.007), 1.0 - clamp(gap, 0.0, 1.0));
	} else {
		COLOR = vec4(0.0);
	}
}
