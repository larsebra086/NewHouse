## Vedboden som konstruksjon: hvilke deler som er bygget, med hvilke dimensjoner, og hva som
## skjer når snøen legger seg på taket.
##
## Boden er 3,0 m bred og 2,0 m dyp med pulttak. Den står på seks betongpilarer, tre foran og tre bak.
##
##   tak (taktro og takpapp)
##   sperrer på tvers, fra rem foran til rem bak
##   rem foran og bak (bærebjelker)
##   stendere, tre foran og tre bak
##   svill foran og bak
##   fundamenter, tre foran og tre bak
##
## Lasten går den veien: snø → tak → sperrer → rem → stendere → svill → fundament → bakken.
## Står et fundament for lavt, får stenderen over det ingen last, og remmen må spenne dobbelt så langt.
class_name VedbodModell
extends RefCounted

const BREDDE := 3.0
const DYBDE := 2.0
const OVERHENG := 0.3
const FUNDAMENT_X: Array[float] = [-1.4, 0.0, 1.4]
const RAD_Z: Array[float] = [1.0, -1.0] # rad 0 er foran (høy side), rad 1 er bak
const FUNDAMENT_HOYDE := 0.20 # betongpilaren stikker 20 cm over bakken
const STENDER_LENGDE: Array[float] = [2.10, 1.80] # foran, bak
const TAK_EGENVEKT := 250.0 # N/m², taktro og takpapp
const FUNDAMENT_STIVHET := 2.0e8 # N/m
const SPERR_OPPLEGG_STIVHET := 1.0e9 # N/m
const TAKTRO_MAKS_SPENN := 1.3 # m. Taktroa raser hvis det blir lenger enn dette mellom hele sperrer.
const LOS_DEL_TALER := 300.0 # N/m². Mer last enn dette, så glir en løs del av.

const TYPER: Array[String] = ["fundament", "svill", "stender", "rem", "sperr", "tak"]
const NAVN := {
	"fundament": "Fundament", "svill": "Svill", "stender": "Stender",
	"rem": "Rem", "sperr": "Sperr", "tak": "Tak",
}
const SLAG_FOR_FESTET := 3

var dim := {
	"svill": Vector2i(48, 148),
	"stender": Vector2i(98, 98),
	"rem": Vector2i(48, 198),
	"sperr": Vector2i(48, 148),
}
## Senteravstand mellom sperrene, m.
var cc := 0.6

## Hvor mye hvert fundament står over (+) eller under (−) riktig høyde, m.
var fundament_avvik: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Hvor mye for lang (+) eller kort (−) hver stender er kappet, m.
var stender_avvik: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

## Hver del: {type, nr, plassert, slag, intakt, grunn, dim}
var deler := {}


func _init() -> void:
	_lag_deler()


func _lag_deler() -> void:
	deler.clear()
	for i in 6:
		_ny_del("fundament", i)
		_ny_del("stender", i)
	for i in 2:
		_ny_del("svill", i)
		_ny_del("rem", i)
	for i in sperr_posisjoner().size():
		_ny_del("sperr", i)
	_ny_del("tak", 0)


func _ny_del(type: String, nr: int) -> void:
	deler[del_id(type, nr)] = {
		"type": type, "nr": nr, "plassert": false, "slag": 0, "intakt": true, "grunn": "",
		"dim": dim.get(type, Vector2i.ZERO),
	}


static func del_id(type: String, nr: int) -> String:
	return "%s_%d" % [type, nr]


## Bytter senteravstand på sperrene. Gjøres før sperrene legges.
func sett_cc(ny: float) -> void:
	cc = ny
	for id in deler.keys():
		if deler[id].type == "sperr":
			deler.erase(id)
	for i in sperr_posisjoner().size():
		_ny_del("sperr", i)


## Hvor langs boden (x) sperrene ligger. Endesperrene ligger i flukt med enden av remmen.
func sperr_posisjoner() -> Array[float]:
	var halv := BREDDE / 2.0 - 0.024
	var felt := ceili(2.0 * halv / cc - 1e-6)
	var ut: Array[float] = []
	for i in felt + 1:
		ut.append(lerpf(-halv, halv, float(i) / felt))
	return ut


func antall(type: String) -> int:
	var n := 0
	for d in deler.values():
		if d.type == type:
			n += 1
	return n


func plasser(type: String, nr: int) -> void:
	var d: Dictionary = deler[del_id(type, nr)]
	d.plassert = true
	d.intakt = true
	d.grunn = ""
	d.dim = dim.get(type, Vector2i.ZERO)
	# Betong trenger ingen spiker.
	d.slag = SLAG_FOR_FESTET if type == "fundament" else 0


