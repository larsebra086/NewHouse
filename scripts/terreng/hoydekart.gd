## Høydekart for Nyhus fra Kartverkets høydemodell (DTM, 1 m).
## Spillverdenen har origo i adressepunktet: X mot øst, -Z mot nord og Y i meter over grunnhøyden.
class_name Hoydekart
extends RefCounted

var punkter_per_side: int
var avstand: float
var grunnhoyde_moh: float
var hoyder: PackedFloat32Array
var halv: float # avstand fra senter til kanten i meter


static func last(sti_uten_endelse: String) -> Hoydekart:
	var kart := Hoydekart.new()
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sti_uten_endelse + ".json"))
	kart.punkter_per_side = int(meta.punkter_per_side)
	kart.avstand = float(meta.avstand_m)
	kart.grunnhoyde_moh = float(meta.grunnhoyde_moh)
	var komprimert := FileAccess.get_file_as_bytes(sti_uten_endelse + ".hoyde")
	var ukomprimert := komprimert.decompress(int(meta.byte_ukomprimert), FileAccess.COMPRESSION_ZSTD)
	kart.hoyder = ukomprimert.to_float32_array()
	assert(kart.hoyder.size() == kart.punkter_per_side * kart.punkter_per_side, "Høydekartet har feil størrelse")
	kart.halv = (kart.punkter_per_side - 1) * kart.avstand * 0.5
	return kart


## Høyde i et rutepunkt. Kolonne går mot øst, rad mot sør.
func punkt(kolonne: int, rad: int) -> float:
	kolonne = clampi(kolonne, 0, punkter_per_side - 1)
	rad = clampi(rad, 0, punkter_per_side - 1)
	return hoyder[rad * punkter_per_side + kolonne]


## Høyde i spillverdenen på posisjon (x, z), interpolert mellom de fire nærmeste punktene.
func hoyde(x: float, z: float) -> float:
	var fx := (x + halv) / avstand
	var fz := (z + halv) / avstand
	var k := floori(fx)
	var r := floori(fz)
	var tx := fx - k
	var tz := fz - r
	var a := lerpf(punkt(k, r), punkt(k + 1, r), tx)
	var b := lerpf(punkt(k, r + 1), punkt(k + 1, r + 1), tx)
	return lerpf(a, b, tz)


## Meter over havet for en posisjon i spillverdenen.
func moh(x: float, z: float) -> float:
	return hoyde(x, z) + grunnhoyde_moh


func er_innenfor(x: float, z: float) -> bool:
	return absf(x) <= halv and absf(z) <= halv


func som_bilde() -> Image:
	return Image.create_from_data(punkter_per_side, punkter_per_side, false, Image.FORMAT_RF, hoyder.to_byte_array())
