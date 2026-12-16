## Et lån med to terminer i året (juni og desember), slik landbrukslån ofte er.
## Annuitet: like store terminbeløp. Serie: like store avdrag, rentene synker.
class_name Lan
extends RefCounted

const TERMINER_PER_AAR := 2

var navn := "Lån"
var opprinnelig := 0.0
var restgjeld := 0.0
var rente := 0.06 ## nominell årsrente, 0.06 = 6 %
var type := "annuitet"
var terminer_igjen := 0


static func ny(p_navn: String, belop: float, p_rente: float, aar: int, p_type := "annuitet") -> Lan:
	var lan := Lan.new()
	lan.navn = p_navn
	lan.opprinnelig = belop
	lan.restgjeld = belop
	lan.rente = p_rente
	lan.type = p_type
	lan.terminer_igjen = aar * TERMINER_PER_AAR
	return lan


## Hva neste termin består av, uten å betale den.
func neste_termin() -> Dictionary:
	if terminer_igjen <= 0 or restgjeld <= 0.0:
		return {"renter": 0.0, "avdrag": 0.0, "sum": 0.0}
	var r := rente / TERMINER_PER_AAR
	var renter := restgjeld * r
	var avdrag: float
	if type == "serie":
		avdrag = restgjeld / terminer_igjen
	elif is_zero_approx(r):
		avdrag = restgjeld / terminer_igjen
	else:
		var terminbelop := restgjeld * r / (1.0 - pow(1.0 + r, -terminer_igjen))
		avdrag = terminbelop - renter
	avdrag = minf(avdrag, restgjeld)
	return {"renter": renter, "avdrag": avdrag, "sum": renter + avdrag}


## Betaler neste termin og returnerer hva den kostet.
func betal_termin() -> Dictionary:
	var t := neste_termin()
	restgjeld = maxf(0.0, restgjeld - t.avdrag)
	terminer_igjen = maxi(0, terminer_igjen - 1)
	return t


func aarlig_betaling() -> float:
	var kopi := Lan.fra_dict(til_dict())
	return kopi.betal_termin().sum + kopi.betal_termin().sum


func nedbetalt() -> bool:
	return restgjeld <= 0.5 or terminer_igjen <= 0


func til_dict() -> Dictionary:
	return {"navn": navn, "opprinnelig": opprinnelig, "restgjeld": restgjeld, "rente": rente, "type": type, "terminer_igjen": terminer_igjen}


static func fra_dict(d: Dictionary) -> Lan:
	var lan := Lan.new()
	lan.navn = d.get("navn", "Lån")
	lan.opprinnelig = float(d.get("opprinnelig", d.get("belop", 0.0)))
	lan.restgjeld = float(d.get("restgjeld", lan.opprinnelig))
	lan.rente = float(d.get("rente", 0.06))
	lan.type = d.get("type", "annuitet")
	lan.terminer_igjen = int(d.get("terminer_igjen", int(d.get("aar", 20)) * TERMINER_PER_AAR))
	return lan
