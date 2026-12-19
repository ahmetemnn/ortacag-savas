class_name HaritaArayuz
extends Control
## Kampanya haritasının ekran arayüzü: üst bilgi çubuğu, düğmeler, haber akışı
## ve pencereler (başlangıç seçimi, karşılaşma, yerleşim, sonuç).

var u := 72.0
var _ust: Label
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
	_tema.default_font_size = int(u * 0.26)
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
	_ust.add_theme_font_size_override("font_size", int(u * 0.24))
	_ust.add_theme_color_override("font_outline_color", Color.BLACK)
	_ust.add_theme_constant_override("outline_size", int(u * 0.08))
	add_child(_ust)
	_haber = Label.new()
	_haber.position = Vector2(u * 0.2, get_viewport().get_visible_rect().size.y - u * 0.75)
	_haber.add_theme_font_size_override("font_size", int(u * 0.2))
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

	var sag := VBoxContainer.new()
	sag.anchor_left = 1.0
	sag.anchor_right = 1.0
	sag.offset_left = -u * 2.3
	sag.offset_right = -u * 0.2
	sag.offset_top = u * 0.15
	sag.add_theme_constant_override("separation", int(u * 0.12))
	add_child(sag)
	_bekle_dugme = _dugme(sag, "Bekle", _bekle)
	_dugme(sag, "Ordum", func(): HaritaSahne.ornek.ordumu_goster())
	_dugme(sag, "Ordu bilgisi", _ordu_penceresi)
	_dugme(sag, "Ayarlar", func(): AyarMenusu.ac(get_parent()))
	_dugme(sag, "Ana menü", func():
		Kampanya.kaydet()
		get_tree().change_scene_to_file("res://sahneler/ana.tscn"))

