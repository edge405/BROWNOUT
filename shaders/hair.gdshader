shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color = vec3(0.025, 0.020, 0.018);
uniform float wet = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float s = sin((op.x * 0.9 + 0.02 * sin(op.y * 34.0)) * 1500.0 + op.z * 700.0) * 0.5 + 0.5;
	ALBEDO = tint * (0.55 + 0.9 * s); ROUGHNESS = mix(0.62, 0.30, wet); SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3((s - 0.5) * 0.45, 0.0, 0.0));
}
