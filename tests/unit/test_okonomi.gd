extends "res://tests/test_base.gd"


func _gard() -> Gard:
	return Gard.ny(null, 12345)


func test_annuitetslan_betales_ned() -> void:
	var lan := Lan.ny("test", 1000000.0, 0.06, 10, "annuitet")
	var forste := lan.neste_termin()
	sjekk_naer(forste.renter, 30000.0, 0.5, "Første termin: halvårsrente på 1 mill. ved 6 %")
	var sum_forste: float = forste.sum
	var totalt := 0.0
	for i in 20:
		var t := lan.betal_termin()
		sjekk_naer(t.sum, sum_forste, 1.0, "Annuitet skal ha like terminbeløp")
		totalt += t.sum
	sjekk(lan.nedbetalt(), "Lånet skal være nedbetalt etter 20 terminer")
	# Kjent fasit: 1 mill., 3 % per halvår, 20 terminer gir 67 215,71 per termin.
	sjekk_naer(sum_forste, 67215.71, 1.0, "Terminbeløp")


func test_serielan_har_like_avdrag() -> void:
	var lan := Lan.ny("test", 1000000.0, 0.06, 10, "serie")
	var a := lan.betal_termin()
	var b := lan.betal_termin()
	sjekk_naer(a.avdrag, 50000.0, 0.5, "Like avdrag")
	sjekk_naer(b.avdrag, 50000.0, 0.5, "Like avdrag")
	sjekk(b.renter < a.renter, "Rentene synker på serielån")


func test_et_helt_aar_gir_salg_tilskudd_og_aarsoppgjor() -> void:
	var g := _gard()
	var start := g.aar
	g.spol_til_nyttaar()
	sjekk(g.aar == start + 1, "Året skal gå over")
	var r := g.regnskap.resultat(start)
	sjekk(g.regnskap.sum_konto(start, "salg_korn") > 300000.0, "Korn skal selges (fikk %s)" % Gard.kr(g.regnskap.sum_konto(start, "salg_korn")))
	sjekk(r.sum["Tilskudd"] > 150000.0, "Tilskudd skal bokføres i oppgjørsåret")
	sjekk(r.sum["Avskrivninger"] < 0.0, "Maskinene skal avskrives")
	sjekk(g.tilskudd_til_gode > 0.0, "Tilskuddet er ikke utbetalt før februar")
	var til_gode := g.tilskudd_til_gode
	var bank_for := g.bank
	g.neste_maaned() # januar
	g.neste_maaned() # februar
	sjekk(g.tilskudd_til_gode == 0.0, "Tilskuddet utbetales i februar")
	sjekk(g.bank > bank_for + til_gode * 0.8, "Banken skal øke med tilskuddet")


func test_resultatet_ligner_ekte_kornbruk() -> void:
	# NIBIOs referansebruk for korn hadde ca. 650 kr/daa i driftsoverskudd i 2026.
	# Over fem år med vær skal vår gård ligge i samme størrelsesorden.
	var g := _gard()
	var sum := 0.0
	for i in 5:
		var aar := g.aar
		g.spol_til_nyttaar()
		sum += g.regnskap.resultat(aar).driftsoverskudd
	var per_daa := sum / 5.0 / g.totalt_areal()
	print("        (driftsoverskudd i snitt %.0f kr/daa, bank %s)" % [per_daa, Gard.kr(g.bank)])
	sjekk(per_daa > 150.0 and per_daa < 1400.0, "Driftsoverskudd per dekar urimelig: %.0f" % per_daa)


func test_ny_skurtresker_lonner_seg_ikke_pa_lite_areal() -> void:
	var g := _gard()
	var k := Kalkyle.maskin(g, "skurtresker_ny")
	sjekk(k.gevinst < 0.0, "Ny skurtresker til 4,3 mill. skal ikke lønne seg på %.0f daa" % g.totalt_areal())
	sjekk(k.nullpunkt_daa > g.totalt_areal(), "Nullpunktet skal være over arealet")


func test_maskinkjop_pa_lan() -> void:
	var g := _gard()
	var gjeld_for := g.total_gjeld()
	var feil := g.kjop_maskin("saamaskin", "lan")
	sjekk(feil == "", "Kjøpet skal gå: " + feil)
	sjekk(not g.eid_maskin("saamaskin").is_empty(), "Såmaskinen skal være vår")
	sjekk_naer(g.total_gjeld() - gjeld_for, 460000.0, 1.0, "Gjelden øker med prisen")
	var op := Kalkyle.operasjonskostnad(g, "saaing", 100.0)
	sjekk(not op.leie, "Med egen såmaskin og traktor slipper vi leiekjøring")


func test_kontantkjop_stoppes_uten_penger() -> void:
	var g := _gard()
	var feil := g.kjop_maskin("skurtresker_ny", "kontant")
	sjekk(feil != "", "Skal ikke kunne kjøpe for 4,3 mill. med lite på konto")
	sjekk(g.eid_maskin("skurtresker").is_empty(), "Ingen skurtresker etter avslag")


func test_korntorke_far_investeringstilskudd() -> void:
	var g := _gard()
	var feil := g.bygg_nytt("korntorke", "lan")
	sjekk(feil == "", feil)
	sjekk(g.har_bygg("korntorke"), "Tørka skal stå")
	sjekk_naer(g.bygg[0].kostpris, 2600000.0 * 0.75, 1.0, "Bokført kost er pris minus tilskudd")


func test_lagring_gir_samme_gard() -> void:
	var g := _gard()
	for i in 7:
		g.neste_maaned()
	var kopi := Gard.fra_dict(JSON.parse_string(JSON.stringify(g.til_dict())))
	sjekk_naer(kopi.bank, g.bank, 0.01, "Banken skal være lik etter lagring")
	sjekk(kopi.maaned == g.maaned and kopi.aar == g.aar, "Datoen skal være lik")
	g.spol_til_nyttaar()
	kopi.spol_til_nyttaar()
	sjekk_naer(kopi.bank, g.bank, 0.01, "Samme frø skal gi samme høst etter lasting")


func test_vekst_last_etter_mars() -> void:
	var g := _gard()
	sjekk(g.kan_endre_vekst(), "Vekst kan endres i januar")
	for i in 3:
		g.neste_maaned()
	sjekk(not g.kan_endre_vekst(), "Vekst er låst etter innkjøpet i mars")


func test_kontoret_kan_vises() -> void:
	var kontor: Control = load("res://okonomi/kontor/kontor.tscn").instantiate()
	tre.root.add_child(kontor)
	await tre.process_frame
	Okonomi.gard.neste_maaned()
	await tre.process_frame
	sjekk(kontor.get_child_count() > 0, "Kontoret skal bygge skjermen")
	kontor.queue_free()
