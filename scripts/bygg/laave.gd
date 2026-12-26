## Låven nord på tunet, modellert etter Lars' bilder fra vest, sør og øst.
## Lang og rød med stående panel, hvite hjørner og vindskier, saltak med solceller over det meste av takflaten mot sør
## og et tårn med spir og værhane mot vestenden. Låvebru med steinmur opp til porten i østgavlen.
## Lokal X peker mot øst og Z mot sør, så "x-" er vestgavlen og "z+" er sørsiden.
class_name Laave
extends Gardsbygg

var _graa: StandardMaterial3D
var _solcelle: StandardMaterial3D
var _stein: StandardMaterial3D


func _init() -> void:
	senter = Vector2(49.9, -9.7)
	vridning = -16.7
	lengde = 32.5
	bredde = 12.4
	gesims = 5.0
	mone = 9.9
	gulv_fra_laveste = true
	gulv_over_terreng = 0.05
	murhoyde_min = 0.25
	murfarge = Color(0.86, 0.86, 0.84)
	takfarge = Color(0.24, 0.24, 0.26)
	_sett_rodt()
	dekkmargin = [12.0, 2.5, 3.0, 4.0]


func _detaljer() -> void:
	_graa = _mat(Color(0.72, 0.73, 0.73))
	_graa.albedo_texture = _stripetekstur(4, 32, Color(0.75, 0.76, 0.76), Color(0.55, 0.56, 0.56), false)
	_graa.uv1_triplanar = true
	_graa.uv1_scale = Vector3(2, 2, 2)
	_solcelle = _mat(Color(0.05, 0.07, 0.12))
	_solcelle.roughness = 0.25
	_solcelle.metallic = 0.4
	_stein = _mat(Color(0.42, 0.42, 0.40))
	_vestgavl()
	_sorside()
	_ostgavl()
	_taarn()
	_bod()
	_solceller()


## Tre grå garasjeporter nede og to hvite vinduer oppe.
func _vestgavl() -> void:
	var f := "x-"
	_port(f, -3.6, 0, 2.9, 2.7, _graa)
	_port(f, -0.1, 0, 2.9, 2.7, _graa)
	_port(f, 3.4, 0, 2.0, 2.7, _graa)
	_boks_paa(f, _panel.duplicate(), 0, 3.35, 0.02, bredde, 0.12, 0.06)
	for u in [-1.7, 1.7]:
		_vindu(f, u, 6.1, 0.75, 0.6, 2, 2)
	_tekst(f, 2.1, 2.3, "11", 0.2)
	# Betongrampe langs gavlen mot sør.
	var m: Vector3 = fasader[f].midt + fasader[f].hoyre * (bredde / 2 + 1.4)
	var bunn := _bakke(m)
	_b.boks(_mur, Vector3(5.0, 0.6, 2.4), Transform3D(Basis(), m + Vector3(2.0, bunn + 0.3, 0)))


## To hvite dobbeltporter, en hvit dør, luftelemmer oppe og et hvitt tilbygg i østenden.
func _sorside() -> void:
	var f := "z+"
	_port(f, -9.0, 0, 3.0, 2.8, _hvit)
	_port(f, -2.5, 0, 3.0, 2.8, _hvit)
	for u in [-9.0, -2.5]:
		_boks_paa(f, _pipe, u, 0.1, 0.06, 0.03, 2.6, 0.02)
		_boks_paa(f, _lykt, u, 3.0, 0.05, 0.25, 0.15, 0.2)
	_port(f, 3.2, 0, 1.0, 2.1, _hvit)
	for u in [-14.0, -11.0, -5.5, 0.5, 6.0, 9.5]:
		_luftelem(f, u, 3.3)
	# Hvitt tilbygg i østenden.
	_boks_paa(f, _hvit, 13.0, 0, 0.02, 6.5, 2.9, 0.08)
	_port(f, 13.0, 0, 3.6, 2.6, _hvit, _pipe)


