extends "res://tests/test_base.gd"

var _bane: Node3D


func _last_bane() -> Traktor:
	_bane = load("res://kjoretoy/scener/testbane.tscn").instantiate()
	tre.root.add_child(_bane)
	var traktor: Traktor = _bane.get_node("Traktor")
	traktor.styring_overstyrt = true
	return traktor


func rydd() -> void:
	if is_instance_valid(_bane):
		_bane.free()


## Setter traktoren på et sted, rett frem mot -Z, og lar den falle til ro.
func _plasser(traktor: Traktor, plass: Vector3, ro_steg := 90) -> void:
	traktor.global_transform = Transform3D(Basis.IDENTITY, plass)
	traktor.linear_velocity = Vector3.ZERO
	traktor.angular_velocity = Vector3.ZERO
	await vent_fysikk(ro_steg)


## Plasserer en pall på gaflene og løfter den litt.
func _pall_pa_gafler(traktor: Traktor, navn: String) -> RigidBody3D:
	var pall: RigidBody3D = _bane.get_node(navn)
	var laster := traktor.laster
	var spiss := traktor.global_transform * (laster.redskapspunkt() + Vector3(0, 0, -0.7))
	pall.global_transform = Transform3D(traktor.global_basis, Vector3(spiss.x, traktor.global_position.y + 0.02, spiss.z))
	pall.linear_velocity = Vector3.ZERO
	await vent_fysikk(30)
	laster.onsket_loft = 1.0
	while laster.armvinkel < -5.0:
		await tre.physics_frame
	laster.onsket_loft = 0.0
	await vent_fysikk(30)
	return pall


func test_traktoren_star_stodig_pa_fire_hjul() -> void:
	var traktor := _last_bane()
	await vent_fysikk(120)
	for h in traktor.hjul:
		sjekk(h.kontakt, "Hjul %s skal ha kontakt med bakken" % h.navn)
	sjekk_naer(traktor.global_position.y, 0.0, 0.06, "Traktoren skal stå på bakkenivå")
	sjekk(traktor.linear_velocity.length() < 0.05, "Traktoren skal stå i ro, fart %.3f" % traktor.linear_velocity.length())
	var foran := traktor.hjul[0].last + traktor.hjul[1].last
	var total := 0.0
	for h in traktor.hjul:
		total += h.last
	sjekk_naer(total, traktor.mass * 9.8, traktor.mass * 0.5, "Hjulene skal bære hele vekten")
	sjekk_naer(foran / total, 0.4, 0.06, "Omtrent 40 % av vekten skal ligge på framakselen")
	rydd()


func test_gass_gir_fart_fremover_og_toppfart_holdes() -> void:
	var traktor := _last_bane()
	await _plasser(traktor, Vector3(0, 0.05, 5))
	traktor.onsket_gass = 1.0
	await vent_fysikk(60 * 4)
	sjekk(traktor.fart_frem > 4.0, "Etter 4 s skal traktoren kjøre over 15 km/t, kjører %.1f km/t" % (traktor.fart_frem * 3.6))
	sjekk(traktor.global_position.z < -5.0, "Fremover skal være mot -Z")
	await vent_fysikk(60 * 5)
	sjekk(traktor.fart_frem * 3.6 < 41.0, "Toppfarten er 40 km/t, kjører %.1f km/t" % (traktor.fart_frem * 3.6))
	traktor.onsket_gass = 0.0
	traktor.onsket_brems = 1.0
	await vent_fysikk(60 * 4)
	sjekk(absf(traktor.fart_frem) < 0.3, "Traktoren skal stoppe når den bremser")
	rydd()


func test_ratt_til_venstre_svinger_til_venstre() -> void:
	var traktor := _last_bane()
	await _plasser(traktor, Vector3(0, 0.05, 0))
	traktor.onsket_gass = 0.5
	traktor.onsket_styring = 1.0
	await vent_fysikk(60 * 3)
	sjekk(traktor.global_rotation.y > 0.3, "Traktoren skal ha snudd mot venstre, girvinkel %.2f" % traktor.global_rotation.y)
	sjekk(traktor.global_position.x < -0.5, "Traktoren skal ha kjørt mot venstre (−X)")
	rydd()


func test_bremset_traktor_holder_i_20_graders_gressbakke() -> void:
	var traktor := _last_bane()
	await _parker_i_bakke(traktor, 21.0)
	var start := traktor.global_position
	await vent_fysikk(120)
	sjekk(start.distance_to(traktor.global_position) < 0.1, "Gress gir grep nok til å stå i 20°, gled %.2f m" % start.distance_to(traktor.global_position))
	rydd()


func test_bremset_traktor_glir_i_20_graders_gjormebakke() -> void:
	var traktor := _last_bane()
	await _parker_i_bakke(traktor, 35.0)
	var start := traktor.global_position
	await vent_fysikk(120)
	sjekk(start.distance_to(traktor.global_position) > 0.5, "Gjørme har for lite grep for 20°, gled bare %.2f m" % start.distance_to(traktor.global_position))
	rydd()


func _parker_i_bakke(traktor: Traktor, x: float) -> void:
	# Midt i bakken som starter ved z = -12 og stiger mot -Z til 3 m høyde (20°).
	var v := deg_to_rad(20.0)
	var z := -12.0 - 1.5 / tan(v)
	var basis := Basis(Vector3.RIGHT, v)
	traktor.global_transform = Transform3D(basis, Vector3(x, 1.5 + 0.08, z))
	traktor.linear_velocity = Vector3.ZERO
	traktor.angular_velocity = Vector3.ZERO
	traktor.onsket_brems = 1.0
	await vent_fysikk(45)


