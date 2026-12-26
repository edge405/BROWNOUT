shader_type canvas_item;
// A soft dark smear behind subtitles: enough to read by, never a box over a face.
void fragment() {
	float x = smoothstep(0.0, 0.34, UV.x) * smoothstep(1.0, 0.66, UV.x);
	float y = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.75, UV.y);
	COLOR = vec4(0.012, 0.012, 0.018, 0.66 * x * y);
}
