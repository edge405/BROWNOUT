shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, fog_disabled;
// A warning star with a ring that closes as the blow comes down.
uniform vec4 tint : source_color = vec4(1.0);
uniform float ring = 0.0;
uniform float power = 0.5;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float star = max(0.0, 1.0 - abs(p.x) * 14.0 * (0.3 + abs(p.y))) * max(0.0, 1.0 - abs(p.y) * 1.1) + max(0.0, 1.0 - abs(p.y) * 14.0 * (0.3 + abs(p.x))) * max(0.0, 1.0 - abs(p.x) * 1.1);
	float core = exp(-d * d * 28.0);
	float r = mix(0.95, 0.16, ring);
	float hoop = smoothstep(0.045, 0.0, abs(d - r));
	float a = (star * 0.8 + core) * power + hoop * 0.5;
	ALBEDO = tint.rgb * a * 1.6;
	ALPHA = clamp(a, 0.0, 1.0);
}
