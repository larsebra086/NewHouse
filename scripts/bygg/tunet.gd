## Tunet mellom byggene: gjerder, gangvei og plasser, anslått fra skråfoto. Koordinatene er meter øst (x) og
## sør (z) for adressepunktet, og alle står samlet her øverst så de er lette å justere.
class_name Tunet
extends Gardsbygg

## Hvite stakittgjerder, fra punkt til punkt.
const GJERDER := [
	[Vector2(6.0, -3.5), Vector2(12.5, -3.5)], # nord for hagen, fra hovedbygningen mot øst
	[Vector2(13.0, 0.5), Vector2(13.0, 20.0)], # østsiden av hagen ned mot kårboligen
]
## Buet grusgang fra inngangen til hovedbygningen ut til åpningen i gjerdet mot gårdsplassen.
const GANGVEI := [Vector2(1.5, -0.8), Vector2(4.5, 0.4), Vector2(8.0, 0.6), Vector2(11.0, -0.4), Vector2(13.5, -1.6)]
## Kartbygninger som ikke finnes på flyfotoene (trolig trekroner som er tolket som bygg).
const FJERN_KARTBYGG := [Vector2(-13.0, 8.5)]

var _grus: StandardMaterial3D


func _init() -> void:
	senter = Vector2.ZERO
	vridning = 0.0
	lengde = 0.0
	bredde = 0.0
	gulv_over_terreng = 0.0


func _grunnmur() -> void:
	pass


func _vegger() -> void:
	pass


func _tak_og_gavler() -> void:
	pass


func dekker(x: float, z: float) -> bool:
	for p in FJERN_KARTBYGG:
		if Vector2(x, z).distance_to(p) < 1.0:
			return true
	return false


func _detaljer() -> void:
	_grus = _mat(Color(0.30, 0.28, 0.25))
	for g in GJERDER:
		_stakitt(g[0], g[1])
	for i in GANGVEI.size() - 1:
		_stistykke(GANGVEI[i], GANGVEI[i + 1], 1.3)


## Et stykke grusgang som ligger oppå terrenget.
func _stistykke(a: Vector2, b: Vector2, bredde_s: float) -> void:
	var ya := _bakke(Vector3(a.x, 0, a.y))
	var yb := _bakke(Vector3(b.x, 0, b.y))
	var fra := Vector3(a.x, ya + 0.03, a.y)
	var til := Vector3(b.x, yb + 0.03, b.y)
	var langs := (til - fra).normalized()
	var tvers := langs.cross(Vector3.UP).normalized()
	var basis := Basis(langs, tvers.cross(langs), tvers)
	_b.boks(_grus, Vector3(fra.distance_to(til) + 0.6, 0.06, bredde_s), Transform3D(basis, (fra + til) / 2))
