shader_type spatial;
// Asphalt under rain. Where the texture is smooth there is standing water, and every drop leaves a ring in it.
uniform sampler2D albedo_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float rain = 1.0;
// Lit windows as the water sees them: centre and half width, then colour and half height. Sign of the width is the way it faces.
uniform vec4 pane_at[24];
uniform vec4 pane_glow[24];
uniform int panes = 0;
varying vec3 at;
varying vec3 tint;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 ring(vec2 p, float size, float speed) {
	vec2 cell = floor(p / size);
	float h = hash(cell);
	float t = TIME * speed + h * 7.0;
	vec2 c = (cell + 0.5 + (vec2(hash(cell + floor(t)), hash(cell - floor(t) - 3.0)) - 0.5) * 0.55) * size;
	vec2 d = p - c;
	float r = length(d) / size, f = fract(t);
	float w = r - f * 0.46;
	return (d / (length(d) + 0.0001)) * sin(clamp(w * 46.0, -6.283, 6.283)) * exp(-w * w * 420.0) * (1.0 - f);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}
void fragment() {
	float r = texture(rough_tex, UV).g;
	vec3 n = texture(normal_tex, UV).xyz;
	float pool = smoothstep(0.42, 0.16, r);
	float far = smoothstep(11.0, 5.0, length(VERTEX));
	vec2 w = vec2(0.0);
	if (pool * far * rain > 0.01) {
		w = ring(at.xz, 0.34, 1.6) + ring(at.xz + 5.3, 0.23, 2.1) + ring(at.xz * 1.02 + 11.7, 0.47, 1.2);
	}
	if (pool * rain > 0.01 && panes > 0) {
		vec3 eye = normalize(at - CAMERA_POSITION_WORLD);
		vec3 up = normalize(vec3(w.x * 0.05 * far + (n.x - 0.5) * 0.05, 1.0, w.y * 0.05 * far + (n.y - 0.5) * 0.05));
		vec3 ray = reflect(eye, up);
		vec3 sum = vec3(0.0);
		for (int i = 0; i < panes; i++) {
			float t = (pane_at[i].z - at.z) / ray.z;
			if (t <= 0.0 || ray.z * pane_at[i].w > 0.0) { continue; }
			vec2 q = (at + ray * t).xy - pane_at[i].xy;
			float soft = 0.05 + t * 0.022;
			sum += pane_glow[i].rgb * smoothstep(soft, -soft, abs(q.x) - abs(pane_at[i].w)) * smoothstep(soft * 2.0, -soft * 2.0, abs(q.y) - pane_glow[i].w) * smoothstep(16.0, 6.0, t);
		}
		float fresnel = 0.05 + 0.95 * pow(1.0 - clamp(dot(-eye, vec3(0.0, 1.0, 0.0)), 0.0, 1.0), 4.0);
		EMISSION = sum * fresnel * pool * 0.9;
	}
	ALBEDO = texture(albedo_tex, UV).rgb * tint * mix(1.0, 0.72, pool);
	ROUGHNESS = mix(r, 0.045, pool);
	SPECULAR = mix(0.5, 0.62, pool);
	NORMAL_MAP = vec3(mix(n.xy, vec2(0.5), pool) + vec2(w.x, -w.y) * 0.16 * pool * far * rain, 1.0);
}
