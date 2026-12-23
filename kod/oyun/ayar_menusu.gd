class_name AyarMenusu
extends Control
## Ayarlar menüsü: oyun duraklatılır, değişiklikler anında uygulanır ve kaydedilir.
## Kontrol, Grafik, Ses ve Oyun bölümleri; dokunmatik ekranda parmakla kaydırılır.

signal grafik_degisti

static var acik := false

var _panel: PanelContainer
var _kutu: VBoxContainer
var _u := 80.0

static func ac(ebeveyn: Node) -> void:
	if acik:
		return
	var m := AyarMenusu.new()
	ebeveyn.add_child(m)

func _ready() -> void:
	acik = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_fare_kilitliydi = is_instance_valid(Dokunmatik.ornek) and not Dokunmatik.ornek.dokunmatik_mi() and Savas.ornek != null and not Savas.ornek.bitti()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var b := get_viewport().get_visible_rect().size
	_u = DugmeDuzeni.birim(b)
	Tema.olustur(GuvenliAlan.arayuz_birimi(b))
	var yazi := Tema.boy(_u * 0.2)

	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.55)
	perde.size = b
	add_child(perde)

	var tu := GuvenliAlan.arayuz_birimi(b)
	var tema: Theme = Tema.olustur(tu).duplicate()
	tema.default_font_size = yazi
	tema.set_font_size("font_size", "Button", int(yazi * 0.85))
	var bas := Tema.dugme(tu, "pressed")
	bas.zemin = Color(0.62, 0.45, 0.2, 0.98)
	tema.set_stylebox("pressed", "Button", bas)
	tema.set_stylebox("hover_pressed", "Button", bas)
	tema.set_color("font_pressed_color", "Button", Color(1, 1, 0.92))
	var cizgi := StyleBoxFlat.new()
	cizgi.bg_color = Color(1, 1, 1, 0.2)
	cizgi.content_margin_top = _u * 0.05
	cizgi.content_margin_bottom = _u * 0.05
	cizgi.set_corner_radius_all(int(_u * 0.05))
	tema.set_stylebox("slider", "HSlider", cizgi)
	var dolu := cizgi.duplicate() as StyleBoxFlat
	dolu.bg_color = Color(0.85, 0.65, 0.3)
	tema.set_stylebox("grabber_area", "HSlider", dolu)
	tema.set_stylebox("grabber_area_highlight", "HSlider", dolu)
	tema.set_icon("grabber", "HSlider", _daire(int(_u * 0.3), Color(1, 0.9, 0.7)))
	tema.set_icon("grabber_highlight", "HSlider", _daire(int(_u * 0.3), Color(1, 1, 1)))
	theme = tema

	_panel = PanelContainer.new()
	_panel.position = Vector2(b.x * 0.14, b.y * 0.05)
	_panel.size = Vector2(b.x * 0.72, b.y * 0.9)
	add_child(_panel)
	var dikey := VBoxContainer.new()
	dikey.add_theme_constant_override("separation", int(_u * 0.12))
	_panel.add_child(dikey)

	var ust := HBoxContainer.new()
	dikey.add_child(ust)
	var baslik := Tema.baslik("Ayarlar", tu, 0.5)
	baslik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(baslik)
	var kapat := Button.new()
	kapat.text = "  Devam et  "
	kapat.custom_minimum_size = Vector2(_u * 1.6, _u * 0.55)
	kapat.pressed.connect(_kapat)
	ust.add_child(kapat)

	var kaydir := ScrollContainer.new()
	kaydir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kaydir.scroll_deadzone = int(_u * 0.1)
	dikey.add_child(kaydir)
	_kutu = VBoxContainer.new()
	_kutu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kutu.add_theme_constant_override("separation", int(_u * 0.1))
	kaydir.add_child(_kutu)

	var dil := OptionButton.new()
	dil.name = "DilSecimi"
	dil.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dil.add_item("Türkçe")
	dil.add_item("English")
	dil.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	dil.select(1 if Ayarlar.dil == "en" else 0)
	dil.item_selected.connect(func(i: int): Ayarlar.ata("dil", "en" if i == 1 else "tr"))
	_satir("Dil · Language").add_child(dil)
	_bolum("Kontrol")
	_secim("Kolay kontrol (otomatik blok yönü, akıllı saldırı)", "kolay_kontrol")
	_kaydirici("Bakış hassasiyeti", "hassasiyet", 0.3, 2.5, 0.05, "%.2fx")
	_secim("Dikey bakışı ters çevir", "dikey_ters")
	_kaydirici("Kamera sarsıntısı", "kamera_sarsinti", 0.0, 1.5, 0.1, "%.1fx")
	_secim("Titreşim", "titresim")
	_secim("Hasarın geldiği yön", "hasar_yonu")
	_secim("Kan sıçraması ve izleri", "kan_efekti")
	_secim("Darbe kıvılcımları", "kivilcim")
	_bolum("Savaş ekranı")
	_secim("Solak düzen (joystick sağda)", "solak")
	_kaydirici("Düğme boyu", "dugme_boyu", 0.8, 1.2, 0.05, "%d%%", 100.0)
	_kademe("Mini harita", "mini_harita", ["Kapalı", "Normal", "Büyük"])
	_kaydirici("Ek kenar boşluğu (çentik)", "kenar_payi", 0.0, 0.06, 0.01, "%d%%", 100.0)
	var yerler := Button.new()
	yerler.name = "DugmeYerleri"
	yerler.text = "Sürükleyerek yerleştir"
	yerler.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	yerler.pressed.connect(func(): add_child(DugmeYerlesimi.new()))
	_satir("Düğmelerin yeri").add_child(yerler)
	_bolum("Görme ve kolaylık")
	_kaydirici("Yazı boyu (yeni açılan ekranda)", "yazi_boyu", 1.0, 1.3, 0.1, "%d%%", 100.0)
	_kademe("Renkler", "renk_paleti", ["Olağan", "Kırmızı-yeşil", "Mavi-sarı"])
	_secim("Taraf işaretleri (dost halka, düşman üçgen)", "takim_isareti")
	_secim("Blok tek dokunuşla açılıp kapansın", "blok_kilit")
	_secim("Hasarda ekran kızarması", "parlama")
	var rehber := Button.new()
	rehber.name = "RehberBasla"
	rehber.text = "Baştan başlat"
	rehber.custom_minimum_size = Vector2(_u * 1.8, _u * 0.55)
	rehber.pressed.connect(func():
		Ayarlar.ata("rehber_adim", 0)
		rehber.text = "Haritada görünecek")
	_satir("Harita rehberi").add_child(rehber)
	_bolum("Grafik")
	var profil := OptionButton.new()
	profil.name = "GrafikProfili"
	profil.add_item("Özel")
	profil.set_item_disabled(0, true)
	for ad in Ayarlar.PROFIL_ADLARI:
		profil.add_item(ad)
	profil.select(Ayarlar.profil_no() + 1)
	profil.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	_satir("Grafik profili").add_child(profil)
	profil.item_selected.connect(func(i: int): Ayarlar.profil_uygula(i - 1))
	Ayarlar.degisti.connect(_profil_goster.bind(profil))
	_kademe("Kalite", "kalite", Ayarlar.KALITELER)
	_kaydirici("Çözünürlük", "cozunurluk", 0.5, 1.0, 0.05, "%d%%", 100.0)
	_kaydirici("Çimen yoğunluğu", "cimen", 0.0, 1.5, 0.1, "%d%%", 100.0)
	_secim("Gölgeler", "golgeler")
	var sinir := OptionButton.new()
	sinir.name = "KareSiniri"
	for i in [0, 1, 3, 2]:
		sinir.add_item("Serbest" if i == 0 else "%d FPS" % Ayarlar.KARE_HIZLARI[i], i)
	sinir.custom_minimum_size = Vector2(_u * 1.8, _u * 0.55)
	_satir("Kare sınırı").add_child(sinir)
	sinir.select(sinir.get_item_index(Ayarlar.kare_siniri))
	sinir.item_selected.connect(func(i: int): Ayarlar.ata("kare_siniri", sinir.get_item_id(i)))
	Ayarlar.degisti.connect(_sinir_goster.bind(sinir))
	_secim("Savaşta otomatik çözünürlük", "otomatik_olcek")
	_secim("FPS göster", "fps_goster")
	_bolum("Ses")
	_kaydirici("Ana ses", "ses", 0.0, 1.0, 0.05, "%d%%", 100.0)
	_kaydirici("Müzik", "muzik", 0.0, 1.0, 0.05, "%d%%", 100.0)
	_bolum("Yardım")
	var bildir := Button.new()
	bildir.name = "SorunBildir"
	bildir.text = "Raporu aç"
	bildir.custom_minimum_size = Vector2(_u * 1.8, _u * 0.55)
	bildir.pressed.connect(func(): add_child(SorunBildir.new(_u)))
	_satir("Sorun bildir").add_child(bildir)
	var hak := Button.new()
	hak.name = "Hakkinda"
	hak.text = "Göster"
	hak.custom_minimum_size = Vector2(_u * 1.8, _u * 0.55)
	hak.pressed.connect(func(): add_child(Hakkinda.new(_u)))
	_satir("Hakkında, lisanslar ve gizlilik").add_child(hak)
	_bolum("Oyun")
	_secim("Dost ateşi (menzilli)", "dost_atesi")
	var zorluk := OptionButton.new()
	zorluk.name = "ZorlukSecimi"
	for tur in Ayarlar.Zorluk.KIMLIKLER:
		zorluk.add_item(Ayarlar.Zorluk.profil(tur).ad)
	zorluk.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	_satir("Düşman zorluğu (yeni savaşta)").add_child(zorluk)
	zorluk.select(maxi(0, Ayarlar.Zorluk.KIMLIKLER.find(Ayarlar.zorluk)))
	zorluk.item_selected.connect(func(i: int): Ayarlar.ata("zorluk", Ayarlar.Zorluk.KIMLIKLER[i]))
	var menzil := OptionButton.new()
	menzil.name = "MenzilSecimi"
	for tur in Ayarlar.Menzil.KIMLIKLER:
		var p := Ayarlar.Menzil.profil(tur)
		menzil.add_item(p.ad + (" · atlı" if p.atli else ""))
	menzil.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	_satir("Menzilli silah (yeni savaşta)").add_child(menzil)
	menzil.select(maxi(0, Ayarlar.Menzil.KIMLIKLER.find(Ayarlar.menzilli_silah)))
	menzil.item_selected.connect(func(i: int): Ayarlar.ata("menzilli_silah", Ayarlar.Menzil.KIMLIKLER[i]))
	var binek := OptionButton.new()
	binek.name = "BinekSecimi"
	for tur in Ayarlar.Binek.KIMLIKLER:
		var p := Ayarlar.Binek.profil(tur)
		binek.add_item("%s · %.1f m/sn" % [p.ad, p.hiz])
	binek.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	_satir("Binek (yeni savaşta)").add_child(binek)
	binek.select(maxi(0, Ayarlar.Binek.KIMLIKLER.find(Ayarlar.binek_turu)))
	binek.item_selected.connect(func(i: int): Ayarlar.ata("binek_turu", Ayarlar.Binek.KIMLIKLER[i]))
	var silah := OptionButton.new()
	silah.name = "SilahSecimi"
	for ad in Ayarlar.SILAHLAR:
		silah.add_item(ad)
	silah.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	_satir("Silahın (yeni savaşta)").add_child(silah)
	silah.select(Ayarlar.silah_indisi())
	silah.item_selected.connect(func(i: int): Ayarlar.ata("oyuncu_silah", i))
	var boy := OptionButton.new()
	boy.name = "SavasBoyu"
	var secili := 0
	for i in Ayarlar.SAVAS_BOYLARI.size():
		boy.add_item(Ayarlar.SAVAS_BOYLARI[i][1])
		if absf(Ayarlar.SAVAS_BOYLARI[i][0] - Ayarlar.asker_sayisi) < absf(Ayarlar.SAVAS_BOYLARI[secili][0] - Ayarlar.asker_sayisi):
			secili = i
	boy.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	_satir("Sahadaki asker (yeni savaşta)").add_child(boy)
	boy.select(secili)
	boy.item_selected.connect(func(i: int): Ayarlar.ata("asker_sayisi", Ayarlar.SAVAS_BOYLARI[i][0]))
	var sahne := get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	var savasta := sahne.ends_with("ana.tscn") and Savas.ornek != null and is_instance_valid(Savas.ornek)
	var kampanya_savasi: bool = savasta and not Savas.ornek.kurulum.is_empty() and not Savas.ornek.kurulum.get("ozel", false)
	if savasta and not kampanya_savasi:
		var yeniden := Button.new()
		yeniden.text = "Savaşı yeniden başlat"
		yeniden.custom_minimum_size = Vector2(0, _u * 0.6)
		yeniden.pressed.connect(func():
			_kapat()
			Savas.ornek.baslat())
		_kutu.add_child(yeniden)
	var kampanyada: bool = sahne.ends_with("harita.tscn") or sahne.ends_with("sehir.tscn") or sahne.ends_with("kamp.tscn")
	if not sahne.ends_with("ana_menu.tscn") and not kampanya_savasi:
		var menu := Button.new()
		menu.text = "Ana menüye dön" + (" (kaydedilir)" if kampanyada else "")
		menu.custom_minimum_size = Vector2(0, _u * 0.6)
		menu.pressed.connect(func():
			if kampanyada and Kampanya.aktif:
				if not Kampanya.kaydet():
					return
			_fare_kilitliydi = false  # ana menüde imleç gerekir
			_kapat()
			Kampanya.aktif = false
			get_tree().change_scene_to_file("res://sahneler/ana_menu.tscn"))
		_kutu.add_child(menu)

