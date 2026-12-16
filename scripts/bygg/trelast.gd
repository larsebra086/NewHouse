## Trelast i norske standarddimensjoner og fasthet for konstruksjonsvirke C24.
##
## Verdiene er hentet fra NS-EN 338 (C24) og NS-EN 1995-1-1 (Eurokode 5).
## Regnestykkene i spillet er forenklede og erstatter ikke prosjektering.
class_name Trelast
extends RefCounted

## Vanlige dimensjoner i millimeter (tykkelse x høyde), slik de selges i Norge.
const DIMENSJONER: Array[Vector2i] = [
	Vector2i(36, 48), Vector2i(36, 73), Vector2i(48, 48), Vector2i(48, 73),
	Vector2i(48, 98), Vector2i(48, 148), Vector2i(48, 173), Vector2i(48, 198),
	Vector2i(48, 223), Vector2i(73, 73), Vector2i(98, 98),
]

# C24, karakteristiske verdier (NS-EN 338)
const F_M_K := 24.0e6 # bøyefasthet, Pa
const F_C0_K := 21.0e6 # trykkfasthet langs fibrene, Pa
const E_MIDDEL := 11.0e9 # elastisitetsmodul, middelverdi, Pa
const E_005 := 7.4e9 # elastisitetsmodul, 5 %-fraktil, Pa
const DENSITET := 420.0 # kg/m³, middelverdi

# Dimensjonering (Eurokode 5 med norsk tillegg): snø er korttidslast, klimaklasse 2 under tak.
const K_MOD := 0.9
const GAMMA_M := 1.25

## Karakteristiske verdier er 5 %-fraktiler. Et gjennomsnittlig bord tåler mer før det faktisk
## brekker. Med variasjonskoeffisient rundt 20 % er middelverdien ca. 1,5 ganger høyere.
const BRUDD_FAKTOR := 1.5

const TYNGDE := 9.81


static func navn(dim: Vector2i) -> String:
	return "%dx%d" % [dim.x, dim.y]


## Tverrsnittsareal i m².
static func areal(dim: Vector2i) -> float:
	return dim.x * 0.001 * dim.y * 0.001


## Treghetsmoment om sterk akse (bjelken står på høykant), m⁴.
static func treghetsmoment(dim: Vector2i) -> float:
	var b := dim.x * 0.001
	var h := dim.y * 0.001
	return b * h * h * h / 12.0


## Motstandsmoment om sterk akse, m³.
static func motstandsmoment(dim: Vector2i) -> float:
	var b := dim.x * 0.001
	var h := dim.y * 0.001
	return b * h * h / 6.0


## Egenvekt per meter, N/m.
static func egenvekt(dim: Vector2i) -> float:
	return areal(dim) * DENSITET * TYNGDE


## Bøyefasthet til dimensjonering (f_m,d), Pa.
static func f_m_d() -> float:
	return K_MOD * F_M_K / GAMMA_M


static func f_c_d() -> float:
	return K_MOD * F_C0_K / GAMMA_M


## Spenningen der et typisk bord brekker, Pa.
static func f_m_brudd() -> float:
	return F_M_K * BRUDD_FAKTOR


static func f_c_brudd() -> float:
	return F_C0_K * BRUDD_FAKTOR


## Knekkfaktor k_c etter Eurokode 5 (6.3.2) for en stender med knekklengde l_ef.
## Stenderen knekker om svak akse, så vi bruker den minste siden.
## Til dimensjonering brukes E_0,05. For faktisk brudd brukes middelverdiene.
static func knekkfaktor(dim: Vector2i, l_ef: float, for_brudd := false) -> float:
	var minste := mini(dim.x, dim.y) * 0.001
	var i := minste / sqrt(12.0)
	var slankhet := l_ef / i
	var f_c := F_C0_K * (BRUDD_FAKTOR if for_brudd else 1.0)
	var e := E_MIDDEL if for_brudd else E_005
	var rel := slankhet / PI * sqrt(f_c / e)
	if rel <= 0.3:
		return 1.0
	var k := 0.5 * (1.0 + 0.2 * (rel - 0.3) + rel * rel)
	return 1.0 / (k + sqrt(k * k - rel * rel))


## Snølast på tak (NS-EN 1991-1-3): formfaktor μ1 for pulttak og saltak.
static func formfaktor_sno(takvinkel_grader: float) -> float:
	if takvinkel_grader <= 30.0:
		return 0.8
	if takvinkel_grader >= 60.0:
		return 0.0
	return 0.8 * (60.0 - takvinkel_grader) / 30.0
