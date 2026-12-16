## En mellomstor firehjulstrukket traktor på rundt 6 tonn med frontlaster.
## Opphavet ligger på bakken midt mellom akslingene. Fremover er -Z.
class_name Traktor
extends Kjoretoy

@export var med_frontlaster := true

var laster: Frontlaster

const AKSEL_FORAN := -1.3
const AKSEL_BAK := 1.3
const SPOR := 0.95 # halv sporvidde
const RADIUS_FORAN := 0.6
const RADIUS_BAK := 0.85


func _bygg() -> void:
	forerplass = Vector3(0, 2.6, 0.55)
	hjul.append(Hjul.new("VF", Vector3(-SPOR, RADIUS_FORAN, AKSEL_FORAN), RADIUS_FORAN, 0.45, true, true))
	hjul.append(Hjul.new("HF", Vector3(SPOR, RADIUS_FORAN, AKSEL_FORAN), RADIUS_FORAN, 0.45, true, true))
	hjul.append(Hjul.new("VB", Vector3(-SPOR, RADIUS_BAK, AKSEL_BAK), RADIUS_BAK, 0.6, false, true))
	hjul.append(Hjul.new("HB", Vector3(SPOR, RADIUS_BAK, AKSEL_BAK), RADIUS_BAK, 0.6, false, true))

	var lakk := StandardMaterial3D.new()
	lakk.albedo_color = Color(0.12, 0.33, 0.42) # dyp blågrønn, Nyhus-farge
	lakk.roughness = 0.35
	var svart := StandardMaterial3D.new()
	svart.albedo_color = Color(0.07, 0.07, 0.08)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.7, 0.8, 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var lys := StandardMaterial3D.new()
	lys.albedo_color = Color(1, 0.95, 0.8)
	lys.emission_enabled = true
	lys.emission = Color(1, 0.95, 0.8)
	lys.emission_energy_multiplier = 0.6

	# Kollisjon: ramme og panser, kabin og hjul (litt mindre enn dekkene, så fjæringen tar bakken).
	_form(Vector3(0.9, 1.0, 2.2), Vector3(0, 1.2, -1.25))
	_form(Vector3(0.9, 0.6, 3.8), Vector3(0, 0.85, -0.2))
	_form(Vector3(1.5, 1.6, 1.9), Vector3(0, 2.25, 0.65))
	for h in hjul:
		var form := CollisionShape3D.new()
		var sylinder := CylinderShape3D.new()
		sylinder.radius = h.radius - 0.2
		sylinder.height = h.bredde
		form.shape = sylinder
		form.position = h.feste
		form.rotation.z = PI / 2
		add_child(form)

	# Utseende.
	_boks(Vector3(0.9, 1.0, 2.2), Vector3(0, 1.2, -1.25), lakk) # panser
	_boks(Vector3(0.92, 0.12, 2.25), Vector3(0, 1.72, -1.25), lakk)
	_boks(Vector3(0.8, 0.7, 0.08), Vector3(0, 1.2, -2.37), svart) # grill
	for x in [-0.3, 0.3]:
		_boks(Vector3(0.18, 0.1, 0.05), Vector3(x, 1.55, -2.38), lys)
	_boks(Vector3(0.9, 0.5, 3.6), Vector3(0, 0.8, -0.2), svart) # ramme og girkasse
	_boks(Vector3(1.5, 0.15, 1.9), Vector3(0, 1.5, 0.65), svart) # kabingulv
	_boks(Vector3(1.55, 0.1, 2.0), Vector3(0, 3.05, 0.65), lakk) # tak
	for x in [-0.73, 0.73]:
		for z in [-0.28, 1.58]:
			_boks(Vector3(0.07, 1.5, 0.07), Vector3(x, 2.3, z), svart) # stolper
	_boks(Vector3(1.4, 1.4, 0.02), Vector3(0, 2.3, -0.3), glass)
	_boks(Vector3(1.4, 1.4, 0.02), Vector3(0, 2.3, 1.58), glass)
	for x in [-0.74, 0.74]:
		_boks(Vector3(0.02, 1.4, 1.8), Vector3(x, 2.3, 0.65), glass)
	for x in [-1.0, 1.0]:
		_boks(Vector3(0.7, 0.06, 1.3), Vector3(x, 1.85, AKSEL_BAK), lakk) # skjermer
	_boks(Vector3(0.45, 0.5, 0.4), Vector3(0, 2.0, 0.5), svart) # sete
	var eksos := MeshInstance3D.new()
	var ror := CylinderMesh.new()
	ror.top_radius = 0.05
	ror.bottom_radius = 0.05
	ror.height = 1.2
	ror.material = svart
	eksos.mesh = ror
	eksos.position = Vector3(0.38, 2.2, -0.55)
	add_child(eksos)

	if med_frontlaster:
		laster = Frontlaster.new()
		laster.name = "Frontlaster"
		add_child(laster)
		laster.bygg(self)


func _form(storrelse: Vector3, plass: Vector3) -> void:
	var form := CollisionShape3D.new()
	var boks := BoxShape3D.new()
	boks.size = storrelse
	form.shape = boks
	form.position = plass
	add_child(form)


func _boks(storrelse: Vector3, plass: Vector3, materiale: Material) -> void:
	var synlig := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = storrelse
	mesh.material = materiale
	synlig.mesh = mesh
	synlig.position = plass
	add_child(synlig)


func hud_tekst() -> String:
	var tekst := super.hud_tekst()
	if laster != null:
		tekst += "\n" + laster.hud_tekst()
	tekst += "\n\nW/S gass og bak · A/D styr · Mellomrom brems\nR/F løft og senk · T/G vipp gafler · C kamera · E gå ut"
	return tekst
