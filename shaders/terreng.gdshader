// Terrengskygger: høyden hentes fra høydekartet, fargen fra arealtypen (AR5) i hvert punkt.
shader_type spatial;

uniform sampler2D hoydekart : filter_linear, repeat_disable;
uniform sampler2D arealkart : filter_nearest, repeat_disable;
uniform float punkter_per_side = 2049.0;
uniform float avstand = 1.0;
uniform float dag = 200.0; // dag i året, styrer årstiden
// Planlagte endringer: høyde i meter og malt underlag (arealtype + 1, 0 = som i kartet).
uniform sampler2D plan_hoyde : filter_linear, repeat_disable;
uniform sampler2D plan_underlag : filter_nearest, repeat_disable;
uniform vec2 plan_min = vec2(-256.0, -256.0);
uniform float plan_storrelse = 512.0;
uniform bool bruk_plan = true;
uniform vec3 pensel = vec3(0.0, 0.0, 0.0); // x, z og radius for penselringen i terrengmodus

varying vec3 verdens_pos;

vec2 til_uv(vec2 xz) {
	float halv = (punkter_per_side - 1.0) * avstand * 0.5;
	return (xz / avstand + halv / avstand + 0.5) / punkter_per_side;
}

float plan_endring(vec2 xz) {
	vec2 q = xz - plan_min;
	if (!bruk_plan || q.x < -1.0 || q.y < -1.0 || q.x > plan_storrelse || q.y > plan_storrelse) return 0.0;
	return textureLod(plan_hoyde, (q + 0.5) / plan_storrelse, 0.0).r;
}

