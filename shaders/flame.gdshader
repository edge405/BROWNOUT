shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float up = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 7.0 + MODEL_MATRIX[3].x * 40.0) * 0.004 * up;
	VERTEX.y += sin(TIME * 11.0 + MODEL_MATRIX[3].x * 23.0) * 0.003 * up;
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float w = 0.62 * sqrt(clamp(p.y, 0.0, 1.0)) * pow(1.0 - p.y, 0.75) * 1.7;
	float a = smoothstep(w, w * 0.35, abs(p.x));
	ALBEDO = mix(vec3(0.25, 0.35, 1.0), mix(vec3(3.2, 1.5, 0.35), vec3(3.6, 3.0, 1.7), a), smoothstep(0.0, 0.3, p.y)) * a;
	ALPHA = a;
}
