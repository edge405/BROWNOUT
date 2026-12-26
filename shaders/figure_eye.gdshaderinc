// UV is the position on the ball seen from the front.
uniform vec3 iris : source_color = vec3(0.13, 0.065, 0.032);
uniform float glow = 0.0;
uniform float cloud : hint_range(0.0, 1.0) = 0.0;  // milky, blind
uniform float blood : hint_range(0.0, 1.0) = 0.15;
uniform float pupil = 0.17;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
#ifdef FADE
#include "res://shaders/fade.gdshaderinc"
#endif
#ifdef FADE
void vertex() { spot = VERTEX; }
#endif
void fragment() {
#ifdef FADE
	if (veil(FRAGCOORD.xy, noise_tex) < 0.0) { discard; }
#endif
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	vec3 white = mix(vec3(0.70, 0.66, 0.60), vec3(0.50, 0.30, 0.25), smoothstep(0.55, 1.0, r));
	float vein = smoothstep(0.53, 0.60, texture(noise_tex, vec2(a * 1.4, r * 0.35)).r) * smoothstep(0.45, 0.9, r);
	white = mix(white, vec3(0.50, 0.07, 0.05), vein * (0.25 + blood));
	float fibre = 0.55 + 0.9 * texture(noise_tex, vec2(a * 2.2, r * 0.25)).g;
	vec3 ring = iris * fibre * (0.75 + 0.9 * smoothstep(0.42, 0.24, r));
	vec3 c = mix(white, ring, smoothstep(0.50, 0.455, r));
	c *= mix(1.0, 0.35, smoothstep(0.52, 0.47, r) * smoothstep(0.38, 0.46, r));
	c = mix(c, vec3(0.003), smoothstep(pupil + 0.025, pupil, r));
	c = mix(c, vec3(0.52, 0.55, 0.54), cloud * smoothstep(0.52, 0.42, r) * 0.85);
	ALBEDO = c * smoothstep(0.95, 0.15, p.y) ;
	ROUGHNESS = 0.04; SPECULAR = 0.75;
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.4;
	EMISSION = mix(iris * 2.5, vec3(0.8, 0.82, 0.70), smoothstep(0.30, 0.10, r)) * smoothstep(0.52, 0.3, r) * glow;
#ifdef FADE
	EMISSION += ALBEDO * vec3(0.62, 0.82, 1.0) * cold * (0.30 + 1.3 * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0));
#endif
}
