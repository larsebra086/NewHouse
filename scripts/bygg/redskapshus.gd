## Redskapshuset øst på tunet, modellert etter Lars' bilder fra fire sider.
## Langt rødt bygg med stående panel, hvite hjørner og lavt saltak. Terrenget faller mot sør,
## så sørgavlen har høy betongsokkel med port nr. 2. Vestsiden har store hvite skyvedører.
## Lokal X peker mot nord og Z mot øst, så "x-" er sørgavlen og "z-" er vestsiden.
class_name Redskapshus
extends Gardsbygg


func _init() -> void:
	senter = Vector2(57.0, 33.5)
	vridning = 65.5
	lengde = 27.0
	bredde = 9.4
	gesims = 3.4
	mone = 5.6
	gulv_over_terreng = 0.1
	murhoyde_min = 0.3
	murfarge = Color(0.52, 0.52, 0.50)
	takfarge = Color(0.28, 0.29, 0.31)
	_sett_rodt()
	dekkmargin = [2.0, 2.0, 2.0, 2.0]


func _detaljer() -> void:
	var graa := _mat(Color(0.82, 0.82, 0.8))
	# Østsiden: rad med små vinduer høyt oppe.
	for i in 10:
		_vindu("z+", -10.8 + i * 2.4, 2.25, 0.65, 0.5, 1, 1)
	# Sørgavlen: port nr. 2 og hvit dør i sokkelen, tre vinduer og skilt oppe.
	var s := "x-"
	var bunn := _bakke(fasader[s].midt + fasader[s].ut * 1.0)
	_boks_paa(s, _panel, 0.3, bunn, 0.0, 3.4, -bunn, 0.03)
	_port(s, 0.9, bunn, 1.5, 2.3, graa)
	_port(s, -0.8, bunn, 0.9, 2.1, _hvit)
	_tekst(s, 2.2, bunn + 1.4, "2", 0.6)
	for u in [-3.0, 0.0, 3.0]:
		_vindu(s, u, 1.7, 1.0, 0.6, 1, 1)
	_boks_paa(s, _hvit, 0.4, 0.4, 0.02, 1.4, 1.0, 0.04)
	_tekst(s, 0.4, 0.95, "MINILAGER", 0.16, Color(0.6, 0.1, 0.08))
	# Vestsiden: fire store skyvedører med sorte hengsler og en rød dør.
	var v := "z-"
	for i in 4:
		var u := -11.2 + i * 1.7
		_port(v, u, 0, 1.6, 2.9, _hvit)
		for y in [0.5, 2.3]:
			_boks_paa(v, _lykt, u - 0.5, y, 0.06, 0.6, 0.06, 0.02)
	_port(v, 2.5, 0, 0.9, 2.1, _panel)
	_boks_paa(v, _lykt, -7.0, 3.0, 0.05, 0.3, 0.12, 0.2)
	# Nordgavlen: port nr. 3 og hvit dør.
	var n := "x+"
	_port(n, -0.6, 0, 1.5, 2.3, graa)
	_port(n, -2.3, 0, 0.9, 2.1, _hvit)
	_tekst(n, 0.9, 1.4, "3", 0.6)
	_boks_paa(n, _lykt, -0.6, 2.7, 0.05, 0.25, 0.15, 0.2)
