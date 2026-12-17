## Startscenen: plasserer spilleren på tunet og viser posisjon og høyde over havet.
extends Node3D

@onready var terreng: Terreng = $Terreng
@onready var spiller: CharacterBody3D = $Spiller
@onready var status: Label = $Status
@onready var malekubikk: Node3D = $Malekubikk

const START := Vector2(9, 1) # på tunet foran inngangen til hovedbygningen, meter øst og sør for adressepunktet


func _ready() -> void:
	plasser_pa_bakken(spiller, START, 0.2)
	spiller.rotation_degrees.y = Vaaningshus.VRIDNING # ser vestover mot inngangen
	plasser_pa_bakken(malekubikk, START + Vector2(4, 5), 0.5)


func plasser_pa_bakken(node: Node3D, xz: Vector2, over: float) -> void:
	node.position = Vector3(xz.x, terreng.hoyde(xz.x, xz.y) + over, xz.y)


func _process(_delta: float) -> void:
	var p := spiller.global_position
	var ost_vest := "%.0f m %s" % [absf(p.x), "øst" if p.x >= 0 else "vest"]
	var nord_sor := "%.0f m %s" % [absf(p.z), "sør" if p.z >= 0 else "nord"]
	status.text = "%s · %s for adressepunktet · %.1f moh · %s" % [ost_vest, nord_sor, p.y + terreng.kart.grunnhoyde_moh, terreng.areal.navn_pa(p.x, p.z)]
