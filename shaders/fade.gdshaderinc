// Shared by the *_fade variants: something that is only partly there. `seen` lets it through in falling streaks,
// `cold` gives its edges a little light of their own, `hem` eats it away near the ground.
uniform float seen : hint_range(0.0, 1.0) = 1.0;
uniform float cold = 0.0;
uniform float hem = 0.0;
varying vec3 spot;
float veil(vec2 frag, sampler2D t) {
	float dots = fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))));
	float streak = texture(t, vec2((spot.x + spot.z) * 1.9, spot.y * 0.22 + TIME * 0.10)).r;
	float low = mix(1.0, smoothstep(0.0, 0.55, spot.y + (streak - 0.5) * 0.4), hem);
	return seen * low * 1.12 - mix(dots, smoothstep(0.25, 0.75, streak), 0.45);
}
