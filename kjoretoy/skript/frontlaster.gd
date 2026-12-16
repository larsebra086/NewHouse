## Frontlaster med pallegafler. Armene løftes og senkes hydraulisk, og redskapet kan vippes.
## Gaflene er en del av kjøretøyets egen kollisjonsform, så lasten trykker på traktoren
## akkurat der den ligger: tung last foran letter bakhjulene og gir mindre grep bak.
class_name Frontlaster
extends Node3D

@export var armfeste := Vector3(0, 2.1, -0.6) ## dreiepunkt for armene, lokalt i traktoren
@export var armlengde := 2.97 ## m
@export var arm_min := -37.5 ## grader, gaflene nede ved bakken
@export var arm_maks := 40.0 ## grader, helt oppe
@export var armfart := 15.0 ## grader per sekund uten last
@export var redskap_min := -45.0 ## grader, tippet fremover
@export var redskap_maks := 12.0 ## grader, vippet tilbake
@export var redskapfart := 30.0 ## grader per sekund
@export var loftekapasitet := 2000.0 ## kg på gaflene

var armvinkel := -37.5
var redskapvinkel := 3.0
var onsket_loft := 0.0 ## -1 senk til 1 løft
var onsket_vipp := 0.0 ## -1 tipp frem til 1 vipp tilbake
var last_pa_gafler := 0.0 ## kg, sist målt
var for_tung := false

var _kjoretoy: Kjoretoy
var _armer: Array[MeshInstance3D] = []
var _redskap: Node3D
var _former: Array[CollisionShape3D] = [] # i redskapets ramme, med sin grunnplassering
var _grunnplass: Array[Transform3D] = []
var _maleform: BoxShape3D

## Gaflenes tverrsnitt og plass i redskapets ramme (opphav i dreiepunktet på redskapet).
const TINDE_X := 0.25
const TINDE_Y := -0.25
const TINDE_LENGDE := 1.1


## Kalles fra kjøretøyet i dets _ready, for formene må ligge direkte under kjøretøyet.
func bygg(kjoretoy: Kjoretoy) -> void:
	_kjoretoy = kjoretoy
	armvinkel = arm_min
	var stal := StandardMaterial3D.new()
	stal.albedo_color = Color(0.2, 0.22, 0.24)
	stal.metallic = 0.6
	stal.roughness = 0.45
	var arm_farge := StandardMaterial3D.new()
	arm_farge.albedo_color = Color(0.12, 0.33, 0.42)

	for x in [-0.62, 0.62]:
		var arm := MeshInstance3D.new()
		var boks := BoxMesh.new()
		boks.size = Vector3(0.12, 0.2, armlengde)
		boks.material = arm_farge
		arm.mesh = boks
		arm.set_meta("x", x)
		add_child(arm)
		_armer.append(arm)
		var tarn := MeshInstance3D.new()
		var tarnboks := BoxMesh.new()
		tarnboks.size = Vector3(0.14, 1.0, 0.3)
		tarnboks.material = arm_farge
		tarn.mesh = tarnboks
		tarn.position = armfeste + Vector3(x, -0.45, 0)
		add_child(tarn)

	_redskap = Node3D.new()
	_redskap.name = "Pallegafler"
	add_child(_redskap)
	_del(Vector3(1.3, 0.9, 0.06), Vector3(0, 0.15, -0.03), stal, true)
	for x in [-TINDE_X, TINDE_X]:
		_del(Vector3(0.12, 0.05, TINDE_LENGDE), Vector3(x, TINDE_Y, -0.06 - TINDE_LENGDE / 2), stal, true)
		_del(Vector3(0.12, 0.45, 0.05), Vector3(x, TINDE_Y + 0.2, -0.085), stal, false)
	_maleform = BoxShape3D.new()
	_maleform.size = Vector3(1.4, 1.6, TINDE_LENGDE + 0.1)
	_oppdater_plass()


