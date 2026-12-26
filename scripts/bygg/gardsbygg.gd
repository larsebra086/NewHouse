## Felles grunnlag for gårdsbyggene som er modellert for hånd etter bilder og høydedata.
## Hvert bygg setter mål og plassering i _init() og legger til sine egne detaljer i _detaljer().
##
## Lokale akser: X langs mønet, Z på tvers, Y opp. Origo er midt i grunnflaten på gulvhøyde.
## Fasadene heter etter lokal akse: "x+" og "x-" er gavlene, "z+" og "z-" er langsidene.
## Mål er anslått fra bildene og høydedataene og kan justeres i hvert bygg.
class_name Gardsbygg
extends Node3D

@export var terreng_sti: NodePath = ^"../Terreng"

var senter := Vector2.ZERO # meter øst og sør for adressepunktet
var vridning := 0.0 # grader; lokal X peker mot (cos, 0, -sin)
var lengde := 10.0
var bredde := 8.0
var gesims := 5.0 # over gulv
var mone := 8.0
var takutstikk := 0.5
var gulv_over_terreng := 0.3 # over høyeste terrengpunkt under bygget
var gulv_fra_laveste := false # gulvet på laveste hjørne i stedet for høyeste
var veggfarge := Color(0.94, 0.94, 0.92)
var veggfuge := Color(0.72, 0.72, 0.70)
var takfarge := Color(0.19, 0.19, 0.21)
var murfarge := Color(0.55, 0.55, 0.53)
var murhoyde_min := 0.6 # synlig grunnmur der terrenget ligger høyest
## Hvor langt utenfor veggene bygget dekker kartdata som skal fjernes (x+, x-, z+, z-).
var dekkmargin := [2.0, 2.0, 2.0, 2.0]
## Sant for bygg som står på gården i dag: da fjernes kartbygninger og trær der bygget står.
var fjern_kartdata := true

var gulv_hoyde := 0.0 # i spillverdenen
var _b := Modellbygger.new()
var _hvit: StandardMaterial3D
var _panel: StandardMaterial3D
var _glass: StandardMaterial3D
var _tak: StandardMaterial3D
var _mur: StandardMaterial3D
var _pipe: StandardMaterial3D
var _dor: StandardMaterial3D
var _lykt: StandardMaterial3D
var _tre_gronn: StandardMaterial3D
var _kollisjon: StaticBody3D
var _terreng: Terreng
var fasader := {}


func _ready() -> void:
	if fjern_kartdata:
		add_to_group("egne_bygg")
	_terreng = get_node(terreng_sti)
	fasader = {
		"x+": {"midt": Vector3(lengde / 2, 0, 0), "hoyre": Vector3(0, 0, -1), "ut": Vector3(1, 0, 0), "bredde": bredde},
		"x-": {"midt": Vector3(-lengde / 2, 0, 0), "hoyre": Vector3(0, 0, 1), "ut": Vector3(-1, 0, 0), "bredde": bredde},
		"z+": {"midt": Vector3(0, 0, bredde / 2), "hoyre": Vector3(1, 0, 0), "ut": Vector3(0, 0, 1), "bredde": lengde},
		"z-": {"midt": Vector3(0, 0, -bredde / 2), "hoyre": Vector3(-1, 0, 0), "ut": Vector3(0, 0, -1), "bredde": lengde},
	}
	basis = Basis(Vector3.UP, deg_to_rad(vridning))
	var hoyeste := -INF
	var laveste := INF
	for hx in [-0.5, 0.5]:
		for hz in [-0.5, 0.5]:
			var p := _verden_xz(Vector3(hx * lengde, 0, hz * bredde))
			hoyeste = maxf(hoyeste, _terreng.hoyde(p.x, p.y))
			laveste = minf(laveste, _terreng.hoyde(p.x, p.y))
	gulv_hoyde = (laveste if gulv_fra_laveste else hoyeste) + gulv_over_terreng
	position = Vector3(senter.x, gulv_hoyde, senter.y)
	_lag_materialer()
	_kollisjon = StaticBody3D.new()
	_kollisjon.name = "Kollisjon"
	add_child(_kollisjon)
	_grunnmur()
	_vegger()
	_tak_og_gavler()
	_detaljer()
	var mesh := MeshInstance3D.new()
	mesh.name = "Modell"
	mesh.mesh = _b.lag_mesh()
	add_child(mesh)


## Byggets egne detaljer: vinduer, dører, piper, trapper og så videre.
func _detaljer() -> void:
	pass


