shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Light over something worth walking to: a small warm point with a soft edge. Seen from afar, and gone once you are there.
uniform vec4 tint : source_color = vec4(1.0);
varying float seen;
void vertex() {
	float far = length((VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz);
	seen = smoothstep(1.3, 4.5, far) * 0.88 + 0.12;
	float size = length(MODEL_MATRIX[0].xyz) * clamp(far * 0.26, 1.2, 4.5);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.35, d);
	float a = (exp(-d * d * 9.0) * 0.42 + exp(-d * d * 110.0) * 0.9) * edge * seen;
	ALBEDO = tint.rgb * 1.5;
	ALPHA = a;
}
