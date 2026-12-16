extends "res://tests/test_base.gd"

const STIV := 1e11


func test_fritt_opplagt_bjelke_med_jevn_last() -> void:
	# Kjente formler: M = qL²/8 og δ = 5qL⁴/(384EI)
	var ei := 11.0e9 * Trelast.treghetsmoment(Vector2i(48, 198))
	var q := 2000.0
	var l := 3.0
	var sys := Bjelkesystem.new(0.0, l)
	var b := sys.legg_til_bjelke(ei, q)
	var s1 := sys.stotte(b, 0.0, 0.0, STIV)
	var s2 := sys.stotte(b, l, 0.0, STIV)
	sjekk(sys.los(), "Systemet skal kunne løses")
	sjekk_naer(sys.maks_moment(b), q * l * l / 8.0, 1.0, "Moment midt på")
	sjekk_naer(sys.nedboyning(b) * 1000, 5 * q * pow(l, 4) / (384 * ei) * 1000, 0.05, "Nedbøyning i mm")
	sjekk_naer(sys.kraft(s1), q * l / 2, 1.0, "Venstre opplegg")
	sjekk_naer(sys.kraft(s2), q * l / 2, 1.0, "Høyre opplegg")


func test_punktlast_midt_pa() -> void:
	var ei := 1.0e6
	var sys := Bjelkesystem.new(0.0, 2.0)
	var b := sys.legg_til_bjelke(ei, 0.0)
	sys.stotte(b, 0.0, 0.0, STIV)
	sys.stotte(b, 2.0, 0.0, STIV)
	sys.punktlast(b, 1.0, 1000.0)
	sys.los()
	sjekk_naer(sys.maks_moment(b), 1000.0 * 2.0 / 4.0, 1.0, "PL/4")
	sjekk_naer(sys.nedboyning(b), 1000.0 * 8.0 / (48 * ei), 1e-5, "PL³/48EI")


func test_to_felt_gir_storre_midtstotte() -> void:
	# Kontinuerlig bjelke over tre støtter: midtstøtten tar 1,25 qL.
	var sys := Bjelkesystem.new(0.0, 3.0)
	var b := sys.legg_til_bjelke(5.0e5, 1000.0)
	sys.stotte(b, 0.0, 0.0, STIV)
	var midt := sys.stotte(b, 1.5, 0.0, STIV)
	sys.stotte(b, 3.0, 0.0, STIV)
	sys.los()
	sjekk_naer(sys.kraft(midt), 1.25 * 1000.0 * 1.5, 2.0, "Midtstøtte")


func test_lav_stotte_slipper_kontakt() -> void:
	# Et fundament som står 20 mm for lavt bærer ingenting når bjelken er stiv nok.
	var ei := 11.0e9 * Trelast.treghetsmoment(Vector2i(48, 198))
	var sys := Bjelkesystem.new(0.0, 3.0)
	var b := sys.legg_til_bjelke(ei, 500.0)
	var s1 := sys.stotte(b, 0.0, 0.0, STIV)
	var midt := sys.stotte(b, 1.5, -0.020, STIV)
	sys.stotte(b, 3.0, 0.0, STIV)
	sys.los()
	sjekk(not sys.er_aktiv(midt), "Midtstøtten skal ha sluppet")
	sjekk(sys.glipe(midt) > 0.015, "Det skal være glipe over midtstøtten, fikk %.1f mm" % (sys.glipe(midt) * 1000))
	sjekk_naer(sys.kraft(s1), 750.0, 2.0, "Endestøtten tar halve lasten")


func test_lav_stotte_tar_last_nar_bjelken_er_myk() -> void:
	# En myk bjelke bøyer seg ned på et fundament som bare er litt for lavt.
	var sys := Bjelkesystem.new(0.0, 3.0)
	var b := sys.legg_til_bjelke(2.0e4, 1000.0)
	sys.stotte(b, 0.0, 0.0, STIV)
	var midt := sys.stotte(b, 1.5, -0.002, STIV)
	sys.stotte(b, 3.0, 0.0, STIV)
	sys.los()
	sjekk(sys.er_aktiv(midt), "Bjelken skal legge seg ned på midtstøtten")
	sjekk(sys.kraft(midt) > 500.0, "Midtstøtten skal ta last")


func test_stender_mellom_to_bjelker() -> void:
	# Rem på tre stendere, svill på tre fundamenter. Lasten skal gå hele veien ned.
	var sys := Bjelkesystem.new(0.0, 3.0)
	var rem := sys.legg_til_bjelke(3.0e5, 1000.0)
	var svill := sys.legg_til_bjelke(3.0e5, 0.0)
	var f := []
	for x in [0.0, 1.5, 3.0]:
		sys.kobling(rem, svill, x, 5.0e7)
		f.append(sys.stotte(svill, x, 0.0, STIV))
	sys.los()
	var sum := 0.0
	for i in f:
		sum += sys.kraft(i)
	sjekk_naer(sum, 3000.0, 2.0, "Fundamentene skal bære hele lasten")


func test_bjelke_uten_stotte_faller() -> void:
	var sys := Bjelkesystem.new(0.0, 2.0)
	var b := sys.legg_til_bjelke(1.0e5, 100.0)
	sys.stotte(b, 0.4, 0.0, STIV)
	sys.los()
	sjekk(sys.har_falt(b), "En bjelke på én støtte skal vippe ned")
