## Terrengmodus: hev, senk, jevn ut og glatt terrenget, og mal underlag, med en rund pensel sett ovenfra.
## Endringene havner i terrengets plan, lagres etter hvert strøk og kan angres. Dagens terreng røres ikke.
class_name Terrengredigering
extends Node

enum Verktoy { HEVE, SENKE, JEVNE, GLATTE, MALE }
const VERKTOYNAVN := {Verktoy.HEVE: "Heve", Verktoy.SENKE: "Senke", Verktoy.JEVNE: "Jevne ut", Verktoy.GLATTE: "Glatte", Verktoy.MALE: "Male"}
## Tastene 5 til 9 velger underlag å male med.
const MALETASTER := [TerrengPlan.Underlag.PLEN, TerrengPlan.Underlag.GRUS, TerrengPlan.Underlag.ASFALT, TerrengPlan.Underlag.AKER, TerrengPlan.Underlag.KART]
const LAGRESTIER := ["res://data/terrengplan.plan", "user://terrengplan.plan"]
const TAKT := 0.05 # sekunder mellom hver gang penselen virker

@export var terreng_sti: NodePath = ^"../Terreng"
@export var kamera_sti: NodePath = ^"../Oversikt"
@export var spiller_sti: NodePath = ^"../Spiller"

signal endret

var aktiv := false
var verktoy := Verktoy.HEVE
var underlag := TerrengPlan.Underlag.GRUS
var radius := 6.0
var styrke := 1.0 # meter per sekund for heve og senke, raskere jevning og glatting
var lagret_til := ""

var _terreng: Terreng
var _kamera: Camera3D
var _spiller: Node3D
var _panel: Label
var _mal := Vector3.ZERO # punktet kameraet ser på
var _vinkel := 200.0
var _avstand := 90.0
var _maler := false
var _jevnehoyde := 0.0
var _tid := 0.0
var _treff := Vector3.INF
var _slett_bekreft := false


func _ready() -> void:
	_terreng = get_node(terreng_sti)
	_kamera = get_node(kamera_sti)
	_spiller = get_node(spiller_sti)
	_panel = Label.new()
	_panel.name = "Terrengpanel"
	_panel.position = Vector2(16, 150)
	_panel.visible = false
	var bakgrunn := StyleBoxFlat.new()
	bakgrunn.bg_color = Color(0, 0, 0, 0.55)
	bakgrunn.set_content_margin_all(10)
	bakgrunn.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("normal", bakgrunn)
	add_child(_panel)
	for sti in LAGRESTIER:
		if _terreng.plan.last(sti):
			lagret_til = sti
			_terreng.oppdater_kollisjon()
			break


## Slår terrengmodus av eller på. Spilleren står stille så lenge modusen er på.
func sett_aktiv(pa: bool) -> void:
	aktiv = pa
	_panel.visible = pa
	_spiller.process_mode = Node.PROCESS_MODE_DISABLED if pa else Node.PROCESS_MODE_INHERIT
	if pa:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var p := _spiller.global_position
		_mal = Vector3(p.x, _terreng.hoyde(p.x, p.z), p.z)
		_plasser_kamera()
		_kamera.make_current()
	else:
		_avslutt_strok()
		_terreng.vis_pensel(0, 0, 0)
		(_spiller.get_node("Hode/Kamera") as Camera3D).make_current()
	_vis_panel()


