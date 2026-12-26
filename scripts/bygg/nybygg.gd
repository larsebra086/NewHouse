## Et nytt bygg i et utviklingsalternativ, beskrevet med mål i data/alternativer.json.
## Bygges med samme metode som dagens bygg, men fjerner ikke noe fra kartdataene.
class_name Nybygg
extends Gardsbygg

var beskrivelse := {}


## Leser mål og detaljer fra en beskrivelse i alternativfilen.
func sett_opp(b: Dictionary) -> void:
	beskrivelse = b
	name = String(b.get("navn", "Nybygg")).validate_node_name()
	senter = Vector2(b.senter[0], b.senter[1])
	vridning = float(b.get("vridning", 0.0))
	lengde = float(b.lengde)
	bredde = float(b.bredde)
	gesims = float(b.get("gesims", 4.0))
	mone = float(b.get("mone", gesims + bredde * 0.25))
	gulv_over_terreng = float(b.get("gulv_over_terreng", 0.15))
	gulv_fra_laveste = bool(b.get("gulv_fra_laveste", false))
	fjern_kartdata = false
	if b.get("farge", "rod") == "rod":
		_sett_rodt()


func _detaljer() -> void:
	for p in beskrivelse.get("porter", []):
		_port(p.side, float(p.u), 0.0, float(p.b), float(p.h), _hvit if beskrivelse.get("farge", "rod") == "rod" else _panel)
	for v in beskrivelse.get("vinduer", []):
		_vindu(v.side, float(v.u), float(v.get("y", 1.0)), float(v.get("b", 1.0)), float(v.get("h", 1.2)))
	for d in beskrivelse.get("dorer", []):
		_port(d.side, float(d.u), 0.0, 0.9, 2.1, _hvit)


## Bebygd areal (fotavtrykk) i kvadratmeter.
func bebygd_areal() -> float:
	return lengde * bredde
