class_name Klan
## Klan ve krallık ekranı: üyeler, ordular ve kervanlar, topraklar ve atölyeler,
## gelir-gider dökümü, bağlı olduğun krallık. Sayfa parçaları Ansiklopedi'den gelir.

static var sekme := "uyeler"
static var _kayma := {}  # sekme -> kaydırma yeri

const SEKMELER := [["uyeler", "Üyeler", "karakter"], ["ordular", "Ordular", "ordu"], ["topraklar", "Topraklar", "sehir"],
	["gelir", "Gelir-gider", "altin"], ["krallik", "Krallık", "krallik"]]

static func ac(a, s := "") -> void:
	if s != "":
		if s != sekme:
			_kayma.erase(s)
		sekme = s
	var K = Kampanya
	var u: float = a.u
	var baslik: String = (K.klan_adi() + " klanı") if K.klan_adi() != "" else "Klanın"
	if K.statu == "kral":
		baslik = K.kr(K.OYUNCU_K)["ad"]
	var v: VBoxContainer = a._pencere_ac(baslik, "", [], 16.0, true, "")
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", int(u * 0.1))
	v.add_child(sh)
	for t in SEKMELER:
		var b := Button.new()
		b.text = t[1]
		b.icon = Ikon.doku(t[2])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(u * 0.36))
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = t[0] == sekme
		b.custom_minimum_size = Vector2(u * 2.4, u * 0.62)
		b.pressed.connect(func(): ac(a, t[0]))
		sh.add_child(b)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, false, 0.6))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(p)
	var sk := ScrollContainer.new()
	sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sk)
	var sayfa := VBoxContainer.new()
	sayfa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sayfa.add_theme_constant_override("separation", int(u * 0.1))
	sk.add_child(sayfa)
	match sekme:
		"uyeler": _uyeler(a, sayfa)
		"ordular": _ordular(a, sayfa)
		"topraklar": _topraklar(a, sayfa)
		"gelir": _gelir(a, sayfa)
		"krallik": _krallik(a, sayfa)
	a._kaydirilir(sayfa)
	var bu := sekme
	HaritaArayuz.kaydirma_koru(sk, int(_kayma.get(bu, 0)), func(v): _kayma[bu] = v)

## Kart: solda simge, ortada ad ve satırlar, sağda düğmeler. Içerik için VBox döner.
static func _kart(a, ebeveyn: Control, simge: Control, ad: String, alt: String, dugmeler: Array) -> VBoxContainer:
	var u: float = a.u
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.panel(u * 0.55, false, 0.75))
	ebeveyn.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.2))
	p.add_child(h)
	var sm := CenterContainer.new()
	sm.custom_minimum_size.x = u * 1.0
	sm.add_child(simge)
	h.add_child(sm)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", int(u * 0.02))
	h.add_child(v)
	var l := Label.new()
	l.text = ad
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.32))
	l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	v.add_child(l)
	if alt != "":
		var l2 := Label.new()
		l2.text = alt
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
		l2.add_theme_color_override("font_color", Tema.SOLUK)
		v.add_child(l2)
	if not dugmeler.is_empty():
		var dv := VBoxContainer.new()
		dv.alignment = BoxContainer.ALIGNMENT_CENTER
		dv.add_theme_constant_override("separation", int(u * 0.06))
		h.add_child(dv)
		for d in dugmeler:  # [metin, işlev]
			var b := Button.new()
			b.text = d[0]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(u * 2.6, u * 0.55)
			b.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
			b.pressed.connect(d[1])
			dv.add_child(b)
	return v

static func _kucuk(a, v: VBoxContainer, metin: String, renk := Tema.YAZI) -> void:
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tema.boy(a.u * 0.25))
	l.add_theme_color_override("font_color", renk)
	v.add_child(l)

static func _izgara(a, sayfa: VBoxContainer) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", int(a.u * 0.2))
	g.add_theme_constant_override("v_separation", int(a.u * 0.15))
	sayfa.add_child(g)
	return g

static func _hucre(g: GridContainer) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(v)
	return v

static func _goster(a, konum: Vector2) -> Callable:
	return func():
		a._pencere_kapat()
		var hs = HaritaSahne.ornek
		if hs:
			hs.takip_et = false
			hs.odak = hs._v3(konum)

static func _birlik_metni(b: Dictionary) -> String:
	var K = Kampanya
	var p: Array = []
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		if int(b[t]) > 0:
			p.append("%d %s" % [int(b[t]), K.TUR_ADI[t].to_lower()])
	return ", ".join(p) if not p.is_empty() else "asker yok"

# ---------------------------------------------------------------- sekmeler

