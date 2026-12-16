// Terrengskygger: høyden hentes fra høydekartet, fargen fra arealtypen (AR5) i hvert punkt.
shader_type spatial;

uniform sampler2D hoydekart : filter_linear, repeat_disable;
uniform sampler2D arealkart : filter_nearest, repeat_disable;
uniform float punkter_per_side = 2049.0;
uniform float avstand = 1.0;

varying vec3 verdens_pos;

vec2 til_uv(vec2 xz) {
	float halv = (punkter_per_side - 1.0) * avstand * 0.5;
	return (xz / avstand + halv / avstand + 0.5) / punkter_per_side;
}

float hoyde(vec2 xz) {
	return textureLod(hoydekart, til_uv(xz), 0.0).r;
}

float tilfeldig(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float stoy(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(tilfeldig(i), tilfeldig(i + vec2(1.0, 0.0)), u.x), mix(tilfeldig(i + vec2(0.0, 1.0)), tilfeldig(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Farge for én arealtype. p er posisjon i meter for variasjon.
vec3 typefarge(int t, vec2 p) {
	float v = stoy(p * 0.08) * 0.6 + stoy(p * 0.7) * 0.4;
	if (t == 0 || t == 1) {
		// Dyrket mark: korn i striper etter såmaskinen.
		float stripe = 0.5 + 0.5 * sin(p.x * 2.2 + p.y * 0.4);
		return mix(vec3(0.30, 0.38, 0.14), vec3(0.42, 0.44, 0.18), v * 0.7 + stripe * 0.15);
	}
	if (t == 2) return mix(vec3(0.24, 0.36, 0.14), vec3(0.32, 0.40, 0.17), v);
	if (t == 3) return mix(vec3(0.13, 0.17, 0.09), vec3(0.20, 0.22, 0.12), v);
	if (t == 4) return mix(vec3(0.38, 0.35, 0.22), vec3(0.30, 0.33, 0.18), v);
	if (t == 5) return mix(vec3(0.38, 0.38, 0.32), vec3(0.30, 0.34, 0.22), v);
	if (t == 6 || t == 9) return vec3(0.10, 0.18, 0.22);
	if (t == 7) return mix(vec3(0.22, 0.36, 0.13), vec3(0.42, 0.39, 0.33), smoothstep(0.55, 0.75, stoy(p * 0.15)));
	if (t == 8) return mix(vec3(0.22, 0.22, 0.23), vec3(0.27, 0.27, 0.28), v);
	return vec3(0.3, 0.4, 0.2);
}

int type_i(vec2 rute) {
	vec2 uv = (rute + 0.5) / punkter_per_side;
	return int(round(textureLod(arealkart, uv, 0.0).r * 255.0));
}

void vertex() {
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v.y = hoyde(v.xz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz;
	verdens_pos = v;
}

void fragment() {
	vec2 p = verdens_pos.xz;
	float e = avstand;
	float dx = hoyde(p + vec2(e, 0.0)) - hoyde(p - vec2(e, 0.0));
	float dz = hoyde(p + vec2(0.0, e)) - hoyde(p - vec2(0.0, e));
	vec3 n = normalize(vec3(-dx, 2.0 * e, -dz));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;

	// Bland fargene fra de fire nærmeste kartpunktene, så grensene blir myke.
	float halv = (punkter_per_side - 1.0) * 0.5;
	vec2 g = p / avstand + halv;
	vec2 i = floor(g);
	vec2 f = fract(g);
	vec3 a = typefarge(type_i(i), p);
	vec3 b = typefarge(type_i(i + vec2(1.0, 0.0)), p);
	vec3 c = typefarge(type_i(i + vec2(0.0, 1.0)), p);
	vec3 d = typefarge(type_i(i + vec2(1.0, 1.0)), p);
	vec3 farge = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);

	float helning = 1.0 - n.y;
	farge = mix(farge, vec3(0.33, 0.26, 0.17), smoothstep(0.25, 0.5, helning));
	ALBEDO = farge;
	ROUGHNESS = 0.95;
}
