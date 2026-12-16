## Byggeplassen for vedboden. Spilleren bygger boden trinn for trinn med hender, hammer, vater
## og målebånd, og kan så la vinteren komme og se om boden står.
##
## Taster (vises også på skjermen):
##   E legg delen du ser på på plass · Q bytt dimensjon · C bytt avstand mellom sperrene
##   1 hånd · 2 hammer · 3 vater · 4 målebånd · klikk for å bruke verktøyet
##   R / F juster fundamentet du ser på opp / ned · N neste trinn
##   V la vinteren komme · B velg hvor mye snø · T vår (snøen smelter)
##   K bygg alt på en gang · G riv og start på nytt · O forsterk nedbøyningen · H skjul hjelpen
extends Node3D

const TRINN := [
	{"type": "fundament", "tittel": "Fundamenter",
		"tekst": "Sett ut seks betongpilarer der de lyse merkene står. Se på et merke og trykk E."},
	{"type": "vater", "tittel": "Vater fundamentene",
		"tekst": "Ta fram vateret (3) og se på hvert fundament. Juster med R og F til alle står på 0 mm.\nDu kan hoppe over dette, men da får du se hva som skjer."},
	{"type": "svill", "tittel": "Svill",
		"tekst": "Legg svillene på fundamentene. Svillen er bjelken stenderne skal stå på."},
	{"type": "stender", "tittel": "Stendere",
		"tekst": "Reis stenderne. Foran er de 2,10 m og bak 1,80 m, så taket får fall bakover."},
	{"type": "rem", "tittel": "Rem",
		"tekst": "Legg remmen oppå stenderne. Remmen bærer sperrene og alt som ligger på taket."},
	{"type": "sperr", "tittel": "Sperrer",
		"tekst": "Legg sperrene fra rem til rem. Trykk C for å velge avstand mellom dem før du begynner."},
	{"type": "tak", "tittel": "Tak",
		"tekst": "Legg taktro og takpapp over sperrene."},
	{"type": "ferdig", "tittel": "Ferdig",
		"tekst": "Boden står. Trykk V for å la vinteren komme, og B for å velge hvor mye snø."},
]

const VERKTOY := ["Hånd", "Hammer", "Vater", "Målebånd"]
const VINTRE := [
	{"navn": "Vanlig vinter i Hamar", "sno": 3500.0},
	{"navn": "Snørik vinter", "sno": 5000.0},
	{"navn": "Rekordvinter", "sno": 6500.0},
	{"navn": "Mild vinter", "sno": 1500.0},
]
const SNO_TYNGDE := 3000.0 # N/m³ for snø som har satt seg
const VINTER_TID := 15.0 # sekunder fra bar mark til full snø
const JUSTERING := 0.002 # m per tastetrykk med R og F

# Fysikklag: bakken er på lag 1. Delene av boden er på eget lag, så brokker kan falle gjennom dem.
const LAG_BAKKE := 0b0001
const LAG_SIKTE := 0b0010
const LAG_BOD := 0b1000

const FARGE_TRE := Color(0.80, 0.64, 0.42)
const FARGE_LOS := Color(0.93, 0.85, 0.70)
const FARGE_BETONG := Color(0.62, 0.62, 0.60)
const FARGE_TAK := Color(0.18, 0.18, 0.2)
const FARGE_SPOKELSE := Color(0.6, 0.9, 1.0, 0.35)

var modell := VedbodModell.new()
var trinn := 0
var verktoy := 0
var vinter := 0
var sno_mark := 0.0
var vinter_pagar := false
var overdriv := 1.0
var resultat := {}
var logg: Array[String] = []

var _rng := RandomNumberGenerator.new()
var _bod: Node3D
var _spokelser: Node3D
var _brokker: Node3D
var _snodekke: MeshInstance3D
var _snofall: CPUParticles3D
var _hud: Label
var _info: Label
var _rapport: Label
var _hjelp: Label
var _sikte: Label
var _maal_start = null # Vector3 eller null
var _sikter_pa := {} # {id, punkt}
var _visninger := {} # del_id -> Node3D
var _mus_fanget := false
var _vinter_tid := 0.0


func _ready() -> void:
	_rng.randomize()
	var spiller := get_node_or_null("Spiller") as CollisionObject3D
	if spiller != null:
		spiller.collision_mask |= LAG_BOD
	_bod = _ny_node("Bod")
	_spokelser = _ny_node("Spokelser")
	_brokker = _ny_node("Brokker")
	_lag_hud()
	_lag_sno()
	riv()


func _ny_node(navn: String) -> Node3D:
	var n := Node3D.new()
	n.name = navn
	add_child(n)
	return n


# ------------------------------------------------------------------ handlinger