static func _uyeler(a, sayfa: VBoxContainer) -> void:
	var K = Kampanya
	var u: float = a.u
	Ansiklopedi._bolum(a, sayfa, "Klan reisi")
	a._dugme(sayfa, "Hanedan · " + K.oyuncu_adi, func(): a._hanedan())
	var g := _izgara(a, sayfa)
	var v := _kart(a, _hucre(g), Ikon.kutu("karakter", u * 0.8), "Sen", a._statu_metni(), [["Karakter", a.karakter_penceresi]])
	_kucuk(a, v, "Seviye %d · Ün %d · Can %%%d" % [K.seviye, K.un, int(K.can_yuzde)])
	_kucuk(a, v, "Ordu: %d asker · %d günlük yemek" % [Kampanya.toplam(K.oyuncu()["birlik"]), K.yiyecek_gunu()])
	var cd: Dictionary = K.casusluk
	var cv := _kart(a, _hucre(g), Ikon.kutu("ansiklopedi", u * 0.7), "Casusluk", "%d casus · haftada %d altın" % [cd.get("casuslar", []).size(), K.Casusluk.haftalik()], [["Casuslar", func(): a._casus_penceresi()]])
	if not cd.get("komplo", {}).is_empty():
		_kucuk(a, cv, "Sarayda komplo var!", Tema.KIRMIZI)
	elif not cd.get("yabanci", {}).is_empty():
		_kucuk(a, cv, "Zindanda yabancı bir casus bekliyor.", Tema.ALTIN_ACIK)
	else:
		var gorevde: int = cd.get("casuslar", []).filter(func(c): return c["gorev"] != "").size()
		_kucuk(a, cv, "%d casus görevde." % gorevde if gorevde > 0 else "Casus şehir tavernalarında bulunur.")
	var od: int = K.Kanun.odul()
	var nv := _kart(a, _hucre(g), Ikon.kutu("haber", u * 0.7), "Kanun ve namın", "Başındaki ödül: %d altın" % od if od > 0 else "Aranmıyorsun", [["Aç", func(): a.KanunArayuz.ac(a)]])
	_kucuk(a, nv, "Sığınak, af, kefaret ve sözleşme")
	var zn: int = K.zafer.get("kazanildi", {}).size()
	var zv := _kart(a, _hucre(g), Ikon.kutu("kupa", u * 0.7), "Zafer yolları", "%d / %d zafer" % [zn, K.Zafer.YOLLAR.size()], [["Aç", func(): a.ZaferArayuz.ac(a)]])
	_kucuk(a, zv, "Fırtına Çağı sürüyor" if K.zafer.get("cag", "") != "" else "Destan puanın %d" % K.Zafer.puan())
	var ih: Dictionary = K.icsavas.get("hizip", {})
	if not ih.is_empty() or K.IcSavas.var_mi() or not K.icsavas.get("surgun", []).is_empty():
		var iv := _kart(a, _hucre(g), Ikon.kutu("kilic", u * 0.7), "İç savaş ve hizipler", "%d sürgün" % K.icsavas.get("surgun", []).size(), [["Aç", func(): a._icsavas_penceresi()]])
		if not ih.is_empty():
			_kucuk(a, iv, "Lordlar cevap bekliyor!" if int(ih["son"]) > 0 else "%d lord hizip kurdu." % ih["uyeler"].size(), Tema.KIRMIZI)
		elif K.IcSavas.var_mi():
			_kucuk(a, iv, K.kr(K.IcSavas.ASI)["ad"], Tema.KIRMIZI)
	if not K.Hafiza.sozler().is_empty():
		Ansiklopedi._bolum(a, sayfa, "Verdiğin sözler")
		for ad in K.Hafiza.sozler():
			var sz: Dictionary = K.Hafiza.bak(ad)["soz"]
			Ansiklopedi._satir(a, sayfa, "el", K.Hafiza.SOZLER[sz["tur"]][0], "%s · %d gün" % [ad, maxi(0, int(sz["bitis"]) - K.gun())], Tema.YAZI, "lord", ad)
			if sz["tur"] == "altin":
				a._dugme(sayfa, "Sözünü tut · %d altın" % K.Hafiza.SOZ_ALTIN, func():
					var h: String = K.Hafiza.soz_ode(ad)
					ac(a, "uyeler")
					a.kisa_mesaj(h if h != "" else "Sözünü tuttun")).disabled = K.altin < K.Hafiza.SOZ_ALTIN
	Ansiklopedi._bolum(a, sayfa, "Yoldaşlar (%d / %d)" % [K.yoldaslar.size(), K.Yoldas.azami()])
	if K.yoldaslar.is_empty():
		Ansiklopedi._metin(a, sayfa, "Henüz yoldaşın yok. Şehirlerdeki tavernalarda yoldaş bulabilirsin.")
	else:
		var g2 := _izgara(a, sayfa)
		for yd in K.yoldaslar:
			var vv := _kart(a, _hucre(g2), Ikon.kutu("el", u * 0.7), yd["ad"], K.Yoldas.GOREVLER[yd["gorev"]][0] if yd["gorev"] != "" else "Görevi yok",
				[["Görev", a._yoldas_sayfasi.bind(yd, func(): ac(a, "uyeler"))]] + ([["Lord yap", a._lordlar_penceresi]] if K.statu == "kral" else []))
			_kucuk(a, vv, "Beceri %d · Sadakat %d (%s)" % [int(float(yd["beceri"]) * 100.0), int(yd["sadakat"]), K.Yoldas.sadakat_adi(yd).to_lower()])
	var lordlar: Array = K.lordlarim()
	if K.statu == "kral" or not lordlar.is_empty():
		Ansiklopedi._bolum(a, sayfa, "Lordların (%d)" % lordlar.size())
		if lordlar.is_empty():
			Ansiklopedi._metin(a, sayfa, "Henüz lordun yok. Bir yoldaşına toprak vererek ya da başka krallıkların lordlarını ikna ederek lord kazanırsın.")
		var g3 := _izgara(a, sayfa)
		for o in lordlar:
			var tp: Array = K.yerlesimler.filter(func(y): return y["sahip"] == o["ad"])
			var vv := _kart(a, _hucre(g3), Arma.yeni(o["krallik"], u * 0.6), o["ad"], a._emir_adi(o),
				[["Emir ver", func(): a._lord_emir_penceresi(o)], ["Ansiklopedi", func(): Ansiklopedi.git(a, "lord", o["ad"])]])
			_kucuk(a, vv, "%d asker · %d toprak" % [Kampanya.toplam(o["birlik"]), tp.size()])
	var es: Array = K.esirler()
	if not es.is_empty():
		Ansiklopedi._bolum(a, sayfa, "Esirlerin (%d)" % es.size())
		Ansiklopedi._baglantilar(a, sayfa, es.map(func(o): return [o["ad"], "karakter", "lord", o["ad"]]))
		var b := Button.new()
		b.text = "Esirleri yönet"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(u * 3.0, u * 0.55)
		b.pressed.connect(func(): a._esir_ac(func(): ac(a, "uyeler")))
		sayfa.add_child(b)

