extends "res://tests/test_base.gd"

var _hoved: Node


func _last_hovedscene() -> CharacterBody3D:
	_hoved = load("res://scenes/main.tscn").instantiate()
	tre.root.add_child(_hoved)
	var spiller: CharacterBody3D = _hoved.get_node("Spiller")
	spiller.styring_overstyrt = true
	return spiller


func rydd() -> void:
	if is_instance_valid(_hoved):
		_hoved.queue_free()


func test_spilleren_star_pa_bakken() -> void:
	var spiller := _last_hovedscene()
	spiller.position = Vector3(0, 2, 0)
	await vent_fysikk(120)
	sjekk(spiller.is_on_floor(), "Spilleren skal lande på bakken")
	sjekk_naer(spiller.position.y, 0.0, 0.05, "Føttene skal stå på bakkenivå")
	rydd()


func test_gange_gir_omtrent_gangfart() -> void:
	var spiller := _last_hovedscene()
	await vent_fysikk(30)
	var start := spiller.position
	spiller.onsket_retning = Vector2(0, -1)
	await vent_fysikk(120)
	var strekning := (spiller.position - start).length()
	# Ca. 2 s gange med 1,4 m/s, minus litt tid til å komme opp i fart.
	sjekk(strekning > 2.2 and strekning < 2.9, "Gikk %.2f m på 2 s, ventet ca. 2,5 m" % strekning)
	sjekk(spiller.position.z < start.z, "Fremover skal være mot -Z")
	rydd()


func test_lop_er_raskere_enn_gange() -> void:
	var spiller := _last_hovedscene()
	await vent_fysikk(30)
	var start := spiller.position
	spiller.onsket_retning = Vector2(0, -1)
	spiller.onsker_lop = true
	await vent_fysikk(60)
	var strekning := (spiller.position - start).length()
	sjekk(strekning > 3.5, "Løp skal gi mer enn 3,5 m på 1 s, fikk %.2f m" % strekning)
	rydd()


func test_hopp_letter_og_lander() -> void:
	var spiller := _last_hovedscene()
	await vent_fysikk(30)
	spiller.onsker_hopp = true
	var hoyest := 0.0
	for i in 90:
		await tre.physics_frame
		hoyest = maxf(hoyest, spiller.position.y)
	# Hoppfart 3,5 m/s gir ca. 0,62 m høyde.
	sjekk_naer(hoyest, 0.62, 0.08, "Hopphøyde")
	sjekk(spiller.is_on_floor(), "Spilleren skal ha landet igjen")
	rydd()


func test_hodet_kan_ikke_vippe_rundt() -> void:
	var spiller := _last_hovedscene()
	spiller.snu(Vector2(0, -100000))
	sjekk(spiller.get_node("Hode").rotation.x <= deg_to_rad(89.01), "Hodet skal stoppe ved rett opp")
	rydd()
