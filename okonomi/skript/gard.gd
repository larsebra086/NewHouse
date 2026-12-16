## Hele gårdsbruket som bedrift: jorder, maskiner, bygg, lån, bankkonto og regnskap.
## Tiden går én måned om gangen, og hver måned har sitt arbeid, slik et kornår på
## Hedmarken faktisk går: innkjøp i mars, pløying og såing i april og mai,
## sprøyting i juni, tresking i august og september, tilskuddssøknad i oktober
## og utbetaling i februar året etter.
##
## Andre deler av spillet kobler seg til via de offentlige funksjonene under
## «Grensesnitt for resten av spillet».
class_name Gard
extends RefCounted

signal endret
signal melding(tekst: String)

const MAANEDER := ["januar", "februar", "mars", "april", "mai", "juni", "juli", "august", "september", "oktober", "november", "desember"]
const VAARKORN_TRESKES := {"bygg": 8, "havre": 8, "hvete": 9}

var data: OkonomiData
var navn := "Nyhus gård"
var aar := 2027
var maaned := 1
var bank := 0.0
var tilskudd_til_gode := 0.0
var verdi_jord_og_bygninger := 0.0
var skifter: Array[Dictionary] = []
var maskiner: Array[Dictionary] = []
var bygg: Array[Dictionary] = []
var lan: Array[Lan] = []
var regnskap := Regnskap.new()
var logg: Array[String] = []
var egne_timer := {} ## aar -> maskintimer du har kjørt selv
var rng := RandomNumberGenerator.new()
var vaer := 1.0 ## vekstforholdene i år, 1.0 er et normalår
var pris_faktor := {} ## vekst -> prisvariasjon i år


static func ny(p_data: OkonomiData = null, seed_verdi := 0) -> Gard:
	var g := Gard.new()
	g.data = p_data if p_data else OkonomiData.last()
	if seed_verdi != 0:
		g.rng.seed = seed_verdi
	else:
		g.rng.randomize()
	g._start_fra_data()
	return g


func _start_fra_data() -> void:
	var d := data.gard
	navn = d.get("navn", "Nyhus gård")
	aar = int(d.get("startaar", 2027))
	maaned = 1
	bank = float(d.get("bank", 0.0))
	verdi_jord_og_bygninger = float(d.get("verdi_jord_og_bygninger", 0.0))
	for s in d.get("skifter", []):
		var sk: Dictionary = s.duplicate()
		sk["plying"] = "vaar"
		sk["hostplydd"] = false
		sk["saadd"] = ""
		sk["avling_kg_daa"] = 0.0
		skifter.append(sk)
	for id in d.get("maskiner", []):
		var m := _ny_maskin(id)
		m.bokfort = m.kjopspris * 0.6 # maskinene på gården er ikke nye
		m.kjopt_aar = aar - 4
		maskiner.append(m)
	for id in d.get("bygg", []):
		bygg.append(_nytt_bygg(id))
	for l in d.get("lan", []):
		lan.append(Lan.fra_dict(l))
	_nytt_aar_vaer()
	_si("Velkommen til %s. Året er %d, og det er tid for å planlegge sesongen." % [navn, aar])


# ---------------------------------------------------------------------------
# Grensesnitt for resten av spillet
# ---------------------------------------------------------------------------

## Kall når spilleren har kjørt en maskin selv i spillet. Trekker diesel og
## vedlikehold. type er f.eks. "traktor" eller "skurtresker".
func bruk_maskin(type: String, timer: float, tekst := "") -> bool:
	var m := eid_maskin(type)
	if m.is_empty():
		return false
	var liste: Array[Dictionary] = [m]
	_maskintimer(liste, timer, tekst if tekst else "Kjøring med " + m.navn)
	endret.emit()
	return true


## Kjøp av noe som ikke har egen funksjon, f.eks. materialer til et bygg.
## Returnerer tom tekst hvis kjøpet gikk, ellers grunnen til at det ikke gikk.
func kjop(tekst: String, belop: float, konto := "materialer") -> String:
	if not kan_betale(belop):
		return "Du har ikke råd til %s (%s)." % [tekst, kr(belop)]
	_post(konto, -belop, tekst)
	endret.emit()
	return ""