## Ett slag med hammeren. Gir true når delen er ferdig spikret.
func slag(type: String, nr: int) -> bool:
	var d: Dictionary = deler[del_id(type, nr)]
	if d.plassert:
		d.slag = mini(d.slag + 1, SLAG_FOR_FESTET)
	return d.slag >= SLAG_FOR_FESTET


func er_festet(id: String) -> bool:
	return deler[id].slag >= SLAG_FOR_FESTET


func alle_plassert(type: String) -> bool:
	for d in deler.values():
		if d.type == type and not d.plassert:
			return false
	return true


func alle_festet(type: String) -> bool:
	for d in deler.values():
		if d.type == type and d.slag < SLAG_FOR_FESTET:
			return false
	return true


## Gjør alle deler hele igjen, for eksempel etter en vinter.
func reparer() -> void:
	for d in deler.values():
		d.intakt = true
		d.grunn = ""


## En del er med og bærer når den er plassert og ikke har knekt eller falt ned.
func barer(id: String) -> bool:
	if not deler.has(id):
		return false
	var d: Dictionary = deler[id]
	return d.plassert and d.intakt


## Taket har ikke helt samme vinkel som tegningen hvis fundamentene står skjevt, men nok til snølasten.
func takvinkel() -> float:
	return rad_to_deg(atan((STENDER_LENGDE[0] - STENDER_LENGDE[1]) / DYBDE))


## Lastfaktor til dimensjonering: 1,2 for egenvekt og 1,5 for snø.
func lastfaktor(sno_tak: float) -> float:
	var g := TAK_EGENVEKT + 100.0
	return (1.2 * g + 1.5 * sno_tak) / (g + sno_tak)


## Belaster boden med snø (karakteristisk snølast på mark, N/m²). Deler som ikke tåler lasten
## knekker, og lasten går videre til de som er igjen. Gir resultatet etter at alt har satt seg,
## og en liste over hva som gikk i stykker denne gangen.
func belast(sno_mark: float) -> Dictionary:
	var nye_brudd: Array[Dictionary] = []
	var res := {}
	for runde in 30:
		res = analyser(sno_mark)
		var brudd := _finn_brudd(res, sno_mark)
		if brudd.is_empty():
			break
		for b in brudd:
			var d: Dictionary = deler[b.id]
			d.intakt = false
			d.grunn = b.grunn
			nye_brudd.append(b)
	res["nye_brudd"] = nye_brudd
	return res


func _finn_brudd(res: Dictionary, sno_mark: float) -> Array[Dictionary]:
	var ut: Array[Dictionary] = []
	var last_pa_tak := sno_mark * Trelast.formfaktor_sno(takvinkel()) + TAK_EGENVEKT
	for id in res.deler.keys():
		var r: Dictionary = res.deler[id]
		var d: Dictionary = deler[id]
		if not barer(id):
			continue
		if d.type != "fundament" and not er_festet(id) and last_pa_tak > LOS_DEL_TALER and barer("tak_0"):
			ut.append({"id": id, "grunn": "var ikke spikret og gled av"})
		elif r.get("falt", false):
			ut.append({"id": id, "grunn": "mistet det den hvilte på og falt ned"})
		elif r.get("utn_brudd", 0.0) > 1.0:
			var hva := "knakk ut" if d.type == "stender" else "knakk"
			ut.append({"id": id, "grunn": hva})
	if barer("tak_0") and ut.is_empty() and _taktro_spenn() > TAKTRO_MAKS_SPENN:
		ut.append({"id": "tak_0", "grunn": "fikk for langt mellom sperrene og raste ned"})
	# Bare de verste først, så lasten rekker å fordele seg før neste del vurderes.
	if ut.size() > 1:
		var los := ut.filter(func(b): return b.grunn.begins_with("var ikke"))
		if not los.is_empty():
			return los
		ut.sort_custom(func(a, b): return res.deler[a.id].get("utn_brudd", 9.0) > res.deler[b.id].get("utn_brudd", 9.0))
		return [ut[0]]
	return ut