func _del(storrelse: Vector3, plass: Vector3, materiale: Material, kolliderer: bool) -> void:
	var synlig := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = storrelse
	mesh.material = materiale
	synlig.mesh = mesh
	synlig.position = plass
	_redskap.add_child(synlig)
	if kolliderer:
		var form := CollisionShape3D.new()
		var boks := BoxShape3D.new()
		boks.size = storrelse
		form.shape = boks
		form.name = "Gaffelform%d" % _former.size()
		_kjoretoy.add_child(form)
		_former.append(form)
		_grunnplass.append(Transform3D(Basis.IDENTITY, plass))


## Hvor redskapets dreiepunkt er, lokalt i kjøretøyet.
func redskapspunkt() -> Vector3:
	var v := deg_to_rad(armvinkel)
	return armfeste + Vector3(0, sin(v), -cos(v)) * armlengde


## Gaffelspissenes høyde over traktorens bunn (lokal y), nyttig for tester og visning.
func gaffelhoyde() -> float:
	return redskapspunkt().y + TINDE_Y


func _oppdater_plass() -> void:
	var p := redskapspunkt()
	var v := deg_to_rad(armvinkel)
	for arm in _armer:
		var midt := (armfeste + p) / 2.0
		midt.x = arm.get_meta("x")
		arm.position = midt
		arm.rotation = Vector3(v, 0, 0)
	# Parallellføring: redskapet holder vinkelen sin uansett armhøyde.
	var ramme := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(redskapvinkel)), p)
	_redskap.transform = ramme
	for i in _former.size():
		_former[i].transform = ramme * _grunnplass[i]


func _physics_process(delta: float) -> void:
	if _kjoretoy == null:
		return
	if not _kjoretoy.styring_overstyrt:
		if _kjoretoy.forer != null:
			onsket_loft = Input.get_axis("kj_laster_ned", "kj_laster_opp")
			onsket_vipp = Input.get_axis("kj_redskap_ned", "kj_redskap_opp")
		else:
			onsket_loft = 0.0
			onsket_vipp = 0.0

	last_pa_gafler = _mal_last()
	for_tung = last_pa_gafler > loftekapasitet
	var fart := armfart * clampf(1.0 - 0.5 * last_pa_gafler / loftekapasitet, 0.3, 1.0)
	var loft := onsket_loft
	if for_tung and loft > 0.0:
		loft = 0.0 # Hydraulikken klarer ikke mer. Overtrykksventilen åpner.
	var ny_arm := clampf(armvinkel + loft * fart * delta, arm_min, arm_maks)
	var vipp := onsket_vipp
	if for_tung and vipp > 0.0:
		vipp = 0.0
	var ny_redskap := clampf(redskapvinkel + vipp * redskapfart * delta, redskap_min, redskap_maks)
	if ny_arm != armvinkel or ny_redskap != redskapvinkel:
		armvinkel = ny_arm
		redskapvinkel = ny_redskap
		_oppdater_plass()


## Summen av vekten på last som ligger på eller over gaflene.
func _mal_last() -> float:
	var rom := _kjoretoy.get_world_3d().direct_space_state
	var sporring := PhysicsShapeQueryParameters3D.new()
	sporring.shape = _maleform
	var midt := Transform3D(Basis.IDENTITY, Vector3(0, TINDE_Y + 0.85, -0.06 - TINDE_LENGDE / 2))
	sporring.transform = _kjoretoy.global_transform * _redskap.transform * midt
	sporring.exclude = [_kjoretoy.get_rid()]
	var sum := 0.0
	var sett := {}
	for treff in rom.intersect_shape(sporring, 16):
		var obj = treff.collider
		if obj is RigidBody3D and obj.is_in_group("last") and not sett.has(obj):
			sett[obj] = true
			sum += (obj as RigidBody3D).mass
	return sum


func hud_tekst() -> String:
	var tekst := "Laster: arm %d°, gafler %d°\nPå gaflene: %d kg av %d kg" % [
		roundi(armvinkel), roundi(redskapvinkel), roundi(last_pa_gafler), roundi(loftekapasitet)]
	if for_tung:
		tekst += "\nFor tungt! Hydraulikken orker ikke å løfte."
	return tekst
