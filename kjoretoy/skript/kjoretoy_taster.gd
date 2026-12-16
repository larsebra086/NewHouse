## Tastene for kjøretøy. De legges inn når spillet starter, så project.godot slipper å endres.
class_name KjoretoyTaster
extends RefCounted

const TASTER := {
	"kj_gass": [KEY_W, KEY_UP],
	"kj_bak": [KEY_S, KEY_DOWN],
	"kj_venstre": [KEY_A, KEY_LEFT],
	"kj_hoyre": [KEY_D, KEY_RIGHT],
	"kj_brems": [KEY_SPACE],
	"kj_bruk": [KEY_E],
	"kj_kamera": [KEY_C],
	"kj_laster_opp": [KEY_R],
	"kj_laster_ned": [KEY_F],
	"kj_redskap_opp": [KEY_T],
	"kj_redskap_ned": [KEY_G],
}


static func registrer() -> void:
	for handling in TASTER:
		if InputMap.has_action(handling):
			continue
		InputMap.add_action(handling, 0.2)
		for tast in TASTER[handling]:
			var hendelse := InputEventKey.new()
			hendelse.physical_keycode = tast
			InputMap.action_add_event(handling, hendelse)
	if not InputMap.has_action("slipp_mus"):
		InputMap.add_action("slipp_mus")
		var esc := InputEventKey.new()
		esc.physical_keycode = KEY_ESCAPE
		InputMap.action_add_event("slipp_mus", esc)
