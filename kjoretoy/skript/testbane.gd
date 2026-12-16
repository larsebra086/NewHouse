## Testbane for kjøretøy: flatt gress, asfaltvei, grus, gjørme og bakker på 10°, 20° og 30°.
## Banen bygges når scenen starter. Hver flate er merket med sitt underlag.
extends Node3D

var _materialer := {}

const FARGER := {
	"gress": Color(0.33, 0.47, 0.24),
	"asfalt": Color(0.22, 0.22, 0.23),
	"grus": Color(0.55, 0.5, 0.42),
	"gjorme": Color(0.3, 0.22, 0.14),
	"jord": Color(0.38, 0.27, 0.18),
}


func _ready() -> void:
	# Bakken: 300 × 300 m gress.
	_flate(Vector3(300, 1, 300), Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), "gress")
	# Asfaltvei rett frem fra start.
	_flate(Vector3(6, 0.1, 80), Transform3D(Basis.IDENTITY, Vector3(0, -0.04, -30)), "asfalt")
	# Grusplass og gjørmehull til venstre.
	_flate(Vector3(16, 0.1, 16), Transform3D(Basis.IDENTITY, Vector3(-16, -0.04, 6)), "grus")
	_flate(Vector3(16, 0.1, 16), Transform3D(Basis.IDENTITY, Vector3(-16, -0.04, -24)), "gjorme")
	_flate(Vector3(16, 0.1, 16), Transform3D(Basis.IDENTITY, Vector3(-16, -0.04, -44)), "jord")
	_skilt("Grus", Vector3(-16, 1.5, -2))
	_skilt("Gjørme", Vector3(-16, 1.5, -32))
	_skilt("Pløyd jord", Vector3(-16, 1.5, -52))
	# Bakker til høyre, kjøres mot -Z.
	bakke(14.0, -12.0, 10.0, "gress")
	bakke(21.0, -12.0, 20.0, "gress")
	bakke(28.0, -12.0, 30.0, "gress")
	bakke(35.0, -12.0, 20.0, "gjorme")
	bakke(42.0, -12.0, 20.0, "asfalt", 6.0)


## Lager en bakke opp, et platå på toppen og en bakke ned igjen. Bakken starter ved (x, 0, z) og går mot -Z.
func bakke(x: float, z: float, grader: float, underlag: String, hoyde := 3.0, bredde := 5.0) -> void:
	var v := deg_to_rad(grader)
	var lengde := hoyde / sin(v)
	var tykkelse := 1.0
	var plato := 6.0
	var horisontal := hoyde / tan(v)
	# Oppoverbakke: overflatens midtpunkt ligger halvveis opp.
	var opp_basis := Basis(Vector3.RIGHT, v)
	var normal := opp_basis.y
	var midt := Vector3(x, hoyde / 2.0, z - horisontal / 2.0)
	_flate(Vector3(bredde, tykkelse, lengde), Transform3D(opp_basis, midt - normal * tykkelse / 2.0), underlag)
	# Platå.
	var plato_z := z - horisontal - plato / 2.0
	_flate(Vector3(bredde, hoyde, plato), Transform3D(Basis.IDENTITY, Vector3(x, hoyde / 2.0, plato_z)), underlag)
	# Nedoverbakke.
	var ned_basis := Basis(Vector3.RIGHT, -v)
	var ned_midt := Vector3(x, hoyde / 2.0, z - horisontal - plato - horisontal / 2.0)
	_flate(Vector3(bredde, tykkelse, lengde), Transform3D(ned_basis, ned_midt - ned_basis.y * tykkelse / 2.0), underlag)
	_skilt("%d° %s" % [roundi(grader), Underlag.data(underlag).navn.to_lower()], Vector3(x, 1.2, z + 1.5))


func _flate(storrelse: Vector3, plass: Transform3D, underlag: String) -> StaticBody3D:
	var kropp := StaticBody3D.new()
	kropp.transform = plass
	kropp.set_meta("underlag", underlag)
	var form := CollisionShape3D.new()
	var boks := BoxShape3D.new()
	boks.size = storrelse
	form.shape = boks
	kropp.add_child(form)
	var synlig := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = storrelse
	mesh.material = _materiale(underlag)
	synlig.mesh = mesh
	kropp.add_child(synlig)
	add_child(kropp)
	return kropp


func _materiale(underlag: String) -> StandardMaterial3D:
	if not _materialer.has(underlag):
		var m := StandardMaterial3D.new()
		m.albedo_color = FARGER.get(underlag, Color.GRAY)
		m.roughness = 0.95
		_materialer[underlag] = m
	return _materialer[underlag]


func _skilt(tekst: String, plass: Vector3) -> void:
	var skilt := Label3D.new()
	skilt.text = tekst
	skilt.font_size = 96
	skilt.pixel_size = 0.01
	skilt.outline_size = 16
	skilt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	skilt.position = plass
	add_child(skilt)
