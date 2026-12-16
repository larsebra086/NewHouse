## Ett hjul: hvor det sitter, hvor stort det er, og hva det gjør akkurat nå.
class_name Hjul
extends RefCounted

# Oppsett
var navn := ""
var feste := Vector3.ZERO ## Navets plass i hvile, lokalt i kjøretøyet
var radius := 0.6
var bredde := 0.4
var styrt := false
var drevet := true
var vandring_opp := 0.15 ## Hvor langt hjulet kan presses opp fra hvile (m)
var vandring_ned := 0.1 ## Hvor langt hjulet kan henge ned fra hvile (m)
var stivhet := 100000.0 ## N/m, settes ut fra vekten på hjulet
var demping := 10000.0 ## Ns/m

# Tilstand
var kontakt := false
var kompresjon := 0.0
var last := 0.0 ## Kraft fra bakken (N)
var underlag := Underlag.STANDARD
var styrevinkel := 0.0 ## grader, positiv er til venstre
var spinner := false ## drivkraften er større enn grepet
var sklir := false ## hjulet glir sidelengs
var rotasjon := 0.0
var kontaktpunkt := Vector3.ZERO
var treff: Dictionary = {}
var node: Node3D ## Det synlige hjulet


func _init(p_navn: String, p_feste: Vector3, p_radius: float, p_bredde: float, p_styrt: bool, p_drevet: bool) -> void:
	navn = p_navn
	feste = p_feste
	radius = p_radius
	bredde = p_bredde
	styrt = p_styrt
	drevet = p_drevet


## Lengden strålen sjekker nedover fra toppen av fjæringen.
func straalelengde() -> float:
	return vandring_opp + vandring_ned + radius
