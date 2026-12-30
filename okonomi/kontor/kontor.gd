## Gårdskontoret: her styrer du gården som bedrift. Planlegg jordene, regn på
## maskiner og bygg, ta opp lån, la tiden gå og se regnskapet.
## Kan også kjøres alene med F6 for å prøve økonomien uten resten av spillet.
extends Control

signal lukket

const GRONN := "#7fc97f"
const ROD := "#f08080"

var _dato: Label
var _bank: Label
var _plan: Label
var _faner: TabContainer
var _oversikt: RichTextLabel
var _jorder: GridContainer
var _jord_kalkyle: RichTextLabel
var _mine_maskiner: GridContainer
var _til_salgs: GridContainer
var _maskin_kalkyle: RichTextLabel
var _bygg_liste: GridContainer
var _bygg_kalkyle: RichTextLabel
var _lan_tabell: RichTextLabel
var _lan_belop: SpinBox
var _lan_aar: SpinBox
var _lan_type: OptionButton
var _lan_forslag: Label
var _regnskap_aar: OptionButton
var _regnskap: RichTextLabel
var _dagbok: RichTextLabel
var _beskjed: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font_size = 17
	_bygg_skjerm()
	Okonomi.endret.connect(oppdater)
	oppdater()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		lukket.emit()
		get_viewport().set_input_as_handled()


func g() -> Gard:
	return Okonomi.gard


# ---------------------------------------------------------------------------
# Oppbygging
# ---------------------------------------------------------------------------

