## Grunnlaget for alle kjøretøy: egen hjulmodell med fjæring, grep, motor og bremser per hjul.
## Vekt, tyngdepunkt, last, helning og underlag påvirker hvordan kjøretøyet oppfører seg.
## Et bestemt kjøretøy (som Traktor) arver herfra og lager hjul og utseende i _bygg().
class_name Kjoretoy
extends RigidBody3D

signal forer_steg_inn
signal forer_steg_ut

@export_group("Vekt")
@export var egenvekt := 6000.0 ## kg
@export var tyngdepunkt := Vector3(0, 1.0, 0.3) ## lokalt, uten last
@export var ytre_mal := Vector3(2.3, 2.6, 4.4) ## bredde, høyde, lengde, for treghetsmomentet

@export_group("Motor")
@export var motoreffekt := 90.0 ## kW
@export var virkningsgrad := 0.85 ## andel av effekten som kommer ut i hjulene
@export var maks_trekkraft := 45000.0 ## N, begrenset av girkassen
@export var toppfart_frem := 40.0 ## km/t
@export var toppfart_bak := 15.0 ## km/t
@export var motorbrems := 0.12 ## andel av bremsekraften når du slipper gassen

@export_group("Brems og styring")
@export var maks_bremsekraft := 60000.0 ## N totalt
@export var maks_styrevinkel := 38.0 ## grader
@export var styrefart := 70.0 ## grader per sekund

@export_group("Fører")
@export var forerplass := Vector3(0, 2.3, 0.4) ## øyehøyde i kabinen
@export var utgang := Vector3(-1.7, 0.2, 0.4) ## hvor føreren går ut
@export var rekkevidde_inn := 3.5 ## hvor nær føreren må stå for å stige inn

## Ønsker fra føreren. Settes fra tastaturet, eller direkte i tester når styring_overstyrt er på.
var styring_overstyrt := false
var onsket_gass := 0.0 ## -1 bakover til 1 fremover
var onsket_styring := 0.0 ## -1 høyre til 1 venstre
var onsket_brems := 0.0 ## 0 til 1

var hjul: Array[Hjul] = []
var forer: Node3D = null
var fart_frem := 0.0 ## m/s, negativ bakover
var drivkraft := 0.0 ## N, siste steg
var parkert := true

var _tyngde: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _kamera_pivot: Node3D
var _kamera_bak: Camera3D
var _kamera_kabin: Camera3D
var _kamera_gir := 0.0
var _kamera_vipp := -0.25
var _hud: Label
var _hud_lag: CanvasLayer


func _ready() -> void:
	KjoretoyTaster.registrer()
	mass = egenvekt
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = tyngdepunkt
	var m := ytre_mal
	inertia = Vector3(
		egenvekt / 12.0 * (m.y * m.y + m.z * m.z),
		egenvekt / 12.0 * (m.x * m.x + m.z * m.z),
		egenvekt / 12.0 * (m.x * m.x + m.y * m.y))
	can_sleep = false
	# Luftmotstand og rullemotstand regnes selv, så standarddempingen slås av.
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.3
	_bygg()
	_still_inn_fjaering()
	_lag_hjulmodeller()
	_lag_kameraer()
	_lag_hud()


## Overstyres: legg til hjul i `hjul`, kollisjonsformer og utseende.
func _bygg() -> void:
	pass


## Gir hvert hjul en fjær som bærer sin del av vekten med en tredjedel av vandringen.
func _still_inn_fjaering() -> void:
	var foran := INF
	var bak := -INF
	for h in hjul:
		foran = minf(foran, h.feste.z)
		bak = maxf(bak, h.feste.z)
	var akselavstand := maxf(bak - foran, 0.1)
	var andel_foran := clampf((bak - tyngdepunkt.z) / akselavstand, 0.1, 0.9)
	var antall_foran := hjul.filter(func(h): return h.feste.z < (foran + bak) / 2.0).size()
	var antall_bak := hjul.size() - antall_foran
	for h in hjul:
		var er_foran := h.feste.z < (foran + bak) / 2.0
		var andel := andel_foran / antall_foran if er_foran else (1.0 - andel_foran) / antall_bak
		var masse := egenvekt * andel
		h.stivhet = masse * _tyngde / h.vandring_ned
		h.demping = 2.0 * 0.45 * sqrt(h.stivhet * masse)


