## Hovedbygningen på Nyhus, modellert etter Lars' bilder fra fire sider og Kartverkets overflatemodell.
## Hvitt trehus med stående panel, to fulle etasjer og loft, saltak med mørk takstein og to piper.
## Inngangsparti med blå dobbeltdør og balkong mot øst, stor terrasse med trapper mot vest.
## Lokal X peker mot nord og Z mot øst, så "x+" er nordgavlen og "z+" er østfasaden.
class_name Vaaningshus
extends Gardsbygg

const VRIDNING := 73.0 # grader, mønet går ca. 17° øst for nord
const ETASJE := 2.85

var _markise: StandardMaterial3D


func _init() -> void:
	senter = Vector2(-5.0, -3.0)
	vridning = VRIDNING
	lengde = 17.5
	bredde = 11.0
	gesims = 5.7
	mone = 8.7
	gulv_over_terreng = 0.45
	dekkmargin = [3.0, 3.0, 3.5, 7.0]


func _detaljer() -> void:
	_markise = _mat(Color(1, 1, 1))
	_markise.albedo_texture = _stripetekstur(64, 4, Color(0.92, 0.92, 0.9), Color(0.16, 0.18, 0.16), true)
	_markise.uv1_triplanar = true
	_markise.uv1_scale = Vector3(3, 3, 3)
	_bygg()


func _bygg() -> void:
	_piper()
	_ostfasade()
	_vestfasade()
	_gavler()
	_soyletraer()


func _piper() -> void:
	# To piper, slik bildene fra øst og vest viser: midt på mønet og ved nordgavlen på vestsiden.
	# Flyfotoet fra vest viser også mønet nord–sør.
	_pipe_her(Vector3(0.6, 0, 0), Vector2(0.7, 0.9), mone + 1.0)
	_pipe_her(Vector3(lengde / 2 - 0.7, 0, -2.6), Vector2(0.9, 0.9), mone + 0.6)



## Østfasaden mot tunet: inngangsparti med blå dobbeltdør, søyler og balkong over.
func _ostfasade() -> void:
	var f := "z+"
	var e2 := ETASJE + 0.95
	for u in [-6.0, -3.4, 5.4]:
		_vindu(f, u, 0.95, 1.05, 1.45)
		_vindu(f, u, e2, 1.05, 1.45)
	_vindu(f, 0.0, e2 - 0.4, 1.0, 1.85, 2, 4) # balkongdør
	# Dobbeltdør med karm, felter og lykter.
	_boks_paa(f, _dor, 0, 0, 0, 1.5, 2.35, 0.06)
	for s in [-1.0, 1.0]:
		_boks_paa(f, _hvit, s * 0.82, 0, 0, 0.12, 2.45, 0.09)
		_boks_paa(f, _dor, s * 0.37, 0.35, 0.06, 0.5, 0.75, 0.02)
		_boks_paa(f, _dor, s * 0.37, 1.3, 0.06, 0.5, 0.85, 0.02)
		_boks_paa(f, _lykt, s * 1.35, 1.85, 0.05, 0.2, 0.35, 0.18)
	_boks_paa(f, _hvit, 0, 2.35, 0, 1.76, 0.14, 0.09)
	# Inngangsparti: plattform, fire søyler og balkong.
	var dybde := 1.7
	var bredde := 3.6
	_boks_paa(f, _mur, 0, -0.5, 0, bredde, 0.5, dybde)
	_kolliderer(Vector3(bredde, 0.5, dybde), _paa(f, 0, -0.25, dybde / 2))
	for s in [-1.0, 1.0]:
		for d in [0.25, dybde - 0.2]:
			_boks_paa(f, _hvit, s * (bredde / 2 - 0.2), 0, d - 0.12, 0.24, ETASJE, 0.24)
	_boks_paa(f, _hvit, 0, ETASJE, 0, bredde + 0.2, 0.3, dybde + 0.1)
	_kolliderer(Vector3(bredde + 0.2, 0.3, dybde + 0.1), _paa(f, 0, ETASJE + 0.15, (dybde + 0.1) / 2))
	var gulv2 := ETASJE + 0.3
	_rekkverk(f, Vector2(-bredde / 2, dybde), Vector2(bredde / 2, dybde), gulv2)
	_rekkverk(f, Vector2(-bredde / 2, 0.05), Vector2(-bredde / 2, dybde), gulv2)
	_rekkverk(f, Vector2(bredde / 2, 0.05), Vector2(bredde / 2, dybde), gulv2)
	# Trinn ned fra plattformen.
	var bunn := _bakke(Vector3(0, 0, bredde / 2 + dybde + 0.5))
	var trinn := maxi(1, roundi(-bunn / 0.17))
	for i in trinn:
		var y := -0.17 * (i + 1)
		_boks_paa(f, _mur, 0, bunn - 0.2, dybde + 0.32 * i, bredde - 0.6, y - bunn + 0.2 + 0.17, 0.32)


