class_name HaritaArayuz
extends Control
## Kampanya haritasının ekran arayüzü: üst bilgi çubuğu, düğmeler, haber akışı
## ve pencereler (başlangıç seçimi, karşılaşma, yerleşim, sonuç).

var u := 72.0
var _ust: Label
var _durum: Dictionary = {}
var _durum_panel: PanelContainer
var _karakter_dugme: Button
var _haber: Label
var _bekle_dugme: Button
var _pencere: Control
var _mesaj: Label
var _mesaj_sure := 0.0
var _tema: Theme

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	u = get_viewport().get_visible_rect().size.y / 10.0
	_tema = Theme.new()
	_tema.default_font_size = int(u * 0.38)
	var kutu := StyleBoxFlat.new()
	kutu.bg_color = Color(0.12, 0.1, 0.08, 0.92)
	kutu.border_color = Color(0.75, 0.62, 0.38)
	kutu.set_border_width_all(2)
	kutu.set_corner_radius_all(6)
	kutu.set_content_margin_all(u * 0.25)
	_tema.set_stylebox("panel", "PanelContainer", kutu)
	for durum in ["normal", "hover", "pressed", "focus"]:
		var d := StyleBoxFlat.new()
		d.bg_color = Color(0.3, 0.22, 0.14, 0.95) if durum != "pressed" else Color(0.5, 0.36, 0.2, 0.95)
		d.border_color = Color(0.85, 0.7, 0.42)
		d.set_border_width_all(2)
		d.set_corner_radius_all(5)
		d.set_content_margin_all(u * 0.14)
		_tema.set_stylebox(durum, "Button", d)
	theme = _tema

	_ust = Label.new()
	_ust.position = Vector2(u * 0.2, u * 0.12)
	_ust.add_theme_font_size_override("font_size", int(u * 0.34))
	_ust.add_theme_color_override("font_outline_color", Color.BLACK)
	_ust.add_theme_constant_override("outline_size", int(u * 0.08))
	add_child(_ust)
	_haber = Label.new()
	_haber.position = Vector2(u * 0.2, get_viewport().get_visible_rect().size.y - u * 0.75)
	_haber.add_theme_font_size_override("font_size", int(u * 0.27))
	_haber.add_theme_color_override("font_outline_color", Color.BLACK)
	_haber.add_theme_constant_override("outline_size", int(u * 0.07))
	_haber.modulate = Color(1, 0.95, 0.8)
	add_child(_haber)
	_mesaj = Label.new()
	_mesaj.anchor_right = 1.0
	_mesaj.offset_top = u * 1.4
	_mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mesaj.add_theme_font_size_override("font_size", int(u * 0.3))
	_mesaj.add_theme_color_override("font_outline_color", Color.BLACK)
	_mesaj.add_theme_constant_override("outline_size", int(u * 0.09))
	add_child(_mesaj)

	_durum_paneli()
	var sag := VBoxContainer.new()
	sag.anchor_left = 1.0
	sag.anchor_right = 1.0
	sag.offset_left = -u * 2.9
	sag.offset_right = -u * 0.2
	sag.offset_top = u * 0.15
	sag.add_theme_constant_override("separation", int(u * 0.12))
	add_child(sag)
	_bekle_dugme = _dugme(sag, "Bekle", _bekle)
	_dugme(sag, "Ordum", func(): HaritaSahne.ornek.ordumu_goster())
	_karakter_dugme = _dugme(sag, "Karakter", karakter_penceresi)
	_dugme(sag, "Ordu bilgisi", _ordu_penceresi)
	_dugme(sag, "Krallıklar", _krallik_penceresi)
	_dugme(sag, "Ayarlar", func(): AyarMenusu.ac(get_parent()))
	_dugme(sag, "Ana menü", func():
		Kampanya.kaydet()
		get_tree().change_scene_to_file("res://sahneler/ana.tscn"))

## Sağ alt: altın, asker, can, moral, yiyecek simgeli durum çubuğu.
func _durum_paneli() -> void:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.07, 0.05, 0.82)
	st.border_color = Color(0.75, 0.62, 0.38)
	st.set_border_width_all(2)
	st.set_corner_radius_all(int(u * 0.25))
	st.content_margin_left = u * 0.25
	st.content_margin_right = u * 0.25
	st.content_margin_top = u * 0.1
	st.content_margin_bottom = u * 0.1
	p.add_theme_stylebox_override("panel", st)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -u * 0.2
	p.offset_bottom = -u * 0.2
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	_durum_panel = p
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.32))
	p.add_child(h)
	for ad: String in ["altin", "asker", "can", "moral", "yiyecek"]:
		var k := VBoxContainer.new()
		k.add_theme_constant_override("separation", 0)
		h.add_child(k)
		var ust := HBoxContainer.new()
		ust.add_theme_constant_override("separation", int(u * 0.08))
		k.add_child(ust)
		ust.add_child(Ikon.kutu(ad, u * 0.5))
		var l := Label.new()
		l.add_theme_font_size_override("font_size", int(u * 0.36))
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", int(u * 0.06))
		ust.add_child(l)
		var alt := Label.new()
		alt.add_theme_font_size_override("font_size", int(u * 0.22))
		alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		alt.modulate = Color(0.85, 0.8, 0.7)
		k.add_child(alt)
		_durum[ad] = [l, alt]

func _durum_yaz(ad: String, deger: String, alt: String, uyari := false) -> void:
	var l: Label = _durum[ad][0]
	l.text = deger
	l.modulate = Color(1, 0.55, 0.5) if uyari else Color.WHITE
	(_durum[ad][1] as Label).text = alt

func _dugme(ebeveyn: Control, metin: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(0, u * 0.8)
	b.pressed.connect(f)
	b.focus_mode = Control.FOCUS_NONE
	ebeveyn.add_child(b)
	return b

func _process(delta: float) -> void:
	var K = Kampanya
	if K.aktif and not K.ordular.is_empty():
		var o: Dictionary = K.oyuncu()
		var b: Dictionary = o["birlik"]
		var saat := int(fmod(K.saat, 24.0))
		var kim := _statu_metni()
		var net: int = K.gunluk_gelir() - K.gunluk_maas()
		_ust.text = "Gün %d · %02d:00  ·  %s  ·  Yük: %d/%d" % [K.gun(), saat, kim, K.yuk_agirligi(o), K.kapasite(o)]
		_durum_yaz("altin", str(K.altin), "%s%d/gün" % ["+" if net >= 0 else "", net], K.altin < 50)
		_durum_yaz("asker", str(Kampanya.toplam(b)), "en çok %d" % K.ordu_siniri())
		_durum_yaz("can", "%%%d" % int(K.can_yuzde), "can", K.can_yuzde < 40)
		_durum_yaz("moral", str(int(K.moral)), "moral", K.moral < 30)
		_durum_yaz("yiyecek", str(K.yiyecek_gunu()), "günlük yemek", K.yiyecek_gunu() < 2)
		_haber.text = "\n".join(K.olaylar.slice(0, 2))
		_haber.position.y = get_viewport().get_visible_rect().size.y - u * (0.4 + 0.4 * mini(2, K.olaylar.size()))
		var h := HaritaSahne.ornek
		_bekle_dugme.text = "Durdur" if h.bekliyor else "Bekle"
		h.duraklat = pencere_acik() or AyarMenusu.acik
	_ust.visible = K.aktif
	_durum_panel.visible = K.aktif
	_karakter_dugme.text = "Karakter (+%d)" % K.bos_puan if K.bos_puan > 0 else "Karakter"
	if _mesaj_sure > 0.0:
		_mesaj_sure -= delta
		_mesaj.modulate.a = clampf(_mesaj_sure, 0.0, 1.0)

func _bekle() -> void:
	var h := HaritaSahne.ornek
	h.bekliyor = not h.bekliyor
	if h.bekliyor:
		Kampanya.oyuncu()["yol"] = PackedVector2Array()

func kisa_mesaj(m: String) -> void:
	_mesaj.text = m
	_mesaj_sure = 2.0

func pencere_acik() -> bool:
	return _pencere != null

func _pencere_kapat() -> void:
	if _pencere != null:
		_pencere.queue_free()
		_pencere = null

## Ortada başlık, metin ve düğmelerden oluşan pencere
func _pencere_ac(baslik: String, metin: String, dugmeler: Array, genislik := 10.0) -> VBoxContainer:
	_pencere_kapat()
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.45)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	_pencere = perde
	var merkez := CenterContainer.new()
	merkez.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perde.add_child(merkez)
	var p := PanelContainer.new()
	merkez.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(u * genislik, 0)
	v.add_theme_constant_override("separation", int(u * 0.14))
	p.add_child(v)
	if baslik != "":
		var l := Label.new()
		l.text = baslik
		l.add_theme_font_size_override("font_size", int(u * 0.5))
		l.add_theme_color_override("font_color", Color(1, 0.86, 0.55))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if metin != "":
		var l := Label.new()
		l.text = metin
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if not dugmeler.is_empty():
		var h := HFlowContainer.new()
		h.alignment = FlowContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("h_separation", int(u * 0.18))
		h.add_theme_constant_override("v_separation", int(u * 0.12))
		v.add_child(h)
		for d in dugmeler:
			var b := _dugme(h, d[0], d[1])
			b.custom_minimum_size.x = u * 2.8
	return v

