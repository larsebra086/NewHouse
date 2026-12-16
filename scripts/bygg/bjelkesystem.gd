## Liten elementmetode-løser for bjelker som ligger oppå hverandre.
##
## Bjelkene deler samme rutenett langs x. De kan stå på støtter mot bakken (fundament)
## eller på koblinger mellom to bjelker (en stender mellom svill og rem). Støtter og koblinger
## tar bare trykk: blir kraften strekk, løfter bjelken seg og kontakten slippes. Slik får
## et fundament som står for lavt ingen last, og naboene må bære mer.
##
## Enheter: meter, newton, pascal. Laster regnes positivt nedover.
class_name Bjelkesystem
extends RefCounted

const SVAK_FJAER := 1.0 # N/m på hver node, så en løs bjelke gir stor forskyvning i stedet for å krasje
const FALL_GRENSE := 0.15 # m. Mer forskyvning enn dette betyr at bjelken ikke har noe å hvile på.

var x_start: float
var x_slutt: float
var steg: float

# Per bjelke: {ei, q, laster: Array[[x, P]]}
var _bjelker: Array[Dictionary] = []
# Per støtte: {bjelke, x, hoyde, k} for bakken, eller {over, under, x, k, d0} for kobling
var _stotter: Array[Dictionary] = []

var _xs: PackedFloat64Array = []
var _v: PackedFloat64Array = []
var _aktiv: Array[bool] = []
var _kraft: PackedFloat64Array = []
var _momenter: Array[PackedFloat64Array] = []


func _init(start: float, slutt: float, maskevidde := 0.1) -> void:
	x_start = start
	x_slutt = slutt
	steg = maskevidde


## Legger til en bjelke med bøyestivhet EI (N·m²) og jevn last q (N/m, nedover). Gir bjelkens nummer.
func legg_til_bjelke(ei: float, q: float) -> int:
	_bjelker.append({"ei": ei, "q": q, "laster": []})
	return _bjelker.size() - 1


func punktlast(bjelke: int, x: float, p: float) -> void:
	_bjelker[bjelke].laster.append([x, p])


## Støtte mot bakken. Bjelken hviler på den når den står i høyde «hoyde» (m, relativt til planlagt høyde).
func stotte(bjelke: int, x: float, hoyde: float, k: float) -> int:
	_stotter.append({"bjelke": bjelke, "over": bjelke, "under": -1, "x": x, "hoyde": hoyde, "k": k, "d0": 0.0})
	return _stotter.size() - 1


## Kobling mellom to bjelker, for eksempel en stender. d0 er hvor mye lengre (+) eller kortere (−)
## enn planlagt stenderen er.
func kobling(over: int, under: int, x: float, k: float, d0 := 0.0) -> int:
	_stotter.append({"bjelke": over, "over": over, "under": under, "x": x, "hoyde": 0.0, "k": k, "d0": d0})
	return _stotter.size() - 1


## Løser systemet. Gir false hvis likningene ikke kunne løses.
func los() -> bool:
	_lag_noder()
	_aktiv.clear()
	for s in _stotter:
		_aktiv.append(true)
	var ok := false
	for runde in 4 * _stotter.size() + 2:
		ok = _los_lineart()
		if not ok:
			return false
		_regn_krefter()
		# Slipp den støtten som drar mest, eller ta inn igjen en som presses gjennom.
		var verst := -1
		var verst_kraft := -1e-6
		for i in _stotter.size():
			if _aktiv[i] and _kraft[i] < verst_kraft:
				verst_kraft = _kraft[i]
				verst = i
		if verst >= 0:
			_aktiv[verst] = false
			continue
		var gjeninn := -1
		for i in _stotter.size():
			if not _aktiv[i] and _innpressing(i) > 1e-6:
				gjeninn = i
				break
		if gjeninn >= 0:
			_aktiv[gjeninn] = true
			continue
		break
	_regn_momenter()
	return ok


# ---- resultater ----