## Inntekt fra noe som ikke har egen funksjon, f.eks. et oppdrag for naboen.
func inntekt(tekst: String, belop: float, konto := "annen_inntekt") -> void:
	_post(konto, belop, tekst)
	endret.emit()


func kan_betale(belop: float) -> bool:
	return bank - belop >= -float(data.priser.kassekreditt_ramme)


func eid_maskin(type: String) -> Dictionary:
	var best := {}
	for m in maskiner:
		if m.type == type and (best.is_empty() or m.kjopspris > best.kjopspris):
			best = m
	return best


func har_bygg(id: String) -> bool:
	return bygg.any(func(b): return b.def == id)


# ---------------------------------------------------------------------------
# Tiden går
# ---------------------------------------------------------------------------

func dato_tekst() -> String:
	return "%s %d" % [MAANEDER[maaned - 1].capitalize(), aar]


## Kort tekst om hva som skjer denne måneden når du trykker «Neste måned».
func plan_denne_maaneden() -> String:
	match maaned:
		1: return "Forsikringen for året betales."
		2: return "Tilskuddet for i fjor blir utbetalt (%s)." % kr(tilskudd_til_gode)
		3: return "Du kjøper såkorn, gjødsel og plantevern etter planen for jordene. Etter dette kan ikke vekstene endres i år."
		4: return "Vårpløying av jorder som ikke ble pløyd i høst."
		5: return "Harving og såing."
		6: return "Sprøyting mot ugras. Lånene har termin."
		7: return "Kornet vokser. Du ser hvordan året ligger an."
		8: return "Tresking av bygg og havre, og kornet selges."
		9: return "Tresking av hvete, og kornet selges."
		10: return "Søknad om produksjonstilskudd. Høstpløying der du har valgt det."
		11: return "Jordleie betales, og grøfter og jord vedlikeholdes."
		12: return "Lånene har termin. Avskrivninger og årsoppgjør."
	return ""


func neste_maaned() -> void:
	var p := data.priser
	_post("strom_admin", -float(p.strom_og_admin_kr_aar) / 12.0, "Strøm, telefon og regnskapsfører")
	match maaned:
		1: _januar()
		2: _februar()
		3: _mars()
		4: _april()
		5: _mai()
		6: _juni()
		7: _juli()
		8: _host(8)
		9: _host(9)
		10: _oktober()
		11: _november()
		12: _desember()
	_bankrenter()
	maaned += 1
	if maaned > 12:
		maaned = 1
		aar += 1
		_nytt_aar_vaer()
		_si("Godt nytt år! %d starter med %s på konto." % [aar, kr(bank)])
	if bank < -float(p.kassekreditt_ramme):
		_si("ADVARSEL: Kassekreditten er sprukket. Banken krever at du selger noe eller tar opp lån.")
	endret.emit()


func spol_til_nyttaar() -> void:
	var start := aar
	while aar == start:
		neste_maaned()


func _januar() -> void:
	var daa := totalt_areal()
	_post("forsikring", -daa * float(data.priser.forsikring_kr_daa), "Forsikring av maskiner, bygg og avling")


func _februar() -> void:
	if tilskudd_til_gode > 0.0:
		bank += tilskudd_til_gode
		_si("Produksjonstilskuddet for i fjor er utbetalt: %s." % kr(tilskudd_til_gode))
		tilskudd_til_gode = 0.0


func _mars() -> void:
	var gjodsel_rabatt := 0.96 if har_bygg("gjodsellager") else 1.0
	for sk in skifter:
		sk.saadd = sk.vekst
		sk.avling_kg_daa = 0.0
		var v: Dictionary = data.vekster[sk.vekst]
		var daa: float = sk.daa
		_post("saakorn", -daa * float(v.saakorn_kr_daa), "Såkorn %s, %s" % [v.navn.to_lower(), sk.navn])
		_post("gjodsel", -daa * float(v.gjodsel_kr_daa) * gjodsel_rabatt, "Gjødsel, %s" % sk.navn)
		_post("plantevern", -daa * float(v.plantevern_kr_daa), "Plantevern, %s" % sk.navn)
		_post("kalk", -daa * float(v.kalk_kr_daa), "Kalk, %s" % sk.navn)
	_si("Innkjøp til våronna er gjort.")


func _april() -> void:
	for sk in skifter:
		if not sk.hostplydd:
			_utfor("plying", sk)