func bilgi_goster(metin: String) -> void:
	_pencere_ac("", metin, [["Tamam", _pencere_kapat]])

static func birlik_metni(b: Dictionary) -> String:
	var parca := []
	for k in ["piyade", "okcu", "suvari", "atli_okcu"]:
		if int(b[k]) > 0:
			parca.append("%d %s" % [b[k], Kampanya.TUR_ADI[k].to_lower()])
	return ", ".join(parca) if not parca.is_empty() else "kimse kalmadı"

func _guc_metni(o: Dictionary, d: Dictionary, carpan := 1.0) -> String:
	var g: float = Kampanya.guc(o)
	var gd: float = Kampanya.guc(d) * carpan
	var r := gd / maxf(g, 0.1)
	if r < 0.6: return "Onlar senden çok zayıf."
	if r < 0.9: return "Onlar senden biraz zayıf."
	if r < 1.15: return "Güçler denk."
	if r < 1.6: return "Onlar senden güçlü!"
	return "Onlar senden çok daha güçlü!"

func karsilasma_ac(d: Dictionary) -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var kim: String = d["ad"]
	if d["krallik"] >= 0:
		kim += " (%s)" % K.kr(d["krallik"])["ad"]
	var metin := "%s\n%d asker: %s\n\nSenin ordun: %d asker\n%s\n\nSavaş alanı: %s" % [
		kim, Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"]), Kampanya.toplam(o["birlik"]),
		_guc_metni(o, d), _biyom_adi(K.biyom(o["konum"].x, o["konum"].y))]
	var h := HaritaSahne.ornek
	_pencere_ac("Karşılaşma!", metin, [
		["Savaş (kendin)", func(): _pencere_kapat(); h.savas_sec(d, "kendin")],
		["Otomatik çöz", func(): _pencere_kapat(); h.savas_sec(d, "otomatik")],
		["Kaç", func(): _pencere_kapat(); h.savas_sec(d, "kac")],
	] + ([["Konuş", func(): _krallik_gorusme(d["krallik"], d)]] if d["tur"] == "lord" and (K.statu == "kral" or K.statu == "bagimsiz") else []), 12.0)

static func _biyom_adi(b: String) -> String:
	return {"ova": "ova", "orman": "orman", "bozkir": "bozkır", "col": "çöl", "kar": "karlı dağ", "volkan": "volkanik kül toprağı", "kiyi": "soğuk kıyı", "dag": "dağlık"}.get(b, b)