func _bygg_skjerm() -> void:
	var bakgrunn := PanelContainer.new()
	bakgrunn.set_anchors_preset(Control.PRESET_FULL_RECT)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.11, 0.12, 0.1, 0.97)
	bakgrunn.add_theme_stylebox_override("panel", stil)
	add_child(bakgrunn)
	var marg := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		marg.add_theme_constant_override("margin_" + side, 24)
	bakgrunn.add_child(marg)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	marg.add_child(vbox)

	var topp := HBoxContainer.new()
	topp.add_theme_constant_override("separation", 14)
	vbox.add_child(topp)
	var tittel := Label.new()
	tittel.text = "Gårdskontoret"
	tittel.add_theme_font_size_override("font_size", 28)
	topp.add_child(tittel)
	_dato = Label.new()
	_dato.add_theme_font_size_override("font_size", 22)
	topp.add_child(_dato)
	_bank = Label.new()
	_bank.add_theme_font_size_override("font_size", 22)
	topp.add_child(_bank)
	var fyll := Control.new()
	fyll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topp.add_child(fyll)
	topp.add_child(_knapp("Neste måned ▶", func(): g().neste_maaned()))
	topp.add_child(_knapp("Spol til nyttår ▶▶", func(): g().spol_til_nyttaar()))
	topp.add_child(_knapp("Lagre", func(): Okonomi.lagre(); _vis_beskjed("Lagret.")))
	topp.add_child(_knapp("Start på nytt", func(): Okonomi.ny_gard(); _vis_beskjed("Ny gård fra startverdiene.")))
	topp.add_child(_knapp("Lukk (K)", func(): lukket.emit()))

	_plan = Label.new()
	_plan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plan.add_theme_color_override("font_color", Color("#e8d9a8"))
	vbox.add_child(_plan)
	_beskjed = Label.new()
	_beskjed.add_theme_color_override("font_color", Color(GRONN))
	vbox.add_child(_beskjed)

	_faner = TabContainer.new()
	_faner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_faner)

	_oversikt = _rik()
	_legg_fane("Oversikt", _oversikt)

	var jord := _to_kolonner()
	_legg_fane("Jordene", jord[0])
	_jorder = _rutenett(7)
	jord[1].add_child(_overskrift("Planen for jordene", "Velg vekst og når du pløyer. Vekstene låses når du kjøper inn i mars. Uten høstpløying får du miljøtilskudd, men må pløye i april."))
	jord[1].add_child(_jorder)
	_jord_kalkyle = _rik()
	jord[2].add_child(_jord_kalkyle)

	var mask := _to_kolonner()
	_legg_fane("Maskiner", mask[0])
	mask[1].add_child(_overskrift("Dine maskiner", "Har du ikke maskinen selv, leier du inn en leiekjører til jobben."))
	_mine_maskiner = _rutenett(4)
	mask[1].add_child(_mine_maskiner)
	mask[1].add_child(_overskrift("Til salgs", "Trykk «Regn på» for å se om det lønner seg å kjøpe framfor å leie inn."))
	_til_salgs = _rutenett(5)
	mask[1].add_child(_til_salgs)
	_maskin_kalkyle = _rik()
	mask[2].add_child(_maskin_kalkyle)

	var byg := _to_kolonner()
	_legg_fane("Bygg", byg[0])
	byg[1].add_child(_overskrift("Driftsbygninger", "Bygg som gir gården nye muligheter. Noen kan få investeringstilskudd fra Innovasjon Norge."))
	_bygg_liste = _rutenett(5)
	byg[1].add_child(_bygg_liste)
	_bygg_kalkyle = _rik()
	byg[2].add_child(_bygg_kalkyle)

	var lan := VBoxContainer.new()
	lan.add_theme_constant_override("separation", 10)
	_legg_fane("Lån", lan)
	_lan_tabell = _rik()
	_lan_tabell.custom_minimum_size.y = 220
	lan.add_child(_lan_tabell)
	lan.add_child(_overskrift("Ta opp nytt lån", "Renten følger styringsrenten pluss bankens påslag. Lånet betales i juni og desember."))
	var lan_rad := HBoxContainer.new()
	lan_rad.add_theme_constant_override("separation", 12)
	lan.add_child(lan_rad)
	_lan_belop = SpinBox.new()
	_lan_belop.min_value = 50000
	_lan_belop.max_value = 10000000
	_lan_belop.step = 50000
	_lan_belop.value = 500000
	_lan_belop.suffix = "kr"
	_lan_belop.custom_minimum_size.x = 200
	_lan_aar = SpinBox.new()
	_lan_aar.min_value = 1
	_lan_aar.max_value = 30
	_lan_aar.value = 10
	_lan_aar.suffix = "år"
	_lan_type = OptionButton.new()
	_lan_type.add_item("Annuitet (like terminbeløp)")
	_lan_type.add_item("Serie (like avdrag)")
	for k in [_lan_belop, _lan_aar]:
		k.value_changed.connect(func(_v): _oppdater_lanforslag())
	_lan_type.item_selected.connect(func(_i): _oppdater_lanforslag())
	lan_rad.add_child(_lan_belop)
	lan_rad.add_child(_lan_aar)
	lan_rad.add_child(_lan_type)
	lan_rad.add_child(_knapp("Ta opp lånet", _ta_opp_lan))
	_lan_forslag = Label.new()
	lan.add_child(_lan_forslag)

	var reg := VBoxContainer.new()
	_legg_fane("Regnskap", reg)
	var reg_rad := HBoxContainer.new()
	reg.add_child(reg_rad)
	var lbl := Label.new()
	lbl.text = "Regnskapsår: "
	reg_rad.add_child(lbl)
	_regnskap_aar = OptionButton.new()
	_regnskap_aar.item_selected.connect(func(_i): _oppdater_regnskap())
	reg_rad.add_child(_regnskap_aar)
	_regnskap = _rik()
	reg.add_child(_regnskap)

	_dagbok = _rik()
	_legg_fane("Dagbok", _dagbok)


func _legg_fane(navn: String, innhold: Control) -> void:
	innhold.name = navn
	_faner.add_child(innhold)


func _to_kolonner() -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.4
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(scroll)
	var venstre := VBoxContainer.new()
	venstre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	venstre.add_theme_constant_override("separation", 10)
	scroll.add_child(venstre)
	var hoyre := VBoxContainer.new()
	hoyre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hoyre)
	return [h, venstre, hoyre]


func _rik() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.scroll_active = true
	r.selection_enabled = true
	return r


func _rutenett(kolonner: int) -> GridContainer:
	var r := GridContainer.new()
	r.columns = kolonner
	r.add_theme_constant_override("h_separation", 14)
	r.add_theme_constant_override("v_separation", 6)
	return r


func _overskrift(tekst: String, forklaring: String) -> Control:
	var v := VBoxContainer.new()
	var t := Label.new()
	t.text = tekst
	t.add_theme_font_size_override("font_size", 21)
	v.add_child(t)
	var f := Label.new()
	f.text = forklaring
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	v.add_child(f)
	return v