func _verden_xz(lokal: Vector3) -> Vector2:
	var p := Basis(Vector3.UP, deg_to_rad(vridning)) * lokal
	return Vector2(senter.x + p.x, senter.y + p.z)


## Terrenghøyde under et lokalt punkt, målt fra gulvet (negativ under gulv).
func _bakke(lokal: Vector3) -> float:
	var p := _verden_xz(lokal)
	return _terreng.hoyde(p.x, p.y) - gulv_hoyde


## Sant hvis et punkt i spillverdenen ligger innenfor bygget med margin.
func dekker(x: float, z: float) -> bool:
	var l := Basis(Vector3.UP, deg_to_rad(vridning)).inverse() * Vector3(x - senter.x, 0, z - senter.y)
	return l.x < lengde / 2 + dekkmargin[0] and l.x > -lengde / 2 - dekkmargin[1] \
		and l.z < bredde / 2 + dekkmargin[2] and l.z > -bredde / 2 - dekkmargin[3]


# ---------- materialer ----------

func _lag_materialer() -> void:
	_hvit = _mat(Color(0.93, 0.93, 0.91))
	_panel = _mat(Color(1, 1, 1))
	_panel.albedo_texture = _stripetekstur(64, 4, veggfarge, veggfuge, true)
	_panel.uv1_triplanar = true
	_panel.uv1_scale = Vector3(4.5, 4.5, 4.5) # stående panel med ca. 22 cm bredde
	_glass = _mat(Color(0.12, 0.15, 0.18))
	_glass.roughness = 0.1
	_glass.metallic = 0.3
	_tak = _mat(Color(1, 1, 1))
	_tak.albedo_texture = _stripetekstur(4, 64, takfarge, takfarge.darkened(0.55), false)
	_tak.uv1_triplanar = true
	_tak.uv1_scale = Vector3(3, 3, 3) # steinrader på ca. 33 cm
	_mur = _mat(murfarge)
	_pipe = _mat(Color(0.16, 0.16, 0.17))
	_dor = _mat(Color(0.10, 0.17, 0.30))
	_lykt = _mat(Color(0.08, 0.08, 0.08))
	_tre_gronn = _mat(Color(0.07, 0.15, 0.06))