func _daire(r: int, renk: Color) -> ImageTexture:
	var im := Image.create(r, r, false, Image.FORMAT_RGBA8)
	var m := (r - 1) * 0.5
	for y in r:
		for x in r:
			var d := Vector2(x - m, y - m).length() / m
			im.set_pixel(x, y, Color(renk, clampf((1.0 - d) * 4.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)

func _bolum(ad: String) -> void:
	var l := Label.new()
	l.text = Turkce.buyuk(ad)
	l.add_theme_color_override("font_color", Color(0.95, 0.75, 0.4))
	l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.22))
	_kutu.add_child(l)
	var ayrac := HSeparator.new()
	_kutu.add_child(ayrac)

func _satir(ad: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, _u * 0.55)
	h.add_theme_constant_override("separation", int(_u * 0.15))
	var l := Label.new()
	l.text = ad
	l.custom_minimum_size = Vector2(_u * 3.0, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	_kutu.add_child(h)
	return h

func _profil_goster(profil: OptionButton) -> void:
	grafik_degisti.emit()
	profil.select(Ayarlar.profil_no() + 1)

func _sinir_goster(sinir: OptionButton) -> void:
	sinir.select(sinir.get_item_index(Ayarlar.kare_siniri))

func _kaydirici(ad: String, alan: String, en_az: float, en_cok: float, adim: float, bicim: String, carpan := 1.0) -> void:
	var h := _satir(ad)
	var s := HSlider.new()
	s.min_value = en_az
	s.max_value = en_cok
	s.step = adim
	s.value = Ayarlar.get(alan)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, _u * 0.35)
	# Dokunmatikte kaydırma çubuğu kaydırılabilir listeyle çakışır: - / + düğmeleri
	var eksi := Button.new()
	eksi.text = "−"
	eksi.custom_minimum_size = Vector2(_u * 0.6, _u * 0.5)
	eksi.pressed.connect(func(): s.value = clampf(s.value - adim * _dugme_adimi(en_az, en_cok, adim), en_az, en_cok))
	h.add_child(eksi)
	h.add_child(s)
	var arti := Button.new()
	arti.text = "+"
	arti.custom_minimum_size = Vector2(_u * 0.6, _u * 0.5)
	arti.pressed.connect(func(): s.value = clampf(s.value + adim * _dugme_adimi(en_az, en_cok, adim), en_az, en_cok))
	h.add_child(arti)
	var deger := Label.new()
	deger.custom_minimum_size = Vector2(_u * 0.9, 0)
	deger.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	deger.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(deger)
	var yaz := func(v: float):
		if bicim.contains("%d"):
			deger.text = bicim % int(roundf(v * carpan))
		else:
			deger.text = bicim % (v * carpan)
	yaz.call(s.value)
	if alan in Ayarlar.PROFIL_ALANLARI:
		grafik_degisti.connect(func():
			s.set_value_no_signal(Ayarlar.get(alan))
			yaz.call(s.value))
	s.value_changed.connect(func(v: float):
		yaz.call(v)
		Ayarlar.ata(alan, v))

