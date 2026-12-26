// Object-space triplanar sampling shared by the visitor shaders. Meshes carry no useful UVs,
// so surface detail bends the normal in object space instead of using NORMAL_MAP.
vec3 tri_w(vec3 n) { vec3 w = pow(abs(n), vec3(4.0)); return w / (w.x + w.y + w.z); }
vec4 tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = tri_w(n);
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
vec3 tri_bump(sampler2D t, vec3 p, vec3 n) {
	vec3 w = tri_w(n);
	vec2 a = texture(t, p.zy).rg - 0.5; vec2 b = texture(t, p.xz).rg - 0.5; vec2 c = texture(t, p.xy).rg - 0.5;
	return vec3(0.0, -a.y, a.x) * w.x + vec3(b.x, 0.0, -b.y) * w.y + vec3(c.x, -c.y, 0.0) * w.z;
}
