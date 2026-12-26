shader_type spatial;
uniform float glow = 0.0;
uniform vec3 iris : source_color = vec3(0.16, 0.085, 0.045);
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	// Unit sphere, +Z is the pupil.
	vec3 p = normalize(op); float r = length(p.xy); float a = atan(p.y, p.x);
	float front = step(0.0, p.z);
	vec3 c = mix(vec3(0.74, 0.69, 0.63), vec3(0.62, 0.36, 0.30), smoothstep(0.55, 1.0, r));
	vec3 ir = iris * (0.75 + 0.6 * abs(sin(a * 19.0 + sin(a * 7.0) * 2.0)) * smoothstep(0.12, 0.4, r));
	c = mix(c, ir, smoothstep(0.50, 0.46, r) * front);
	c = mix(c, vec3(0.012), smoothstep(0.51, 0.46, r) * smoothstep(0.42, 0.47, r) * 0.7 * front);
	c = mix(c, vec3(0.004), smoothstep(0.23, 0.19, r) * front);
	ALBEDO = c * smoothstep(1.05, 0.55, p.y * 0.8 + 0.35);
	ROUGHNESS = 0.06; SPECULAR = 0.7;
	EMISSION = vec3(0.75, 0.80, 0.70) * smoothstep(0.24, 0.10, r) * front * glow;
}
