## Leser utviklingsalternativene fra data/alternativer.json og bygger dem skjult.
## Hvert alternativ kan slås av og på. Når et alternativ er på, vises nye bygg og bygg som skal rives skjules.
class_name Alternativer
extends Node3D

signal endret

@export var datasti := "res://data/alternativer.json"

var alternativer: Array = [] # ordbøker fra fila, med "noder" og "aktiv" lagt til
var sammenlign_med_i_dag := false:
	set(v):
		sammenlign_med_i_dag = v
		_vis()


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(datasti))
	for a in data.alternativer:
		a["aktiv"] = false
		a["noder"] = []
		for t in a.tiltak:
			if t.type == "nytt_bygg":
				var bygg := Nybygg.new()
				bygg.terreng_sti = ^"../../Terreng"
				bygg.sett_opp(t)
				add_child(bygg)
				_merkelapp(bygg, t, a)
				a.noder.append(bygg)
		alternativer.append(a)
	_vis()


func _merkelapp(bygg: Nybygg, t: Dictionary, a: Dictionary) -> void:
	var l := Label3D.new()
	l.text = ("EKSEMPEL\n" if a.get("eksempel", false) else "") + "%s\n%.0f × %.0f m · %.0f m²" % [t.navn, bygg.lengde, bygg.bredde, bygg.bebygd_areal()]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 48
	l.pixel_size = 0.012
	l.outline_size = 12
	l.modulate = Color(1.0, 0.85, 0.35) if a.get("eksempel", false) else Color.WHITE
	l.position = Vector3(0, bygg.mone + 2.5, 0)
	l.no_depth_test = true
	bygg.add_child(l)


func sett_aktiv(indeks: int, aktiv: bool) -> void:
	alternativer[indeks].aktiv = aktiv
	_vis()


## Bygg som skal rives i de aktive alternativene.
func revne_bygg() -> Array:
	var navn := []
	if sammenlign_med_i_dag:
		return navn
	for a in alternativer:
		if a.aktiv:
			for t in a.tiltak:
				if t.type == "riv":
					navn.append(t.bygg)
	return navn


func _vis() -> void:
	if not is_inside_tree():
		return
	for a in alternativer:
		var synlig: bool = a.aktiv and not sammenlign_med_i_dag
		for n in a.noder:
			n.visible = synlig
			n.process_mode = Node.PROCESS_MODE_INHERIT if synlig else Node.PROCESS_MODE_DISABLED
	var revne := revne_bygg()
	for navn in ["Vaaningshus", "Kaarbolig", "Laave", "Redskapshus", "Uthus"]:
		var bygg := get_parent().get_node_or_null(navn)
		if bygg:
			var vis := not revne.has(navn)
			bygg.visible = vis
			bygg.process_mode = Node.PROCESS_MODE_INHERIT if vis else Node.PROCESS_MODE_DISABLED
	endret.emit()


## Sum bebygd areal for nye bygg i aktive alternativer.
func nytt_bebygd_areal() -> float:
	var sum := 0.0
	for a in alternativer:
		if a.aktiv and not sammenlign_med_i_dag:
			for n in a.noder:
				sum += n.bebygd_areal()
	return sum