## Vestfasaden mot hagen: glassdører under et takoverbygg, stor terrasse med rekkverk og trapper.
func _vestfasade() -> void:
	var f := "z-"
	var e2 := ETASJE + 0.95
	for u in [-6.6, -3.3, 3.3, 6.6]:
		_vindu(f, u, e2, 1.05, 1.45)
	_vindu(f, 0.0, e2, 1.75, 1.45, 3, 3)
	_vindu(f, -7.2, 0.95, 0.9, 1.35)
	_vindu(f, 7.2, 0.95, 0.9, 1.35)
	for u in [-4.6, 4.6]:
		_vindu(f, u, 0.95, 1.6, 1.35, 3, 3)
	for u in [-1.55, 0.0, 1.55]:
		_vindu(f, u, 0.05, 1.25, 2.3, 2, 4) # glassdører ut mot terrassen
	# Takoverbygg over 1. etasje.
	var ut := 2.4
	_boks_paa(f, _hvit, 0, ETASJE - 0.1, 0, 13.6, 0.22, ut)
	_b.boks(_tak, Vector3(13.6, 0.06, ut), _paa(f, 0, ETASJE + 0.15, ut / 2))
	for u in [-6.6, -2.4, 2.4, 6.6]:
		_boks_paa(f, _hvit, u, 0, ut - 0.2, 0.18, ETASJE - 0.1, 0.18)
	for u in [-4.6, 4.6]:
		_b.boks(_markise, Vector3(2.6, 0.45, 0.9), Transform3D(_paa(f, u, ETASJE - 0.35, 0.6).basis.rotated(_paa(f, 0, 0, 0).basis.x, -0.35), _paa(f, u, ETASJE - 0.35, 0.6).origin))
	# Terrassen ligger på gulvhøyde og stikker 4,2 m ut.
	var dybde := 4.2
	var halv := 9.6
	var lav := _bakke(Vector3(0, 0, -bredde / 2 - dybde))
	_boks_paa(f, _hvit, 0, -0.2, 0, halv * 2, 0.2, dybde)
	_boks_paa(f, _mur, 0, lav - 0.2, 0.05, halv * 2 - 0.1, -lav - 0.0, dybde - 0.1)
	_kolliderer(Vector3(halv * 2, 0.2 - lav, dybde), _paa(f, 0, (lav - 0.2) / 2, dybde / 2))
	_rekkverk(f, Vector2(-halv, dybde), Vector2(-1.7, dybde), 0.0)
	_rekkverk(f, Vector2(1.7, dybde), Vector2(halv, dybde), 0.0)
	_rekkverk(f, Vector2(-halv, 0.0), Vector2(-halv, dybde - 1.3), 0.0)
	_rekkverk(f, Vector2(halv, 0.0), Vector2(halv, dybde - 1.3), 0.0)
	_trapp(f, 0, dybde, 3.2, 0.0)
	# Steinsokkel foran hovedtrappen.
	var foran := dybde + 0.3 * roundi(-lav / 0.18)
	_boks_paa(f, _mur, 0, _bakke(Vector3(0, 0, -bredde / 2 - foran - 1)) - 0.3, foran, 3.8, 0.6, 1.2)
	# Sidetrapper ved hver ende.
	for s in [-1.0, 1.0]:
		_trapp(f, s * (halv - 0.65), dybde - 1.3, 1.2, 0.0)
	# Rund steinlagt plass nedenfor hovedtrappen, slik flyfotoene viser.
	var r := 2.8
	var plass_d := foran + 1.2 + r
	var plass: Vector3 = (fasader[f].midt as Vector3) + (fasader[f].ut as Vector3) * plass_d
	var skive := CylinderMesh.new()
	skive.top_radius = r
	skive.bottom_radius = r
	skive.height = 0.5
	skive.radial_segments = 24
	_b._st(_mur).append_from(skive, 0, Transform3D(Basis(), plass + Vector3.UP * (_bakke(plass) - 0.2)))


## Gavlene: to vinduer i hver etasje og ett loftsvindu.
func _gavler() -> void:
	for f in ["x+", "x-"]:
		for u in [-2.4, 2.4]:
			_vindu(f, u, 0.95, 1.05, 1.45)
			_vindu(f, u, ETASJE + 0.95, 1.05, 1.45)
		_vindu(f, 0, gesims + 0.3, 0.9, 1.5, 2, 3)


## Søyletrær på hver side av inngangspartiet.
func _soyletraer() -> void:
	var f: Dictionary = fasader["z+"]
	for u in [-8.2, -6.9, 7.0, 8.4]:
		var p: Vector3 = f.midt + f.hoyre * u + f.ut * (3.2 + absf(u) * 0.05)
		var bunn := _bakke(p)
		var h := 8.5 + fmod(absf(u) * 7.3, 1.5)
		var kjegle := CylinderMesh.new()
		kjegle.top_radius = 0.15
		kjegle.bottom_radius = 1.1
		kjegle.height = h - 0.6
		kjegle.radial_segments = 10
		var t := Transform3D(Basis(), Vector3(p.x, bunn + 0.6 + (h - 0.6) / 2, p.z))
		_b._st(_tre_gronn).append_from(kjegle, 0, t)
		_kolliderer(Vector3(0.6, 2.0, 0.6), Transform3D(Basis(), Vector3(p.x, bunn + 1.0, p.z)))