func _lag_hjulmodeller() -> void:
	var dekk := StandardMaterial3D.new()
	dekk.albedo_color = Color(0.08, 0.08, 0.08)
	dekk.roughness = 0.95
	var felg := StandardMaterial3D.new()
	felg.albedo_color = Color(0.75, 0.72, 0.62)
	for h in hjul:
		var holder := Node3D.new()
		holder.name = "Hjul" + h.navn
		add_child(holder)
		var rull := Node3D.new()
		rull.name = "Rull"
		holder.add_child(rull)
		var sylinder := CylinderMesh.new()
		sylinder.top_radius = h.radius
		sylinder.bottom_radius = h.radius
		sylinder.height = h.bredde
		sylinder.radial_segments = 28
		sylinder.material = dekk
		var mi := MeshInstance3D.new()
		mi.mesh = sylinder
		mi.rotation.z = PI / 2
		rull.add_child(mi)
		var navkapsel := CylinderMesh.new()
		navkapsel.top_radius = h.radius * 0.6
		navkapsel.bottom_radius = h.radius * 0.6
		navkapsel.height = h.bredde + 0.02
		navkapsel.material = felg
		var nk := MeshInstance3D.new()
		nk.mesh = navkapsel
		nk.rotation.z = PI / 2
		rull.add_child(nk)
		# Mønster på dekket så man ser at hjulet ruller.
		for i in 8:
			var knast := MeshInstance3D.new()
			var boks := BoxMesh.new()
			boks.size = Vector3(h.bredde + 0.01, 0.06, 0.1)
			boks.material = dekk
			knast.mesh = boks
			var v := TAU * i / 8.0
			knast.position = Vector3(0, cos(v), sin(v)) * (h.radius - 0.02)
			knast.rotation.x = -v
			rull.add_child(knast)
		holder.position = h.feste
		h.node = holder


func _lag_kameraer() -> void:
	_kamera_pivot = Node3D.new()
	_kamera_pivot.name = "KameraPivot"
	_kamera_pivot.top_level = true
	add_child(_kamera_pivot)
	_kamera_bak = Camera3D.new()
	_kamera_bak.name = "KameraBak"
	_kamera_bak.position = Vector3(0, 0, 9)
	_kamera_bak.fov = 70
	_kamera_bak.far = 4000
	_kamera_pivot.add_child(_kamera_bak)
	_kamera_kabin = Camera3D.new()
	_kamera_kabin.name = "KameraKabin"
	_kamera_kabin.position = forerplass
	_kamera_kabin.fov = 75
	_kamera_kabin.near = 0.05
	_kamera_kabin.far = 4000
	add_child(_kamera_kabin)


