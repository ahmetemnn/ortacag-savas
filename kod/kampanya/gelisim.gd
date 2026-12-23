class_name Gelisim
## Karakter gelişimi ekranı: altı özellik ve bağlı yetenekleri; sağda seçili yeteneğin
## öğrenme sınırı, odak puanı ve yetenek ağacı (25/50/75/100'de iki seçenekten biri).

static var secili := "tek_el"
static var _sol: ScrollContainer  # beceri seçilince liste yerinde kalır
static var _sol_yer := 0

static func ac(a) -> void:
	var K = Kampanya
	var u: float = a.u
	_sol_yer = _sol.scroll_vertical if is_instance_valid(_sol) and not _sol.is_queued_for_deletion() else 0
	var v: VBoxContainer = a._pencere_ac("Gelişim", "", [], 16.0, true, "yetenek")
	# Üst bilgi: seviye, tecrübe, puanlar
	var ust := HBoxContainer.new()
	ust.alignment = BoxContainer.ALIGNMENT_CENTER
	ust.add_theme_constant_override("separation", int(u * 0.5))
	v.add_child(ust)
	var sl := Label.new()
	sl.text = "Seviye %d" % K.seviye
	sl.add_theme_font_override("font", Tema.baslik_fontu())
	sl.add_theme_font_size_override("font_size", Tema.boy(u * 0.34))
	sl.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	ust.add_child(sl)
	var tb := ProgressBar.new()
	tb.max_value = K.seviye_esigi()
	tb.value = K.tecrube
	tb.show_percentage = false
	tb.custom_minimum_size = Vector2(u * 3.2, u * 0.22)
	tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cubuk_stil(tb, u, Color(0.85, 0.65, 0.3))
	ust.add_child(tb)
	for z in [["Özellik puanı", K.ozellik_puan], ["Odak puanı", K.odak_puan]]:
		var l := Label.new()
		l.text = "%s: %d" % z
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
		l.add_theme_color_override("font_color", Tema.YESIL if int(z[1]) > 0 else Tema.SOLUK)
		ust.add_child(l)
	var iki := HBoxContainer.new()
	iki.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iki.add_theme_constant_override("separation", int(u * 0.2))
	v.add_child(iki)
	# Sol: 3x2 özellik kartı
	var sk := ScrollContainer.new()
	sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sk.size_flags_stretch_ratio = 1.6
	iki.add_child(sk)
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", int(u * 0.12))
	g.add_theme_constant_override("v_separation", int(u * 0.12))
	sk.add_child(g)
	for o in K.OZELLIKLER:
		_ozellik_karti(a, g, o)
	a._kaydirilir(g)
	_sol = sk
	sk.set_deferred("scroll_vertical", _sol_yer)
	# Sağ: seçili yetenek
	var sagp := PanelContainer.new()
	sagp.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, true, 0.75))
	sagp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iki.add_child(sagp)
	var sk2 := ScrollContainer.new()
	sk2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sagp.add_child(sk2)
	var sag := VBoxContainer.new()
	sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.add_theme_constant_override("separation", int(u * 0.08))
	sk2.add_child(sag)
	_yetenek_sayfasi(a, sag, secili)
	a._dugme(sag, "Kimlik ve uzmanlık", func(): a._kimlik())
	a._kaydirilir(sag)

static func _cubuk_stil(c: ProgressBar, u: float, renk: Color) -> void:
	var arka := StyleBoxFlat.new()
	arka.bg_color = Color(0, 0, 0, 0.5)
	arka.set_corner_radius_all(int(u * 0.06))
	arka.border_color = Tema.ALTIN_KOYU
	arka.set_border_width_all(1)
	var dolgu := StyleBoxFlat.new()
	dolgu.bg_color = renk
	dolgu.set_corner_radius_all(int(u * 0.06))
	c.add_theme_stylebox_override("background", arka)
	c.add_theme_stylebox_override("fill", dolgu)