func _plasser_kamera() -> void:
	var a := deg_to_rad(_vinkel)
	_kamera.position = _mal + Vector3(sin(a) * _avstand * 0.75, _avstand, -cos(a) * _avstand * 0.75)
	_kamera.look_at(_mal, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if not aktiv:
		return
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				_start_strok()
			else:
				_avslutt_strok()
		elif m.pressed and m.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var opp := 1.0 if m.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			if m.shift_pressed:
				styrke = clampf(styrke * (1.25 if opp > 0 else 0.8), 0.1, 8.0)
			else:
				radius = clampf(radius * (1.15 if opp > 0 else 0.87), 1.0, 60.0)
			_vis_panel()
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if handter_tast(event as InputEventKey):
			get_viewport().set_input_as_handled()


## Tastene i terrengmodus. Gir true når tasten ble brukt.
func handter_tast(k: InputEventKey) -> bool:
	var kode := k.physical_keycode
	if kode != KEY_BACKSPACE:
		_slett_bekreft = false
	if kode == KEY_Z and (k.ctrl_pressed or k.meta_pressed):
		_terreng.plan.angre()
		_terreng.oppdater_kollisjon()
		_lagre()
	elif kode >= KEY_1 and kode <= KEY_4:
		verktoy = (kode - KEY_1) as Verktoy
	elif kode >= KEY_5 and kode <= KEY_9:
		verktoy = Verktoy.MALE
		underlag = MALETASTER[kode - KEY_5]
	elif kode == KEY_BACKSPACE:
		if _slett_bekreft:
			_terreng.plan.nullstill()
			_terreng.oppdater_kollisjon()
			_lagre()
			_slett_bekreft = false
		else:
			_slett_bekreft = true
	else:
		return false
	_vis_panel()
	return true


func _start_strok() -> void:
	_treff = _treffpunkt()
	if _treff == Vector3.INF:
		return
	_terreng.plan.start_strok()
	_jevnehoyde = _treff.y
	_maler = true
	_tid = TAKT
	_bruk_pensel(TAKT)


func _avslutt_strok() -> void:
	if not _maler:
		return
	_maler = false
	_terreng.oppdater_kollisjon()
	_lagre()
	endret.emit()


func _lagre() -> void:
	for sti in LAGRESTIER:
		if _terreng.plan.lagre(sti):
			lagret_til = sti
			return


## Lar penselen virke der den står, som om den har vært holdt nede i dt sekunder.
func bruk_pensel_pa(xz: Vector2, dt: float) -> void:
	var plan := _terreng.plan
	var grunn := Callable(_terreng, "dagens_hoyde")
	match verktoy:
		Verktoy.HEVE:
			plan.heve(xz, radius, styrke * dt)
		Verktoy.SENKE:
			plan.heve(xz, radius, -styrke * dt)
		Verktoy.JEVNE:
			plan.jevne(xz, radius, _jevnehoyde, styrke * dt * 2.0, grunn)
		Verktoy.GLATTE:
			plan.glatte(xz, radius, clampf(styrke * dt * 6.0, 0.05, 0.9), grunn)
		Verktoy.MALE:
			plan.male(xz, radius, underlag)
	plan.oppdater_teksturer()


func _bruk_pensel(dt: float) -> void:
	if _treff != Vector3.INF:
		bruk_pensel_pa(Vector2(_treff.x, _treff.z), dt)


## Punktet på terrenget under musepekeren, eller Vector3.INF.
func _treffpunkt() -> Vector3:
	var mus := get_viewport().get_mouse_position()
	var fra := _kamera.project_ray_origin(mus)
	var retning := _kamera.project_ray_normal(mus)
	var forrige := fra
	var steg := 1.0
	var t := 0.0
	while t < 3000.0:
		t += steg
		var p := fra + retning * t
		if p.y <= _terreng.hoyde(p.x, p.z):
			# Finn skjæringen mellom forrige og dette punktet.
			var a := forrige
			var b := p
			for i in 12:
				var m := (a + b) * 0.5
				if m.y <= _terreng.hoyde(m.x, m.z):
					b = m
				else:
					a = m
			return b
		forrige = p
		steg = minf(steg * 1.05, 8.0)
	return Vector3.INF


func _process(delta: float) -> void:
	if not aktiv:
		return
	# Kameraet: WASD flytter, Q/E snur, R/F høyere og lavere.
	var flytt := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): flytt.y -= 1
	if Input.is_physical_key_pressed(KEY_S): flytt.y += 1
	if Input.is_physical_key_pressed(KEY_A): flytt.x -= 1
	if Input.is_physical_key_pressed(KEY_D): flytt.x += 1
	var dreie := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	var hoydeendring := float(Input.is_physical_key_pressed(KEY_R)) - float(Input.is_physical_key_pressed(KEY_F))
	if flytt != Vector2.ZERO or dreie != 0.0 or hoydeendring != 0.0:
		var a := deg_to_rad(_vinkel)
		var fram := Vector3(-sin(a), 0, cos(a)) # bort fra kameraet
		var hoyre := fram.cross(Vector3.UP)
		_mal += (hoyre * flytt.x - fram * flytt.y) * _avstand * 0.8 * delta
		_mal.y = _terreng.hoyde(_mal.x, _mal.z)
		_vinkel += dreie * 60.0 * delta
		_avstand = clampf(_avstand * (1.0 + hoydeendring * 0.8 * delta), 12.0, 600.0)
		_plasser_kamera()
	_treff = _treffpunkt()
	if _treff != Vector3.INF:
		_terreng.vis_pensel(_treff.x, _treff.z, radius)
	else:
		_terreng.vis_pensel(0, 0, 0)
	if _maler and _treff != Vector3.INF:
		_tid += delta
		if _tid >= TAKT:
			_bruk_pensel(_tid)
			_tid = 0.0
	_vis_panel()


func _vis_panel() -> void:
	if not aktiv:
		return
	var linjer := ["TERRENGMODUS (M avslutter)", ""]
	var navn: String = VERKTOYNAVN[verktoy]
	if verktoy == Verktoy.MALE:
		navn += " " + String(TerrengPlan.UNDERLAGSNAVN[underlag])
	linjer.append("Verktøy: %s · pensel %.0f m · styrke %.1f" % [navn, radius, styrke])
	if _treff != Vector3.INF:
		var endring := _terreng.plan.endring(_treff.x, _treff.z)
		linjer.append("Under pekeren: %.1f moh, endret %+.2f m" % [_treff.y + _terreng.kart.grunnhoyde_moh, endring])
	linjer.append("")
	linjer.append("1 heve · 2 senke · 3 jevne ut · 4 glatte")
	linjer.append("Male: 5 plen · 6 grus · 7 asfalt · 8 åker · 9 som i kartet")
	linjer.append("Venstreklikk og dra for å bruke · hjul pensel · Shift+hjul styrke")
	linjer.append("WASD flytt · Q/E snu · R/F høyde · Ctrl+Z angre · Tab dagens terreng")
	linjer.append("Backspace to ganger sletter hele planen" if not _slett_bekreft else "Trykk Backspace en gang til for å slette hele planen")
	if lagret_til != "":
		linjer.append("Lagres i " + lagret_til)
	_panel.text = "\n".join(linjer)
