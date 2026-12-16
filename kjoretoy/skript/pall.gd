## En pall med last som frontlasteren kan løfte. Gaflene går inn fra for- eller baksiden (lokal Z).
## Pallen er 1,2 m lang og 1,0 m bred, med tre meier og åpninger på 12 cm under dekket.
class_name Pall
extends RigidBody3D

@export var last_kg := 800.0 ## vekten av det som står på pallen
@export var innhold := "Planker"
@export var lasthoyde := 0.8 ## m
@export var farge := Color(0.62, 0.48, 0.3)

const PALLVEKT := 25.0
const LENGDE := 1.2
const BREDDE := 1.0
const MEIEHOYDE := 0.12
const DEKK := 0.03


func _ready() -> void:
	add_to_group("last")
	mass = PALLVEKT + last_kg
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, MEIEHOYDE + DEKK + lasthoyde * 0.5, 0)
	can_sleep = false
	var fysikk := PhysicsMaterial.new()
	fysikk.friction = 0.6
	physics_material_override = fysikk

	var tre := StandardMaterial3D.new()
	tre.albedo_color = Color(0.78, 0.66, 0.47)
	var lastfarge := StandardMaterial3D.new()
	lastfarge.albedo_color = farge

	for x in [-0.45, 0.0, 0.45]:
		_boks(Vector3(0.1, MEIEHOYDE, LENGDE), Vector3(x, MEIEHOYDE / 2, 0), tre)
	_boks(Vector3(BREDDE, DEKK, LENGDE), Vector3(0, MEIEHOYDE + DEKK / 2, 0), tre)
	var y0 := MEIEHOYDE + DEKK
	_boks(Vector3(BREDDE - 0.04, lasthoyde, LENGDE - 0.04), Vector3(0, y0 + lasthoyde / 2, 0), lastfarge)

	for side in [1, -1]:
		var skilt := Label3D.new()
		skilt.text = "%s\n%d kg" % [innhold, roundi(last_kg)]
		skilt.font_size = 64
		skilt.pixel_size = 0.004
		skilt.outline_size = 12
		skilt.position = Vector3(0, y0 + lasthoyde / 2, side * (LENGDE / 2 - 0.01))
		skilt.rotation.y = 0.0 if side == 1 else PI
		add_child(skilt)


func _boks(storrelse: Vector3, plass: Vector3, materiale: Material) -> void:
	var form := CollisionShape3D.new()
	var boks := BoxShape3D.new()
	boks.size = storrelse
	form.shape = boks
	form.position = plass
	add_child(form)
	var synlig := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = storrelse
	mesh.material = materiale
	synlig.mesh = mesh
	synlig.position = plass
	add_child(synlig)
