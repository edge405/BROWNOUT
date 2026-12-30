shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A long wet body bent along a line of points, with what it swallowed shining through its belly.
// Mesh space: x and y in radii around the line, z in metres along it. UV.x goes round, UV.y goes from head to tail.
// COLOR.r is fin, COLOR.g is the inside of the mouth, COLOR.b is bone, COLOR.a how far out on a fin.
const int MOST = 24;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool rigid = false;
uniform int links = 2;
uniform vec4 spine[MOST];           // place and radius
uniform vec3 side[MOST];
uniform float flap = 0.0;
uniform float spread = 1.0;
uniform vec3 back : source_color = vec3(0.10, 0.19, 0.21);
uniform vec3 under : source_color = vec3(0.50, 0.50, 0.44);
uniform vec3 fin : source_color = vec3(0.30, 0.31, 0.30);
uniform vec3 light : source_color = vec3(1.0, 0.56, 0.20);
uniform vec2 scales = vec2(26.0, 120.0);
uniform float glow_at = 0.5;
uniform float glow = 0.0;
uniform float hurt = 0.0;
uniform float gone = 0.0;
varying vec3 v_round;
varying vec3 v_along;
varying float v_low;                // 1 on the underside

vec3 knot(int i) { return spine[clamp(i, 0, links - 1)].xyz; }

void vertex() {
	vec3 around = vec3(-NORMAL.y, NORMAL.x, 0.0);
	v_low = smoothstep(0.15, 0.75, -NORMAL.y);
	if (rigid) {
		v_round = normalize((MODELVIEW_MATRIX * vec4(around + vec3(1e-4), 0.0)).xyz);
		v_along = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	} else {
		float at = clamp(UV.y, 0.0, 1.0) * float(links - 1);
		int i = min(int(at), links - 2);
		float f = at - float(i);
		vec3 a = knot(i - 1), b = knot(i), c = knot(i + 1), d = knot(i + 2);
		vec3 p = 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - 3.0 * c + d - a) * f * f * f);
		vec3 along = normalize(0.5 * ((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * f + 3.0 * (3.0 * b - 3.0 * c + d - a) * f * f) + vec3(1e-5));
		float r = mix(spine[i].w, spine[i + 1].w, f);
		vec3 s = mix(side[i], side[i + 1], f);
		s = normalize(s - along * dot(s, along));
		vec3 u = cross(s, along);
		vec3 v = VERTEX;
		if (COLOR.r > 0.5 && abs(v.x) > 1.0) {
			float far = abs(v.x) - 1.0;
			v.y += far * (flap + 0.55 * (1.0 - spread));
			v.x = sign(v.x) * (1.0 + far * mix(0.35, 1.0, spread));
			v.z += far * 0.16 * (1.0 - spread);
		}
		VERTEX = p + (s * v.x + u * v.y) * r + along * v.z;
		NORMAL = normalize(s * NORMAL.x + u * NORMAL.y + along * NORMAL.z);
		v_round = normalize((VIEW_MATRIX * vec4(s * around.x + u * around.y + vec3(1e-4), 0.0)).xyz);
		v_along = normalize((VIEW_MATRIX * vec4(along, 0.0)).xyz);
	}
}

