// Terrengskygger: henter høyden fra høydekartet i hver hjørnepunkt og farger etter helning.
shader_type spatial;

uniform sampler2D hoydekart : filter_linear, repeat_disable;
uniform float punkter_per_side = 2049.0;
uniform float avstand = 1.0;
uniform vec3 gress_farge : source_color = vec3(0.20, 0.33, 0.12);
uniform vec3 tort_gress_farge : source_color = vec3(0.36, 0.40, 0.18);
uniform vec3 jord_farge : source_color = vec3(0.33, 0.26, 0.17);

varying vec3 verdens_pos;

vec2 til_uv(vec2 xz) {
	float halv = (punkter_per_side - 1.0) * avstand * 0.5;
	return (xz / avstand + halv / avstand + 0.5) / punkter_per_side;
}

float hoyde(vec2 xz) {
	return textureLod(hoydekart, til_uv(xz), 0.0).r;
}

float stoy(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(12.9898, 78.233))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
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
	float helning = 1.0 - n.y;
	float variasjon = stoy(p * 0.05) * 0.6 + stoy(p * 0.4) * 0.4;
	vec3 farge = mix(gress_farge, tort_gress_farge, variasjon * 0.7);
	farge = mix(farge, jord_farge, smoothstep(0.12, 0.35, helning));
	ALBEDO = farge;
	ROUGHNESS = 0.95;
}
