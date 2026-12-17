## Plasserer bygninger og trær som er funnet i Kartverkets overflatemodell.
## Bygningene får vegger opp til gesimsen og saltak opp til mønet. Trærne får høyden de har i virkeligheten.
class_name Kartobjekter
extends Node3D

@export var datasti := "res://assets/terreng/nyhus_objekter.json"
@export var terreng_sti: NodePath = ^"../Terreng"
@export var tre_synlighet := 900.0 # meter
@export var tre_rute := 256.0 # meter per gruppe av trær

const TAKUTSTIKK := 0.4
const VEGG_HVIT := Color(0.86, 0.84, 0.78)
const VEGG_ROD := Color(0.50, 0.12, 0.09)
const TAK := Color(0.17, 0.17, 0.19)

var bygninger: Array = []
var traer: Array = []


func _ready() -> void:
	var terreng: Terreng = get_node(terreng_sti)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(datasti))
	# Bygg som er modellert for hånd (gruppen egne_bygg) erstatter det som er funnet i kartdataene der de står.
	var egne := get_tree().get_nodes_in_group("egne_bygg")
	var dekket := func(x: float, z: float) -> bool:
		for b in egne:
			if b.dekker(x, z):
				return true
		return false
	bygninger = data.bygninger.filter(func(b): return not dekket.call(b.x, b.z))
	traer = data.traer.filter(func(t): return not dekket.call(t[0], t[1]))
	for b in bygninger:
		add_child(lag_bygning(b, terreng))
	_lag_traer(terreng)


## Lager én bygning. Lengden ligger langs lokal X, og mønet følger lengden.
static func lag_bygning(b: Dictionary, terreng: Terreng) -> StaticBody3D:
	var lengde: float = b.lengde
	var bredde: float = b.bredde
	var gesims: float = b.gesims
	var mone: float = b.mone
	var bakke: float = b.bakke_moh - terreng.kart.grunnhoyde_moh
	# Laveste terrengpunkt under bygningen, så veggene ikke svever i skrått terreng.
	var laveste := bakke
	var rot := Basis(Vector3.UP, deg_to_rad(b.retning_grader))
	for hx in [-0.5, 0.5]:
		for hz in [-0.5, 0.5]:
			var hjorne: Vector3 = rot * Vector3(hx * lengde, 0, hz * bredde)
			laveste = minf(laveste, terreng.hoyde(b.x + hjorne.x, b.z + hjorne.z))
	var fot := laveste - bakke - 0.3

	var kropp := StaticBody3D.new()
	kropp.name = "Bygning"
	kropp.position = Vector3(b.x, bakke, b.z)
	kropp.basis = rot

	var veggfarge := VEGG_ROD if lengde * bredde > 250.0 else VEGG_HVIT
	var vegger := MeshInstance3D.new()
	var boks := BoxMesh.new()
	boks.size = Vector3(lengde, gesims - fot, bredde)
	boks.material = _materiale(veggfarge)
	vegger.mesh = boks
	vegger.position.y = (gesims + fot) * 0.5
	kropp.add_child(vegger)

	var form := CollisionShape3D.new()
	var boksform := BoxShape3D.new()
	boksform.size = boks.size
	form.shape = boksform
	form.position = vegger.position
	kropp.add_child(form)

	if mone - gesims >= 0.5:
		var tak := MeshInstance3D.new()
		tak.mesh = _saltak(lengde, bredde, gesims, mone, veggfarge)
		kropp.add_child(tak)
		var takform := CollisionShape3D.new()
		takform.shape = tak.mesh.create_convex_shape()
		kropp.add_child(takform)
	return kropp


static func _materiale(farge: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farge
	m.roughness = 0.9
	return m


static func _saltak(lengde: float, bredde: float, gesims: float, mone: float, veggfarge: Color) -> ArrayMesh:
	var hl := lengde * 0.5
	var hb := bredde * 0.5
	var helning := (mone - gesims) / hb
	var o := TAKUTSTIKK
	var ytre := gesims - helning * o
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_materiale(TAK))
	for side in [-1.0, 1.0]:
		var a := Vector3(-hl - o, ytre, side * (hb + o))
		var b := Vector3(hl + o, ytre, side * (hb + o))
		var c := Vector3(hl + o, mone, 0)
		var d := Vector3(-hl - o, mone, 0)
		if side > 0:
			_firkant(st, b, a, d, c)
		else:
			_firkant(st, a, b, c, d)
	st.generate_normals()
	var mesh := st.commit()
	var gavl := SurfaceTool.new()
	gavl.begin(Mesh.PRIMITIVE_TRIANGLES)
	gavl.set_material(_materiale(veggfarge))
	for ende in [-1.0, 1.0]:
		var p1 := Vector3(ende * hl, gesims, -hb)
		var p2 := Vector3(ende * hl, gesims, hb)
		var p3 := Vector3(ende * hl, mone, 0)
		if ende > 0:
			gavl.add_vertex(p1); gavl.add_vertex(p2); gavl.add_vertex(p3)
		else:
			gavl.add_vertex(p1); gavl.add_vertex(p3); gavl.add_vertex(p2)
	gavl.generate_normals()
	return gavl.commit(mesh)


