shader_type canvas_item;
// Painted letters lit by a bulb on a failing line: chipped paint, rust runs, and the light dropping out.
uniform float power = 1.0;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	float ink = texture(TEXTURE, UV).a;
	float chip = n(at * 0.11) * 0.5 + n(at * 0.33) * 0.32 + n(at * 1.1) * 0.18;
	float worn = smoothstep(0.24, 0.30, chip);
	float run = n(vec2(at.x * 0.16, at.y * 0.012)) * smoothstep(20.0, 120.0, at.y);
	// One letter is always about to go. The rest dip with it now and then.
	float beat = step(0.86, n(vec2(TIME * 1.7, 3.0))) * step(0.45, h(vec2(floor(TIME * 19.0), 1.0)));
	float lit = power * (1.0 - 0.62 * beat);
	vec3 c = COLOR.rgb * mix(1.0, 0.62, smoothstep(0.5, 0.85, run));
	c = mix(c, vec3(0.42, 0.20, 0.10), smoothstep(0.62, 0.9, run) * 0.5);
	COLOR = vec4(c * mix(0.22, 1.0, lit), ink * COLOR.a * mix(0.16, 1.0, worn));
}
