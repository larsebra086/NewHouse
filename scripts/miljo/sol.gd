## Sola over Nyhus: regner ut solhøyde og retning for valgt dato og klokkeslett og styrer lys og himmel.
## Formlene er NOAAs forenklede solposisjon, nøyaktig til omtrent ett tidels grad.
class_name Sol
extends Node

const BREDDEGRAD := 60.818 # Nyhusgutua 56
const LENGDEGRAD := 11.173

@export var lys_sti: NodePath = ^"../Sol"
@export var miljo_sti: NodePath = ^"../Miljo"
@export var terreng_sti: NodePath = ^"../Terreng"

## Dag i året, 1 til 365.
var dag := 172:
	set(v):
		dag = clampi(v, 1, 365)
		oppdater()
		if _terreng:
			_terreng.sett_dag(dag)
## Lokal klokketid i timer, 0 til 24. Sommertid regnes med fra siste søndag i mars til siste søndag i oktober.
var klokke := 13.0:
	set(v):
		klokke = fposmod(v, 24.0)
		oppdater()

var hoyde_grader := 0.0
var retning_grader := 0.0 # fra nord, med klokka

var _lys: DirectionalLight3D
var _miljo: Environment
var _terreng: Terreng


func _ready() -> void:
	_lys = get_node(lys_sti)
	_miljo = (get_node(miljo_sti) as WorldEnvironment).environment
	_terreng = get_node_or_null(terreng_sti)
	if _terreng:
		_terreng.sett_dag.call_deferred(dag)
	oppdater()


static func er_sommertid(d: int) -> bool:
	return d >= 87 and d < 300 # omtrent 28. mars til 26. oktober


## Solhøyde og retning i grader for dag i året og lokal klokketid.
static func posisjon(d: int, lokal_tid: float) -> Vector2:
	var utc := lokal_tid - (2.0 if er_sommertid(d) else 1.0)
	var g := TAU / 365.0 * (d - 1 + (utc - 12.0) / 24.0)
	var tidsjevning := 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
	var deklinasjon := 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
	var soltid := utc * 60.0 + tidsjevning + 4.0 * LENGDEGRAD
	var timevinkel := deg_to_rad(soltid / 4.0 - 180.0)
	var bredde := deg_to_rad(BREDDEGRAD)
	var cos_senit := sin(bredde) * sin(deklinasjon) + cos(bredde) * cos(deklinasjon) * cos(timevinkel)
	var senit := acos(clampf(cos_senit, -1.0, 1.0))
	var asimut := atan2(sin(timevinkel), cos(timevinkel) * sin(bredde) - tan(deklinasjon) * cos(bredde)) + PI
	return Vector2(90.0 - rad_to_deg(senit), fposmod(rad_to_deg(asimut), 360.0))


## Retningen mot sola i spillverdenen (X øst, -Z nord, Y opp).
static func retning_mot_sola(hoyde: float, asimut: float) -> Vector3:
	var h := deg_to_rad(hoyde)
	var a := deg_to_rad(asimut)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))


func oppdater() -> void:
	if _lys == null:
		return
	var p := posisjon(dag, klokke)
	hoyde_grader = p.x
	retning_grader = p.y
	var mot := retning_mot_sola(maxf(p.x, 2.0), p.y)
	_lys.basis = Basis.looking_at(-mot, Vector3.UP if absf(mot.y) < 0.99 else Vector3.FORWARD)
	# Lyset dempes i skumring og blir varmere når sola står lavt.
	var dagslys := smoothstep(-6.0, 6.0, p.x)
	var lav := 1.0 - smoothstep(2.0, 20.0, p.x)
	# Lav sol går gjennom mer luft og gir svakere lys.
	_lys.light_energy = lerpf(0.0, 1.0, dagslys) * lerpf(1.0, 0.55, lav)
	_lys.light_color = Color(1.0, 0.97, 0.92).lerp(Color(1.0, 0.68, 0.42), lav * dagslys)
	_lys.shadow_enabled = p.x > 0.5
	var himmel := _miljo.sky.sky_material as ProceduralSkyMaterial
	var natt := Color(0.03, 0.05, 0.10)
	himmel.sky_top_color = natt.lerp(Color(0.26, 0.45, 0.74).lerp(Color(0.22, 0.34, 0.58), lav), dagslys)
	var solnedgang := 1.0 - smoothstep(-2.0, 8.0, p.x)
	himmel.sky_horizon_color = Color(0.08, 0.10, 0.16).lerp(Color(0.72, 0.79, 0.86).lerp(Color(0.92, 0.62, 0.42), solnedgang * 0.8), dagslys)
	himmel.ground_horizon_color = himmel.sky_horizon_color
	_miljo.ambient_light_energy = lerpf(0.06, 0.4, dagslys) * lerpf(1.0, 0.75, lav)
	_miljo.fog_light_color = himmel.sky_horizon_color


static func datotekst(d: int) -> String:
	var maaneder := ["januar", "februar", "mars", "april", "mai", "juni", "juli", "august", "september", "oktober", "november", "desember"]
	var lengder := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var rest := d
	for i in 12:
		if rest <= lengder[i]:
			return "%d. %s" % [rest, maaneder[i]]
		rest -= lengder[i]
	return "31. desember"
