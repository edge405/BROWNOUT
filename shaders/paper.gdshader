shader_type canvas_item;
// Every surface that carries words: ledger page, masking tape, cardboard, the old phone's screen.
// Drawn at any size without stretching, with torn or cut edges and a soft shadow.
uniform vec2 size = vec2(400.0, 300.0);
uniform int kind = 0;          // 0 ledger, 1 tape, 2 cardboard, 3 phone
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(0.86, 0.79, 0.65, 1.0);
uniform float rules = 0.0;     // spacing of ruled lines, 0 for none
uniform float margin_line = 0.0;
varying vec2 at;

float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 7.0) * 0.29 + n(p * 4.3 + 3.0) * 0.16; }

void vertex() { at = VERTEX; }

void fragment() {
	vec2 s = vec2(seed * 17.3, seed * 5.7);
	vec2 q = at;
	// How far inside the sheet, in pixels. Paper tears roughly; tape tears only at its ends.
	vec2 d = min(q, size - q);
	float tear = (fbm(q * 0.045 + s) - 0.5) * 9.0 + (n(q * 0.4 + s) - 0.5) * 2.2;
	float inside;
	if (kind == 1) inside = min(d.x + (abs(fract(q.y / 7.0 + seed) - 0.5) - 0.25) * 9.0, d.y);
	else if (kind == 0) {
		inside = min(d.x, d.y) + tear * 0.10;
		// Torn from the pad along its top edge.
		inside = min(inside, q.y - 3.0 + (abs(fract(q.x / 11.0) - 0.5) - 0.25) * 7.0 + tear * 0.3);
	}
	else if (kind == 2) inside = min(d.x, d.y) + tear * 0.22;
	else { vec2 r = 10.0 - d; inside = 10.0 - length(max(r, 0.0)) - min(max(r.x, r.y), 0.0); }
	float a = clamp(inside + 0.5, 0.0, 1.0);
	float grain = n(q * vec2(0.9, 1.1) + s);
	float cloud = fbm(q * 0.007 + s);
	vec3 c = tint.rgb;
	if (kind == 3) {
		// Liquid crystal: green backlight, faint pixels, darker toward the edge.
		c *= 0.94 + 0.06 * step(0.25, fract(q.x / 3.0)) * step(0.25, fract(q.y / 3.0));
		c *= mix(0.72, 1.05, smoothstep(0.0, 60.0, min(d.x, d.y)));
		c = mix(vec3(0.05, 0.055, 0.05), c, smoothstep(3.0, 4.5, inside));
	} else {
		c *= 0.93 + 0.09 * grain;
		c *= kind == 0 ? mix(0.94, 1.03, smoothstep(0.25, 0.75, cloud)) : mix(0.84, 1.05, smoothstep(0.25, 0.75, cloud));
		// Damp crept in from the edges and dried.
		if (kind == 0) {
			vec2 corner = size * vec2(step(0.5, fract(seed * 3.7)), 1.0);
			float reach = length((q - corner) * vec2(0.8, 1.0)) + (fbm(q * 0.014 + s) - 0.5) * 120.0;
			float wet = 1.0 - smoothstep(0.0, 150.0, reach);
			c *= 1.0 - 0.10 * smoothstep(0.0, 0.05, wet) - 0.10 * smoothstep(0.06, 0.0, abs(wet - 0.03));
			// The mark a glass left.
			vec2 cup = q - size * vec2(0.90 - 0.1 * fract(seed), 0.14);
			float rim = abs(length(cup) - 43.0 - (n(q * 0.05) - 0.5) * 3.0);
			c *= 1.0 - 0.12 * smoothstep(3.0, 0.5, rim) * smoothstep(0.25, 0.6, n(q * 0.03 + 9.0));
			// Candlelight comes from one side and does not reach the other.
			c *= mix(vec3(1.10, 1.03, 0.90), vec3(0.80, 0.81, 0.84), smoothstep(0.1, 1.25, length((q - size * vec2(0.18, 0.75)) / max(size.x, size.y))));
		}
		if (kind == 0 && rules > 0.0) {
			float y = abs(fract(q.y / rules) - 0.5) * rules;
			c = mix(c, vec3(0.36, 0.45, 0.58), 0.22 * smoothstep(rules * 0.5 - 1.1, rules * 0.5 - 0.2, y));
		}
		if (kind == 0 && margin_line > 0.0) c = mix(c, vec3(0.62, 0.20, 0.16), 0.40 * smoothstep(1.3, 0.3, abs(q.x - margin_line)));
		if (kind == 1) c *= 0.95 + 0.07 * n(vec2(q.x * 0.5, q.y * 0.04) + s);
		if (kind == 2) c *= 0.93 + 0.08 * sin(q.x * 0.9) * n(q * 0.02 + s);
		c *= mix(kind == 0 ? 0.86 : 0.78, 1.0, smoothstep(0.0, kind == 0 ? 9.0 : 22.0, inside));     // handled edges
		c = mix(c, c * 1.22, smoothstep(2.4, 0.4, inside) * a);  // the torn fibre itself is pale
	}
	// Shadow under the sheet.
	vec2 away = max(abs(q - size * 0.5 - vec2(3.0, 5.0)) - size * 0.5 + 6.0, 0.0);
	float shade = 0.55 * (1.0 - smoothstep(0.0, 18.0, length(away)));
	COLOR = vec4(mix(vec3(0.0), c, a), max(a * tint.a, shade * (1.0 - a)));
}
