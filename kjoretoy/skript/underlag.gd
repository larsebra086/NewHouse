## Underlaget hjulene står på. En flate merkes med metadata "underlag" lik en av nøklene i TYPER,
## for eksempel set_meta("underlag", "grus"). Flater uten merke regnes som gress.
class_name Underlag
extends RefCounted

const STANDARD := "gress"

## grep: friksjonstall mellom traktordekk og underlag (største kraft = grep × hjullast).
## rullemotstand: andel av hjullasten som bremser hjulet når det ruller.
const TYPER := {
	"asfalt": {"navn": "Asfalt", "grep": 0.85, "rullemotstand": 0.015},
	"grus": {"navn": "Grus", "grep": 0.65, "rullemotstand": 0.03},
	"gress": {"navn": "Gress", "grep": 0.55, "rullemotstand": 0.05},
	"jord": {"navn": "Pløyd jord", "grep": 0.5, "rullemotstand": 0.12},
	"gjorme": {"navn": "Gjørme", "grep": 0.3, "rullemotstand": 0.18},
	"sno": {"navn": "Snø", "grep": 0.3, "rullemotstand": 0.04},
	"is": {"navn": "Is", "grep": 0.1, "rullemotstand": 0.01},
}


## Finner underlaget der hjulet treffer. Et terreng kan svare per posisjon: har kollideren
## metaen "terreng", spørres den noden med underlag_pa(x, z).
static func for_objekt(obj: Object, punkt := Vector3.ZERO) -> String:
	if obj != null and obj.has_meta("terreng"):
		var terreng: Object = obj.get_meta("terreng")
		if terreng != null and terreng.has_method("underlag_pa"):
			var navn := String(terreng.underlag_pa(punkt.x, punkt.z))
			if TYPER.has(navn):
				return navn
	if obj != null and obj.has_meta("underlag"):
		var navn := String(obj.get_meta("underlag"))
		if TYPER.has(navn):
			return navn
	return STANDARD


static func data(navn: String) -> Dictionary:
	return TYPER.get(navn, TYPER[STANDARD])
