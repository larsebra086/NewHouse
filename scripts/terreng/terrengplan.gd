## En plan for endringer i terrenget rundt tunet: høydeendringer og nytt underlag oppå dagens terreng.
## Dagens terreng blir aldri endret. Planen ligger i et eget rutenett med 1 m oppløsning, kan angres
## strøk for strøk og lagres i en fil.
class_name TerrengPlan
extends RefCounted

## Underlag som kan males. Verdien er arealtypen terrengskyggeren tegner.
enum Underlag { KART = -1, AKER = 0, ASFALT = 8, PLEN = 10, GRUS = 11 }
const UNDERLAGSNAVN := {Underlag.KART: "som i kartet", Underlag.AKER: "åker", Underlag.ASFALT: "asfalt", Underlag.PLEN: "plen", Underlag.GRUS: "grus"}

const STORRELSE := 512 # meter per side
const MIN := Vector2(-256, -256) # sørvestre hjørne er (-256, 256), nordvestre (-256, -256)
const MAKS_ANGRE := 30

var hoyde := PackedFloat32Array() # endring i meter per rutepunkt
var underlag := PackedByteArray() # 0 = som i kartet, ellers arealtype + 1
var hoydetekstur: ImageTexture
var underlagstekstur: ImageTexture
var _angre: Array = []


func _init() -> void:
	hoyde.resize(STORRELSE * STORRELSE)
	underlag.resize(STORRELSE * STORRELSE)
	hoydetekstur = ImageTexture.create_from_image(_hoydebilde())
	underlagstekstur = ImageTexture.create_from_image(_underlagsbilde())


func _hoydebilde() -> Image:
	return Image.create_from_data(STORRELSE, STORRELSE, false, Image.FORMAT_RF, hoyde.to_byte_array())


func _underlagsbilde() -> Image:
	return Image.create_from_data(STORRELSE, STORRELSE, false, Image.FORMAT_R8, underlag)


## Sender endringene til skjermkortet.
func oppdater_teksturer() -> void:
	hoydetekstur.update(_hoydebilde())
	underlagstekstur.update(_underlagsbilde())


func er_tom() -> bool:
	for v in underlag:
		if v != 0:
			return false
	for h in hoyde:
		if h != 0.0:
			return false
	return true


func _indeks(i: int, j: int) -> int:
	return j * STORRELSE + i


func _punkt(i: int, j: int) -> float:
	if i < 0 or j < 0 or i >= STORRELSE or j >= STORRELSE:
		return 0.0
	return hoyde[_indeks(i, j)]


## Høydeendringen på posisjon (x, z), interpolert som terrenget.
func endring(x: float, z: float) -> float:
	var fx := x - MIN.x
	var fz := z - MIN.y
	if fx < -1.0 or fz < -1.0 or fx > STORRELSE or fz > STORRELSE:
		return 0.0
	var i := floori(fx)
	var j := floori(fz)
	var tx := fx - i
	var tz := fz - j
	return lerpf(lerpf(_punkt(i, j), _punkt(i + 1, j), tx), lerpf(_punkt(i, j + 1), _punkt(i + 1, j + 1), tx), tz)


## Malt underlag på posisjon (x, z), eller Underlag.KART der planen ikke har malt noe.
func underlag_pa(x: float, z: float) -> int:
	var i := roundi(x - MIN.x)
	var j := roundi(z - MIN.y)
	if i < 0 or j < 0 or i >= STORRELSE or j >= STORRELSE:
		return Underlag.KART
	return underlag[_indeks(i, j)] - 1


## Tar vare på planen slik den er før et nytt strøk, så strøket kan angres.
func start_strok() -> void:
	_angre.append([hoyde.duplicate(), underlag.duplicate()])
	if _angre.size() > MAKS_ANGRE:
		_angre.pop_front()


func kan_angre() -> bool:
	return not _angre.is_empty()


func angre() -> void:
	if _angre.is_empty():
		return
	var forrige: Array = _angre.pop_back()
	hoyde = forrige[0]
	underlag = forrige[1]
	oppdater_teksturer()