## Låvebru med steinmur opp til en hvit port, luftelemmer og vindu oppe.
func _ostgavl() -> void:
	var f := "x+"
	var port_y := 1.7
	_port(f, 0, port_y, 3.6, 3.0, _hvit)
	for u in [-3.6, 3.6]:
		_luftelem(f, u, port_y + 1.0)
	_vindu(f, 0, 6.4, 0.75, 0.7, 2, 2)
	# Brua: dekke som går ned fra porten til bakken, med steinmur på sidene.
	var lengde_bru := 9.0
	var fasade: Dictionary = fasader[f]
	var ut: Vector3 = fasade.ut
	var hoyre: Vector3 = fasade.hoyre
	var start: Vector3 = fasade.midt
	var bunn := _bakke(start + ut * (lengde_bru + 0.5))
	var fall := port_y - bunn
	var vinkel := atan2(fall, lengde_bru)
	var dekke_basis := Basis(hoyre, Vector3.UP, ut).rotated(hoyre, vinkel)
	var dekke_midt := start + ut * (lengde_bru / 2) + Vector3.UP * ((port_y + bunn) / 2 - 0.15)
	var skra := sqrt(lengde_bru * lengde_bru + fall * fall)
	_b.boks(_stein, Vector3(4.2, 0.3, skra), Transform3D(dekke_basis, dekke_midt))
	_kolliderer(Vector3(4.2, 0.3, skra), Transform3D(dekke_basis, dekke_midt))
	for s in [-1.0, 1.0]:
		for i in 9:
			var d := (i + 0.5) * lengde_bru / 9
			var topp := port_y - fall * d / lengde_bru + 0.45
			var b := _bakke(start + ut * d + hoyre * s * 2.4)
			_b.boks(_stein, Vector3(0.6, topp - b + 0.3, lengde_bru / 9 + 0.02), Transform3D(Basis(hoyre, Vector3.UP, ut), start + ut * d + hoyre * s * 2.4 + Vector3.UP * ((topp + b - 0.3) / 2)))
		_b.boks(_lykt, Vector3(0.12, 0.3, lengde_bru), Transform3D(dekke_basis, dekke_midt + hoyre * s * 2.4 + Vector3.UP * 0.75))


## Tårn med vinduer, spir og værhane mot vestenden.
func _taarn() -> void:
	var p := Vector3(-lengde / 2 + 2.6, 0, 0)
	var bunn := mone - 0.8
	var h := 2.4
	var s := 1.4
	_b.boks(_panel, Vector3(s, h, s), Transform3D(Basis(), p + Vector3.UP * (bunn + h / 2)))
	for x in [-s / 2, s / 2]:
		for z in [-s / 2, s / 2]:
			_b.boks(_hvit, Vector3(0.1, h, 0.1), Transform3D(Basis(), p + Vector3(x, bunn + h / 2, z)))
	for retning in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var plass: Vector3 = p + retning * (s / 2 + 0.01) + Vector3.UP * (bunn + 1.6)
		var basis: Basis = Basis(retning.cross(Vector3.UP).normalized() * -1, Vector3.UP, retning)
		_b.boks(_hvit, Vector3(0.55, 0.6, 0.04), Transform3D(basis, plass))
		_b.boks(_glass, Vector3(0.4, 0.45, 0.04), Transform3D(basis, plass + retning * 0.02))
	_b.boks(_hvit, Vector3(s + 0.3, 0.15, s + 0.3), Transform3D(Basis(), p + Vector3.UP * (bunn + h)))
	var kuppel := SphereMesh.new()
	kuppel.radius = 0.75
	kuppel.height = 1.4
	kuppel.radial_segments = 12
	kuppel.rings = 8
	_b._st(_pipe).append_from(kuppel, 0, Transform3D(Basis(), p + Vector3.UP * (bunn + h + 0.55)))
	var spir := CylinderMesh.new()
	spir.top_radius = 0.0
	spir.bottom_radius = 0.18
	spir.height = 1.0
	spir.radial_segments = 8
	_b._st(_pipe).append_from(spir, 0, Transform3D(Basis(), p + Vector3.UP * (bunn + h + 1.6)))
	var stang := CylinderMesh.new()
	stang.top_radius = 0.02
	stang.bottom_radius = 0.02
	stang.height = 1.2
	_b._st(_lykt).append_from(stang, 0, Transform3D(Basis(), p + Vector3.UP * (bunn + h + 2.4)))
	# Værhanen: en flat silhuett på toppen.
	_b.boks(_lykt, Vector3(0.5, 0.3, 0.02), Transform3D(Basis(), p + Vector3.UP * (bunn + h + 2.85)))
	_b.boks(_lykt, Vector3(0.12, 0.25, 0.02), Transform3D(Basis(), p + Vector3(0.2, bunn + h + 3.1, 0)))