## Starter helt på nytt med nye, litt skjeve fundamenter.
func riv() -> void:
	modell = VedbodModell.new()
	for i in 6:
		# Bakken er ujevn. Pilarene havner opptil 3 cm feil før de justeres.
		modell.fundament_avvik[i] = snappedf(_rng.randf_range(-0.03, 0.03), 0.001)
	trinn = 0
	sno_mark = 0.0
	vinter_pagar = false
	logg.clear()
	_maal_start = null
	for b in _brokker.get_children():
		b.queue_free()
	_logg("Ny byggeplass. Bakken er ujevn, så fundamentene står ikke likt.")
	_oppdater_alt()


## Bygger resten av boden med valgte dimensjoner, uten å justere fundamentene.
func hurtigbygg() -> void:
	for t in TRINN:
		var type: String = t.type
		if not modell.TYPER.has(type):
			continue
		for id in modell.deler.keys():
			var d: Dictionary = modell.deler[id]
			if d.type == type and not d.plassert:
				modell.plasser(type, d.nr)
			if d.type == type:
				for i in VedbodModell.SLAG_FOR_FESTET:
					modell.slag(type, d.nr)
	trinn = TRINN.size() - 1
	_logg("Bygget alt på en gang.")
	_oppdater_alt()


func plasser(id: String) -> void:
	var d: Dictionary = modell.deler[id]
	if d.plassert:
		return
	modell.plasser(d.type, d.nr)
	_logg("%s %d på plass%s." % [VedbodModell.NAVN[d.type], d.nr + 1,
		"" if d.type == "fundament" else " (%s). Spikre den med hammeren" % Trelast.navn(d.dim)])
	_oppdater_alt()


func neste_trinn() -> void:
	var t: Dictionary = TRINN[trinn]
	var type: String = t.type
	if modell.TYPER.has(type) and not modell.alle_plassert(type):
		_logg("Du mangler noen deler i dette trinnet.")
		return
	if modell.TYPER.has(type) and not modell.alle_festet(type):
		_logg("Husk å spikre. Løse deler holder ikke når snøen kommer.")
	trinn = mini(trinn + 1, TRINN.size() - 1)
	_oppdater_alt()


func bytt_dimensjon(retning := 1) -> void:
	var type: String = TRINN[trinn].type
	if not modell.dim.has(type):
		return
	var liste := Trelast.DIMENSJONER
	var i := liste.find(modell.dim[type])
	modell.dim[type] = liste[posmod(i + retning, liste.size())]
	_oppdater_alt()


func bytt_cc() -> void:
	if TRINN[trinn].type != "sperr":
		return
	for d in modell.deler.values():
		if d.type == "sperr" and d.plassert:
			_logg("Ta ned sperrene (G) for å endre avstanden.")
			return
	var valg := [0.6, 0.9, 1.2]
	modell.sett_cc(valg[(valg.find(modell.cc) + 1) % valg.size()])
	_oppdater_alt()


func juster_fundament(id: String, endring: float) -> void:
	var d: Dictionary = modell.deler[id]
	if d.type != "fundament" or not d.plassert:
		return
	if modell.deler[VedbodModell.del_id("svill", 0 if d.nr < 3 else 1)].plassert:
		_logg("Svillen ligger oppå. Fundamentet kan ikke justeres nå.")
		return
	modell.fundament_avvik[d.nr] = snappedf(modell.fundament_avvik[d.nr] + endring, 0.001)
	_oppdater_alt()


func start_vinter() -> void:
	if not modell.barer("tak_0"):
		_logg("Uten tak blir det ingen snø på boden. Legg taket først.")
	vinter_pagar = true
	_vinter_tid = 0.0
	sno_mark = 0.0
	_logg("%s kommer. Snølast på mark: %.1f kN/m²." % [VINTRE[vinter].navn, VINTRE[vinter].sno / 1000.0])


## Våren kommer. Snøen smelter, og det som knakk må bygges på nytt.
func var_kommer() -> void:
	vinter_pagar = false
	sno_mark = 0.0
	for d in modell.deler.values():
		if not d.intakt:
			d.plassert = false
			d.intakt = true
			d.slag = 0
	for b in _brokker.get_children():
		b.queue_free()
	for i in TRINN.size():
		var type: String = TRINN[i].type
		if modell.TYPER.has(type) and not modell.alle_plassert(type):
			trinn = i
			break
	_logg("Våren er her. Det som knakk må bygges opp igjen.")
	_oppdater_alt()


## Setter snølasten direkte (brukes også av testene).
func sett_sno(sno: float) -> void:
	sno_mark = sno
	_oppdater_alt()


# ------------------------------------------------------------------ løkke og inndata