func forskyvning(bjelke: int, x: float) -> float:
	var i := _node(x)
	return _v[_dof(i, bjelke)]


## Trykkraften i en støtte eller kobling, N. Null når den har sluppet.
func kraft(stotte_nr: int) -> float:
	return _kraft[stotte_nr] if _aktiv[stotte_nr] else 0.0


func er_aktiv(stotte_nr: int) -> bool:
	return _aktiv[stotte_nr]


## Hvor stor glipe det er i en støtte som har sluppet, m.
func glipe(stotte_nr: int) -> float:
	return maxf(0.0, -_innpressing(stotte_nr))


func noder() -> PackedFloat64Array:
	return _xs


func momenter(bjelke: int) -> PackedFloat64Array:
	return _momenter[bjelke]


func forskyvninger(bjelke: int) -> PackedFloat64Array:
	var ut := PackedFloat64Array()
	for i in _xs.size():
		ut.append(_v[_dof(i, bjelke)])
	return ut


## Største bøyemoment i absoluttverdi, N·m.
func maks_moment(bjelke: int) -> float:
	var m := 0.0
	for verdi in _momenter[bjelke]:
		m = maxf(m, absf(verdi))
	return m


## Har bjelken ingenting å hvile på?
func har_falt(bjelke: int) -> bool:
	for v in forskyvninger(bjelke):
		if absf(v) > FALL_GRENSE:
			return true
	return false


## Største nedbøyning målt fra rett linje mellom de to ytterste aktive støttene, m.
func nedboyning(bjelke: int) -> float:
	var xs_st: Array[float] = []
	var hs: Array[float] = []
	for i in _stotter.size():
		var s := _stotter[i]
		if not _aktiv[i]:
			continue
		if s.over == bjelke or s.under == bjelke:
			xs_st.append(s.x)
	if xs_st.size() < 2:
		return 0.0
	var a: float = xs_st.min()
	var b: float = xs_st.max()
	if b - a < 1e-6:
		return 0.0
	var va := forskyvning(bjelke, a)
	var vb := forskyvning(bjelke, b)
	var maks := 0.0
	for i in _xs.size():
		var t := (_xs[i] - a) / (b - a)
		var linje := lerpf(va, vb, t)
		maks = maxf(maks, absf(_v[_dof(i, bjelke)] - linje))
	return maks


# ---- internt ----

func _dofs_per_node() -> int:
	return 2 * _bjelker.size()


func _dof(node: int, bjelke: int) -> int:
	return node * _dofs_per_node() + 2 * bjelke


func _node(x: float) -> int:
	var i := _xs.bsearch(x)
	if i < _xs.size() and absf(_xs[i] - x) < 1e-6:
		return i
	if i > 0 and absf(_xs[i - 1] - x) < 1e-6:
		return i - 1
	push_error("Fant ingen node ved x = %f" % x)
	return clampi(i, 0, _xs.size() - 1)


func _lag_noder() -> void:
	var alle: Array[float] = []
	var antall := maxi(1, ceili((x_slutt - x_start) / steg - 1e-9))
	for i in antall + 1:
		alle.append(lerpf(x_start, x_slutt, float(i) / antall))
	for b in _bjelker:
		for l in b.laster:
			alle.append(clampf(l[0], x_start, x_slutt))
	for s in _stotter:
		alle.append(clampf(s.x, x_start, x_slutt))
	alle.sort()
	_xs = PackedFloat64Array()
	for x in alle:
		if _xs.is_empty() or x - _xs[_xs.size() - 1] > 1e-6:
			_xs.append(x)


