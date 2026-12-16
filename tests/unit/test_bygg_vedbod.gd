extends "res://tests/test_base.gd"

const SNO_HAMAR := 3500.0 # N/m², veiledende snølast på mark for Hamar i lav høyde


func _bygg(m: VedbodModell, spikre := true) -> VedbodModell:
	for type in VedbodModell.TYPER:
		for id in m.deler.keys():
			var d: Dictionary = m.deler[id]
			if d.type == type:
				m.plasser(d.type, d.nr)
				if spikre:
					for i in VedbodModell.SLAG_FOR_FESTET:
						m.slag(d.type, d.nr)
	return m


func _brukket(m: VedbodModell, type: String) -> int:
	var n := 0
	for d in m.deler.values():
		if d.type == type and not d.intakt:
			n += 1
	return n


func test_trelast_tall() -> void:
	sjekk_naer(Trelast.motstandsmoment(Vector2i(48, 198)) * 1e9, 313632.0, 1.0, "W for 48x198 i mm³")
	sjekk_naer(Trelast.f_m_d() / 1e6, 17.28, 0.01, "f_m,d for C24 korttid")
	sjekk(Trelast.knekkfaktor(Vector2i(48, 98), 2.1) < Trelast.knekkfaktor(Vector2i(98, 98), 2.1), "Tynn stender knekker lettere")
	sjekk(Trelast.knekkfaktor(Vector2i(98, 98), 0.3) == 1.0, "Kort og tykk stender knekker ikke")


func test_godt_bygd_bod_taler_vanlig_sno() -> void:
	var m := _bygg(VedbodModell.new())
	var r := m.belast(SNO_HAMAR)
	sjekk(r.nye_brudd.is_empty(), "Ingenting skal knekke, men fikk %s" % str(r.nye_brudd))
	for id in r.deler.keys():
		var u: float = r.deler[id].get("utn_dim", 0.0)
		sjekk(u < 1.0, "%s skal være godkjent, utnyttelse %.2f" % [id, u])


func test_for_tynne_sperrer_knekker_under_sno() -> void:
	var m := VedbodModell.new()
	m.dim.sperr = Vector2i(36, 48)
	_bygg(m)
	var r := m.belast(SNO_HAMAR)
	sjekk(_brukket(m, "sperr") >= 4, "De fleste sperrene skal knekke, %d knakk" % _brukket(m, "sperr"))
	sjekk(not r.nye_brudd.is_empty(), "Det skal komme meldinger om brudd")


func test_tynne_sperrer_tar_lite_sno() -> void:
	var m := VedbodModell.new()
	m.dim.sperr = Vector2i(36, 48)
	_bygg(m)
	var r := m.belast(300.0)
	sjekk(r.nye_brudd.is_empty(), "Litt snø skal de tåle")


func test_ikke_godkjent_er_ikke_det_samme_som_brudd() -> void:
	# 48x98 med 1,2 m mellom sperrene er for svakt etter regelverket, men brekker ikke med en gang.
	var m := VedbodModell.new()
	m.dim.sperr = Vector2i(48, 98)
	m.sett_cc(1.2)
	_bygg(m)
	var r := m.belast(SNO_HAMAR)
	sjekk(r.nye_brudd.is_empty(), "Skal stå denne vinteren")
	sjekk(r.deler["sperr_1"].utn_dim > 1.0, "Skal ikke være godkjent, utnyttelse %.2f" % r.deler["sperr_1"].utn_dim)


func test_lavt_fundament_bærer_ikke_og_svillen_må_bro_over() -> void:
	var rett := _bygg(VedbodModell.new())
	var r_rett := rett.analyser(SNO_HAMAR)
	var m := VedbodModell.new()
	m.fundament_avvik[1] = -0.020
	_bygg(m)
	var r := m.analyser(SNO_HAMAR)
	sjekk(not r.deler["fundament_1"].barer, "Det lave fundamentet skal ikke bære")
	sjekk(r.deler["fundament_1"].glipe_mm > 5.0, "Det skal være glipe under svillen, fikk %.1f mm" % r.deler["fundament_1"].glipe_mm)
	sjekk(r.deler["stender_1"].barer, "Stenderen over står fortsatt på svillen")
	sjekk(r.deler["svill_0"].utn_brudd > 20.0 * r_rett.deler["svill_0"].utn_brudd, "Svillen skal få mye mer å bære")
	sjekk(r.deler["fundament_0"].kraft > 1.5 * r_rett.deler["fundament_0"].kraft, "Hjørnefundamentet skal ta mer")