float hoyde(vec2 xz) {
	return textureLod(hoydekart, til_uv(xz), 0.0).r + plan_endring(xz);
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

// Hvor mye av året som er gått mellom to dager, 0 før og 1 etter.
float mellom(float fra, float til) {
	return smoothstep(fra, til, dag);
}

// Åker gjennom året: pløyd jord om våren, grønn spire, gult korn, stubb og pløying igjen om høsten.
vec3 aker(vec2 p, float v, float fin) {
	float rad = 0.5 + 0.5 * sin(dot(p, vec2(0.96, 0.28)) * 5.2);
	vec3 jord = mix(vec3(0.17, 0.12, 0.08), vec3(0.23, 0.17, 0.11), v);
	vec3 gronn = mix(vec3(0.09, 0.17, 0.04), vec3(0.14, 0.22, 0.06), v);
	vec3 moden = mix(vec3(0.42, 0.33, 0.14), vec3(0.50, 0.40, 0.19), v);
	vec3 stubb = mix(vec3(0.36, 0.30, 0.18), vec3(0.44, 0.37, 0.23), v);
	vec3 f = jord;
	f = mix(f, gronn, mellom(130.0, 165.0) * (0.85 + 0.15 * rad));
	f = mix(f, moden, mellom(200.0, 230.0));
	f = mix(f, stubb, mellom(240.0, 250.0));
	f = mix(f, jord, mellom(285.0, 305.0));
	return f * (0.95 + rad * 0.05 + fin * 0.06);
}

// Gress som gulner utenfor vekstsesongen.
vec3 gress(vec2 p, float v, float fin) {
	vec3 sommer = mix(vec3(0.10, 0.17, 0.05), vec3(0.17, 0.22, 0.07), v);
	vec3 vissent = mix(vec3(0.25, 0.22, 0.12), vec3(0.32, 0.28, 0.16), v);
	float vekst = mellom(125.0, 150.0) * (1.0 - mellom(275.0, 305.0));
	return mix(vissent, sommer, vekst) * (0.88 + fin * 0.18);
}

// Flere lag støy: store flekker, mellomstore tuer og fin tekstur.
float lag(vec2 p) {
	return stoy(p * 0.02) * 0.45 + stoy(p * 0.11) * 0.3 + stoy(p * 0.6) * 0.15 + stoy(p * 3.1) * 0.1;
}

// Farge for én arealtype. p er posisjon i meter for variasjon.
vec3 typefarge(int t, vec2 p) {
	float v = lag(p);
	float fin = stoy(p * 7.3);
	if (t == 0 || t == 1) return aker(p, v, fin);
	if (t == 2) return gress(p, v, fin) * 1.08;
	if (t == 3) return mix(vec3(0.05, 0.08, 0.035), vec3(0.10, 0.11, 0.06), v) * (0.85 + fin * 0.2);
	if (t == 4) return mix(vec3(0.24, 0.20, 0.11), vec3(0.16, 0.18, 0.09), v);
	if (t == 5) return mix(vec3(0.22, 0.21, 0.17), vec3(0.16, 0.18, 0.11), v);
	if (t == 6 || t == 9) return vec3(0.04, 0.07, 0.09);
	if (t == 7) {
		// Tun: grus med enkeltstein og spor, plen der det er lite kjøring.
		vec3 grus = mix(vec3(0.25, 0.23, 0.20), vec3(0.34, 0.32, 0.28), fin) * (0.9 + stoy(p * 0.4) * 0.15);
		grus *= 0.85 + 0.15 * step(0.25, stoy(p * 19.0));
		float andel = smoothstep(0.45, 0.62, stoy(p * 0.06) * 0.75 + stoy(p * 0.4) * 0.25);
		return mix(gress(p, v, fin), grus, andel);
	}
	if (t == 10) return gress(p, v, fin) * 1.05;
	if (t == 11) {
		vec3 grus = mix(vec3(0.25, 0.23, 0.20), vec3(0.34, 0.32, 0.28), fin) * (0.9 + stoy(p * 0.4) * 0.15);
		return grus * (0.85 + 0.15 * step(0.25, stoy(p * 19.0)));
	}
	if (t == 8) return mix(vec3(0.09, 0.09, 0.10), vec3(0.13, 0.13, 0.14), v) * (0.93 + fin * 0.1);
	return vec3(0.15, 0.2, 0.1);
}

int type_i(vec2 rute) {
	if (bruk_plan) {
		vec2 q = rute - (punkter_per_side - 1.0) * 0.5 - plan_min;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x < plan_storrelse && q.y < plan_storrelse) {
			int malt = int(round(textureLod(plan_underlag, (q + 0.5) / plan_storrelse, 0.0).r * 255.0));
			if (malt > 0) return malt - 1;
		}
	}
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
	farge = mix(farge, vec3(0.20, 0.15, 0.10), smoothstep(0.25, 0.5, helning));
	// Litt mørkere i forsenkninger der fukt samler seg.
	float rundt = (hoyde(p + vec2(6.0, 0.0)) + hoyde(p - vec2(6.0, 0.0)) + hoyde(p + vec2(0.0, 6.0)) + hoyde(p - vec2(0.0, 6.0))) * 0.25;
	farge *= 1.0 - clamp((rundt - hoyde(p)) * 0.25, 0.0, 0.15);
	// Snø fra desember til mars, først i flate partier og sist i bratte.
	float sno = max(1.0 - smoothstep(75.0, 105.0, dag), smoothstep(325.0, 345.0, dag));
	sno *= (1.0 - smoothstep(0.3, 0.55, helning)) * (0.85 + stoy(p * 0.3) * 0.15);
	farge = mix(farge, vec3(0.80, 0.82, 0.86), sno);
	// Penselring i terrengmodus.
	if (pensel.z > 0.0) {
		float d = abs(distance(p, pensel.xy) - pensel.z);
		float ring = 1.0 - smoothstep(0.08, 0.25 + pensel.z * 0.01, d);
		farge = mix(farge, vec3(1.0, 0.85, 0.25), ring);
		EMISSION = vec3(1.0, 0.8, 0.2) * ring * 0.6;
	}
	ALBEDO = farge;
	ROUGHNESS = mix(0.92, 0.6, sno);
	SPECULAR = 0.2;
}