static func _ordular(a, sayfa: VBoxContainer) -> void:
	var K = Kampanya
	var u: float = a.u
	var o: Dictionary = K.oyuncu()
	Ansiklopedi._bolum(a, sayfa, "Senin ordun")
	var g := _izgara(a, sayfa)
	var v := _kart(a, _hucre(g), Ikon.kutu("ordu", u * 0.8), "Ana ordu", "%s yakınlarında" % Ansiklopedi._yakin_yer(o["konum"]),
		[["Ordu ekranı", a._ordu_penceresi]])
	_kucuk(a, v, "%d / %d asker · %s" % [Kampanya.toplam(o["birlik"]), K.ordu_siniri(), _birlik_metni(o["birlik"])])
	_kucuk(a, v, "Moral %d · Yemek %d gün · Maaş %d/gün" % [int(K.moral), K.yiyecek_gunu(), K.gunluk_maas()])
	var lordlar: Array = K.lordlarim().filter(func(x): return not x.get("esir", false))
	if not lordlar.is_empty():
		Ansiklopedi._bolum(a, sayfa, "Lordlarının orduları")
		var g2 := _izgara(a, sayfa)
		for d in lordlar:
			var vv := _kart(a, _hucre(g2), Arma.yeni(d["krallik"], u * 0.6), d["ad"], "%s · %s yakınlarında" % [a._emir_adi(d), Ansiklopedi._yakin_yer(d["konum"])],
				[["Haritada göster", _goster(a, d["konum"])]])
			_kucuk(a, vv, "%d asker · %s" % [Kampanya.toplam(d["birlik"]), _birlik_metni(d["birlik"])])
	Ansiklopedi._bolum(a, sayfa, "Kervanlar (%d / %d)" % [K.kervanlar().size(), K.AZAMI_KERVAN])
	if K.kervanlar().is_empty():
		Ansiklopedi._metin(a, sayfa, "Kervanın yok. Bir şehrin pazarından %d altına kervan kurabilirsin; kervan kendi kendine ticaret yapıp kârının bir kısmını sana getirir." % K.KERVAN_FIYATI)
	else:
		var g3 := _izgara(a, sayfa)
		for k in K.kervanlar():
			var yk: Dictionary = K.yuk(k)
			var mal := 0
			for m in yk:
				mal += int(yk[m])
			var ne: String = {"gez": "Yolda", "bekle": "Pazarda", "kac": "Kaçıyor"}.get(k.get("durum", ""), "Yolda")
			var vv := _kart(a, _hucre(g3), Ikon.kutu("kervan", u * 0.7), k["ad"], "%s · %s yakınlarında" % [ne, Ansiklopedi._yakin_yer(k["konum"])],
				[["Haritada göster", _goster(a, k["konum"])], ["Rota", a._kervan_rotasi.bind(k, func(): ac(a, "ordular"))]])
			_kucuk(a, vv, "Sermaye %d altın · Yük %d / %d · Koruma %d asker" % [int(k.get("sermaye", 0)), mal, K.kapasite(k), Kampanya.toplam(k["birlik"])])
			_kucuk(a, vv, "Sana getirdiği toplam kâr: %d altın" % int(k.get("kar", 0)), Tema.YESIL)
			var hs: Array = K.Maliye.kervan_hesabi(k)
			if float(hs[0]) >= 0.0:
				_kucuk(a, vv, "Günde ortalama %s altın · %s" % [("%.1f" % hs[0]).replace(".", ","), "masrafını çıkardı" if int(hs[1]) == 0 else "masrafını çıkarmasına %d altın var" % hs[1]])
			var sf = k.get("seferler", [])
			if sf is Array and not sf.is_empty():
				_kucuk(a, vv, "Son seferler: " + ", ".join(sf.slice(-3).map(func(x): return "%s %+d" % [x[1], x[2]])))

