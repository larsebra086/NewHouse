## Gårdens regnskap: hver postering har år, måned, konto, beløp og tekst.
## Positivt beløp er inntekt, negativt er kostnad. Kontoene er gruppert som i
## NIBIOs driftsgranskinger, slik at resultatet kan sammenlignes med ekte gårder.
class_name Regnskap
extends RefCounted

const GRUPPER := ["Inntekter", "Tilskudd", "Variable kostnader", "Faste kostnader", "Avskrivninger", "Renter"]

## konto -> [gruppe, visningsnavn]
const KONTOER := {
	"salg_korn": ["Inntekter", "Salg av korn"],
	"annen_inntekt": ["Inntekter", "Andre inntekter"],
	"tilskudd_areal": ["Tilskudd", "Areal- og kulturlandskapstilskudd"],
	"tilskudd_rmp": ["Tilskudd", "Regionalt miljøprogram"],
	"avlingsskade": ["Tilskudd", "Erstatning for avlingssvikt"],
	"saakorn": ["Variable kostnader", "Såkorn"],
	"gjodsel": ["Variable kostnader", "Handelsgjødsel"],
	"kalk": ["Variable kostnader", "Kalk"],
	"plantevern": ["Variable kostnader", "Plantevernmidler"],
	"torking": ["Variable kostnader", "Tørking av korn"],
	"materialer": ["Variable kostnader", "Byggematerialer og rekvisita"],
	"leiekjoring": ["Faste kostnader", "Leiekjøring"],
	"diesel": ["Faste kostnader", "Drivstoff"],
	"vedlikehold_maskiner": ["Faste kostnader", "Vedlikehold maskiner"],
	"vedlikehold_bygg": ["Faste kostnader", "Vedlikehold bygninger"],
	"vedlikehold_jord": ["Faste kostnader", "Vedlikehold jord og grøfter"],
	"jordleie": ["Faste kostnader", "Jordleie"],
	"leid_arbeid": ["Faste kostnader", "Leid arbeid"],
	"forsikring": ["Faste kostnader", "Forsikring"],
	"strom_admin": ["Faste kostnader", "Strøm, regnskap og administrasjon"],
	"avskrivning": ["Avskrivninger", "Avskrivninger"],
	"renter": ["Renter", "Gjeldsrenter"],
	"renteinntekt": ["Renter", "Renteinntekter"],
	"gevinst_salg": ["Inntekter", "Gevinst/tap ved salg av maskiner"],
}

## Kontoer som flytter penger uten å påvirke resultatet (balanseposter).
const BALANSEKONTOER := ["investering", "lan_opptak", "avdrag", "salg_anleggsmiddel", "investeringstilskudd"]

var posteringer: Array[Dictionary] = []


func bokfor(aar: int, maaned: int, konto: String, belop: float, tekst: String) -> void:
	assert(KONTOER.has(konto) or konto in BALANSEKONTOER, "Ukjent konto: " + konto)
	posteringer.append({"aar": aar, "maaned": maaned, "konto": konto, "belop": belop, "tekst": tekst})


func aar_med_posteringer() -> Array[int]:
	var aar: Array[int] = []
	for p in posteringer:
		if not int(p.aar) in aar:
			aar.append(int(p.aar))
	aar.sort()
	return aar


func sum_konto(aar: int, konto: String) -> float:
	var s := 0.0
	for p in posteringer:
		if int(p.aar) == aar and p.konto == konto:
			s += float(p.belop)
	return s


## Resultatregnskap for ett år.
## Gir {"grupper": {gruppe: {konto: belop}}, "sum": {gruppe: belop},
##      "driftsoverskudd": x, "aarsresultat": y}
func resultat(aar: int) -> Dictionary:
	var grupper := {}
	var summer := {}
	for g in GRUPPER:
		grupper[g] = {}
		summer[g] = 0.0
	for p in posteringer:
		if int(p.aar) != aar or not KONTOER.has(p.konto):
			continue
		var g: String = KONTOER[p.konto][0]
		grupper[g][p.konto] = grupper[g].get(p.konto, 0.0) + float(p.belop)
		summer[g] += float(p.belop)
	var driftsoverskudd: float = summer["Inntekter"] + summer["Tilskudd"] + summer["Variable kostnader"] + summer["Faste kostnader"] + summer["Avskrivninger"]
	return {
		"grupper": grupper,
		"sum": summer,
		"driftsoverskudd": driftsoverskudd,
		"aarsresultat": driftsoverskudd + summer["Renter"],
	}


static func kontonavn(konto: String) -> String:
	return KONTOER[konto][1] if KONTOER.has(konto) else konto


func til_array() -> Array:
	return posteringer.duplicate(true)


func fra_array(a: Array) -> void:
	posteringer.clear()
	for p in a:
		posteringer.append(p)
