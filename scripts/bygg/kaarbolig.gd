## Kårboligen sør på tunet (Nyhusgutua 54), modellert etter Lars' bilder fra fire sider.
## Hvitt hus i to etasjer med stående panel og saltak. Mot sør et inngangsparti med gavlark og søyler,
## mot nord et lite inngangstak og en hekk, og på vestgavlen en utvendig trapp til andre etasje.
## Lokal X peker mot øst-sørøst og Z mot sør, så "z+" er sørfasaden og "x-" er vestgavlen.
class_name Kaarbolig
extends Gardsbygg

const ETASJE := 2.75


func _init() -> void:
	senter = Vector2(6.0, 26.5)
	vridning = -30.0
	lengde = 16.0
	bredde = 9.0
	gesims = 5.3
	mone = 8.0
	gulv_over_terreng = 0.5
	dekkmargin = [2.5, 9.0, 12.0, 3.0]


func _detaljer() -> void:
	_pipe_her(Vector3(-1.8, 0, 0), Vector2(0.6, 0.6), mone + 0.8)
	_pipe_her(Vector3(4.2, 0, 0), Vector2(0.6, 0.6), mone + 0.8)
	_sorfasade()
	_nordfasade()
	_ostgavl()
	_vestgavl()
	_hage()


func _sorfasade() -> void:
	var f := "z+"
	var e2 := ETASJE + 0.95
	for u in [-6.2, -3.8, -1.3, 1.3, 3.8, 6.2]:
		_vindu(f, u, e2, 1.0, 1.4)
	for u in [-6.2, -4.0, 4.0, 6.2]:
		_vindu(f, u, 0.9, 1.0, 1.4)
	for u in [-1.6, 1.6]:
		_vindu(f, u, 0.9, 0.9, 1.4)
	# Hoveddør med sidefelt.
	_port(f, 0, 0, 1.0, 2.2, _glass)
	for s in [-1.0, 1.0]:
		_boks_paa(f, _hvit, s * 0.7, 0.9, 0.0, 0.3, 1.3, 0.05)
		_boks_paa(f, _lykt, s * 0.95, 1.9, 0.05, 0.18, 0.3, 0.15)
	# Inngangsparti: plattform, fire søyler og gavlark over.
	var b := 5.4
	var d := 2.4
	var topp := 2.75
	_boks_paa(f, _mur, 0, -0.5, 0, b, 0.5, d)
	_boks_paa(f, _hvit, 0, -0.04, 0, b, 0.04, d)
	_kolliderer(Vector3(b, 0.5, d), _paa(f, 0, -0.25, d / 2))
	for u in [-b / 2 + 0.2, -0.9, 0.9, b / 2 - 0.2]:
		_boks_paa(f, _hvit, u, 0, d - 0.35, 0.24, topp, 0.24)
	_boks_paa(f, _hvit, 0, topp, 0, b + 0.2, 0.3, d + 0.1)
	var ark_topp := topp + 0.3 + 1.4
	var fasade: Dictionary = fasader[f]
	var hoyre: Vector3 = fasade.hoyre
	var ut: Vector3 = fasade.ut
	var m: Vector3 = fasade.midt
	var hb := b / 2 + 0.3
	for side in [-1.0, 1.0]:
		var a: Vector3 = m + hoyre * side * hb + Vector3.UP * (topp + 0.3)
		var c: Vector3 = m + Vector3.UP * ark_topp
		var tak_a: Vector3 = a + ut * (d + 0.4)
		var tak_c: Vector3 = c + ut * (d + 0.4)
		var opp := Vector3.UP * 0.1
		_b.firkant(_tak, a + opp, tak_a + opp, tak_c + opp, c + opp, Vector3.UP)
		_b.firkant(_hvit, a, tak_a, tak_c, c, Vector3.DOWN)
	# Trekanten foran (gavlarkens gavl).
	var g := m + ut * (d + 0.05)
	_b.trekant(_panel, g + hoyre * (b / 2) + Vector3.UP * (topp + 0.3), g + Vector3.UP * (ark_topp - 0.05), g - hoyre * (b / 2) + Vector3.UP * (topp + 0.3), ut)
	# Trinn ned til gangen.
	var bunn := _bakke(m + ut * (d + 1.0))
	var trinn := maxi(1, roundi(-bunn / 0.17))
	for i in trinn:
		_boks_paa(f, _mur, 0, bunn - 0.2, d + 0.32 * i, 2.4, -0.17 * (i + 1) - bunn + 0.37, 0.32)