void fragment() {
	float n = texture(noise_tex, UV * vec2(3.0, 9.0)).r;
	float drift = texture(noise_tex, UV * vec2(1.0, 4.0) + vec2(TIME * 0.05, -TIME * 0.09)).r;
	if (gone > 0.0) {
		float burn = texture(noise_tex, UV * vec2(2.0, 6.0)).r * 0.55 + 0.25;
		if (burn < gone) { discard; }
		EMISSION += light * 5.0 * smoothstep(0.10, 0.0, burn - gone);
	}
	float finny = COLOR.r, mouth = COLOR.g, bone = COLOR.b;
	// Scales: rows of shingles, each a little proud at its lower edge.
	vec2 g = UV * scales;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 q = fract(g) - vec2(0.5, 0.0);
	float shingle = 1.0 - smoothstep(0.30, 0.52, length(q * vec2(1.0, 0.62)));
	float cell = texture(noise_tex, floor(g) * 0.071).g;
	float plain = clamp(finny + mouth + bone, 0.0, 1.0);
	vec3 skin = back * (0.45 + 0.75 * cell) * (0.42 + 0.75 * shingle) * (0.6 + 0.8 * n);
	skin *= mix(1.0, 0.45, smoothstep(0.45, 0.75, texture(noise_tex, UV * vec2(2.0, 5.0) + 0.4).g));
	float plate = 0.55 + 0.45 * smoothstep(0.0, 0.25, abs(fract(UV.y * scales.y * 0.42) - 0.5));
	vec3 belly = under * plate * (0.55 + 0.6 * n);
	vec3 c = mix(skin, belly, v_low);
	float ray = pow(0.5 + 0.5 * cos(UV.x * 108.0), 3.0);
	float worn = texture(noise_tex, UV * vec2(4.0, 1.0) + vec2(0.0, COLOR.a * 0.55)).r;
	float fray = texture(noise_tex, vec2(UV.x * 5.0 + UV.y * 7.0, COLOR.a * 0.35)).b;
	if (finny > 0.5 && !(gone > 0.0) && COLOR.a - 0.42 > fray * 0.95) { discard; }
	c = mix(c, fin * mix(vec3(1.0), vec3(0.55, 0.62, 0.70), COLOR.a) * (0.18 + 0.75 * worn * worn + 0.5 * ray), finny);
	c = mix(c, vec3(0.42, 0.06, 0.07) * (0.5 + 0.8 * n), mouth);
	c = mix(c, vec3(0.42, 0.37, 0.27) * (0.6 + 0.5 * n), bone);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.30 + 0.30 * (1.0 - shingle), 0.42, v_low), 0.55, finny);
	ROUGHNESS = mix(ROUGHNESS, 0.22, mouth);
	SPECULAR = 0.55;
	BACKLIGHT = fin * 0.5 * finny;
	vec3 view_n = FRONT_FACING ? NORMAL : -NORMAL;
	float bump = (1.0 - plain) * (1.0 - v_low);
	NORMAL = normalize(view_n + (v_round * q.x * 0.55 + v_along * (q.y - 0.4) * 0.45) * bump * shingle);
	// The light in it: strongest where the skin is thin, moving as if something were still turning over in there.
	float near = exp(-pow((UV.y - glow_at) * 11.0, 2.0)) * (1.0 - finny);
	float seams = mix(1.0 - 0.75 * shingle, 1.0, v_low);
	if (!rigid && near > 0.01) {
		// Not one light but all of them: bulbs, lamps and windows, turning over each other under the scales.
		float bulbs = 0.0;
		for (int k = 0; k < 2; k++) {
			vec2 w = UV * vec2(6.0, 46.0) * (1.0 + 0.6 * float(k)) + vec2(TIME * 0.11, TIME * (0.16 - 0.27 * float(k)));
			vec2 id = floor(w);
			float h = fract(sin(dot(id, vec2(12.99, 78.23)) + float(k) * 4.0) * 43758.5);
			vec2 o = fract(w) - 0.5 - 0.22 * vec2(sin(h * 40.0 + TIME), cos(h * 23.0 + TIME * 0.8));
			bulbs += step(0.42, h) * (exp(-dot(o, o) * 34.0) * 2.6 + exp(-dot(o, o) * 7.0) * 0.45) * (0.6 + 0.4 * sin(TIME * (2.0 + h * 5.0) + h * 30.0));
		}
		EMISSION += light * glow * near * (0.10 + 0.45 * drift * drift + bulbs) * mix(0.22, 1.0, seams);
	}
	EMISSION += vec3(1.0, 0.72, 0.5) * hurt * (0.05 + (rigid ? 0.0 : 0.30 * near));
}
