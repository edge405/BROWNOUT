shader_type spatial;
render_mode unshaded;
// Four tiny feeds on an old screen: moving grain, scanlines, a cross between the quarters.
uniform float on = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 q = fract(UV * 2.0);
	float g = h(floor(UV * vec2(160.0, 120.0)) + fract(TIME) * 37.0);
	float ground = smoothstep(0.35, 0.9, q.y) * 0.35 + 0.10 * smoothstep(0.02, 0.0, abs(q.x - 0.3 - 0.35 * q.y));
	float line = 0.85 + 0.15 * sin(UV.y * 420.0 + TIME * 9.0);
	float border = step(0.02, min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y)));
	vec3 c = vec3(0.16, 0.24, 0.22) * (0.35 + ground + g * 0.30) * line * border;
	ALBEDO = mix(vec3(0.006), c * 1.6, on);
}