func _dugme(ebeveyn: Control, metin: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(0, u * 0.62)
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
		var kim := "Paralı asker"
		if K.baslangic == "lord":
			kim = "%s lordu" % K.KRALLIKLAR[K.oyuncu_krallik]["ad"]
		elif K.baslangic == "haydut":
			kim = "Haydut reisi"
		elif K.baslangic == "tuccar":
			kim = "Kervan tüccarı"
		_ust.text = "Gün %d · %02d:00   ·   %d altın   ·   %s\nOrdun: %d asker  (%d piyade, %d okçu, %d süvari%s)" % [
			K.gun(), saat, K.altin, kim, Kampanya.toplam(b), b["piyade"], b["okcu"], b["suvari"],
			(", %d atlı okçu" % b["atli_okcu"]) if b["atli_okcu"] > 0 else ""]
		_haber.text = "\n".join(K.olaylar.slice(0, 2))
		_haber.position.y = get_viewport().get_visible_rect().size.y - u * (0.35 + 0.3 * mini(2, K.olaylar.size()))
		var h := HaritaSahne.ornek
		_bekle_dugme.text = "Durdur" if h.bekliyor else "Bekle"
		h.duraklat = pencere_acik() or AyarMenusu.acik
	_ust.visible = K.aktif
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
func _pencere_ac(baslik: String, metin: String, dugmeler: Array, genislik := 7.5) -> VBoxContainer:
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
		l.add_theme_font_size_override("font_size", int(u * 0.38))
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
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", int(u * 0.18))
		v.add_child(h)
		for d in dugmeler:
			var b := _dugme(h, d[0], d[1])
			b.custom_minimum_size.x = u * 2.0
	return v

func bilgi_goster(metin: String) -> void:
	_pencere_ac("", metin, [["Tamam", _pencere_kapat]])

static func birlik_metni(b: Dictionary) -> String:
	var parca := []
	for k in ["piyade", "okcu", "suvari", "atli_okcu"]:
		if int(b[k]) > 0:
			parca.append("%d %s" % [b[k], Kampanya.TUR_ADI[k].to_lower()])
	return ", ".join(parca) if not parca.is_empty() else "kimse kalmadı"

func _guc_metni(o: Dictionary, d: Dictionary) -> String:
	var g: float = Kampanya.guc(o)
	var gd: float = Kampanya.guc(d)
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
		kim += " (%s)" % K.KRALLIKLAR[d["krallik"]]["ad"]
	var metin := "%s\n%d asker: %s\n\nSenin ordun: %d asker\n%s\n\nSavaş alanı: %s" % [
		kim, Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"]), Kampanya.toplam(o["birlik"]),
		_guc_metni(o, d), _biyom_adi(K.biyom(o["konum"].x, o["konum"].y))]
	var h := HaritaSahne.ornek
	_pencere_ac("Karşılaşma!", metin, [
		["Savaş (kendin)", func(): _pencere_kapat(); h.savas_sec(d, "kendin")],
		["Otomatik çöz", func(): _pencere_kapat(); h.savas_sec(d, "otomatik")],
		["Kaç", func(): _pencere_kapat(); h.savas_sec(d, "kac")],
	], 9.0)

static func _biyom_adi(b: String) -> String:
	return {"ova": "ova", "orman": "orman", "bozkir": "bozkır", "col": "çöl", "kar": "karlı dağ", "volkan": "volkanik kül toprağı", "kiyi": "soğuk kıyı", "dag": "dağlık"}.get(b, b)

func ordu_bilgisi(d: Dictionary) -> void:
	var K = Kampanya
	var kim := "Bağımsız"
	if d["krallik"] >= 0:
		kim = K.KRALLIKLAR[d["krallik"]]["ad"]
	_pencere_ac(d["ad"], "%s\n%d asker: %s\n\nSana karşı dostça davranıyorlar." % [kim, Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"])],
		[["Tamam", _pencere_kapat]])

func yerlesim_ac(y: Dictionary) -> void:
	var K = Kampanya
	var kr: Dictionary = K.KRALLIKLAR[y["krallik"]]
	var tur: String = {"sehir": "Şehir", "kale": "Kale", "koy": "Köy"}[y["tur"]]
	var metin: String = "%s · %s krallığı\nSahibi: %s\n%s" % [tur, kr["ad"], y["sahip"], kr["tarif"]]
	var dusman: bool = (K.oyuncu_krallik >= 0 and K.savasta(K.oyuncu_krallik, y["krallik"])) or K.baslangic == "haydut"
	if dusman:
		metin += "\n\nBurası düşman toprağı. (Kuşatma ve yağma sonraki sürümde.)"
	else:
		metin += "\n\nBurada dinlenebilirsin. (Asker toplama ve ticaret sonraki sürümde.)"
	_pencere_ac(y["ad"], metin, [
		["Ayrıl", _pencere_kapat],
		["Bir gün bekle", func():
			_pencere_kapat()
			K.saat += 24.0
			kisa_mesaj("Bir gün dinlendin")],
	])

func _ordu_penceresi() -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var savas := []
	if K.oyuncu_krallik >= 0:
		for s in K.SAVASLAR:
			if s[0] == K.oyuncu_krallik: savas.append(K.KRALLIKLAR[s[1]]["ad"])
			elif s[1] == K.oyuncu_krallik: savas.append(K.KRALLIKLAR[s[0]]["ad"])
	var metin: String = "%d asker: %s\nAltın: %d\n" % [Kampanya.toplam(o["birlik"]), birlik_metni(o["birlik"]), K.altin]
	if K.baslangic == "haydut":
		metin += "Bütün krallıklar sana düşman."
	elif savas.is_empty():
		metin += "Yalnız haydutlarla savaştasın."
	else:
		metin += "Savaştığın krallıklar: " + ", ".join(savas)
	_pencere_ac("Ordun", metin, [["Tamam", _pencere_kapat]])

# ---------------------------------------------------------------- başlangıç

func baslangic_sec() -> void:
	var K = Kampanya
	var v := _pencere_ac("Yeni Kampanya", "Nasıl başlamak istersin?", [], 10.5)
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
		b.custom_minimum_size = Vector2(u * 5.0, u * 1.3)
		b.add_theme_font_size_override("font_size", int(u * 0.21))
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
	var v := _pencere_ac("Hangi krallığa bağlısın?", "", [], 12.0)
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
		b.custom_minimum_size = Vector2(u * 2.85, u * 1.35)
		b.add_theme_font_size_override("font_size", int(u * 0.18))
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
