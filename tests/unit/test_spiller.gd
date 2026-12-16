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
	var terreng: Terreng = _hoved.get_node("Terreng")
	var bakke := terreng.hoyde(spiller.position.x, spiller.position.z)
	spiller.position.y = bakke + 2.0
	await vent_fysikk(120)
	sjekk(spiller.is_on_floor(), "Spilleren skal lande på bakken")
	bakke = terreng.hoyde(spiller.position.x, spiller.position.z)
	sjekk_naer(spiller.position.y, bakke, 0.1, "Føttene skal stå på terrenget")
	rydd()


func test_gange_gir_omtrent_gangfart() -> void:
	var spiller := _last_hovedscene()
	await vent_fysikk(30)
	var start := spiller.position
	spiller.onsket_retning = Vector2(0, -1)
	await vent_fysikk(120)
	var strekning := Vector2(spiller.position.x - start.x, spiller.position.z - start.z).length()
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
	var strekning := Vector2(spiller.position.x - start.x, spiller.position.z - start.z).length()
	sjekk(strekning > 3.5, "Løp skal gi mer enn 3,5 m på 1 s, fikk %.2f m" % strekning)
	rydd()


func test_hopp_letter_og_lander() -> void:
	var spiller := _last_hovedscene()
	await vent_fysikk(30)
	var start_y := spiller.position.y
	spiller.onsker_hopp = true
	var hoyest := start_y
	for i in 90:
		await tre.physics_frame
		hoyest = maxf(hoyest, spiller.position.y)
	# Hoppfart 3,5 m/s gir ca. 0,62 m høyde.
	sjekk_naer(hoyest - start_y, 0.62, 0.08, "Hopphøyde")
	sjekk(spiller.is_on_floor(), "Spilleren skal ha landet igjen")
	rydd()


func test_hodet_kan_ikke_vippe_rundt() -> void:
	var spiller := _last_hovedscene()
	spiller.snu(Vector2(0, -100000))
	sjekk(spiller.get_node("Hode").rotation.x <= deg_to_rad(89.01), "Hodet skal stoppe ved rett opp")
	rydd()


func test_spilleren_kan_ikke_ga_gjennom_vegger() -> void:
	var spiller := _last_hovedscene()
	var terreng: Terreng = _hoved.get_node("Terreng")
	# Våningshuset like vest for adressepunktet. Start 10 m øst for midten og gå vestover.
	var start := Vector2(5.5, -3.2)
	spiller.position = Vector3(start.x, terreng.hoyde(start.x, start.y) + 0.2, start.y)
	spiller.rotation.y = deg_to_rad(90) # fremover peker mot vest
	await vent_fysikk(10)
	spiller.onsket_retning = Vector2(0, -1)
	spiller.onsker_lop = true
	await vent_fysikk(180)
	sjekk(spiller.position.x > -1.0, "Spilleren skal stoppe ved husveggen, kom til x = %.1f" % spiller.position.x)
	rydd()