func _mai() -> void:
	for sk in skifter:
		_utfor("harving", sk)
		_utfor("saaing", sk)
		sk.hostplydd = false
	_si("Alt er sådd.")


func _juni() -> void:
	for sk in skifter:
		_utfor("sproyting", sk)
	_betal_lanterminer()


func _juli() -> void:
	var tekst: String
	if vaer >= 1.08:
		tekst = "Varmt og passe fuktig. Det ligger an til et svært godt kornår."
	elif vaer >= 0.95:
		tekst = "Vanlig sommer. Kornet ser normalt ut."
	elif vaer >= 0.8:
		tekst = "Tørr forsommer. Avlingen blir nok noe svakere enn normalt."
	else:
		tekst = "Lang tørke og så mye regn. Det blir en dårlig avling i år."
	_si("Juli: " + tekst)


func _host(m: int) -> void:
	var p := data.priser
	for sk in skifter:
		if sk.saadd == "" or VAARKORN_TRESKES.get(sk.saadd, 8) != m:
			continue
		var v: Dictionary = data.vekster[sk.saadd]
		var normal := float(v.normalavling_kg_daa) * float(sk.bonitet)
		var kg_daa := normal * vaer * rng.randf_range(0.93, 1.07)
		var kg := kg_daa * float(sk.daa)
		sk.avling_kg_daa = kg_daa
		var pris := float(v.pris_kr_kg) * float(pris_faktor.get(sk.saadd, 1.0))
		var kvalitet := ""
		if v.has("pris_mathvete_kr_kg"):
			var sjanse := clampf((vaer - 0.7) * 1.6, 0.1, 0.85)
			if rng.randf() < sjanse:
				pris = float(v.pris_mathvete_kr_kg) * float(pris_faktor.get(sk.saadd, 1.0))
				kvalitet = " (matkvalitet)"
			else:
				pris = float(v.pris_forhvete_kr_kg) * float(pris_faktor.get(sk.saadd, 1.0))
				kvalitet = " (bare fôrkvalitet)"
		if har_bygg("korntorke"):
			pris += 0.25
			_post("torking", -kg * float(p.torking_strom_kr_kg), "Strøm til korntørka, %s" % sk.navn)
		_utfor("tresking", sk)
		_utfor("korntransport", sk)
		_post("salg_korn", kg * pris, "%s fra %s: %s tonn à %s kr%s" % [v.navn, sk.navn, desimal(kg / 1000.0, 1), desimal(pris, 2), kvalitet])
		_si("%s: %s ga %.0f kg/daa (normalt %.0f) og %s." % [sk.navn, v.navn.to_lower(), kg_daa, normal, kr(kg * pris)])


func _oktober() -> void:
	var t := data.tilskudd
	var korn_daa := 0.0
	var tillegg := 0.0
	var rmp_daa := 0.0
	var erstatning := 0.0
	for sk in skifter:
		korn_daa += float(sk.daa)
		if sk.saadd != "":
			tillegg += float(sk.daa) * float(data.vekster[sk.saadd].tillegg_arealtilskudd_kr_daa)
			var normal := float(data.vekster[sk.saadd].normalavling_kg_daa) * float(sk.bonitet)
			var grense := normal * float(t.avlingsskade_grense)
			if sk.avling_kg_daa < grense:
				erstatning += (grense - sk.avling_kg_daa) * float(sk.daa) * float(t.avlingsskade_kr_kg)
		if sk.plying != "host":
			rmp_daa += float(sk.daa)
	var areal := korn_daa * float(t.arealtilskudd_korn_kr_daa) + tillegg + korn_daa * float(t.kulturlandskap_kr_daa) - float(t.bunnfradrag_kr)
	var rmp := rmp_daa * float(t.rmp_ingen_hostplying_kr_daa)
	_post("tilskudd_areal", areal, "Areal- og kulturlandskapstilskudd for %d" % aar, false)
	_post("tilskudd_rmp", rmp, "Miljøtilskudd for jord som ikke pløyes om høsten", false)
	tilskudd_til_gode += areal + rmp
	if erstatning > 0.0:
		_post("avlingsskade", erstatning, "Erstatning for avlingssvikt", false)
		tilskudd_til_gode += erstatning
	_si("Tilskuddssøknaden er sendt. Du får %s utbetalt i februar." % kr(tilskudd_til_gode))
	for sk in skifter:
		if sk.plying == "host":
			_utfor("plying", sk)
			sk.hostplydd = true


