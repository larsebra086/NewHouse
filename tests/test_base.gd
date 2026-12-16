## Felles grunnlag for testene. Hver testfil arver fra denne og har metoder som starter med test_.
extends RefCounted

var tre: SceneTree
var feil: Array[String] = []


func sjekk(betingelse: bool, melding: String) -> void:
	if not betingelse:
		feil.append(melding)


func sjekk_naer(faktisk: float, forventet: float, toleranse: float, melding: String) -> void:
	sjekk(absf(faktisk - forventet) <= toleranse, "%s (fikk %.3f, ventet %.3f ± %.3f)" % [melding, faktisk, forventet, toleranse])


## Venter et antall fysikksteg (60 per sekund).
func vent_fysikk(steg: int) -> void:
	for i in steg:
		await tre.physics_frame