func _knapp(tekst: String, handling: Callable) -> Button:
	var b := Button.new()
	b.text = tekst
	b.pressed.connect(handling)
	return b


func _celle(tekst: String) -> Label:
	var l := Label.new()
	l.text = tekst
	return l


func _tom(c: Container) -> void:
	for barn in c.get_children():
		c.remove_child(barn)
		barn.queue_free()


func _vis_beskjed(tekst: String, feil := false) -> void:
	_beskjed.text = tekst
	_beskjed.add_theme_color_override("font_color", Color(ROD if feil else GRONN))


static func kr(x: float) -> String:
	return Gard.kr(x)


static func farget(x: float) -> String:
	return "[color=%s]%s[/color]" % [GRONN if x >= 0.0 else ROD, kr(x)]


static func tabell(rader: Array, fet_siste := false) -> String:
	var s := "[table=2]"
	for i in rader.size():
		var r: Array = rader[i]
		var fet: bool = (fet_siste and i == rader.size() - 1) or (r.size() > 2 and r[2])
		var tekst: String = r[0]
		var verdi: String = r[1] if r[1] is String else farget(float(r[1]))
		if fet:
			tekst = "[b]%s[/b]" % tekst
			verdi = "[b]%s[/b]" % verdi
		s += "[cell padding=0,2,24,2]%s[/cell][cell]%s[/cell]" % [tekst, verdi]
	return s + "[/table]"


# ---------------------------------------------------------------------------
# Oppdatering
# ---------------------------------------------------------------------------

func oppdater() -> void:
	if not is_node_ready() or not visible:
		return
	var gd := g()
	_dato.text = gd.dato_tekst()
	_bank.text = "Bank: " + kr(gd.bank)
	_bank.add_theme_color_override("font_color", Color(GRONN if gd.bank >= 0.0 else ROD))
	_plan.text = "Denne måneden: " + gd.plan_denne_maaneden()
	_oppdater_oversikt()
	_oppdater_jorder()
	_oppdater_maskiner()
	_oppdater_bygg()
	_oppdater_lan()
	_oppdater_regnskap_aar()
	_oppdater_dagbok()


func _oppdater_oversikt() -> void:
	var gd := g()
	var b := gd.balanse()
	var r := gd.regnskap.resultat(gd.aar)
	var s := "[font_size=22]%s[/font_size]\n%s · %.0f dekar korn\n\n" % [gd.navn, gd.data.gard.get("adresse", ""), gd.totalt_areal()]
	s += "[b]Hva gården eier og skylder[/b]\n"
	s += tabell([
		["Bankkonto", b.bank],
		["Tilskudd til gode (utbetales i februar)", b.tilskudd_til_gode],
		["Maskiner (bokført verdi)", b.maskiner],
		["Nye driftsbygninger", b.nye_bygg],
		["Jord og eksisterende bygninger", b.jord_og_bygninger],
		["Lån", -b.lan],
		["Kassekreditt", -b.kassekreditt],
		["Egenkapital", b.egenkapital],
	], true)
	s += "\n\n[b]Så langt i %d[/b]\n" % gd.aar
	var rader := []
	for gruppe in Regnskap.GRUPPER:
		rader.append([gruppe, r.sum[gruppe]])
	rader.append(["Årsresultat hittil", r.aarsresultat])
	s += tabell(rader, true)
	s += "\n\n[b]Siste hendelser[/b]\n"
	var siste := gd.logg.slice(maxi(0, gd.logg.size() - 8))
	siste.reverse()
	for linje in siste:
		s += "• %s\n" % linje
	_oversikt.text = s


