## Arealtyper fra NIBIOs arealressurskart AR5, ett tall per kvadratmeter i samme rutenett som høydekartet.
class_name Arealkart
extends RefCounted

enum Type { FULLDYRKA, OVERFLATEDYRKA, INNMARKSBEITE, SKOG, MYR, APEN_FASTMARK, FERSKVANN, BEBYGD, SAMFERDSEL, HAV }

var punkter_per_side: int
var klasser: PackedByteArray
var navn: Array


static func last(sti_uten_endelse: String) -> Arealkart:
	var kart := Arealkart.new()
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sti_uten_endelse + ".json"))
	kart.punkter_per_side = int(meta.punkter_per_side)
	kart.navn = meta.klasser
	var komprimert := FileAccess.get_file_as_bytes(sti_uten_endelse + ".klasse")
	kart.klasser = komprimert.decompress(int(meta.byte_ukomprimert), FileAccess.COMPRESSION_ZSTD)
	return kart


## Arealtypen på posisjon (x, z) i spillverdenen.
func type_pa(x: float, z: float) -> int:
	var halv := (punkter_per_side - 1) * 0.5
	var k := clampi(roundi(x + halv), 0, punkter_per_side - 1)
	var r := clampi(roundi(z + halv), 0, punkter_per_side - 1)
	return klasser[r * punkter_per_side + k]


func navn_pa(x: float, z: float) -> String:
	return navn[type_pa(x, z)]


func som_bilde() -> Image:
	return Image.create_from_data(punkter_per_side, punkter_per_side, false, Image.FORMAT_R8, klasser)