func test_feilen_forplanter_seg_hele_veien_opp() -> void:
	# Samme bod to ganger med svill og rem i 36x98. Står midtfundamentet riktig, holder den.
	# Står det 5 cm for lavt, må svill og rem bro over 2,8 m i stedet for 1,4 m.
	var rett := VedbodModell.new()
	rett.dim.svill = Vector2i(36, 98)
	rett.dim.rem = Vector2i(36, 98)
	_bygg(rett)
	sjekk(rett.belast(SNO_HAMAR).nye_brudd.is_empty(), "Rett fundament: alt skal holde")

	var skjev := VedbodModell.new()
	skjev.dim.svill = Vector2i(36, 98)
	skjev.dim.rem = Vector2i(36, 98)
	skjev.fundament_avvik[1] = -0.05
	_bygg(skjev)
	skjev.belast(SNO_HAMAR)
	sjekk(not skjev.deler["svill_0"].intakt, "Svillen foran skal knekke")
	sjekk(not skjev.deler["rem_0"].intakt, "Remmen foran mister det den står på")
	sjekk(_brukket(skjev, "sperr") > 0, "Sperrene skal falle ned")
	sjekk(skjev.deler["rem_1"].intakt, "Bakre rem står fortsatt")


func test_lavt_fundament_gir_synlig_nedboyning_og_ikke_godkjent() -> void:
	var m := VedbodModell.new()
	m.dim.svill = Vector2i(48, 98)
	m.dim.rem = Vector2i(48, 98)
	m.fundament_avvik[1] = -0.025
	_bygg(m)
	var r := m.analyser(SNO_HAMAR)
	sjekk(r.deler["rem_0"].utn_dim > 1.0, "Remmen skal ikke være godkjent")
	sjekk(r.deler["rem_0"].nedb_mm > r.deler["rem_0"].grense_mm, "Remmen skal henge mer enn L/200")


func test_rem_med_for_lang_spennvidde_knekker() -> void:
	# Mangler midtstenderen, må remmen spenne 2,8 m.
	var m := VedbodModell.new()
	m.dim.rem = Vector2i(48, 98)
	_bygg(m)
	m.deler["stender_1"].plassert = false
	m.belast(SNO_HAMAR)
	sjekk(not m.deler["rem_0"].intakt, "Remmen foran skal knekke")
	sjekk(m.deler["rem_1"].intakt, "Remmen bak har midtstender og skal holde")


func test_skjevt_fundament_gir_skjev_bod() -> void:
	var m := VedbodModell.new()
	m.fundament_avvik[2] = 0.030
	m.fundament_avvik[1] = 0.015
	_bygg(m)
	var r := m.analyser(0.0)
	sjekk_naer(r.helning[0] * 1000.0, 30.0 / 2.8, 0.5, "Helning foran i mm per meter")
	sjekk_naer(r.helning[1], 0.0, 0.0001, "Bakre rad står rett")


func test_lose_sperrer_glir_av_nar_snoen_kommer() -> void:
	var m := _bygg(VedbodModell.new())
	m.deler["sperr_2"].slag = 0
	var r := m.belast(SNO_HAMAR)
	sjekk(not m.deler["sperr_2"].intakt, "Den uspikrede sperren skal gli av")
	sjekk(m.deler["sperr_1"].intakt, "De andre skal stå")
	sjekk(r.nye_brudd.size() == 1, "Bare én del skal gå")


func test_uten_tak_blir_det_ingen_snolast() -> void:
	var m := _bygg(VedbodModell.new())
	m.deler["tak_0"].plassert = false
	var r := m.analyser(SNO_HAMAR)
	sjekk_naer(r.sno_tak, 0.0, 0.001, "Snøen faller gjennom")


func test_stender_knekker_ut_nar_den_er_for_tynn() -> void:
	var m := VedbodModell.new()
	m.dim.stender = Vector2i(36, 48)
	_bygg(m)
	m.belast(SNO_HAMAR * 1.8)
	sjekk(_brukket(m, "stender") > 0, "Minst én 36x48-stender skal knekke ut")
