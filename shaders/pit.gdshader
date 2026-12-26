shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// A warning on the ground: a hard rim, and a disc that grows until it reaches it.
uniform float fill = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float torn = 0.03 * sin(a * 9.0 + TIME * 3.0) + 0.02 * sin(a * 23.0 - TIME * 5.0);
	float rim = smoothstep(0.86, 0.90, d + torn) * (1.0 - smoothstep(0.96, 1.0, d));
	float disc = 1.0 - smoothstep(fill - 0.06, fill, d + torn);
	float crack = smoothstep(0.75, 1.0, abs(sin(a * 5.0 + sin(d * 9.0) * 0.8))) * smoothstep(1.0, 0.2, d);
	ALBEDO = mix(vec3(0.75, 0.05, 0.02), vec3(1.6, 0.42, 0.12), max(rim, crack * fill));
	ALPHA = clamp(rim * 0.95 + disc * 0.34 + crack * 0.4 * fill, 0.0, 1.0) * (1.0 - smoothstep(0.98, 1.0, d));
}