func _november() -> void:
	var leid := 0.0
	for sk in skifter:
		if not sk.eid:
			leid += float(sk.daa)
	if leid > 0.0:
		_post("jordleie", -leid * float(data.priser.jordleie_kr_daa), "Jordleie for %.0f daa" % leid)
	_post("vedlikehold_jord", -totalt_areal() * float(data.priser.vedlikehold_jord_grofter_kr_daa), "Vedlikehold av grøfter og jord")


func _desember() -> void:
	_betal_lanterminer()
	for b in bygg:
		var def: Dictionary = data.bygg[b.def]
		_post("vedlikehold_bygg", -float(b.kostpris) * float(def.vedlikehold_andel_aar), "Vedlikehold " + b.navn)
	_avskriv()
	var r := regnskap.resultat(aar)
	_si("Årsoppgjør %d: driftsoverskudd %s, årsresultat %s." % [aar, kr(r.driftsoverskudd), kr(r.aarsresultat)])


func _avskriv() -> void:
	for m in maskiner:
		var def: Dictionary = data.maskiner[m.def]
		var rest := float(m.kjopspris) * float(def.restverdi_andel)
		var avskr := minf(float(m.kjopspris) * (1.0 - float(def.restverdi_andel)) / float(def.levetid_aar), maxf(0.0, m.bokfort - rest))
		if avskr > 0.0:
			m.bokfort -= avskr
			_post("avskrivning", -avskr, "Avskrivning " + m.navn, false)
	for b in bygg:
		var def: Dictionary = data.bygg[b.def]
		var avskr := minf(float(b.kostpris) / float(def.levetid_aar), b.bokfort)
		if avskr > 0.0:
			b.bokfort -= avskr
			_post("avskrivning", -avskr, "Avskrivning " + b.navn, false)


func _betal_lanterminer() -> void:
	for l in lan:
		if l.nedbetalt():
			continue
		var t := l.betal_termin()
		_post("renter", -t.renter, "Renter " + l.navn)
		_post("avdrag", -t.avdrag, "Avdrag " + l.navn)
	lan.assign(lan.filter(func(l): return not l.nedbetalt()))


func _bankrenter() -> void:
	var p := data.priser
	if bank < 0.0:
		_post("renter", bank * float(p.rente_kassekreditt) / 12.0, "Renter på kassekreditt")
	elif bank > 0.0:
		_post("renteinntekt", bank * float(p.rente_innskudd) / 12.0, "Renter på innskudd")


func _nytt_aar_vaer() -> void:
	vaer = clampf(rng.randfn(1.0, 0.13), 0.55, 1.2)
	for v in data.vekster:
		pris_faktor[v] = rng.randf_range(0.95, 1.05)


# ---------------------------------------------------------------------------
# Arbeid på jordet
# ---------------------------------------------------------------------------

## Har du maskinene selv, koster jobben diesel, vedlikehold og din egen tid.
## Har du dem ikke, leier du inn en leiekjører.
func _utfor(op_id: String, sk: Dictionary) -> void:
	var op: Dictionary = data.operasjoner[op_id]
	var daa := float(sk.daa)
	var redskap := eid_maskin(op.maskintype)
	var traktor := eid_maskin("traktor")
	if redskap.is_empty() or (op.trenger_traktor and traktor.is_empty()):
		_post("leiekjoring", -daa * float(op.leie_kr_daa), "Leiekjøring: %s, %s" % [op.navn.to_lower(), sk.navn])
		return
	var brukt: Array[Dictionary] = [redskap]
	if op.trenger_traktor:
		brukt.append(traktor)
	_maskintimer(brukt, daa * float(op.timer_daa), "%s, %s" % [op.navn, sk.navn])


func _maskintimer(brukt: Array[Dictionary], timer: float, tekst: String) -> void:
	var diesel_l := 0.0
	var vedlikehold := 0.0
	var faktor := 0.85 if har_bygg("maskinhall") else 1.0
	for m in brukt:
		var def: Dictionary = data.maskiner[m.def]
		diesel_l += float(def.diesel_l_time) * timer
		vedlikehold += float(def.vedlikehold_kr_time) * timer * faktor
		m.timer += timer
	egne_timer[aar] = egne_timer.get(aar, 0.0) + timer
	_post("diesel", -diesel_l * float(data.priser.diesel_kr_l), "Diesel: " + tekst)
	_post("vedlikehold_maskiner", -vedlikehold, "Vedlikehold: " + tekst)