static func _firkant(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.add_vertex(p)


func _lag_traer(terreng: Terreng) -> void:
	var gran := _gran_mesh()
	var lov := _lov_mesh()
	var grupper := {}
	for t in traer:
		var nokkel := Vector2i(floori(t[0] / tre_rute), floori(t[1] / tre_rute))
		if not grupper.has(nokkel):
			grupper[nokkel] = []
		grupper[nokkel].append(t)
	for nokkel in grupper:
		var liste: Array = grupper[nokkel]
		var granliste := []
		var lovliste := []
		for t in liste:
			# Fast tilfeldig valg per tre, slik at skogen blir lik hver gang.
			if hash(Vector2i(t[0], t[1])) % 10 < 6:
				granliste.append(t)
			else:
				lovliste.append(t)
		var senter := Vector3((nokkel.x + 0.5) * tre_rute, 0, (nokkel.y + 0.5) * tre_rute)
		for par in [[gran, granliste], [lov, lovliste]]:
			if par[1].is_empty():
				continue
			add_child(_tregruppe(par[0], par[1], terreng, senter))
		add_child(_tre_kollisjon(liste, terreng))


func _tregruppe(mesh: Mesh, liste: Array, terreng: Terreng, senter: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = liste.size()
	for i in liste.size():
		var t: Array = liste[i]
		var h: float = t[2]
		var vri := float(hash(Vector2i(t[1], t[0])) % 360)
		var basis := Basis(Vector3.UP, deg_to_rad(vri)).scaled(Vector3(h, h, h) / 10.0)
		var pos := Vector3(t[0], terreng.hoyde(t[0], t[1]) - 0.2, t[1]) - senter
		mm.set_instance_transform(i, Transform3D(basis, pos))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.position = senter
	inst.visibility_range_end = tre_synlighet
	return inst


func _tre_kollisjon(liste: Array, terreng: Terreng) -> StaticBody3D:
	var kropp := StaticBody3D.new()
	for t in liste:
		var h: float = t[2]
		var stamme := CylinderShape3D.new()
		stamme.radius = clampf(h * 0.012, 0.08, 0.35)
		stamme.height = 3.0
		var form := CollisionShape3D.new()
		form.shape = stamme
		form.position = Vector3(t[0], terreng.hoyde(t[0], t[1]) + 1.3, t[1])
		kropp.add_child(form)
	return kropp


## Gran på 10 m: stamme og kjegleformet krone. Skaleres til riktig høyde.
static func _gran_mesh() -> ArrayMesh:
	var stamme := CylinderMesh.new()
	stamme.top_radius = 0.08
	stamme.bottom_radius = 0.16
	stamme.height = 2.5
	stamme.radial_segments = 6
	var krone := CylinderMesh.new()
	krone.top_radius = 0.0
	krone.bottom_radius = 1.9
	krone.height = 8.5
	krone.radial_segments = 8
	return _sett_sammen(stamme, Vector3(0, 1.25, 0), Color(0.30, 0.22, 0.15), krone, Vector3(0, 5.75, 0), Color(0.11, 0.20, 0.11))


## Løvtre på 10 m: stamme og rund krone.
static func _lov_mesh() -> ArrayMesh:
	var stamme := CylinderMesh.new()
	stamme.top_radius = 0.1
	stamme.bottom_radius = 0.18
	stamme.height = 4.0
	stamme.radial_segments = 6
	var krone := SphereMesh.new()
	krone.radius = 3.0
	krone.height = 6.5
	krone.radial_segments = 10
	krone.rings = 6
	return _sett_sammen(stamme, Vector3(0, 2.0, 0), Color(0.33, 0.27, 0.20), krone, Vector3(0, 6.6, 0), Color(0.20, 0.33, 0.13))


static func _sett_sammen(a: PrimitiveMesh, pa: Vector3, fa: Color, b: PrimitiveMesh, pb: Vector3, fb: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	var mesh := ArrayMesh.new()
	for del in [[a, pa, fa], [b, pb, fb]]:
		st.clear()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(_materiale(del[2]))
		st.append_from(del[0], 0, Transform3D(Basis(), del[1]))
		st.commit(mesh)
	return mesh