## Solcellepaneler på takflaten mot tunet (sør), slik flyfotoene viser: fire rader over omtrent to tredjedeler
## av lengden fra tårnet og østover. Et grått takoppbygg står på mønet like øst for tårnet.
const SOL_KOLONNER := 18
const SOL_RADER := 4
const OPPBYGG_X := 8.0 # meter fra vestgavlen


func _solceller() -> void:
	var helning := atan2(mone - gesims, bredde / 2)
	var basis := Basis.IDENTITY.rotated(Vector3.RIGHT, helning)
	var oppbygg_x := -lengde / 2 + OPPBYGG_X
	for rad in SOL_RADER:
		for kol in SOL_KOLONNER:
			var x := -lengde / 2 + 4.2 + kol * 1.15
			var z := 0.9 + rad * 1.4
			if rad == SOL_RADER - 1 and absf(x - oppbygg_x) < 1.6:
				continue
			var y := _takhoyde(z) + 0.2
			_b.boks(_solcelle, Vector3(1.08, 0.04, 1.75), Transform3D(basis, Vector3(x, y, z)))
	var oppbygg := _mat(Color(0.55, 0.56, 0.56))
	_b.boks(oppbygg, Vector3(2.2, 1.3, 2.4), Transform3D(Basis(), Vector3(oppbygg_x, mone + 0.3, 0)))


## Lite rødt uthus like nord for vestenden av låven, slik flyfotoene viser. Mål anslått.
func _bod() -> void:
	var b := Vector2(3.0, 2.6)
	var gesims_b := 2.2
	var mone_b := 3.0
	var midt := Vector3(-lengde / 2 + 2.5, 0, -bredde / 2 - 1.2 - b.y / 2)
	var bunn := _bakke(midt)
	_b.boks(_panel, Vector3(b.x, gesims_b - bunn, b.y), Transform3D(Basis(), midt + Vector3.UP * (bunn + gesims_b) / 2))
	_kolliderer(Vector3(b.x, gesims_b - bunn, b.y), Transform3D(Basis(), midt + Vector3.UP * (bunn + gesims_b) / 2))
	for side in [-1.0, 1.0]:
		var a: Vector3 = midt + Vector3(-b.x / 2 - 0.2, gesims_b - 0.05, side * (b.y / 2 + 0.2))
		var c: Vector3 = midt + Vector3(-b.x / 2 - 0.2, mone_b, 0)
		_b.firkant(_tak, a, a + Vector3(b.x + 0.4, 0, 0), c + Vector3(b.x + 0.4, 0, 0), c, Vector3.UP)
	for ende in [-1.0, 1.0]:
		var x: float = midt.x + ende * b.x / 2
		_b.trekant(_panel, Vector3(x, gesims_b, midt.z - b.y / 2), Vector3(x, mone_b, midt.z), Vector3(x, gesims_b, midt.z + b.y / 2), Vector3(ende, 0, 0))
	_b.boks(_hvit, Vector3(0.9, 1.9, 0.06), Transform3D(Basis(), midt + Vector3(0, bunn + 0.95, -b.y / 2 - 0.03)))
