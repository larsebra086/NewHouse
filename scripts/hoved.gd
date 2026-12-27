## Startscenen: plasserer spilleren på tunet, viser posisjon og styrer sol, oversiktskamera og utviklingsalternativer.
extends Node3D

@onready var terreng: Terreng = $Terreng
@onready var spiller: CharacterBody3D = $Spiller
@onready var status: Label = $Status
@onready var utvikling: Label = $Utvikling
@onready var malekubikk: Node3D = $Malekubikk
@onready var sol: Sol = $Solstyring
@onready var alternativer: Alternativer = $Alternativer
@onready var oversikt: Camera3D = $Oversikt
@onready var redigering: Terrengredigering = $Terrengredigering

const START := Vector2(9, 1) # på tunet foran inngangen til hovedbygningen, meter øst og sør for adressepunktet
const TUNET := Vector2(25, 8) # omtrent midt mellom de fire byggene

var oversikt_vinkel := 200.0 # grader fra nord, med klokka, som kameraet ser fra
var oversikt_hoyde := 70.0


func _ready() -> void:
	plasser_pa_bakken(spiller, START, 0.2)
	spiller.rotation_degrees.y = Vaaningshus.VRIDNING # ser vestover mot inngangen
	plasser_pa_bakken(malekubikk, START + Vector2(4, 5), 0.5)
	alternativer.endret.connect(_vis_utvikling)
	_plasser_oversikt()
	_vis_utvikling()


func plasser_pa_bakken(node: Node3D, xz: Vector2, over: float) -> void:
	node.position = Vector3(xz.x, terreng.hoyde(xz.x, xz.y) + over, xz.y)


## Slår oversiktskameraet av eller på.
func vis_oversikt(pa: bool) -> void:
	if pa:
		_plasser_oversikt()
		oversikt.make_current()
	else:
		(spiller.get_node("Hode/Kamera") as Camera3D).make_current()


func _plasser_oversikt() -> void:
	var a := deg_to_rad(oversikt_vinkel)
	var avstand := oversikt_hoyde * 1.4
	var mal := Vector3(TUNET.x, terreng.hoyde(TUNET.x, TUNET.y), TUNET.y)
	oversikt.position = mal + Vector3(sin(a) * avstand, oversikt_hoyde, -cos(a) * avstand)
	oversikt.look_at(mal, Vector3.UP)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not k.pressed:
		return
	if k.physical_keycode == KEY_M:
		redigering.sett_aktiv(not redigering.aktiv)
		get_viewport().set_input_as_handled()
		return
	if redigering.aktiv:
		# Tall, Ctrl+Z og Backspace hører til terrengverktøyene i terrengmodus.
		if redigering.handter_tast(k):
			get_viewport().set_input_as_handled()
			return
		if k.physical_keycode == KEY_O:
			return
	match k.physical_keycode:
		KEY_O:
			vis_oversikt(not oversikt.current)
		KEY_T:
			sol.klokke += 1.0
		KEY_G:
			sol.klokke -= 1.0
		KEY_Y:
			sol.dag = wrapi(sol.dag + 7, 1, 366)
		KEY_H:
			sol.dag = wrapi(sol.dag - 7, 1, 366)
		KEY_TAB:
			alternativer.sammenlign_med_i_dag = not alternativer.sammenlign_med_i_dag
			terreng.vis_plan = not alternativer.sammenlign_med_i_dag
		_:
			var nr := k.physical_keycode - KEY_1
			if nr >= 0 and nr < 9 and nr < alternativer.alternativer.size():
				alternativer.sett_aktiv(nr, not alternativer.alternativer[nr].aktiv)
			else:
				return
	_vis_utvikling()
	get_viewport().set_input_as_handled()


func _vis_utvikling() -> void:
	var linjer := ["%s kl. %02d:%02d · sol %.0f° over horisonten" % [Sol.datotekst(sol.dag), int(sol.klokke), int(fmod(sol.klokke, 1.0) * 60), sol.hoyde_grader]]
	linjer.append("")
	if alternativer.sammenlign_med_i_dag:
		linjer.append("VISER GÅRDEN SLIK DEN ER I DAG (Tab)")
	else:
		linjer.append("Utviklingsalternativer:")
	for i in alternativer.alternativer.size():
		var a: Dictionary = alternativer.alternativer[i]
		linjer.append("%d  [%s] %s" % [i + 1, "x" if a.aktiv else " ", a.navn])
	var nytt := alternativer.nytt_bebygd_areal()
	if nytt > 0.0:
		linjer.append("Nytt bebygd areal: %.0f m²" % nytt)
	utvikling.text = "\n".join(linjer)


func _process(_delta: float) -> void:
	if oversikt.current and not redigering.aktiv:
		var dreie := 0.0
		if Input.is_physical_key_pressed(KEY_Q):
			dreie -= 1.0
		if Input.is_physical_key_pressed(KEY_E):
			dreie += 1.0
		var opp := (1.0 if Input.is_physical_key_pressed(KEY_R) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_F) else 0.0)
		if dreie != 0.0 or opp != 0.0:
			oversikt_vinkel += dreie * 40.0 * _delta
			oversikt_hoyde = clampf(oversikt_hoyde + opp * 30.0 * _delta, 15.0, 400.0)
			_plasser_oversikt()
	var p := spiller.global_position
	var ost_vest := "%.0f m %s" % [absf(p.x), "øst" if p.x >= 0 else "vest"]
	var nord_sor := "%.0f m %s" % [absf(p.z), "sør" if p.z >= 0 else "nord"]
	status.text = "%s · %s for adressepunktet · %.1f moh · %s" % [ost_vest, nord_sor, p.y + terreng.kart.grunnhoyde_moh, terreng.areal.navn_pa(p.x, p.z)]
