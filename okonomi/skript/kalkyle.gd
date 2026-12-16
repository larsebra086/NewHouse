## Regnestykkene en gårdbruker gjør før hun bestemmer seg: dekningsbidrag per
## jorde, om det lønner seg å kjøpe en maskin eller leie inn, hva et nytt bygg
## gir tilbake og hva et lån koster. Alle tall er i kroner per år.
class_name Kalkyle
extends RefCounted

const FORSIKRING_ANDEL_MASKIN := 0.006 ## anslag: årlig forsikring som andel av kjøpspris


## Dekningsbidrag for ett jorde med en gitt vekst i et normalår.
## Gir {"linjer": [[tekst, belop]], "db": x, "db_daa": y}
static func dekningsbidrag(g: Gard, sk: Dictionary, vekst: String) -> Dictionary:
	var v: Dictionary = g.data.vekster[vekst]
	var t: Dictionary = g.data.tilskudd
	var daa := float(sk.daa)
	var kg := float(v.normalavling_kg_daa) * float(sk.bonitet) * daa
	var pris := float(v.pris_kr_kg) + (0.25 if g.har_bygg("korntorke") else 0.0)
	var linjer := []
	linjer.append(["Korn: %s tonn à %s kr" % [Gard.desimal(kg / 1000.0, 1), Gard.desimal(pris, 2)], kg * pris])
	var tilsk := daa * (float(t.arealtilskudd_korn_kr_daa) + float(v.tillegg_arealtilskudd_kr_daa) + float(t.kulturlandskap_kr_daa))
	if sk.get("plying", "vaar") != "host":
		tilsk += daa * float(t.rmp_ingen_hostplying_kr_daa)
	linjer.append(["Tilskudd", tilsk])
	var gjodsel_faktor := 0.96 if g.har_bygg("gjodsellager") else 1.0
	linjer.append(["Såkorn", -daa * float(v.saakorn_kr_daa)])
	linjer.append(["Gjødsel og kalk", -daa * (float(v.gjodsel_kr_daa) * gjodsel_faktor + float(v.kalk_kr_daa))])
	linjer.append(["Plantevern", -daa * float(v.plantevern_kr_daa)])
	if g.har_bygg("korntorke"):
		linjer.append(["Strøm til tørking", -kg * float(g.data.priser.torking_strom_kr_kg)])
	var leie := 0.0
	var egen := 0.0
	for op_id in g.data.operasjoner:
		var k := operasjonskostnad(g, op_id, daa)
		if k.leie:
			leie += k.kost
		else:
			egen += k.kost
	if leie > 0.0:
		linjer.append(["Leiekjøring", -leie])
	if egen > 0.0:
		linjer.append(["Diesel og vedlikehold, egne maskiner", -egen])
	if not sk.get("eid", true):
		linjer.append(["Jordleie", -daa * float(g.data.priser.jordleie_kr_daa)])
	var db := 0.0
	for l in linjer:
		db += float(l[1])
	return {"linjer": linjer, "db": db, "db_daa": db / daa if daa > 0.0 else 0.0}


## Hva én operasjon på et areal koster med maskinene du har nå.
static func operasjonskostnad(g: Gard, op_id: String, daa: float) -> Dictionary:
	var op: Dictionary = g.data.operasjoner[op_id]
	var redskap := g.eid_maskin(op.maskintype)
	var traktor := g.eid_maskin("traktor")
	if redskap.is_empty() or (op.trenger_traktor and traktor.is_empty()):
		return {"leie": true, "kost": daa * float(op.leie_kr_daa), "timer": 0.0}
	var timer := daa * float(op.timer_daa)
	var kost := _variabel_per_time(g, redskap.def) * timer
	if op.trenger_traktor:
		kost += _variabel_per_time(g, traktor.def) * timer
	return {"leie": false, "kost": kost, "timer": timer}


static func _variabel_per_time(g: Gard, def_id: String) -> float:
	var def: Dictionary = g.data.maskiner[def_id]
	var faktor := 0.85 if g.har_bygg("maskinhall") else 1.0
	return float(def.diesel_l_time) * float(g.data.priser.diesel_kr_l) + float(def.vedlikehold_kr_time) * faktor