static func _benim_topraklarim() -> Array:
	var K = Kampanya
	var lord_adlari: Array = K.lordlarim().map(func(o): return o["ad"])
	return K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" or lord_adlari.has(y["sahip"]))

static func _topraklar(a, sayfa: VBoxContainer) -> void:
	var K = Kampanya
	var u: float = a.u
	var tp := _benim_topraklarim()
	Ansiklopedi._bolum(a, sayfa, "Toprakların (%d)" % tp.size())
	if tp.is_empty():
		Ansiklopedi._metin(a, sayfa, "Henüz toprağın yok. Bir krallığa biat edip kale ya da şehir ele geçirirsen, ya da kendi krallığını kurarsan toprak sahibi olursun.")
	else:
		var g := _izgara(a, sayfa)
		for y in tp:
			var resim := YerlesimResmi.new()
			resim.custom_minimum_size = Vector2(u * 1.3, u * 1.0)
			resim.tur = y["tur"]
			resim.renk = K.kr(y["krallik"])["renk"]
			resim.biyom = K.biyom(y["konum"].x, y["konum"].y)
			resim.tohum = hash(y["ad"])
			var sahip: String = "senin" if y["sahip"] == "Sen" else y["sahip"]
			var islemler := [["Ansiklopedi", func(): Ansiklopedi.git(a, "yerlesim", y["ad"])], ["Haritada göster", _goster(a, y["konum"])]]
			if K.sehir_yonetilir(y):
				islemler.append(["Yönet", func(): a._sehir_yonet(y, true)])
			var vv := _kart(a, _hucre(g), resim, y["ad"], "%s · sahibi %s" % [Ansiklopedi.YER_TUR[y["tur"]], sahip], islemler)
			var gar: String = (" · Garnizon %d" % Kampanya.toplam(K.garnizon(y))) if y["tur"] != "koy" else ""
			_kucuk(a, vv, "Refah %d (%s) · Milis %d%s" % [int(K.refah(y)), K.refah_adi(y), K.milis(y), gar])
			if K.Halk.isyanda(y):
				_kucuk(a, vv, "Ayaklandı! Vergi vermiyor", Tema.KIRMIZI)
			elif K.sehir_yonetilir(y):
				_kucuk(a, vv, "Sadakat %d%s" % [roundi(K.Yapi.deger(y, "sadakat")), " · dilekçe bekliyor" if String(K.Halk.deger(y, "dilekce")) != "" else ""])
			_kucuk(a, vv, "Vergi: günde %d altın" % (int(K.vergi_geliri(y)) if y["sahip"] == "Sen" else 0), Tema.YESIL)
	var at: Array = K.yerlesimler.filter(func(y): return y.has("atolye"))
	Ansiklopedi._bolum(a, sayfa, "İşletmelerin (%d / %d)" % [at.size(), K.Isletme.azami()])
	if at.is_empty():
		Ansiklopedi._metin(a, sayfa, "İşletmen yok. Şehirlerde atölye ya da ocak kurarak her gün kâr elde edebilirsin.")
	else:
		var g2 := _izgara(a, sayfa)
		for y in at:
			var ab: Array = K.ATOLYELER[y["atolye"]]
			var kapali: bool = K.atolye_kapali(y)
			var vv := _kart(a, _hucre(g2), Ikon.kutu("atolye", u * 0.7), "%s" % ab[0], y["ad"], [["Haritada göster", _goster(a, y["konum"])]])
			var girdi: String = K.atolye_girdi(y["atolye"])
			_kucuk(a, vv, "%s → %s" % [girdi if girdi != "" else "ham madde", K.MALLAR[ab[2]][0]])
			var e: Dictionary = K.Isletme.durum(y)
			_kucuk(a, vv, "%d işçi · ustalık %d%s" % [int(e["isci"]), int(e["ustalik"]), " · göçük, %d gün" % int(e["duruk"]) if int(e["duruk"]) > 0 else ""])
			for h in K.Isletme.zincir(y, y["atolye"]):
				_kucuk(a, vv, "Zincir: %s %s, kâr +%%%d" % [K.MALLAR[h["mal"]][0].to_lower(), Turkce.ek(h["yer"], "den"), roundi(h["pay"] * 100)], Tema.ALTIN_ACIK)
			if kapali:
				_kucuk(a, vv, "Kapalı: bu krallık sana %s" % ("düşman" if K.atolye_kapali_nedeni(y) == "savaş" else "ambargo koydu"), Tema.KIRMIZI)
			else:
				var kar := int(y.get("atolye_son", 0))
				_kucuk(a, vv, "Dünkü kâr: %d altın" % kar, Tema.YESIL if kar > 0 else Tema.SOLUK)

