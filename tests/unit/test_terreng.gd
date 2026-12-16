extends "res://tests/test_base.gd"




func test_hoydekartet_har_riktig_storrelse_og_hoyder() -> void:
	var kart := Hoydekart.last("res://assets/terreng/nyhus_dtm")
	sjekk(kart.punkter_per_side == 2049, "Kartet skal ha 2049 punkter per side")
	sjekk_naer(kart.halv, 1024.0, 0.001, "Kartet skal gå 1024 m ut fra senter")
	# Kartverket gir 223,64 moh i adressepunktet.
	sjekk_naer(kart.moh(0, 0), 223.64, 0.01, "Høyde i adressepunktet")
	var laveste := INF
	var hoyeste := -INF
	for h in kart.hoyder:
		laveste = minf(laveste, h)
		hoyeste = maxf(hoyeste, h)
	sjekk(laveste + kart.grunnhoyde_moh > 175 and hoyeste + kart.grunnhoyde_moh < 240, "Høydene skal ligge mellom 175 og 240 moh, fikk %.1f–%.1f" % [laveste + kart.grunnhoyde_moh, hoyeste + kart.grunnhoyde_moh])


func test_hoyde_mellom_punkter_interpoleres() -> void:
	var kart := Hoydekart.last("res://assets/terreng/nyhus_dtm")
	var a := kart.hoyde(10, 20)
	var b := kart.hoyde(11, 20)
	sjekk_naer(kart.hoyde(10.5, 20), (a + b) * 0.5, 0.0001, "Midt mellom to punkter skal være gjennomsnittet")
	sjekk_naer(kart.hoyde(5000, 0), kart.hoyde(1024, 0), 0.0001, "Utenfor kartet skal kanthøyden brukes")


func test_kollisjonen_folger_hoydekartet() -> void:
	var hoved: Node3D = load("res://scenes/main.tscn").instantiate()
	tre.root.add_child(hoved)
	await vent_fysikk(2)
	var terreng: Terreng = hoved.get_node("Terreng")
	var rom := hoved.get_world_3d().direct_space_state
	var punkter := [Vector2(0, 0), Vector2(-500.3, 300.7), Vector2(800, -900), Vector2(-1000, 1000), Vector2(123.5, -456.25)]
	for p in punkter:
		var sporring := PhysicsRayQueryParameters3D.create(Vector3(p.x, 500, p.y), Vector3(p.x, -500, p.y))
		var treff := rom.intersect_ray(sporring)
		sjekk(not treff.is_empty(), "Strålen skal treffe bakken i %s" % p)
		if not treff.is_empty():
			sjekk_naer(treff.position.y, terreng.hoyde(p.x, p.y), 0.05, "Kollisjonshøyde i %s" % p)
	hoved.queue_free()
