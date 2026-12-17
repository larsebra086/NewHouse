## Samler mange bokser og flater i ett mesh med én flate per materiale. Brukes til å bygge detaljerte hus raskt.
class_name Modellbygger
extends RefCounted

var _verktoy := {} # materiale -> SurfaceTool for bokser og andre ferdige mesh
var _flater := {} # materiale -> SurfaceTool for flater lagt inn punkt for punkt


## Ferdige mesh og håndlagde flater holdes i hver sin SurfaceTool, fordi de har ulikt punktformat.
func _st(materiale: Material, flate := false) -> SurfaceTool:
	var tabell := _flater if flate else _verktoy
	if not tabell.has(materiale):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(materiale)
		tabell[materiale] = st
	return tabell[materiale]


## Legger til en boks med gitt størrelse. Transformen plasserer boksens midtpunkt.
func boks(materiale: Material, storrelse: Vector3, plass: Transform3D) -> void:
	var b := BoxMesh.new()
	b.size = storrelse
	_st(materiale).append_from(b, 0, plass)


## Legger til en firkant a-b-c-d. Hvis mot er gitt, snus flaten slik at forsiden vender den veien.
## Normalen settes eksplisitt, så lyset faller riktig uansett rekkefølge.
func firkant(materiale: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, mot := Vector3.ZERO) -> void:
	trekant(materiale, a, b, c, mot)
	trekant(materiale, a, c, d, mot)


func trekant(materiale: Material, a: Vector3, b: Vector3, c: Vector3, mot := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a).normalized()
	if mot != Vector3.ZERO and n.dot(mot) < 0:
		var t := b
		b = c
		c = t
		n = -n
	var st := _st(materiale, true)
	# Godot tegner forsiden der hjørnene går med klokka sett forfra, altså motsatt av normalen over.
	for p in [a, c, b]:
		st.set_normal(n)
		st.add_vertex(p)


func lag_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for tabell in [_verktoy, _flater]:
		for m in tabell:
			var st: SurfaceTool = tabell[m]
			st.commit(mesh)
	return mesh