static func _ozellik_karti(a, g: GridContainer, o: String) -> void:
	var K = Kampanya
	var u: float = a.u
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.panel(u * 0.55, false, 0.75))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(u * 0.04))
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var ad := Label.new()
	ad.text = Turkce.buyuk(K.OZELLIKLER[o][0])
	ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad.add_theme_font_override("font", Tema.baslik_fontu())
	ad.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	ad.add_theme_color_override("font_color", Tema.ALTIN)
	h.add_child(ad)
	var dg := Label.new()
	dg.text = str(K.ozellik_al(o))
	dg.add_theme_font_override("font", Tema.baslik_fontu())
	dg.add_theme_font_size_override("font_size", Tema.boy(u * 0.36))
	dg.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	h.add_child(dg)
	if K.ozellik_puan > 0 and K.ozellik_al(o) < K.OZELLIK_SINIRI:
		var b := Button.new()
		b.text = "+"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(u * 0.5, u * 0.45)
		b.pressed.connect(func():
			K.ozellik_ver(o)
			ac(a))
		h.add_child(b)
	var ac_l := Label.new()
	ac_l.text = K.OZELLIKLER[o][1]
	ac_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ac_l.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	ac_l.add_theme_color_override("font_color", Tema.SOLUK)
	v.add_child(ac_l)
	for y: String in K.OZELLIKLER[o][2]:
		_yetenek_satiri(a, v, y)

static func _yetenek_satiri(a, v: VBoxContainer, y: String) -> void:
	var K = Kampanya
	var u: float = a.u
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = y == secili
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, u * 0.78)
	b.pressed.connect(func():
		secili = y
		ac(a))
	v.add_child(b)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = u * 0.08
	h.offset_right = -u * 0.08
	h.add_theme_constant_override("separation", int(u * 0.08))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var ik := Ikon.kutu(a.YETENEK_SIMGE.get(y, "kilic"), u * 0.4)
	ik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ik.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ik)
	var vv := VBoxContainer.new()
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	vv.add_theme_constant_override("separation", 0)
	vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(vv)
	var hh := HBoxContainer.new()
	hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vv.add_child(hh)
	var l := Label.new()
	l.text = K.YETENEKLER[y][0]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.23))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(l)
	var bek := 0
	for i in K.PERKLER[y].size():
		if K.yetenek_al(y) >= K.PERK_ESIKLERI[i] and K.perk_secimi(y, i) < 0:
			bek += 1
	var d := Label.new()
	d.text = ("+%d  " % bek if bek > 0 else "") + str(K.yetenek_al(y))
	d.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
	d.add_theme_color_override("font_color", Tema.YESIL if bek > 0 else Tema.ALTIN_ACIK)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(d)
	var c := ProgressBar.new()
	c.max_value = K.YETENEK_SINIRI
	c.value = K.yetenek_al(y)
	c.show_percentage = false
	c.custom_minimum_size.y = u * 0.1
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cubuk_stil(c, u, Color(0.85, 0.65, 0.3) if K.yetenek_al(y) < K.ogrenme_siniri(y) else Color(0.6, 0.45, 0.3))
	vv.add_child(c)
	var od := OdakIsareti.new()
	od.dolu = K.odak_al(y)
	od.toplam = K.ODAK_SINIRI
	od.custom_minimum_size = Vector2(u * 1.0, u * 0.18)
	od.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vv.add_child(od)