## Lengste avstand taktroa må spenne mellom to hele sperrer, m.
func _taktro_spenn() -> float:
	var xs: Array[float] = []
	var pos := sperr_posisjoner()
	for i in pos.size():
		if barer(del_id("sperr", i)):
			xs.append(pos[i])
	if xs.size() < 2:
		return BREDDE
	# Taket stikker litt utenfor endesperrene, så en manglende endesperr gir et langt utheng.
	var lengst := maxf(xs[0] - pos[0], pos[pos.size() - 1] - xs[xs.size() - 1]) * 2.0
	for i in xs.size() - 1:
		lengst = maxf(lengst, xs[i + 1] - xs[i])
	return lengst


## Regner gjennom hele boden for en gitt snølast på mark (N/m²) uten å endre noe.
func analyser(sno_mark: float) -> Dictionary:
	var res := {"deler": {}, "bjelker": {}, "helning": [0.0, 0.0], "sno_tak": 0.0}
	for id in deler.keys():
		res.deler[id] = {}

	var tak_pa := barer("tak_0")
	var sno_tak := sno_mark * Trelast.formfaktor_sno(takvinkel()) if tak_pa else 0.0
	var flatelast := (sno_tak + TAK_EGENVEKT) if tak_pa else 0.0
	var gamma := lastfaktor(sno_tak)
	res.sno_tak = sno_tak
	res.lastfaktor = gamma

	# 1. Sperrene, hver for seg. Reaksjonene blir punktlaster på remmene.
	var xs := sperr_posisjoner()
	var rem_laster := [[], []]
	for i in xs.size():
		var id := del_id("sperr", i)
		if not barer(id):
			continue
		var d: Dictionary = deler[id]
		var bredde := _sperr_bredde(i, xs)
		var q := flatelast * bredde + Trelast.egenvekt(d.dim)
		var sys := Bjelkesystem.new(-DYBDE / 2.0 - OVERHENG, DYBDE / 2.0 + OVERHENG, 0.1)
		var b := sys.legg_til_bjelke(Trelast.E_MIDDEL * Trelast.treghetsmoment(d.dim), q)
		var st := [-1, -1]
		for rad in 2:
			if barer(del_id("rem", rad)):
				st[rad] = sys.stotte(b, RAD_Z[rad], 0.0, SPERR_OPPLEGG_STIVHET)
		sys.los()
		var r := _bjelkeresultat(sys, b, d.dim, gamma, DYBDE)
		res.deler[id] = r
		res.bjelker[id] = {"s": sys.noder(), "v": sys.forskyvninger(b)}
		for rad in 2:
			if st[rad] >= 0:
				rem_laster[rad].append([xs[i], sys.kraft(st[rad])])

	# 2. Hver rad: rem, stendere, svill og fundamenter løses sammen.
	for rad in 2:
		_analyser_rad(rad, rem_laster[rad], gamma, res)
	return res


func _sperr_bredde(i: int, xs: Array[float]) -> float:
	var venstre := (xs[i] - xs[i - 1]) / 2.0 if i > 0 else 0.024
	var hoyre := (xs[i + 1] - xs[i]) / 2.0 if i < xs.size() - 1 else 0.024
	return venstre + hoyre