func nullstill() -> void:
	start_strok()
	hoyde.fill(0.0)
	underlag.fill(0)
	oppdater_teksturer()


## Går gjennom rutepunktene under en rund pensel. Funksjonen får indeks, avstand og vekt (1 i midten, 0 i kanten).
func _under_pensel(senter: Vector2, radius: float, gjor: Callable) -> void:
	var i0 := maxi(0, floori(senter.x - radius - MIN.x))
	var i1 := mini(STORRELSE - 1, ceili(senter.x + radius - MIN.x))
	var j0 := maxi(0, floori(senter.y - radius - MIN.y))
	var j1 := mini(STORRELSE - 1, ceili(senter.y + radius - MIN.y))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := Vector2(i + MIN.x, j + MIN.y)
			var d := p.distance_to(senter)
			if d <= radius:
				gjor.call(_indeks(i, j), 0.5 + 0.5 * cos(PI * d / radius))


## Hever (positiv meter) eller senker (negativ) terrenget, mest i midten av penselen.
func heve(senter: Vector2, radius: float, meter: float) -> void:
	_under_pensel(senter, radius, func(k: int, vekt: float) -> void: hoyde[k] += meter * vekt)


## Trekker terrenget mot en bestemt høyde (grunnhøyde i spillverdenen). andel 1 gir helt flatt i midten.
func jevne(senter: Vector2, radius: float, mal_hoyde: float, andel: float, grunn: Callable) -> void:
	_under_pensel(senter, radius, func(k: int, vekt: float) -> void:
		var x := k % STORRELSE + MIN.x
		var z := k / STORRELSE + MIN.y
		var naa: float = grunn.call(x, z) + hoyde[k]
		hoyde[k] += (mal_hoyde - naa) * clampf(andel * vekt * 1.6, 0.0, 1.0))


## Glatter ut ujevnheter ved å trekke hvert punkt mot snittet av naboene.
func glatte(senter: Vector2, radius: float, andel: float, grunn: Callable) -> void:
	var for_endring := hoyde.duplicate()
	_under_pensel(senter, radius, func(k: int, vekt: float) -> void:
		var i := k % STORRELSE
		var j := k / STORRELSE
		if i == 0 or j == 0 or i == STORRELSE - 1 or j == STORRELSE - 1:
			return
		var x := i + MIN.x
		var z := j + MIN.y
		var sum := 0.0
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			sum += grunn.call(x + n.x, z + n.y) + for_endring[_indeks(i + n.x, j + n.y)]
		var naa: float = grunn.call(x, z) + for_endring[k]
		hoyde[k] += (sum / 4.0 - naa) * clampf(andel * vekt, 0.0, 1.0))


## Maler underlag med en pensel. Underlag.KART tar bort det som er malt.
func male(senter: Vector2, radius: float, type: int) -> void:
	_under_pensel(senter, radius, func(k: int, _vekt: float) -> void: underlag[k] = type + 1)


## Lagrer planen komprimert. Gir true når det gikk.
func lagre(sti: String) -> bool:
	var fil := FileAccess.open_compressed(sti, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if fil == null:
		return false
	fil.store_32(STORRELSE)
	fil.store_buffer(hoyde.to_byte_array())
	fil.store_buffer(underlag)
	fil.close()
	return true


## Leser en lagret plan. Gir false hvis fila mangler eller har feil størrelse.
func last(sti: String) -> bool:
	if not FileAccess.file_exists(sti):
		return false
	var fil := FileAccess.open_compressed(sti, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if fil == null or fil.get_32() != STORRELSE:
		return false
	hoyde = fil.get_buffer(STORRELSE * STORRELSE * 4).to_float32_array()
	underlag = fil.get_buffer(STORRELSE * STORRELSE)
	fil.close()
	if hoyde.size() != STORRELSE * STORRELSE or underlag.size() != STORRELSE * STORRELSE:
		hoyde.resize(STORRELSE * STORRELSE)
		underlag.resize(STORRELSE * STORRELSE)
		return false
	oppdater_teksturer()
	return true