func _mat(farge: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farge
	m.roughness = 0.85
	return m


## Lager en tekstur med én mørk stripe. Loddrett stripe hvis loddrett er sann, ellers vannrett.
func _stripetekstur(b: int, h: int, lys: Color, mork: Color, loddrett: bool) -> ImageTexture:
	var img := Image.create(b, h, false, Image.FORMAT_RGB8)
	img.fill(lys)
	if loddrett:
		for y in h:
			img.set_pixel(0, y, mork)
			img.set_pixel(1, y, mork.lerp(lys, 0.5))
	else:
		for x in b:
			img.set_pixel(x, 0, mork)
			img.set_pixel(x, 1, mork.lerp(lys, 0.5))
	return ImageTexture.create_from_image(img)


# ---------- hjelpere i fasaderom ----------

## Transform for et punkt på en fasade: u mot høyre, y opp, d ut fra veggen.
func _paa(fasade: String, u: float, y: float, d: float) -> Transform3D:
	var f: Dictionary = fasader[fasade]
	var hoyre: Vector3 = f.hoyre
	var ut: Vector3 = f.ut
	return Transform3D(Basis(hoyre, Vector3.UP, ut), f.midt + hoyre * u + Vector3.UP * y + ut * d)


func _boks_paa(fasade: String, mat: Material, u: float, y: float, d: float, b: float, h: float, dybde: float) -> void:
	_b.boks(mat, Vector3(b, h, dybde), _paa(fasade, u, y + h / 2, d + dybde / 2))


func _kolliderer(storrelse: Vector3, plass: Transform3D) -> void:
	var form := CollisionShape3D.new()
	var boks := BoxShape3D.new()
	boks.size = storrelse
	form.shape = boks
	form.transform = plass
	_kollisjon.add_child(form)


## Sprossevindu med hvit karm. u er midten, y underkant. kolonner og rader gir antall ruter.
func _vindu(fasade: String, u: float, y: float, b: float, h: float, kolonner := 2, rader := 3) -> void:
	var k := 0.09
	_boks_paa(fasade, _glass, u, y, -0.02, b, h, 0.05)
	_boks_paa(fasade, _hvit, u, y - k, 0, b + 2 * k, k, 0.07) # nedre karm
	_boks_paa(fasade, _hvit, u, y + h, 0, b + 2 * k, k, 0.07) # øvre karm
	_boks_paa(fasade, _hvit, u, y + h + k, 0, b + 2 * k + 0.12, 0.08, 0.12) # vannbord
	for s in [-1.0, 1.0]:
		_boks_paa(fasade, _hvit, u + s * (b + k) / 2, y, 0, k, h, 0.07)
	for i in range(1, kolonner):
		_boks_paa(fasade, _hvit, u - b / 2 + b * i / kolonner, y, 0, 0.035, h, 0.05)
	for i in range(1, rader):
		_boks_paa(fasade, _hvit, u, y + h * i / rader, 0, b, 0.035, 0.05)


func _rekkverk(fasade: String, fra: Vector2, til: Vector2, y: float, hoyde := 1.0) -> void:
	# fra og til er (u, d) på fasaden. Rekkverket står på høyde y.
	var lengde := fra.distance_to(til)
	var retning := (til - fra).normalized()
	var midt := (fra + til) / 2
	var f: Dictionary = fasader[fasade]
	var langs: Vector3 = (f.hoyre * retning.x + f.ut * retning.y).normalized()
	var basis := Basis(langs, Vector3.UP, langs.cross(Vector3.UP))
	var origo: Vector3 = f.midt + f.hoyre * midt.x + f.ut * midt.y
	_b.boks(_hvit, Vector3(lengde, 0.06, 0.12), Transform3D(basis, origo + Vector3.UP * (y + hoyde)))
	_b.boks(_hvit, Vector3(lengde, 0.05, 0.07), Transform3D(basis, origo + Vector3.UP * (y + 0.1)))
	var antall := int(lengde / 0.13)
	for i in antall + 1:
		var t := -lengde / 2 + lengde * i / maxi(antall, 1)
		_b.boks(_hvit, Vector3(0.035, hoyde, 0.035), Transform3D(basis, origo + langs * t + Vector3.UP * (y + hoyde / 2)))
	for t in [-lengde / 2, lengde / 2]:
		_b.boks(_hvit, Vector3(0.1, hoyde + 0.08, 0.1), Transform3D(basis, origo + langs * t + Vector3.UP * (y + hoyde / 2)))
	_kolliderer(Vector3(lengde, hoyde, 0.1), Transform3D(basis, origo + Vector3.UP * (y + hoyde / 2)))


## Trapp som går ned fra høyde topp til bakken, utover langs fasadens ut-retning fra d_start.
func _trapp(fasade: String, u: float, d_start: float, bredde: float, topp: float) -> void:
	var f: Dictionary = fasader[fasade]
	var bunn := _bakke(f.midt + f.hoyre * u + f.ut * (d_start + 1.0))
	var trinn := maxi(1, roundi((topp - bunn) / 0.18))
	var stig := (topp - bunn) / trinn
	for i in trinn:
		var y := topp - stig * (i + 1)
		var d := d_start + 0.3 * i
		_boks_paa(fasade, _hvit, u, bunn - 0.3, d, bredde, y - bunn + 0.3 + stig, 0.3)
	# Kollisjon som en skrå rampe, så spilleren kan gå opp trappen.
	var lengde := 0.3 * trinn
	var fall := topp - bunn
	var vinkel := atan2(fall, lengde)
	var skra := sqrt(lengde * lengde + fall * fall)
	var hoyre: Vector3 = f.hoyre
	var ut: Vector3 = f.ut
	var basis := Basis(hoyre, Vector3.UP, ut).rotated(hoyre, vinkel)
	var midt: Vector3 = f.midt + hoyre * u + ut * (d_start + lengde / 2) + Vector3.UP * ((topp + bunn) / 2 - 0.1)
	_kolliderer(Vector3(bredde, 0.2, skra), Transform3D(basis, midt))
	for s in [-1.0, 1.0]:
		_rekkverk_skra(fasade, u + s * bredde / 2, d_start, d_start + lengde, topp, bunn)


func _rekkverk_skra(fasade: String, u: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var f: Dictionary = fasader[fasade]
	var a: Vector3 = f.midt + f.hoyre * u + f.ut * d0 + Vector3.UP * (y0 + 1.0)
	var c: Vector3 = f.midt + f.hoyre * u + f.ut * d1 + Vector3.UP * (y1 + 1.0)
	var langs := (c - a).normalized()
	var basis := Basis(langs, Vector3.UP.slide(langs).normalized(), langs.cross(Vector3.UP).normalized())
	_b.boks(_hvit, Vector3(a.distance_to(c), 0.06, 0.1), Transform3D(basis, (a + c) / 2))
	var antall := int(a.distance_to(c) / 0.15)
	for i in antall + 1:
		var p := a.lerp(c, float(i) / maxi(antall, 1))
		_b.boks(_hvit, Vector3(0.035, 1.0, 0.035), Transform3D(Basis(), p - Vector3.UP * 0.5))


# ---------- kropp, grunnmur og tak ----------

func _grunnmur() -> void:
	var dyp := 0.0
	for hx in [-0.5, 0.5]:
		for hz in [-0.5, 0.5]:
			dyp = minf(dyp, _bakke(Vector3(hx * lengde, 0, hz * bredde)))
	var h := -dyp + murhoyde_min
	_b.boks(_mur, Vector3(lengde + 0.1, h, bredde + 0.1), Transform3D(Basis(), Vector3(0, -h / 2, 0)))
	_kolliderer(Vector3(lengde + 0.1, h, bredde + 0.1), Transform3D(Basis(), Vector3(0, -h / 2, 0)))


func _vegger() -> void:
	var plass := Transform3D(Basis(), Vector3(0, gesims / 2, 0))
	_b.boks(_panel, Vector3(lengde, gesims, bredde), plass)
	_kolliderer(Vector3(lengde, gesims, bredde), plass)
	for x in [-lengde / 2, lengde / 2]:
		for z in [-bredde / 2, bredde / 2]:
			_b.boks(_hvit, Vector3(0.22, gesims, 0.22), Transform3D(Basis(), Vector3(x, gesims / 2, z)))
	_b.boks(_hvit, Vector3(lengde + 0.14, 0.25, bredde + 0.14), Transform3D(Basis(), Vector3(0, gesims - 0.12, 0)))


func _tak_og_gavler() -> void:
	var hl := lengde / 2 + takutstikk
	var hb := bredde / 2
	var helning := (mone - gesims) / hb
	var o := takutstikk + 0.1
	var ytre := gesims - helning * o
	var tykk := 0.12
	for side in [-1.0, 1.0]:
		var a := Vector3(-hl, ytre, side * (hb + o))
		var b := Vector3(hl, ytre, side * (hb + o))
		var c := Vector3(hl, mone, 0)
		var d := Vector3(-hl, mone, 0)
		var opp := Vector3.UP * tykk
		_b.firkant(_tak, a + opp, b + opp, c + opp, d + opp, Vector3.UP)
		_b.firkant(_hvit, a, b, c, d, Vector3.DOWN)
		_b.firkant(_hvit, a, a + opp, b + opp, b, Vector3(0, 0, side))
	for ende in [-1.0, 1.0]:
		var p1 := Vector3(ende * lengde / 2, gesims, -hb)
		var p2 := Vector3(ende * lengde / 2, gesims, hb)
		var p3 := Vector3(ende * lengde / 2, mone, 0)
		_b.trekant(_panel, p1, p2, p3, Vector3(ende, 0, 0))
		for s in [-1.0, 1.0]:
			var fot := Vector3(ende * hl, ytre, s * (hb + o))
			var topp := Vector3(ende * hl, mone + tykk, 0)
			var langs := (topp - fot).normalized()
			_b.boks(_hvit, Vector3(0.08, 0.25, fot.distance_to(topp)), Transform3D(Basis(Vector3.RIGHT, langs.cross(Vector3.RIGHT), langs), (fot + topp) / 2))
	_b.boks(_pipe, Vector3(lengde + 2 * takutstikk, 0.12, 0.3), Transform3D(Basis(), Vector3(0, mone + tykk + 0.04, 0)))
	var form := CollisionShape3D.new()
	var prisme := ConvexPolygonShape3D.new()
	prisme.points = PackedVector3Array([
		Vector3(-hl, ytre, -hb - o), Vector3(hl, ytre, -hb - o), Vector3(-hl, ytre, hb + o), Vector3(hl, ytre, hb + o),
		Vector3(-hl, mone + tykk, 0), Vector3(hl, mone + tykk, 0)])
	form.shape = prisme
	_kollisjon.add_child(form)


## Takhøyde (over gulv) i et lokalt punkt på taket.
func _takhoyde(z: float) -> float:
	return mone - (mone - gesims) * absf(z) / (bredde / 2)


func _pipe_her(p: Vector3, tverrsnitt: Vector2, topp: float) -> void:
	var bunn := gesims - 0.5
	var h := topp - bunn
	_b.boks(_pipe, Vector3(tverrsnitt.x, h, tverrsnitt.y), Transform3D(Basis(), Vector3(p.x, bunn + h / 2, p.z)))
	_b.boks(_pipe, Vector3(tverrsnitt.x + 0.12, 0.1, tverrsnitt.y + 0.12), Transform3D(Basis(), Vector3(p.x, topp, p.z)))


## Port eller dør: flate med karm. Høyre/venstre-posisjon u og bredde/høyde i meter.
func _port(fasade: String, u: float, y: float, b: float, h: float, mat: Material, karm: Material = null) -> void:
	_boks_paa(fasade, mat, u, y, 0, b, h, 0.06)
	var k: Material = karm if karm else _hvit
	_boks_paa(fasade, k, u, y + h, 0, b + 0.24, 0.12, 0.09)
	for s in [-1.0, 1.0]:
		_boks_paa(fasade, k, u + s * (b + 0.12) / 2, y, 0, 0.12, h, 0.09)


## Luftelem: hvit ramme med vannrette spiler.
func _luftelem(fasade: String, u: float, y: float, b := 0.55, h := 0.8) -> void:
	_boks_paa(fasade, _hvit, u, y, 0, b, h, 0.05)
	for i in 5:
		_boks_paa(fasade, _pipe, u, y + 0.12 + i * (h - 0.2) / 5, 0.05, b - 0.16, 0.03, 0.02)


## Hekk: en grønn, kantet boks fra a til b (lokale XZ-punkter) på bakken.
func _hekk(a: Vector2, b: Vector2, hoyde := 1.2, tykk := 0.8) -> void:
	# Deles i biter på inntil 2,5 m så hekken følger terrenget.
	var biter := maxi(1, ceili(a.distance_to(b) / 2.5))
	var langs := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
	var basis := Basis(langs, Vector3.UP, langs.cross(Vector3.UP))
	for i in biter:
		var p0 := a.lerp(b, float(i) / biter)
		var p1 := a.lerp(b, float(i + 1) / biter)
		var midt := (p0 + p1) / 2
		var bunn := minf(_bakke(Vector3(p0.x, 0, p0.y)), _bakke(Vector3(p1.x, 0, p1.y)))
		var h := hoyde * (0.92 + 0.08 * sin(float(i) * 2.3))
		_b.boks(_tre_gronn, Vector3(p0.distance_to(p1) + 0.05, h + 0.2, tykk), Transform3D(basis, Vector3(midt.x, bunn - 0.2 + (h + 0.2) / 2, midt.y)))


## Tekst på en fasade, for eksempel husnummer eller portnummer.
func _tekst(fasade: String, u: float, y: float, tekst: String, storrelse := 0.4, farge := Color.WHITE) -> void:
	var l := Label3D.new()
	l.text = tekst
	l.pixel_size = storrelse / 64.0
	l.font_size = 64
	l.modulate = farge
	l.outline_size = 0
	l.transform = _paa(fasade, u, y, 0.08)
	add_child(l)


## Hvitt stakittgjerde fra a til b (lokale XZ-punkter).
func _stakitt(a: Vector2, b: Vector2, hoyde := 1.0) -> void:
	var lengde_g := a.distance_to(b)
	var langs := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
	var basis := Basis(langs, Vector3.UP, langs.cross(Vector3.UP))
	var antall := int(lengde_g / 0.12)
	for i in antall + 1:
		var p := a.lerp(b, float(i) / maxi(antall, 1))
		var bunn := _bakke(Vector3(p.x, 0, p.y))
		var h := hoyde if i % 20 != 0 else hoyde + 0.15
		var bredde_s := 0.07 if i % 20 != 0 else 0.1
		_b.boks(_hvit, Vector3(bredde_s, h, 0.025), Transform3D(basis, Vector3(p.x, bunn + h / 2, p.y)))
	for y in [0.25, hoyde - 0.2]:
		var midt := (a + b) / 2
		var bunn := _bakke(Vector3(midt.x, 0, midt.y))
		_b.boks(_hvit, Vector3(lengde_g, 0.07, 0.03), Transform3D(basis, Vector3(midt.x, bunn + y, midt.y) - basis.z * 0.03))
	var midt := (a + b) / 2
	_kolliderer(Vector3(lengde_g, hoyde, 0.1), Transform3D(basis, Vector3(midt.x, _bakke(Vector3(midt.x, 0, midt.y)) + hoyde / 2, midt.y)))


## Rødt panel-materiale for låve og redskapshus.
func _sett_rodt() -> void:
	veggfarge = Color(0.47, 0.10, 0.08)
	veggfuge = Color(0.28, 0.05, 0.04)
