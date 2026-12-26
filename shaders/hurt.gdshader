shader_type canvas_item;
// The edges of sight: blood when struck, a pulse when nearly gone, warmth when healed, and the dark.
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float heal = 0.0;
uniform float dark = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	float edge = smoothstep(0.26, 0.76, length(p * vec2(1.05, 1.15)));
	float pulse = low * (0.55 + 0.25 * sin(TIME * 5.0));
	float red = edge * clamp(hurt * 0.9 + pulse * 0.6, 0.0, 0.9);
	vec3 c = vec3(0.32, 0.01, 0.01);
	float a = red;
	float g = edge * heal * 0.35;
	c = mix(c, vec3(0.9, 0.55, 0.18), g / max(g + red, 0.001));
	a = max(a, g);
	COLOR = vec4(mix(c, vec3(0.0), dark), max(max(a, dark), edge * 0.16));
}
