extends "res://tests/test_base.gd"

var _hoved: Node3D


func _last() -> void:
	_hoved = load("res://scenes/main.tscn").instantiate()
	tre.root.add_child(_hoved)
	await vent_fysikk(2)


func _stråle_treffer(fra: Vector3, til: Vector3) -> Dictionary:
	var sporring := PhysicsRayQueryParameters3D.create(fra, til)
	return _hoved.get_world_3d().direct_space_state.intersect_ray(sporring)


func test_solhoyde_stemmer_for_ridabu() -> void:
	# Kontrollverdier fra NOAAs solkalkulator for 60,82 N, 11,17 Ø.
	var sankthans := Sol.posisjon(172, 13.0 + 20.0 / 60.0) # 21. juni, sommertid
	sjekk_naer(sankthans.x, 52.6, 0.5, "Solhøyde midt på dagen ved sommersolverv")
	sjekk_naer(sankthans.y, 180.0, 3.0, "Sola står i sør midt på dagen")
	var jul := Sol.posisjon(355, 12.0 + 15.0 / 60.0) # 21. desember, normaltid
	sjekk_naer(jul.x, 5.8, 0.5, "Solhøyde midt på dagen ved vintersolverv")
	sjekk(Sol.posisjon(355, 18.0).x < 0.0, "Sola har gått ned klokka seks på julaften")


func test_lyset_folger_sola() -> void:
	await _last()
	var sol: Sol = _hoved.get_node("Solstyring")
	var lys: DirectionalLight3D = _hoved.get_node("Sol")
	sol.dag = 172
	sol.klokke = 9.0
	# Lyset skinner i retning -Z i sin egen basis; om formiddagen kommer det fra sørøst og går mot nordvest.
	var lysretning := -lys.global_basis.z
	sjekk(lysretning.y < 0.0 and lysretning.x < 0.0 and lysretning.z < 0.0, "Formiddagslys skal gå ned mot nordvest, fikk %s" % lysretning)
	sol.klokke = 23.5
	sjekk(lys.light_energy < 0.2, "Lyset er svakt en sommernatt")
	_hoved.queue_free()


func test_alternativ_kan_slas_av_og_pa() -> void:
	await _last()
	var alt: Alternativer = _hoved.get_node("Alternativer")
	sjekk(alt.alternativer.size() >= 1, "Det skal finnes minst ett alternativ")
	var a: Dictionary = alt.alternativer[0]
	sjekk(a.get("eksempel", false), "Det første alternativet er merket som eksempel")
	var bygg: Nybygg = a.noder[0]
	var ned := func() -> Dictionary: return _stråle_treffer(Vector3(bygg.senter.x, 400, bygg.senter.y), Vector3(bygg.senter.x, -100, bygg.senter.y))
	sjekk(not bygg.visible, "Alternativer er av når programmet starter")
	alt.sett_aktiv(0, true)
	await vent_fysikk(2)
	sjekk(bygg.visible, "Nybygget vises når alternativet er på")
	var treff: Dictionary = ned.call()
	sjekk(not treff.is_empty() and absf(treff.position.y - (bygg.gulv_hoyde + bygg.mone)) < 0.5, "Nybygget har tak og kollisjon")
	sjekk_naer(alt.nytt_bebygd_areal(), bygg.lengde * bygg.bredde, 0.01, "Nytt bebygd areal")
	alt.sammenlign_med_i_dag = true
	await vent_fysikk(2)
	sjekk(not bygg.visible, "Tab viser gården slik den er i dag")
	treff = ned.call()
	sjekk(treff.is_empty() or treff.position.y < bygg.gulv_hoyde + 1.0, "Skjult nybygg kolliderer ikke")
	sjekk(not bygg.is_in_group("egne_bygg"), "Nybygg fjerner ikke dagens kartdata")
	_hoved.queue_free()