## Gelir-gider: her kalem bir satır, değer çubuğuyla.
static func _gelir(a, sayfa: VBoxContainer) -> void:
	var K = Kampanya
	var u: float = a.u
	var gelir: Array = []  # [ad, değer]
	var isletme_gideri: Array = []
	for y in K.yerlesimler:
		if y["sahip"] == "Sen":
			gelir.append(["%s vergisi" % y["ad"], int(K.vergi_geliri(y))])
		elif K.himayede(y):
			gelir.append(["%s haracı" % y["ad"], int(K.himaye_geliri(y))])
	for ad in K.Ticaret.durum()["imtiyaz"]:
		gelir.append(["%s imtiyazı" % ad, K.Ticaret.imtiyaz_geliri(ad)])
	if K.statu == "parali":
		gelir.append(["Paralı asker ücreti", K.parali_ucret()])
	elif K.lord_odenegi() > 0:
		gelir.append(["Kralın ödeneği", K.lord_odenegi()])
	if K.Soylular.krallik_vergisi() > 0:
		gelir.append(["Krallık vergisi", K.Soylular.krallik_vergisi()])
	# Yönetim, yasa, isyan ve hazinedarın toplam gelire etkisi
	var fark: int = K.gunluk_gelir()
	for g in gelir:
		fark -= int(g[1])
	if absi(fark) > 1:
		(gelir if fark > 0 else isletme_gideri).append(["Yönetim, yasa ve hazinedar", absi(fark)])
	for y in K.yerlesimler:
		if y.has("atolye") and not K.atolye_kapali(y):
			# Kârı mal olarak alınan işletmenin altını yoktur; eksiye düşen gider sayılır
			var giren := int(y.get("atolye_giren", y.get("atolye_son", 0)))
			if giren != 0:
				(gelir if giren > 0 else isletme_gideri).append(["%s (%s)" % [K.ATOLYELER[y["atolye"]][0], y["ad"]], absi(giren)])
	var gider: Array = isletme_gideri
	var o: Dictionary = K.oyuncu()
	K.kademe_esitle(o)
	var kidem: float = 1.0 - K.yetenek_al("liderlik") * 0.002
	var indirim: float = kidem * K.Ikmal.maas_carpani()
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		for i in 3:
			var n: int = int(o["kademe"][t][i])
			if n > 0:
				gider.append(["%d %s %s" % [n, K.KADEME_ADI[i].to_lower(), K.TUR_ADI[t].to_lower()], int(ceil(n * K.MAAS[t] * K.KADEME_MAAS[i] * indirim))])
	var ek := int(ceil(K.Birlikler.ek_maas(o) * indirim + K.Birlikler.garnizon_maasi() * kidem))
	if ek > 0:
		gider.append(["Seçkin, komutan, paralı ve garnizon farkı", ek])
	if K.Sifa.gunluk_gider() > 0:
		gider.append(["Hekim ve esir ağırlama", int(ceil(K.Sifa.gunluk_gider() * kidem))])
	var pay: int = K.Maliye.hazine_payi(K.gunluk_gelir() - K.Ticaret.gunluk_gelir())
	if pay > 0:
		gider.append(["Hazineye ayrılan pay", pay])
	var tg := 0
	for g in gelir:
		tg += int(g[1])
	var tm: int = K.gunluk_maas() + pay - mini(0, fark if absi(fark) > 1 else 0)
	var en := 1
	for g in gelir + gider:
		en = maxi(en, absi(int(g[1])))
	var net := tg - tm
	var ozet := HBoxContainer.new()
	ozet.alignment = BoxContainer.ALIGNMENT_CENTER
	ozet.add_theme_constant_override("separation", int(u * 0.6))
	sayfa.add_child(ozet)
	for z in [["Günlük gelir", "+%d" % tg, Tema.YESIL], ["Günlük gider", "-%d" % tm, Tema.KIRMIZI], ["Net", "%+d" % net, Tema.YESIL if net >= 0 else Tema.KIRMIZI], ["Kese", str(K.altin), Tema.ALTIN_ACIK]]:
		var v := VBoxContainer.new()
		ozet.add_child(v)
		var l := Label.new()
		l.text = z[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
		l.add_theme_color_override("font_color", Tema.SOLUK)
		v.add_child(l)
		var d := Label.new()
		d.text = z[1]
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_override("font", Tema.baslik_fontu())
		d.add_theme_font_size_override("font_size", Tema.boy(u * 0.45))
		d.add_theme_color_override("font_color", z[2])
		v.add_child(d)
	if net < 0 and K.altin < -net * 5:
		Ansiklopedi._metin(a, sayfa, "Dikkat: bu gidişle %d gün içinde hazinen tükenir; maaş ödenmezse moral düşer, askerler dağılır." % maxi(0, K.altin / maxi(1, -net)))
	_defter(a, sayfa)
	Ansiklopedi._bolum(a, sayfa, "Günlük düzenli gelirler")
	if gelir.is_empty():
		Ansiklopedi._metin(a, sayfa, "Düzenli gelirin yok. Toprak, atölye, kervan ya da paralı asker sözleşmesi gelir getirir.")
	for g in gelir:
		_cubuk_satir(a, sayfa, g[0], int(g[1]), en, Tema.YESIL)
	var kk := 0
	for k in K.kervanlar():
		kk += int(k.get("kar", 0))
	if not K.kervanlar().is_empty():
		Ansiklopedi._satir(a, sayfa, "kervan", "Kervanlar (toplam kâr)", "%d altın — her pazar satışında gelir" % kk, Tema.YESIL)
	Ansiklopedi._bolum(a, sayfa, "Günlük düzenli giderler")
	if gider.is_empty():
		Ansiklopedi._metin(a, sayfa, "Ordunda maaş alan asker yok.")
	for g in gider:
		_cubuk_satir(a, sayfa, g[0], -int(g[1]), en, Tema.KIRMIZI)
	if K.yetenek_al("liderlik") > 0:
		Ansiklopedi._satir(a, sayfa, "yetenek", "Liderlik indirimi", "maaşlarda -%%%.0f" % (K.yetenek_al("liderlik") * 0.2), Tema.YESIL)
	Ansiklopedi._satir(a, sayfa, "bal", "Yiyecek tüketimi", "günde %.1f birim (%d günlük stok)" % [K.gunluk_yemek(), K.yiyecek_gunu()], Tema.YAZI)

## 0.64: haftalık defter, geçen haftalar, tahmin, kasa ve borç, krallık hazinesi, ticaret zaferi
static func _defter(a, sayfa: VBoxContainer) -> void:
	var K = Kampanya
	var M = K.Maliye
	var d: Dictionary = M.durum()
	var h: Dictionary = d["hafta"]
	Ansiklopedi._bolum(a, sayfa, "Bu haftanın defteri (%d. gün, %+d altın)" % [K.gun() % M.HAFTA + 1, M.net(h)])
	var en := 1
	for k in h:
		en = maxi(en, maxi(int(h[k][0]), int(h[k][1])))
	var bos := true
	for k in M.KALEMLER:
		if not h.has(k):
			continue
		bos = false
		if int(h[k][0]) > 0:
			_cubuk_satir(a, sayfa, M.KALEMLER[k], int(h[k][0]), en, Tema.YESIL)
		if int(h[k][1]) > 0:
			_cubuk_satir(a, sayfa, M.KALEMLER[k], -int(h[k][1]), en, Tema.KIRMIZI)
	if bos:
		Ansiklopedi._metin(a, sayfa, "Bu hafta kesene giren çıkan olmadı.")
	var t: Dictionary = M.tahmin()
	Ansiklopedi._satir(a, sayfa, "gun", "Önümüzdeki hafta (tahmin)", "%d gelir, %d maaş%s: net %+d altın" % [t["gelir"], t["maas"], ", %d taksit, haraç ve casus" % t["taksit"] if t["taksit"] > 0 else "", t["net"]], Tema.YESIL if t["net"] >= 0 else Tema.KIRMIZI)
	if not d["gecmis"].is_empty():
		Ansiklopedi._bolum(a, sayfa, "Geçen haftalar")
		var g_en := 1
		for g in d["gecmis"]:
			g_en = maxi(g_en, absi(M.net(g["kalem"])))
		for i in range(d["gecmis"].size() - 1, -1, -1):
			var g: Dictionary = d["gecmis"][i]
			var n: int = M.net(g["kalem"])
			_cubuk_satir(a, sayfa, "%d. güne kadar" % g["gun"], n, g_en, Tema.YESIL if n >= 0 else Tema.KIRMIZI)
	Ansiklopedi._bolum(a, sayfa, "Kasa ve borç")
	var izgara := _izgara(a, sayfa)
	var by: Dictionary = M.banker_sehri()
	var v := _kart(a, _hucre(izgara), Ikon.kutu("altin", a.u * 0.7), "Banker kasası", "%d altın · bozgunda güvende" % int(d["kasa"]),
		[["Banker", func(): a._banker_penceresi(by, func(): ac(a, "gelir"))]] if not by.is_empty() else [])
	_kucuk(a, v, "Borç %d altın · itibar %d/100" % [M.toplam_borc(), roundi(d["itibar"])])
	if by.is_empty():
		var engel := "Para yatırmak, çekmek ya da borç almak için dost ya da tarafsız bir şehre git."
		if K.statu == "haydut":
			engel = "Hiçbir banker bir haydut reisiyle defter açmaz."
		_kucuk(a, v, engel)
	if K.statu == "kral":
		_hazine(a, sayfa, d)
	Ansiklopedi._bolum(a, sayfa, "Ticaret zaferi" if int(d["zafer"]) == 0 else "Ticaret zaferi · %d. günde kazanıldı" % int(d["zafer"]))
	if int(d["zafer"]) > 0:
		Ansiklopedi._metin(a, sayfa, "Altın Yolun Efendisisin. İmtiyaz gelirin yarı yarıya fazla.")
	else:
		Ansiklopedi._metin(a, sayfa, "Kılıç çekmeden de kazanılır. Beş şart aynı anda sağlanınca zafer senindir.")
		for s in M.zafer_sartlari():
			Ansiklopedi._satir(a, sayfa, "kupa", s[0], "%d / %d" % [s[1], s[2]], Tema.YESIL if s[1] >= s[2] else Tema.YAZI)

static func _hazine(a, sayfa: VBoxContainer, d: Dictionary) -> void:
	var K = Kampanya
	var M = K.Maliye
	var don := func(m: String):
		ac(a, "gelir")
		if m != "":
			a.kisa_mesaj(m)
	Ansiklopedi._bolum(a, sayfa, "Krallık hazinesi · %d altın" % int(d["hazine"]))
	var g := _izgara(a, sayfa)
	var pay: Array = []
	for i in 3:
		if i != int(d["pay"]):
			pay.append(["%%%d ayır" % int(M.PAY[i] * 100), func(): don.call(M.pay_sec(i))])
	_kart(a, _hucre(g), Ikon.kutu("krallik", a.u * 0.7), "Vergiden pay", "Hazineye ayrılan: verginin yüzde %d payı" % int(M.PAY[int(d["pay"])] * 100) if int(d["pay"]) > 0 else "Vergi doğrudan kesene giriyor", pay)
	var v := _kart(a, _hucre(g), Ikon.kutu("altin", a.u * 0.7), "Aktarım", "Hazineden almak halk desteğini 6 azaltır",
		[["500 koy", func(): don.call(M.hazineye_koy(500))], ["500 al", func(): don.call(M.hazineden_al(500))]])
	_kucuk(a, v, "Hazine bozgunda kaybolmaz, ödenekleri karşılar.")
	for ad in M.ODENEK:
		var o: Array = M.ODENEK[ad]
		var acik: bool = M.odenek_var(ad)
		var vv := _kart(a, _hucre(g), Ikon.kutu({"lord": "ordu", "sur": "kale", "halk": "tahil"}[ad], a.u * 0.7), o[0], "%s · haftada %d altın" % ["veriliyor" if acik else "kapalı", M.odenek_bedeli(ad)],
			[["Kes" if acik else "Başlat", func(): don.call(M.odenek_degistir(ad))]])
		_kucuk(a, vv, "%s. Bedeli %s %d altın." % [o[2], o[3], o[1]])

static func _cubuk_satir(a, sayfa: VBoxContainer, ad: String, deger: int, en: int, renk: Color) -> void:
	var u: float = a.u
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.15))
	sayfa.add_child(h)
	var l := Label.new()
	l.text = ad
	l.custom_minimum_size.x = u * 5.0
	l.clip_text = true
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	h.add_child(l)
	var cub := ColorRect.new()
	cub.color = renk.darkened(0.15)
	cub.custom_minimum_size = Vector2(maxf(u * 0.06, u * 6.0 * absf(deger) / float(en)), u * 0.22)
	cub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cub)
	var d := Label.new()
	d.text = "%+d" % deger
	d.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	d.add_theme_color_override("font_color", renk)
	h.add_child(d)