# ---------------------------------------------------------------------------
# Planlegging, investeringer og lån
# ---------------------------------------------------------------------------

## Vekstene kan endres fram til innkjøpet i mars.
func kan_endre_vekst() -> bool:
	return maaned <= 3 or maaned >= 10


func sett_vekst(skifte_id: String, vekst: String) -> void:
	for sk in skifter:
		if sk.id == skifte_id:
			sk.vekst = vekst
	endret.emit()


func sett_plying(skifte_id: String, plying: String) -> void:
	for sk in skifter:
		if sk.id == skifte_id:
			sk.plying = plying
	endret.emit()


## finansiering: "kontant" eller "lan". Returnerer tom tekst hvis kjøpet gikk.
func kjop_maskin(def_id: String, finansiering := "kontant", lan_aar := 8) -> String:
	var def: Dictionary = data.maskiner[def_id]
	var pris := float(def.pris)
	if finansiering == "lan":
		_ta_opp_lan("Maskinlån " + def.navn, pris, lan_aar, "serie")
	elif not kan_betale(pris):
		return "Du har ikke nok penger eller kreditt til %s (%s)." % [def.navn, kr(pris)]
	_post("investering", -pris, "Kjøp av " + def.navn)
	var m := _ny_maskin(def_id)
	maskiner.append(m)
	_si("Du kjøpte %s for %s." % [def.navn, kr(pris)])
	endret.emit()
	return ""


func selg_maskin(indeks: int) -> float:
	var m: Dictionary = maskiner[indeks]
	var pris := float(m.bokfort) * rng.randf_range(0.85, 1.05)
	_post("salg_anleggsmiddel", pris, "Salg av " + m.navn)
	_post("gevinst_salg", pris - float(m.bokfort), "Gevinst/tap ved salg av " + m.navn, false)
	maskiner.remove_at(indeks)
	_si("Du solgte %s for %s." % [m.navn, kr(pris)])
	endret.emit()
	return pris


func bygg_nytt(def_id: String, finansiering := "kontant", lan_aar := 20) -> String:
	var def: Dictionary = data.bygg[def_id]
	if har_bygg(def_id):
		return "Du har allerede " + def.navn.to_lower() + "."
	var pris := float(def.pris)
	var stotte := pris * float(def.tilskudd_andel) if def.ibu_kan_soke else 0.0
	var egen := pris - stotte
	if finansiering == "lan":
		_ta_opp_lan("Byggelån " + def.navn, egen, lan_aar, "annuitet")
	elif not kan_betale(egen):
		return "Du har ikke nok penger eller kreditt til %s (%s)." % [def.navn, kr(egen)]
	_post("investering", -pris, "Bygging av " + def.navn)
	if stotte > 0.0:
		_post("investeringstilskudd", stotte, "Investeringstilskudd fra Innovasjon Norge")
	var b := _nytt_bygg(def_id)
	b.kostpris = egen
	b.bokfort = egen
	bygg.append(b)
	_si("%s er ferdig. Det kostet %s, og du fikk %s i tilskudd." % [def.navn, kr(pris), kr(stotte)])
	endret.emit()
	return ""


func ta_opp_lan(belop: float, aar_: int, type := "annuitet") -> void:
	_ta_opp_lan("Driftslån", belop, aar_, type)
	endret.emit()


func _ta_opp_lan(p_navn: String, belop: float, aar_: int, type: String) -> void:
	lan.append(Lan.ny(p_navn, belop, float(data.priser.rente_driftslan), aar_, type))
	_post("lan_opptak", belop, "Lån: " + p_navn)


func _ny_maskin(id: String) -> Dictionary:
	var def: Dictionary = data.maskiner[id]
	return {"def": id, "navn": def.navn, "type": def.type, "kjopspris": float(def.pris), "bokfort": float(def.pris), "kjopt_aar": aar, "timer": 0.0}


