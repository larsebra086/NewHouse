extends "res://tests/test_base.gd"

var _hoved: Node3D


func _last() -> void:
	_hoved = load("res://scenes/main.tscn").instantiate()
	tre.root.add_child(_hoved)
	await vent_fysikk(2)


func _stråle_treffer(fra: Vector3, til: Vector3) -> Dictionary:
	var sporring := PhysicsRayQueryParameters3D.create(fra, til)
	return _hoved.get_world_3d().direct_space_state.intersect_ray(sporring)


func test_alle_fire_bygg_star_pa_tunet() -> void:
	await _last()
	for navn in ["Vaaningshus", "Kaarbolig", "Laave", "Redskapshus"]:
		var bygg: Gardsbygg = _hoved.get_node(navn)
		sjekk(bygg != null, "%s skal finnes" % navn)
		var terreng: Terreng = _hoved.get_node("Terreng")
		var bakke := terreng.hoyde(bygg.senter.x, bygg.senter.y)
		sjekk(absf(bygg.gulv_hoyde - bakke) < 3.5, "%s skal stå på bakken (gulv %.1f, bakke %.1f)" % [navn, bygg.gulv_hoyde, bakke])
		# En stråle rett ned midt på bygget skal treffe taket ved mønet.
		var treff := _stråle_treffer(Vector3(bygg.senter.x, 400, bygg.senter.y), Vector3(bygg.senter.x, -100, bygg.senter.y))
		sjekk(not treff.is_empty() and absf(treff.position.y - (bygg.gulv_hoyde + bygg.mone)) < 0.5, "%s skal ha tak i mønehøyde" % navn)
	_hoved.queue_free()


func test_kartdata_erstattes_der_egne_bygg_star() -> void:
	await _last()
	var objekter: Kartobjekter = _hoved.get_node("Kartobjekter")
	var bygg := _hoved.get_tree().get_nodes_in_group("egne_bygg")
	for b in objekter.bygninger:
		for eget in bygg:
			sjekk(not eget.dekker(b.x, b.z), "Kartbygning i (%.0f, %.0f) overlapper %s" % [b.x, b.z, eget.name])
	_hoved.queue_free()


func test_hovedbygningen_har_inngang_mot_ost_og_terrasse_mot_vest() -> void:
	await _last()
	var hus: Vaaningshus = _hoved.get_node("Vaaningshus")
	var ost := hus.basis * Vector3(0, 0, 1)
	sjekk(ost.x > 0.9, "Inngangssiden skal vende mot øst")
	# Terrassen ligger på gulvhøyde vest for huset.
	var p := hus.global_position + hus.basis * Vector3(3.0, 0, -hus.bredde / 2 - 2.0)
	var treff := _stråle_treffer(p + Vector3.UP * 3, p + Vector3.DOWN * 5)
	sjekk(not treff.is_empty() and absf(treff.position.y - hus.gulv_hoyde) < 0.15, "Terrassen skal ligge på gulvhøyde")
	_hoved.queue_free()
