extends RefCounted
## 0.85 demirci ocağı: tasarım, dövme, adlandırma ve eritme pencereleri.
const D := preload("res://kod/kampanya/demirci.gd")
static var _t := {"tur": "kilic", "malzeme": "demir", "denge": "dengeli", "sus": "sade"}

static func ac(a: HaritaArayuz, y: Dictionary, geri: Callable, kaydirma := 0) -> void:
	var K := Kampanya
	if not _t["malzeme"] in D.malzemeler(_t["tur"]):
		_t["malzeme"] = "demir"
	var p: Array = a._kayan_pencere("%s · Demirci ocağı" % y["ad"], 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(anahtar: String, deger: String) -> void:
		_t[anahtar] = deger
		ac(a, y, geri, sc.scroll_vertical)
	_secim(a, ic, "Ne dövülecek", D.TURLER.keys().map(func(x): return [x, D.TURLER[x][0]]), "tur", tazele)
	_secim(a, ic, "Malzeme", D.malzemeler(_t["tur"]).map(func(x): return [x, D.malzeme_adi(x) + (" (%d)" % int(D.durum()["nadir"][x]) if D.NADIR.has(x) else "")]), "malzeme", tazele)
	var stok: Dictionary = D.durum()["nadir"]
	if not stok.is_empty():
		a._bos_satir(ic, "Nadir malzemelerin: " + " · ".join(stok.keys().map(func(n): return "%s ×%d (%s)" % [D.NADIR[n][0], int(stok[n]), ", ".join(D.NADIR[n][1].map(func(x): return String(D.TURLER[x][0]).to_lower()))])))
	_secim(a, ic, "Denge", D.DENGE.keys().map(func(x): return [x, D.DENGE[x][0]]), "denge", tazele)
	a._bos_satir(ic, "Hafif: ucuz ve kolay dövülür, biraz zayıftır. Ağır: güçlüdür, ama çok malzeme ve ustalık ister.")
	_secim(a, ic, "Süs", D.SUS.keys().map(func(x): return [x, D.SUS[x][0]]), "sus", tazele)
	if D.NADIR.has(_t["malzeme"]):
		a._bos_satir(ic, D.NADIR[_t["malzeme"]][4])
	var o := D.onizleme(_t)
	var bicim := "%.2f" if float(o["iyi"]) < 2.0 else "%.0f"
	var m := D.maliyet(_t)
	var mallar: Array = m["mal"].keys().map(func(x): return "%d %s" % [int(m["mal"][x]), String(K.MALLAR[x][0]).to_lower()])
	if m["nadir"] != "":
		mallar.append("1 " + D.malzeme_adi(m["nadir"]).to_lower())
	var s := D.sanslar(_t)
	var e := D.engel(_t)
	var h: HBoxContainer = a._kart_kutusu(ic)
	a._isletme_yazisi(h, "%s: iyi iş çıkarsa %s, en kötü %s, şaheserde %s · %.1f kg\nGerekli: %s · işçilik %d altın · %d saat\nBeklenen: %s%s" % [
		"Hasar çarpanı" if float(o["iyi"]) < 2.0 else (Ceviri.sec("Dayanıklılık", "Durability") if _t["tur"] == "kalkan" else "Zırh"), bicim % o["iyi"], bicim % o["en_az"], bicim % o["en_cok"], o["agirlik"],
		", ".join(mallar), int(m["altin"]), int(D.SURE),
		", ".join(range(6).filter(func(i): return s[i] >= 0.03).map(func(i): return "%s %%%d" % [D.NITELIK[i], roundi(s[i] * 100.0)])), "\n" + e if e != "" else ""])
	a._dugme(h, "Döv", func():
		var r := D.dov(_t)
		K.kaydet()
		if r[0] != "":
			ac(a, y, geri, sc.scroll_vertical)
			a.kisa_mesaj(r[0], 3.0)
		else:
			sonuc(a, y, geri, r[1], "", 0, true)).disabled = e != ""
	# Eldeki özel eşyalar
	var ozeller: Array = K.envanter.keys().filter(D.ozel_mi) + K.kusanilan.values().filter(D.ozel_mi)
	if not ozeller.is_empty():
		ic.add_child(Tema.baslik("Dövdüklerin", a.u, 0.32))
	for id: String in ozeller:
		var k: HBoxContainer = a._kart_kutusu(ic)
		a._isletme_yazisi(k, "%s\n%s · %s" % [Esyalar.ad(id), Esyalar.aciklama(id), "kuşanılı" if K.kusanilan.values().has(id) else "envanterde"])
		a._dugme(k, "Adlandır", func(): sonuc(a, y, geri, id, "", sc.scroll_vertical))
	var metal: Array = K.envanter.keys().filter(func(id): return Esyalar.var_mi(id) and D.erit_kazanci(id) > 0)
	if not metal.is_empty():
		ic.add_child(Tema.baslik("Eritilecekler", a.u, 0.32))
	for id: String in metal:
		var k: HBoxContainer = a._kart_kutusu(ic)
		a._isletme_yazisi(k, "%s%s · %d demir çıkar" % [Esyalar.tam_ad(id), " ×%d" % int(K.envanter[id]) if int(K.envanter[id]) > 1 else "", D.erit_kazanci(id)])
		a._dugme(k, "Erit", func():
			if D.ozel_mi(id) or Esyalar.nitelik(id) > Esyalar.IYI or Esyalar.kademe(id) >= 3:
				var yer := sc.scroll_vertical
				a._pencere_ac("Eritilsin mi?", "%s bir daha geri gelmez." % Esyalar.tam_ad(id), [["Erit", func(): _erit(a, y, geri, id, yer)], ["Vazgeç", func(): ac(a, y, geri, yer)]], 10.0)
			else:
				_erit(a, y, geri, id, sc.scroll_vertical))
	a._dugme(p[3], "Geri", geri)
	a._kaydirilir(ic)

static func _erit(a: HaritaArayuz, y: Dictionary, geri: Callable, id: String, kaydirma: int) -> void:
	var h := D.erit(id)
	Kampanya.kaydet()
	ac(a, y, geri, kaydirma)
	a.kisa_mesaj(h if h != "" else "Demir yüküne eklendi", 2.5)

static func _secim(a: HaritaArayuz, ic: Control, baslik: String, l: Array, anahtar: String, tazele: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(a.u * 0.12))
	ic.add_child(h)
	var ad := Label.new()
	ad.text = baslik
	ad.custom_minimum_size.x = a.u * 2.0
	ad.add_theme_font_size_override("font_size", Tema.boy(a.u * 0.27))
	ad.add_theme_color_override("font_color", Tema.SOLUK)
	h.add_child(ad)
	var f := HFlowContainer.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_theme_constant_override("h_separation", int(a.u * 0.08))
	f.add_theme_constant_override("v_separation", int(a.u * 0.06))
	h.add_child(f)
	for x in l:
		var b := Button.new()
		b.text = x[1]
		b.toggle_mode = true
		b.button_pressed = _t[anahtar] == x[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, a.u * 0.6)
		b.add_theme_font_size_override("font_size", Tema.boy(a.u * 0.24))
		b.pressed.connect(func(): tazele.call(anahtar, x[0]))
		f.add_child(b)

## Dövülen eşyanın tanıtımı ve ad verme.
static func sonuc(a: HaritaArayuz, y: Dictionary, geri: Callable, id: String, oneri := "", kaydirma := 0, yeni := false) -> void:
	var x := D.kayit(id)
	if x.is_empty():
		ac(a, y, geri, kaydirma)
		return
	var p: Array = a._kayan_pencere(D.NITELIK[x["nitelik"]], 11.0, 0)
	var ic: VBoxContainer = p[1]
	var l := Label.new()
	l.text = x["ad"]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(a.u * 0.55))
	l.add_theme_color_override("font_color", D.NITELIK_RENK[x["nitelik"]])
	ic.add_child(l)
	a._bos_satir(ic, "%s · %.1f kg\n%s" % [Esyalar.aciklama(id), Esyalar.agirlik(id), ["Usta yüzünü buruşturdu, bir şey demedi.", "İş görür. Türküsü yazılmaz.", "Usta başparmağıyla ağzını yokladı, başını salladı.", "Usta kendi mührünü vurmak istedi.", "Ocağın başındaki herkes işini bıraktı, baktı.", "Usta uzun süre sustu. Sonra önlüğünü çıkarıp astı."][x["nitelik"]]])
	var giris := AdGiris.new()
	giris.soru = "Eşyanın adı"
	giris.text = oneri if oneri != "" else x["ad"]
	giris.max_length = D.AZAMI_AD
	giris.custom_minimum_size = Vector2(a.u * 6.0, a.u * 0.8)
	giris.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.add_child(giris)
	a._dugme(p[3], "Ad öner", func(): sonuc(a, y, geri, id, D.ad_oner(id), kaydirma, yeni))
	a._dugme(p[3], "Adı ver", func():
		var h := D.adlandir(id, giris.text)
		if h != "":
			a.kisa_mesaj(h, 2.5)
			return
		Kampanya.kaydet()
		ac(a, y, geri, kaydirma)
		a.kisa_mesaj(("%s ocaktan çıktı" if yeni else "Yeni adı: %s") % Esyalar.ad(id), 2.5))
	a._dugme(p[3], "Böyle kalsın", func(): ac(a, y, geri, kaydirma))