## 0.65: tahtın özeti; ayrıntı ve kararlar a._taht_penceresi'nde
static func _taht(a, sayfa: VBoxContainer) -> void:
	var tk: Dictionary = Kampanya.diplomasi.get("teklif", {})
	if not tk.is_empty():
		var kz := _izgara(a, sayfa)
		var kv := _kart(a, _hucre(kz), Arma.yeni(tk["k"], a.u * 0.6), "Kapıda elçi var", Kampanya.kr(tk["k"])["ad"], [["Dinle", func(): a._teklif_penceresi()]])
		_kucuk(a, kv, "%d gün içinde yanıtla." % maxi(0, Kampanya.Diplomasi.TEKLIF_SURE - (Kampanya.gun() - int(tk["gun"]))))
	var K = Kampanya
	var T = K.Yonetim
	var d: Dictionary = T.durum()
	var g := _izgara(a, sayfa)
	var kuskun: Array = K.Soylular.lordlar().filter(func(o): return K.Soylular.bag(o["ad"]) < K.Soylular.KUSKUN)
	var v2 := _kart(a, _hucre(g), Ikon.kutu("el", a.u * 0.7), "Soylular", "%d lord · %d koltuk dolu" % [K.Soylular.lordlar().size(), K.soylular.get("koltuk", {}).size()], [["Soylular", func(): a._soylular_penceresi()]])
	if not K.soylular.get("istek", {}).is_empty():
		_kucuk(a, v2, "%s bir şey istiyor." % K.soylular["istek"]["lord"], Tema.ALTIN_ACIK)
	if not kuskun.is_empty():
		_kucuk(a, v2, "%d lord sana küskün." % kuskun.size(), Tema.KIRMIZI)
	if not d["kuruldu"]:
		var v0 := _kart(a, _hucre(g), Ikon.kutu("krallik", a.u * 0.7), "Tahtın boş", "Adını, başkentini ve yönetimini seç", [["Tahtını kur", func(): a._taht_kur()]])
		_kucuk(a, v0, "Kurana kadar krallığın yönetim etkisi olmadan sürer.")
		return
	var v := _kart(a, _hucre(g), Ikon.kutu("krallik", a.u * 0.7), T.BICIMLER[d["bicim"]]["ad"], "Başkent %s · meşruiyet %d/100" % [d["baskent"] if d["baskent"] != "" else "yok", roundi(d["mesruiyet"])], [["Taht ve kanunlar", func(): a._taht_penceresi()]])
	var I = K.Imparatorluk
	var ve := _kart(a, _hucre(g), Ikon.kutu("harita", a.u * 0.7), "İmparatorluk" if I.imparator() else "Eyaletler", "%d eyalet kurulu" % I.eyaletler().size(), [["Aç", func(): a.ImparatorlukArayuz.ac(a)]])
	if I.eyaletler().any(func(e): return int(I.eyalet(e)["talep"]) > 0):
		_kucuk(a, ve, "Bir eyalet yanıt bekliyor!", Tema.KIRMIZI)
	if T.secim_kalan() >= 0:
		_kucuk(a, v, "Seçime %d gün · gücün %d, rakibin %d" % [T.secim_kalan(), roundi(T.secim_gucu()), roundi(T.rakip_gucu())])
	elif int(d["tac"]) == 0:
		_kucuk(a, v, "Henüz taç giymedin.")