## Lønner det seg å kjøpe denne maskinen, eller å leie inn jobben?
## Tar med avskrivning, rente på pengene som står i maskinen, forsikring,
## diesel, vedlikehold og verdien av din egen arbeidstid.
static func maskin(g: Gard, def_id: String) -> Dictionary:
	var def: Dictionary = g.data.maskiner[def_id]
	var p: Dictionary = g.data.priser
	var pris := float(def.pris)
	var rest := float(def.restverdi_andel)
	var avskr := pris * (1.0 - rest) / float(def.levetid_aar)
	var rente := float(p.rente_driftslan) * pris * (1.0 + rest) / 2.0
	var forsikring := pris * FORSIKRING_ANDEL_MASKIN
	var faste := avskr + rente + forsikring
	var areal := g.totalt_areal()

	var timer := 0.0
	var leie := 0.0
	var traktor_trengs := false
	for op_id in g.data.operasjoner:
		var op: Dictionary = g.data.operasjoner[op_id]
		var relevant: bool = op.maskintype == def.type or (def.type == "traktor" and op.trenger_traktor and not g.eid_maskin(op.maskintype).is_empty())
		if not relevant:
			continue
		timer += areal * float(op.timer_daa)
		leie += areal * float(op.leie_kr_daa)
		if op.trenger_traktor and def.type != "traktor":
			traktor_trengs = true
	var traktor_def: String = g.eid_maskin("traktor").get("def", "traktor_brukt")
	var per_time := _variabel_per_time(g, def_id) + (_variabel_per_time(g, traktor_def) if traktor_trengs else 0.0)
	var variable := per_time * timer
	var arbeid := timer * float(p.egen_arbeidstime_verdi_kr)
	var eie := faste + variable + arbeid

	var linjer := [
		["Avskrivning (%d år, %d %% restverdi)" % [int(def.levetid_aar), int(rest * 100)], -avskr],
		["Rente på kapitalen (%s %%)" % Gard.desimal(float(p.rente_driftslan) * 100.0, 1), -rente],
		["Forsikring", -forsikring],
		["Diesel og vedlikehold, %.0f timer" % timer, -variable],
		["Din arbeidstid, %.0f timer" % timer, -arbeid],
	]
	var leie_daa := leie / areal if areal > 0.0 else 0.0
	var var_daa := (variable + arbeid) / areal if areal > 0.0 else 0.0
	var nullpunkt := faste / (leie_daa - var_daa) if leie_daa > var_daa else INF
	return {
		"navn": def.navn, "pris": pris, "linjer": linjer, "faste": faste, "eie": eie,
		"leie": leie, "timer": timer, "gevinst": leie - eie, "nullpunkt_daa": nullpunkt,
		"traktor_trengs": traktor_trengs and g.eid_maskin("traktor").is_empty(),
	}


## Hva et nytt driftsbygg koster per år og hva det gir tilbake.
static func bygg(g: Gard, def_id: String) -> Dictionary:
	var def: Dictionary = g.data.bygg[def_id]
	var p: Dictionary = g.data.priser
	var pris := float(def.pris)
	var stotte := pris * float(def.tilskudd_andel) if def.ibu_kan_soke else 0.0
	var egen := pris - stotte
	var avskr := egen / float(def.levetid_aar)
	var rente := float(p.rente_driftslan) * egen / 2.0
	var vedlikehold := pris * float(def.vedlikehold_andel_aar)
	var gevinst := 0.0
	var gevinst_tekst := ""
	match def_id:
		"korntorke":
			var kg := 0.0
			for sk in g.skifter:
				kg += float(g.data.vekster[sk.vekst].normalavling_kg_daa) * float(sk.bonitet) * float(sk.daa)
			gevinst = kg * (0.25 - float(p.torking_strom_kr_kg))
			gevinst_tekst = "Bedre kornpris minus strøm, %.0f tonn" % (kg / 1000.0)
		"gjodsellager":
			var gj := 0.0
			for sk in g.skifter:
				gj += float(g.data.vekster[sk.vekst].gjodsel_kr_daa) * float(sk.daa)
			gevinst = gj * 0.04
			gevinst_tekst = "4 % rabatt på gjødsel"
		"maskinhall":
			var vh := 0.0
			for op_id in g.data.operasjoner:
				var k := operasjonskostnad(g, op_id, g.totalt_areal())
				if not k.leie:
					vh += k.kost * 0.5 # omtrent halvparten av timekostnaden er vedlikehold
			gevinst = vh * 0.15
			gevinst_tekst = "15 % mindre vedlikehold på egne maskiner"
	var aarlig := gevinst - avskr - rente - vedlikehold
	var kontant_netto := gevinst - vedlikehold
	return {
		"navn": def.navn, "pris": pris, "tilskudd": stotte, "egen": egen,
		"linjer": [
			[gevinst_tekst, gevinst],
			["Avskrivning (%d år)" % int(def.levetid_aar), -avskr],
			["Rente på kapitalen", -rente],
			["Vedlikehold", -vedlikehold],
		],
		"aarlig": aarlig,
		"tilbakebetaling_aar": egen / kontant_netto if kontant_netto > 0.0 else INF,
	}


## Hva et lån koster: første års betaling og totale renter.
static func lan(belop: float, aar: int, type: String, rente: float) -> Dictionary:
	var l := Lan.ny("kalkyle", belop, rente, aar, type)
	var forste := 0.0
	var renter := 0.0
	var i := 0
	while not l.nedbetalt():
		var t := l.betal_termin()
		renter += t.renter
		if i < Lan.TERMINER_PER_AAR:
			forste += t.sum
		i += 1
	return {"forste_aar": forste, "renter_totalt": renter, "totalt": belop + renter}