func ordu_bilgisi(d: Dictionary) -> void:
	var K = Kampanya
	var kim := "Bağımsız"
	if d["krallik"] >= 0:
		kim = K.kr(d["krallik"])["ad"]
	if d["tur"] == "kervan":
		var hedef: String = d.get("hedef_yer", "?")
		_pencere_ac(d["ad"], "Senin kervanın · %d koruma\nSermaye: %d altın · Yük değeri: ~%d altın\nŞimdiye kadar getirdiği kâr: %d altın\nHedef: %s" % [
			Kampanya.toplam(d["birlik"]), int(d["sermaye"]), K.yuk_degeri(d), int(d.get("kar", 0)), hedef], [["Tamam", _pencere_kapat]])
		return
	var dugmeler := [["Tamam", _pencere_kapat]]
	var ek := ""
	if d["tur"] == "lord" and d["krallik"] == K.OYUNCU_K:
		_lord_emir_penceresi(d)
		return
	if d["tur"] == "lord":
		ek = "\nKrallığınla ilişkin: %d" % int(K.iliski[d["krallik"]])
		dugmeler.append(["Konuş", func(): _krallik_gorusme(d["krallik"], d)])
		if K.statu == "bagimsiz":
			dugmeler.append(["Saldır (savaş açar)", func():
				K.savas_ilan_et(d["krallik"])
				_pencere_kapat()
				HaritaSahne.ornek.ordu_kovala(d)])
	_pencere_ac(d["ad"], "%s\n%d asker: %s%s\n\nSana karşı dostça davranıyorlar." % [kim, Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"]), ek], dugmeler)

func yerlesim_ac(y: Dictionary) -> void:
	var K = Kampanya
	var kr: Dictionary = K.kr(y["krallik"])
	var tur: String = {"sehir": "Şehir", "kale": "Kale", "koy": "Köy"}[y["tur"]]
	var metin: String = "%s · %s krallığı\nSahibi: %s\n%s" % [tur, kr["ad"], y["sahip"], kr["tarif"]]
	var dusman: bool = K.oyuncuya_dusman(y["krallik"])
	var dugmeler := [["Ayrıl", _pencere_kapat]]
	var koyde_haydut: bool = K.statu == "haydut" and y["tur"] == "koy"
	if dusman and not koyde_haydut:
		metin += "\n\nBurası düşman toprağı. Burada asker ya da yiyecek bulamazsın."
		if K.kusatilabilir(y):
			metin += "\nGarnizon: %d asker (%s)" % [Kampanya.toplam(K.garnizon(y)), birlik_metni(K.garnizon(y))]
			dugmeler.append(["Kuşat", func(): _kusatma_penceresi(y)])
	else:
		if y["tur"] != "koy":
			metin += "\nGarnizon: %d asker" % Kampanya.toplam(K.garnizon(y))
		if y.has("atolye"):
			metin += "\nAtölyen: %s%s" % [K.ATOLYELER[y["atolye"]][0], " (savaş yüzünden kapalı)" if K.atolye_kapali(y) else ""]
		metin += "\n\nGönüllüler: %s" % birlik_metni(y["gonullu"])
		if K.pazar_var(y) and K.baslangic != "haydut":
			dugmeler.append(["Pazar", func(): _pazar_penceresi(y)])
		if y["tur"] == "sehir":
			dugmeler.append(["Taverna", func(): _taverna_penceresi(y)])
			dugmeler.append(["Silahçı", func(): _ekipman_penceresi(y)])
		if K.turnuva_var_mi(y):
			metin += "\n\nŞehirde turnuva var! (%d. güne kadar)" % int(K.turnuvalar[y["ad"]])
			dugmeler.append(["Turnuva", func(): _turnuva_penceresi(y)])
		if y["tur"] == "sehir" and K.baslangic != "haydut":
			dugmeler.append(["Atölye", func(): _atolye_penceresi(y)])
			dugmeler.append(["Kervan kur (%d altın)" % K.KERVAN_FIYATI, func():
				var hata: String = K.kervan_kur(y)
				kisa_mesaj(hata if hata != "" else "Kervanın yola çıktı! Kârı kendiliğinden sana gelecek.")
				yerlesim_ac(y)])
		dugmeler.append(["Asker topla", func(): _asker_penceresi(y)])
		var f: int = K.yiyecek_fiyati(y, 5)
		dugmeler.append(["Yiyecek al (5 gün, %d altın)" % f, func():
			var hata: String = K.yiyecek_al(y, 5)
			kisa_mesaj(hata if hata != "" else "5 günlük yiyecek alındı")
			yerlesim_ac(y)])
	dugmeler.append(["Bir gün bekle", func():
		_pencere_kapat()
		K.saat_ekle(24.0)
		kisa_mesaj("Bir gün dinlendin")])
	_pencere_ac(y["ad"], metin, dugmeler, 13.0)

func _kusatma_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var g: Dictionary = K.garnizon_ordusu(y)
	var metin := "Ordun surların önünde kamp kurdu. Merdivenler ve koçbaşı bir günde hazır olur.\n\nGarnizon: %d asker: %s\nSenin ordun: %d asker\n%s\n(Surlar savunmaya büyük üstünlük sağlar.)" % [
		Kampanya.toplam(g["birlik"]), birlik_metni(g["birlik"]), Kampanya.toplam(o["birlik"]), _guc_metni(o, {"birlik": g["birlik"], "tur": "garnizon", "krallik": g["krallik"]}, K.SUR_CARPANI)]
	var h := HaritaSahne.ornek
	_pencere_ac("%s kuşatması" % y["ad"], metin, [
		["Bir gün hazırlan ve saldır (kendin)", func():
			_pencere_kapat()
			K.saat_ekle(24.0)
			h.kusatma_sec(y, "kendin")],
		["Bir gün hazırlan, otomatik çöz", func():
			_pencere_kapat()
			K.saat_ekle(24.0)
			h.kusatma_sec(y, "otomatik")],
		["Vazgeç", _pencere_kapat],
	], 13.0)

func _pazar_penceresi(y: Dictionary, kaydirma := 0) -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	K.pazar_hazirla(y)
	var sehir: bool = K.satilabilir(y)
	var bilgi := "Altın: %d  ·  Yük: %d/%d  ·  Katır: %d" % [K.altin, K.yuk_agirligi(o), K.kapasite(o), int(o.get("katir", 0))]
	if not sehir:
		bilgi += "\nKöyde yalnız yerel ürünler alınır; satmak için şehre git."
	var v := _pencere_ac("%s — Pazar" % y["ad"], bilgi, [], 15.5)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(u * 15.0, u * 5.8)
	v.add_child(sc)
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", int(u * 0.22))
	g.add_theme_constant_override("v_separation", int(u * 0.06))
	sc.add_child(g)
	for baslik in ["Mal", "Sende", "Al", "Sat", "", "", ""]:
		var l := Label.new()
		l.text = baslik
		l.modulate = Color(1, 0.85, 0.55)
		g.add_child(l)
	var yk: Dictionary = K.yuk(o)
	for m in K.MALLAR:
		var sende := int(yk.get(m, 0))
		var alinir: bool = K.alinabilir(y, m)
		if not sehir and not y["uretim"].has(m) and sende == 0:
			continue
		var satir := HBoxContainer.new()
		satir.add_theme_constant_override("separation", int(u * 0.15))
		g.add_child(satir)
		var cerceve := PanelContainer.new()
		var cz := StyleBoxFlat.new()
		cz.bg_color = Color(0, 0, 0, 0.35)
		cz.set_corner_radius_all(int(u * 0.12))
		cz.set_content_margin_all(u * 0.05)
		cerceve.add_theme_stylebox_override("panel", cz)
		cerceve.add_child(Ikon.kutu(m, u * 0.62))
		satir.add_child(cerceve)
		var ad := Label.new()
		ad.text = K.MALLAR[m][0] + (" ★" if y["uretim"].has(m) else "")
		ad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		satir.add_child(ad)
		var s := Label.new()
		s.text = str(sende)
		g.add_child(s)
		var oran: float = K.fiyat(y, m) / float(K.MALLAR[m][1])
		var renk := Color(0.6, 1, 0.6) if oran < 0.85 else (Color(1, 0.6, 0.55) if oran > 1.25 else Color.WHITE)
		var af := Label.new()
		af.text = str(K.alis_fiyati(y, m)) if alinir else "—"
		af.modulate = renk
		g.add_child(af)
		var sf := Label.new()
		sf.text = str(K.satis_fiyati(y, m)) if sehir else "—"
		sf.modulate = renk
		g.add_child(sf)
		var mal: String = m
		var islem := func(f: Callable):
			var hata: String = f.call()
			if hata != "":
				kisa_mesaj(hata)
			_pazar_penceresi(y, sc.scroll_vertical)
		var b1 := _dugme(g, "Al", func(): islem.call(func(): return K.mal_al(y, mal, 1)))
		b1.disabled = not alinir
		var b2 := _dugme(g, "Al 5", func(): islem.call(func(): return K.mal_al(y, mal, 5)))
		b2.disabled = not alinir
		var b3 := _dugme(g, "Sat hepsi", func(): islem.call(func(): return K.mal_sat(y, mal, sende)))
		b3.disabled = not sehir or sende == 0
	sc.set_deferred("scroll_vertical", kaydirma)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Katır al (%d altın, +12 yük)" % K.KATIR_FIYATI, func():
		var hata: String = K.katir_al()
		if hata != "":
			kisa_mesaj(hata)
		_pazar_penceresi(y, sc.scroll_vertical))
	_dugme(alt, "Geri", func(): yerlesim_ac(y))
	var not_ := Label.new()
	not_.text = "★ burada üretilir (ucuz). Yeşil fiyat ucuz, kırmızı pahalı. Çok alırsan fiyat yükselir, çok satarsan düşer."
	not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_.add_theme_font_size_override("font_size", int(u * 0.27))
	v.add_child(not_)

func _atolye_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	K.pazar_hazirla(y)
	if y.has("atolye"):
		var tur: String = y["atolye"]
		var a: Array = K.ATOLYELER[tur]
		var durum: String = "Savaş yüzünden kapalı." if K.atolye_kapali(y) else "Bugünkü fiyatlarla günlük kâr: ~%d altın" % maxi(0, K.atolye_kar(y, tur))
		_pencere_ac("%s — %s" % [y["ad"], a[0]], "%s üretir%s.\n%s\n\nSatarsan %d altın alırsın." % [
			K.MALLAR[a[2]][0], (" (" + K.MALLAR[a[1]][0] + " kullanır)") if a[1] != "" else "", durum, int(a[3] * 0.6)], [
			["Atölyeyi sat", func():
				K.atolye_sat(y)
				kisa_mesaj("Atölye satıldı")
				yerlesim_ac(y)],
			["Geri", func(): yerlesim_ac(y)]], 12.0)
		return
	var v := _pencere_ac("%s — Atölye kur" % y["ad"], "Altın: %d  ·  Atölyelerin: %d/%d\nAtölye her gün girdisini pazardan alır, ürününü satar; kâr sana gelir. Kâr bu şehrin fiyatlarına bağlıdır." % [
		K.altin, K.atolye_sayisi(), K.AZAMI_ATOLYE], [], 14.0)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", int(u * 0.3))
	v.add_child(g)
	for baslik in ["Atölye", "Üretim", "Günlük kâr", ""]:
		var l := Label.new()
		l.text = baslik
		l.modulate = Color(1, 0.85, 0.55)
		g.add_child(l)
	for t in K.ATOLYELER:
		var a: Array = K.ATOLYELER[t]
		var kar: int = K.atolye_kar(y, t)
		for metin in [a[0], ("%s → %s" % [K.MALLAR[a[1]][0], K.MALLAR[a[2]][0]]) if a[1] != "" else K.MALLAR[a[2]][0], "~%d" % kar]:
			var l := Label.new()
			l.text = metin
			if metin == "~%d" % kar:
				l.modulate = Color(0.6, 1, 0.6) if kar > 40 else (Color(1, 0.6, 0.55) if kar <= 0 else Color.WHITE)
			g.add_child(l)
		var tur: String = t
		_dugme(g, "Kur (%d)" % a[3], func():
			var hata: String = K.atolye_kur(y, tur)
			kisa_mesaj(hata if hata != "" else "Atölye kuruldu!")
			if hata == "":
				yerlesim_ac(y)
			else:
				_atolye_penceresi(y))
	_dugme(v, "Geri", func(): yerlesim_ac(y))

func _asker_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	var kademe: String = K.KADEME_ADI[K.gonullu_kademe(y)]
	var v := _pencere_ac("%s — Asker topla" % y["ad"], "Altın: %d  ·  Ordun: %d/%d asker  ·  Gönüllüler %s kademesinde" % [
		K.altin, Kampanya.toplam(K.oyuncu()["birlik"]), K.ordu_siniri(), kademe.to_lower()], [], 11.0)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", int(u * 0.3))
	v.add_child(g)
	var var_mi := false
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		var n := int(y["gonullu"][t])
		if n <= 0:
			continue
		var_mi = true
		var l := Label.new()
		l.text = "%s: %d gönüllü" % [K.TUR_ADI[t], n]
		g.add_child(l)
		var f := Label.new()
		f.text = "%d altın / kişi" % K.gonullu_fiyat(y, t)
		g.add_child(f)
		var tur: String = t
		_dugme(g, "Al", func():
			var hata: String = K.asker_al(y, tur)
			if hata != "":
				kisa_mesaj(hata)
			_asker_penceresi(y))
	if not var_mi:
		var l := Label.new()
		l.text = "Şu an gönüllü yok. Birkaç gün sonra tekrar gel."
		v.add_child(l)
	_dugme(v, "Geri", func(): yerlesim_ac(y))

func _ordu_penceresi() -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var savas := []
	for k in K.krallik_sayisi():
		if K.oyuncuya_dusman(k):
			savas.append(K.kr(k)["ad"])
	K.kademe_esitle(o)
	var metin: String = "%d/%d asker · %d altın · Ün: %d · Moral: %d\nGünlük maaş: %d altın · Gelir: %d altın · Yiyecek: %d gün\n" % [
		Kampanya.toplam(o["birlik"]), K.ordu_siniri(), K.altin, K.un, int(K.moral), K.gunluk_maas(), K.gunluk_gelir(), K.yiyecek_gunu()]
	if K.statu == "haydut":
		metin += "Bütün krallıklar sana düşman."
	elif savas.is_empty():
		metin += "Yalnız haydutlarla savaştasın."
	else:
		metin += "Savaştığın krallıklar: " + ", ".join(savas)
	var v := _pencere_ac("Ordun", metin, [], 14.0)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", int(u * 0.25))
	g.add_theme_constant_override("v_separation", int(u * 0.08))
	v.add_child(g)
	for baslik in ["Tür", "Acemi · Asker · Elit", "Tecrübe", "", ""]:
		var l := Label.new()
		l.text = baslik
		l.modulate = Color(1, 0.85, 0.55)
		g.add_child(l)
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		var k: Array = o["kademe"][t]
		if k[0] + k[1] + k[2] == 0:
			continue
		for metin2 in [K.TUR_ADI[t], "%d · %d · %d" % [k[0], k[1], k[2]], "%d" % int(o["tecrube"][t])]:
			var l := Label.new()
			l.text = metin2
			g.add_child(l)
		for kd in 2:
			var tur: String = t
			var kademe: int = kd
			var b := _dugme(g, "%s→%s (%d altın)" % [K.KADEME_ADI[kd], K.KADEME_ADI[kd + 1], K.YUKSELTME[kd][1]], func():
				K.yukselt(o, tur, kademe)
				_ordu_penceresi())
			b.disabled = not K.yukseltilebilir(o, t, kd)
			b.add_theme_font_size_override("font_size", int(u * 0.3))
	var not_ := Label.new()
	not_.text = "Yükseltmek için o türün tecrübesi gerekir (acemi→asker %d, asker→elit %d). Askerler savaş kazandıkça tecrübe kazanır." % [K.YUKSELTME[0][0], K.YUKSELTME[1][0]]
	not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_.add_theme_font_size_override("font_size", int(u * 0.27))
	v.add_child(not_)
	_dugme(v, "Tamam", _pencere_kapat)

# ---------------------------------------------------------------- diplomasi

func _statu_metni() -> String:
	var K = Kampanya
	match K.statu:
		"parali": return "%s paralı askeri" % K.kr(K.oyuncu_krallik)["ad"]
		"vasal": return "%s lordu" % K.kr(K.oyuncu_krallik)["ad"]
		"kral": return "%s hükümdarı" % K.kr(K.oyuncu_krallik)["ad"]
		"haydut": return "Haydut reisi"
	return "Kervan tüccarı" if K.baslangic == "tuccar" else "Bağımsız"

func _taverna_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	K.yoldas_hazirla(y)
	var ad: String = y.get("yoldas", "")
	var metin := "Yoldaşların: %d/%d" % [K.yoldaslar.size(), K.AZAMI_YOLDAS]
	var dugmeler := []
	if ad == "":
		metin += "\n\nBugün tavernada işine yarayacak kimse yok. Birkaç gün sonra tekrar uğra."
	else:
		metin += "\n\n%s bir köşede oturuyor: \"Kılıcım satılık. %d altına seninle yola çıkarım.\"\nYoldaşlar ileride kendi krallığında lord olabilir." % [ad, K.YOLDAS_FIYATI]
		dugmeler.append(["%s'i al (%d altın)" % [ad, K.YOLDAS_FIYATI], func():
			var h: String = K.yoldas_al(y)
			kisa_mesaj(h if h != "" else "%s sana katıldı!" % ad)
			_taverna_penceresi(y)])
	dugmeler.append(["Geri", func(): yerlesim_ac(y)])
	_pencere_ac("%s — Taverna" % y["ad"], metin, dugmeler, 12.0)

func _lordlar_penceresi() -> void:
	var K = Kampanya
	var metin := ""
	if K.statu != "kral":
		metin = "Lord atamak için kendi krallığın olmalı. Şimdilik yoldaşların seninle yolculuk ediyor."
	var v := _pencere_ac("Lordlar ve yoldaşlar", metin, [], 14.0)
	var bos: Array = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["krallik"] == K.OYUNCU_K)
	var baslik := Label.new()
	baslik.text = "Yoldaşlar (%d/%d)" % [K.yoldaslar.size(), K.AZAMI_YOLDAS]
	baslik.modulate = Color(1, 0.85, 0.55)
	v.add_child(baslik)
	if K.yoldaslar.is_empty():
		var l := Label.new()
		l.text = "Yoldaşın yok. Şehir tavernalarında bulabilirsin."
		v.add_child(l)
	for i in K.yoldaslar.size():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", int(u * 0.3))
		v.add_child(h)
		var l := Label.new()
		l.text = K.yoldaslar[i]["ad"]
		l.custom_minimum_size.x = u * 5.0
		h.add_child(l)
		var idx: int = i
		var b := _dugme(h, ("Lord yap: %s'i ver" % bos[0]["ad"]) if not bos.is_empty() else "Lord yap (verecek toprak yok)", func():
			var hata: String = K.lord_yap(idx, bos[0])
			kisa_mesaj(hata if hata != "" else "Yeni lordun yemin etti!")
			HaritaSahne.ornek._yerlesimleri_yenile()
			_lordlar_penceresi())
		b.disabled = K.statu != "kral" or bos.is_empty()
	var baslik2 := Label.new()
	baslik2.text = "Krallığının lordları"
	baslik2.modulate = Color(1, 0.85, 0.55)
	v.add_child(baslik2)
	var lordlar: Array = K.lordlarim()
	if lordlar.is_empty():
		var l := Label.new()
		l.text = "Henüz lordun yok. Yoldaşına toprak ver, esirleri ya da başka krallıkların lordlarını ikna et."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	for d in lordlar:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", int(u * 0.3))
		v.add_child(h)
		var l := Label.new()
		l.text = "%s · %d asker · %s" % [d["ad"], Kampanya.toplam(d["birlik"]), _emir_adi(d)]
		l.custom_minimum_size.x = u * 8.5
		h.add_child(l)
		var lord: Dictionary = d
		var b := _dugme(h, "Emir ver", func(): _lord_emir_penceresi(lord))
		b.disabled = lord.get("durum", "") == "yenik"
	_dugme(v, "Geri", _krallik_penceresi)