## Düğmeye her basışta aralığın yaklaşık onda biri kadar değişsin.
func _dugme_adimi(en_az: float, en_cok: float, adim: float) -> float:
	return maxf(1.0, roundf((en_cok - en_az) / adim / 10.0))

func _secim(ad: String, alan: String) -> void:
	var h := _satir(ad)
	var d := Button.new()
	d.toggle_mode = true
	d.button_pressed = Ayarlar.get(alan)
	d.text = "Açık" if d.button_pressed else "Kapalı"
	d.custom_minimum_size = Vector2(_u * 1.4, _u * 0.5)
	if alan in Ayarlar.PROFIL_ALANLARI:
		grafik_degisti.connect(func():
			d.set_pressed_no_signal(Ayarlar.get(alan))
			d.text = "Açık" if d.button_pressed else "Kapalı")
	d.toggled.connect(func(v: bool):
		d.text = "Açık" if v else "Kapalı"
		Ayarlar.ata(alan, v))
	h.add_child(d)

func _kademe(ad: String, alan: String, adlar: Array) -> void:
	var h := _satir(ad)
	var grup := ButtonGroup.new()
	for i in adlar.size():
		var d := Button.new()
		d.toggle_mode = true
		d.button_group = grup
		d.text = adlar[i]
		d.button_pressed = Ayarlar.get(alan) == i
		d.custom_minimum_size = Vector2(_u * 1.2, _u * 0.5)
		if alan in Ayarlar.PROFIL_ALANLARI:
			grafik_degisti.connect(func(): d.button_pressed = Ayarlar.get(alan) == i)
		d.pressed.connect(func(): Ayarlar.ata(alan, i))
		h.add_child(d)

## Savaştan açıldıysa kapanınca fare yeniden kilitlenir (tıklama tarayıcının istediği izni verir)
var _fare_kilitliydi := false

func _kapat() -> void:
	acik = false
	if _fare_kilitliydi and Savas.ornek != null and Savas.ornek.savasiyor():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false
	if Dokunmatik.ornek:
		Dokunmatik.ornek.sifirla()
	queue_free()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_kapat()
		get_viewport().set_input_as_handled()