func _nordfasade() -> void:
	var f := "z-"
	var e2 := ETASJE + 0.95
	for u in [-6.2, -3.8, -1.3, 1.3, 3.8, 6.2]:
		_vindu(f, u, e2, 1.0, 1.4)
	for u in [-6.2, -3.8, -1.3, 5.2]:
		_vindu(f, u, 0.9, 1.0, 1.4)
	# Dør med lite inngangstak og lykter.
	_port(f, 2.6, 0, 1.0, 2.2, _panel)
	_vindu(f, 2.6, 1.4, 0.5, 0.6, 2, 2)
	for s in [-1.0, 1.0]:
		_boks_paa(f, _lykt, 2.6 + s * 0.85, 1.9, 0.05, 0.18, 0.3, 0.15)
	var fasade: Dictionary = fasader[f]
	var hoyre: Vector3 = fasade.hoyre
	var ut: Vector3 = fasade.ut
	var m: Vector3 = fasade.midt + hoyre * 2.6
	for side in [-1.0, 1.0]:
		var a: Vector3 = m + hoyre * side * 1.0 + Vector3.UP * 2.5
		var c: Vector3 = m + Vector3.UP * 3.1
		_b.firkant(_tak, a, a + ut * 1.0, c + ut * 1.0, c, Vector3.UP)
		_b.firkant(_hvit, a, a + ut * 1.0, c + ut * 1.0, c, Vector3.DOWN)
	_boks_paa(f, _mur, 2.6, -0.5, 0, 1.8, 0.5, 1.2)
	_hekk(Vector2(-7.8, -bredde / 2 - 1.3), Vector2(1.4, -bredde / 2 - 1.3), 0.9, 0.7)
	_hekk(Vector2(3.8, -bredde / 2 - 1.3), Vector2(7.6, -bredde / 2 - 1.3), 0.9, 0.7)


func _ostgavl() -> void:
	var f := "x+"
	for u in [-1.8, 1.8]:
		_vindu(f, u, 0.9, 1.0, 1.4)
		_vindu(f, u, ETASJE + 0.95, 1.0, 1.4)
	_vindu(f, 0, gesims + 0.3, 0.7, 1.0, 2, 2)


