## Bygger terrenget for Nyhus: synlige ruter med to detaljnivåer og en kollisjonsflate med 1 m oppløsning.
class_name Terreng
extends Node3D

@export var datasti := "res://assets/terreng/nyhus_dtm"
@export var arealsti := "res://assets/terreng/nyhus_ar5"
@export var rutestorrelse := 128 # meter per synlig rute
@export var detaljavstand := 350.0 # meter der rutene bytter fra 1 m til 8 m oppløsning

var kart: Hoydekart
var areal: Arealkart
var materiale: ShaderMaterial

const SKYGGER := preload("res://shaders/terreng.gdshader")


func _ready() -> void:
	kart = Hoydekart.last(datasti)
	areal = Arealkart.last(arealsti)
	_lag_kollisjon()
	_lag_ruter()


func hoyde(x: float, z: float) -> float:
	return kart.hoyde(x, z)


## Underlaget på posisjon (x, z), slik kjøretøyene bruker det: asfalt, grus, gress, jord eller gjorme.
func underlag_pa(x: float, z: float) -> String:
	match areal.type_pa(x, z):
		Arealkart.Type.SAMFERDSEL:
			return "asfalt"
		Arealkart.Type.BEBYGD:
			return "grus"
		Arealkart.Type.FULLDYRKA, Arealkart.Type.OVERFLATEDYRKA:
			return "jord"
		Arealkart.Type.MYR:
			return "gjorme"
	return "gress"


## Setter årstiden for fargene på mark og jorder: dag i året, 1 til 365.
func sett_dag(dag: int) -> void:
	if materiale:
		materiale.set_shader_parameter("dag", float(dag))


func _lag_kollisjon() -> void:
	var kropp := StaticBody3D.new()
	kropp.name = "Kollisjon"
	kropp.add_to_group("terreng")
	# Kjøretøy som spør kollideren om underlaget, får svar per posisjon via underlag_pa().
	kropp.set_meta("terreng", self)
	var form := HeightMapShape3D.new()
	form.map_width = kart.punkter_per_side
	form.map_depth = kart.punkter_per_side
	form.map_data = kart.hoyder
	var kollisjon := CollisionShape3D.new()
	kollisjon.shape = form
	kropp.add_child(kollisjon)
	add_child(kropp)


func _lag_ruter() -> void:
	var tekstur := ImageTexture.create_from_image(kart.som_bilde())
	materiale = ShaderMaterial.new()
	materiale.shader = SKYGGER
	materiale.set_shader_parameter("hoydekart", tekstur)
	materiale.set_shader_parameter("arealkart", ImageTexture.create_from_image(areal.som_bilde()))
	materiale.set_shader_parameter("punkter_per_side", float(kart.punkter_per_side))
	materiale.set_shader_parameter("avstand", kart.avstand)

	var fin := _flate(rutestorrelse)
	var grov := _flate(rutestorrelse / 8)
	var antall := ceili(kart.halv * 2.0 / rutestorrelse)
	var start := -antall * rutestorrelse * 0.5
	for i in antall:
		for j in antall:
			var senter := Vector3(start + (i + 0.5) * rutestorrelse, 0, start + (j + 0.5) * rutestorrelse)
			add_child(_rute(fin, materiale, senter, 0.0, detaljavstand))
			add_child(_rute(grov, materiale, senter, detaljavstand, 0.0))


func _flate(oppdelinger: int) -> PlaneMesh:
	var flate := PlaneMesh.new()
	flate.size = Vector2(rutestorrelse, rutestorrelse)
	flate.subdivide_width = oppdelinger - 1
	flate.subdivide_depth = oppdelinger - 1
	# Høyden settes i skyggeren, så boksen må dekke hele høydespennet.
	flate.custom_aabb = AABB(Vector3(-rutestorrelse * 0.5, -10, -rutestorrelse * 0.5), Vector3(rutestorrelse, 120, rutestorrelse))
	return flate


func _rute(flate: PlaneMesh, materiale: Material, senter: Vector3, fra: float, til: float) -> MeshInstance3D:
	var rute := MeshInstance3D.new()
	rute.mesh = flate
	rute.material_override = materiale
	rute.position = senter
	rute.visibility_range_begin = fra
	rute.visibility_range_end = til
	return rute