func _analyser_rad(rad: int, laster: Array, gamma: float, res: Dictionary) -> void:
	var rem_id := del_id("rem", rad)
	var svill_id := del_id("svill", rad)
	if not barer(svill_id):
		# Uten svill har stenderne og remmen ingenting å stå på.
		for id in [rem_id, del_id("stender", rad * 3), del_id("stender", rad * 3 + 1), del_id("stender", rad * 3 + 2)]:
			if barer(id):
				res.deler[id] = {"falt": true}
		return
	var sys := Bjelkesystem.new(-BREDDE / 2.0, BREDDE / 2.0, 0.1)
	var svill_dim: Vector2i = deler[svill_id].dim
	var svill := sys.legg_til_bjelke(Trelast.E_MIDDEL * Trelast.treghetsmoment(svill_dim), Trelast.egenvekt(svill_dim))
	var rem := -1
	if barer(rem_id):
		var rem_dim: Vector2i = deler[rem_id].dim
		rem = sys.legg_til_bjelke(Trelast.E_MIDDEL * Trelast.treghetsmoment(rem_dim), Trelast.egenvekt(rem_dim))
		for l in laster:
			sys.punktlast(rem, l[0], l[1])
	var fundamenter := []
	var stendere := []
	for k in 3:
		var nr := rad * 3 + k
		var x := FUNDAMENT_X[k]
		fundamenter.append(sys.stotte(svill, x, fundament_avvik[nr], FUNDAMENT_STIVHET) if barer(del_id("fundament", nr)) else -1)
		var st_id := del_id("stender", nr)
		if rem >= 0 and barer(st_id):
			var st_dim: Vector2i = deler[st_id].dim
			var k_akse := Trelast.E_MIDDEL * Trelast.areal(st_dim) / STENDER_LENGDE[rad]
			# Stenderen tar også egenvekten sin, som en liten last på svillen.
			sys.punktlast(svill, x, Trelast.egenvekt(st_dim) * STENDER_LENGDE[rad])
			stendere.append(sys.kobling(rem, svill, x, k_akse, stender_avvik[nr]))
		else:
			stendere.append(-1)
	sys.los()

	# Hvor skjevt svillen ligger bestemmer hvor mye stenderne heller.
	var helning := (sys.forskyvning(svill, FUNDAMENT_X[2]) - sys.forskyvning(svill, FUNDAMENT_X[0])) / (FUNDAMENT_X[2] - FUNDAMENT_X[0])
	if sys.har_falt(svill):
		helning = 0.0
	res.helning[rad] = helning

	res.deler[svill_id] = _bjelkeresultat(sys, svill, svill_dim, gamma, _lengste_felt(sys, fundamenter))
	res.bjelker[svill_id] = {"s": sys.noder(), "v": sys.forskyvninger(svill)}
	if rem >= 0:
		res.deler[rem_id] = _bjelkeresultat(sys, rem, deler[rem_id].dim, gamma, _lengste_felt(sys, stendere))
		res.bjelker[rem_id] = {"s": sys.noder(), "v": sys.forskyvninger(rem)}

	for k in 3:
		var nr := rad * 3 + k
		var f: int = fundamenter[k]
		if f >= 0:
			res.deler[del_id("fundament", nr)] = {
				"kraft": sys.kraft(f), "glipe_mm": sys.glipe(f) * 1000.0, "barer": sys.er_aktiv(f),
			}
		var s: int = stendere[k]
		if s >= 0:
			var st_dim: Vector2i = deler[del_id("stender", nr)].dim
			res.deler[del_id("stender", nr)] = _stenderresultat(sys.kraft(s), st_dim, STENDER_LENGDE[rad], helning, gamma)
			res.deler[del_id("stender", nr)]["glipe_mm"] = sys.glipe(s) * 1000.0
			res.deler[del_id("stender", nr)]["barer"] = sys.er_aktiv(s)


## Lengste avstand mellom to støtter som faktisk bærer, m.
func _lengste_felt(sys: Bjelkesystem, stotter: Array) -> float:
	var xs: Array[float] = []
	for k in stotter.size():
		if stotter[k] >= 0 and sys.er_aktiv(stotter[k]):
			xs.append(FUNDAMENT_X[k])
	if xs.size() < 2:
		return BREDDE
	var lengst := 0.0
	for i in xs.size() - 1:
		lengst = maxf(lengst, xs[i + 1] - xs[i])
	return lengst


func _bjelkeresultat(sys: Bjelkesystem, b: int, d: Vector2i, gamma: float, spenn: float) -> Dictionary:
	var m := sys.maks_moment(b)
	var sigma := m / Trelast.motstandsmoment(d)
	var nedb := sys.nedboyning(b)
	return {
		"moment": m,
		"spenning": sigma,
		"utn_dim": sigma * gamma / Trelast.f_m_d(),
		"utn_brudd": sigma / Trelast.f_m_brudd(),
		"nedb_mm": nedb * 1000.0,
		"grense_mm": spenn / 200.0 * 1000.0,
		"falt": sys.har_falt(b),
	}


## Stenderen får trykk fra remmen. Heller den, gir trykket også et bøyemoment (N · e).
func _stenderresultat(n: float, d: Vector2i, l: float, helning: float, gamma: float) -> Dictionary:
	var a := Trelast.areal(d)
	var e := absf(helning) * l
	var b := mini(d.x, d.y) * 0.001
	var h := maxi(d.x, d.y) * 0.001
	var w_svak := h * b * b / 6.0
	var sigma_c := n / a
	var sigma_m := n * e / w_svak
	var kc_dim := Trelast.knekkfaktor(d, l, false)
	var kc_brudd := Trelast.knekkfaktor(d, l, true)
	return {
		"kraft": n,
		"utn_dim": gamma * (sigma_c / (kc_dim * Trelast.f_c_d()) + sigma_m / Trelast.f_m_d()),
		"utn_brudd": sigma_c / (kc_brudd * Trelast.f_c_brudd()) + sigma_m / Trelast.f_m_brudd(),
		"helning_mm_per_m": helning * 1000.0,
	}
