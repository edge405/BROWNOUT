shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Storm cloud on a dome around the eye. The rim matches the fog, so the far trees sink into the same dark.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 rim_color : source_color = vec3(0.1);
uniform vec3 top_color : source_color = vec3(0.02);
uniform float dawn = 0.0;
uniform float flash = 0.0;
uniform vec2 strike = vec2(0.6, -0.8);
uniform float gale = 0.0;
uniform float fog_density = 0.0;
uniform float full = 0.0;           // a whole moon standing clear of the cloud
uniform float eaten = 0.0;          // how much of it is gone
varying vec3 dir;
void vertex() { dir = normalize(VERTEX); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {
	vec3 d = normalize(dir);
	float up = max(d.y, 0.0);
	vec2 p = d.xz / (up + 0.22);
	vec2 drift = vec2(TIME * (0.004 + 0.010 * gale), TIME * 0.0016);
	float a = texture(noise_tex, p * 0.10 + drift).r;
	float b = texture(noise_tex, p * 0.24 - drift * 1.7 + a * 0.035).g;
	float cloud = smoothstep(0.30, 0.78, a * 0.60 + b * 0.44);
	// A moon somewhere behind it: bright seams where the cloud is thin.
	float moon = exp(-pow(distance(d, normalize(vec3(-0.35, 0.62, -0.70))) * 1.9, 2.0));
	vec3 night = mix(top_color * 1.9, top_color * 0.55, cloud) + vec3(0.10, 0.14, 0.20) * moon * (1.0 - cloud * 0.8) * 1.3;
	if (full > 0.0) {
		vec3 md = normalize(vec3(-0.35, 0.62, -0.70));
		vec3 mx = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
		vec2 q = vec2(dot(d, mx), dot(d, cross(mx, md))) / 0.115;
		float r = length(q) + step(dot(d, md), 0.0) * 9.0;
		float disc = smoothstep(1.0, 0.965, r);
		float maria = texture(noise_tex, q * 0.13 + 0.2).r;
		float craters = texture(noise_tex, q * 0.42 + 0.6).g;
		vec3 face = vec3(0.98, 0.94, 0.80) * (0.62 + 0.45 * smoothstep(0.35, 0.65, maria) + 0.16 * (craters - 0.5)) * (0.72 + 0.28 * sqrt(max(0.0, 1.0 - r * r)));
		float shade = smoothstep(-0.10, 0.10, length(q - vec2(2.3 * (1.0 - eaten), 0.5 * (1.0 - eaten))) - 1.08);
		face *= mix(vec3(0.20, 0.028, 0.016), vec3(1.0), shade);
		float veil = 1.0 - 0.65 * smoothstep(0.55, 0.95, cloud) * (1.0 - 0.3 * full);
		float left = 1.0 - eaten;
		night *= mix(1.0, 0.6, eaten);
		night += mix(vec3(0.42, 0.07, 0.03), vec3(0.34, 0.40, 0.48), left) * (exp(-max(r - 1.0, 0.0) * 1.7) * 0.50 + exp(-max(r - 1.0, 0.0) * 0.42) * 0.20) * (1.0 - disc) * full * mix(0.55, 1.0, left);
		night = mix(night, face * veil, disc * full);
	}
	vec3 morning = mix(vec3(0.95, 0.52, 0.34), vec3(0.42, 0.44, 0.58), smoothstep(0.0, 0.7, up)) * mix(1.0, 0.62, cloud);
	vec3 c = mix(night, morning, dawn);
	// Lightning lights the cloud from inside, on one side of the sky only.
	float near = exp(-pow(distance(normalize(d.xz + 1e-4), normalize(strike)) * 1.25, 2.0));
	c += vec3(0.62, 0.72, 1.0) * flash * near * (0.25 + 1.1 * cloud * b);
	if (flash > 0.42 && up > 0.02) {
		vec2 s = normalize(strike);
		vec2 q = vec2(dot(d.xz, vec2(-s.y, s.x)) / max(0.05, dot(d.xz, s)), up);
		float x = 0.0, bolt = 1.0, seed = floor(strike.x * 97.0);
		for (int i = 0; i < 9; i++) {
			float y = 0.52 - float(i) * 0.06;
			float nx = x + (fract(sin(seed + float(i) * 12.99) * 43758.5) - 0.5) * 0.085;
			bolt = min(bolt, seg(q, vec2(x, y), vec2(nx, y - 0.06)));
			x = nx;
		}
		c += vec3(0.85, 0.92, 1.0) * step(0.0, dot(d.xz, s)) * (smoothstep(0.0035, 0.0005, bolt) * 2.4 + exp(-bolt * 42.0) * 0.35) * smoothstep(0.42, 0.7, flash);
	}
	c = mix(rim_color, c, smoothstep(0.02, 0.36, up));
	// Undo the distance fog this dome is about to receive, and keep the haze around the lamps.
	float f = 1.0 - exp(-54.0 * fog_density);
	ALBEDO = (c - rim_color * f) / (1.0 - f);
}
