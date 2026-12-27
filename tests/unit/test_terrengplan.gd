extends "res://tests/test_base.gd"

var _hoved: Node3D


func _last() -> void:
	_hoved = load("res://scenes/main.tscn").instantiate()
	tre.root.add_child(_hoved)
	await vent_fysikk(2)
	var t: Terreng = _hoved.get_node("Terreng")
	t.plan.hoyde.fill(0.0)
	t.plan.underlag.fill(0)


func _stråle_ned(x: float, z: float) -> float:
	var sporring := PhysicsRayQueryParameters3D.create(Vector3(x, 400, z), Vector3(x, -100, z))
	var treff := _hoved.get_world_3d().direct_space_state.intersect_ray(sporring)
	return treff.position.y if not treff.is_empty() else -INF


func test_heving_endrer_terrenget_men_ikke_dagens_terreng() -> void:
	var plan := TerrengPlan.new()
	plan.heve(Vector2(30, -60), 5.0, 2.0)
	sjekk_naer(plan.endring(30, -60), 2.0, 0.01, "Midten heves med hele høyden")
	sjekk_naer(plan.endring(30, -54), 0.0, 0.01, "Utenfor penselen er terrenget uendret")
	sjekk(plan.endring(32, -60) > 0.0 and plan.endring(32, -60) < 2.0, "Kanten av penselen heves mindre")
	plan.start_strok()
	plan.heve(Vector2(30, -60), 5.0, 1.0)
	plan.angre()
	sjekk_naer(plan.endring(30, -60), 2.0, 0.01, "Angre fjerner bare siste strøk")


func test_jevne_gir_flat_plass() -> void:
	var plan := TerrengPlan.new()
	var skra := func(x: float, z: float) -> float: return x * 0.2
	for i in 30:
		plan.jevne(Vector2(0, 0), 8.0, 1.0, 1.0, skra)
	for x in [-3.0, 0.0, 3.0]:
		sjekk_naer(skra.call(x, 0.0) + plan.endring(x, 0), 1.0, 0.05, "Jevnet høyde i x = %.0f" % x)


func test_lagring_og_lasting() -> void:
	var plan := TerrengPlan.new()
	plan.heve(Vector2(10, 10), 4.0, -1.5)
	plan.male(Vector2(-20, 5), 3.0, TerrengPlan.Underlag.ASFALT)
	sjekk(plan.lagre("user://test_terrengplan.plan"), "Planen lagres")
	var lest := TerrengPlan.new()
	sjekk(lest.last("user://test_terrengplan.plan"), "Planen leses")
	sjekk_naer(lest.endring(10, 10), -1.5, 0.01, "Høydeendringen er med")
	sjekk(lest.underlag_pa(-20, 5) == TerrengPlan.Underlag.ASFALT, "Malt underlag er med")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_terrengplan.plan"))


func test_plan_virker_i_spillet_og_tab_viser_dagens_terreng() -> void:
	await _last()
	var terreng: Terreng = _hoved.get_node("Terreng")
	var red: Terrengredigering = _hoved.get_node("Terrengredigering")
	var x := 20.0
	var z := -60.0
	var for_endring := terreng.hoyde(x, z)
	red.verktoy = Terrengredigering.Verktoy.HEVE
	red.radius = 6.0
	red.styrke = 1.0
	red.bruk_pensel_pa(Vector2(x, z), 3.0)
	sjekk_naer(terreng.hoyde(x, z) - for_endring, 3.0, 0.05, "Terrenget er hevet 3 m")
	terreng.oppdater_kollisjon()
	await vent_fysikk(2)
	sjekk_naer(_stråle_ned(x, z), for_endring + 3.0, 0.1, "Kollisjonen følger det hevede terrenget")
	red.verktoy = Terrengredigering.Verktoy.MALE
	red.underlag = TerrengPlan.Underlag.ASFALT
	red.bruk_pensel_pa(Vector2(x, z), 0.1)
	sjekk(terreng.underlag_pa(x, z) == "asfalt", "Malt asfalt gir asfalt som underlag")
	terreng.vis_plan = false
	await vent_fysikk(2)
	sjekk_naer(terreng.hoyde(x, z), for_endring, 0.01, "Dagens terreng vises uten planen")
	sjekk_naer(_stråle_ned(x, z), for_endring, 0.1, "Kollisjonen følger dagens terreng")
	sjekk(terreng.underlag_pa(x, z) != "asfalt", "Dagens underlag vises uten planen")
	terreng.vis_plan = true
	_hoved.queue_free()
