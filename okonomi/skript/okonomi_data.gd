## Leser tallene i okonomi/data/*.json. Alle priser og satser ligger der,
## slik at de kan oppdateres uten å røre koden.
class_name OkonomiData
extends RefCounted

const MAPPE := "res://okonomi/data/"

var vekster: Dictionary
var operasjoner: Dictionary
var maskiner: Dictionary
var bygg: Dictionary
var tilskudd: Dictionary
var priser: Dictionary
var gard: Dictionary


static func last() -> OkonomiData:
	var d := OkonomiData.new()
	d.vekster = _les("vekster.json")
	d.operasjoner = _les("operasjoner.json")
	d.maskiner = _les("maskiner.json")
	d.bygg = _les("bygg.json")
	d.tilskudd = _les("tilskudd.json")
	d.priser = _les("priser.json")
	d.gard = _les("gard.json")
	return d


static func _les(fil: String) -> Dictionary:
	var tekst := FileAccess.get_file_as_string(MAPPE + fil)
	var data = JSON.parse_string(tekst)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Klarte ikke å lese " + MAPPE + fil)
		return {}
	data.erase("_om")
	return data


## Bare de oppføringene som er ekte data (ikke kommentarer som starter med _).
static func oppforinger(d: Dictionary) -> Array:
	return d.keys().filter(func(k): return not str(k).begins_with("_"))