func _oppdater_jorder() -> void:
	var gd := g()
	_tom(_jorder)
	for overskrift in ["Jorde", "Dekar", "Eier", "Vekst", "Pløying", "DB normalår", ""]:
		var l := _celle(overskrift)
		l.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
		_jorder.add_child(l)
	var vekster := OkonomiData.oppforinger(gd.data.vekster)
	for sk in gd.skifter:
		_jorder.add_child(_celle(sk.navn))
		_jorder.add_child(_celle("%.0f" % float(sk.daa)))
		_jorder.add_child(_celle("eid" if sk.eid else "leid"))
		var vv := OptionButton.new()
		for i in vekster.size():
			vv.add_item(gd.data.vekster[vekster[i]].navn)
			if vekster[i] == sk.vekst:
				vv.selected = i
		vv.disabled = not gd.kan_endre_vekst()
		var id: String = sk.id
		vv.item_selected.connect(func(i): g().sett_vekst(id, vekster[i]))
		_jorder.add_child(vv)
		var pl := OptionButton.new()
		pl.add_item("Vårpløying")
		pl.add_item("Høstpløying")
		pl.selected = 1 if sk.plying == "host" else 0
		pl.item_selected.connect(func(i): g().sett_plying(id, "host" if i == 1 else "vaar"))
		_jorder.add_child(pl)
		var db := Kalkyle.dekningsbidrag(gd, sk, sk.vekst)
		var dbl := RichTextLabel.new()
		dbl.bbcode_enabled = true
		dbl.fit_content = true
		dbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		dbl.text = "%s  (%s/daa)" % [farget(db.db), kr(db.db_daa)]
		_jorder.add_child(dbl)
		_jorder.add_child(_knapp("Vis kalkyle", func(): _vis_jordkalkyle(id)))
	if _jord_kalkyle.text == "" and not gd.skifter.is_empty():
		_vis_jordkalkyle(gd.skifter[0].id)


func _vis_jordkalkyle(id: String) -> void:
	var gd := g()
	for sk in gd.skifter:
		if sk.id != id:
			continue
		var s := "[font_size=21]Dekningsbidrag: %s[/font_size]\n%.0f dekar, normalår, med maskinene du har nå.\n\n" % [sk.navn, float(sk.daa)]
		for vekst in OkonomiData.oppforinger(gd.data.vekster):
			var db := Kalkyle.dekningsbidrag(gd, sk, vekst)
			var rader: Array = db.linjer.duplicate()
			rader.append(["Dekningsbidrag", db.db])
			s += "[b]%s[/b]%s\n" % [gd.data.vekster[vekst].navn, "  ← valgt" if vekst == sk.vekst else ""]
			s += tabell(rader, true) + "\n\n"
		s += "[color=#aaa]Dekningsbidraget er det som er igjen til å dekke faste kostnader, avskrivninger, renter og din egen lønn. Avlingen varierer med været fra år til år.[/color]"
		_jord_kalkyle.text = s


func _oppdater_maskiner() -> void:
	var gd := g()
	_tom(_mine_maskiner)
	for o in ["Maskin", "Timer brukt", "Bokført verdi", ""]:
		_mine_maskiner.add_child(_celle(o))
	for i in gd.maskiner.size():
		var m: Dictionary = gd.maskiner[i]
		_mine_maskiner.add_child(_celle(m.navn))
		_mine_maskiner.add_child(_celle("%.0f" % float(m.timer)))
		_mine_maskiner.add_child(_celle(kr(m.bokfort)))
		var idx := i
		_mine_maskiner.add_child(_knapp("Selg …", func(): _bekreft_salg(idx)))
	_tom(_til_salgs)
	for o in ["Maskin", "Pris", "", "", ""]:
		_til_salgs.add_child(_celle(o))
	for id in OkonomiData.oppforinger(gd.data.maskiner):
		var def: Dictionary = gd.data.maskiner[id]
		_til_salgs.add_child(_celle(def.navn))
		_til_salgs.add_child(_celle(kr(def.pris)))
		_til_salgs.add_child(_knapp("Regn på", func(): _vis_maskinkalkyle(id)))
		_til_salgs.add_child(_knapp("Kjøp kontant", func(): _resultat(g().kjop_maskin(id, "kontant"), "Kjøpt.")))
		_til_salgs.add_child(_knapp("Kjøp på lån", func(): _resultat(g().kjop_maskin(id, "lan"), "Kjøpt med maskinlån over 8 år.")))
	if _maskin_kalkyle.text == "":
		_maskin_kalkyle.text = "[color=#aaa]Trykk «Regn på» ved en maskin for å se hva den koster i året, og om det lønner seg mot å leie inn.[/color]"