func _los_lineart() -> bool:
	var n := _xs.size() * _dofs_per_node()
	var hb := _dofs_per_node() + 1
	var a := PackedFloat64Array()
	a.resize(n * n)
	var f := PackedFloat64Array()
	f.resize(n)

	for b in _bjelker.size():
		var bj := _bjelker[b]
		var ei: float = bj.ei
		var q: float = bj.q
		for e in _xs.size() - 1:
			var le := _xs[e + 1] - _xs[e]
			var d := [_dof(e, b), _dof(e, b) + 1, _dof(e + 1, b), _dof(e + 1, b) + 1]
			var c := ei / (le * le * le)
			var ke := [
				[12.0, 6 * le, -12.0, 6 * le],
				[6 * le, 4 * le * le, -6 * le, 2 * le * le],
				[-12.0, -6 * le, 12.0, -6 * le],
				[6 * le, 2 * le * le, -6 * le, 4 * le * le],
			]
			for r in 4:
				for s in 4:
					a[d[r] * n + d[s]] += c * ke[r][s]
			f[d[0]] -= q * le / 2.0
			f[d[1]] -= q * le * le / 12.0
			f[d[2]] -= q * le / 2.0
			f[d[3]] += q * le * le / 12.0
		for l in bj.laster:
			f[_dof(_node(l[0]), b)] -= l[1]
		for i in _xs.size():
			var dv := _dof(i, b)
			a[dv * n + dv] += SVAK_FJAER

	for i in _stotter.size():
		if not _aktiv[i]:
			continue
		var s := _stotter[i]
		var node := _node(s.x)
		var u := _dof(node, s.over)
		var k: float = s.k
		if s.under < 0:
			a[u * n + u] += k
			f[u] += k * s.hoyde
		else:
			var l := _dof(node, s.under)
			a[u * n + u] += k
			a[l * n + l] += k
			a[u * n + l] -= k
			a[l * n + u] -= k
			f[u] += k * s.d0
			f[l] -= k * s.d0

	# Gauss-eliminasjon innenfor båndet. Matrisen er symmetrisk og positivt definitt.
	for k in n:
		var piv := a[k * n + k]
		if absf(piv) < 1e-12:
			return false
		var slutt := mini(n - 1, k + hb)
		for i in range(k + 1, slutt + 1):
			var fak := a[i * n + k] / piv
			if fak == 0.0:
				continue
			for j in range(k, slutt + 1):
				a[i * n + j] -= fak * a[k * n + j]
			f[i] -= fak * f[k]
	_v = PackedFloat64Array()
	_v.resize(n)
	for k in range(n - 1, -1, -1):
		var sum := f[k]
		for j in range(k + 1, mini(n - 1, k + hb) + 1):
			sum -= a[k * n + j] * _v[j]
		_v[k] = sum / a[k * n + k]
	return true


func _innpressing(i: int) -> float:
	var s := _stotter[i]
	var node := _node(s.x)
	var vu := _v[_dof(node, s.over)]
	if s.under < 0:
		return s.hoyde - vu
	var vl := _v[_dof(node, s.under)]
	return s.d0 - (vu - vl)


func _regn_krefter() -> void:
	_kraft = PackedFloat64Array()
	_kraft.resize(_stotter.size())
	for i in _stotter.size():
		_kraft[i] = _stotter[i].k * _innpressing(i) if _aktiv[i] else 0.0


func _regn_momenter() -> void:
	_momenter.clear()
	for b in _bjelker.size():
		var krefter := PackedFloat64Array()
		krefter.resize(_xs.size())
		for l in _bjelker[b].laster:
			krefter[_node(l[0])] -= l[1]
		for i in _stotter.size():
			if not _aktiv[i]:
				continue
			var s := _stotter[i]
			if s.over == b:
				krefter[_node(s.x)] += _kraft[i]
			elif s.under == b:
				krefter[_node(s.x)] -= _kraft[i]
		var q: float = _bjelker[b].q
		var m := PackedFloat64Array()
		m.resize(_xs.size())
		for i in _xs.size():
			var x := _xs[i]
			var sum := -q * pow(x - x_start, 2) / 2.0
			for j in i + 1:
				sum += krefter[j] * (x - _xs[j])
			m[i] = sum
		_momenter.append(m)