func _emir_adi(d: Dictionary) -> String:
	if d.get("durum", "") == "yenik":
		return "yaralı, toparlanıyor"
	var e: String = d.get("emir", "serbest")
	if e == "takip": return "seni takip ediyor"
	if e.begins_with("koru:"): return "%s'i koruyor" % e.substr(5)
	if d.get("durum", "") == "kusat": return "%s'i kuşatıyor" % d.get("hedef_yer", "")
	return "kendi kararıyla"

func _lord_emir_penceresi(d: Dictionary) -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var metin := "Senin lordun · %d asker: %s\nŞu an: %s" % [Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"]), _emir_adi(d)]
	var dugmeler := []
	var tamam := func(m: String):
		kisa_mesaj(m)
		d["yol"] = PackedVector2Array()
		d["bekle"] = 0.0
		_pencere_kapat()
	dugmeler.append(["Beni takip et", func():
		d["emir"] = "takip"
		d["durum"] = "gez"
		tamam.call("%s seni takip ediyor" % d["ad"])])
	# En yakın kendi toprağımız
	var en := {}
	for y in K.yerlesimler:
		if y["krallik"] == K.OYUNCU_K and (en.is_empty() or (y["konum"] as Vector2).distance_to(o["konum"]) < (en["konum"] as Vector2).distance_to(o["konum"])):
			en = y
	if not en.is_empty():
		dugmeler.append(["%s'i koru" % en["ad"], func():
			d["emir"] = "koru:" + en["ad"]
			d["durum"] = "gez"
			tamam.call("%s, %s'i koruyacak" % [d["ad"], en["ad"]])])
	# Sana en yakın düşman kalesi/şehri
	var hedef := {}
	for y in K.yerlesimler:
		if y["tur"] == "koy" or not K.savasta(K.OYUNCU_K, y["krallik"]):
			continue
		if hedef.is_empty() or (y["konum"] as Vector2).distance_to(o["konum"]) < (hedef["konum"] as Vector2).distance_to(o["konum"]):
			hedef = y
	if not hedef.is_empty():
		dugmeler.append(["%s'i kuşat" % hedef["ad"], func():
			d["emir"] = "kusat:" + hedef["ad"]
			d["durum"] = "gez"
			tamam.call("%s, %s'e yürüyor" % [d["ad"], hedef["ad"]])])
	dugmeler.append(["Kendi kararına bırak", func():
		d["emir"] = "serbest"
		d["durum"] = "bekle"
		tamam.call("%s kendi kararını verecek" % d["ad"])])
	dugmeler.append(["Kapat", _pencere_kapat])
	_pencere_ac(d["ad"], metin, dugmeler, 13.0)

func _esir_penceresi() -> void:
	var K = Kampanya
	var liste: Array = K.esirler()
	var v := _pencere_ac("Esirler", "Yendiğin lordlar esir düşer. Serbest bırakmak ilişkini iyileştirir, fidye altın getirir.\nKendi krallığın varsa onları sana katılmaya ikna edebilirsin." if not liste.is_empty() else "Esirin yok. Bir lordu yendiğinde esir düşer.", [], 14.0)
	for d in liste:
		var h := HFlowContainer.new()
		h.add_theme_constant_override("h_separation", int(u * 0.2))
		v.add_child(h)
		var l := Label.new()
		l.text = "%s (%s)" % [d["ad"], K.kr(d["krallik"])["ad"]]
		l.custom_minimum_size.x = u * 4.5
		h.add_child(l)
		var esir: Dictionary = d
		_dugme(h, "Serbest bırak", func():
			K.esir_birak(esir)
			_esir_penceresi())
		_dugme(h, "Fidye (%d altın)" % K.fidye_degeri(d), func():
			K.esir_fidye(esir)
			_esir_penceresi())
		var b := _dugme(h, "İkna et", func():
			var hata: String = K.esir_ikna(esir)
			kisa_mesaj(hata if hata != "" else "%s artık senin lordun!" % esir["ad"])
			_esir_penceresi())
		b.disabled = K.statu != "kral" or d.get("ikna_denendi", false) or d.get("lord_no", -1) == 0
	_dugme(v, "Geri", _krallik_penceresi)

func _krallik_penceresi() -> void:
	var K = Kampanya
	var metin := "Durumun: %s  ·  Ün: %d" % [_statu_metni(), K.un]
	if K.statu == "parali":
		metin += "  ·  Paralı ücreti: %d altın/gün" % K.parali_ucret()
	var v := _pencere_ac("Krallıklar", metin, [], 16.0)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(u * 16.0, u * 5.4)
	v.add_child(sc)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", int(u * 0.25))
	g.add_theme_constant_override("v_separation", int(u * 0.06))
	sc.add_child(g)
	for baslik in ["Krallık", "Toprak", "Güç", "Savaştığı", "İlişki", ""]:
		var l := Label.new()
		l.text = baslik
		l.modulate = Color(1, 0.85, 0.55)
		g.add_child(l)
	for k in K.krallik_sayisi():
		var kd: Dictionary = K.kr(k)
		var ad := Label.new()
		ad.text = kd["ad"] + (" (yıkıldı)" if not K.yasiyor(k) else "") + (" ★" if k == K.oyuncu_krallik else "")
		ad.modulate = (kd["renk"] as Color).lerp(Color.WHITE, 0.45)
		g.add_child(ad)
		var toprak := Label.new()
		toprak.text = str(K.yerlesimler.filter(func(y): return y["krallik"] == k).size())
		g.add_child(toprak)
		var gl := Label.new()
		gl.text = str(int(K.krallik_gucu(k))) if K.yasiyor(k) else "—"
		g.add_child(gl)
		var dus := []
		for h in K.krallik_sayisi():
			if K.savasta(k, h):
				dus.append(K.kr(h)["ad"])
		var sl := Label.new()
		sl.text = ", ".join(dus) if not dus.is_empty() else "barış"
		sl.custom_minimum_size.x = u * 4.2
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.add_theme_font_size_override("font_size", int(u * 0.28))
		g.add_child(sl)
		var il := Label.new()
		il.text = "—" if k == K.OYUNCU_K else str(int(K.iliski[k]))
		if k != K.OYUNCU_K:
			il.modulate = Color(0.6, 1, 0.6) if int(K.iliski[k]) >= 10 else (Color(1, 0.6, 0.55) if int(K.iliski[k]) < -10 else Color.WHITE)
		g.add_child(il)
		var kk: int = k
		var b := _dugme(g, "Görüş", func(): _krallik_gorusme(kk, {}))
		b.disabled = not K.yasiyor(k) or k == K.OYUNCU_K
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Lordlar ve yoldaşlar", _lordlar_penceresi)
	_dugme(alt, "Esirler (%d)" % K.esirler().size(), _esir_penceresi)
	_dugme(alt, "Kapat", _pencere_kapat)

## Bir krallıkla görüşme: kralla (pencereden) ya da onun bir lorduyla (haritada).
func _krallik_gorusme(k: int, lord: Dictionary) -> void:
	var K = Kampanya
	var kd: Dictionary = K.kr(k)
	var kim: String = ("%s, %s adına konuşuyor." % [lord["ad"], kd["ad"]]) if not lord.is_empty() else "%s sarayı" % kd["ad"]
	var metin := "%s\n%s\nİlişkiniz: %d  ·  Ün: %d" % [kim, kd["tarif"], int(K.iliski[k]), K.un]
	var savasta: bool = K.oyuncuya_dusman(k)
	if savasta:
		metin += "\nŞu an onlarla SAVAŞTASIN."
	var dugmeler := []
	var geri := func(): _krallik_gorusme(k, lord)
	var islem := func(sonuc: String, basari: String):
		kisa_mesaj(sonuc if sonuc != "" else basari)
		HaritaSahne.ornek._yerlesimleri_yenile()
		_krallik_gorusme(k, lord)
	match K.statu:
		"haydut":
			metin += "\n\n\"Haydutlarla konuşacak sözümüz yok.\" Önce bir yer ele geçirip kendi krallığını kurmalısın."
		"bagimsiz":
			if savasta:
				var h: int = K.baris_harac(k)
				dugmeler.append(["Barış iste" + (" (%d altın)" % h if h > 0 else ""), func(): islem.call(K.baris_teklif(k, true), "Barış sağlandı.")])
			else:
				var ucret: int = K.parali_ucret()
				var b1: String = K.parali_olabilir(k)
				dugmeler.append(["Paralı asker ol (%d altın/gün)" % ucret, func(): islem.call(K.parali_ol(k), "Artık %s için savaşıyorsun." % kd["ad"])])
				var b2: String = K.vasal_olabilir(k)
				dugmeler.append(["Biat et (vasal ol)", func(): islem.call(K.vasal_ol(k), "Artık %s lordusun!" % kd["ad"])])
				dugmeler.append(["Savaş aç", func(): islem.call(K.savas_ilan_et(k), "Savaş açtın!")])
				metin += "\n\nParalı asker: %s\nBiat: %s" % ["uygun" if b1 == "" else b1, "uygun (topraklar ele geçirdikçe senin olur)" if b2 == "" else b2]
		"parali":
			if k == K.oyuncu_krallik:
				metin += "\n\nOnlar için paralı asker olarak savaşıyorsun (%d altın/gün)." % K.parali_ucret()
				var b2: String = K.vasal_olabilir(k)
				metin += "\nBiat: %s" % ("uygun" if b2 == "" else b2)
				dugmeler.append(["Biat et (vasal ol)", func(): islem.call(K.vasal_ol(k), "Artık %s lordusun!" % kd["ad"])])
				dugmeler.append(["Sözleşmeyi bitir", func(): islem.call(K.ayril(), "Sözleşme bitti, artık bağımsızsın.")])
			else:
				metin += "\n\nŞu an %s için savaşıyorsun." % K.kr(K.oyuncu_krallik)["ad"]
		"vasal":
			if k == K.oyuncu_krallik:
				var topraklar: int = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size()
				metin += "\n\nBu krallığın lordusun. Savaş ve barışa kral karar verir."
				if topraklar > 0:
					metin += "\nAyrılırsan %d yerleşiminle kendi krallığını kurarsın ama onlarla savaşa girersin." % topraklar
				dugmeler.append(["Krallıktan ayrıl", func(): islem.call(K.ayril(), "Krallıktan ayrıldın.")])
			else:
				metin += "\n\nSen %s lordusun; diplomasiyi kralın yürütür." % K.kr(K.oyuncu_krallik)["ad"]
		"kral":
			if savasta:
				var h: int = K.baris_harac(k)
				metin += "\n\n" + ("Barışa hazırlar." if h == 0 else "Barış için %d altın haraç istiyorlar." % h)
				dugmeler.append(["Barış yap" + (" (%d altın)" % h if h > 0 else ""), func(): islem.call(K.baris_teklif(k, true), "Barış sağlandı.")])
			else:
				var b2: String = K.vasal_olabilir(k)
				dugmeler.append(["Savaş ilan et", func(): islem.call(K.savas_ilan_et(k), "Savaş ilan ettin!")])
				if not lord.is_empty() and lord.get("lord_no", -1) != 0:
					metin += "\n%s sana katılmaya ikna edilebilir (şans ~%%%d, %d altın)." % [lord["ad"], int(K.ikna_sansi(lord) * 100), K.IKNA_FIYATI]
					dugmeler.append(["Bize katılmaya ikna et", func(): islem.call(K.lord_ikna(lord), "%s artık senin lordun!" % lord["ad"])])
				dugmeler.append(["Biat et (topraklarınla katıl)", func(): islem.call(K.vasal_ol(k), "Krallığın artık %s'in parçası." % kd["ad"])])
				metin += "\nBiat: %s" % ("uygun" if b2 == "" else b2)
	dugmeler.append(["Kapat", _pencere_kapat])
	_pencere_ac(kd["ad"], metin, dugmeler, 14.0)

# ---------------------------------------------------------------- başlangıç

func baslangic_sec() -> void:
	var K = Kampanya
	var v := _pencere_ac("Yeni Kampanya", "Nasıl başlamak istersin?", [], 14.0)
	var izgara := GridContainer.new()
	izgara.columns = 2
	izgara.add_theme_constant_override("h_separation", int(u * 0.15))
	izgara.add_theme_constant_override("v_separation", int(u * 0.15))
	v.add_child(izgara)
	for anahtar in ["parali", "lord", "haydut", "tuccar"]:
		var bilgi: Dictionary = K.BASLANGICLAR[anahtar]
		var b := Button.new()
		b.text = "%s\n%s" % [bilgi["ad"], bilgi["tarif"]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(u * 6.8, u * 1.9)
		b.add_theme_font_size_override("font_size", int(u * 0.32))
		b.focus_mode = Control.FOCUS_NONE
		var a: String = anahtar
		b.pressed.connect(func():
			if a == "lord":
				_krallik_sec()
			else:
				_pencere_kapat()
				HaritaSahne.ornek.yeni_oyun(a, -1))
		izgara.add_child(b)

func _krallik_sec() -> void:
	var K = Kampanya
	var v := _pencere_ac("Hangi krallığa bağlısın?", "", [], 15.0)
	var izgara := GridContainer.new()
	izgara.columns = 4
	izgara.add_theme_constant_override("h_separation", int(u * 0.12))
	izgara.add_theme_constant_override("v_separation", int(u * 0.12))
	v.add_child(izgara)
	for i in K.KRALLIKLAR.size():
		var kr: Dictionary = K.KRALLIKLAR[i]
		var b := Button.new()
		b.text = "%s\n%s" % [kr["ad"], kr["tarif"]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(u * 3.6, u * 2.0)
		b.add_theme_font_size_override("font_size", int(u * 0.31))
		var st := StyleBoxFlat.new()
		st.bg_color = (kr["renk"] as Color).darkened(0.2)
		st.border_color = kr["renk2"]
		st.set_border_width_all(3)
		st.set_corner_radius_all(5)
		st.set_content_margin_all(u * 0.1)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.focus_mode = Control.FOCUS_NONE
		var k: int = i
		b.pressed.connect(func():
			_pencere_kapat()
			HaritaSahne.ornek.yeni_oyun("lord", k))
		izgara.add_child(b)
	_dugme(v, "Geri", baslangic_sec)

# ---------------------------------------------------------------- karakter ekranı

const SILAH_ADI := {"kilic": "Kılıç ve kalkan", "balta": "Balta ve kalkan", "mizrak": "Mızrak ve kalkan", "iki_elli": "İki elli kılıç"}

## Kendi karakterin: dönen 3D model, durum değerleri ve silah seçimi.
func karakter_penceresi() -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var v := _pencere_ac("Karakterin", "", [], 15.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.4))
	v.add_child(h)
	# Sol: 3D model
	var kap := SubViewportContainer.new()
	kap.custom_minimum_size = Vector2(u * 4.2, u * 5.6)
	kap.stretch = true
	h.add_child(kap)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	kap.add_child(vp)
	var ortam := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.72, 0.68)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ortam.environment = e
	vp.add_child(ortam)
	var isik := DirectionalLight3D.new()
	isik.rotation_degrees = Vector3(-35, 35, 0)
	isik.light_energy = 1.3
	isik.light_color = Color("fff0d8")
	vp.add_child(isik)
	var arka := DirectionalLight3D.new()
	arka.rotation_degrees = Vector3(-20, 200, 0)
	arka.light_energy = 0.6
	arka.light_color = Color("b8c8ff")
	vp.add_child(arka)
	var kam := Camera3D.new()
	kam.fov = 30.0
	kam.position = Vector3(0, 1.05, 4.4)
	kam.rotation_degrees = Vector3(-4, 0, 0)
	vp.add_child(kam)
	var zemin := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.75
	cm.bottom_radius = 0.8
	cm.height = 0.08
	zemin.mesh = cm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color(0.3, 0.25, 0.2)
	zemin.material_override = zm
	zemin.position.y = -0.04
	vp.add_child(zemin)
	var doner := Node3D.new()
	vp.add_child(doner)
	var sinif: String = Ayarlar.SILAH_SINIFLARI[clampi(Ayarlar.oyuncu_silah, 0, 3)]
	var g := AskerGorsel.new()
	doner.add_child(g)
	g.kur("paladin", K.renk(o), 0.15, false, sinif)
	var gel: Dictionary = K.oyuncu_gelisimi()
	g.ekipman_gorunumu(int(gel["zirh"]), int(gel["migfer"]))
	g.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	g._seyrek = false
	doner.rotation.y = 0.5
	var tw := doner.create_tween().set_loops()
	tw.tween_property(doner, "rotation:y", 0.5 + TAU, 14.0).from(0.5)
	# Sağ: değerler
	var sag := VBoxContainer.new()
	sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.add_theme_constant_override("separation", int(u * 0.1))
	h.add_child(sag)
	var ad := Label.new()
	ad.text = _statu_metni()
	ad.add_theme_font_size_override("font_size", int(u * 0.42))
	ad.modulate = Color(1, 0.85, 0.55)
	sag.add_child(ad)
	var topraklar := 0
	for y in K.yerlesimler:
		if y.get("sahip", "") == "Sen":
			topraklar += 1
	var net: int = K.gunluk_gelir() - K.gunluk_maas()
	var izgara := GridContainer.new()
	izgara.columns = 4
	izgara.add_theme_constant_override("h_separation", int(u * 0.2))
	izgara.add_theme_constant_override("v_separation", int(u * 0.08))
	sag.add_child(izgara)
	var satirlar := [
		["can", "Can", "%%%d" % int(K.can_yuzde)], ["un", "Ün", str(K.un)],
		["moral", "Ordu morali", str(int(K.moral))], ["altin", "Altın", "%d (%s%d/gün)" % [K.altin, "+" if net >= 0 else "", net]],
		["asker", "Ordu", "%d / %d" % [K.toplam(o["birlik"]), K.ordu_siniri()]], ["yiyecek", "Yemek", "%d gün" % K.yiyecek_gunu()],
		["kale", "Toprakların", str(topraklar)], ["atli", "Yoldaşlar", str(K.yoldaslar.size())],
	]
	for s_ in satirlar:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", int(u * 0.12))
		hb.add_child(Ikon.kutu(s_[0], u * 0.48))
		var l := Label.new()
		l.text = s_[1]
		l.modulate = Color(0.85, 0.8, 0.7)
		hb.add_child(l)
		izgara.add_child(hb)
		var d := Label.new()
		d.text = s_[2]
		izgara.add_child(d)
	var sv := Label.new()
	sv.text = "Seviye %d  ·  Tecrübe %d / %d%s" % [K.seviye, int(K.tecrube), int(K.seviye_esigi()), ("  ·  %d puan dağıtılabilir!" % K.bos_puan) if K.bos_puan > 0 else ""]
	sv.modulate = Color(0.7, 1.0, 0.7) if K.bos_puan > 0 else Color(0.85, 0.8, 0.7)
	sag.add_child(sv)
	var ek := Label.new()
	ek.text = "Ekipman: %s · %s · %s · %s" % [K.EKIPMAN["silah"][K.ekipman["silah"]][0], K.EKIPMAN["zirh"][K.ekipman["zirh"]][0], K.EKIPMAN["migfer"][K.ekipman["migfer"]][0], K.EKIPMAN["at"][K.ekipman["at"]][0]]
	ek.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ek.add_theme_font_size_override("font_size", int(u * 0.28))
	sag.add_child(ek)
	var sl := Label.new()
	sl.text = "Silahın: %s" % SILAH_ADI[sinif]
	sl.modulate = Color(1, 0.85, 0.55)
	sag.add_child(sl)
	var sb := HFlowContainer.new()
	sb.add_theme_constant_override("h_separation", int(u * 0.15))
	sb.add_theme_constant_override("v_separation", int(u * 0.1))
	sag.add_child(sb)
	for i in Ayarlar.SILAH_SINIFLARI.size():
		var no := i
		var b := _dugme(sb, SILAH_ADI[Ayarlar.SILAH_SINIFLARI[i]], func():
			Ayarlar.oyuncu_silah = no
			Ayarlar.kaydet()
			karakter_penceresi())
		b.disabled = i == Ayarlar.oyuncu_silah
	var not_ := Label.new()
	not_.text = "Can savaşta yaralandıkça düşer, günler içinde iyileşir. Yetenekler kullandıkça gelişir."
	not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_.add_theme_font_size_override("font_size", int(u * 0.26))
	not_.modulate = Color(0.85, 0.8, 0.7)
	sag.add_child(not_)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Yetenekler" + (" (+%d)" % K.bos_puan if K.bos_puan > 0 else ""), _yetenek_penceresi)
	_dugme(alt, "Kapat", _pencere_kapat)

const YETENEK_SIMGE := {"tek_el": "kilic", "iki_el": "ikiel", "mizrak": "mizrak", "okculuk": "yay", "binicilik": "atli",
	"liderlik": "moral", "ticaret": "altin", "taktik": "taktik", "hekimlik": "hekim"}

func _yetenek_penceresi() -> void:
	var K = Kampanya
	var bilgi := "Seviye %d · Tecrübe %d / %d · Kullandıkça gelişir; seviye başına 2 puan (+5)" % [K.seviye, int(K.tecrube), int(K.seviye_esigi())]
	if K.bos_puan > 0:
		bilgi += "\nDağıtılacak puan: %d" % K.bos_puan
	var v := _pencere_ac("Yetenekler", bilgi, [], 14.0)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(u * 13.4, u * 4.6)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", int(u * 0.25))
	g.add_theme_constant_override("v_separation", int(u * 0.05))
	sc.add_child(g)
	var arka := StyleBoxFlat.new()
	arka.bg_color = Color(0, 0, 0, 0.45)
	arka.set_corner_radius_all(int(u * 0.1))
	var dolgu := StyleBoxFlat.new()
	dolgu.bg_color = Color(0.85, 0.65, 0.3)
	dolgu.set_corner_radius_all(int(u * 0.1))
	for ad: String in K.YETENEKLER:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", int(u * 0.12))
		hb.add_child(Ikon.kutu(YETENEK_SIMGE.get(ad, "kilic"), u * 0.45))
		var l := Label.new()
		l.text = K.YETENEKLER[ad][0]
		hb.add_child(l)
		g.add_child(hb)
		var cubuk := ProgressBar.new()
		cubuk.max_value = K.YETENEK_SINIRI
		cubuk.value = K.yetenek_al(ad)
		cubuk.show_percentage = false
		cubuk.custom_minimum_size = Vector2(u * 2.6, u * 0.3)
		cubuk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cubuk.add_theme_stylebox_override("background", arka)
		cubuk.add_theme_stylebox_override("fill", dolgu)
		g.add_child(cubuk)
		var d := Label.new()
		d.text = "%d   %s" % [K.yetenek_al(ad), K.YETENEKLER[ad][1]]
		d.add_theme_font_size_override("font_size", int(u * 0.27))
		g.add_child(d)
		var yt := ad
		var b := _dugme(g, "+5", func():
			K.puan_ver(yt)
			_yetenek_penceresi())
		b.custom_minimum_size = Vector2(u * 0.9, u * 0.6)
		b.disabled = K.bos_puan <= 0 or K.yetenek_al(ad) >= K.YETENEK_SINIRI
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Karakter", karakter_penceresi)
	_dugme(alt, "Kapat", _pencere_kapat)

const YUVA_SIMGE := {"silah": "kilic", "zirh": "zirh", "migfer": "migfer", "at": "at"}

func _ekipman_degeri(yuva: String, k: int) -> String:
	var dg: float = Kampanya.EKIPMAN[yuva][k][2]
	match yuva:
		"silah": return "hasar ×%.2f" % dg
		"zirh", "migfer": return "+%d can" % int(dg)
		"at": return "at hızı ×%.2f" % dg
	return ""

func _ekipman_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	var v := _pencere_ac("%s — Silahçı" % y["ad"], "Altın: %d · Eski ekipmanın %%30'u fiyattan düşülür." % K.altin, [], 15.0)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", int(u * 0.25))
	g.add_theme_constant_override("v_separation", int(u * 0.12))
	v.add_child(g)
	for yuva: String in ["silah", "zirh", "migfer", "at"]:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", int(u * 0.12))
		hb.add_child(Ikon.kutu(YUVA_SIMGE[yuva], u * 0.55))
		var l := Label.new()
		l.text = K.YUVA_ADI[yuva]
		l.modulate = Color(1, 0.85, 0.55)
		hb.add_child(l)
		g.add_child(hb)
		var su: int = K.ekipman[yuva]
		var sl := Label.new()
		sl.text = "%s\n(%s)" % [K.EKIPMAN[yuva][su][0], _ekipman_degeri(yuva, su)]
		sl.add_theme_font_size_override("font_size", int(u * 0.28))
		g.add_child(sl)
		var ok := Label.new()
		ok.text = "→"
		g.add_child(ok)
		var sat := HBoxContainer.new()
		sat.add_theme_constant_override("separation", int(u * 0.12))
		g.add_child(sat)
		if su >= 3:
			var en := Label.new()
			en.text = "En iyisi sende"
			en.modulate = Color(0.7, 1, 0.7)
			sat.add_child(en)
		for k in range(su + 1, 4):
			var kk := k
			var yv := yuva
			var b := _dugme(sat, "%s\n%s · %d altın" % [K.EKIPMAN[yuva][k][0], _ekipman_degeri(yuva, k), K.ekipman_fiyati(yuva, k)], func():
				var hata: String = K.ekipman_al(yv, kk)
				kisa_mesaj(hata if hata != "" else "Yeni ekipmanın hazır!")
				_ekipman_penceresi(y))
			b.add_theme_font_size_override("font_size", int(u * 0.26))
			b.disabled = K.altin < K.ekipman_fiyati(yuva, k)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Karakter", karakter_penceresi)
	_dugme(alt, "Geri", func(): yerlesim_ac(y))

func _turnuva_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	var metin := "%s arenasında 8 savaşçılık eleme turnuvası.\n3 tur bire bir dövüş: çeyrek final, yarı final, final. Ölümcül değil; yenilirsen elenirsin.\n\nGiriş ücreti: %d altın · Şampiyonluk ödülü: %d altın, +15 ün ve bir ekipman armağanı.\nKendi zaferine bahis koyabilirsin: şampiyon olursan bahsin 4 katını alırsın.\n\nAltının: %d" % [y["ad"], K.TURNUVA_UCRETI, K.TURNUVA_ODULU, K.altin]
	var dugmeler := []
	for bahis: int in [0, 100, 300]:
		var bh := bahis
		var yazi := "Katıl" if bahis == 0 else "Katıl + %d bahis" % bahis
		dugmeler.append([yazi, func():
			var hata: String = HaritaSahne.ornek.turnuva_katil(y, bh)
			if hata != "":
				kisa_mesaj(hata)])
	dugmeler.append(["Geri", func(): yerlesim_ac(y)])
	_pencere_ac("%s — Turnuva" % y["ad"], metin, dugmeler, 13.0)