func _nytt_bygg(id: String) -> Dictionary:
	var def: Dictionary = data.bygg[id]
	return {"def": id, "navn": def.navn, "kostpris": float(def.pris), "bokfort": float(def.pris), "kjopt_aar": aar}


# ---------------------------------------------------------------------------
# Tall til skjermen
# ---------------------------------------------------------------------------

func totalt_areal() -> float:
	var s := 0.0
	for sk in skifter:
		s += float(sk.daa)
	return s


func total_gjeld() -> float:
	var s := 0.0
	for l in lan:
		s += l.restgjeld
	return s + maxf(0.0, -bank)


func balanse() -> Dictionary:
	var mask := 0.0
	for m in maskiner:
		mask += float(m.bokfort)
	var byg := 0.0
	for b in bygg:
		byg += float(b.bokfort)
	var eiendeler := maxf(0.0, bank) + tilskudd_til_gode + mask + byg + verdi_jord_og_bygninger
	var gjeld := total_gjeld()
	return {
		"bank": maxf(0.0, bank), "tilskudd_til_gode": tilskudd_til_gode, "maskiner": mask, "nye_bygg": byg,
		"jord_og_bygninger": verdi_jord_og_bygninger, "eiendeler": eiendeler,
		"lan": gjeld - maxf(0.0, -bank), "kassekreditt": maxf(0.0, -bank), "gjeld": gjeld,
		"egenkapital": eiendeler - gjeld,
	}


## Tall med desimalkomma, slik vi skriver på norsk.
static func desimal(x: float, desimaler: int) -> String:
	return (("%." + str(desimaler) + "f") % x).replace(".", ",")


static func kr(belop: float) -> String:
	var negativ := belop < 0.0
	var s := str(int(round(absf(belop))))
	var ut := ""
	while s.length() > 3:
		ut = " " + s.substr(s.length() - 3) + ut
		s = s.substr(0, s.length() - 3)
	return ("−" if negativ else "") + s + ut + " kr"


# ---------------------------------------------------------------------------
# Bokføring, meldinger og lagring
# ---------------------------------------------------------------------------

## kontant = false betyr at posteringen ikke flytter penger nå (avskrivning,
## eller tilskudd som utbetales senere).
func _post(konto: String, belop: float, tekst: String, kontant := true) -> void:
	if is_zero_approx(belop):
		return
	regnskap.bokfor(aar, maaned, konto, belop, tekst)
	if kontant:
		bank += belop


func _si(tekst: String) -> void:
	logg.append("%s: %s" % [dato_tekst(), tekst])
	melding.emit(tekst)


func til_dict() -> Dictionary:
	var l := []
	for x in lan:
		l.append(x.til_dict())
	return {
		"navn": navn, "aar": aar, "maaned": maaned, "bank": bank, "tilskudd_til_gode": tilskudd_til_gode,
		"verdi_jord_og_bygninger": verdi_jord_og_bygninger, "skifter": skifter, "maskiner": maskiner,
		"bygg": bygg, "lan": l, "regnskap": regnskap.til_array(), "logg": logg, "egne_timer": egne_timer,
		"vaer": vaer, "pris_faktor": pris_faktor, "rng_state": str(rng.state), "rng_seed": str(rng.seed),
	}


static func fra_dict(d: Dictionary, p_data: OkonomiData = null) -> Gard:
	var g := Gard.new()
	g.data = p_data if p_data else OkonomiData.last()
	g.navn = d.navn
	g.aar = int(d.aar)
	g.maaned = int(d.maaned)
	g.bank = float(d.bank)
	g.tilskudd_til_gode = float(d.tilskudd_til_gode)
	g.verdi_jord_og_bygninger = float(d.verdi_jord_og_bygninger)
	for s in d.skifter:
		g.skifter.append(s)
	for m in d.maskiner:
		g.maskiner.append(m)
	for b in d.bygg:
		g.bygg.append(b)
	for l in d.lan:
		g.lan.append(Lan.fra_dict(l))
	g.regnskap.fra_array(d.regnskap)
	for t in d.logg:
		g.logg.append(t)
	for k in d.egne_timer:
		g.egne_timer[int(k)] = float(d.egne_timer[k])
	g.vaer = float(d.vaer)
	g.pris_faktor = d.pris_faktor
	g.rng.seed = int(d.rng_seed)
	g.rng.state = int(d.rng_state)
	return g