static func _yetenek_sayfasi(a, v: VBoxContainer, y: String) -> void:
	var K = Kampanya
	var u: float = a.u
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.15))
	v.add_child(h)
	h.add_child(Ikon.kutu(a.YETENEK_SIMGE.get(y, "kilic"), u * 0.8))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hv)
	var t := Tema.baslik("%s  %d" % [K.YETENEKLER[y][0], K.yetenek_al(y)], u, 0.42)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hv.add_child(t)
	var ac_l := Label.new()
	ac_l.text = "%s · bağlı özellik: %s\n%s gelişir." % [K.YETENEKLER[y][1], K.OZELLIKLER[K.yetenek_ozelligi(y)][0], K.Beceri.NASIL[y]]
	ac_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ac_l.add_theme_font_size_override("font_size", Tema.boy(u * 0.23))
	ac_l.add_theme_color_override("font_color", Tema.SOLUK)
	hv.add_child(ac_l)
	var et := Label.new()
	et.text = "Şu anki etkisi: " + K.Beceri.yazi(y)
	et.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	et.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	et.add_theme_color_override("font_color", Tema.YESIL if K.yetenek_al(y) > 0 else Tema.SOLUK)
	v.add_child(et)
	var sin: int = K.ogrenme_siniri(y)
	var bilgi := Label.new()
	bilgi.text = "Öğrenme sınırı %d  ·  Öğrenme hızı ×%.2f%s" % [sin, K.ogrenme_hizi(y), ("  ·  sınırı aştın, çok yavaş gelişir" if K.yetenek_al(y) >= sin else "")]
	bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bilgi.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
	bilgi.add_theme_color_override("font_color", Tema.KIRMIZI if K.yetenek_al(y) >= sin else Tema.YAZI)
	v.add_child(bilgi)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", int(u * 0.15))
	v.add_child(oh)
	var ol := Label.new()
	ol.text = "Odak"
	ol.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
	ol.add_theme_color_override("font_color", Tema.SOLUK)
	oh.add_child(ol)
	var od := OdakIsareti.new()
	od.dolu = K.odak_al(y)
	od.toplam = K.ODAK_SINIRI
	od.custom_minimum_size = Vector2(u * 1.8, u * 0.32)
	od.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oh.add_child(od)
	var ob := Button.new()
	ob.text = "Odak ver"
	ob.focus_mode = Control.FOCUS_NONE
	ob.disabled = K.odak_puan <= 0 or K.odak_al(y) >= K.ODAK_SINIRI
	ob.custom_minimum_size = Vector2(u * 2.0, u * 0.5)
	ob.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
	ob.pressed.connect(func():
		K.odak_ver(y)
		ac(a))
	oh.add_child(ob)
	var ipucu := Label.new()
	ipucu.text = "Her odak puanı sınırı +25, öğrenme hızını +0,35 artırır."
	ipucu.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	ipucu.add_theme_color_override("font_color", Tema.SOLUK)
	v.add_child(ipucu)
	v.add_child(Tema.ayrac(u))
	var yb := Label.new()
	yb.text = "YETENEK AĞACI"
	yb.add_theme_font_override("font", Tema.baslik_fontu())
	yb.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	yb.add_theme_color_override("font_color", Tema.ALTIN)
	v.add_child(yb)
	for i in K.PERKLER[y].size():
		var esik: int = K.PERK_ESIKLERI[i]
		var acik: bool = K.yetenek_al(y) >= esik
		var sec: int = K.perk_secimi(y, i)
		var sat := HBoxContainer.new()
		sat.add_theme_constant_override("separation", int(u * 0.1))
		v.add_child(sat)
		var el := Label.new()
		el.text = str(esik)
		el.custom_minimum_size.x = u * 0.55
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		el.add_theme_font_override("font", Tema.baslik_fontu())
		el.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
		el.add_theme_color_override("font_color", Tema.ALTIN_ACIK if acik else Tema.SOLUK)
		sat.add_child(el)
		for j in 2:
			var pk: Array = K.PERKLER[y][i][j]
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.toggle_mode = true
			b.button_pressed = sec == j
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.y = u * 1.12
			b.disabled = not acik or (sec >= 0 and sec != j)
			if acik and sec < 0:
				b.pressed.connect(func():
					K.perk_sec(y, i, j)
					ac(a))
			sat.add_child(b)
			var pv := VBoxContainer.new()
			pv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			pv.offset_left = u * 0.1
			pv.offset_right = -u * 0.1
			pv.alignment = BoxContainer.ALIGNMENT_CENTER
			pv.add_theme_constant_override("separation", 0)
			pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pv)
			var pa := Label.new()
			pa.text = pk[0]
			pa.add_theme_font_override("font", Tema.kalin_font())
			pa.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
			var renk: Color = Tema.ALTIN_ACIK if sec == j else (Tema.YAZI if acik and sec < 0 else Tema.SOLUK)
			pa.add_theme_color_override("font_color", renk)
			pa.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pv.add_child(pa)
			var pd := Label.new()
			pd.text = pk[1]
			pd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pd.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
			pd.add_theme_color_override("font_color", Tema.YESIL if sec == j else Tema.SOLUK)
			pd.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pv.add_child(pd)
	var not_l := Label.new()
	not_l.text = "Bir basamakta yalnızca bir seçenek alınır; seçim kalıcıdır."
	not_l.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	not_l.add_theme_color_override("font_color", Tema.SOLUK)
	v.add_child(not_l)