static func _krallik(a, sayfa: VBoxContainer) -> void:
	var K = Kampanya
	var u: float = a.u
	if K.oyuncu_krallik < 0:
		Ansiklopedi._metin(a, sayfa, "Hiçbir krallığa bağlı değilsin. Bir krallıkla paralı asker sözleşmesi yapabilir, biat edip lord olabilir ya da yeterli ünle bir yer ele geçirip kendi krallığını kurabilirsin.")
		var b := Button.new()
		b.text = "Krallıklar ve diplomasi"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(u * 4.0, u * 0.6)
		b.pressed.connect(a._krallik_penceresi)
		sayfa.add_child(b)
		return
	var k: int = K.oyuncu_krallik
	var kd: Dictionary = K.kr(k)
	Ansiklopedi._ust(a, sayfa, Arma.yeni(k, u * 1.3), kd["ad"], a._statu_metni(), kd["renk"].lightened(0.45))
	var topr: Array = K.yerlesimler.filter(func(y): return K.yer_krallik(y) == k)
	if K.Yonetim.kral():
		_taht(a, sayfa)
	Ansiklopedi._satir(a, sayfa, "sehir", "Topraklar", "%d şehir · %d kale · %d köy" % [topr.filter(func(y): return y["tur"] == "sehir").size(),
		topr.filter(func(y): return y["tur"] == "kale").size(), topr.filter(func(y): return y["tur"] == "koy").size()])
	Ansiklopedi._satir(a, sayfa, "kalkan", "Toplam güç", str(int(K.krallik_gucu(k))))
	if k < K.iliski.size():
		Ansiklopedi._satir(a, sayfa, "el", "İlişkin", "%+d" % int(K.iliski[k]), Tema.YESIL if int(K.iliski[k]) >= 0 else Tema.KIRMIZI)
	Ansiklopedi._bolum(a, sayfa, "Savaşlar")
	var sv: Array = K.savaslar.filter(func(s): return s[0] == k or s[1] == k)
	if sv.is_empty():
		Ansiklopedi._metin(a, sayfa, "Krallık şu an barışta.")
	for s in sv:
		var dus: int = s[1] if s[0] == k else s[0]
		var biz: float = float(s[3] if s[0] == k else s[4])
		var onlar: float = float(s[4] if s[0] == k else s[3])
		var gun_say: int = K.gun() - int(s[2])
		Ansiklopedi._satir(a, sayfa, "kilic", K.kr(dus)["ad"], "%d gündür savaşta · yorgunluk biz %d / onlar %d · güç %d / %d" % [gun_say, int(biz), int(onlar), int(K.krallik_gucu(k)), int(K.krallik_gucu(dus))],
			Tema.KIRMIZI)
	Ansiklopedi._bolum(a, sayfa, "Krallığın lordları")
	var g := _izgara(a, sayfa)
	for o in K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == k):
		var tp: Array = K.yerlesimler.filter(func(y): return y["sahip"] == o["ad"])
		var esir: bool = o.get("esir", false)
		var vv := _kart(a, _hucre(g), Arma.yeni(k, u * 0.55), o["ad"], "Esir" if esir else "%s yakınlarında" % Ansiklopedi._yakin_yer(o["konum"]),
			[["Ansiklopedi", func(): Ansiklopedi.git(a, "lord", o["ad"])]])
		_kucuk(a, vv, "%d asker · %d toprak" % [Kampanya.toplam(o["birlik"]), tp.size()])
	var b2 := Button.new()
	b2.text = "Krallıklar ve diplomasi"
	b2.focus_mode = Control.FOCUS_NONE
	b2.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b2.custom_minimum_size = Vector2(u * 4.0, u * 0.6)
	b2.pressed.connect(a._krallik_penceresi)
	sayfa.add_child(b2)
