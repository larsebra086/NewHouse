extends "res://tests/test_base.gd"

var _plass: Node


func _last() -> Node:
	_plass = load("res://scenes/bygg/vedbod.tscn").instantiate()
	tre.root.add_child(_plass)
	_plass.get_node("Spiller").styring_overstyrt = true
	await vent_fysikk(2)
	return _plass


func rydd() -> void:
	if is_instance_valid(_plass):
		_plass.queue_free()


func test_forste_trinn_viser_seks_merker_for_fundamenter() -> void:
	var p := await _last()
	sjekk(p.get_node("Spokelser").get_child_count() == 6, "Seks merker for fundamenter")
	p.plasser("fundament_0")
	sjekk(p.get_node("Spokelser").get_child_count() == 5, "Fem merker igjen")
	sjekk(p.get_node("Bod").get_child_count() == 1, "Ett fundament står")
	rydd()


func test_kan_ikke_ga_videre_uten_alle_deler() -> void:
	var p := await _last()
	p.neste_trinn()
	sjekk(p.trinn == 0, "Skal bli på første trinn")
	for i in 6:
		p.plasser("fundament_%d" % i)
	p.neste_trinn()
	sjekk(p.trinn == 1, "Skal gå videre til vatring")
	rydd()


func test_vater_og_justering() -> void:
	var p := await _last()
	p.plasser("fundament_0")
	p.modell.fundament_avvik[0] = 0.010
	p.juster_fundament("fundament_0", -0.002)
	sjekk_naer(p.modell.fundament_avvik[0], 0.008, 1e-6, "Senket 2 mm")
	rydd()


func test_hurtigbygg_og_vanlig_vinter() -> void:
	var p := await _last()
	for i in 6:
		p.modell.fundament_avvik[i] = 0.0
	p.hurtigbygg()
	sjekk(p.get_node("Bod").get_child_count() == p.modell.deler.size(), "Alle deler skal vises")
	p.sett_sno(3500.0)
	sjekk(p.resultat.nye_brudd.is_empty(), "Boden skal tåle vanlig vinter")
	sjekk(p.get_node("Brokker").get_child_count() == 0, "Ingen brokker")
	rydd()


func test_for_tynne_sperrer_knekker_og_faller() -> void:
	var p := await _last()
	p.modell.dim.sperr = Vector2i(36, 48)
	p.hurtigbygg()
	p.sett_sno(3500.0)
	sjekk(p.get_node("Brokker").get_child_count() > 0, "Knekte deler skal falle ned som brokker")
	var start := _snitthoyde(p.get_node("Brokker"))
	await vent_fysikk(60)
	var na := _snitthoyde(p.get_node("Brokker"))
	sjekk(na < start - 0.3, "Brokkene skal falle, fra %.2f til %.2f m" % [start, na])
	p.var_kommer()
	sjekk(p.TRINN[p.trinn].type == "sperr", "Etter våren må sperrene bygges på nytt, er på %s" % p.TRINN[p.trinn].type)
	rydd()


func test_tidsforlop_for_vinteren() -> void:
	var p := await _last()
	p.hurtigbygg()
	p.start_vinter()
	await tre.process_frame
	p._process(p.VINTER_TID + 1.0)
	sjekk_naer(p.sno_mark, 3500.0, 1.0, "Full snø etter vintertiden")
	sjekk(not p.vinter_pagar, "Vinteren er ferdig")
	rydd()


func _snitthoyde(brokker: Node) -> float:
	var sum := 0.0
	for b in brokker.get_children():
		sum += b.global_position.y
	return sum / maxi(1, brokker.get_child_count())
