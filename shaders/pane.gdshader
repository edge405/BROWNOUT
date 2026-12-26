shader_type spatial;
render_mode unshaded, shadows_disabled;
// A lit room seen through its window. Now and then whoever lives there crosses in front of the lamp.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float cell = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;    // 1 electric light, below that one candle
uniform float screen = 0.0;   // a television in the dark
float body(vec2 p) {
	float head = smoothstep(0.105, 0.075, length((p - vec2(0.0, 0.38)) * vec2(1.0, 0.82)));
	float trunk = smoothstep(0.25, 0.20, abs(p.x) + 0.10 * smoothstep(0.62, 0.50, p.y)) * smoothstep(0.50, 0.58, p.y);
	return max(head, trunk);
}
void fragment() {
	vec3 c = texture(sheet, vec2((clamp(UV.x, 0.01, 0.99) + cell) * 0.25, UV.y)).rgb;
	float round_ = 26.0 + seed * 9.0;
	float t = TIME + seed * 17.0;
	float n = floor(t / round_);
	float k = fract(t / round_) * round_;
	float pause_ = fract(sin(n * 12.9 + seed) * 43758.5) * 7.0;
	float walk = min(k, 2.2) + max(0.0, k - 2.2 - pause_);
	vec2 p = vec2(UV.x - (-0.5 + walk * 0.45), UV.y - 0.012 * abs(sin(k * 5.0)));
	c *= 1.0 - 0.80 * body(p);
	float candle = 0.75 + 0.15 * sin(TIME * 8.0 + seed) * sin(TIME * 5.3 + seed * 3.0) + 0.10 * sin(TIME * 13.0);
	float set = 0.55 + 0.45 * fract(sin(floor(TIME * 5.0 + 0.5 * sin(TIME)) * 78.2 + seed) * 4375.5);
	vec3 lit = mix(c * vec3(1.0, 0.72, 0.42) * 0.55 * candle, c, step(0.99, power));
	ALBEDO = mix(lit, dot(c, vec3(0.4)) * vec3(0.55, 0.78, 1.1) * set, screen) * power * 0.55;
}