func _lag_hud() -> void:
	_hud_lag = CanvasLayer.new()
	_hud_lag.visible = false
	add_child(_hud_lag)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 110)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0, 0, 0, 0.45)
	stil.set_content_margin_all(10)
	stil.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", stil)
	_hud_lag.add_child(panel)
	_hud = Label.new()
	_hud.add_theme_font_size_override("font_size", 17)
	panel.add_child(_hud)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("kj_bruk"):
		if forer == null:
			var spiller := _finn_forer_i_naerheten()
			if spiller != null:
				stig_inn(spiller)
				get_viewport().set_input_as_handled()
		else:
			stig_ut()
			get_viewport().set_input_as_handled()
		return
	if forer == null:
		return
	if event.is_action_pressed("kj_kamera"):
		if _kamera_kabin.current:
			_kamera_bak.make_current()
		else:
			_kamera_kabin.make_current()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("slipp_mus"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_kamera_gir -= event.relative.x * 0.003
		_kamera_vipp = clampf(_kamera_vipp - event.relative.y * 0.003, -1.3, 0.4)


func _finn_forer_i_naerheten() -> Node3D:
	var dor := to_global(utgang)
	var best: Node3D = null
	var best_avstand := rekkevidde_inn
	for n in get_tree().get_nodes_in_group("spiller"):
		if n is Node3D and n.is_inside_tree():
			var d := (n as Node3D).global_position.distance_to(dor)
			if d < best_avstand:
				best = n
				best_avstand = d
	return best


func stig_inn(spiller: Node3D) -> void:
	forer = spiller
	spiller.process_mode = Node.PROCESS_MODE_DISABLED
	spiller.visible = false
	parkert = false
	_kamera_gir = 0.0
	_kamera_vipp = -0.25
	_kamera_bak.make_current()
	_hud_lag.visible = true
	forer_steg_inn.emit()


func stig_ut() -> void:
	if forer == null:
		return
	var spiller := forer
	forer = null
	onsket_gass = 0.0
	onsket_styring = 0.0
	onsket_brems = 1.0
	parkert = true
	spiller.global_position = to_global(utgang)
	spiller.global_rotation = Vector3(0, global_rotation.y, 0)
	spiller.process_mode = Node.PROCESS_MODE_INHERIT
	spiller.visible = true
	var kamera := spiller.get_node_or_null("Hode/Kamera") as Camera3D
	if kamera != null:
		kamera.make_current()
	_hud_lag.visible = false
	forer_steg_ut.emit()


func kjorer() -> bool:
	return forer != null or styring_overstyrt


func _les_taster() -> void:
	if styring_overstyrt:
		return
	if forer == null:
		onsket_gass = 0.0
		onsket_styring = 0.0
		onsket_brems = 1.0 if parkert else 0.0
		return
	onsket_gass = Input.get_axis("kj_bak", "kj_gass")
	onsket_styring = Input.get_axis("kj_hoyre", "kj_venstre")
	onsket_brems = 1.0 if Input.is_action_pressed("kj_brems") else 0.0


func _physics_process(delta: float) -> void:
	_les_taster()
	var frem := -global_basis.z
	fart_frem = linear_velocity.dot(frem)

	# Styring: rattet følger ønsket vinkel med en viss fart, og mindre utslag i høy fart.
	var fartsgrense_styring := lerpf(1.0, 0.35, clampf(absf(fart_frem) / 11.0, 0.0, 1.0))
	var mal_vinkel := onsket_styring * maks_styrevinkel * fartsgrense_styring
	for h in hjul:
		if h.styrt:
			h.styrevinkel = move_toward(h.styrevinkel, mal_vinkel, styrefart * delta)

	# Gass, retningsskifte og brems.
	var gass := 0.0
	var brems := onsket_brems
	if onsket_gass > 0.01:
		if fart_frem < -0.3:
			brems = maxf(brems, onsket_gass)
		else:
			gass = onsket_gass
	elif onsket_gass < -0.01:
		if fart_frem > 0.3:
			brems = maxf(brems, -onsket_gass)
		else:
			gass = onsket_gass
	elif absf(fart_frem) < 0.4:
		brems = 1.0 # Står den stille uten gass, holder den seg i ro (hvis grepet holder).
	else:
		brems = maxf(brems, motorbrems)

	var toppfart := (toppfart_frem if gass >= 0.0 else toppfart_bak) / 3.6
	var effekt := motoreffekt * 1000.0 * virkningsgrad
	var onsket_kraft := minf(maks_trekkraft, effekt / maxf(absf(fart_frem), 0.5)) * gass
	onsket_kraft *= clampf((toppfart - absf(fart_frem)) / 0.8, 0.0, 1.0)
	# Clutchen og girkassen tar seg inn over omtrent ett sekund, slipper raskere.
	var endring := maks_trekkraft * (1.0 if absf(onsket_kraft) > absf(drivkraft) else 4.0) * delta
	drivkraft = move_toward(drivkraft, onsket_kraft, endring)

	_kjor_hjul(delta, brems)
	_oppdater_kamera(delta)
	if _hud_lag.visible:
		_hud.text = hud_tekst()


func _kjor_hjul(delta: float, brems: float) -> void:
	var rom := get_world_3d().direct_space_state
	var tilstand := PhysicsServer3D.body_get_direct_state(get_rid())
	var opp := global_basis.y
	var frem := -global_basis.z

	# Første runde: finn kontakt og fjærkraft for hvert hjul.
	var drevet_last := 0.0
	for h in hjul:
		var start := to_global(h.feste) + opp * h.vandring_opp
		var lengde := h.straalelengde()
		var sporring := PhysicsRayQueryParameters3D.create(start, start - opp * lengde, collision_mask, [get_rid()])
		var treff := rom.intersect_ray(sporring)
		h.kontakt = not treff.is_empty()
		if not h.kontakt:
			h.kompresjon = 0.0
			h.last = 0.0
			h.treff = {}
			continue
		var avstand := start.distance_to(treff.position)
		h.kompresjon = clampf(lengde - avstand, 0.0, h.vandring_opp + h.vandring_ned)
		var punkt: Vector3 = treff.position
		var v := tilstand.get_velocity_at_local_position(punkt - global_position)
		var kompresjonsfart := -v.dot(opp)
		h.last = maxf(0.0, h.stivhet * h.kompresjon + h.demping * kompresjonsfart)
		h.underlag = Underlag.for_objekt(treff.collider, treff.position)
		h.kontaktpunkt = punkt
		h.treff = treff
		if h.drevet:
			drevet_last += h.last

	# Andre runde: krefter langs og på tvers av hvert hjul.
	for h in hjul:
		h.spinner = false
		h.sklir = false
		var rull_fart := fart_frem
		if h.kontakt:
			var treff := h.treff
			var normal: Vector3 = treff.normal
			var punkt := h.kontaktpunkt
			var hjulretning := frem.rotated(opp, deg_to_rad(h.styrevinkel))
			var langs := (hjulretning - normal * hjulretning.dot(normal)).normalized()
			var tvers := normal.cross(langs)
			var v := tilstand.get_velocity_at_local_position(punkt - global_position)
			var vx := v.dot(langs)
			var vy := v.dot(tvers)
			rull_fart = vx
			var data := Underlag.data(h.underlag)
			var grep: float = data.grep
			var masse_her := h.last / _tyngde
			var maks_friksjon: float = grep * h.last

			var fx := 0.0
			if h.drevet and drevet_last > 0.0:
				fx += drivkraft * h.last / drevet_last
			var bremsekraft := maks_bremsekraft / hjul.size() * brems
			var tyngde_langs := -_tyngde * Vector3.UP.dot(langs)
			var tyngde_tvers := -_tyngde * Vector3.UP.dot(tvers)
			if bremsekraft > 0.0:
				# Bremsen tar bort farten og holder igjen mot tyngden i bakken, så langt den rekker.
				fx += clampf(-masse_her * (vx / delta * 0.5 + tyngde_langs), -bremsekraft, bremsekraft)
			var rulle: float = data.rullemotstand * h.last
			fx += clampf(-vx * masse_her / delta * 0.5, -rulle, rulle)
			var fy := -masse_her * (vy / delta * 0.5 + tyngde_tvers)

			var friksjon := Vector2(fx, fy)
			if friksjon.length() > maks_friksjon:
				friksjon = friksjon.normalized() * maks_friksjon
				if absf(fx) > absf(fy) and absf(drivkraft) > 0.0:
					h.spinner = true
				else:
					h.sklir = true
			var kraft := opp * h.last + langs * friksjon.x + tvers * friksjon.y
			apply_force(kraft, punkt - global_position)
			var annen = treff.collider
			if annen is RigidBody3D:
				(annen as RigidBody3D).apply_force(-kraft, punkt - (annen as RigidBody3D).global_position)
			if h.spinner:
				rull_fart += signf(drivkraft) * 2.0

		# Det synlige hjulet.
		var nav := h.feste
		nav.y += h.kompresjon - h.vandring_ned
		h.node.position = nav
		h.node.rotation.y = deg_to_rad(h.styrevinkel)
		h.rotasjon -= rull_fart / h.radius * delta
		h.node.get_node("Rull").rotation.x = h.rotasjon


func _oppdater_kamera(delta: float) -> void:
	var mal := global_position + Vector3.UP * 2.5
	_kamera_pivot.global_position = _kamera_pivot.global_position.lerp(mal, clampf(12.0 * delta, 0.0, 1.0))
	_kamera_pivot.global_rotation = Vector3(_kamera_vipp, global_rotation.y + _kamera_gir, 0)


## Helningen kjøretøyet står i, i grader.
func helning() -> float:
	return rad_to_deg(global_basis.y.angle_to(Vector3.UP))


func hud_tekst() -> String:
	var underlag_navn := "Lufta"
	var spinner := false
	var sklir := false
	for h in hjul:
		if h.kontakt:
			underlag_navn = Underlag.data(h.underlag).navn
		spinner = spinner or h.spinner
		sklir = sklir or h.sklir
	var retning := "Frem" if fart_frem >= -0.1 else "Bak"
	var linjer := [
		"Fart: %d km/t  (%s)" % [roundi(absf(fart_frem) * 3.6), retning],
		"Underlag: %s   Helning: %d°" % [underlag_navn, roundi(helning())],
		"Vekt: %d kg" % roundi(mass),
	]
	if spinner:
		linjer.append("Hjulene spinner!")
	if sklir:
		linjer.append("Glir!")
	return "\n".join(linjer)
