## Autoload «Okonomi»: gården som bedrift er tilgjengelig overalt i spillet.
##
## Bruk fra andre deler av spillet:
##   Okonomi.gard.bruk_maskin("traktor", 0.5)          # spilleren kjørte en halvtime
##   Okonomi.gard.kjop("Materialer til vedbod", 12400)  # returnerer "" hvis det gikk
##   Okonomi.gard.inntekt("Brøytet for naboen", 1500)
##   Okonomi.gard.kan_betale(25000)
##   Okonomi.endret.connect(...)                        # når saldo eller noe annet endrer seg
##
## Tasten K åpner og lukker gårdskontoret.
extends Node

signal endret
signal melding(tekst: String)

const LAGRING := "user://okonomi_lagring.json"
const KONTOR := preload("res://okonomi/kontor/kontor.tscn")

var gard: Gard
var _lag: CanvasLayer
var _kontor: Control
var _mus_for: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	gard = _last() if FileAccess.file_exists(LAGRING) else Gard.ny()
	_koble(gard)


func _koble(g: Gard) -> void:
	g.endret.connect(func(): endret.emit())
	g.melding.connect(func(t): melding.emit(t))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("aapne_kontor"):
		veksle_kontor()
		get_viewport().set_input_as_handled()


func kontor_apent() -> bool:
	return is_instance_valid(_kontor) and _kontor.visible


func veksle_kontor() -> void:
	if kontor_apent():
		lukk_kontor()
	else:
		apne_kontor()


func apne_kontor() -> void:
	if not is_instance_valid(_lag):
		_lag = CanvasLayer.new()
		_lag.layer = 50
		add_child(_lag)
		_kontor = KONTOR.instantiate()
		_lag.add_child(_kontor)
		_kontor.lukket.connect(lukk_kontor)
	_mus_for = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_kontor.visible = true
	_kontor.oppdater()
	get_tree().paused = true


func lukk_kontor() -> void:
	if is_instance_valid(_kontor):
		_kontor.visible = false
	get_tree().paused = false
	Input.mouse_mode = _mus_for


func lagre() -> void:
	var f := FileAccess.open(LAGRING, FileAccess.WRITE)
	f.store_string(JSON.stringify(gard.til_dict(), "\t"))


func _last() -> Gard:
	var d = JSON.parse_string(FileAccess.get_file_as_string(LAGRING))
	if typeof(d) != TYPE_DICTIONARY:
		return Gard.ny()
	return Gard.fra_dict(d)


## Starter gården på nytt fra tallene i okonomi/data/gard.json.
func ny_gard() -> void:
	gard = Gard.ny()
	_koble(gard)
	if FileAccess.file_exists(LAGRING):
		DirAccess.remove_absolute(LAGRING)
	endret.emit()