func test_gaflene_loftes_og_senkes() -> void:
	var traktor := _last_bane()
	await vent_fysikk(30)
	var laster := traktor.laster
	var nede := laster.gaffelhoyde()
	sjekk(nede < 0.1, "Gaflene skal starte nede ved bakken, er %.2f m" % nede)
	laster.onsket_loft = 1.0
	await vent_fysikk(60 * 6)
	sjekk(laster.gaffelhoyde() > 3.5, "Gaflene skal nå over 3,5 m, nådde %.2f m" % laster.gaffelhoyde())
	laster.onsket_loft = -1.0
	await vent_fysikk(60 * 6)
	sjekk_naer(laster.gaffelhoyde(), nede, 0.01, "Gaflene skal tilbake ned")
	rydd()


func test_frontlasteren_lofter_en_pall() -> void:
	var traktor := _last_bane()
	await _plasser(traktor, Vector3(0, 0.05, 5))
	var pall := await _pall_pa_gafler(traktor, "Pall800")
	sjekk(pall.global_position.y - traktor.global_position.y > 0.6, "Pallen skal være løftet over bakken, er %.2f m" % (pall.global_position.y - traktor.global_position.y))
	sjekk_naer(traktor.laster.last_pa_gafler, 825.0, 1.0, "Lasten på gaflene skal måles")
	# Last foran framakselen letter bakhjulene.
	var bak := traktor.hjul[2].last + traktor.hjul[3].last
	var foran := traktor.hjul[0].last + traktor.hjul[1].last
	sjekk(foran > bak, "Med 800 kg på gaflene skal framakselen bære mest (foran %.0f N, bak %.0f N)" % [foran, bak])
	rydd()


func test_for_tung_pall_kan_ikke_loftes() -> void:
	var traktor := _last_bane()
	await _plasser(traktor, Vector3(0, 0.05, 5))
	var pall: RigidBody3D = _bane.get_node("Pall2600")
	var laster := traktor.laster
	var spiss := traktor.global_transform * (laster.redskapspunkt() + Vector3(0, 0, -0.7))
	pall.global_transform = Transform3D(traktor.global_basis, Vector3(spiss.x, 0.02, spiss.z))
	await vent_fysikk(30)
	laster.onsket_loft = 1.0
	await vent_fysikk(60 * 2)
	sjekk(laster.for_tung, "2600 kg er over kapasiteten på 2000 kg")
	sjekk(pall.global_position.y < 0.1, "Pallen skal bli stående på bakken, er %.2f m" % pall.global_position.y)
	rydd()


func test_full_pall_gjor_bakken_tyngre() -> void:
	# Ferdig-kriteriet for fase 3: full pall i bratt bakke skal kjennes annerledes enn tom traktor.
	var traktor := _last_bane()
	var tom := await _kjor_opp_bakke(traktor, 42.0)
	rydd()
	traktor = _last_bane()
	await _plasser(traktor, Vector3(42.0, 0.05, -9))
	await _pall_pa_gafler(traktor, "Pall1200")
	var full := await _kjor_opp_bakke(traktor, 42.0, false)
	sjekk(full > 0.0 and tom > 0.0, "Begge skal komme opp bakken (tom %.1f s, full %.1f s)" % [tom, full])
	sjekk(full > tom * 1.12, "Med 1200 kg skal bakken ta merkbart lenger tid (tom %.1f s, full %.1f s)" % [tom, full])
	rydd()


## Kjører opp den 6 m høye 20°-bakken på asfalt ved x og gir tiden fra 1,5 m til 5 m høyde, eller -1.
## Da er traktoren godt inne i bakken, og farten er begrenset av motoreffekten og vekten.
func _kjor_opp_bakke(traktor: Traktor, x: float, plasser := true) -> float:
	if plasser:
		await _plasser(traktor, Vector3(x, 0.05, -9))
		# Gaflene må opp fra bakken før bakken, ellers tar de i.
		traktor.laster.onsket_loft = 1.0
		while traktor.laster.armvinkel < -5.0:
			await tre.physics_frame
		traktor.laster.onsket_loft = 0.0
	traktor.onsket_gass = 1.0
	var steg := 0
	var start := -1
	while steg < 60 * 25:
		await tre.physics_frame
		steg += 1
		if start < 0 and traktor.global_position.y > 1.5:
			start = steg
		if start >= 0 and traktor.global_position.y > 5.0:
			return (steg - start) / 60.0
	return -1.0


class _FalskTerreng:
	extends RefCounted

	func underlag_pa(x: float, _z: float) -> String:
		return "asfalt" if x < 0.0 else "gjorme"


func test_underlag_kan_hentes_fra_terreng_per_posisjon() -> void:
	var flate := StaticBody3D.new()
	flate.set_meta("terreng", _FalskTerreng.new())
	sjekk(Underlag.for_objekt(flate, Vector3(-5, 0, 0)) == "asfalt", "Terrenget skal gi asfalt ved x < 0")
	sjekk(Underlag.for_objekt(flate, Vector3(5, 0, 0)) == "gjorme", "Terrenget skal gi gjørme ved x > 0")
	var merket := StaticBody3D.new()
	merket.set_meta("underlag", "grus")
	sjekk(Underlag.for_objekt(merket) == "grus", "Metaen underlag skal fortsatt virke")
	var umerket := StaticBody3D.new()
	sjekk(Underlag.for_objekt(umerket) == "gress", "Umerket skal være gress")
	umerket.free()
	flate.free()
	merket.free()