func _process(delta: float) -> void:
	_mus_fanget = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if vinter_pagar:
		_vinter_tid += delta
		var mal: float = VINTRE[vinter].sno
		var ny := minf(mal, mal * _vinter_tid / VINTER_TID)
		if absf(ny - sno_mark) > 50.0 or ny >= mal:
			sno_mark = ny
			_oppdater_alt()
		if ny >= mal:
			vinter_pagar = false
			_logg("Vinteren har nådd toppen. Se rapporten til høyre.")
	_snofall.emitting = vinter_pagar
	_sikt()
	_oppdater_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _mus_fanget:
			_bruk_verktoy()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			bytt_dimensjon(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			bytt_dimensjon(-1)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var id: String = _sikter_pa.get("id", "")
	match event.physical_keycode:
		KEY_E:
			if _sikter_pa.get("spokelse", false):
				plasser(id)
		KEY_Q:
			bytt_dimensjon(1)
		KEY_C:
			bytt_cc()
		KEY_1, KEY_2, KEY_3, KEY_4:
			verktoy = event.physical_keycode - KEY_1
			_maal_start = null
		KEY_R:
			if id != "":
				juster_fundament(id, JUSTERING)
		KEY_F:
			if id != "":
				juster_fundament(id, -JUSTERING)
		KEY_N:
			neste_trinn()
		KEY_V:
			start_vinter()
		KEY_B:
			vinter = (vinter + 1) % VINTRE.size()
		KEY_T:
			var_kommer()
		KEY_K:
			hurtigbygg()
		KEY_G:
			riv()
		KEY_O:
			overdriv = {1.0: 10.0, 10.0: 30.0, 30.0: 1.0}[overdriv]
			_oppdater_alt()
		KEY_H:
			_hjelp.visible = not _hjelp.visible


func _bruk_verktoy() -> void:
	var id: String = _sikter_pa.get("id", "")
	match verktoy:
		1: # hammer
			if id != "" and not _sikter_pa.get("spokelse", false):
				var d: Dictionary = modell.deler[id]
				if d.type == "fundament":
					return
				var var_festet := modell.er_festet(id)
				if modell.slag(d.type, d.nr) and not var_festet:
					_logg("%s %d er spikret fast." % [VedbodModell.NAVN[d.type], d.nr + 1])
				_oppdater_alt()
		3: # målebånd
			if _sikter_pa.has("punkt"):
				_maal_start = null if _maal_start != null else _sikter_pa.punkt


func _sikt() -> void:
	_sikter_pa = {}
	var kamera := get_viewport().get_camera_3d()
	if kamera == null:
		return
	var midt := get_viewport().get_visible_rect().size / 2.0
	var fra := kamera.project_ray_origin(midt)
	var til := fra + kamera.project_ray_normal(midt) * 6.0
	var sporring := PhysicsRayQueryParameters3D.create(fra, til, LAG_BAKKE | LAG_SIKTE)
	sporring.collide_with_areas = true
	var treff := get_world_3d().direct_space_state.intersect_ray(sporring)
	if treff.is_empty():
		return
	_sikter_pa.punkt = treff.position
	var ting: Object = treff.collider
	if ting.has_meta("del_id"):
		_sikter_pa.id = ting.get_meta("del_id")
		_sikter_pa.spokelse = ting is Area3D


# ------------------------------------------------------------------ tegning

func _oppdater_alt() -> void:
	resultat = modell.belast(sno_mark)
	for b in resultat.nye_brudd:
		var d: Dictionary = modell.deler[b.id]
		var hva := "Taket" if d.type == "tak" else "%s %d (%s)" % [VedbodModell.NAVN[d.type], d.nr + 1, Trelast.navn(d.dim)]
		_logg("%s %s." % [hva, b.grunn])
		if _visninger.has(b.id):
			_lag_brokker(_visninger[b.id], d.type)
	_tegn_bod()
	_tegn_spokelser()
	_tegn_sno()


func _tegn_bod() -> void:
	for barn in _bod.get_children():
		barn.free()
	_visninger.clear()
	for id in modell.deler.keys():
		if not modell.barer(id):
			continue
		var node := _lag_del(id, false)
		if node != null:
			_bod.add_child(node)
			_visninger[id] = node


func _tegn_spokelser() -> void:
	for barn in _spokelser.get_children():
		barn.free()
	var type: String = TRINN[trinn].type
	for id in modell.deler.keys():
		var d: Dictionary = modell.deler[id]
		if d.type == type and not d.plassert:
			var node := _lag_del(id, true)
			if node != null:
				_spokelser.add_child(node)


func _lag_del(id: String, spokelse: bool) -> Node3D:
	var d: Dictionary = modell.deler[id]
	var dim: Vector2i = modell.dim.get(d.type, Vector2i.ZERO) if spokelse else d.dim
	var farge := _farge(id, spokelse)
	var rot := Node3D.new()
	rot.name = id
	match d.type:
		"fundament":
			var rad := 0 if d.nr < 3 else 1
			var x: float = VedbodModell.FUNDAMENT_X[d.nr % 3]
			var z: float = VedbodModell.RAD_Z[rad]
			var topp: float = VedbodModell.FUNDAMENT_HOYDE + (0.0 if spokelse else modell.fundament_avvik[d.nr])
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.1
			mesh.bottom_radius = 0.1
			mesh.height = topp + 0.3
			_legg_til_mesh(rot, mesh, Transform3D(Basis(), Vector3(x, topp - mesh.height / 2.0, z)), farge)
			_legg_til_form(rot, id, Vector3(0.2, mesh.height, 0.2), Transform3D(Basis(), Vector3(x, topp - mesh.height / 2.0, z)), spokelse)
		"svill", "rem":
			var rad: int = d.nr
			var punkter := _bjelkepunkter(id, rad, dim, spokelse)
			_tegn_bjelke(rot, id, punkter, dim, Vector3(0, 0, 1), VedbodModell.RAD_Z[rad], farge, spokelse, true)
			var a := punkter[0]
			var c := punkter[punkter.size() - 1]
			var h := dim.y * 0.001
			_sett_akse(rot, Vector3(a.x, a.y + h / 2.0, VedbodModell.RAD_Z[rad]), Vector3(c.x, c.y + h / 2.0, VedbodModell.RAD_Z[rad]), Vector2(dim.x, dim.y) * 0.001)
		"stender":
			var rad := 0 if d.nr < 3 else 1
			var x: float = VedbodModell.FUNDAMENT_X[d.nr % 3]
			var bunn := Vector3(x, _svill_topp(rad, x, spokelse), VedbodModell.RAD_Z[rad])
			var topp := Vector3(x + _skjevhet(rad), _rem_bunn(rad, x, spokelse), VedbodModell.RAD_Z[rad])
			_tegn_stav(rot, id, bunn, topp, Vector2(dim.x, dim.y) * 0.001, farge, spokelse)
			_sett_akse(rot, bunn, topp, Vector2(dim.x, dim.y) * 0.001)
		"sperr":
			var x: float = modell.sperr_posisjoner()[d.nr]
			var punkter := _sperrpunkter(id, x, dim, spokelse)
			_tegn_bjelke(rot, id, punkter, dim, Vector3(1, 0, 0), x, farge, spokelse, false)
			var a := punkter[0]
			var c := punkter[punkter.size() - 1]
			var h := dim.y * 0.001
			_sett_akse(rot, Vector3(x, a.y + h / 2.0, a.x), Vector3(x, c.y + h / 2.0, c.x), Vector2(dim.x, dim.y) * 0.001)
		"tak":
			var foran := _rem_topp(0, 0.0, spokelse) + _sperr_hoyde(spokelse) / 1000.0
			var bak := _rem_topp(1, 0.0, spokelse) + _sperr_hoyde(spokelse) / 1000.0
			var fall := (foran - bak) / VedbodModell.DYBDE
			var lengde := (VedbodModell.DYBDE + 2 * VedbodModell.OVERHENG) * sqrt(1 + fall * fall)
			var mesh := BoxMesh.new()
			mesh.size = Vector3(VedbodModell.BREDDE + 0.2, 0.03, lengde)
			var basis := Basis(Vector3(1, 0, 0), -atan(fall))
			var t := Transform3D(basis, Vector3(_skjevhet_snitt(), (foran + bak) / 2.0 + 0.015, 0))
			_legg_til_mesh(rot, mesh, t, farge)
			_legg_til_form(rot, id, mesh.size, t, spokelse)
			# Raser taket, knekker taktroa på tvers midt mellom remmene.
			var halv := t.basis.z * (mesh.size.z / 2.0)
			_sett_akse(rot, t.origin - halv, t.origin + halv, Vector2(mesh.size.x, mesh.size.y))
	return rot


## Husker hvor delen går fra og til, så den kan deles i to når den knekker.
func _sett_akse(rot: Node3D, a: Vector3, b: Vector3, tverrsnitt: Vector2) -> void:
	rot.set_meta("ende_a", a)
	rot.set_meta("ende_b", b)
	rot.set_meta("tverrsnitt", tverrsnitt)


## Punkter (x, y) langs en svill eller rem, med nedbøyningen fra beregningen.
func _bjelkepunkter(id: String, rad: int, dim: Vector2i, spokelse: bool) -> PackedVector2Array:
	var ut := PackedVector2Array()
	var type := id.split("_")[0]
	var bunn := VedbodModell.FUNDAMENT_HOYDE if type == "svill" else _rem_bunn_nominell(rad, spokelse)
	var forskyv := _skjevhet(rad) if type == "rem" else 0.0
	if not spokelse and resultat.get("bjelker", {}).has(id):
		var b: Dictionary = resultat.bjelker[id]
		for i in b.s.size():
			ut.append(Vector2(b.s[i] + forskyv, bunn + b.v[i] * overdriv))
	else:
		ut.append(Vector2(-VedbodModell.BREDDE / 2.0, bunn))
		ut.append(Vector2(VedbodModell.BREDDE / 2.0, bunn))
	return ut


func _sperrpunkter(id: String, x: float, dim: Vector2i, spokelse: bool) -> PackedVector2Array:
	var ut := PackedVector2Array()
	var foran := _rem_topp(0, x, spokelse)
	var bak := _rem_topp(1, x, spokelse)
	var z0: float = VedbodModell.RAD_Z[0]
	var z1: float = VedbodModell.RAD_Z[1]
	if not spokelse and resultat.get("bjelker", {}).has(id):
		var b: Dictionary = resultat.bjelker[id]
		for i in b.s.size():
			var z: float = b.s[i]
			var linje := foran + (bak - foran) * (z - z0) / (z1 - z0)
			ut.append(Vector2(z, linje + b.v[i] * overdriv))
	else:
		var ende := VedbodModell.DYBDE / 2.0 + VedbodModell.OVERHENG
		for z in [-ende, ende]:
			ut.append(Vector2(z, foran + (bak - foran) * (z - z0) / (z1 - z0)))
	return ut


func _forskyvning(id: String, x: float) -> float:
	if not resultat.get("bjelker", {}).has(id):
		return 0.0
	var b: Dictionary = resultat.bjelker[id]
	var s: PackedFloat64Array = b.s
	var v: PackedFloat64Array = b.v
	for i in s.size() - 1:
		if x <= s[i + 1]:
			return lerpf(v[i], v[i + 1], (x - s[i]) / (s[i + 1] - s[i]))
	return v[v.size() - 1]


func _hoyde(type: String, rad: int, spokelse: bool) -> float:
	var id := VedbodModell.del_id(type, rad)
	var d: Dictionary = modell.deler[id]
	var dim: Vector2i = d.dim if d.plassert and not spokelse else modell.dim[type]
	return dim.y * 0.001


func _sperr_hoyde(spokelse: bool) -> float:
	for d in modell.deler.values():
		if d.type == "sperr" and d.plassert and not spokelse:
			return d.dim.y
	return modell.dim.sperr.y


func _svill_topp(rad: int, x: float, _spokelse: bool) -> float:
	return VedbodModell.FUNDAMENT_HOYDE + _hoyde("svill", rad, false) + _forskyvning(VedbodModell.del_id("svill", rad), x) * overdriv


func _rem_bunn_nominell(rad: int, _spokelse: bool) -> float:
	return VedbodModell.FUNDAMENT_HOYDE + _hoyde("svill", rad, false) + VedbodModell.STENDER_LENGDE[rad]


func _rem_bunn(rad: int, x: float, spokelse: bool) -> float:
	var id := VedbodModell.del_id("rem", rad)
	if modell.barer(id):
		return _rem_bunn_nominell(rad, spokelse) + _forskyvning(id, x) * overdriv
	return _svill_topp(rad, x, spokelse) + VedbodModell.STENDER_LENGDE[rad]


func _rem_topp(rad: int, x: float, spokelse: bool) -> float:
	return _rem_bunn(rad, x, spokelse) + _hoyde("rem", rad, spokelse and not modell.deler[VedbodModell.del_id("rem", rad)].plassert)


## Hvor langt toppen av stenderne er skjøvet sidelengs fordi svillen heller, m.
func _skjevhet(rad: int) -> float:
	var h: Array = resultat.get("helning", [0.0, 0.0])
	return float(h[rad]) * VedbodModell.STENDER_LENGDE[rad] * overdriv


func _skjevhet_snitt() -> float:
	return (_skjevhet(0) + _skjevhet(1)) / 2.0


func _tegn_bjelke(rot: Node3D, id: String, punkter: PackedVector2Array, dim: Vector2i, akse_tvers: Vector3, tvers: float, farge: Color, spokelse: bool, langs_x: bool) -> void:
	var b := dim.x * 0.001
	var h := dim.y * 0.001
	for i in punkter.size() - 1:
		var a := punkter[i]
		var c := punkter[i + 1]
		var lengde := a.distance_to(c)
		if lengde < 1e-4:
			continue
		var vinkel := atan2(c.y - a.y, c.x - a.x)
		var midt := (a + c) / 2.0
		var mesh := BoxMesh.new()
		mesh.size = Vector3(lengde + 0.002, h, b)
		var t: Transform3D
		if langs_x:
			t = Transform3D(Basis(Vector3(0, 0, 1), vinkel), Vector3(midt.x, midt.y + h / 2.0, tvers))
		else:
			# Sperren går langs z. Lokal x i boksen peker langs z i verden.
			var basis := Basis(Vector3(0, 1, 0), PI / 2.0) * Basis(Vector3(0, 0, 1), -vinkel)
			t = Transform3D(basis, Vector3(tvers, midt.y + h / 2.0, midt.x))
		_legg_til_mesh(rot, mesh, t, farge)
	# Én rett boks for å kunne sikte på bjelken.
	var forst := punkter[0]
	var sist := punkter[punkter.size() - 1]
	var midt_f := (forst + sist) / 2.0
	var l := forst.distance_to(sist)
	var t_f: Transform3D
	if langs_x:
		t_f = Transform3D(Basis(Vector3(0, 0, 1), atan2(sist.y - forst.y, sist.x - forst.x)), Vector3(midt_f.x, midt_f.y + h / 2.0, tvers))
	else:
		t_f = Transform3D(Basis(Vector3(0, 1, 0), PI / 2.0) * Basis(Vector3(0, 0, 1), -atan2(sist.y - forst.y, sist.x - forst.x)), Vector3(tvers, midt_f.y + h / 2.0, midt_f.x))
	_legg_til_form(rot, id, Vector3(l, h, b), t_f, spokelse)


func _tegn_stav(rot: Node3D, id: String, bunn: Vector3, topp: Vector3, tverrsnitt: Vector2, farge: Color, spokelse: bool) -> void:
	var retning := topp - bunn
	var mesh := BoxMesh.new()
	mesh.size = Vector3(tverrsnitt.x, retning.length(), tverrsnitt.y)
	var opp := retning.normalized()
	var basis := Basis(Quaternion(Vector3.UP, opp))
	var t := Transform3D(basis, (bunn + topp) / 2.0)
	_legg_til_mesh(rot, mesh, t, farge)
	_legg_til_form(rot, id, mesh.size, t, spokelse)


func _legg_til_mesh(rot: Node3D, mesh: Mesh, t: Transform3D, farge: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = t
	var mat := StandardMaterial3D.new()
	mat.albedo_color = farge
	if farge.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	rot.add_child(mi)


func _legg_til_form(rot: Node3D, id: String, storrelse: Vector3, t: Transform3D, spokelse: bool) -> void:
	var kropp: CollisionObject3D
	if spokelse:
		kropp = Area3D.new()
		kropp.collision_layer = LAG_SIKTE
		kropp.collision_mask = 0
	else:
		kropp = StaticBody3D.new()
		kropp.collision_layer = LAG_SIKTE | LAG_BOD
		kropp.collision_mask = 0
	kropp.set_meta("del_id", id)
	kropp.transform = t
	var form := CollisionShape3D.new()
	var boks := BoxShape3D.new()
	boks.size = storrelse.max(Vector3(0.02, 0.02, 0.02))
	form.shape = boks
	kropp.add_child(form)
	rot.add_child(kropp)


func _farge(id: String, spokelse: bool) -> Color:
	if spokelse:
		return FARGE_SPOKELSE
	var d: Dictionary = modell.deler[id]
	if d.type == "fundament":
		return FARGE_BETONG
	var grunn := FARGE_TAK if d.type == "tak" else FARGE_TRE
	if not modell.er_festet(id):
		return FARGE_LOS if d.type != "tak" else grunn.lightened(0.3)
	if sno_mark <= 0.0:
		return grunn
	var r: Dictionary = resultat.get("deler", {}).get(id, {})
	var brudd: float = r.get("utn_brudd", 0.0)
	var dim_u: float = r.get("utn_dim", 0.0)
	if brudd > 0.8:
		return Color(0.85, 0.15, 0.1)
	if dim_u > 1.0:
		return grunn.lerp(Color(1.0, 0.45, 0.1), 0.7)
	if dim_u > 0.7:
		return grunn.lerp(Color(1.0, 0.85, 0.1), 0.5)
	return grunn


## Den knekte delen deles i to og faller ned.
func _lag_brokker(visning: Node3D, type: String) -> void:
	if not visning.has_meta("ende_a"):
		return
	var a: Vector3 = visning.get_meta("ende_a")
	var b: Vector3 = visning.get_meta("ende_b")
	var tv: Vector2 = visning.get_meta("tverrsnitt")
	var midt := (a + b) / 2.0
	for halv in 2:
		var fra := a if halv == 0 else midt
		var til := midt if halv == 0 else b
		var retning := (til - fra)
		var kropp := RigidBody3D.new()
		kropp.mass = maxf(1.0, retning.length() * tv.x * tv.y * Trelast.DENSITET)
		kropp.collision_layer = 0
		var form := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(retning.length(), tv.y, tv.x).max(Vector3(0.03, 0.03, 0.03))
		form.shape = bs
		kropp.add_child(form)
		var mesh := BoxMesh.new()
		mesh.size = bs.size
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = FARGE_TAK if type == "tak" else Color(0.7, 0.5, 0.3)
		mi.material_override = mat
		kropp.add_child(mi)
		# Taktroa er for svak til å henge igjen på de sperrene som står, så den faller rett ned.
		kropp.collision_mask = LAG_BAKKE if type == "tak" else LAG_BAKKE | LAG_BOD
		_brokker.add_child(kropp)
		# Boksens x-akse langs delen, y så nær opp som mulig.
		var x := retning.normalized()
		var opp := Vector3.UP if absf(x.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
		var z := x.cross(opp).normalized()
		var y := z.cross(x)
		kropp.global_transform = Transform3D(Basis(x, y, z), (fra + til) / 2.0)
		# Bruddet skjer på midten, så endene ved bruddet faller først.
		kropp.angular_velocity = z * (-1.2 if halv == 0 else 1.2)
		kropp.linear_velocity = Vector3(0, -0.8, 0)


func _lag_sno() -> void:
	_snodekke = MeshInstance3D.new()
	_snodekke.mesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.97, 1.0)
	mat.roughness = 1.0
	_snodekke.material_override = mat
	add_child(_snodekke)

	_snofall = CPUParticles3D.new()
	_snofall.amount = 1500
	_snofall.lifetime = 6.0
	_snofall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snofall.emission_box_extents = Vector3(15, 0.5, 15)
	_snofall.direction = Vector3(0, -1, 0)
	_snofall.gravity = Vector3(0, -0.6, 0)
	_snofall.initial_velocity_min = 0.6
	_snofall.initial_velocity_max = 1.0
	_snofall.position = Vector3(0, 9, 0)
	var flak := QuadMesh.new()
	flak.size = Vector2(0.04, 0.04)
	var flakmat := StandardMaterial3D.new()
	flakmat.albedo_color = Color.WHITE
	flakmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flakmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flak.material = flakmat
	_snofall.mesh = flak
	_snofall.emitting = false
	add_child(_snofall)


func _tegn_sno() -> void:
	var sno_tak: float = resultat.get("sno_tak", 0.0)
	_snodekke.visible = sno_tak > 0.0 and modell.barer("tak_0")
	if not _snodekke.visible:
		return
	var dybde := sno_tak / SNO_TYNGDE
	var tak: Node3D = _visninger.get("tak_0")
	if tak == null:
		_snodekke.visible = false
		return
	var flate: MeshInstance3D = tak.get_child(0)
	var boks: BoxMesh = _snodekke.mesh
	boks.size = Vector3(VedbodModell.BREDDE + 0.1, dybde, (flate.mesh as BoxMesh).size.z - 0.1)
	_snodekke.transform = flate.transform.translated_local(Vector3(0, 0.015 + dybde / 2.0, 0))


# ------------------------------------------------------------------ skjerm

func _lag_hud() -> void:
	var lag := CanvasLayer.new()
	add_child(lag)
	_hud = _ny_tekst(lag, Vector2(16, 12), 20)
	_info = _ny_tekst(lag, Vector2(0, 0), 18)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.position = Vector2(-300, 24)
	_info.size = Vector2(600, 200)
	_rapport = _ny_tekst(lag, Vector2(0, 12), 16)
	_rapport.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hjelp = _ny_tekst(lag, Vector2(16, 0), 15)
	_hjelp.position = Vector2(16, -120)
	_hjelp.text = "E legg på plass · Q eller hjulet bytt dimensjon · C avstand mellom sperrer · N neste trinn\n" \
		+ "1 hånd · 2 hammer · 3 vater · 4 målebånd · klikk bruker verktøyet · R/F juster fundament\n" \
		+ "V vinter · B velg vinter · T vår · K bygg alt · G riv og start på nytt · O forsterk nedbøyning · H skjul\n" \
		+ "WASD gå · Shift løp · Esc slipp musen"
	_sikte = _ny_tekst(lag, Vector2.ZERO, 22)
	_sikte.text = "+"
	_sikte.position = Vector2(-6, -16)


func _ny_tekst(forelder: Node, pos: Vector2, storrelse: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", storrelse)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	forelder.add_child(l)
	return l


func _oppdater_hud() -> void:
	var t: Dictionary = TRINN[trinn]
	var type: String = t.type
	var linjer: Array[String] = []
	linjer.append("VEDBOD · trinn %d av %d: %s" % [trinn + 1, TRINN.size(), t.tittel])
	linjer.append(t.tekst)
	if modell.dim.has(type):
		linjer.append("Dimensjon: %s (Q bytter)%s" % [Trelast.navn(modell.dim[type]),
			"   Avstand mellom sperrer: %d mm (C bytter)" % roundi(modell.cc * 1000) if type == "sperr" else ""])
	if modell.TYPER.has(type):
		var plassert := 0
		var festet := 0
		for d in modell.deler.values():
			if d.type == type:
				plassert += 1 if d.plassert else 0
				festet += 1 if d.slag >= VedbodModell.SLAG_FOR_FESTET else 0
		var spikret := "" if type == "fundament" else " · spikret: %d" % festet
		linjer.append("Lagt: %d av %d%s · N går videre" % [plassert, modell.antall(type), spikret])
	linjer.append("Verktøy: %s" % VERKTOY[verktoy])
	if sno_mark > 0.0 or vinter_pagar:
		linjer.append("Snø på mark: %.1f kN/m²  (ca. %.0f cm)   %s" % [sno_mark / 1000.0, sno_mark / SNO_TYNGDE * 100.0, VINTRE[vinter].navn])
	else:
		linjer.append("Neste vinter: %s (%.1f kN/m²), B bytter" % [VINTRE[vinter].navn, VINTRE[vinter].sno / 1000.0])
	if overdriv > 1.0:
		linjer.append("Nedbøyning og skjevhet vises %d ganger større (O)" % overdriv)
	_hud.text = "\n".join(linjer)
	var vs := get_viewport().get_visible_rect().size
	_rapport.position = Vector2(vs.x - 500.0, 12.0)
	_rapport.size = Vector2(480.0, vs.y - 160.0)
	_info.position = Vector2(vs.x / 2.0 - 300.0, vs.y / 2.0 + 30.0)
	_sikte.position = vs / 2.0 - Vector2(6, 16)
	_hjelp.position = Vector2(16.0, vs.y - 110.0)
	_info.text = _info_tekst()
	_rapport.text = _rapport_tekst()


func _info_tekst() -> String:
	var linjer: Array[String] = []
	var id: String = _sikter_pa.get("id", "")
	if verktoy == 3:
		if _maal_start != null and _sikter_pa.has("punkt"):
			var p: Vector3 = _sikter_pa.punkt
			var a: Vector3 = _maal_start
			linjer.append("Målebånd: %d mm (høyde %+d mm)" % [roundi(a.distance_to(p) * 1000), roundi((p.y - a.y) * 1000)])
		else:
			linjer.append("Målebånd: klikk der du vil måle fra")
	if id == "":
		return "\n".join(linjer)
	var d: Dictionary = modell.deler[id]
	var navn := "%s %d" % [VedbodModell.NAVN[d.type], d.nr + 1]
	if _sikter_pa.get("spokelse", false):
		linjer.append("%s · trykk E for å legge den her" % navn)
		return "\n".join(linjer)
	var r: Dictionary = resultat.get("deler", {}).get(id, {})
	if d.type == "fundament":
		linjer.append(navn)
	else:
		var festet := "spikret" if modell.er_festet(id) else "løs, spikret %d av %d" % [d.slag, VedbodModell.SLAG_FOR_FESTET]
		linjer.append("%s · %s · %s" % [navn, Trelast.navn(d.dim), festet])
	if verktoy == 2:
		match d.type:
			"fundament":
				var mm := roundi(modell.fundament_avvik[d.nr] * 1000)
				linjer.append("Vater: %s" % ("står riktig" if mm == 0 else "%d mm for %s" % [absi(mm), "høyt" if mm > 0 else "lavt"]))
				linjer.append("R hever 2 mm · F senker 2 mm")
			"svill", "rem":
				var h: Array = resultat.get("helning", [0.0, 0.0])
				linjer.append("Vater: %+.1f mm per meter" % (float(h[d.nr]) * 1000.0))
			"stender":
				var h: Array = resultat.get("helning", [0.0, 0.0])
				linjer.append("Lodd: heller %.1f mm per meter" % absf(float(h[0 if d.nr < 3 else 1]) * 1000.0))
	if r.has("kraft"):
		linjer.append("Bærer %.2f kN%s" % [r.kraft / 1000.0, "" if r.get("barer", true) else " · bærer ikke, glipe %.0f mm" % r.get("glipe_mm", 0.0)])
	if r.has("utn_dim") and sno_mark > 0.0:
		linjer.append("Utnyttelse %d %% av det regelverket tillater · %d %% av bruddlast" % [roundi(r.utn_dim * 100), roundi(r.utn_brudd * 100)])
	if r.has("nedb_mm") and r.nedb_mm > 0.05:
		linjer.append("Nedbøyning %.1f mm (grense %.0f mm)" % [r.nedb_mm, r.grense_mm])
	return "\n".join(linjer)


func _rapport_tekst() -> String:
	var linjer: Array[String] = []
	if sno_mark > 0.0:
		linjer.append("BELASTNING (% av det regelverket tillater)")
		for type in ["sperr", "rem", "stender", "svill"]:
			var verst := 0.0
			var verst_brudd := 0.0
			var knekt := 0
			for id in modell.deler.keys():
				var d: Dictionary = modell.deler[id]
				if d.type != type or not d.plassert:
					continue
				if not d.intakt:
					knekt += 1
					continue
				var r: Dictionary = resultat.get("deler", {}).get(id, {})
				verst = maxf(verst, r.get("utn_dim", 0.0))
				verst_brudd = maxf(verst_brudd, r.get("utn_brudd", 0.0))
			var merknad := "ok"
			if verst > 1.0:
				merknad = "IKKE GODKJENT"
			if verst_brudd > 0.8:
				merknad = "SPRAKER"
			linjer.append("%-9s %4d %%  %s%s" % [VedbodModell.NAVN[type], roundi(verst * 100), merknad, "  (%d knakk)" % knekt if knekt > 0 else ""])
		linjer.append("")
	linjer.append("LOGG")
	for i in range(maxi(0, logg.size() - 12), logg.size()):
		linjer.append(logg[i])
	return "\n".join(linjer)


func _logg(tekst: String) -> void:
	logg.append(tekst)
	print("[byggeplass] " + tekst)