## Vestgavlen med utvendig trapp til en dør i andre etasje, husnummer 54 og et lite tilbygg.
func _vestgavl() -> void:
	var f := "x-"
	_vindu(f, -2.2, 0.9, 1.0, 1.4)
	_vindu(f, -2.2, ETASJE + 0.95, 1.0, 1.4)
	_vindu(f, 1.7, ETASJE + 0.95, 1.0, 1.4)
	_vindu(f, 0, gesims + 0.3, 0.7, 1.0, 2, 2)
	_port(f, -0.4, ETASJE + 0.3, 0.9, 2.1, _panel)
	_tekst(f, 1.9, 1.7, "54", 0.35, Color(0.2, 0.2, 0.2))
	# Repos utenfor døren i andre etasje.
	var repos_y := ETASJE + 0.3
	_boks_paa(f, _hvit, -0.6, repos_y - 0.15, 0, 2.2, 0.15, 1.2)
	_kolliderer(Vector3(2.2, 0.15, 1.2), _paa(f, -0.6, repos_y - 0.075, 0.6))
	_rekkverk(f, Vector2(-1.7, 1.2), Vector2(0.5, 1.2), repos_y)
	_rekkverk(f, Vector2(-1.7, 0.05), Vector2(-1.7, 1.2), repos_y)
	for u in [-1.6, 0.4]:
		_boks_paa(f, _hvit, u, _bakke(fasader[f].midt + fasader[f].hoyre * u) , 1.05, 0.1, repos_y - _bakke(fasader[f].midt + fasader[f].hoyre * u), 0.1)
	# Trappen går langs veggen mot sør (mot høyre sett fra vest).
	var fra := 0.5
	var bunn := _bakke(fasader[f].midt + fasader[f].hoyre * 4.0 + fasader[f].ut * 0.6)
	var trinn := maxi(1, roundi((repos_y - bunn) / 0.18))
	var stig := (repos_y - bunn) / trinn
	for i in trinn:
		var y := repos_y - stig * (i + 1)
		_boks_paa(f, _hvit, fra + 0.25 * i + 0.125, y, 0.05, 0.25, 0.05, 1.0)
	var slutt := fra + 0.25 * trinn
	var a: Vector3 = fasader[f].midt + fasader[f].hoyre * fra + fasader[f].ut * 1.1 + Vector3.UP * (repos_y + 1.0)
	var c: Vector3 = fasader[f].midt + fasader[f].hoyre * slutt + fasader[f].ut * 1.1 + Vector3.UP * (bunn + 1.0)
	var langs := (c - a).normalized()
	_b.boks(_hvit, Vector3(a.distance_to(c), 0.06, 0.08), Transform3D(Basis(langs, Vector3.UP.slide(langs).normalized(), langs.cross(Vector3.UP).normalized()), (a + c) / 2))
	for i in int(a.distance_to(c) / 0.14):
		var p := a.lerp(c, i * 0.14 / a.distance_to(c))
		_b.boks(_hvit, Vector3(0.035, 1.0, 0.035), Transform3D(Basis(), p - Vector3.UP * 0.5))
	var vinkel := atan2(repos_y - bunn, slutt - fra)
	var hoyre: Vector3 = fasader[f].hoyre
	var rampe_basis := Basis(hoyre, Vector3.UP, fasader[f].ut).rotated(fasader[f].ut, -vinkel)
	_kolliderer(Vector3(sqrt(pow(slutt - fra, 2) + pow(repos_y - bunn, 2)), 0.15, 1.0), Transform3D(rampe_basis, fasader[f].midt + hoyre * (fra + slutt) / 2 + fasader[f].ut * 0.55 + Vector3.UP * (repos_y + bunn) / 2))
	# Lite tilbygg med inngang ved sørhjørnet.
	var tb := Vector3(-lengde / 2 - 1.1, 0, bredde / 2 - 1.2)
	_b.boks(_panel, Vector3(2.2, 2.5, 2.4), Transform3D(Basis(), tb + Vector3.UP * 1.25))
	_b.boks(_hvit, Vector3(2.5, 0.15, 2.7), Transform3D(Basis(), tb + Vector3.UP * 2.55))
	_kolliderer(Vector3(2.2, 2.5, 2.4), Transform3D(Basis(), tb + Vector3.UP * 1.25))
	_b.boks(_glass, Vector3(0.05, 2.0, 0.9), Transform3D(Basis(), tb + Vector3(-1.11, 1.0, 0.3)))


## Flaggstang og hvitt stakittgjerde på tunet ved kårboligen.
func _hage() -> void:
	var stang := Vector3(-lengde / 2 - 6.0, 0, 2.0)
	var bunn := _bakke(stang)
	var sylinder := CylinderMesh.new()
	sylinder.top_radius = 0.04
	sylinder.bottom_radius = 0.07
	sylinder.height = 10.0
	_b._st(_hvit).append_from(sylinder, 0, Transform3D(Basis(), stang + Vector3.UP * (bunn + 5.0)))
	var kule := SphereMesh.new()
	kule.radius = 0.08
	kule.height = 0.16
	_b._st(_hvit).append_from(kule, 0, Transform3D(Basis(), stang + Vector3.UP * (bunn + 10.05)))
	_kolliderer(Vector3(0.15, 3.0, 0.15), Transform3D(Basis(), stang + Vector3.UP * (bunn + 1.5)))
	_stakitt(Vector2(lengde / 2 + 0.5, -bredde / 2 - 1.5), Vector2(lengde / 2 + 11.0, -bredde / 2 - 1.5))
	_stakitt(Vector2(-lengde / 2 - 2.6, bredde / 2 + 2.0), Vector2(-lengde / 2 - 10.0, bredde / 2 + 2.0))
	# Hekker langs gangen fra inngangspartiet mot sør.
	for s in [-1.0, 1.0]:
		_hekk(Vector2(s * 1.7, bredde / 2 + 4.0), Vector2(s * 1.7, bredde / 2 + 10.0), 1.2, 0.8)
	# Hekk rundt plenen sør og øst for huset, slik flyfotoene viser, med åpning der gangen går gjennom.
	var sor := bredde / 2 + 10.0
	var ost := lengde / 2 + 3.0
	_hekk(Vector2(-lengde / 2, sor), Vector2(-1.7, sor), 1.3, 0.8)
	_hekk(Vector2(1.7, sor), Vector2(ost, sor), 1.3, 0.8)
	_hekk(Vector2(ost, -bredde / 2), Vector2(ost, sor), 1.3, 0.8)