func _bekreft_salg(idx: int) -> void:
	var m: Dictionary = g().maskiner[idx]
	var d := ConfirmationDialog.new()
	d.title = "Selge maskin?"
	d.dialog_text = "Vil du selge %s? Du får omtrent den bokførte verdien, %s." % [m.navn, kr(m.bokfort)]
	d.ok_button_text = "Selg"
	d.cancel_button_text = "Avbryt"
	d.confirmed.connect(func(): _vis_beskjed("Solgt for %s." % kr(g().selg_maskin(idx))))
	d.visibility_changed.connect(func(): if not d.visible: d.queue_free())
	add_child(d)
	d.popup_centered()


func _vis_maskinkalkyle(id: String) -> void:
	var k := Kalkyle.maskin(g(), id)
	var s := "[font_size=21]%s[/font_size]\nKjøpspris %s\n\n[b]Hva det koster å eie, per år[/b]\n" % [k.navn, kr(k.pris)]
	var rader: Array = k.linjer.duplicate()
	rader.append(["Sum å eie", -k.eie])
	s += tabell(rader, true)
	s += "\n\n[b]Sammenlignet med leiekjøring[/b]\n"
	s += tabell([
		["Leiekjøring for %.0f dekar" % g().totalt_areal(), -k.leie],
		["Å eie", -k.eie],
		["Du sparer med å eie" if k.gevinst >= 0.0 else "Du taper på å eie", k.gevinst],
	], true)
	if k.timer <= 0.0:
		s += "\n\n[color=#aaa]Du har ingen redskaper som trenger denne maskinen ennå.[/color]"
	elif k.nullpunkt_daa == INF:
		s += "\n\nMed denne maskinen blir det aldri billigere enn å leie, uansett areal."
	else:
		s += "\n\nDet lønner seg å eie fra omtrent [b]%.0f dekar[/b]. Du har %.0f dekar." % [k.nullpunkt_daa, g().totalt_areal()]
	if k.traktor_trengs:
		s += "\n[color=%s]Du trenger også en traktor for å bruke dette redskapet.[/color]" % ROD
	s += "\n\n[color=#aaa]Din arbeidstid er regnet til %s per time, det samme som leid hjelp.[/color]" % kr(g().data.priser.egen_arbeidstime_verdi_kr)
	_maskin_kalkyle.text = s


func _oppdater_bygg() -> void:
	var gd := g()
	_tom(_bygg_liste)
	for o in ["Bygg", "Pris", "", "", ""]:
		_bygg_liste.add_child(_celle(o))
	for id in OkonomiData.oppforinger(gd.data.bygg):
		var def: Dictionary = gd.data.bygg[id]
		_bygg_liste.add_child(_celle(def.navn))
		_bygg_liste.add_child(_celle(kr(def.pris)))
		_bygg_liste.add_child(_knapp("Regn på", func(): _vis_byggkalkyle(id)))
		if gd.har_bygg(id):
			_bygg_liste.add_child(_celle("Bygget"))
			_bygg_liste.add_child(_celle(""))
		else:
			_bygg_liste.add_child(_knapp("Bygg kontant", func(): _resultat(g().bygg_nytt(id, "kontant"), "Bygget.")))
			_bygg_liste.add_child(_knapp("Bygg på lån", func(): _resultat(g().bygg_nytt(id, "lan"), "Bygget med byggelån over 20 år.")))
	if _bygg_kalkyle.text == "":
		_bygg_kalkyle.text = "[color=#aaa]Trykk «Regn på» for å se hva bygget koster og gir tilbake hvert år.[/color]"


func _vis_byggkalkyle(id: String) -> void:
	var k := Kalkyle.bygg(g(), id)
	var def: Dictionary = g().data.bygg[id]
	var s := "[font_size=21]%s[/font_size]\n%s\n\n" % [k.navn, def.effekt]
	s += tabell([["Byggekostnad", -k.pris], ["Investeringstilskudd", k.tilskudd], ["Du betaler selv", -k.egen]], true)
	s += "\n\n[b]Per år[/b]\n"
	var rader: Array = k.linjer.duplicate()
	rader.append(["Lønnsomhet per år", k.aarlig])
	s += tabell(rader, true)
	if k.tilbakebetaling_aar == INF:
		s += "\n\nBygget betaler seg aldri tilbake i kroner. Det kan likevel være verdt det for arbeidet eller tryggheten."
	else:
		s += "\n\nBygget er nedbetalt av det det sparer på omtrent [b]%.0f år[/b] (levetid %d år)." % [k.tilbakebetaling_aar, int(def.levetid_aar)]
	_bygg_kalkyle.text = s


