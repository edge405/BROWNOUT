shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One drop landing: a low crown that opens and thins.
void vertex() {
	vec3 look = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), look));
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * s, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(look, 0.0), MODEL_MATRIX[3]);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float wall = smoothstep(0.22, 0.0, abs(abs(p.x) - 0.30 - p.y * 0.55)) * smoothstep(1.0, 0.2, p.y);
	float foot = smoothstep(0.9, 0.2, abs(p.x)) * smoothstep(0.22, 0.0, p.y);
	ALBEDO = vec3(0.55, 0.62, 0.72);
	EMISSION = vec3(0.045, 0.055, 0.075);
	ALPHA = max(wall, foot * 0.7) * COLOR.a * 0.34;
	ROUGHNESS = 0.3;
}
