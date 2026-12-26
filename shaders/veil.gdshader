shader_type canvas_item;
// Vignette, faint grain, and the two feelings the game needs: hurt and dread.
uniform float hurt = 0.0;
uniform float dread = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float r = length((UV - 0.5) * vec2(1.25, 1.0));
	float v = smoothstep(0.42, 0.88, r + dread * (0.13 + 0.05 * sin(TIME * 5.5)));
	float g = h(floor(FRAGCOORD.xy * 0.5) + fract(TIME) * 61.0) - 0.5;
	vec3 c = mix(vec3(0.0), vec3(0.35, 0.02, 0.01), hurt);
	float a = max(v * 0.72, hurt * smoothstep(0.15, 0.7, r));
	COLOR = vec4(c + g * 0.08, clamp(a + abs(g) * 0.05, 0.0, 1.0));
}