func _oppdater_lan() -> void:
	var gd := g()
	var s := "[b]Lånene dine[/b]\n[table=5]"
	for o in ["Lån", "Restgjeld", "Rente", "Neste termin", "År igjen"]:
		s += "[cell padding=0,2,24,2][color=#aaa]%s[/color][/cell]" % o
	for l in gd.lan:
		var t := l.neste_termin()
		s += "[cell padding=0,2,24,2]%s (%s)[/cell][cell]%s[/cell][cell]%s %%[/cell][cell]%s[/cell][cell]%s[/cell]" % [l.navn, l.type, kr(l.restgjeld), Gard.desimal(l.rente * 100.0, 1), kr(t.sum), Gard.desimal(l.terminer_igjen / 2.0, 1)]
	s += "[/table]"
	if gd.lan.is_empty():
		s += "\nIngen lån."
	s += "\n\nKassekreditt: ramme %s, rente %s %%." % [kr(gd.data.priser.kassekreditt_ramme), Gard.desimal(float(gd.data.priser.rente_kassekreditt) * 100.0, 1)]
	_lan_tabell.text = s
	_oppdater_lanforslag()


func _oppdater_lanforslag() -> void:
	var type := "serie" if _lan_type.selected == 1 else "annuitet"
	var k := Kalkyle.lan(_lan_belop.value, int(_lan_aar.value), type, float(g().data.priser.rente_driftslan))
	_lan_forslag.text = "Rente %s %%. Første år betaler du %s. Totalt %s i renter over %d år." % [Gard.desimal(float(g().data.priser.rente_driftslan) * 100.0, 1), kr(k.forste_aar), kr(k.renter_totalt), int(_lan_aar.value)]


func _ta_opp_lan() -> void:
	var type := "serie" if _lan_type.selected == 1 else "annuitet"
	g().ta_opp_lan(_lan_belop.value, int(_lan_aar.value), type)
	_vis_beskjed("Lånet på %s er satt inn på konto." % kr(_lan_belop.value))


func _oppdater_regnskap_aar() -> void:
	var gd := g()
	var valgt := _regnskap_aar.get_item_text(_regnskap_aar.selected) if _regnskap_aar.selected >= 0 else ""
	_regnskap_aar.clear()
	var alle := gd.regnskap.aar_med_posteringer()
	if not gd.aar in alle:
		alle.append(gd.aar)
	alle.reverse()
	for i in alle.size():
		_regnskap_aar.add_item(str(alle[i]))
		if str(alle[i]) == valgt:
			_regnskap_aar.selected = i
	_oppdater_regnskap()


func _oppdater_regnskap() -> void:
	if _regnskap_aar.selected < 0:
		return
	var aar := int(_regnskap_aar.get_item_text(_regnskap_aar.selected))
	var r := g().regnskap.resultat(aar)
	var s := "[font_size=21]Resultatregnskap %d[/font_size]%s\n\n" % [aar, "  (året er ikke ferdig)" if aar == g().aar else ""]
	var rader := []
	for gruppe in Regnskap.GRUPPER:
		for konto in r.grupper[gruppe]:
			rader.append(["    " + Regnskap.kontonavn(konto), r.grupper[gruppe][konto]])
		rader.append([gruppe, r.sum[gruppe], true])
		if gruppe == "Avskrivninger":
			rader.append(["= Driftsoverskudd", r.driftsoverskudd, true])
		rader.append(["", ""])
	rader.append(["= ÅRSRESULTAT", r.aarsresultat, true])
	s += tabell(rader)
	var timer: float = g().egne_timer.get(aar, 0.0)
	s += "\n\nDu kjørte selv %.0f maskintimer dette året." % timer
	s += "\n\n[color=#aaa]Til sammenligning hadde NIBIOs referansebruk for korn (587 daa) et driftsoverskudd på 379 704 kr i 2026. Årsresultatet er det som er igjen til din egen lønn og egenkapital, før skatt.[/color]"
	_regnskap.text = s


func _oppdater_dagbok() -> void:
	var linjer := g().logg.duplicate()
	linjer.reverse()
	_dagbok.text = "\n".join(linjer)


func _resultat(feil: String, ok: String) -> void:
	if feil == "":
		_vis_beskjed(ok)
	else:
		_vis_beskjed(feil, true)
