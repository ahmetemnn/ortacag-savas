class_name HaritaArayuz
extends Control
## Kampanya haritasının ekran arayüzü: üst bilgi çubuğu, düğmeler, haber akışı
## ve pencereler (başlangıç seçimi, karşılaşma, yerleşim, sonuç).

const ZaferArayuz := preload("res://kod/kampanya/zafer_arayuz.gd")
const ImparatorlukArayuz := preload("res://kod/kampanya/imparatorluk_arayuz.gd")
const KanunArayuz := preload("res://kod/kampanya/kanun_arayuz.gd")
var u := 72.0
var _ust: Label
var _durum: Dictionary = {}
var _durum_panel: PanelContainer
var _karakter_dugme: Button
var _haber: Label
var _tarih: Label
var _rozet: Label
var _zaman_dugmeleri := {}
var _ordum: Button
var _kart: Control
var _ipucu: Control
var _ipucu_sure := 0.0
var _pencere: Control
var _mesaj: Label
var _mesaj_sure := 0.0
var _tema: Theme
var _harita_kontrol: HBoxContainer
var _etiket_secim: OptionButton
var _yakin_b: Button
var _uzak_b: Button
var _ticaret_aciklama: Label
var _kesif_kontrol: HBoxContainer
var _kesif_dugme := {}

var _olcu := Vector2.ZERO
var _olcu_pay := Vector3.ZERO

## Telefon çevrilince, tarayıcı çubuğu açılıp kapanınca ya da kenar payı değişince arayüz yeni ölçüyle kurulur.
## Açık pencere bozulmasın diye kapanması beklenir. Döner: yeniden kuruldu mu
func _olcu_denetle() -> bool:
	var b := get_viewport().get_visible_rect().size
	var ayni := absf(b.x - _olcu.x) < _olcu.x * 0.03 and absf(b.y - _olcu.y) < _olcu.y * 0.03 and (GuvenliAlan.pay(b) - _olcu_pay).length() < b.x * 0.004
	if ayni or b.y > b.x or pencere_acik() or AyarMenusu.acik:
		return false
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_ipucu = null
	_ready()
	return true

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_olcu = get_viewport().get_visible_rect().size
	_olcu_pay = GuvenliAlan.pay(_olcu)
	u = GuvenliAlan.arayuz_birimi(_olcu)
	var kenar := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
	_tema = Tema.olustur(u)
	theme = _tema
	add_child(HaritaEtiketleri.new())

	# Sol üst: durum ve yük
	_ust = Label.new()
	_ust.position = Vector2(kenar.x + u * 0.25, kenar.y + u * 0.15)
	_ust.add_theme_font_override("font", Tema.baslik_fontu())
	_ust.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	_ust.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_ust.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_ust.add_theme_constant_override("outline_size", int(u * 0.08))
	add_child(_ust)
	# Haber akışı: alt çubuğun hemen üstünde, solda
	_haber = Label.new()
	_haber.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	_haber.add_theme_color_override("font_outline_color", Color.BLACK)
	_haber.add_theme_constant_override("outline_size", int(u * 0.07))
	_haber.modulate = Color(1, 0.93, 0.78)
	add_child(_haber)
	_mesaj = Label.new()
	_mesaj.z_index = 10  # açık pencerenin üstünde de okunur
	_mesaj.anchor_right = 1.0
	_mesaj.offset_top = u * 1.4
	_mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mesaj.add_theme_font_override("font", Tema.baslik_fontu())
	_mesaj.add_theme_font_size_override("font_size", Tema.boy(u * 0.32))
	_mesaj.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_mesaj.add_theme_color_override("font_outline_color", Color.BLACK)
	_mesaj.add_theme_constant_override("outline_size", int(u * 0.09))
	add_child(_mesaj)
	# Çubuk en az 20 birim ister; 16:9 ve daha kare ekranda küçülür ki Menü dışarıda kalmasın
	var tam := u
	u = minf(u, (get_viewport().get_visible_rect().size.x - kenar.x * 2.0) / 21.0)
	_alt_cubuk()
	u = tam
	_harita_kontrolu()
	add_child(Rehber.new(self))
	Ayarlar.degisti.connect(func():
		_tema = Tema.olustur(u)
		theme = _tema)

## Üst sağda dokunmatik harita kontrolü. Filtre sadece etiket/bağ görünümünü
## değiştirir; dünyadaki gerçek yerleşim ve ordular hâlâ seçilebilir.
func _harita_kontrolu() -> void:
	_harita_kontrol = HBoxContainer.new()
	_harita_kontrol.anchor_left = 1.0
	_harita_kontrol.anchor_right = 1.0
	var kenar := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
	_harita_kontrol.offset_left = -u * 5.35 - kenar.x
	_harita_kontrol.offset_right = -u * 0.2 - kenar.x
	_harita_kontrol.offset_top = u * 0.15 + kenar.y
	_harita_kontrol.offset_bottom = u * 0.9 + kenar.y
	_harita_kontrol.add_theme_constant_override("separation", int(u * 0.08))
	_harita_kontrol.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_harita_kontrol)
	_etiket_secim = OptionButton.new()
	_etiket_secim.tooltip_text = "Ticaret: düz turkuaz açık, kesik kırmızı kapalı. Bağlar fiziksel yol değildir."
	_etiket_secim.custom_minimum_size = Vector2(u * 3.25, u * 0.7)
	_etiket_secim.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
	for ad in ["Tüm etiketler", "Yerleşimler", "Ordular", "Ticaret bağları"]:
		_etiket_secim.add_item(ad)
	_etiket_secim.item_selected.connect(func(i: int):
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek.etiketler(i))
	_harita_kontrol.add_child(_etiket_secim)
	_uzak_b = Button.new()
	_yakin_b = Button.new()
	for b in [_uzak_b, _yakin_b]:
		b.custom_minimum_size = Vector2(u * 0.8, u * 0.7)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.36))
		_harita_kontrol.add_child(b)
	_uzak_b.text = "−"
	_yakin_b.text = "+"
	_uzak_b.tooltip_text = "Uzaklaştır"
	_yakin_b.tooltip_text = "Yakınlaştır"
	_uzak_b.pressed.connect(func():
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek.yakinlastir(1.25))
	_yakin_b.pressed.connect(func():
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek.yakinlastir(0.8))
	_kesif_kontrol = HBoxContainer.new()
	_kesif_kontrol.anchor_left = 1.0
	_kesif_kontrol.anchor_right = 1.0
	_kesif_kontrol.offset_left = -u * 11.0  # kuşatmada dördüncü düğme de sığar
	_kesif_kontrol.offset_right = -u * 0.2 - kenar.x
	_kesif_kontrol.offset_top = u * 1.45 + kenar.y
	_kesif_kontrol.alignment = BoxContainer.ALIGNMENT_END
	_kesif_kontrol.add_theme_constant_override("separation", int(u * 0.08))
	add_child(_kesif_kontrol)
	for t in [["kusatma", "Kuşatma", func():
		if not Kampanya.savunma.is_empty():
			_savunma_penceresi(Kampanya.yerlesim_bul(Kampanya.savunma["yer"]))
		else:
			_kusatma_penceresi(Kampanya.Kusatma.yeri())], ["dolas", "Kampta dolaş", _kampta_dolas], ["gozcu", "Gözcü", _gozcu], ["kamp", "Kamp", func(): _hal("kamp")], ["pusu", "Pusu", func(): _hal("pusu")]]:
		var kb := _dugme(_kesif_kontrol, t[1], t[2])
		kb.custom_minimum_size = Vector2(u * 1.7, u * 0.7)
		kb.toggle_mode = true
		_kesif_dugme[t[0]] = kb
	_ticaret_aciklama = Label.new()
	_ticaret_aciklama.anchor_left = 1.0
	_ticaret_aciklama.anchor_right = 1.0
	_ticaret_aciklama.offset_left = -u * 7.8 - kenar.x
	_ticaret_aciklama.offset_right = -u * 0.2 - kenar.x
	_ticaret_aciklama.offset_top = u * 0.98 + kenar.y
	_ticaret_aciklama.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ticaret_aciklama.add_theme_font_size_override("font_size", Tema.boy(u * 0.21))
	_ticaret_aciklama.add_theme_color_override("font_outline_color", Color.BLACK)
	_ticaret_aciklama.add_theme_constant_override("outline_size", int(u * 0.05))
	_ticaret_aciklama.text = "Düz turkuaz: açık · kesik kırmızı: kapalı"
	_ticaret_aciklama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticaret_aciklama.hide()
	add_child(_ticaret_aciklama)

func _kampta_dolas() -> void:
	var h: String = KampSahnesi.ac(get_tree())
	if h != "":
		kisa_mesaj(h)

func _gozcu() -> void:
	var h: String = Kampanya.Kesif.gozcu_yolla()
	kisa_mesaj(h if h != "" else "Gözcüler yola çıktı. %d saat boyunca uzağı göreceksin." % int(Kampanya.Kesif.GOZCU_SURE))

## Kamp ve pusu: ordu durur; yürüyüş emri ikisini de bozar.
func _hal(yeni: String) -> void:
	var Kesif := Kampanya.Kesif
	if Kesif.hal() == yeni:
		Kesif.hal_sec("")
		return
	var h: String = Kesif.hal_sec(yeni)
	if h != "":
		kisa_mesaj(h)
		return
	if is_instance_valid(HaritaSahne.ornek):
		HaritaSahne.ornek.emri_iptal()
		HaritaSahne.ornek.zaman_hizi = 3 if yeni == "kamp" else 1
	kisa_mesaj("Kamp kuruldu" if yeni == "kamp" else "Pusudasın: yaklaşan düşman dağınık yakalanır")

## Alt çubuk: solda ordu durumu, ortada tarih ve zaman düğmeleri, sağda altın ve menü simgeleri.
func _alt_cubuk() -> void:
	var kenar := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
	var p := PanelContainer.new()
	var st := Tema.panel(u, false, 0.94)
	st.content_margin_top = u * 0.08
	st.content_margin_bottom = u * 0.06 + kenar.z
	st.content_margin_left = u * 0.3 + kenar.x
	st.content_margin_right = u * 0.2 + kenar.x
	p.add_theme_stylebox_override("panel", st)
	p.anchor_left = 0.0
	p.anchor_right = 1.0
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_top = -u * 1.3 - kenar.z
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(p)
	_durum_panel = p
	# Büyük yazıda ya da uzun adlarda çubuk ekrandan genişse sığana dek küçülür: Menü hep erişilir
	p.minimum_size_changed.connect(_cubugu_sigdir)
	p.resized.connect(_cubugu_sigdir)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.16))
	p.add_child(h)
	# Sol: ordu durumu
	var sol := HBoxContainer.new()
	sol.add_theme_constant_override("separation", int(u * 0.18))
	sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sol)
	for ad: String in ["asker", "yiyecek", "moral", "can"]:
		_durum_kutusu(sol, ad)
	# Orta: tarih + zaman
	var orta := VBoxContainer.new()
	orta.add_theme_constant_override("separation", 0)
	orta.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(orta)
	_tarih = Label.new()
	_tarih.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tarih.add_theme_font_override("font", Tema.baslik_fontu())
	_tarih.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
	_tarih.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	orta.add_child(_tarih)
	var zh := HBoxContainer.new()
	zh.alignment = BoxContainer.ALIGNMENT_CENTER
	zh.add_theme_constant_override("separation", int(u * 0.08))
	orta.add_child(zh)
	for z in [[0, "dur"], [1, "oynat"], [3, "hizli"]]:
		var b := _simge_dugme(zh, z[1], "", func(): _zaman(z[0]), u * 0.62)
		b.toggle_mode = true
		_zaman_dugmeleri[z[0]] = b
	# Sağ: altın + menü simgeleri
	var sag := HBoxContainer.new()
	sag.add_theme_constant_override("separation", int(u * 0.07))
	sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(sag)
	_durum_kutusu(sag, "altin")
	_durum_kutusu(sag, "un")
	var ara := Control.new()
	ara.custom_minimum_size.x = u * 0.15
	sag.add_child(ara)
	_karakter_dugme = _simge_dugme(sag, "karakter", "Karakter", karakter_penceresi)
	_rozet = Label.new()
	_rozet.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
	_rozet.add_theme_color_override("font_color", Color.WHITE)
	_rozet.add_theme_color_override("font_outline_color", Color(0.6, 0.1, 0.05))
	_rozet.add_theme_constant_override("outline_size", int(u * 0.1))
	_rozet.position = Vector2(u * 0.62, -u * 0.05)
	_karakter_dugme.add_child(_rozet)
	_simge_dugme(sag, "e_canta", "Envanter", func(): envanter_penceresi())
	_simge_dugme(sag, "ordu", "Ordu", _ordu_penceresi)
	_simge_dugme(sag, "haber", "Günlük", gunluk_penceresi)
	_simge_dugme(sag, "ansiklopedi", "Dünya", func(): Ansiklopedi.ac(self))
	_simge_dugme(sag, "klan", "Klan", func(): Klan.ac(self))
	_simge_dugme(sag, "cikis", "Menü", _menu_penceresi)
	# Ordum: çubuğun üstünde, sağda yüzen düğme
	var od := Control.new()
	od.anchor_left = 1.0
	od.anchor_right = 1.0
	od.anchor_top = 1.0
	od.anchor_bottom = 1.0
	od.offset_left = -u * 1.15 - kenar.x
	od.offset_top = -u * 2.3 - kenar.z
	od.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(od)
	_ordum = _simge_dugme(od, "hedef", "", func(): HaritaSahne.ornek.ordumu_goster(), u * 0.8)

func _cubugu_sigdir() -> void:
	var gen := get_viewport().get_visible_rect().size.x
	var o := minf(1.0, gen / maxf(1.0, _durum_panel.get_combined_minimum_size().x))
	_durum_panel.pivot_offset = Vector2(0, _durum_panel.size.y)
	_durum_panel.scale = Vector2(o, o)

func _menu_penceresi() -> void:
	_pencere_ac("Menü", "", [
		["Kaydet", func():
			if Kampanya.elle_kaydet():
				kisa_mesaj("Oyun kaydedildi")],
		["Ayarlar", func():
			_pencere_kapat()
			AyarMenusu.ac(get_parent())],
		["Ana menü", func():
			if Kampanya.kaydet():
				get_tree().change_scene_to_file("res://sahneler/ana_menu.tscn")],
		["Devam et", _pencere_kapat]], 9.0)

func _durum_kutusu(ebeveyn: Control, ad: String) -> void:
	var k := VBoxContainer.new()
	k.add_theme_constant_override("separation", -int(u * 0.04))
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	ebeveyn.add_child(k)
	k.mouse_filter = Control.MOUSE_FILTER_STOP
	k.gui_input.connect(func(e: InputEvent):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			ipucu_goster(ad, k))
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", int(u * 0.07))
	k.add_child(ust)
	ust.add_child(Ikon.kutu(ad, u * 0.48))
	var l := Label.new()
	l.add_theme_font_override("font", Tema.kalin_font())
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.36))
	ust.add_child(l)
	var alt := Label.new()
	alt.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	alt.add_theme_color_override("font_color", Tema.SOLUK)
	alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.add_child(alt)
	_durum[ad] = [l, alt]

func _durum_yaz(ad: String, deger: String, alt: String, uyari := false) -> void:
	var l: Label = _durum[ad][0]
	l.text = deger
	l.add_theme_color_override("font_color", Color(1, 0.5, 0.42) if uyari else Tema.YAZI)
	(_durum[ad][1] as Label).text = alt

## Simgeli düğme (alt çubuk ve menüler); metin boşsa yalnız simge
func _simge_dugme(ebeveyn: Control, simge: String, metin: String, f: Callable, boyut := 0.0) -> Button:
	var b := Button.new()
	b.icon = Ikon.doku(simge)
	b.expand_icon = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("icon_normal_color", Tema.ALTIN)
	b.add_theme_color_override("icon_hover_color", Tema.ALTIN_ACIK)
	b.add_theme_color_override("icon_pressed_color", Color(1, 0.95, 0.8))
	b.add_theme_constant_override("icon_max_width", int(u * 0.46))
	if metin != "":
		b.text = metin
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.17))
		b.add_theme_constant_override("h_separation", 0)
		var st := Tema.dugme(u, "normal")
		b.custom_minimum_size = Vector2(u * 1.0, u * 1.12)
		for d in ["normal", "hover", "pressed", "disabled"]:
			var k := Tema.dugme(u, d)
			k.content_margin_left = u * 0.03
			k.content_margin_right = u * 0.03
			k.content_margin_top = u * 0.08
			k.content_margin_bottom = u * 0.04
			b.add_theme_stylebox_override(d, k)
		st = null
	else:
		var y := boyut if boyut > 0.0 else u * 0.7
		b.custom_minimum_size = Vector2(y * 1.25, y)
		b.add_theme_constant_override("icon_max_width", int(y * 0.55))
		for d in ["normal", "hover", "pressed", "disabled"]:
			var k := Tema.dugme(u, d)
			k.set_content_margin_all(u * 0.05)
			b.add_theme_stylebox_override(d, k)
	b.pressed.connect(f)
	ebeveyn.add_child(b)
	return b

func _zaman(hiz: int) -> void:
	HaritaSahne.ornek.zaman_hizi = hiz

func _dugme(ebeveyn: Control, metin: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(0, u * 0.88)
	b.pressed.connect(f)
	b.focus_mode = Control.FOCUS_NONE
	ebeveyn.add_child(b)
	return b

func _process(delta: float) -> void:
	_olcu_denetle()
	var K = Kampanya
	if _pencere == null and K.aile.has("duyuru"):  # klanın başındaki kişi öldü
		var duyuru: String = K.aile["duyuru"]
		K.aile.erase("duyuru")
		_pencere_ac("Klanın yeni reisi", duyuru + "\nMülklerin, ordun ve becerilerin yerinde kaldı. Ünün beşte biri, ordunun morali 15%s azaldı." % (", halk desteği 15" if K.statu == "kral" else ""), [["Aile sayfası", func(): _aile_penceresi()], ["Devam", _pencere_kapat]], 12.0)
	if K.aktif and not K.ordular.is_empty():
		var o: Dictionary = K.oyuncu()
		var b: Dictionary = o["birlik"]
		var saat := int(fmod(K.saat, 24.0))
		var net: int = K.Maliye.gunluk_net()
		_ust.text = "%s  ·  Yük %d/%d%s" % [_statu_metni(), K.yuk_agirligi(o), K.kapasite(o), "" if K.Ikmal.yorgunluk_etkisi() <= 0.0 else "  ·  " + K.Ikmal.yorgunluk_adi()]
		_tarih.text = "%d. Gün  ·  %02d:00" % [K.gun(), saat]
		_durum_yaz("altin", str(K.altin), "%s%d/gün" % ["+" if net >= 0 else "", net], K.altin < 50)
		_durum_yaz("un", str(K.un), "ün")
		_durum_yaz("asker", str(Kampanya.toplam(b)), "en çok %d" % K.ordu_siniri())
		_durum_yaz("can", "%%%d" % int(K.can_yuzde), "can", K.can_yuzde < 40)
		_durum_yaz("moral", str(int(K.moral)), "moral", K.moral < 30)
		_durum_yaz("yiyecek", str(K.yiyecek_gunu()), "gün yemek", K.Ikmal.toplam_gun(o) < 2)
		_haber.text = "\n".join(K.olaylar.slice(0, 2))
		var ey := get_viewport().get_visible_rect().size.y
		var kenar := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
		_haber.position = Vector2(kenar.x + u * 0.3, ey - kenar.z - u * 1.35 - u * 0.4 * mini(2, K.olaylar.size()))
		var h := HaritaSahne.ornek
		if h == null:
			return
		h.duraklat = pencere_acik() or AyarMenusu.acik
		for z in _zaman_dugmeleri:
			(_zaman_dugmeleri[z] as Button).set_pressed_no_signal(z == h.zaman_hizi)
	_ust.visible = K.aktif
	_haber.visible = K.aktif
	_durum_panel.visible = K.aktif
	_harita_kontrol.visible = K.aktif and not pencere_acik()
	_kesif_kontrol.visible = _harita_kontrol.visible and not K.ordular.is_empty()
	if _kesif_kontrol.visible:
		_kesif_dugme["kusatma"].visible = (K.Kusatma.etkin() and K.Kusatma.gecerli(K.Kusatma.yeri())) or not K.savunma.is_empty()
		_kesif_dugme["kusatma"].text = "Savunma" if not K.savunma.is_empty() else "Kuşatma"
		_kesif_dugme["kusatma"].set_pressed_no_signal(false)
		_kesif_dugme["gozcu"].set_pressed_no_signal(K.Kesif.gozcu_kalan() > 0.0)
		_kesif_dugme["kamp"].set_pressed_no_signal(K.Kesif.hal() == "kamp")
		_kesif_dugme["dolas"].visible = K.Kamp.engel() == ""
		_kesif_dugme["dolas"].set_pressed_no_signal(false)
		_kesif_dugme["pusu"].set_pressed_no_signal(K.Kesif.hal() == "pusu")
	_ticaret_aciklama.visible = _harita_kontrol.visible and is_instance_valid(HaritaSahne.ornek) and HaritaSahne.ornek.etiket_filtre == HaritaSahne.EtiketFiltre.TICARET
	if is_instance_valid(HaritaSahne.ornek):
		_uzak_b.disabled = HaritaSahne.ornek.mesafe >= HaritaSahne.ZOOM_MAX
		_yakin_b.disabled = HaritaSahne.ornek.mesafe <= HaritaSahne.ZOOM_MIN
	var bek: int = K.ozellik_puan + K.odak_puan + K.bekleyen_perk()
	_rozet.text = "+%d" % bek if bek > 0 else ""
	_ordum.get_parent().visible = K.aktif
	if _ipucu != null:
		_ipucu_sure -= delta
		if _ipucu_sure <= 0.0 or pencere_acik():
			_ipucu.queue_free()
			_ipucu = null
	if _mesaj_sure > 0.0:
		_mesaj_sure -= delta
		_mesaj.modulate.a = clampf(_mesaj_sure, 0.0, 1.0)

func kisa_mesaj(m: String, sure := 2.0) -> void:
	_mesaj.text = m
	_mesaj_sure = sure

## İçeriği ekrandan büyük pencere (büyük yazı, dar ekran) sığana kadar küçülür.
func _sigdir(p: Control, kok: Control) -> void:
	var ek := get_viewport().get_visible_rect().size
	var pay := GuvenliAlan.pay(ek)
	var yer := ek - Vector2(pay.x * 2.0, pay.y + pay.z) - Vector2(u, u) * 0.3
	var o := minf(1.0, minf(yer.x / maxf(1.0, p.size.x), yer.y / maxf(1.0, p.size.y)))
	kok.pivot_offset = Vector2.ZERO if kok == p else kok.size * 0.5
	kok.scale = Vector2(o, o)
	if kok != p:  # içerik ekrandan uzunsa kök de uzar; ortası ekranın ortasında kalsın
		kok.position = (ek - kok.size).min(Vector2.ZERO) * 0.5
	elif o < 1.0:  # küçülen tam pencere ekranın ortasında durur
		p.position.x = (ek.x - p.size.x * o) * 0.5

func pencere_acik() -> bool:
	return _pencere != null

func _pencere_kapat() -> void:
	if is_instance_valid(_kayan):
		_kayan_yer = _kayan.scroll_vertical
		_kayan = null
	if _pencere != null:
		_pencere.queue_free()
		_pencere = null
	Ses.ortam_muzik("", "sakin")

## Pencere. tam=true: ekranı kaplayan, başlık çubuklu ve kapatma düğmeli tam ekran;
## sekme verilirse üstte Karakter / Yetenekler / Ordu / Krallık sekmeleri çıkar.
func _pencere_ac(baslik: String, metin: String, dugmeler: Array, genislik := 10.0, tam := false, sekme := "") -> VBoxContainer:
	_pencere_kapat()
	var perde := ColorRect.new()
	perde.color = Color(0.02, 0.015, 0.01, 0.82 if tam else 0.55)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	_pencere = perde
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(u * 0.12))
	if tam:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var kenar := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
		p.offset_left = u * 0.25 + kenar.x
		p.offset_right = -u * 0.25 - kenar.x
		p.offset_top = u * 0.2 + kenar.y
		p.offset_bottom = -u * 0.2 - kenar.z
		perde.add_child(p)
		p.add_child(v)
		p.resized.connect(_sigdir.bind(p, p))
	else:
		var merkez := CenterContainer.new()
		merkez.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		perde.add_child(merkez)
		merkez.add_child(p)
		v.custom_minimum_size = Vector2(u * genislik, 0)
		p.add_child(v)
		p.resized.connect(_sigdir.bind(p, merkez))
		merkez.resized.connect(_sigdir.bind(p, merkez))  # pencere açıkken ekran küçülürse
	if baslik != "" or tam:
		var ust := HBoxContainer.new()
		v.add_child(ust)
		var bos := Control.new()
		bos.custom_minimum_size.x = u * 0.8
		ust.add_child(bos)
		var l := Tema.baslik(baslik, u, 0.48)
		l.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
		ust.add_child(l)
		if tam:
			_simge_dugme(ust, "kapat", "", _pencere_kapat, u * 0.62)
		else:
			bos.custom_minimum_size.x = 0
		var ay := Tema.ayrac(u)
		ay.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ay.custom_minimum_size.x = u * (genislik * 0.6 if not tam else 8.0)
		v.add_child(ay)
	if sekme != "":
		var sh := HBoxContainer.new()
		sh.alignment = BoxContainer.ALIGNMENT_CENTER
		sh.add_theme_constant_override("separation", int(u * 0.1))
		v.add_child(sh)
		for t in [["karakter", "Karakter", karakter_penceresi], ["envanter", "Envanter", func(): envanter_penceresi()], ["yetenek", "Gelişim", _yetenek_penceresi],
				["ordu", "Ordu", _ordu_penceresi], ["krallik", "Krallıklar", _krallik_penceresi]]:
			var tb := Button.new()
			tb.text = t[1]
			tb.focus_mode = Control.FOCUS_NONE
			tb.custom_minimum_size = Vector2(u * 2.3, u * 0.62)
			tb.toggle_mode = true
			tb.button_pressed = t[0] == sekme
			if t[0] != sekme:
				tb.pressed.connect(t[2])
			sh.add_child(tb)
	if metin != "":
		var l := Label.new()
		l.text = metin
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if tam:
			l.add_theme_color_override("font_color", Tema.SOLUK)
			l.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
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
	if tam:
		v.alignment = BoxContainer.ALIGNMENT_BEGIN
		for c in v.get_children():
			if c is ScrollContainer:
				c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return v

## Yerleşim menüsü: solda yerleşimin çizimi, sağda açıklama ve alt alta seçenekler.
## secenekler: [metin, işlev, simge]
func _oyun_menusu(y: Dictionary, metin: String, secenekler: Array) -> void:
	_pencere_kapat()
	Ses.ortam_muzik("sehir" if y["tur"] == "sehir" else "", "sakin")
	var K = Kampanya
	var perde := ColorRect.new()
	perde.color = Color(0.02, 0.015, 0.01, 0.6)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	_pencere = perde
	var merkez := CenterContainer.new()
	merkez.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perde.add_child(merkez)
	var p := PanelContainer.new()
	merkez.add_child(p)
	p.resized.connect(_sigdir.bind(p, merkez))
	merkez.resized.connect(_sigdir.bind(p, merkez))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.3))
	p.add_child(h)
	var resim := YerlesimResmi.new()
	resim.custom_minimum_size = Vector2(u * 4.8, u * 8.2)
	resim.tur = y["tur"]
	resim.renk = K.kr(y["krallik"])["renk"]
	resim.biyom = K.biyom(y["konum"].x, y["konum"].y)
	resim.tohum = hash(y["ad"])
	resim.clip_contents = true
	h.add_child(resim)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(u * 10.2, u * 8.2)
	v.add_theme_constant_override("separation", int(u * 0.1))
	h.add_child(v)
	v.add_child(Tema.baslik(y["ad"], u, 0.55))
	var ay := Tema.ayrac(u)
	ay.custom_minimum_size.x = u * 6.0
	ay.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ay)
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
	v.add_child(l)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	# İki sütun: şehirde on beş seçenek var, tek sütunda ancak dördü görünüyordu
	var liste := GridContainer.new()
	liste.columns = 2 if secenekler.size() > 4 else 1
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_theme_constant_override("h_separation", int(u * 0.1))
	liste.add_theme_constant_override("v_separation", int(u * 0.08))
	sc.add_child(liste)
	for s in secenekler:
		var b := Button.new()
		b.text = "  " + s[0]
		b.icon = Ikon.doku(s[2])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(u * 0.42))
		b.add_theme_color_override("icon_normal_color", Tema.ALTIN)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", Tema.govde_fontu())
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.32))
		b.add_theme_color_override("font_color", Tema.YAZI)
		b.custom_minimum_size = Vector2(0, u * 0.86)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # uzun seçenekte fiyat ve ödül kesilmesin
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(s[1])
		liste.add_child(b)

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
	metin += K.Kesif.komutan_bilgisi(d) + K.Ikmal.uyari(o) + K.Kusatma.savas_notu(d)
	var h := HaritaSahne.ornek
	var pusu: bool = K.Kesif.pusuya_dustu(d)
	var kusatilan: Dictionary = K.yerlesim_bul(d.get("hedef_yer", ""))
	if pusu:
		metin += "\n\nPusudasın. Düşman dağınık yakalandı, gücü ve morali düşük."
	_pencere_ac("Pusuya düştüler!" if pusu else "Karşılaşma!", metin, [
		["Savaş (kendin)", func(): _pencere_kapat(); h.savas_sec(d, "kendin")],
		["Otomatik çöz", func(): _pencere_kapat(); h.savas_sec(d, "otomatik")],
		["Surlara dön", func(): _savunma_penceresi(K.yerlesim_bul(K.savunma["yer"]))] if K.savunma.get("yer", "") == d.get("hedef_yer", "?") and d.get("durum", "") == "kusat" else ["Kaç (kuşatma kalkar)" if K.Kusatma.etkin() else "Kaç", func(): _pencere_kapat(); h.savas_sec(d, "kac")],
	] + ([["Surlara gir", func():
		var hs: String = K.Kusatma.savunmaya_katil(kusatilan)
		if hs == "":
			_savunma_penceresi(kusatilan)
		else:
			kisa_mesaj(hs)]] if d.get("durum", "") == "kusat" and K.savunma.is_empty() and not kusatilan.is_empty() and K.Kusatma.savunulabilir(kusatilan) else [])
		+ ([["Lordla konuş", func(): _lord_konusma(d["ad"], func(): karsilasma_ac(d), "", false)]] if d["tur"] == "lord" else [])
		+ ([["Krallığı adına görüş", func(): _krallik_gorusme(d["krallik"], d)]] if d["tur"] == "lord" and (K.statu == "kral" or K.statu == "bagimsiz") else []), 12.0)
	Ses.ortam_muzik("", "gerilim")

static func _biyom_adi(b: String) -> String:
	return {"ova": "ova", "orman": "orman", "bozkir": "bozkır", "col": "çöl", "kar": "karlı dağ", "volkan": "volkanik kül toprağı", "kiyi": "soğuk kıyı", "dag": "dağlık"}.get(b, b)

func ordu_bilgisi(d: Dictionary) -> void:
	var K = Kampanya
	var kim := "Bağımsız"
	if d["krallik"] >= 0:
		kim = K.kr(d["krallik"])["ad"]
	if d["tur"] == "kervan":
		var hedef: String = d.get("hedef_yer", "?")
		_pencere_ac(d["ad"], "Senin kervanın · %d koruma\nSermaye: %d altın · Yük değeri: ~%d altın\nŞimdiye kadar getirdiği kâr: %d altın\nHedef: %s\nÇıkış fiyatlarıyla tahmini brüt kâr: %d altın" % [
			Kampanya.toplam(d["birlik"]), int(d["sermaye"]), K.yuk_degeri(d), int(d.get("kar", 0)), hedef, int(d.get("tahmin", 0))], [["Rota ver", _kervan_rotasi.bind(d, _pencere_kapat)], ["Tamam", _pencere_kapat]])
		return
	var dugmeler := [["Tamam", _pencere_kapat]]
	var ek := ""
	if d["tur"] == "lord" and d["krallik"] == K.OYUNCU_K:
		_lord_emir_penceresi(d)
		return
	if d["tur"] == "lord":
		ek = "\nKrallığınla ilişkin: %d" % int(K.iliski[d["krallik"]])
		dugmeler.append(["Lordla konuş", func(): _lord_konusma(d["ad"], func(): ordu_bilgisi(d))])
		dugmeler.append(["Krallığı adına görüş", func(): _krallik_gorusme(d["krallik"], d)])
		if K.statu == "bagimsiz":
			dugmeler.append(["Saldır (savaş açar)", func():
				K.savas_ilan_et(d["krallik"])
				_pencere_kapat()
				HaritaSahne.ornek.ordu_kovala(d)])
	_pencere_ac(d["ad"], "%s\n%d asker: %s%s\n\nSana karşı dostça davranıyorlar." % [kim, Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"]), ek], dugmeler)

func yerlesim_ac(y: Dictionary) -> void:
	var K = Kampanya
	Rehber.oldu("yerlesim")
	K.Hikaye.vardi(y["ad"])
	var is_haberi: Array[String] = K.Isler.vardi(y)
	var kr: Dictionary = K.kr(y["krallik"])
	var tur: String = {"sehir": "Şehir", "kale": "Kale", "koy": "Köy"}[y["tur"]]
	var metin: String = "%s · %s · Sahibi: %s\n%s" % [tur, K.IcSavas.ulke(int(y["krallik"])), y["sahip"], kr["tarif"]]
	var uz: Dictionary = Kultur.uzmanlik(int(y["krallik"]))
	if not uz.is_empty():
		metin += "\nUzmanlık: %s · %s stoku %%%d (uzman birliklere en çok +%%%d güç)" % [uz["ad"], K.MALLAR[uz["mal"]][0], int(K.kultur_doygunlugu(int(y["krallik"])) * 100.0), int(Kultur.AZAMI_BONUS * 100.0 if uz["birlik"] != "" else Kultur.KARMA_BONUS * 100.0)]
	if y.get("bagimsiz", false):
		metin = "%s · Bağımsız yerleşim · Yönetim: %s\nHiçbir krallığa bağlı değil; savaşta tarafsız, pazarı her zaman açık." % [tur, y["sahip"]]
		if K.himayede(y):
			metin += "\nHimayende: günlük %d altın haraç. Yakınındaki haydutları %d gün içinde temizle, yoksa meclis himayeyi bozar." % [K.himaye_geliri(y), K.HIMAYE_SABIR]
			if int(y.get("himaye_tehdit", 0)) > 0:
				metin += "\nTehdit: %d/%d gün." % [int(y["himaye_tehdit"]), K.HIMAYE_SABIR]
	var kesif: String = K.kesfet(y)
	if not kesif.is_empty():
		metin += "\n" + kesif
	var dusman: bool = K.oyuncuya_dusman(K.yer_krallik(y))
	var dugmeler := []
	if y.get("kamp_var", false):
		metin += "\nYakındaki haydut kampı köyü yoksullaştırıyor."
		for kamp in K.ordular:
			if kamp.get("kamp_koyu") == y.ad and K.dusman_mi(K.oyuncu(), kamp):
				dugmeler.append(["Kampa yürü (%d asker)" % Kampanya.toplam(kamp.birlik), func():
					_pencere_kapat()
					HaritaSahne.ornek.ordu_kovala(kamp), "asker"])
				break
	var bg: Dictionary = K.gorev("borc")
	if not bg.is_empty() and bg["hedef"] == y["ad"]:
		metin += "\n\nTefeci seni bekliyor: %d altın borcun var (%d. güne kadar)." % [K.BORC_TUTARI, int(bg["bitis"])]
		dugmeler.append(["Borcunu öde (%d)" % K.BORC_TUTARI, func():
			if K.altin < K.BORC_TUTARI:
				kisa_mesaj("Yeterli altının yok.")
				return
			kisa_mesaj(K.gorev_tamamla("borc"))
			yerlesim_ac(y), "altin"])
	var mg: Dictionary = K.gorev("mektup")
	if not mg.is_empty() and mg["hedef"] == y["ad"]:
		dugmeler.append(["Mektubu teslim et", func():
			kisa_mesaj(K.gorev_tamamla("mektup"))
			yerlesim_ac(y), "haber"])
	if not is_haberi.is_empty():
		metin += "\n\n" + "\n".join(is_haberi)
	for t in K.Isler.teslimler(y):
		dugmeler.append(["%s: %s" % [t[0]["ad"], t[1]], func():
			kisa_mesaj(K.Isler.teslim(t[0], y), 4.0)
			yerlesim_ac(y), "yuk"])
	if y["tur"] == "koy":
		metin += "\n" + K.KoyYasami.ozet(y)
	var ng: Dictionary = K.gorev("nakliye")
	if not ng.is_empty() and ng["hedef"] == y["ad"]:
		dugmeler.append(["Köyün yükünü teslim et (+%d altın)" % int(ng["ucret"]), func():
			var h: String = K.KoyYasami.nakliye_teslim(y)
			kisa_mesaj(h if h != "" else "Yük teslim edildi.")
			yerlesim_ac(y), "yuk"])
	if y.get("bagimsiz", false) and not K.himayede(y) and K.statu != "haydut":
		dugmeler.append(["Himaye teklif et (%d altın, günlük +%d)" % [K.himaye_bedeli(y), K.himaye_geliri(y)], func():
			var h: String = K.himaye_al(y)
			kisa_mesaj(h if h != "" else "%s artık himayende." % y["ad"])
			yerlesim_ac(y), "altin"])
	if K.Kusatma.savunulabilir(y):
		metin += "\n\nSurların önünde %s ordusu var!" % K.Kusatma.kusatan(y)["ad"]
		dugmeler.push_front(["Savunma" if K.Kusatma.savunmada(y) else "Savunmaya katıl", func():
			var hs: String = K.Kusatma.savunmaya_katil(y)
			_savunma_penceresi(y) if hs == "" else kisa_mesaj(hs), "kale"])
	var kapi: String = K.Kanun.kapi_engeli(y) if not dusman else ""
	if kapi != "":
		metin += "\n\n" + kapi
		dugmeler.append_array(KanunArayuz.kapi(self, y))
		dugmeler.append(["Ayrıl", _pencere_kapat, "kapi"])
		_oyun_menusu(y, metin, dugmeler)
		return
	if y["tur"] == "koy" and y["sahip"] != "Sen" and not (K.oyuncu_krallik >= 0 and K.yer_krallik(y) == K.oyuncu_krallik):
		dugmeler.append(["Köyü sıkıştır", func(): KanunArayuz.koy(self, y), "kilic"])
	var koyde_haydut: bool = K.statu == "haydut" and y["tur"] == "koy"
	if dusman and not koyde_haydut:
		metin += "\n\nBurası düşman toprağı. Burada asker ya da yiyecek bulamazsın."
		var yk: int = K.yer_krallik(y)
		if K.Kanun.azili(yk):
			metin += "\nBu ülkede azılı sayılıyorsun."
			dugmeler.append(["Cezanı öde · %d altın" % K.Kanun.ceza(yk), func():
				var hc: String = K.Kanun.ceza_ode(yk)
				K.kaydet()
				yerlesim_ac(y)
				kisa_mesaj(hc if hc != "" else "Adın listeden silindi"), "altin"])
		if K.kusatilabilir(y):
			metin += "\nGarnizon: %d asker (%s)" % [Kampanya.toplam(K.garnizon(y)), birlik_metni(K.garnizon(y))]
			dugmeler.append(["Kuşatma kampı" if K.Kusatma.burada(y) else "Kuşat", func(): _kusatma_penceresi(y), "kale"])
	else:
		if y["tur"] != "koy":
			metin += "\nGarnizon: %d asker" % Kampanya.toplam(K.garnizon(y))
			if K.Kusatma.sur_hasar(y) > 0.0:
				metin += "\nSurların sağlamlığı: %%%d%s" % [100 - ceili(K.Kusatma.sur_hasar(y) * 100.0), " (onarılıyor)" if y.get("sur_onarim", false) else ""]
				if y["sahip"] == "Sen" and not y.get("sur_onarim", false):
					dugmeler.append(["Surları onar (%d altın)" % K.Kusatma.onarim_bedeli(y), func():
						var ho: String = K.Kusatma.onar(y)
						yerlesim_ac(y)
						kisa_mesaj(ho if ho != "" else "Ustalar işe koyuldu"), "kale"])
		if y.has("atolye"):
			metin += "\nİşletmen: %s%s" % [K.ATOLYELER[y["atolye"]][0], " (%s yüzünden kapalı)" % K.atolye_kapali_nedeni(y) if K.atolye_kapali(y) else ""]
		metin += "\n\nGönüllüler: %s" % birlik_metni(y["gonullu"])
		if K.sehir_yonetilir(y):
			if K.Halk.isyanda(y):
				metin += "\nŞehir ayaklandı! Şehir yönetiminden uzlaş ya da isyancıları dağıt."
			elif String(K.Halk.deger(y, "dilekce")) != "":
				metin += "\nBir dilekçe yanıtını bekliyor: %s." % K.Halk.Dilekce.LISTE[K.Halk.deger(y, "dilekce")]["ad"]
			dugmeler.append(["Şehir yönetimi", func(): _sehir_yonet(y), "kale"])
		if K.deniz.liman_mi(y):
			dugmeler.append(["Deniz seferleri", K.deniz.pencere.bind(self, y), "balik"])
		dugmeler.append(["İş ilanları", func(): load("res://kod/kampanya/isler_arayuz.gd").ac(self, y), "haber"])
		if K.pazar_var(y) and K.statu != "haydut":
			dugmeler.append(["Pazar", func(): _pazar_penceresi(y), "pazar"])
		if K.Maliye.banker_engeli(y) == "":
			dugmeler.append(["Banker", func(): _banker_penceresi(y), "altin"])
		if y["tur"] == "koy" and K.statu != "haydut":
			dugmeler.append(["Köyde dolaş", func():
				var hata: String = SehirSahnesi.gir(get_tree(), y)
				if hata != "":
					kisa_mesaj(hata), "koy"])
		if y["tur"] == "sehir":
			dugmeler.append(["Şehirde dolaş", func():
				var hata: String = SehirSahnesi.gir(get_tree(), y)
				if hata != "":
					kisa_mesaj(hata), "kapi"])
			dugmeler.append(["Taverna", func(): _taverna_penceresi(y), "taverna"])
			dugmeler.append(["Silahçı (eşya al-sat)", func(): envanter_penceresi(y, "dukkan"), "demirci"])
			dugmeler.append(["Demirci ocağı (silah döv)", func(): load("res://kod/kampanya/demirci_arayuz.gd").ac(self, y, func(): yerlesim_ac(y)), "demirci"])
		if not K.Kanun.kelle_ilani(y).is_empty():
			dugmeler.append(["Kelle ilanı", func(): KanunArayuz.kelle(self, y), "hedef"])
		if K.turnuva_var_mi(y):
			metin += "\n\nŞehirde turnuva var! (%d. güne kadar)" % K.Turnuva.bitis(y)
			dugmeler.append(["Turnuva", func(): _turnuva_penceresi(y), "kupa"])
		if y["tur"] == "sehir" and K.statu != "haydut":
			dugmeler.append(["İşletme", func(): _atolye_penceresi(y), "atolye"])
			dugmeler.append(["Kervan kur (%d altın)" % K.KERVAN_FIYATI, func():
				var hata: String = K.kervan_kur(y)
				kisa_mesaj(hata if hata != "" else "Kervanın yola çıktı! Kârı kendiliğinden sana gelecek.")
				yerlesim_ac(y), "kervan"])
		dugmeler.append(["Asker topla", func(): _asker_penceresi(y), "asker"])
		if y["tur"] == "sehir":
			dugmeler.append(["Şifahane", func(): _sifahane_penceresi(y), "can"])
		var f: int = K.yiyecek_fiyati(y, 5)
		dugmeler.append(["Yiyecek al (5 gün, %d altın)" % f, func():
			var hata: String = K.yiyecek_al(y, 5)
			kisa_mesaj(hata if hata != "" else "5 günlük yiyecek alındı")
			yerlesim_ac(y), "yiyecek"])
		if K.statu == "haydut":  # pazara giremeyen haydut köylüyle el altından alışveriş eder
			dugmeler.append(["Katır, araba, at ve ok", func(): _agirlik_penceresi(y, func(): yerlesim_ac(y)), "kervan"])
		if K.Ikmal.durum()["us"] != y["ad"]:
			dugmeler.append(["İkmal üssü yap", func():
				K.Ikmal.durum()["us"] = y["ad"]
				kisa_mesaj("Azığın azalınca buradan araba yollanacak", 3.5)
				yerlesim_ac(y), "kervan"])
	dugmeler.append(["Bir gün bekle", func():
		_pencere_kapat()
		K.saat_ekle(24.0)
		kisa_mesaj("Bir gün dinlendin"), "bekle"])
	dugmeler.append(["Ayrıl", _pencere_kapat, "kapi"])
	_oyun_menusu(y, metin, dugmeler)

func _sehir_yonet(y: Dictionary, klandan := false, kaydirma := 0) -> void:
	var K := Kampanya
	if not K.sehir_yonetilir(y):
		_pencere_kapat()
		return
	var Y := K.Yapi
	var v := _pencere_ac(y.ad + " · Şehir yönetimi", "", [], 16.0, true)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", int(u * 0.14))
	sc.add_child(ic)
	sc.set_deferred("scroll_vertical", kaydirma)
	var tazele := func(hata: String, basari := ""):
		_sehir_yonet(y, klandan, sc.scroll_vertical)
		if hata != "" or basari != "":
			kisa_mesaj(hata if hata != "" else basari, 3.0)
	# Kentin hali
	var hal := GridContainer.new()
	hal.columns = 4
	hal.add_theme_constant_override("h_separation", int(u * 0.12))
	ic.add_child(hal)
	_kent_karti(hal, "Nüfus", "%d kişi" % Y.nufus(y), "refah %d" % int(K.refah(y)), Tema.YAZI)
	for ad in [["sadakat", "Sadakat"], ["guvenlik", "Güvenlik"]]:
		var d: float = Y.deger(y, ad[0])
		var h: float = Y.hedef(y, ad[0])
		_kent_karti(hal, ad[1], "%d · %s" % [roundi(d), Y.hal(d)], "%s, hedef %d" % ["yükseliyor" if h > d else "düşüyor", roundi(h)] if absf(h - d) >= 1.0 else "değişmiyor", Tema.KIRMIZI if d < Y.DUSUK else (Tema.YESIL if d > Y.YUKSEK else Tema.YAZI))
	_kent_karti(hal, "Vergi geliri", "günde %d altın" % K.vergi_geliri(y), "hazinende %d" % K.altin, Tema.ALTIN_ACIK)
	_halk_bolumu(ic, y, tazele)
	for ad in [["Sadakat", Y.sadakat_kalemleri(y)], ["Güvenlik", Y.guvenlik_kalemleri(y)]]:
		_bos_satir(ic, "%s: %s" % [ad[0], ", ".join(ad[1].map(func(x): return "%s %+d" % [x[0].to_lower(), roundi(x[1])]))])
	_bos_satir(ic, "Garnizon %d/%d. Hoşnut ve güvenli şehir daha çok vergi öder. İkisinden biri 40 puanın altına inerse vergi hızla azalır. Sadakat 75 puanı aşarsa halk da surları savunur." % [K.toplam(K.garnizon(y)), K.garnizon_siniri(y)])
	if K.Kusatma.sur_hasar(y) > 0.0:
		var ss := _kart_kutusu(ic)
		var onariliyor: bool = y.get("sur_onarim", false)
		_isletme_yazisi(ss, "Surların sağlamlığı: %%%d. %s" % [100 - ceili(K.Kusatma.sur_hasar(y) * 100.0), "Ustalar gedikleri örüyor." if onariliyor else "Yıkık sur düşmana açık kapıdır."])
		_dugme(ss, "Onarılıyor" if onariliyor else "Surları onar · %d altın" % K.Kusatma.onarim_bedeli(y), func(): tazele.call(K.Kusatma.onar(y), "Ustalar işe koyuldu")).disabled = onariliyor
	# Vergi ve buyruklar
	var s := _kart_kutusu(ic)
	var vergi_yeri: Control = s.get_parent()
	_isletme_yazisi(s, "Vergi: %s" % K.VERGI_AD[K.vergi_kademesi(y)].to_lower())
	for i in 3:
		var kademe := i
		_dugme(s, "%s · %d altın" % [K.VERGI_AD[i], K.vergi_geliri(y, i)], func(): tazele.call(K.vergi_sec(y, kademe))).disabled = i == K.vergi_kademesi(y)
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Şenlik sadakati hemen 8 puan artırır, 8 gün hoşnut tutar, 3 gönüllü ve 1 ün getirir. Devriye 10 gün güvenliği yükseltir, haydut kampının zararını keser.")
	_dugme(s, "Şenlik · %d altın" % Y.senlik_bedeli(y), func(): tazele.call(Y.senlik(y), "Meydanda davullar çalıyor"))
	_dugme(s, "Devriye · %d altın" % Y.devriye_bedeli(y), func(): tazele.call(Y.devriye(y), "Devriyeler sokağa çıktı"))
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Vergi yükü kimde? %s" % {"esit": "Herkes payını veriyor.", "soylu": "Konaklar ödüyor, gelir +%6.", "isci": "Çalışan ödüyor, gelir +%8.", "halk": "Çarşı pazar ödüyor, gelir +%10."}[K.Halk.deger(y, "yuk")])
	for yk in K.Halk.YUK:
		_dugme(s, K.Halk.YUK[yk][0], func(): tazele.call(K.Halk.yuk_sec(y, yk))).disabled = yk == K.Halk.deger(y, "yuk")
	# Yapılar
	var proje := K.Insaat._proje(y, K.Insaat._binalar(y))
	var baslik := "Yapılar · %d/%d seviye" % [Y.toplam_seviye(y), Y.sinir(y)]
	if not proje.is_empty():
		baslik += " · %s %s" % [K.Insaat.BINALAR[proje.tur][0], "durdu, şehir ayaklandı" if K.Halk.isyanda(y) else ("durdu, işçiler iş bıraktı" if K.Halk.kuskun(y, "isci") else "yapılıyor, %d gün kaldı" % proje.kalan)]
	var yapi_yeri := Tema.baslik(baslik, u, 0.36)
	ic.add_child(yapi_yeri)
	_bos_satir(ic, "Nüfus her 800 kişide bir yapı seviyesi daha kaldırır. Hepsine yer yok, şehrine bir yol seç.")
	var g := GridContainer.new()
	g.columns = 5
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", int(u * 0.14))
	g.add_theme_constant_override("v_separation", int(u * 0.14))
	ic.add_child(g)
	for tur in K.Insaat.TURLER:
		if tur == "liman" and Y.kiyi(y["konum"]) == 0 and K.bina_seviye(y, tur) == 0:
			continue
		var b := Button.new()
		b.name = "Yapi_" + tur
		b.custom_minimum_size = Vector2(u * 2.9, u * 2.25)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(func(): _yapi_penceresi(y, tur, klandan, sc.scroll_vertical))
		g.add_child(b)
		var r := _yapi_resmi(y, tur, K.bina_seviye(y, tur), proje.get("tur", "") == tur)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(u * 0.12))
		r.offset_bottom = -u * 0.72
		b.add_child(r)
		var l := Label.new()
		l.text = "%s\n%s" % [K.Insaat.BINALAR[tur][0], "yapılıyor" if proje.get("tur", "") == tur else ("seviye %d" % K.bina_seviye(y, tur) if K.bina_seviye(y, tur) > 0 else "kurulmadı")]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.23))
		l.add_theme_constant_override("line_spacing", 0)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_top = u * 1.53
		l.offset_bottom = -u * 0.06
		b.add_child(l)
	_kaydirilir(ic)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	# Uzun sayfada kısa yol
	for yer in [["Halk", hal], ["Vergi", vergi_yeri], ["Yapılar", yapi_yeri]]:
		_dugme(alt, yer[0], func(): sc.scroll_vertical = int((yer[1] as Control).position.y))
	if klandan:
		_dugme(alt, "Topraklara dön", func(): Klan.ac(self, "topraklar"))
	else:
		_dugme(alt, "Geri", func(): yerlesim_ac(y))
	Ses.ortam_muzik("sehir", "sakin")

## Zümreler, bekleyen dilekçe ve ayaklanma
func _halk_bolumu(ic: Control, y: Dictionary, tazele: Callable) -> void:
	var K := Kampanya
	var H := K.Halk
	if H.isyanda(y):
		var o: Dictionary = H.isyancilar(y)
		var kalan: int = maxi(0, H.ISYAN_SURE - (K.gun() - int(H.deger(y, "isyan"))))
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "Şehir ayaklandı! Surların dışında %d isyancı var. Vergi ve inşaat durdu. %d gün içinde çözülmezse garnizona saldırırlar ve şehri kaybedebilirsin." % [K.toplam(o.get("birlik", {})), kalan])
		_dugme(s, "Uzlaş · %d altın" % H.uzlasma_bedeli(y), func(): tazele.call(H.uzlas(y), "Kalabalık evine döndü. Vergi düşük kademede."))
		_dugme(s, "Garnizonu sür", func(): tazele.call(H.garnizonla_dagit(y)))
		if HaritaSahne.ornek != null and not o.is_empty():
			_dugme(s, "Üstlerine yürü", func():
				_pencere_kapat()
				HaritaSahne.ornek.ordu_kovala(o))
	var d: String = H.deger(y, "dilekce")
	if d != "":
		var L: Dictionary = H.Dilekce.LISTE[d]
		ic.add_child(Tema.baslik("Dilekçe · " + L["ad"], u, 0.36))
		_bos_satir(ic, "%s\n%s · yanıt için %d gün" % [L["metin"], H.ZUMRE[L["zumre"]][0], maxi(0, H.DILEKCE_SURE - (K.gun() - int(H.deger(y, "dilekce_gun"))))])
		for i in L["secenekler"].size():
			var se: Array = L["secenekler"][i]
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s\n%s" % [se[0], H.etki_yazisi(y, se[1])])
			_dugme(s, "Buyur", func(): tazele.call(H.yanitla(y, i), "Buyruğun tellallara verildi")).disabled = K.altin + H.bedel(y, se[1]) < 0
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", int(u * 0.12))
	ic.add_child(g)
	for z in H.ZUMRE:
		var v: float = H.deger(y, z)
		var nereye: float = H.hedef(y, z)
		_kent_karti(g, H.ZUMRE[z][0], "%d · %s" % [roundi(v), "küskün" if v < H.KUSKUN else ("hoşnut" if v > H.HOSNUT else "sakin")],
			"%s, hedef %d" % ["yükseliyor" if nereye > v else "düşüyor", roundi(nereye)] if absf(nereye - v) >= 1.0 else "değişmiyor",
			Tema.KIRMIZI if v < H.KUSKUN else (Tema.YESIL if v > H.HOSNUT else Tema.YAZI))
	var ofke: float = H.deger(y, "ofke")
	if ofke > 0.0 and not H.isyanda(y):
		_bos_satir(ic, "Öfke %d/100. Sadakat 30 puanın altında kaldıkça birikir, dolunca şehir ayaklanır." % roundi(ofke))
	for z in H.ZUMRE:
		_bos_satir(ic, "%s: %s. %s." % [H.ZUMRE[z][0], ", ".join(H.kalemler(y, z).map(func(x): return "%s %+d" % [x[0].to_lower(), roundi(x[1])])), H.ZUMRE[z][2]])

## Kaydırılan listede kartlar ve düğmeler sürüklemeyi listeye geçirsin: parmak nereden başlarsa başlasın kayar.
func _kaydirilir(kok: Control) -> void:
	for c in kok.find_children("*", "Control", true, false):
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS

func _yapi_resmi(y: Dictionary, tur: String, seviye: int, suren := false) -> YapiResmi:
	var r := YapiResmi.new()
	r.tur = tur
	r.seviye = seviye
	r.insaat = suren
	r.renk = Kampanya.kr(y["krallik"])["renk"]
	return r

func _kent_karti(h: Control, ad: String, deger: String, alt: String, c: Color) -> void:
	var k := _kart_kutusu(h)
	(k.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	k.add_child(v)
	for i in 3:
		var l := Label.new()
		l.text = [ad, deger, alt][i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", Tema.boy(u * [0.24, 0.32, 0.22][i]))
		l.add_theme_color_override("font_color", c if i == 1 else Tema.SOLUK)
		v.add_child(l)

## Banker: kasa ve borç defteri
func _banker_penceresi(y: Dictionary, don := Callable(), kaydirma := 0) -> void:
	var K := Kampanya
	var M := K.Maliye
	var d: Dictionary = M.durum()
	var v := _pencere_ac("Banker · " + y["ad"], "", [], 15.0, true)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", int(u * 0.14))
	sc.add_child(ic)
	var tazele := func(hata: String, basari: String):
		_banker_penceresi(y, don, sc.scroll_vertical)
		kisa_mesaj(hata if hata != "" else basari, 3.0)
	sc.set_deferred("scroll_vertical", kaydirma)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", int(u * 0.12))
	ic.add_child(g)
	_kent_karti(g, "Kesen", "%d altın" % K.altin, "bozgunda dörtte biri gider", Tema.YAZI)
	_kent_karti(g, "Kasan", "%d altın" % int(d["kasa"]), "her bankerden çekilir", Tema.ALTIN_ACIK)
	_kent_karti(g, "Borcun", "%d altın" % M.toplam_borc(), "%d açık defter" % d["borclar"].size(), Tema.KIRMIZI if M.toplam_borc() > 0 else Tema.YAZI)
	_kent_karti(g, "İtibarın", "%d/100" % roundi(d["itibar"]), "haftalık faiz %%%s" % str(M.faiz()).replace(".", ","), Tema.YAZI)
	var s := _kart_kutusu(ic)
	_isletme_yazisi(s, "Kasaya yatır%s" % ("" if y["sahip"] == "Sen" else "\nBurası senin şehrin değil, banker yatırılanın %2'sini keser."))
	for n in [100, 500]:
		_dugme(s, str(n), func(): tazele.call(M.yatir(y, n), "%d altın kasaya girdi%s" % [n - M.kesinti(y, n), ", %d altını banker kesti" % M.kesinti(y, n) if M.kesinti(y, n) > 0 else ""])).disabled = K.altin < n
	_dugme(s, "Hepsi", func(): tazele.call(M.yatir(y, K.altin), "Kesen boşaldı, kasan doldu")).disabled = K.altin <= 0
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Kasadan çek")
	for n in [100, 500]:
		_dugme(s, str(n), func(): tazele.call(M.cek(y, n), "%d altın kesende" % n)).disabled = int(d["kasa"]) < n
	_dugme(s, "Hepsi", func(): tazele.call(M.cek(y, int(d["kasa"])), "Kasan boşaldı")).disabled = int(d["kasa"]) <= 0
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Kesen yetmezse maaş farkı kasadan ödensin mi?")
	_dugme(s, "Evet, ödensin" if d["kasadan"] else "Hayır, ödenmesin", func():
		d["kasadan"] = not d["kasadan"]
		tazele.call("", "Maaş farkı kasadan ödenecek" if d["kasadan"] else "Kasana dokunulmayacak"))
	ic.add_child(Tema.baslik("Borç", u, 0.36))
	for b in d["borclar"]:
		s = _kart_kutusu(ic)
		_isletme_yazisi(s, "Kalan %d altın · haftalık taksit %d · faiz %%%s%s" % [b["kalan"], M.taksit(b), str(b["faiz"]).replace(".", ","), ["", "\nBir taksit aksadı. Bir daha aksarsa haciz gelir.", "\nTaksitler aksıyor. Ödenmeyen her taksitte yeniden haciz gelir."][mini(2, int(b["aksama"]))]])
		_dugme(s, "Kapat · %d" % M.kapama_tutari(b), func(): tazele.call(M.borc_kapat(b), "Defter kapandı")).disabled = K.altin < M.kapama_tutari(b)
	var l: Array = M.borc_secenekleri() if d["borclar"].size() < M.AZAMI_BORC else []
	if l.is_empty():
		_bos_satir(ic, "Banker sana şimdilik yeni borç vermiyor.")
	else:
		s = _kart_kutusu(ic)
		_isletme_yazisi(s, "Yeni borç al\nSekiz haftalık taksitle ödenir. Zamanında ödemek itibarını artırır, faizi düşürür.")
		for n in l:
			_dugme(s, "%d altın" % n, func(): tazele.call(M.borc_al(y, n), "%d altın kesende" % n))
	_bos_satir(ic, "Taksitler her hafta önce kesenden, yetmezse kasandan alınır. Üst üste iki taksit aksarsa banker kesene, kasana, sonra bir işletmene el koyar.")
	_kaydirilir(ic)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(alt)
	_dugme(alt, "Geri", don if don.is_valid() else func(): yerlesim_ac(y))

## Bir yapının üç aşaması, etkisi ve yükseltmesi
func _yapi_penceresi(y: Dictionary, tur: String, klandan := false, kaydirma := 0) -> void:
	var K := Kampanya
	var Y := K.Yapi
	if not K.sehir_yonetilir(y):
		_pencere_kapat()
		return
	var don := func(): _sehir_yonet(y, klandan, kaydirma)
	var sv := K.bina_seviye(y, tur)
	var t := K.Insaat.teklif(y, tur)
	var suren: bool = K.Insaat._proje(y, K.Insaat._binalar(y)).get("tur", "") == tur
	var v := _pencere_ac("%s · %s" % [K.Insaat.BINALAR[tur][0], y.ad], Y.ACIKLAMA[tur], [], 13.0)
	var sira := HBoxContainer.new()
	sira.alignment = BoxContainer.ALIGNMENT_CENTER
	sira.add_theme_constant_override("separation", int(u * 0.2))
	v.add_child(sira)
	for i in range(1, 4):
		var k := VBoxContainer.new()
		sira.add_child(k)
		var r := _yapi_resmi(y, tur, i)
		r.custom_minimum_size = Vector2(u * 3.8, u * 2.5)
		r.modulate = Color.WHITE if i <= sv else Color(0.55, 0.55, 0.6)
		k.add_child(r)
		var l := Label.new()
		l.text = "Seviye %d%s\n%s" % [i, " · kurulu" if i == sv else (" · yapılıyor" if suren and i == sv + 1 else ""), Y.etki_yazisi(tur, i)]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = u * 3.8
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
		l.add_theme_color_override("font_color", Tema.ALTIN_ACIK if i == sv else Tema.SOLUK)
		k.add_child(l)
	var neden: String = t.hata if t.hata != "" else Y.engel(y, tur)
	if tur == "lonca" and not y.has("atolye"):
		_bos_satir(v, "Bu şehirde işletmen yok, lonca şimdilik bir şey kazandırmaz.")
	if neden != "":
		_bos_satir(v, neden)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	if neden == "":
		_dugme(alt, "%s · %d altın · %d gün" % ["Kur" if sv == 0 else "Yükselt", t.altin, t.gun], func():
			var hata := K.insaat_baslat(y, tur)
			if hata == "":
				don.call()
			kisa_mesaj(hata if hata != "" else "İnşaat başladı"))
	if sv > 0 and not suren:
		_dugme(alt, "Bir seviye yık", func():
			_pencere_ac("Yapıyı yık", "%s bir seviye küçülür. Ödediğin altın geri gelmez, yerine başka yapı kurabilirsin." % K.Insaat.BINALAR[tur][0], [
				["Yık", func():
					Y.yik(y, tur)
					_yapi_penceresi(y, tur, klandan, kaydirma)],
				["Vazgeç", func(): _yapi_penceresi(y, tur, klandan, kaydirma)]], 10.0))
	_dugme(alt, "Geri", don)

func _kusatma_penceresi(y: Dictionary, kaydirma := 0) -> void:
	var K := Kampanya
	var Ku := K.Kusatma
	var o: Dictionary = K.oyuncu()
	var g: Dictionary = K.garnizon_ordusu(y)
	var ordular := ("Surlarda yıkım: %%%d.\n" % ceili(K.Kusatma.sur_hasar(y) * 100.0) if K.Kusatma.sur_hasar(y) > 0.0 else "") + "Garnizon: %d asker (%s)\nSenin ordun: %d asker. %s" % [K.toplam(g["birlik"]), birlik_metni(g["birlik"]), K.toplam(o["birlik"]),
		_guc_metni(o, g, K.sur_carpani(y))]
	if not Ku.burada(y):
		_pencere_ac("%s surları" % y["ad"], ordular + "\nİçeride %s.\n\nKamp kurarsan bir gün sonra hücum edebilirsin. Beklersen ambarları boşalır, garnizon zayıflar; ama yardıma bir ordu gelebilir. Kendi azığını da hesapla: %d günlük yemeğin var.%s" % [
			Ku.erzak_metni(y), K.yiyecek_gunu(), K.Ikmal.uyari(o)], [
			["Kuşatma kampı kur", func():
				var hata: String = Ku.kur(y)
				_kusatma_penceresi(y) if hata == "" else kisa_mesaj(hata)],
			["Vazgeç", _pencere_kapat]], 13.0)
		Ses.ortam_muzik("kamp", "gerilim")
		return
	var haber: String = K.kusatma["haber"]
	K.kusatma["haber"] = ""
	var p := _kayan_pencere("%s kuşatması · %d. gün" % [y["ad"], int(Ku.gecen_saat() / 24.0) + 1], 15.0, kaydirma)
	var ic: VBoxContainer = p[1]
	if haber != "":
		var hs := _kart_kutusu(ic)
		_isletme_yazisi(hs, haber)
	var hal := GridContainer.new()
	hal.columns = 4
	hal.add_theme_constant_override("h_separation", int(u * 0.12))
	ic.add_child(hal)
	_kent_karti(hal, "Garnizon", "%d asker" % K.toplam(g["birlik"]), Ku.irade_metni(y), Tema.YAZI)
	_kent_karti(hal, "Ambar", "Boş" if float(Ku.abluka(y).get("erzak", 1.0)) <= 0.0 else "Azalıyor" if float(Ku.abluka(y).get("erzak", 1.0)) < 5.0 else "Yeterli", Ku.erzak_metni(y), Tema.YAZI)
	_kent_karti(hal, "Ordun", "%d asker" % K.toplam(o["birlik"]), "%d gün yemek" % K.yiyecek_gunu(), Tema.KIRMIZI if K.yiyecek_gunu() < 3 else Tema.YAZI)
	var yr: Dictionary = K.kusatma["yardim"]
	_kent_karti(hal, "Yardım ordusu", "Yok" if yr.is_empty() else ("Yolda" if yr["yola"] else "Toplanıyor"), "" if yr.is_empty() else str(K.ordu_bul(int(yr["lider"])).get("ad", "")), Tema.YAZI if yr.is_empty() else Tema.KIRMIZI)
	_bos_satir(ic, _guc_metni(o, g, K.sur_carpani(y)) + K.Ikmal.uyari(o).replace("\n", " "))
	for ne: String in Ku.ISLER:
		var s := _kart_kutusu(ic)
		var oran: float = Ku.ilerleme(ne)
		_isletme_yazisi(s, "%s · %s\n%s" % [Ku.ISLER[ne][0], "hazır" if oran >= 100.0 else "%%%d" % int(oran), Ku.ISLER[ne][1]])
		var b := _dugme(s, "Bitti" if oran >= 100.0 else (("Bekliyor" if not K.kusatma["yapim"].is_empty() else "Sürüyor") if K.kusatma["is"] == ne else "Buna geç"), func():
			K.kusatma["is"] = ne
			_kusatma_penceresi(y, _kayma()))
		b.disabled = oran >= 100.0 or K.kusatma["is"] == ne
	var ya: Dictionary = K.kusatma["yapim"]
	for t: String in Ku.ARACLAR:
		var ar: Array = Ku.ARACLAR[t]
		var sa := _kart_kutusu(ic)
		var ye: String = Ku.yapim_engeli(t)
		var surer: bool = ya.get("tur", "") == t
		_isletme_yazisi(sa, "%s · %d/%d%s\n%s" % [ar[0], Ku.arac_sayisi(t), ar[3], " · yapılıyor %%%d" % int(100.0 * float(ya["is"]) / ar[1]) if surer else "", ar[5] if ye == "" or surer else ye])
		_dugme(sa, "Sürüyor" if surer else "Yap · %d altın" % ar[2], func():
			var hata: String = Ku.arac_yap(t)
			_kusatma_penceresi(y, _kayma())
			if hata != "":
				kisa_mesaj(hata)).disabled = ye != ""
	var s := _kart_kutusu(ic)
	var he: String = Ku.hucum_engeli(y)
	_isletme_yazisi(s, "Hücum et" + ("\n" + he if he != "" else "\nSurlara merdiven dayanır, kapı koçbaşıyla dövülür." if Ku.koc_hazir() else "\nKoçbaşı hazır değil: kapı kırılamaz, yalnız merdivenle çıkılır."))
	if K.Kusatma.sur_hasar(y) > 0.0:
		_bos_satir(ic, "Surlarda yıkım: %%%d.%s" % [ceili(K.Kusatma.sur_hasar(y) * 100.0), " Hücum açık gedikle başlar." if K.Kusatma.sur_hasar(y) >= 0.15 else ""])
	for x in [["Kendin savaş", "kendin"], ["Otomatik çöz", "otomatik"]]:
		_dugme(s, x[0], func():
			_pencere_kapat()
			HaritaSahne.ornek.kusatma_sec(y, x[1])).disabled = he != ""
	s = _kart_kutusu(ic)
	var ce: String = Ku.cagri_engeli()
	_isletme_yazisi(s, "Teslim çağrısı\n" + (ce if ce != "" else "Elçin kapıya gider, koşullarını söyler."))
	_dugme(s, "Koşul öner", func(): _teslim_penceresi(y)).disabled = ce != ""
	s = _kart_kutusu(ic)
	var koyler: Array = Ku.azik_koyleri()
	_isletme_yazisi(s, "Çevreden azık topla\n" + ("Yakında azık alınacak köy kalmadı." if koyler.is_empty() else "En yakın köy: %s. Köylüler sana küser." % koyler[0]["ad"]))
	_dugme(s, "Azıkçı yolla", func():
		var m: String = Ku.azik_topla()
		_kusatma_penceresi(y, _kayma())
		kisa_mesaj(m, 3.5)).disabled = koyler.is_empty() or Ku.azik_alindi()
	_dugme(p[3], "Bekle", func():
		_pencere_kapat()
		HaritaSahne.ornek.zaman_hizi = 3)
	_dugme(p[3], "Kuşatmayı kaldır", func():
		_pencere_ac("Kuşatmayı kaldır", "Kamp sökülür. Yaptığın hazırlıklar boşa gider, kentin ambarı yeniden dolar.", [
			["Kaldır", func():
				Ku.kaldir("%s kuşatmasını kaldırdın." % y["ad"])
				K.Kesif.hal_sec("")
				_pencere_kapat()],
			["Vazgeç", func(): _kusatma_penceresi(y)]], 10.0))
	_dugme(p[3], "Kapat", _pencere_kapat)
	_kaydirilir(ic)
	Ses.ortam_muzik("kamp", "gerilim")

## Kuşatılan dost yerin içinden savunma yönetimi
func _savunma_penceresi(y: Dictionary, kaydirma := 0) -> void:
	var K := Kampanya
	var Ku := K.Kusatma
	var d: Dictionary = Ku.kusatan(y)
	if d.is_empty() or not Ku.savunmada(y):
		yerlesim_ac(y)
		return
	var o: Dictionary = K.oyuncu()
	var p := _kayan_pencere("%s savunması" % y["ad"], 15.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var hal := GridContainer.new()
	hal.columns = 4
	hal.add_theme_constant_override("h_separation", int(u * 0.12))
	ic.add_child(hal)
	_kent_karti(hal, "Kuşatan", "%d asker" % K.toplam(d["birlik"]), d["ad"], Tema.KIRMIZI)
	_kent_karti(hal, "Garnizon", "%d asker" % K.toplam(K.garnizon(y)), "surlar %%%d sağlam" % (100 - ceili(Ku.sur_hasar(y) * 100.0)), Tema.YAZI)
	_kent_karti(hal, "Ordun", "%d asker" % K.toplam(o["birlik"]), "", Tema.YAZI)
	var e := float(Ku.abluka(y).get("erzak", 0.0))
	_kent_karti(hal, "Ambar", "Boş" if e <= 0.0 else "%d gün" % maxi(1, int(e / (Ku.TUKETIM_YZ * (1.0 + minf(1.0, K.toplam(o["birlik"]) / 80.0)) * (0.6 if y.has("tahliye") else 1.0)))), "askerin de buradan yer", Tema.KIRMIZI if e < 4.0 else Tema.YAZI)
	_bos_satir(ic, "Düşman hücuma kalkınca haber gelir. Askerini şimdiden yerleştir; yedek, savaşta taktik haritasından istediğin yere sürülür.")
	if (K.saat - float(Ku.abluka(y).get("basla", K.saat))) / 24.0 >= 6.0:
		_bos_satir(ic, "Ağır mancınık kurdular: suru yıkıp gedikten girecekler. Yedeği güçlü tut.")
	for ne: String in ["sol", "kapi", "sag"]:
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s · %%%d" % [Ku.SEKTORLER[ne], roundi(float(K.savunma["sektor"][ne]) * 100.0)])
		for yon in [["Azalt", false], ["Artır", true]]:
			_dugme(s, yon[0], func():
				Ku.sektor_kaydir(ne, yon[1])
				_savunma_penceresi(y, _kayma())).disabled = float(K.savunma["sektor"]["yedek" if yon[1] else ne]) < 0.09
	_bos_satir(ic, "Yedek: %%%d" % roundi(float(K.savunma["sektor"]["yedek"]) * 100.0))
	if K.savunma.get("hucum", false):
		_dugme(p[3], "Surlara!", func(): savunma_savasi(d, y))
		_kaydirilir(ic)
		return
	var s := _kart_kutusu(ic)
	var ce: String = Ku.cagri_engeli_dost(y)
	_isletme_yazisi(s, "Yardım çağır\n" + (ce if ce != "" else "Gece çıkan ulak yakındaki dost lordları çağırır."))
	_dugme(s, "Ulak yolla", func():
		var m: String = Ku.yardim_cagir(y)
		_savunma_penceresi(y, _kayma())
		kisa_mesaj(m, 4.0)).disabled = ce != ""
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Halkı tahliye et\n" + ("Halk güvende. Ambar daha yavaş boşalıyor." if y.has("tahliye") else "Ambar daha uzun dayanır, kuşatma kalkınca halk evine döner."))
	_dugme(s, "Tahliye · %d altın" % Ku.tahliye_bedeli(y), func():
		var h: String = Ku.tahliye(y)
		_savunma_penceresi(y, _kayma())
		if h != "":
			kisa_mesaj(h)).disabled = y.has("tahliye") or K.altin < Ku.tahliye_bedeli(y)
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Huruç\nKapıdan çık, düşmanı kendi kampında vur. Garnizon arkadan destekler.")
	_dugme(s, "Kampa saldır", func():
		_pencere_kapat()
		HaritaSahne.ornek._karsilasma(d))
	_dugme(p[3], "Bekle", func():
		_pencere_kapat()
		HaritaSahne.ornek.zaman_hizi = 3)
	_dugme(p[3], "Kapat", _pencere_kapat)
	_kaydirilir(ic)
	Ses.ortam_muzik("kamp", "gerilim")

func savunma_savasi(d: Dictionary, y: Dictionary) -> void:
	var K := Kampanya
	var h := HaritaSahne.ornek
	_pencere_ac("Düşman hücuma kalktı!", "%s, %d askerle %s surlarına yürüyor.\nİçeride: garnizon %d, senin ordun %d asker." % [
		d["ad"], K.toplam(d["birlik"]), y["ad"], K.toplam(K.garnizon(y)), K.toplam(K.oyuncu()["birlik"])], [
		["Surları savun (kendin)", func(): _pencere_kapat(); h.savunma_sec(d, y, "kendin")],
		["Otomatik çöz", func(): _pencere_kapat(); h.savunma_sec(d, y, "otomatik")],
		["Savunma düzeni", func(): _savunma_penceresi(y)]], 12.0)
	Ses.ortam_muzik("", "gerilim")

func _teslim_penceresi(y: Dictionary) -> void:
	var Ku := Kampanya.Kusatma
	var p := _kayan_pencere("%s · Teslim koşulları" % y["ad"], 14.0, 0)
	_bos_satir(p[1], "%s. Red yanıtından sonra elçin iki gün bekler." % Ku.irade_metni(y))
	for ks: String in Ku.KOSULLAR:
		var s := _kart_kutusu(p[1])
		_isletme_yazisi(s, "%s\n%s" % [Ku.KOSULLAR[ks][0], Ku.KOSULLAR[ks][1]])
		_dugme(s, "Öner", func():
			var r: Array = Ku.teslim_iste(y, ks)
			if r[0]:
				if is_instance_valid(HaritaSahne.ornek):
					HaritaSahne.ornek._yerlesimleri_yenile()
				bilgi_goster(r[1])
				Kampanya.kaydet()
			else:
				_kusatma_penceresi(y)
				kisa_mesaj(r[1], 4.0))
	_dugme(p[3], "Geri", func(): _kusatma_penceresi(y))
	_kaydirilir(p[1])

func _pazar_penceresi(y: Dictionary, kaydirma := 0) -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	K.pazar_hazirla(y)
	if K.Ticaret.pazar_engeli(y) != "":
		_ambargo_penceresi(y)
		return
	var sehir: bool = K.satilabilir(y)
	var bilgi := "Altın: %d  ·  Yük: %d/%d  ·  Katır: %d" % [K.altin, K.yuk_agirligi(o), K.kapasite(o), int(o.get("katir", 0))]
	if not sehir:
		bilgi += "\nKöyde yalnız yerel ürünler alınır; satmak için şehre git."
	var v := _pencere_ac("%s — Pazar" % y["ad"], bilgi, [], 15.5, true)
	Ses.ortam_muzik("pazar", "sakin")
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(u * 15.0, u * 3.0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
		# Simge ve ad birlikte dokunulur: telefonda yalnız simge küçük kalıyordu
		var hucre := MarginContainer.new()
		hucre.custom_minimum_size = Vector2(u * 4.6, u * 0.8)
		g.add_child(hucre)
		var bak := Button.new()
		bak.flat = true
		bak.focus_mode = Control.FOCUS_NONE
		bak.mouse_filter = Control.MOUSE_FILTER_PASS
		var secilen: String = m
		bak.pressed.connect(func(): _mal_penceresi(y, secilen, sc.scroll_vertical))
		hucre.add_child(bak)
		var satir := HBoxContainer.new()
		satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
		satir.add_theme_constant_override("separation", int(u * 0.15))
		hucre.add_child(satir)
		var cerceve := PanelContainer.new()
		var cz := StyleBoxFlat.new()
		cz.bg_color = Color(0, 0, 0, 0.35)
		cz.set_corner_radius_all(int(u * 0.12))
		cz.set_content_margin_all(u * 0.05)
		cerceve.add_theme_stylebox_override("panel", cz)
		cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var resim: Control = Ikon.kutu(m, u * 0.62)
		resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cerceve.add_child(resim)
		satir.add_child(cerceve)
		var ad := Label.new()
		ad.text = K.MALLAR[m][0] + (" (yerli)" if y["uretim"].has(m) else "")
		var yon: float = K.Ticaret.egilim(y, m) if sehir else 1.0
		if yon > 1.1:
			ad.text += " ▲"
		elif yon < 0.9:
			ad.text += " ▼"
		if K.Ticaret.talep_carpani(y, m) > 1.0:
			ad.text += " · aranıyor"
			ad.modulate = Tema.ALTIN_ACIK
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
	if sehir:
		_dugme(alt, "Rotalar", func(): _rota_penceresi(y, sc.scroll_vertical))
	_dugme(alt, "Katır, araba, at ve ok", func():
		var yer := sc.scroll_vertical
		_agirlik_penceresi(y, func(): _pazar_penceresi(y, yer)))
	_dugme(alt, "Geri", func(): yerlesim_ac(y))
	var not_ := Label.new()
	not_.text = "Yerli mal burada üretilir. " + ("▲ pahalılaşıyor, ▼ ucuzluyor. Fiyat geçmişi için malın adına dokun. " if sehir else "") + "Çok alırsan fiyat yükselir, çok satarsan düşer."
	not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	v.add_child(not_)

func _ambargo_penceresi(y: Dictionary) -> void:
	var K := Kampanya
	var k: int = K.yer_krallik(y)
	_pencere_ac("%s — Pazar kapalı" % y["ad"], K.Ticaret.pazar_engeli(y), [
		["Kefaret öde · %d" % K.Ticaret.kefaret(k), func():
			var h: String = K.Ticaret.kefaret_ode(k)
			kisa_mesaj(h if h != "" else "%s pazarlarını açtı" % K.kr(k)["ad"])
			_pazar_penceresi(y) if h == "" else yerlesim_ac(y)],
		["Geri", func(): yerlesim_ac(y)]], 12.0)

## Bir malın bu şehirdeki fiyat geçmişi, talebi ve imtiyazı
func _mal_penceresi(y: Dictionary, m: String, kaydirma: int) -> void:
	var K := Kampanya
	var T := K.Ticaret
	var v := _pencere_ac("%s · %s" % [K.MALLAR[m][0], y["ad"]], "", [], 13.0, true)
	var c := FiyatCizgisi.new()
	c.u = u
	c.degerler = T.gecmis(y, m)
	c.simdi = K.fiyat(y, m)
	c.taban = float(K.MALLAR[m][1])
	c.renk = Ikon.renk(m)
	c.son_ara = K.gun() % T.ORNEK_ARA
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if y["tur"] == "sehir":
		v.add_child(c)
	else:
		c.free()
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	l.text = "Bugün %d altın · olağan fiyatı %d · stok %d" % [int(K.fiyat(y, m)), int(K.MALLAR[m][1]), int(K._stok(y, m))]
	if y["tur"] != "sehir":
		l.text += "\nKöyde fiyat defteri tutulmaz."
	if y["uretim"].has(m):
		l.text += " · burada üretilir"
	if T.talep_carpani(y, m) > 1.0:
		l.text += "\nŞehir bu malı arıyor: fiyat %%%d yüksek, %d gün daha sürer." % [int(round((T.talep_carpani(y, m) - 1.0) * 100.0)), int(T.durum()["talep"][y["ad"]]["bitis"]) - K.gun()]
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(h)
	if y["tur"] == "sehir":
		var t = T.durum()["imtiyaz"].get(y["ad"])
		if t != null:
			l.text += "\n%s imtiyazın var: günde %d altın, %d gün kaldı%s." % [K.MALLAR[t["mal"]][0], T.imtiyaz_geliri(y["ad"]), int(t["bitis"]) - K.gun(), ", tekel kurdun" if T.tekel_derecesi(t["mal"]) >= T.TEKEL_SEHIR else ""]
		else:
			l.text += "\nİmtiyaz alırsan %d gün boyunca şehirdeki satışından pay gelir: bugünkü pazarla günde yaklaşık %d, toplam %d altın. Kendi satışın da %%6 fazla eder. Aynı malda üç şehir tekeldir: pay yarı yarıya artar ama krallıklar hoşlanmaz." % [T.IMTIYAZ_GUN, T.imtiyaz_tahmini(y, m), T.imtiyaz_tahmini(y, m) * T.IMTIYAZ_GUN]
			_dugme(h, "İmtiyaz al · %d" % T.imtiyaz_bedeli(y, m), func():
				var e: String = T.imtiyaz_al(y, m)
				_mal_penceresi(y, m, kaydirma)
				kisa_mesaj(e if e != "" else "İmtiyaz senin", 3.0))
	_dugme(h, "Geri", func(): _pazar_penceresi(y, kaydirma))

func _rota_penceresi(y: Dictionary, kaydirma: int) -> void:
	var K := Kampanya
	var v := _pencere_ac("%s — Rotalar" % y["ad"], "", [], 14.0, true)
	var ic := _sutun(v, "Buradan alıp tanıdığın şehirlerde satmak")
	var l: Array = K.Ticaret.rotalar(y, 8)
	if l.is_empty():
		_bos_satir(ic, "Şimdilik kârlı bir iş görünmüyor. Daha çok şehir gezdikçe rotalar artar.")
	for r in l:
		var h := _kart_kutusu(ic)
		h.add_child(Ikon.kutu(r["mal"], u * 0.5))
		var a := Label.new()
		a.text = "%s → %s\nBurada %d altın · birim başına yaklaşık +%d · %d günlük yol" % [K.MALLAR[r["mal"]][0], r["yer"], r["al"], r["kar"], r["gun"]]
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
		h.add_child(a)
	_bos_satir(ic, "Uzak şehrin fiyatı son duyduğundur; sen varana kadar değişebilir, çok satarsan düşer.")
	_dugme(v, "Geri", func(): _pazar_penceresi(y, kaydirma))

## Kervana iki şehirlik rota ver ya da serbest bırak
func _kervan_rotasi(k: Dictionary, geri: Callable, ilk := "") -> void:
	var K := Kampanya
	var v := _pencere_ac("%s · Rota" % k["ad"], "", [], 13.0, true)
	var r = k.get("rota")
	var ic := _sutun(v, "Önce iki uçtan birini seç" if ilk == "" else "%s ile hangi şehir arasında" % ilk)
	_bos_satir(ic, "Şu an: %s" % ("%s ile %s arasında" % [r[0], r[1]] if r is Array else "en kârlı pazarı kendi seçiyor"))
	if r is Array and not K.Ticaret.rota_acik(k):
		_bos_satir(ic, "Hat şimdilik kapalı (savaş ya da ambargo), kervan serbest çalışıyor.")
	if ilk == "" and r is Array:
		_dugme(ic, "Serbest bırak", func():
			k.erase("rota")
			_kervan_rotasi(k, geri))
	var ref: Vector2 = k["konum"] if ilk == "" else K.yerlesim_bul(ilk)["konum"]
	var l: Array = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and y["ad"] != ilk and not K.oyuncuya_dusman(K.yer_krallik(y)) and K.Ticaret.pazar_engeli(y) == "" and ((ilk == "" and K.olcek > 1.0) or K.sefer.hat_uygun(ref, y["konum"])))
	var mesafe := {}
	for y in l:
		mesafe[y.ad] = K.sefer.mesafe(ref, y.konum, ilk != "")
	l.sort_custom(func(a, b): return mesafe[a.ad] < mesafe[b.ad])
	for y in l:
		if not is_finite(mesafe[y.ad]):
			continue
		var ad: String = y["ad"]
		var gun := maxi(1, ceili(mesafe[ad] / 90.0))
		_dugme(ic, "%s · %s · ~%d gün" % [ad, K.kr(y["krallik"])["ad"], gun], func():
			if ilk == "":
				_kervan_rotasi(k, geri, ad)
				return
			var h: String = K.Ticaret.rota_ver(k, ilk, ad)
			_kervan_rotasi(k, geri)
			kisa_mesaj(h if h != "" else "Kervan bu hatta çalışacak", 3.0))
	_dugme(v, "Geri", geri if ilk == "" else _kervan_rotasi.bind(k, geri))

func _atolye_penceresi(y: Dictionary, kaydirma := 0) -> void:
	var K = Kampanya
	K.pazar_hazirla(y)
	if y.has("atolye"):
		_isletme_penceresi(y, kaydirma)
		return
	var v := _pencere_ac("%s — İşletme kur" % y["ad"], "", [], 15.5, true)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var ust := Label.new()
	ust.text = "Altın: %d  ·  İşletmelerin: %d/%d  ·  Kâr bugünkü fiyatlarla hesaplanır; ~0 ise ürün burada fazla ucuz ya da girdisi pahalıdır" % [K.altin, K.atolye_sayisi(), K.Isletme.azami()]
	ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ust.modulate = Tema.SOLUK
	ust.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ust.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	v.add_child(ust)
	v.add_child(sc)
	sc.set_deferred("scroll_vertical", kaydirma)
	var g := GridContainer.new()
	g.columns = 4
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", int(u * 0.3))
	sc.add_child(g)
	for baslik in ["İşletme", "Üretim", "Günlük kâr", ""]:
		var l := Label.new()
		l.text = baslik
		l.modulate = Color(1, 0.85, 0.55)
		g.add_child(l)
	for t in K.ATOLYELER:
		var a: Array = K.ATOLYELER[t]
		var engel: String = K.Isletme.yer_engeli(y, t)
		var kar: int = K.atolye_kar(y, t)
		var ad := Label.new()
		ad.text = a[0]
		var uret := Label.new()
		uret.text = ("%s → %s" % [K.atolye_girdi(t), K.MALLAR[a[2]][0]]) if a[1] != "" else K.MALLAR[a[2]][0]
		uret.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if engel != "":
			uret.text += " · " + engel
			uret.modulate = Tema.SOLUK
		var kl := Label.new()
		kl.text = "~%d" % kar if engel == "" else "yok"
		kl.modulate = Tema.SOLUK if engel != "" else (Color(0.6, 1, 0.6) if kar > 40 else (Color(1, 0.6, 0.55) if kar <= 0 else Color.WHITE))
		for l in [ad, uret, kl]:
			g.add_child(l)
		var tur: String = t
		var d := _dugme(g, "Kur (%d)" % a[3] if engel == "" else "Yöre uygun değil", func():
			var yer := sc.scroll_vertical
			var hata: String = K.atolye_kur(y, tur)
			_atolye_penceresi(y, yer if hata != "" else 0)
			kisa_mesaj(hata if hata != "" else "%s kuruldu" % K.ATOLYELER[tur][0], 3.0))
		d.disabled = engel != ""
	_dugme(v, "Geri", func(): yerlesim_ac(y))

## İşletmenin yönetimi: işçi, kazı biçimi, kârın alınışı, ambar ve zincir
func _isletme_penceresi(y: Dictionary, kaydirma := 0) -> void:
	var K = Kampanya
	var I = K.Isletme
	var tur: String = y["atolye"]
	var a: Array = K.ATOLYELER[tur]
	var e: Dictionary = I.durum(y)
	var h: Dictionary = I.hesap(y, tur)
	var v := _pencere_ac("%s — %s" % [y["ad"], a[0]], "", [], 14.0, true)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", int(u * 0.12))
	sc.add_child(ic)
	sc.set_deferred("scroll_vertical", kaydirma)
	var tazele := func(m: String):
		var yer := sc.scroll_vertical
		_isletme_penceresi(y, yer)
		if m != "":
			kisa_mesaj(m, 3.0)
	var durum := "Bugün %d %s, tahmini kâr %d altın" % [h["adet"], K.MALLAR[a[2]][0].to_lower(), h["kar"]]
	if K.atolye_kapali(y):
		durum = "Savaş yüzünden kapalı." if K.atolye_kapali_nedeni(y) == "savaş" else K.Ticaret.pazar_engeli(y)
	elif int(e["duruk"]) > 0:
		durum = "Göçük temizleniyor, %d gün sonra açılır." % int(e["duruk"])
	elif int(h["adet"]) == 0:
		durum = "Yeterli malzeme yok, üretim durdu. Gerekli: %s." % K.atolye_girdi(tur).to_lower()
	_bos_satir(ic, "%s  ·  Altının: %d" % [durum, K.altin])
	if a[1] != "":
		_bos_satir(ic, "Her %s için %s kullanır." % [K.MALLAR[a[2]][0].to_lower(), " + ".join(I.Uretim.recete(tur).keys().map(func(m): return "%d %s" % [I.Uretim.recete(tur)[m], K.MALLAR[m][0].to_lower()]))])
	# İşçiler
	var s := _kart_kutusu(ic)
	_isletme_yazisi(s, "%d işçi (en çok %d) · ustalık %d\nUstalık her iş günü artar ve kârı %%25'e kadar yükseltir. Dörtten sonrası yarım verim katar." % [int(e["isci"]), I.isci_siniri(y), int(e["ustalik"])])
	_dugme(s, "İşçi çıkar", func(): tazele.call(I.isci_cikar(y)))
	_dugme(s, "İşçi al · %d" % I.ISCI_BEDELI, func(): 
		var m: String = I.isci_al(y)
		tazele.call(m if m != "" else "Bir işçi işe başladı"))
	# Kârın alınışı
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Kârını mal olarak alıyorsun: %s ambarda birikir, payın %%15 fazladır, satması sana kalır. Ambar dolunca kâr altın olarak girer." % K.MALLAR[a[2]][0].to_lower() if e["mal_al"] else "Ürün pazarda satılıyor, kâr her gün kasana giriyor.")
	_dugme(s, "Altın olarak al" if e["mal_al"] else "Mal olarak al", func():
		e["mal_al"] = not e["mal_al"]
		tazele.call(""))
	if tur in I.MADEN:
		s = _kart_kutusu(ic)
		_isletme_yazisi(s, "Derin kazıyorsun: kâr %35 fazla, ama galeri göçebilir. Göçükte bir işçi ölür, ocak dört gün durur." if e["derin"] else "Temkinli kazıyorsun: göçük olmaz.")
		_dugme(s, "Temkinli kaz" if e["derin"] else "Derin kaz", func():
			e["derin"] = not e["derin"]
			tazele.call(""))
	if tur in I.OCAKLI and int(h["adet"]) > 0:
		_bos_satir(ic, "Ocak harlı: kömür kârı %15 artırıyor." if h["ocak"] else "Ocak sönük: pazarda ya da ambarda kömür olsa kâr %15 artardı.")
	for z in h["zincir"]:
		_bos_satir(ic, "Zincir: %s kendi işletmenden, %s şehrinden. Kâr +%%%d%s" % [K.MALLAR[z["mal"]][0].to_lower(), z["yer"], roundi(z["pay"] * 100), "." if z["pay"] > 0.15 else "; arada kervan hattı olursa +%20."])
	# Ambar
	var girdiler: Array = I.Uretim.recete(tur).keys() + (["komur"] if tur in I.OCAKLI and not I.Uretim.recete(tur).has("komur") else [])
	for m in girdiler + [a[2]]:
		var var_: int = int(e["ambar"].get(m, 0))
		var sende: int = int(K.yuk(K.oyuncu()).get(m, 0))
		if m == a[2] and var_ == 0 and not e["mal_al"]:
			continue
		s = _kart_kutusu(ic)
		s.add_child(Ikon.kutu(m, u * 0.5))
		_isletme_yazisi(s, "%s · ambarda %d/%d%s" % [K.MALLAR[m][0], var_, I.AMBAR, " · yükünde %d" % sende if m != a[2] else ""])
		var mal: String = m
		if m != a[2]:
			_dugme(s, "Ambara koy", func():
				var n: int = I.ambara_koy(y, mal, 999)
				tazele.call("%d %s ambara kondu" % [n, K.MALLAR[mal][0].to_lower()] if n > 0 else "Konacak mal ya da yer yok")).disabled = sende == 0
		_dugme(s, "Yüke al", func():
			var n: int = I.ambardan_al(y, mal)
			tazele.call("%d %s yüklendi" % [n, K.MALLAR[mal][0].to_lower()] if n > 0 else "Yükünde yer yok")).disabled = var_ == 0
	_kaydirilir(ic)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "İşletmeyi sat · %d" % (int(a[3] * 0.6) + I.ambar_degeri(y)), func():
		K.atolye_sat(y)
		kisa_mesaj("%s satıldı" % a[0])
		yerlesim_ac(y))
	_dugme(alt, "Geri", func(): yerlesim_ac(y))

func _isletme_yazisi(h: Control, metin: String) -> void:
	var l := Label.new()
	l.text = metin
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	h.add_child(l)

## İkmal: sofra, bozulma, ok, yorgunluk, üs ve maaş düzeyi
func _ikmal_penceresi() -> void:
	var K := Kampanya
	var I := K.Ikmal
	var o: Dictionary = K.oyuncu()
	var d: Dictionary = I.durum()
	var v := _pencere_ac("İkmal", "", [], 13.5, true)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", int(u * 0.35))
	g.add_theme_constant_override("v_separation", int(u * 0.14))
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(g)
	var satir := func(ad: String, deger: String, dugme := "", f := Callable()) -> void:
		var a := Label.new()
		a.text = ad
		a.add_theme_font_override("font", Tema.kalin_font())
		a.add_theme_font_size_override("font_size", Tema.boy(u * 0.29))
		a.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(a)
		var b := Label.new()
		b.text = deger
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.29))
		g.add_child(b)
		if dugme == "":
			g.add_child(Control.new())
		else:
			_dugme(g, dugme, f).custom_minimum_size.x = u * 3.2
	var mal := func(m: String) -> String: return K.MALLAR[m][0].to_lower()
	var s: Array = I.sofra(o)
	var yemek: String = I.memleket_yemegi(o)
	var sofra := "Yükte yiyecek yok. Pazardan farklı yiyecekler al: çeşit arttıkça moral yükselir."
	if not s.is_empty():
		sofra = ", ".join(s.map(mal)) + (" · günde %+.0f moral" % I.sofra_morali(o) if d["sofra"] else " · yük mühürlü, yalnız açlıkta açılır")
	if yemek != "":
		sofra += "\nAskerlerinin memleket yemeği: %s (+1 moral)" % mal.call(yemek)
	satir.call("Azık", "%d gün · yükteki yiyecekle %d gün" % [K.yiyecek_gunu(), I.toplam_gun(o)])
	satir.call("Sofra", sofra, "Mühürle" if d["sofra"] else "Sofraya aç", func():
		d["sofra"] = not d["sofra"]
		_ikmal_penceresi())
	satir.call("Bozulma", "Açık: %d günden fazla azık, üzüm, bira ve peynir eskir. Tuz ve araba yavaşlatır." % I.AZIK_TAZE_GUN if d["bozulma"] else "Kapalı: yiyecek hiç bozulmaz.", Ceviri.sec("Kapat", "Turn off") if d["bozulma"] else Ceviri.sec("Aç", "Turn on"), func():
		d["bozulma"] = not d["bozulma"]
		_ikmal_penceresi())
	satir.call("Ok", "%d demet · savaş başına %d gerekir%s" % [int(d["ok"]), I.ok_ihtiyaci(o), "" if I.ok_orani(o) >= 1.0 else " · okçuların zayıf"], "Keresteden yont" if int(K.yuk(o).get("kereste", 0)) > 0 else "", func():
		var h: String = I.ok_yont()
		kisa_mesaj(h if h != "" else "%d demet ok yontuldu" % I.DEMET_KERESTE)
		_ikmal_penceresi())
	satir.call("Yorgunluk", "%%%d · %s. Kamp ve yerleşimde geçer, %%%d'den sonra yürüyüş hızı, otomatik savaş gücü ve moral düşer." % [int(d["yorgun"]), I.yorgunluk_adi(), int(I.YORGUN_ESIK)])
	satir.call("Ağırlık", "%d katır · %d araba · %d yedek at. Pazardan alınır." % [int(o.get("katir", 0)), int(d["araba"]), int(d["yedek_at"])])
	var us: Dictionary = I.us_yeri()
	var ust := "Yok. Dost bir yerleşimin penceresinden seçilir; azık azalınca araba yollar."
	if not us.is_empty():
		var e: String = I.us_engeli(us)
		ust = "%s · %s" % [us["ad"], e if e != "" else "azık 4 günün altına inince 3 günlük yollar"]
	satir.call("Üs", ust, "Üssü bırak" if not us.is_empty() else "", func():
		d["us"] = ""
		_ikmal_penceresi())
	satir.call("Maaş", "%s · günde %d altın, moral %+.0f" % [I.MAAS_AD[int(d["maas"])], K.gunluk_maas(), I.maas_morali()], "Değiştir", func():
		d["maas"] = (int(d["maas"]) + 1) % 3
		_ikmal_penceresi())
	_dugme(v, "Geri", _ordu_penceresi)

## Pazar ve ahırda: katır, araba, yedek at ve ok
func _agirlik_penceresi(y: Dictionary, geri: Callable) -> void:
	var K := Kampanya
	var I := K.Ikmal
	var o: Dictionary = K.oyuncu()
	var d: Dictionary = I.durum()
	var al := func(f: Callable, tamam: String) -> void:
		var h: String = f.call()
		kisa_mesaj(h if h != "" else tamam)
		_agirlik_penceresi(y, geri)
	var m := "Altın: %d · Yük: %d/%d\n\n%d katır (+12 yük) · %d araba (+%d yük, engebede yavaş, bozulmayı azaltır)\n%d yedek at (yayalar hızlanır, daha az yorulur) · %d demet ok (savaş başına %d gerekir)" % [
		K.altin, K.yuk_agirligi(o), K.kapasite(o), int(o.get("katir", 0)), int(d["araba"]), I.ARABA_YUK, int(d["yedek_at"]), int(d["ok"]), I.ok_ihtiyaci(o)]
	_pencere_ac("%s — Ağırlık" % y["ad"], m, [
		["Katır · %d" % K.KATIR_FIYATI, func(): al.call(K.katir_al, "Katır alındı")],
		["Araba · %d" % I.ARABA_FIYATI, func(): al.call(I.araba_al, "Araba alındı")],
		["Yedek at · %d" % I.YEDEK_AT_FIYATI, func(): al.call(I.at_al, "Yedek at alındı")],
		["10 demet ok · %d" % (I.DEMET_FIYATI * 10), func(): al.call(I.ok_al.bind(10), "10 demet ok alındı")],
		["20 sargı · %d" % (20 * K.Sifa.BEZ_FIYATI), func(): al.call(K.Sifa.bez_al.bind(20), "20 sargı alındı")],
		] + ([["Hekim tut · %d" % K.Sifa.HEKIM_BEDEL, func(): al.call(K.Sifa.hekim_tut, "Hekim ordunla yürüyecek")]] if K.statu == "haydut" and not K.Sifa.durum()["hekim"] else []) + [
		["Geri", geri]], 13.0)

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
		var bid: String = K.Birlikler.gonullu(y, t, K.gonullu_kademe(y), K.Birlikler.yuva_toplami(K.oyuncu(), t, K.gonullu_kademe(y)))
		l.text = "%s: %d gönüllü" % [K.Birlikler.ad(bid) if bid != "" else K.TUR_ADI[t], n]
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

const TUR_SIMGE := {"piyade": "kilic", "okcu": "yay", "suvari": "atli", "atli_okcu": "at"}

## Ordu ekranı: solda askerlerin (kartlar, yükseltme), sağda garnizon ya da esirler.
func _ordu_penceresi() -> void:
	Rehber.oldu("ordu")
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	K.kademe_esitle(o)
	var v := _pencere_ac("Ordun", "", [], 14.0, true, "ordu")
	# Üst özet
	var oz := HBoxContainer.new()
	oz.alignment = BoxContainer.ALIGNMENT_CENTER
	oz.add_theme_constant_override("separation", int(u * 0.5))
	v.add_child(oz)
	for parca in [["asker", "%d / %d" % [Kampanya.toplam(o["birlik"]), K.ordu_siniri()]], ["altin", "-%d/gün maaş" % K.gunluk_maas()],
			["moral", "Moral %d" % int(K.moral)], ["yiyecek", "%d gün" % K.yiyecek_gunu()], ["un", "Ün %d" % K.un]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", int(u * 0.08))
		h.add_child(Ikon.kutu(parca[0], u * 0.4))
		var l := Label.new()
		l.text = parca[1]
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
		h.add_child(l)
		oz.add_child(h)
	_dugme(oz, "İkmal", _ikmal_penceresi)
	_dugme(oz, "Yaralı ve esir", _sifa_penceresi)
	var iki := HBoxContainer.new()
	iki.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iki.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(iki)
	var y: Dictionary = K.yakin_kendi_yerlesim()
	# Sol sütun: askerlerin
	var sol := _sutun(iki, "Askerlerin")
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		for kd in [2, 1, 0]:
			for id in K.Birlikler.kadro(o):
				if K.Birlikler.tur(id) == t and K.Birlikler.kademe(id) == kd:
					_birlik_karti(sol, id, o, y, true)
			var n: int = K.Birlikler.karma(o, t, kd)
			if n <= 0:
				continue
			_asker_karti(sol, t, kd, n, o, y, true)
	if Kampanya.toplam(o["birlik"]) == 0:
		_bos_satir(sol, "Ordunda asker yok. Köy ve şehirlerden asker toplayabilirsin.")
	# Sağ sütun: garnizon ya da esirler
	if not y.is_empty():
		var sag := _sutun(iki, "%s garnizonu" % y["ad"])
		var g: Dictionary = K.garnizon(y)
		var gk: Dictionary = K.Birlikler.garnizon_kadrosu(y)
		for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
			var n := int(g[t])
			for id in gk:
				if K.Birlikler.tur(id) == t:
					n -= int(gk[id][0])
					_birlik_karti(sag, id, {"kadro": gk}, y, false)
			if n > 0:
				_asker_karti(sag, t, 0, n, o, y, false)
		if Kampanya.toplam(g) == 0:
			_bos_satir(sag, "Garnizon boş!")
	else:
		var sag := _sutun(iki, "Esirler")
		var es: Array = K.esirler()
		for d in es:
			var h := _kart_kutusu(sag)
			h.add_child(Ikon.kutu("kalkan", u * 0.5))
			var l := Label.new()
			l.text = "%s\n%s" % [d["ad"], K.kr(d["krallik"])["ad"]]
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
			h.add_child(l)
		if es.is_empty():
			_bos_satir(sag, "Esirin yok. Kendi şehir ya da kalenin yanındayken burada garnizonu yönetirsin.")
		else:
			_dugme(sag, "Esirleri yönet", _esir_ac.bind(_ordu_penceresi))
	var not_ := Label.new()
	not_.text = "Yükseltme için türün tecrübesi gerekir (acemi→asker %d, asker→elit %d); askerler savaş kazandıkça tecrübe kazanır. − ile terhis edersin%s." % [
		K.YUKSELTME[0][0], K.YUKSELTME[1][0], ", Bırak/Al ile garnizona aktarırsın" if not y.is_empty() else ""]
	not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
	not_.add_theme_color_override("font_color", Tema.SOLUK)
	v.add_child(not_)

## Pencere yeniden kurulunca liste aynı yerde kalsın: kaydırma ancak yerleşim bitince geçerlidir.
static func kaydirma_koru(sc: ScrollContainer, yer: int, yaz: Callable) -> void:
	if yer <= 0:
		sc.get_v_scroll_bar().value_changed.connect(yaz)
		return
	await sc.get_tree().process_frame
	if is_instance_valid(sc) and sc.is_inside_tree():
		sc.scroll_vertical = yer
		sc.get_v_scroll_bar().value_changed.connect(yaz)

var _ordu_kaydirma := {}

func _sutun(ebeveyn: Control, baslik: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, false, 0.6))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ebeveyn.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Tema.baslik(baslik, u, 0.32))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", int(u * 0.06))
	sc.add_child(ic)
	var kol := baslik.get_slice("(", 0)
	kaydirma_koru(sc, int(_ordu_kaydirma.get(kol, 0)), func(d): _ordu_kaydirma[kol] = int(d))
	return ic

func _kart_kutusu(ebeveyn: Control) -> HBoxContainer:
	var p := PanelContainer.new()
	var st := Tema.dugme(u * 0.8, "normal")
	st.set_content_margin_all(u * 0.08)
	p.add_theme_stylebox_override("panel", st)
	ebeveyn.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.12))
	p.add_child(h)
	return h

func _bos_satir(ebeveyn: Control, metin: String) -> void:
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Tema.SOLUK)
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	ebeveyn.add_child(l)

## Asker kartı: simge, kademe yıldızları, ad, sayı, maaş, tecrübe çubuğu, düğmeler
func _karma_terfi(t: String, kd: int) -> void:
	var K := Kampanya
	var d := []
	var metin := _kultur_yollari(t, kd, d)
	d.append(["Karma %s · %d" % [K.KADEME_ADI[kd + 1].to_lower(), K.yukseltme_bedeli(kd)], func():
		K.yukselt(K.oyuncu(), t, kd)
		_ordu_penceresi()])
	d.append(["Vazgeç", _ordu_penceresi])
	_pencere_ac("Terfi yolu", "Karma askerlerin bir kültürün ocağına girebilir.\n" + metin, d, 13.0)

func _terfi_sec(t: String) -> void:
	var K := Kampanya
	var hedef: String = K.ATLI_DAL[t]
	var metin := "Bir asker için %d tecrübe harcanır. At bedeli dahildir. Elit yaya maaşı 4, atlı maaşı 8 altın/gün." % int(K.YUKSELTME[1][0])
	var d := []
	var ek := _kultur_yollari(t, 1, d)
	if ek != "":
		metin += "\n" + ek
	d.append(["Elit %s · %d" % [K.TUR_ADI[t].to_lower(), K.yukseltme_bedeli(1)], func():
		K.yukselt(K.oyuncu(), t, 1)
		_ordu_penceresi()])
	d.append(["%s · %d" % [K.UZMAN_AD[hedef], K.atli_bedeli(t)], func():
		if not K.atli_egit(t):
			kisa_mesaj("Terfi için altın veya tecrübe yetersiz ya da savaş sürüyor.")
		_ordu_penceresi()])
	d.append(["Vazgeç", _ordu_penceresi])
	_pencere_ac("Terfi yolu", metin, d)

## Karma askerin kültür birliğine geçiş düğmeleri; teçhizat notunu döndürür.
func _kultur_yollari(t: String, kd: int, d: Array) -> String:
	var B := Kampanya.Birlikler
	var o: Dictionary = Kampanya.oyuncu()
	var notlar: Array[String] = []
	for id in B.yuvadakiler(B.oyuncu_kulturu(), t, kd + 1):
		_terfi_dugmesi(o, "", t, kd, id, d, notlar)
	return "\n".join(notlar)

func _terfi_dugmesi(o: Dictionary, kaynak: String, t: String, kd: int, id: String, d: Array, notlar: Array[String]) -> void:
	var K := Kampanya
	var B := K.Birlikler
	var b: Array = B.bedel(o, t, id)
	var don: Array = B.donanim(o, id)
	var satir := "%s: %s, %d tecrübe, %d altın · maaş %.1f" % [B.ad(id) + (" (komutan)" if B.komutan_mi(id) else ""), K.TUR_ADI[B.tur(id)].to_lower(), int(b[0]), int(b[1]), B.er_maasi(id)]
	if don[0] != "":
		satir += " · %s %s" % [K.MALLAR[don[0]][0].to_lower(), "yükünden" if don[1] else "dahil"]
	var engel: String = B.terfi_engeli(o, kaynak, t, kd, id)
	if engel != "":
		notlar.append(satir + "\n   (" + engel + ")")
		return
	notlar.append(satir)
	d.append(["%s · %d" % [B.ad(id), int(b[1])], func():
		var h: String = B.terfi_et(K.oyuncu(), kaynak, t, kd, id)
		if h != "":
			kisa_mesaj(h)
		if kaynak != "" and B.adet(K.oyuncu(), kaynak) > 0:
			_birlik_yollari(kaynak)  # aynı birlikten art arda terfi
		else:
			_ordu_penceresi()])

## Kültür birliğinin terfi yolları
func _birlik_yollari(id: String) -> void:
	var K := Kampanya
	var B := K.Birlikler
	var o: Dictionary = K.oyuncu()
	var notlar: Array[String] = []
	var d := []
	for h in B.LISTE[id][8]:
		_terfi_dugmesi(o, id, B.tur(id), B.kademe(id), h, d, notlar)
	if B.LISTE[id][8].is_empty():
		var t: String = B.tur(id)
		var kd: int = B.kademe(id)
		var yeni := "%s %s" % [K.KADEME_ADI[kd + 1], K.TUR_ADI[t].to_lower()]
		notlar.append("Bu ocağın yolu burada biter. Asker karma sıraya geçerek %s olabilir: %d tecrübe, %d altın. Gaziliği silinir." % [yeni.to_lower(), int(K.YUKSELTME[kd][0]), K.yukseltme_bedeli(kd)])
		var engel: String = B.karma_yolu(o, id)
		if engel == "":
			d.append(["%s · %d" % [yeni, K.yukseltme_bedeli(kd)], func():
				B.karma_terfi(o, id)
				if B.adet(o, id) > 0:
					_birlik_yollari(id)
				else:
					_ordu_penceresi()])
		else:
			notlar.append("(" + engel + ")")
	d.append(["Geri", _ordu_penceresi])
	_pencere_ac("%s · Terfi" % B.ad(id), "%s\n\n%s" % [B.LISTE[id][9], "\n".join(notlar)], d, 13.0)

## Kültür birliği kartı: ad, sayı, gazi/paralı, terfi, terhis ve garnizon düğmeleri
func _birlik_karti(ebeveyn: Control, id: String, o: Dictionary, y: Dictionary, benim: bool) -> void:
	var K := Kampanya
	var B := K.Birlikler
	var s: Array = B.kadro(o)[id]
	var t: String = B.tur(id)
	var kd: int = B.kademe(id)
	var h := _kart_kutusu(ebeveyn)
	h.add_child(Ikon.kutu(TUR_SIMGE[t], u * 0.55))
	var orta := VBoxContainer.new()
	orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orta.add_theme_constant_override("separation", 0)
	h.add_child(orta)
	var ad := Label.new()
	ad.text = "%s  %s" % [B.ad(id), "Komutan" if B.komutan_mi(id) else "◆".repeat(kd + 1)]
	ad.add_theme_font_override("font", Tema.kalin_font())
	ad.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	ad.add_theme_color_override("font_color", K.kr(B.kultur(id))["renk"].lightened(0.55))
	ad.clip_text = true
	orta.add_child(ad)
	var alt := Label.new()
	var par: Array[String] = [K.TUR_ADI[t], "maaş %.0f/gün" % ceilf((B.er_maasi(id) * int(s[0]) + K.MAAS[t] * K.KADEME_MAAS[kd] * int(s[2])) * (1.0 if benim else 0.5))]
	if int(s[1]) > 0:
		par.append("%d gazi" % s[1])
	if int(s[2]) > 0:
		par.append("%d paralı" % s[2])
	alt.text = " · ".join(par)
	alt.add_theme_font_size_override("font_size", Tema.boy(u * 0.21))
	alt.add_theme_color_override("font_color", Tema.SOLUK)
	orta.add_child(alt)
	var sayi := Label.new()
	sayi.text = str(s[0])
	sayi.add_theme_font_override("font", Tema.baslik_fontu())
	sayi.add_theme_font_size_override("font_size", Tema.boy(u * 0.36))
	sayi.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	h.add_child(sayi)
	var kucuk := func(metin: String, gen: float, f: Callable) -> void:
		var b := Button.new()
		b.text = metin
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(u * gen, u * 0.56)
		b.pressed.connect(f)
		h.add_child(b)
	if benim:
		if kd < 2 or not B.LISTE[id][8].is_empty():
			kucuk.call("Terfi", 1.3, _birlik_yollari.bind(id))
		kucuk.call("−", 0.7, func():
			B.cikar(o, id)
			_ordu_penceresi())
		if not y.is_empty():
			kucuk.call("Bırak", 1.0, func():
				var e: String = B.garnizona_birak(o, y, id)
				if e != "":
					kisa_mesaj(e)
				_ordu_penceresi())
	else:
		kucuk.call(Ceviri.sec("Al", "Take"), 0.9, func():
			if not B.garnizondan_al(K.oyuncu(), y, id):
				kisa_mesaj("Ordun dolu ya da yeterince komutanın var")
			_ordu_penceresi())

func _asker_karti(ebeveyn: Control, t: String, kd: int, n: int, o: Dictionary, y: Dictionary, benim: bool) -> void:
	var K = Kampanya
	var h := _kart_kutusu(ebeveyn)
	h.add_child(Ikon.kutu(TUR_SIMGE[t], u * 0.55))
	var orta := VBoxContainer.new()
	orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orta.add_theme_constant_override("separation", 0)
	h.add_child(orta)
	var ust := HBoxContainer.new()
	orta.add_child(ust)
	var ad := Label.new()
	ad.text = "%s %s" % [K.KADEME_ADI[kd], K.TUR_ADI[t].to_lower()] if benim else K.TUR_ADI[t]
	if benim and kd == 2 and K.UZMAN_AD.has(t):
		ad.text = K.UZMAN_AD[t]
	ad.add_theme_font_override("font", Tema.kalin_font())
	ad.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	ust.add_child(ad)
	var yil := Label.new()
	yil.text = "  " + "◆".repeat(kd + 1) if benim else ""
	yil.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	yil.add_theme_color_override("font_color", Tema.ALTIN)
	ust.add_child(yil)
	var alt := Label.new()
	alt.add_theme_font_size_override("font_size", Tema.boy(u * 0.21))
	alt.add_theme_color_override("font_color", Tema.SOLUK)
	orta.add_child(alt)
	if benim:
		var maas: float = K.MAAS[t] * K.KADEME_MAAS[kd] * n
		alt.text = "Maaş %d/gün" % ceili(maas)
		if kd < 2:
			var pb := ProgressBar.new()
			pb.show_percentage = false
			pb.custom_minimum_size = Vector2(u * 2.0, u * 0.1)
			pb.max_value = K.YUKSELTME[kd][0]
			pb.value = minf(float(o["tecrube"][t]), K.YUKSELTME[kd][0])
			orta.add_child(pb)
	var sayi := Label.new()
	sayi.text = str(n)
	sayi.add_theme_font_override("font", Tema.baslik_fontu())
	sayi.add_theme_font_size_override("font_size", Tema.boy(u * 0.36))
	sayi.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	h.add_child(sayi)
	var kucuk := func(metin: String, f: Callable, acik := true) -> Button:
		var b := Button.new()
		b.text = metin
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(u * 0.9, u * 0.56)
		b.disabled = not acik
		b.pressed.connect(f)
		h.add_child(b)
		return b
	if benim:
		if kd < 2:
			var dallan := kd == 1 and Kampanya.ATLI_DAL.has(t)
			var yollu: bool = not dallan and not K.Birlikler.yuvadakiler(K.Birlikler.oyuncu_kulturu(), t, kd + 1).is_empty()
			var b: Button = kucuk.call("Terfi seç" if dallan or yollu else "Yükselt %d" % K.yukseltme_bedeli(kd), func():
				if dallan:
					_terfi_sec(t)
					return
				if yollu:
					_karma_terfi(t, kd)
					return
				K.yukselt(o, t, kd)
				_ordu_penceresi(), K.yukseltilebilir(o, t, kd))
			b.custom_minimum_size.x = u * 1.9
			b.tooltip_text = "%s yap" % K.KADEME_ADI[kd + 1]
		kucuk.call("−", func():
			K.asker_cikar(o, t, kd, 1)
			_ordu_penceresi())
		if not y.is_empty():
			kucuk.call("Bırak", func():
				if Kampanya.toplam(K.garnizon(y)) >= K.garnizon_siniri(y):
					kisa_mesaj("Garnizon dolu (%d)" % K.garnizon_siniri(y))
					return
				if K.asker_cikar(o, t, kd, 1) > 0:
					K.garnizon(y)[t] = int(K.garnizon(y)[t]) + 1
				_ordu_penceresi())
	elif not y.is_empty():
		kucuk.call(Ceviri.sec("Al", "Take"), func():
			if Kampanya.toplam(o["birlik"]) >= K.ordu_siniri():
				kisa_mesaj("Ordun dolu")
				return
			K.garnizon(y)[t] = int(K.garnizon(y)[t]) - 1
			K.asker_ekle(o, t, 1, 0)
			_ordu_penceresi())

# ---------------------------------------------------------------- diplomasi

func _statu_metni() -> String:
	var K = Kampanya
	match K.statu:
		"parali": return "%s paralı askeri" % K.kr(K.oyuncu_krallik)["ad"]
		"vasal": return "%s lordu" % K.kr(K.oyuncu_krallik)["ad"]
		"kral": return ("%s imparatoru" if K.Imparatorluk.imparator() else "%s hükümdarı") % K.kr(K.oyuncu_krallik)["ad"]
		"haydut": return "Haydut reisi"
	return "Kervan tüccarı" if K.baslangic == "tuccar" else "Bağımsız"

func _taverna_penceresi(y: Dictionary) -> void:
	var K = Kampanya
	K.yoldas_hazirla(y)
	var ad: String = y.get("yoldas", "")
	var metin := "Yoldaşların: %d/%d" % [K.yoldaslar.size(), K.Yoldas.azami()]
	var bolumler := []
	if ad == "":
		bolumler.append([metin + "\n\nBugün tavernada işine yarayacak kimse yok. Birkaç gün sonra tekrar uğra."])
	else:
		var kisi: Array = K.Yoldas.KISILER.get(ad, [])
		var oyku: Dictionary = K.Yoldas.Oykuler.LISTE.get(ad, {})
		metin += "\n\n%s. %s\n\"%s\"" % [ad, oyku.get("tarif", ""), oyku.get("teklif", "Kılıcım satılık.")]
		if not kisi.is_empty():
			metin += "\nEn iyi yaptığı iş: %s." % K.Yoldas.GOREVLER[kisi[1]][0].to_lower()
		bolumler.append([metin, "Yanına al (%d altın)" % K.Yoldas.fiyat(ad), func():
			var h: String = K.yoldas_al(y)
			kisa_mesaj(h if h != "" else "%s sana katıldı!" % ad)
			_taverna_penceresi(y)])
	var pt: Dictionary = K.Birlikler.parali_teklif(y)
	if not pt.is_empty():
		var B := Kampanya.Birlikler
		metin = "Köşede %d kişilik bir paralı bölük içiyor: %s (%s). Her biri iki kat maaş ister, maaş aksarsa giderler." % [pt["sayi"], B.ad(pt["id"]), K.TUR_ADI[B.tur(pt["id"])].to_lower()]
		bolumler.append([metin, "Bölüğü tut (%d altın)" % pt["bedel"], func():
			var h: String = B.parali_tut(y)
			kisa_mesaj(h if h != "" else "Bölük sancağının altına girdi")
			_taverna_penceresi(y)])
	var cs: Dictionary = K.Casusluk.aday(y)
	if not cs.is_empty():
		metin = "Kapıya yakın masada bir %s oturuyor. Adının %s olduğunu, her kapının bir de arkası bulunduğunu söylüyor. Casusluk becerisi %d/5, haftalığı %d altın." % [cs["kilik"], cs["ad"], cs["beceri"], cs["beceri"] * K.Casusluk.HAFTALIK]
		bolumler.append([metin, "Casus tut (%d altın)" % cs["bedel"], func():
			var h: String = K.Casusluk.tut(y)
			kisa_mesaj(h if h != "" else "%s artık senin için dinliyor. Klan ekranından görev ver." % cs["ad"], 4.0)
			_taverna_penceresi(y)])
	var p := _kayan_pencere("%s — Taverna" % y["ad"], 12.0, 0)
	var ic: VBoxContainer = p[1]
	for i in bolumler.size():
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, bolumler[i][0])
		if bolumler[i].size() > 1:
			_dugme(s, bolumler[i][1], bolumler[i][2])
	_kaydirilir(ic)
	_dugme(p[3], "Geri", func(): yerlesim_ac(y))
	Ses.ortam_muzik("han", "sakin")

## Yoldaş sayfası: tanıtım, sadakat, görev
func _yoldas_sayfasi(x: Dictionary, geri: Callable) -> void:
	var K := Kampanya
	var Y := K.Yoldas
	if not K.yoldaslar.has(x):
		geri.call()
		return
	var k: Array = Y.KISILER.get(x["ad"], [])
	var m := String(Y.Oykuler.LISTE.get(x["ad"], {}).get("tarif", "Seninle yürüyen eski bir dost."))
	m += "\n\nBeceri %d · Sadakat %d (%s)" % [int(float(x["beceri"]) * 100.0), int(x["sadakat"]), Y.sadakat_adi(x)]
	if not k.is_empty():
		m += "\nUstalığı: %s · Sever: %s · Sevmez: %s" % [Y.GOREVLER[k[1]][0].to_lower(), Y.OLAY_ADI[k[2]], Y.OLAY_ADI[k[3]]]
	var g: String = x["gorev"]
	m += "\nGörevi: %s" % ("yok" if g == "" else "%s, %s" % [Y.GOREVLER[g][0], Y.GOREVLER[g][1] % int(round(Y.etki(g)))])
	if float(x["sadakat"]) < 20.0 and not x["yemin"]:
		m += "\nBöyle giderse yakında ayrılacak."
	_pencere_ac(x["ad"], m, [
		["Görev ver", _yoldas_gorevi.bind(x, geri)],
		["Yol ver", func(): _pencere_ac(x["ad"], "%s orduyu bırakacak. Emin misin?" % x["ad"], [
			["Yol ver", func():
				K.Yoldas.ayril(x)
				geri.call()],
			["Vazgeç", _yoldas_sayfasi.bind(x, geri)]])],
		["Geri", geri]], 13.0)

func _yoldas_gorevi(x: Dictionary, geri: Callable) -> void:
	var K := Kampanya
	var Y := K.Yoldas
	var v := _pencere_ac("%s · Görev" % x["ad"], "", [], 14.0, true)
	var ic := _sutun(v, "Her görevi bir kişi yürütür")
	for g in Y.GOREVLER:
		var h := _kart_kutusu(ic)
		var l := Label.new()
		var kim: Dictionary = Y.gorevde(g)
		var olur := float(Y.GOREVLER[g][2]) * Y.verim(x, g)
		l.text = "%s · %s%s" % [Y.GOREVLER[g][0], Y.GOREVLER[g][1] % int(round(olur)), "" if kim.is_empty() else " · şimdi: %s" % kim["ad"]]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
		if not Y.KISILER.get(x["ad"], []).is_empty() and Y.KISILER[x["ad"]][1] == g:
			l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
		h.add_child(l)
		var no: String = g
		var bende: bool = x["gorev"] == g
		_dugme(h, "Bırak" if bende else "Ver", func():
			var e: String = Y.ata_engeli(x)
			if e != "":
				kisa_mesaj(e, 3.5)
				return
			Y.ata(x, "" if bende else no)
			_yoldas_sayfasi(x, geri))
	_dugme(v, "Geri", _yoldas_sayfasi.bind(x, geri))

func _lordlar_penceresi() -> void:
	var K = Kampanya
	var metin := ""
	if K.statu != "kral":
		metin = "Lord atamak için kendi krallığın olmalı. Şimdilik yoldaşların seninle yolculuk ediyor."
	var pencere := _pencere_ac("Lordlar ve yoldaşlar", metin, [], 14.0, true)
	var v := _sutun(pencere, "Yoldaşlar (%d/%d)" % [K.yoldaslar.size(), K.Yoldas.azami()])
	var bos: Array = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["krallik"] == K.OYUNCU_K and not K.Yonetim.baskent_mi(y))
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
		var yol: Dictionary = K.yoldaslar[i]
		_dugme(h, "Görev ve sadakat", _yoldas_sayfasi.bind(yol, _lordlar_penceresi))
		var idx: int = i
		var b := _dugme(h, ("Lord yap: %s ver" % Turkce.ek(bos[0]["ad"], "i")) if not bos.is_empty() else "Lord yap (verecek toprak yok)", func():
			var hata: String = K.lord_yap(idx, bos[0])
			kisa_mesaj(hata if hata != "" else "Yeni lordun yemin etti!")
			if is_instance_valid(HaritaSahne.ornek):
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
	_dugme(pencere, "Geri", _krallik_penceresi)

func _emir_adi(d: Dictionary) -> String:
	if d.get("durum", "") == "yenik":
		return "yaralı, toparlanıyor"
	var e: String = d.get("emir", "serbest")
	if e == "takip": return "seni takip ediyor"
	if e.begins_with("koru:"): return "%s koruyor" % Turkce.ek(e.substr(5), "i")
	if d.get("durum", "") == "kurtar": return "%s kuşatmasını kırmaya gidiyor" % d.get("hedef_yer", "")
	if d.get("durum", "") == "yardim": return "%s yardımına gidiyor" % Kampanya.kusatma.get("yer", "")
	if d.get("durum", "") == "kusat": return "%s kuşatıyor" % Turkce.ek(d.get("hedef_yer", ""), "i")
	return "kendi kararıyla"

## 0.73: lordla yüz yüze konuşma ve verilen söz
func _lord_konusma(ad: String, geri: Callable, cevap := "", kapanir := true) -> void:
	var K := Kampanya
	var H := K.Hafiza
	var o: Dictionary = H._lord(ad)
	if o.is_empty():
		_pencere_kapat()
		return
	var x: Dictionary = H.bak(ad)
	var p := _kayan_pencere(ad, 15.0, 0)
	var ic: VBoxContainer = p[1]
	var h: String = K.Soylular.huy(ad)
	_bos_satir(ic, "%s · %s · %s\nSaygı %+d · Korku %d · Güven %+d" % [K.kr(o["krallik"])["ad"], K.Soylular.HUYLAR[h][0].to_lower(), H.RUHLAR[H.ruh(ad)].to_lower(), int(x["saygi"]), int(x["korku"]), int(x["guven"])])
	var s0 := _kart_kutusu(ic)
	var ani: String = H.ani_sozu(ad)
	_isletme_yazisi(s0, cevap if cevap != "" else H.selam(ad) + ("\n" + ani if ani != "" else ""))
	var soz: Dictionary = x["soz"]
	if not soz.is_empty():
		var ss := _kart_kutusu(ic)
		_isletme_yazisi(ss, "Verdiğin söz: %s\n%s %d gün kaldı." % [H.SOZLER[soz["tur"]][0].to_lower(), H.SOZLER[soz["tur"]][1], maxi(0, int(soz["bitis"]) - K.gun())])
		if soz["tur"] == "altin":
			_dugme(ss, "Sözünü tut · %d" % H.SOZ_ALTIN, func():
				var e: String = H.soz_ode(ad)
				_lord_konusma(ad, geri, "" if e != "" else ("\"Parayı saymadım. Sana güveniyorum.\"" if H.ruh(ad) == "dost" else "\"Saydım, eksiksiz. Sözünde durdun.\""), kapanir)
				if e != "": kisa_mesaj(e)).disabled = K.altin < H.SOZ_ALTIN
	var kalan: int = H.konus_kalan(ad)
	var s1 := _kart_kutusu(ic)
	_isletme_yazisi(s1, "Konuş" + (" · %d gün sonra yeniden" % kalan if kalan > 0 else "\nNeyin hoşuna gideceği huyuna bağlı."))
	for z in [["hal", "Halini sor"], ["ov", "Öv"], ["gozdagi", "Gözdağı ver"], ["armagan", "Armağan · 60"]]:
		_dugme(s1, z[1], func():
			var r: Array = H.konus(ad, z[0])
			_lord_konusma(ad, geri, r[1], kapanir)
			if r[0] != "": kisa_mesaj(r[0])).disabled = kalan > 0 or (z[0] == "armagan" and K.altin < 60)
	if soz.is_empty():
		ic.add_child(Tema.baslik("Söz ver", u, 0.34))
		_bos_satir(ic, "Tutulan söz güvenini ve saygısını artırır, bozulan söz ikisini de yıkar.")
		for t in H.SOZLER:
			var e: String = H.soz_engeli(ad, t)
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s\n%s%s" % [H.SOZLER[t][0], H.SOZLER[t][1], "\n" + e if e != "" else ""])
			_dugme(s, "Söz ver", func():
				var m: String = H.soz_ver(ad, t)
				_lord_konusma(ad, geri, "\"Sözünü duydum. Tutup tutmadığını da göreceğim.\"" if m == "" else "", kapanir)
				if m != "": kisa_mesaj(m)).disabled = e != ""
	_kaydirilir(ic)
	_dugme(p[3], "Geri", geri)
	if kapanir:  # karşılaşmadan konuşma kapatılarak kaçılmaz
		_dugme(p[3], "Kapat", _pencere_kapat)
	else:
		for b in p[0].find_children("*", "Button", true, false):
			if b.icon != null and b.text == "":
				b.hide()

func _lord_emir_penceresi(d: Dictionary) -> void:
	var K = Kampanya
	var kusku: String = K.Soylular.emir_engeli(d["ad"])
	if kusku != "":
		_pencere_ac(d["ad"], kusku, [["Soylular", func(): _soylular_penceresi()], ["Kapat", _pencere_kapat]], 12.0)
		return
	var o: Dictionary = K.oyuncu()
	var metin := "Senin lordun · %d asker: %s\nŞu an: %s" % [Kampanya.toplam(d["birlik"]), birlik_metni(d["birlik"]), _emir_adi(d)]
	var dugmeler := []
	var tamam := func(m: String):
		kisa_mesaj(m)
		d["yol"] = PackedVector2Array()
		d["bekle"] = 0.0
		_pencere_kapat()
	dugmeler.append(["Konuş", func(): _lord_konusma(d["ad"], func(): _lord_emir_penceresi(d))])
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
		dugmeler.append(["%s koru" % Turkce.ek(en["ad"], "i"), func():
			d["emir"] = "koru:" + en["ad"]
			d["durum"] = "gez"
			tamam.call("%s, %s koruyacak" % [d["ad"], Turkce.ek(en["ad"], "i")])])
	# Sana en yakın düşman kalesi/şehri
	var hedef := {}
	for y in K.yerlesimler:
		if y["tur"] == "koy" or not K.savasta(K.OYUNCU_K, y["krallik"]):
			continue
		if hedef.is_empty() or (y["konum"] as Vector2).distance_to(o["konum"]) < (hedef["konum"] as Vector2).distance_to(o["konum"]):
			hedef = y
	if not hedef.is_empty():
		dugmeler.append(["%s kuşat" % Turkce.ek(hedef["ad"], "i"), func():
			d["emir"] = "kusat:" + hedef["ad"]
			K.Hafiza.saldirdin(hedef["sahip"])
			d["durum"] = "gez"
			tamam.call("%s, %s yürüyor" % [d["ad"], Turkce.ek(hedef["ad"], "e")])])
	dugmeler.append(["Kendi kararına bırak", func():
		d["emir"] = "serbest"
		d["durum"] = "bekle"
		tamam.call("%s kendi kararını verecek" % d["ad"])])
	dugmeler.append(["Kapat", _pencere_kapat])
	_pencere_ac(d["ad"], metin, dugmeler, 13.0)

var _esir_geri := Callable()

func _esir_ac(geri: Callable) -> void:
	_esir_geri = geri
	_esir_penceresi()

func _esir_penceresi() -> void:
	var K := Kampanya
	var S := K.Sifa
	var liste: Array = K.esirler()
	var v := _pencere_ac("Esir lordlar", "", [], 14.0, true)
	var ic := _sutun(v, "Yendiğin lordlar esir düşer. Zindandaki esir zor kaçar.")
	if liste.is_empty():
		_bos_satir(ic, "Esirin yok. Bir lordu yendiğinde esir düşer.")
	for d in liste:
		var h := _kart_kutusu(ic)
		h.add_child(Ikon.kutu("kalkan", u * 0.5))
		var z: Dictionary = S.zindani(d)
		var l := Label.new()
		l.text = "%s · %s\n%s · günde %%%.1f kaçma · değeri %d altın" % [d["ad"], K.kr(d["krallik"])["ad"], z["ad"] + " zindanında" if not z.is_empty() else ("%s düştü, kaçmak üzere" % d["zindan"] if d.has("zindan") else "Ordunla"), S.kacis_sansi(d) * 100.0, S.fidye_degeri(d)]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
		h.add_child(l)
		_dugme(h, "Yönet", _esir_lord.bind(d))
	_dugme(v, "Geri", _esir_geri if _esir_geri.is_valid() else _krallik_penceresi)

## Tek esir: fidye pazarlığı, zindan, ağırlama, ikna, salıverme
func _esir_lord(d: Dictionary) -> void:
	var K := Kampanya
	var S := K.Sifa
	if not d.get("esir", false):
		_esir_penceresi()
		return
	var m := "%s. %s" % [K.IcSavas.ulke(int(d["krallik"])), "Sofranda ağırlanıyor: günde %d altın, kaçmaya niyeti az.%s" % [S.AGIRLA_GIDER, " Sana ısındı: ikna ve ilişki kolaylaştı." if S.agirlandi(d) else " Isınması için %d gün gerek." % maxi(1, S.AGIRLAMA_GUN - int(d.get("agirla_gun", 0)))] if d.get("agirla", false) else "Kuru ekmek ve su ile tutuluyor."]
	var dg := []
	var h: String = S.pazarlik_engeli(d)
	if h != "":
		m += "\n" + h
	else:
		m += "\nKrallığı ne kadar yüksek fidye istersen o kadar zor kabul eder."
		for i in S.PAZARLIK.size():
			dg.append(["Fidye %d · %%%d" % [int(S.fidye_degeri(d) * float(S.PAZARLIK[i][0])), int(round(S.pazarlik_sansi(d, i) * 100.0))], func():
				var r: Array = S.fidye_iste(d, i)
				K.kaydet()
				_pencere_ac(d["ad"], r[1], [["Tamam", _esir_penceresi if r[0] else _esir_lord.bind(d)]])])
	var y: Dictionary = K.yakin_kendi_yerlesim()
	if not y.is_empty() and d.get("zindan", "") != y["ad"]:
		dg.append(["%s zindanına koy" % y["ad"], func():
			S.zindana_koy(d, y)
			_esir_lord(d)])
	dg.append(["Ağırlamayı kes" if d.get("agirla", false) else "Ağırla (%d/gün)" % S.AGIRLA_GIDER, func():
		d["agirla"] = not d.get("agirla", false)
		d["agirla_gun"] = 0
		_esir_lord(d)])
	if K.statu == "kral" and not d.get("ikna_denendi", false) and int(d.get("lord_no", -1)) != 0:
		dg.append(["Sana katılmasını iste", func():
			var e: String = K.esir_ikna(d)
			_pencere_ac(d["ad"], e if e != "" else "%s artık senin lordun!" % d["ad"], [["Tamam", _esir_penceresi]])])
	dg.append(["Serbest bırak (ilişki +%d)" % (11 if S.agirlandi(d) else 8), func():
		K.esir_birak(d)
		_esir_penceresi()])
	dg.append(["Geri", _esir_penceresi])
	_pencere_ac(d["ad"], m, dg, 13.0)

## Yaralılar, sargı, hekim, esir askerler ve ganimet payı
func _sifa_penceresi() -> void:
	var K := Kampanya
	var S := K.Sifa
	var d: Dictionary = S.durum()
	var v := _pencere_ac("Yaralılar ve esirler", "", [], 14.0, true)
	var iki := HBoxContainer.new()
	iki.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iki.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(iki)
	var sol := _sutun(iki, "Yaralılar (%d)" % S.yarali_sayisi())
	var bakim: String = ["Bakan yok: günde %6 ölüm, iyileşme yavaş", "Sargıyla bakılıyor: günde %2 ölüm", "Hekim bakıyor: günde binde 5 ölüm"][S.bakim()]
	_bos_satir(sol, "%s.\nSargı: %d%s · hekim: %s" % [bakim, int(d["bez"]), "" if d["hekim"] or S.yatan() == 0 else " (günde %d gider)" % S.yatan(), "var (%d altın/gün)" % S.HEKIM_MAAS if d["hekim"] else "yok"])
	if int(K.yuk(K.oyuncu()).get("kumas", 0)) > 0:
		_dugme(sol, "Kumaştan sargı kes (+%d)" % S.BEZ_KUMAS, func():
			S.bez_kes()
			_sifa_penceresi())
	if d["hekim"]:
		_dugme(sol, "Hekime yol ver", func():
			d["hekim"] = false
			_sifa_penceresi())
	var bekleyen: int = S.yarali_sayisi() - S.yatan()
	if bekleyen > 0:
		_bos_satir(sol, "%d asker iyileşti, orduda yer bekliyor. %d gün içinde yer açılmazsa evine döner." % [bekleyen, S.BEKLEME])
	var say := {}
	for a in d["yarali"].filter(func(x): return float(x[5]) > 0.0):
		var ad: String = K.Birlikler.ad(a[2]) if a[2] != "" else "%s %s" % [K.KADEME_ADI[a[1]], K.TUR_ADI[a[0]].to_lower()]
		var e: Array = say.get(ad, [0, 0.0])
		say[ad] = [e[0] + 1, maxf(e[1], float(a[5]))]
	for ad in say:
		_bos_satir(sol, "%d %s · en geç %d güne ayakta" % [say[ad][0], ad, ceili(say[ad][1] / S.iyilesme_hizi(false) * (1.0 if S.bakim() > 0 else 2.0))])
	if say.is_empty():
		_bos_satir(sol, "Yaralın yok.")
	for yer in d["sifahane"]:
		var hazir: int = d["sifahane"][yer].filter(func(a): return float(a[5]) <= 0.0).size()
		_bos_satir(sol, "%s şifahanesinde %d yaralı · iyileşen %d" % [yer, d["sifahane"][yer].size(), hazir])
	var sag := _sutun(iki, "Esir askerler (%d)" % S.tutsak_sayisi())
	if S.tutsak_sayisi() == 0:
		_bos_satir(sag, "Esirin yok. Zaferlerde düşmanın bir kısmı teslim olur. Ordunun yarısından fazlası güdülemez.")
	for k in d["tutsak"]:
		var kim: String = K.kr(k)["ad"] + " askeri" if k >= 0 else "haydut"
		_bos_satir(sag, "%d %s · çağrıyı reddeden dağılır, fidyesi kalmaz" % [d["tutsak"][k], kim])
		var h := HFlowContainer.new()
		h.add_theme_constant_override("h_separation", int(u * 0.12))
		sag.add_child(h)
		var no: int = k
		var yap := func(f: Callable) -> void:
			var s: String = f.call(no)
			K.kaydet()
			_sifa_penceresi()
			kisa_mesaj(s, 4.0)
		_dugme(h, "Orduya çağır · %%%d" % int(S.katilim_orani(k) * 100.0), func(): yap.call(S.askere_al))
		if S.odeyen(k):
			_dugme(h, "Fidye %d" % (int(d["tutsak"][k]) * S.TUTSAK_FIDYE), func(): yap.call(S.tutsak_fidye))
		_dugme(h, "Salıver", func(): yap.call(S.tutsak_saliver))
	_dugme(sag, "Esir lordlar (%d)" % K.esirler().size(), _esir_ac.bind(_sifa_penceresi))
	_dugme(sag, "Ganimet: %s" % ("askerle paylaşılıyor (−%%%d, +5 moral)" % int(S.PAY_ORAN * 100) if d["pay"] else "hepsi kasaya"), func():
		d["pay"] = not d["pay"]
		_sifa_penceresi())
	_dugme(v, "Geri", _ordu_penceresi)

func _sifahane_penceresi(y: Dictionary) -> void:
	var K := Kampanya
	var S := K.Sifa
	var d: Dictionary = S.durum()
	var yatan: Array = S.sifahanede(y)
	var hazir := yatan.filter(func(a): return float(a[5]) <= 0.0).size()
	var m := "Altın: %d · Yanında %d yaralı · Sargı %d\nBurada yatan: %d · iyileşen: %d. Şifahanede kimse ölmez, iyileşme hızlıdır." % [K.altin, S.yarali_sayisi(), int(d["bez"]), yatan.size(), hazir]
	var dg := []
	var yap := func(f: Callable, tamam: String) -> void:
		var h: String = f.call()
		_sifahane_penceresi(y)
		kisa_mesaj(h if h != "" else tamam)
	if S.yarali_sayisi() > 0:
		dg.append(["Yaralıları bırak · %d" % S.birak_bedeli(), func(): yap.call(S.sifahaneye_birak.bind(y), "Yaralılar yataklara alındı")])
	if hazir > 0:
		dg.append(["İyileşenleri al (%d)" % hazir, func():
			var n: int = S.taburcu(y)
			_sifahane_penceresi(y)
			kisa_mesaj("%d asker safa döndü" % n if n > 0 else "Ordunda yer yok")])
	if not d["hekim"]:
		dg.append(["Hekim tut · %d" % S.HEKIM_BEDEL, func(): yap.call(S.hekim_tut, "Hekim ordunla yürüyecek")])
	dg.append(["20 sargı · %d" % (20 * S.BEZ_FIYATI), func(): yap.call(S.bez_al.bind(20), "20 sargı alındı")])
	dg.append(["Geri", func(): yerlesim_ac(y)])
	_pencere_ac("%s — Şifahane" % y["ad"], m, dg, 13.0)

func _krallik_penceresi() -> void:
	var K = Kampanya
	var metin := "Durumun: %s  ·  Ün: %d" % [_statu_metni(), K.un]
	if K.statu == "parali":
		metin += "  ·  Paralı ücreti: %d altın/gün" % K.parali_ucret()
	if K.ittifak_kalan() > 0:
		metin += "  ·  Müttefik %s (%d gün)" % [K.kr(K.muttefik).ad, K.ittifak_kalan()]
	var v := _pencere_ac("Krallıklar", metin, [], 16.0, true, "krallik")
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
	for k in K.krallik_listesi():
		var kd: Dictionary = K.kr(k)
		var ad := Label.new()
		ad.text = kd["ad"] + (" (yıkıldı)" if not K.yasiyor(k) else "") + (" (seninki)" if k == K.oyuncu_krallik else "")
		ad.modulate = (kd["renk"] as Color).lerp(Color.WHITE, 0.45)
		g.add_child(ad)
		var toprak := Label.new()
		toprak.text = str(K.yerlesimler.filter(func(y): return K.yer_krallik(y) == k).size())
		g.add_child(toprak)
		var gl := Label.new()
		gl.text = str(int(K.krallik_gucu(k))) if K.yasiyor(k) else "—"
		g.add_child(gl)
		var dus := []
		for h in K.krallik_listesi():
			if K.savasta(k, h):
				dus.append(K.kr(h)["ad"])
		var sl := Label.new()
		sl.text = ", ".join(dus) if not dus.is_empty() else "barış"
		sl.custom_minimum_size.x = u * 4.2
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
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
	_dugme(alt, "Esirler (%d)" % K.esirler().size(), _esir_ac.bind(_krallik_penceresi))
	_dugme(alt, "İç savaş" if K.IcSavas.var_mi() else "Hizip ve sürgün", func(): _icsavas_penceresi())
	_dugme(alt, "Casuslar (%d)" % K.casusluk.get("casuslar", []).size(), func(): _casus_penceresi())
	_dugme(alt, "Kapat", _pencere_kapat)

## Bir krallıkla görüşme: kralla (pencereden) ya da onun bir lorduyla (haritada).
func _krallik_gorusme(k: int, lord: Dictionary) -> void:
	var K = Kampanya
	if k == K.IcSavas.ASI:
		_icsavas_penceresi()
		return
	var kd: Dictionary = K.kr(k)
	var kim: String = ("%s, %s adına konuşuyor." % [lord["ad"], kd["ad"]]) if not lord.is_empty() else "%s sarayı" % kd["ad"]
	var metin := "%s\n%s\nİlişkiniz: %d  ·  Ün: %d" % [kim, kd["tarif"], int(K.iliski[k]), K.un]
	var savasta: bool = K.oyuncuya_dusman(k)
	if savasta and (K.statu != "bagimsiz" or K.kisisel_dusman.has(k)):
		metin += "\nŞu an onlarla SAVAŞTASIN."
	var dugmeler := []
	var geri := func(): _krallik_gorusme(k, lord)
	var T := Kampanya.Ticaret
	if T.durum()["yasak"].has(k):
		metin += "\nSana ambargo uyguluyorlar, pazarları kapalı."
		if not Kampanya.oyuncuya_dusman(k): dugmeler.append(["Kefaret öde · %d" % T.kefaret(k), func():
			var h: String = T.kefaret_ode(k)
			geri.call()
			kisa_mesaj(h if h != "" else "Ambargo kalktı")])
	if K.statu == "kral" and k < 8:
		var var_mi: bool = T.durum()["ambargo"].has(k)
		if var_mi:
			metin += "\nSen onlara ambargo uyguluyorsun: uzman malları tükeniyor, senin şehirlerinle ticaretleri kesik."
		dugmeler.append(["Ambargoyu kaldır" if var_mi else "Ambargo koy (ilişki −10)", func():
			var h: String = T.ambargo_degistir(k)
			geri.call()
			if h != "":
				kisa_mesaj(h)])
	var islem := func(sonuc: String, basari: String):
		kisa_mesaj(sonuc if sonuc != "" else basari)
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek._yerlesimleri_yenile()
		_krallik_gorusme(k, lord)
	match K.statu:
		"haydut":
			metin += "\n\n\"Haydutlarla konuşacak sözümüz yok.\" Bir yer ele geçirip kendi krallığını kur ya da kan parasını ödeyip genel af al."
			dugmeler.append(["Genel af · %d altın" % K.Kanun.af_bedeli(), func(): islem.call(K.Kanun.genel_af(k), "Affedildin. Artık bağımsızsın.")])
		"bagimsiz":
			if K.Kanun.azili(k):
				metin += "\nBu ülkede azılı sayılıyorsun (%d/100). Ordular bu yüzden de peşinde." % int(K.Kanun.aranma(k))
				dugmeler.append(["Cezanı öde · %d altın" % K.Kanun.ceza(k), func(): islem.call(K.Kanun.ceza_ode(k), "Adın listeden silindi.")])
			if savasta and not K.kisisel_dusman.has(k):
				metin += "\nSavaş ilan edilmedi; cezanı ödersen düşmanlık biter."
			elif savasta:
				var h: int = K.baris_harac(k)
				dugmeler.append(["Barış iste" + (" (%d altın)" % h if h > 0 else ""), func(): islem.call(K.baris_teklif(k, true), "Barış sağlandı.")])
			else:
				var ucret: int = K.parali_ucret()
				var b1: String = K.parali_olabilir(k)
				dugmeler.append(["Paralı asker ol (%d altın/gün, peşin %d)" % [ucret, K.Kanun.pesinat()], func(): islem.call(K.parali_ol(k), "Artık %s için savaşıyorsun." % kd["ad"])])
				var b2: String = K.vasal_olabilir(k)
				dugmeler.append(["Biat et (vasal ol)", func(): islem.call(K.vasal_ol(k), "Artık %s lordusun!" % kd["ad"])])
				dugmeler.append(["Savaş aç", func(): islem.call(K.savas_ilan_et(k), "Savaş açtın!")])
				metin += "\n\nParalı asker: %s\nBiat: %s" % ["uygun" if b1 == "" else b1, "uygun (topraklar ele geçirdikçe senin olur)" if b2 == "" else b2]
		"parali":
			if k == K.oyuncu_krallik:
				metin += "\n\nOnlar için paralı asker olarak savaşıyorsun (%d altın/gün)." % K.parali_ucret()
				var sz: Dictionary = K.Kanun.sozlesme()
				metin += "\nSözleşmenin bitmesine %d gün var. " % maxi(0, int(sz["bitis"]) - K.gun()) + ("İlk süreni doldurdun, istediğin gün cezasız ayrılabilirsin." if sz.get("serbest", false) else "Erken bozarsan peşinatı (%d altın) geri verirsin, ilişkin 12 düşer ve 15 gün iş bulamazsın." % int(sz["pesin"]))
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
				var tac: String = K.tac_engeli()
				if tac != "":
					metin += "\n" + tac
					dugmeler.append(["Topraklarını bırakıp ayrıl", func(): islem.call(K.ayril(true), "Topraklarını krala bıraktın ve ayrıldın.")])
				else:
					dugmeler.append(["Krallıktan ayrıl", func(): islem.call(K.ayril(), "Krallıktan ayrıldın.")])
			else:
				metin += "\n\nSen %s lordusun; diplomasiyi kralın yürütür." % K.kr(K.oyuncu_krallik)["ad"]
		"kral":
			var DP = K.Diplomasi
			metin += "\nGüven %d/100, %s. Güçleri seninkine oranla %%%d." % [roundi(DP.guven(k)), DP.guven_adi(DP.guven(k)), int(DP.guc_orani(k) * 100)]
			if DP.pakt_kalan(k) > 0:
				metin += "\nSaldırmazlık anlaşması: %d gün kaldı." % DP.pakt_kalan(k)
			dugmeler.append(["Pazarlık masası", func(): _masa_penceresi(k, DP.bos_masa(), lord)])
			dugmeler.append(["Haraç ve savaş nedeni", func(): _diplomasi_penceresi(k, lord)])
			if savasta:
				var h: int = K.baris_harac(k)
				metin += "\n\n" + ("Barışa hazırlar." if h == 0 else "Barış için %d altın haraç istiyorlar." % h)
				dugmeler.append(["Barış yap" + (" (%d altın)" % h if h > 0 else ""), func(): islem.call(K.baris_teklif(k, true), "Barış sağlandı.")])
			else:
				var b2: String = K.vasal_olabilir(k)
				var teklif: Dictionary = K.elci_teklifi(k)
				if teklif.kazanc > 0:
					dugmeler.append(["Elçi gönder (%d altın, +%d ilişki)" % [teklif.altin, teklif.kazanc], func(): islem.call(K.elci_gonder(k), "Elçi gönderildi.")])
				else:
					metin += "\n" + str(teklif.aciklama)
				if K.ittifak_kalan() > 0 and k == K.muttefik:
					metin += "\nKarşılıklı savunma ittifakı · %d gün kaldı. Mevcut savaşlar ayrı barış gerektirir." % K.ittifak_kalan()
					dugmeler.append(["İttifakı bitir (−10 ilişki)", func(): _pencere_ac("İttifakı bitir", "Sözünü bozarsın: ilişki 10, güven 15, öteki saraylarda güven 8 azalır.", [["Yine de bitir", func(): islem.call(K.ittifak_boz(k), "İttifak sona erdi.")], ["Vazgeç", geri]], 12.0)])
				else:
					if K.ittifak_kalan() == 0:
						metin += "\nSavunma ittifakı için %d ilişki gerekir. %d gün boyunca birinize savaş açılırsa diğeriniz de savunmaya katılır." % [K.ITTIFAK_ILISKI, K.ITTIFAK_GUN]
						dugmeler.append(["İttifak kur", func(): islem.call(K.ittifak_kur(k), "Savunma ittifakı kuruldu.")])
					dugmeler.append(["Savaş ilan et", func():
						var bedel: String = K.Diplomasi.savas_bedeli(k)
						if bedel == "":
							islem.call(K.savas_ilan_et(k), "Savaş ilan ettin!")
							return
						_pencere_ac("Savaş ilanı", bedel, [["Yine de savaş aç", func(): islem.call(K.savas_ilan_et(k), "Savaş ilan ettin!")], ["Vazgeç", geri]], 12.0)])
				if not lord.is_empty() and lord.get("lord_no", -1) != 0:
					metin += "\n%s sana katılmaya ikna edilebilir (şans ~%%%d, %d altın)." % [lord["ad"], int(K.ikna_sansi(lord) * 100), K.IKNA_FIYATI]
					dugmeler.append(["Bize katılmaya ikna et", func(): islem.call(K.lord_ikna(lord), "%s artık senin lordun!" % lord["ad"])])
				dugmeler.append(["Biat et (topraklarınla katıl)", func(): islem.call(K.vasal_ol(k), "Krallığın artık %s parçası." % Turkce.ek(kd["ad"], "in"))])
				metin += "\nBiat: %s" % ("uygun" if b2 == "" else b2)
	# Uzun durumda da sığsın: metin ve düğmeler kayar, Kapat hep altta
	var p := _kayan_pencere(kd["ad"], 14.0, 0)
	var yazi := Label.new()
	yazi.text = metin
	yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p[1].add_child(yazi)
	var akis := HFlowContainer.new()
	akis.alignment = FlowContainer.ALIGNMENT_CENTER
	akis.add_theme_constant_override("h_separation", int(u * 0.25))
	akis.add_theme_constant_override("v_separation", int(u * 0.2))
	p[1].add_child(akis)
	for x in dugmeler:
		_dugme(akis, x[0], x[1])
	_kaydirilir(p[1])
	_dugme(p[3], "Kapat", _pencere_kapat)

## 0.68: casuslar, karşı istihbarat, yakalanan yabancı casus, saray komplosu
func _casus_penceresi(kaydirma := 0) -> void:
	var K := Kampanya
	var C := K.Casusluk
	var d: Dictionary = C.durum()
	var p := _kayan_pencere("Casusluk", 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(h: String, basari: String):
		_casus_penceresi(_kayma())
		if h != "" or basari != "":
			kisa_mesaj(h if h != "" else basari, 3.0)
	var ko: Dictionary = d["komplo"]
	if not ko.is_empty():
		ic.add_child(Tema.baslik("Sarayda komplo var", u, 0.36))
		_bos_satir(ic, "Lordlarından biri sana karşı çalışıyor. %d gün içinde bulmazsan planını gerçekleştirir. İpuçları şüphelileri azaltır; karşı istihbarat ipucu bulma olasılığını artırır. Küskün lordlar daha çok kuşku çeker ama elebaşı gülümseyen biri de olabilir. Hainin gönlünü alırsan vazgeçer." % maxi(0, C.KOMPLO_SURE - (K.gun() - int(ko["gun"]))))
		var s0 := _kart_kutusu(ic)
		_isletme_yazisi(s0, "%d şüpheli · %d ipucu" % [ko["supheli"].size(), ko["ipucu"]])
		_dugme(s0, "Hizmetkârları sorgula · %d" % C.SORGU_BEDELI, func(): tazele.call(C.sorgu(), "Biri dilini tutamadı")).disabled = ko["supheli"].size() <= 1 or K.altin < C.SORGU_BEDELI
		for ad in ko["supheli"]:
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s · %s" % [ad, K.Soylular.HUYLAR[K.Soylular.huy(ad)][0].to_lower()])
			_dugme(s, "Suçla", func(): _pencere_ac("Suçlama", "%s suçluysa toprakları sana kalır, kendisi sürülür. Suçsuzsa sana ağır küser, meşruiyetin 6 azalır ve asıl hain izini kaybettirir." % ad, [
				["Suçla", func(): tazele.call(C.sucla(ad), "Hain bulundu!")], ["Vazgeç", func(): _casus_penceresi(_kayma())]], 12.0))
	var yb: Dictionary = d["yabanci"]
	if not yb.is_empty():
		ic.add_child(Tema.baslik("Zindanda yabancı casus", u, 0.36))
		_bos_satir(ic, "%s, %s sarayı için çalışıyormuş. Karar vermezsen sekiz günde kaçar." % [yb["ad"], K.kr(yb["k"])["ad"]])
		for x in [["cevir", "Kendi tarafına çevir", "O krallık hakkında on iki günlük haber"], ["fidye", "Fidyeyle geri ver", "160 altın, ilişki -3"], ["gonder", "Armağanla geri yolla", "İlişki +6, sana güvenleri artar"], ["sus", "Meydanda teşhir et", "İlişki -8, kırk gün yeni casus gelmez"]]:
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s\n%s" % [x[1], x[2]])
			_dugme(s, "Buyur", func(): tazele.call(C.yabanci_karar(x[0]), "Karar uygulandı"))
	ic.add_child(Tema.baslik("Casusların (%d/%d)" % [d["casuslar"].size(), C.azami()], u, 0.36))
	if d["casuslar"].is_empty():
		_bos_satir(ic, "Casusun yok. Şehir tavernalarında ara, adaylar on günde bir değişir.")
	for c in d["casuslar"]:
		var s := _kart_kutusu(ic)
		var no: int = c["no"]
		var ne := "boşta"
		if int(c["esir"]) >= 0:
			ne = "%s zindanında" % K.kr(c["esir"])["ad"]
		elif c["gorev"] != "":
			ne = "%s: %s, %d gün" % [C.GOREVLER[c["gorev"]][0].to_lower(), c["hedef"] if c["hedef"] != "" else K.kr(c["k"])["ad"], maxi(0, int(c["bitis"]) - K.gun())]
		_isletme_yazisi(s, "%s · %s kılığında · beceri %d/5\n%s · haftalık %d altın" % [c["ad"], c["kilik"], c["beceri"], ne, int(c["beceri"]) * C.HAFTALIK])
		if int(c["esir"]) >= 0:
			_dugme(s, "Kurtar · %d" % C.kurtarma_bedeli(c), func(): tazele.call(C.kurtar(no), "Zindancının cebi doldu")).disabled = K.altin < C.kurtarma_bedeli(c)
		elif c["gorev"] == "":
			_dugme(s, "Görev ver", func(): _casus_gorevi(no))
		else:
			_dugme(s, "Geri çağır", func(): tazele.call(C.geri_cagir(no), "Haber salındı"))
		_dugme(s, "Yol ver", func(): _pencere_ac("Yol ver", "%s bir daha dönmez." % c["ad"], [["Yol ver", func(): tazele.call(C.birak(no), "")], ["Vazgeç", func(): _casus_penceresi()]], 10.0))
	ic.add_child(Tema.baslik("Karşı istihbarat", u, 0.36))
	_bos_satir(ic, "Toprağın olunca yabancı casuslar da gelir: yangın, hırsızlık, fısıltı. Adamların ne kadar çoksa o kadarını yakalarsın.")
	var sk := _kart_kutusu(ic)
	_isletme_yazisi(sk, "%s · haftada %d altın · yakalama %%%d" % [C.KARSI[d["karsi"]][0], C.KARSI[d["karsi"]][1], [10, 35, 60, 82][d["karsi"]]])
	for i in C.KARSI.size():
		_dugme(sk, "%d altın" % C.KARSI[i][1] if i > 0 else "Yok", func(): tazele.call(C.karsi_sec(i), "")).disabled = i == int(d["karsi"])
	for k in d["rapor"]:
		if C.raporlu(k):
			var n: int = C.niyet(k)
			_bos_satir(ic, "%s raporu (%d gün): güç %d, %s." % [K.kr(k)["ad"], int(d["rapor"][k]) - K.gun(), int(K.krallik_gucu(k)), "savaş niyeti %s üstüne" % K.kr(n)["ad"] if n >= 0 else "savaş niyeti yok"])
	for ad in d["plan"]:
		_bos_satir(ic, "%s kapı planı elinde (%d gün)." % [ad, int(d["plan"][ad]) - K.gun()])
	for ad in d["nifak"]:
		_bos_satir(ic, "%s ikna olmaya yatkın (%d gün)." % [ad, int(d["nifak"][ad]) - K.gun()])
	_kaydirilir(ic)
	_dugme(p[3], "Kapat", _pencere_kapat)

## 0.69: hizip, iç savaş, kopan beylik ve sürgünler
func _icsavas_penceresi(kaydirma := 0) -> void:
	var K := Kampanya
	var I := K.IcSavas
	var d: Dictionary = I.durum()
	var t: Dictionary = d["taraf"]
	var h: Dictionary = d["hizip"]
	var p := _kayan_pencere("Hizip ve sürgün" if t.is_empty() else ("Ayrılan beylik" if t["hal"] == "kopuk" else "İç savaş"), 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var tazele := func(hata: String, basari: String):
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek._yerlesimleri_yenile()
		_icsavas_penceresi(_kayma())
		if hata != "" or basari != "":
			kisa_mesaj(hata if hata != "" else basari, 3.5)
	var onay := func(baslik: String, metin: String, is_: Callable, basari: String):
		_pencere_ac(baslik, metin, [[baslik, func(): tazele.call(is_.call(), basari)], ["Vazgeç", func(): _icsavas_penceresi(_kayma())]], 12.0)
	if t.is_empty() and K.Gecmis.etki("taht") > 0.0 and K.statu != "kral":
		var s := _kart_kutusu(ic)
		var e: String = I.taht_engeli()
		_isletme_yazisi(s, "Tahtını iste · %d altın\n%s ikiye bölünür, eski dostların senin yanında savaşır. Payınız senin ordunla birlikte sayılır.%s" % [K.Gecmis.TAHT_BEDEL, K.kr(clampi(K.oyuncu_koken, 0, 7))["ad"], "\n" + e if e != "" else ""])
		_dugme(s, "Sancağı kaldır", func(): onay.call("Sancağı kaldır", "Önce kendin bir kale al. Yirminci günden sonra güç payınız yüzde 55'i geçerse bütün krallık senin olur. Altmışıncı günde payınız yüzde 30'un üstündeyse yarısı senin olur, altındaysa ya da kaleniz kalmazsa her şeyi kaybedersin.", I.taht_iste, "Taht savaşı başladı")).disabled = e != ""
	if not t.is_empty():
		var a: int = t["ana"]
		var benim: bool = a == K.OYUNCU_K
		var kb := _kart_kutusu(ic)
		kb.add_child(Arma.yeni(I.ASI, u * 0.9))
		_isletme_yazisi(kb, "%s · önderi %s\n%d lord · %d şehir ve kale · güç payı %%%d" % [K.kr(I.ASI)["ad"], t["lider"], I.lordlar(I.ASI).size(), I.kaleler(I.ASI).size(), int(I.asi_orani() * 100.0)])
		if not benim and K.oyuncu_krallik == I.ASI and K.statu in ["vasal", "parali"]:
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "Onlardan ayrıl\nToprağın varsa onunla kendi krallığını kurarsın ama aranızda savaş çıkar. Toprağın yoksa bağımsız kalırsın.")
			_dugme(s, "Ayrıl", func(): onay.call("Ayrıl", "%s ile bağın kopar, ilişkin 40 azalır." % K.kr(I.ASI)["ad"], K.ayril, "Bağın koptu"))
		elif not benim and K.statu in ["bagimsiz", "kral"] and K.oyuncuya_dusman(I.ASI):
			var s := _kart_kutusu(ic)
			var bh: int = K.baris_harac(I.ASI)
			_isletme_yazisi(s, "Onlarla savaştasın\n%s" % ("Barışa hazırlar." if bh == 0 else "Barış için %d altın istiyorlar." % bh))
			_dugme(s, "Barış yap" + (" · %d" % bh if bh > 0 else ""), func(): tazele.call(K.baris_teklif(I.ASI, true), "Barış sağlandı")).disabled = K.altin < bh
		if benim and t["hal"] == "savas":
			_bos_satir(ic, "Önderlerini esir alır ya da bütün kalelerini geri kazanırsan ayaklanma çöker. Başkentin düşerse ayrılık kesinleşir.")
			var s := _kart_kutusu(ic)
			var kalan: int = int(t["teklif"]) - K.gun()
			_isletme_yazisi(s, "Ayrılığı tanı\nSavaş biter, ellerindeki toprak onlarda kalır, meşruiyet 12 azalır." + ("\n%d gün sonra masaya otururlar." % kalan if kalan > 0 else ""))
			_dugme(s, "Tanı", func(): onay.call("Ayrılığı tanı", "%s kendi beyliğini kurar. Sonra sözle ya da kılıçla geri alabilirsin." % t["lider"], I.tani, "Barış ilan edildi")).disabled = kalan > 0
		elif t["hal"] == "karar":
			_bos_satir(ic, "Ayaklanma çöktü. %d gün içinde karar vermezsen hepsi affedilmiş sayılır." % maxi(0, 10 - (K.gun() - int(t["gun"]))))
			for x in [["affet", "Hepsini affet", "Lordlar topraklarıyla döner ve sana ısınır. Meşruiyet +2."], ["surgun", "Önderi sürgüne yolla", "%s gider, kalan toprağı sana geçer. Ötekiler döner. Meşruiyet +6." % t["lider"]], ["musadere", "Topraklarına el koy", "Önder sürülür, bütün toprakları sana kalır. Dönen lordlar küskün olur, halk desteği 6 azalır. Meşruiyet +8."]]:
				var s := _kart_kutusu(ic)
				_isletme_yazisi(s, "%s\n%s" % [x[1], x[2]])
				_dugme(s, "Buyur", func(): tazele.call(I.karar(x[0]), "Krallık yeniden tek sancak altında"))
		elif benim:
			var savas: bool = K.savasta(K.OYUNCU_K, I.ASI)
			var bekle: int = int(t["teklif"]) - K.gun()
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "Yeniden birleşme öner · %d altın · kabul olasılığı %%%d\nMeşruiyetin yükseldikçe ve gücün arttıkça kabul etmeleri kolaylaşır. Reddederlerse altın sende kalır.%s" % [I.birlesme_bedeli(), int(I.birlesme_sansi() * 100.0), "\n%d gün sonra sorabilirsin." % bekle if bekle > 0 else ""])
			_dugme(s, "Öner", func(): tazele.call(I.birles(), "Krallık birleşti!")).disabled = bekle > 0 or savas or K.altin < I.birlesme_bedeli()
			var s2 := _kart_kutusu(ic)
			_bos_satir(ic, "Beylik altmış günden sonra bir gün yakınındaki krallığa bağlanabilir. O zaman toprağı ancak o krallıktan alırsın.")
			_isletme_yazisi(s2, "Kılıçla geri al\nKendi toprağın sayıldığı için halk ve saraylar bunu yadırgamaz.")
			_dugme(s2, "Savaş aç", func(): tazele.call(I.geri_al(), "Sancaklar kalktı"))
		else:
			_bos_satir(ic, "Tahtın için savaşıyorsun. Güç payına senin ordun da katılır. Yirminci günden sonra pay yüzde 55'i geçerse ve kendi aldığın bir kale varsa taht senin. Altmışıncı günde pay yüzde 30'un üstündeyse yarısı senin olur, altındaysa ya da kaleniz kalmazsa her şeyi kaybedersin." + ("" if I.prens_kalesi() else " Henüz kendi kalen yok.") if t.get("prens", false) and K.oyuncu_krallik == I.ASI else "%s krallığı ikiye bölündü. Yirmi beş günden sonra ya taht el değiştirir, ya ayaklanma bastırılır, ya da asiler ayrı bir beylik olur." % K.kr(a)["ad"] if t["hal"] == "savas" else "%s, %s krallığından ayrıldı. İki taraf bir gün yeniden birleşebilir." % [t["lider"], K.kr(a)["ad"]])
			if t["hal"] == "savas":
				for x in [["tac", "Tahta yardım et", K.kr(a)["ad"]], ["asi", "Asilere yardım et", K.kr(I.ASI)["ad"]]]:
					if x[0] == "tac" and K.oyuncu_krallik == I.ASI:  # savaştığın tarafa yardım edilmez
						continue
					var s := _kart_kutusu(ic)
					_isletme_yazisi(s, "%s · %d altın · %d/3\n%s tarafına on beş asker gider, kazanma olasılığı artar. Kazanırsa seni hatırlar, öteki taraf darılır." % [x[1], I.YARDIM_BEDEL, t["yardim"][x[0]], x[2]])
					_dugme(s, "Yolla", func(): tazele.call(I.yardim_et(x[0]), "Yardım yola çıktı")).disabled = K.altin < I.YARDIM_BEDEL
				if K.statu == "vasal" and K.oyuncu_krallik in [a, I.ASI] and not t.get("saf", false):
					var s := _kart_kutusu(ic)
					_isletme_yazisi(s, "Saf değiştir\nToprağınla öteki tarafa geçersin. Bunu yalnız bir kez yapabilirsin.")
					_dugme(s, "Geç", func(): onay.call("Saf değiştir", "Artık %s için savaşacaksın." % K.kr(I.ASI if K.oyuncu_krallik == a else a)["ad"], I.saf_degistir, "Sancağın karşı safta"))
	if not h.is_empty():
		ic.add_child(Tema.baslik("Lordların hizbi", u, 0.36))
		var guc: float = I.hizip_gucu() / maxf(1.0, K.krallik_gucu(K.OYUNCU_K))
		if int(h["son"]) > 0:
			_bos_satir(ic, "%s adına istekleri: \"%s.\" %d gün içinde cevap bekliyorlar. Reddedersen ve kaleleri varsa iç savaş çıkar." % [h["lider"], I.ISTEKLER[h["istek"]][0], maxi(0, int(h["son"]) - K.gun())])
			var s := _kart_kutusu(ic)
			var e: String = I.kabul_engeli()
			_isletme_yazisi(s, "%s%s\nLordlar yumuşar, meşruiyet 6 azalır.%s" % [I.ISTEKLER[h["istek"]][1], " (%d altın)" % I.istek_bedeli() if h["istek"] == "altin" else "", "\n" + e if e != "" else ""])
			_dugme(s, "Kabul et", func(): tazele.call(I.cevapla(true), "Hizip dağıldı")).disabled = e != ""
			if I.ret_engeli() != "":
				_bos_satir(ic, I.ret_engeli())
			_dugme(s, "Reddet", func(): onay.call("Reddet", "Hizbin krallık içindeki güç payı %%%d. Kaleleri varsa iç savaş başlar, yoksa önderleri sürgüne gider." % int(guc * 100.0), func(): return I.cevapla(false), "Cevabın gitti")).disabled = I.ret_engeli() != ""
		else:
			_bos_satir(ic, "%s önderliğinde %d lord birlikte hareket ediyor, krallık içindeki güç payları %%%d. %d gün sonra bir istekle gelecekler. Üyelerin gönlünü alırsan hizip dağılır." % [h["lider"], h["uyeler"].size(), int(guc * 100.0), maxi(0, I.HIZIP_SURE - (K.gun() - int(h["gun"])))])
		for ad in h["uyeler"]:
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s%s · bağlılık %d" % [ad, " (önder)" if ad == h["lider"] else "", int(K.Soylular.bag(ad))])
			_dugme(s, "Hizipten kopar · %d" % I.ayart_bedeli(ad), func(): tazele.call(I.ayart(ad), "%s sana döndü" % ad)).disabled = K.altin < I.ayart_bedeli(ad)
	if t.is_empty() and h.is_empty():
		_bos_satir(ic, "Şu an ayaklanan ya da hizip kuran yok. Kendi krallığında bağlılığı 36 altına düşen iki lord bir araya gelirse hizip kurar.")
	if not d["surgun"].is_empty():
		ic.add_child(Tema.baslik("Sürgünler", u, 0.36))
	for sg in d["surgun"]:
		var s := _kart_kutusu(ic)
		var ad: String = sg["ad"]
		var kendi: bool = int(sg["k"]) == K.OYUNCU_K
		_isletme_yazisi(s, "%s · %s · %d gündür sürgünde%s" % [ad, "senin eski lordun" if kendi else K.kr(int(sg["k"]))["ad"] + " tahtında hak iddia ediyor", K.gun() - int(sg["gun"]), " · sarayında" if sg["sarayda"] else ""])
		if not K.Yonetim.kral():
			continue
		if kendi:
			var af: int = I.af_kalan(sg)
			_dugme(s, "Affet" if af == 0 else "Affet · %d gün sonra" % af, func(): tazele.call(I.surgun_al(ad), "%s geri döndü" % ad)).disabled = af > 0
		elif not sg["sarayda"]:
			_dugme(s, "Saraya al · %d" % I.SARAY_BEDEL, func(): onay.call("Saraya al", "İlişki 10 azalır ama %s ile savaş için haklı nedenin olur. İstersen sonra iddiacıyı orduyla geri yollarsın." % K.kr(int(sg["k"]))["ad"], func(): return I.surgun_al(ad), "%s sarayında" % ad)).disabled = K.altin < I.SARAY_BEDEL
		else:
			var e: String = I.kiskirt_engeli(sg)
			_dugme(s, "Yolcu et", func(): tazele.call(I.yolcu_et(ad), "%s sarayından ayrıldı" % ad))
			_dugme(s, "Tahtına yolla · %d" % I.KISKIRT_BEDEL, func(): onay.call("Tahtına yolla", "%s krallığında iç savaş çıkar. Sana güvenleri 20, ilişkin 25 azalır." % K.kr(int(sg["k"]))["ad"], func(): return I.kiskirt(ad), "İç savaş başladı")).disabled = e != ""
			if e != "":
				_bos_satir(ic, e)
	_kaydirilir(ic)
	_dugme(p[3], "Kapat", _pencere_kapat)

## Görev, krallık ve hedef seçimi
func _casus_gorevi(no: int, gorev := "", k := -1) -> void:
	var K := Kampanya
	var C := K.Casusluk
	var c: Dictionary = C.bul(no)
	if c.is_empty() or not C.bosta(c):
		_casus_penceresi()
		return
	var p := _kayan_pencere("%s için görev" % c["ad"] if gorev == "" else C.GOREVLER[gorev][0], 15.0, 0)
	var ic: VBoxContainer = p[1]
	if gorev == "":
		for g in C.GOREVLER:
			var x: Array = C.GOREVLER[g]
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s · %d altın · %d gün\n%s" % [x[0], x[3], x[2], x[1]])
			_dugme(s, "Seç", func(): _casus_gorevi(no, g)).disabled = K.altin < int(x[3]) or (g == "nifak" and K.statu != "kral")
			if g == "nifak" and K.statu != "kral":
				_bos_satir(ic, "Lordlar ancak kendi krallığın varsa sana katılır.")
	elif k < 0:
		for i in K.KRALLIKLAR.size():
			if C.hedef_krallik(i):
				var s := _kart_kutusu(ic)
				_isletme_yazisi(s, "%s · başarı %%%d%s" % [K.kr(i)["ad"], int(C.sans(c, gorev, i) * 100), " · savaştasınız" if K.oyuncuya_dusman(i) else ""])
				_dugme(s, "Seç", func(): _casus_gorevi(no, gorev, i))
	else:
		_bos_satir(ic, "Başarı %%%d. Başaramazsa yarı olasılıkla yakalanır: ilişki %d azalır, casus zindana düşer." % [int(C.sans(c, gorev, k) * 100), 6 if gorev == "rapor" else 12])
		var l: Array = C.hedefler(gorev, k)
		if l.is_empty():
			_bos_satir(ic, "Bu krallıkta uygun hedef yok.")
		for h in l:
			var s := _kart_kutusu(ic)
			var engel: String = C.yolla_engeli(c, gorev, k, h[1])
			_isletme_yazisi(s, h[2] + ("\n" + engel if engel != "" else ""))
			_dugme(s, "Yolla", func():
				var m: String = C.yolla(no, gorev, k, h[1])
				if m == "": _casus_penceresi()
				else: _casus_gorevi(no, gorev, k)
				kisa_mesaj(m if m != "" else "%s karanlıkta kayboldu" % c["ad"], 3.0)).disabled = engel != ""
	_kaydirilir(ic)
	_dugme(p[3], "Geri", func():
		if k >= 0: _casus_gorevi(no, gorev)
		elif gorev != "": _casus_gorevi(no)
		else: _casus_penceresi())

## 0.67: elçinin getirdiği teklif
func _teklif_penceresi() -> void:
	var K := Kampanya
	var D := K.Diplomasi
	var t: Dictionary = K.diplomasi.get("teklif", {})
	if t.is_empty():
		Klan.ac(self, "krallik")
		return
	var yanit := func(kabul: bool):
		var savas_once: bool = K.savasta(K.OYUNCU_K, t["k"])
		var h: String = D.teklif_yanitla(kabul)
		Klan.ac(self, "krallik")
		if h == "" and not kabul and not savas_once and K.savasta(K.OYUNCU_K, t["k"]):
			h = "Elçi eldivenini yere attı. Artık savaştasınız!"
		kisa_mesaj(h if h != "" else ("Mühür basıldı" if kabul else "Elçi eli boş döndü"), 3.0)
	var ek := "\n\nReddedersen ya da %d gün içinde yanıtlamazsan savaş açabilirler." % maxi(0, D.TEKLIF_SURE - (K.gun() - int(t["gun"]))) if t["tur"] == "tehdit" else ""
	_pencere_ac(K.kr(t["k"])["ad"], D.teklif_metni(t) + ek, [["Kabul et", yanit.bind(true)], ["Reddet", yanit.bind(false)], ["Sonra", func(): Klan.ac(self, "krallik")]], 13.0)

## Haraç isteme ve savaş nedeni
func _diplomasi_penceresi(k: int, lord := {}) -> void:
	var K := Kampanya
	var D := K.Diplomasi
	var p := _kayan_pencere("Diplomasi · " + K.kr(k)["ad"], 15.0, 0)
	var ic: VBoxContainer = p[1]
	var tazele := func(h: String, basari: String):
		_diplomasi_penceresi(k, lord)
		kisa_mesaj(h if h != "" else basari, 3.0)
	for h in K.diplomasi.get("harac", []):
		if h["k"] == k:
			_bos_satir(ic, ("Sana haftada %d altın haraç ödüyorlar, %d hafta kaldı." if h["tutar"] > 0 else "Onlara haftada %d altın ödüyorsun, %d hafta kaldı. Ödeyemezsen bütün anlaşmalar bozulur.") % [absi(h["tutar"]), h["hafta"]])
	var s := _kart_kutusu(ic)
	var he: String = D.harac_istenebilir(k)
	_isletme_yazisi(s, "Haraç iste\n%s" % (he if he != "" else "Haftada %d altın, %d hafta. Kabul olasılığı %%%d. Her durumda ilişki 15, güven 5 azalır; ret savaşa dönebilir." % [D.harac_tutari(k), D.HARAC_HAFTA, int(D.harac_sansi(k) * 100)]))
	_dugme(s, "Haraç iste", func(): tazele.call(D.harac_iste(k), "Haraç vermeyi kabul ettiler")).disabled = he != ""
	s = _kart_kutusu(ic)
	var n: Array = D.nedenler(k)
	_isletme_yazisi(s, "Savaş nedeni\n%s" % ("; ".join(n.map(func(x): return D.NEDENLER[x])) + ". Halk bu savaşı haklı bulur." if not n.is_empty() else "Haklı bir nedenin yok. Nedensiz savaş 8 halk desteği ve 8 meşruiyet götürür.\nUydurma senet on gün sürer; yüzde otuz olasılıkla anlaşılır: güven 12, ilişki 10 azalır."))
	if n.is_empty() and not K.oyuncuya_dusman(k):
		var bekle: bool = K.diplomasi.get("uydurma", {}).has(k)
		_dugme(s, "Kâtipler çalışıyor · %d gün" % maxi(1, int(K.diplomasi["uydurma"][k]) - K.gun()) if bekle else "Eski senet uydur · %d" % D.UYDURMA_BEDEL, func(): tazele.call(D.uydur(k), "Kâtipler mahzene indi, %d gün sonra hazır" % D.UYDURMA_GUN)).disabled = bekle or K.altin < D.UYDURMA_BEDEL
	_bos_satir(ic, "Tutulan her söz güveni artırır. Bozulan söz bütün saraylarda duyulur. Nedenler altmış gün geçerlidir.")
	_kaydirilir(ic)
	_dugme(p[3], "Geri", func(): _krallik_gorusme(k, lord))

const MASA_ALTIN := [0, 100, 250, 500, 1000, 2000, 4000, 6000]
const MASA_HAFTA := [0, 30, 60, 100]

## İki tarafın koyduklarını tartan pazarlık masası
func _masa_penceresi(k: int, m: Dictionary, lord := {}, kaydirma := 0) -> void:
	var K := Kampanya
	var D := K.Diplomasi
	var p := _kayan_pencere("Pazarlık · " + K.kr(k)["ad"], 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var yenile := func(): _masa_penceresi(k, m, lord, sc.scroll_vertical)
	var ver: Dictionary = m["ver"]
	var al: Dictionary = m["al"]
	var adim := func(kutu: Dictionary, ad: String, liste: Array, yon: int):
		kutu[ad] = liste[clampi(liste.find(kutu[ad]) + yon, 0, liste.size() - 1)]
		yenile.call()
	var satir := func(metin: String, kutu: Dictionary, ad: String, liste: Array):
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, metin)
		_dugme(s, "Azalt", func(): adim.call(kutu, ad, liste, -1)).disabled = kutu[ad] == liste[0]
		_dugme(s, "Artır", func(): adim.call(kutu, ad, liste, 1)).disabled = kutu[ad] == liste[-1]
	var sec := func(metin: String, liste: Array, ad: String):
		var s := _kart_kutusu(ic)
		var koyulu: bool = liste.has(ad)
		_isletme_yazisi(s, metin)
		_dugme(s, "Masadan al" if koyulu else "Masaya koy", func():
			if koyulu: liste.erase(ad)
			else: liste.append(ad)
			yenile.call())
	ic.add_child(Tema.baslik("Senin verdiklerin", u, 0.36))
	satir.call("Peşin altın: %d (kesende %d)" % [ver["altin"], K.altin], ver, "altin", MASA_ALTIN)
	satir.call("Haftalık haraç: %d altın, %d hafta" % [ver["hafta"], D.HARAC_HAFTA], ver, "hafta", MASA_HAFTA)
	for o in D.esirleri(k):
		sec.call("Esir %s serbest" % o["ad"], ver["esir"], o["ad"])
	for y in K.Soylular.verilebilir().slice(0, 6):
		sec.call("%s (%s)" % [y["ad"], {"sehir": "şehir", "kale": "kale", "koy": "köy"}[y["tur"]]], ver["yer"], y["ad"])
	ic.add_child(Tema.baslik("Onlardan istediklerin", u, 0.36))
	for x in [["baris", "Barış"], ["pakt", "Saldırmazlık, %d gün" % D.PAKT_GUN], ["ittifak", "Savunma ittifakı, %d gün" % K.ITTIFAK_GUN]]:
		var h: String = D.al_engeli(k, x[0])
		if h == "Önce barış." and x[0] == "pakt" and al["baris"]:
			h = ""
		if x[0] == "baris" and h != "":
			continue
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, x[1] + ("\n" + h if h != "" else ""))
		_dugme(s, "Masadan al" if al[x[0]] else "Masaya koy", func():
			al[x[0]] = not al[x[0]]
			if x[0] == "baris" and not al["baris"]: al["pakt"] = false
			yenile.call()).disabled = h != "" and not al[x[0]]
	for h in K.KRALLIKLAR.size():
		if D.al_engeli(k, "savas", h) == "":
			var s := _kart_kutusu(ic)
			_isletme_yazisi(s, "%s krallığına karşı savaşa girsinler" % K.kr(h)["ad"])
			_dugme(s, "Masadan al" if al["savas"] == h else "Masaya koy", func():
				al["savas"] = -1 if al["savas"] == h else h
				yenile.call())
	satir.call("Altın: %d" % al["altin"], al, "altin", MASA_ALTIN)
	for y in D.satilik(k):
		sec.call("%s (%s)" % [y["ad"], {"kale": "kale", "koy": "köy"}[y["tur"]]], al["yer"], y["ad"])
	_kaydirilir(ic)
	var e: String = D.masa_engeli(k, m)
	var oran: float = D.masa_orani(k, m)
	var l := Label.new()
	l.text = e if e != "" else ("Kabul ederler" if oran >= 1.0 else "Teklifin yetersiz: istedikleri değerin yüzde %d kadarı" % clampi(int(oran * 100), 0, 99))
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
	l.add_theme_color_override("font_color", Tema.SOLUK if e != "" else (Tema.YESIL if oran >= 1.0 else Tema.KIRMIZI))
	p[3].add_child(l)
	_dugme(p[3], "Mühür bas", func():
		var h: String = D.masa_kabul(k, m)
		if h != "":
			yenile.call()
			kisa_mesaj(h, 3.0)
			return
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek._yerlesimleri_yenile()
		_krallik_gorusme(k, lord)
		kisa_mesaj("Anlaşma mühürlendi", 3.0)).disabled = e != "" or oran < 1.0
	_dugme(p[3], "Geri", func(): _krallik_gorusme(k, lord))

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
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.32))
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
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.31))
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

const SILAH_ADI := {"kilic": "Kılıç ve kalkan", "balta": "Balta ve kalkan", "mizrak": "Mızrak ve kalkan", "iki_elli": "İki elli kılıç", "topuz": "Topuz ve kalkan"}

## Kendi karakterin: dönen 3D model, durum değerleri ve silah seçimi.
func karakter_penceresi() -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var v := _pencere_ac(K.oyuncu_adi, "", [], 15.0, true, "karakter")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.4))
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	_model_kutusu(h, Vector2(u * 4.2, u * 5.6))
	# Sağ: değerler
	var sag := VBoxContainer.new()
	sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.add_theme_constant_override("separation", int(u * 0.1))
	# Sağ sütun küçük ekranda kayar, alttaki düğmeler hep görünür
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(sc)
	sc.add_child(sag)
	var ad := Label.new()
	ad.text = _statu_metni()
	ad.add_theme_font_size_override("font_size", Tema.boy(u * 0.42))
	ad.modulate = Color(1, 0.85, 0.55)
	sag.add_child(ad)
	var topraklar := 0
	for y in K.yerlesimler:
		if y.get("sahip", "") == "Sen":
			topraklar += 1
	var net: int = K.Maliye.gunluk_net()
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
	sv.text = "Seviye %d  ·  Tecrübe %d / %d%s" % [K.seviye, int(K.tecrube), int(K.seviye_esigi()), ("  ·  Gelişimde seçim bekliyor!") if K.ozellik_puan + K.odak_puan + K.bekleyen_perk() > 0 else ""]
	sv.modulate = Color(0.7, 1.0, 0.7) if K.ozellik_puan + K.odak_puan + K.bekleyen_perk() > 0 else Color(0.85, 0.8, 0.7)
	sag.add_child(sv)
	var ek := Label.new()
	var kus := []
	for yv in ["silah1", "govde", "bas", "at"]:
		if K.kusanilan.has(yv):
			kus.append(Esyalar.ad(K.kusanilan[yv]))
	ek.text = "Ekipman: " + (" · ".join(kus) if not kus.is_empty() else "yok") + "  (Envanter sekmesinden değiştir)"
	ek.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ek.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
	sag.add_child(ek)
	if K.gecmis != "":
		var gl := Label.new()
		var kk: Array = K.Gecmis.KULTUR[clampi(K.oyuncu_koken, 0, 7)]
		gl.text = "%s: %s. %s: %s." % [K.Gecmis.bilgi()["ad"], K.Gecmis.bilgi()["iz"], kk[0], kk[1]]
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gl.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
		sag.add_child(gl)
	var sl := Label.new()
	sl.text = "Silahın: %s" % SILAH_ADI[Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()]]
	sl.modulate = Color(1, 0.85, 0.55)
	sag.add_child(sl)
	var sb := HFlowContainer.new()
	sb.add_theme_constant_override("h_separation", int(u * 0.15))
	sb.add_theme_constant_override("v_separation", int(u * 0.1))
	sag.add_child(sb)
	_dugme(sb, "Kimlik", func(): _kimlik())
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
	not_.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	not_.modulate = Color(0.85, 0.8, 0.7)
	sag.add_child(not_)
	_kaydirilir(sag)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Gelişim", _yetenek_penceresi)
	_dugme(alt, "Kapat", _pencere_kapat)

## Dönen 3D karakter modeli (karakter ve envanter ekranları)
func _model_kutusu(ebeveyn: Control, boyut: Vector2) -> void:
	var K = Kampanya
	var o: Dictionary = K.oyuncu()
	var kap := SubViewportContainer.new()
	kap.custom_minimum_size = boyut
	kap.stretch = true
	ebeveyn.add_child(kap)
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
	var sinif: String = Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()]
	var g := AskerGorsel.new()
	doner.add_child(g)
	g.kur(K.oyuncu_model, K.renk(o), 0.15, false, sinif)
	var gel: Dictionary = K.oyuncu_gelisimi()
	g.ekipman_gorunumu(int(gel["zirh"]), int(gel["migfer"]))
	g.beden_uygula(K.oyuncu_gorunus)
	g.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	g._seyrek = false
	doner.rotation.y = 0.5
	var tw := doner.create_tween().set_loops()
	tw.tween_property(doner, "rotation:y", 0.5 + TAU, 14.0).from(0.5)

const YETENEK_SIMGE := {"tek_el": "kilic", "iki_el": "ikiel", "mizrak": "mizrak", "okculuk": "yay", "binicilik": "atli",
	"liderlik": "moral", "ticaret": "altin", "taktik": "taktik", "hekimlik": "hekim",
	"savunma": "kalkan", "atletizm": "e_cizme", "levazim": "yiyecek", "gizlilik": "e_pelerin", "izcilik": "harita",
	"kusatma": "kale", "soz": "el", "idare": "krallik", "zanaat": "demirci"}

func _yetenek_penceresi() -> void:
	Gelisim.ac(self)

func _eski_yetenek_penceresi() -> void:
	var K = Kampanya
	var bilgi := "Seviye %d · Tecrübe %d / %d · Kullandıkça gelişir; seviye başına 2 puan (+5)" % [K.seviye, int(K.tecrube), int(K.seviye_esigi())]
	if K.bos_puan > 0:
		bilgi += "\nDağıtılacak puan: %d" % K.bos_puan
	var v := _pencere_ac("Yetenekler", bilgi, [], 14.0, true, "yetenek")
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
		d.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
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
	var v := _pencere_ac("%s — Silahçı" % y["ad"], "Altın: %d · Eski ekipmanın %%30'u fiyattan düşülür." % K.altin, [], 15.0, true)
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
		sl.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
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
			b.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
			b.disabled = K.altin < K.ekipman_fiyati(yuva, k)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_dugme(alt, "Karakter", karakter_penceresi)
	_dugme(alt, "Geri", func(): yerlesim_ac(y))

## Harita ve şehir sahnesinden ortak: turnuva savaşına geç.
func _turnuva_katil(y: Dictionary, bahis: int, cesit := "meydan", buyuk := false) -> String:
	var K = Kampanya
	var hata: String = K.turnuva_basla(y, bahis, cesit, buyuk)
	if hata != "":
		return hata
	K.bekleyen_savas = {"turnuva": true, "kurulum": K.turnuva_kurulumu()}
	K.kaydet()
	get_tree().change_scene_to_file("res://sahneler/ana.tscn")
	return ""

const TURNUVA_ANLATI := {
	"meydan": "On altı savaşçı, dört tur. Takım dövüşüyle başlar, bire bir finalle biter. Finale kadar son iki takım tur atlar; yere düşsen bile takımın seni taşıyabilir. Herkese aynı silah verilir.",
	"duello": "Sekiz savaşçı, bire bir üç tur. Her turda iki tarafa da aynı silah verilir. Yere düşen elenir.",
	"atli": "Sekiz atlı, geniş arenada bire bir üç tur. Mızrakla ve atla başlarsın. Dörtnala vuran daha ağır vurur, attan düşen yaya sürdürür.",
	"okculuk": "Üç hedef, on ok, seksen saniye. Ortadaki halka 10, kırmızı 7, dış halka 4 puan; ikinci hedef bir buçuk, uzakta sallanan hedef iki kat sayılır. İlk üç ödül alır.",
}

func _turnuva_penceresi(y: Dictionary) -> void:
	var K := Kampanya
	var T := K.Turnuva
	var p := _kayan_pencere("%s arenası" % y["ad"], 15.0, 0)
	var ic: VBoxContainer = p[1]
	_bos_satir(ic, "Altının: %d · Giriş ücreti: %d · Sıralamada yerin: %d" % [K.altin, K.TURNUVA_UCRETI, T.yerin()])
	var secenekler := []
	if T.davetli(y):
		secenekler.append([["duello", "atli", "okculuk"][int(T.durum()["davet"]["bitis"]) % 3], true])
	if int(K.turnuvalar.get(y["ad"], 0)) >= K.gun():
		secenekler.append([T.cesit(y), false])
	for x in secenekler:
		var c: String = x[0]
		var buyuk: bool = x[1]
		ic.add_child(Tema.baslik(("Büyük şampiyona · " if buyuk else "") + T.CESITLER[c][0], u, 0.38))
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s\nBirincilik: %d altın, +%d ün ve bir teçhizat armağanı. Seyirciyi coşturursan ödülün büyür.%s" % [TURNUVA_ANLATI[c], K.turnuva_odulu(c, buyuk), 40 if buyuk else 15, " Yılın en iyi sekiz savaşçısı burada." if buyuk else ""])
		var s2 := _kart_kutusu(ic)
		_isletme_yazisi(s2, "Kendi zaferine bahis koyabilirsin. Birinci olursan bahsin dört katını alırsın.")
		for bahis: int in [0, 100, 300]:
			_dugme(s2, "Katıl" if bahis == 0 else "%d bahisle" % bahis, func():
				var hata: String = _turnuva_katil(y, bahis, c, buyuk)
				if hata != "":
					kisa_mesaj(hata)).disabled = K.altin < K.TURNUVA_UCRETI + bahis
	_kaydirilir(ic)
	_dugme(p[3], "Sıralama", func(): _siralama_penceresi(func(): _turnuva_penceresi(y)))
	_dugme(p[3], "Geri", func(): yerlesim_ac(y))

## 0.74: sezonun arena sıralaması ve geçmiş şampiyonlar
func _siralama_penceresi(geri: Callable) -> void:
	var K := Kampanya
	var T := K.Turnuva
	var d: Dictionary = T.durum()
	var p := _kayan_pencere("Arena sıralaması", 13.0, 0)
	var ic: VBoxContainer = p[1]
	var davet: String = T.davet_ozeti()
	_bos_satir(ic, davet if davet != "" else "Sezon %d gün sonra biter. İlk sekize giren büyük şampiyonaya çağrılır. Birinci %d, finalist %d, yarı finalistler %d puan alır." % [maxi(0, int(d["bitis"]) - K.gun()), T.PUAN[0], T.PUAN[1], T.PUAN[2]])
	var l: Array = T.siralama()
	for i in l.size():
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%d. %s" % [i + 1, "%s (sen)" % K.oyuncu_adi if l[i][0] == "Sen" else l[i][0]])
		var pl := Label.new()
		pl.text = "%d puan" % l[i][1]
		pl.modulate = Tema.ALTIN_ACIK if l[i][0] == "Sen" else (Color.WHITE if i < 8 else Color(1, 1, 1, 0.55))
		s.add_child(pl)
	if not d["unvan"].is_empty():
		ic.add_child(Tema.baslik("Şampiyonlar", u, 0.36))
		for i in range(d["unvan"].size() - 1, -1, -1):
			_bos_satir(ic, "%d. gün · %s" % [d["unvan"][i][1], K.oyuncu_adi if d["unvan"][i][0] == "Sen" else d["unvan"][i][0]])
	_kaydirilir(ic)
	_dugme(p[3], "Geri", geri)

# ---------------------------------------------------------------- ipuçları, bilgi kartı, günlük

## Alt çubuktaki bir değere dokununca nedenleriyle döküm
func ipucu_goster(ad: String, kutu: Control) -> void:
	var K = Kampanya
	if _ipucu != null:
		_ipucu.queue_free()
	var satirlar := []  # [metin, değer, renk]
	var baslik := ""
	match ad:
		"altin":
			baslik = "Altın: %d" % K.altin
			var toprak := 0
			var harac := 0
			for y in K.yerlesimler:
				if y["sahip"] == "Sen":
					toprak += K.vergi_geliri(y)
				elif K.himayede(y):
					harac += K.himaye_geliri(y)
			if toprak > 0: satirlar.append(["Topraklarının vergisi", "+%d" % toprak, Tema.YESIL])
			if harac > 0: satirlar.append(["Himaye haracı", "+%d" % harac, Tema.YESIL])
			if K.hizmet_ucreti() > 0: satirlar.append(["Paralı asker ücreti" if K.statu == "parali" else "Kralın ödeneği", "+%d" % K.hizmet_ucreti(), Tema.YESIL])
			if K.Ticaret.gunluk_gelir() > 0: satirlar.append(["Ticaret imtiyazları", "+%d" % K.Ticaret.gunluk_gelir(), Tema.YESIL])
			var idare: int = K.idare_payi(toprak + harac + K.Soylular.krallik_vergisi())
			if idare > 0: satirlar.append(["İdare becerin", "+%d" % idare, Tema.YESIL])
			var hz: float = K.Yoldas.etki("hazinedar")
			if hz > 0.0: satirlar.append(["Hazinedar", "+%d" % roundi(K.gunluk_gelir() * hz / (100.0 + hz)), Tema.YESIL])
			var fark: int = K.gunluk_gelir() - toprak - harac - idare - K.hizmet_ucreti() - K.Ticaret.gunluk_gelir() - (roundi(K.gunluk_gelir() * hz / (100.0 + hz)) if hz > 0.0 else 0)
			if absi(fark) > 1: satirlar.append(["Yönetim, yasa ve isyan", "%+d" % fark, Tema.YESIL if fark > 0 else Tema.KIRMIZI])
			satirlar.append(["Asker maaşları", "-%d" % K.gunluk_maas(), Tema.KIRMIZI])
			if K.atolye_sayisi() > 0: satirlar.append(["İşletmeler (%d)" % K.atolye_sayisi(), "günlük değişir", Tema.SOLUK])
			satirlar.append(["Günlük toplam", "%+d" % K.Maliye.gunluk_net(), Tema.ALTIN_ACIK])
		"asker":
			var b: Dictionary = K.oyuncu()["birlik"]
			baslik = "Ordu: %d / %d" % [Kampanya.toplam(b), K.ordu_siniri()]
			for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
				if int(b[t]) > 0: satirlar.append([K.TUR_ADI[t], str(b[t]), Tema.YAZI])
			satirlar.append(["Sınır: taban + liderlik/4 + ün", "", Tema.SOLUK])
		"yiyecek":
			baslik = "Yiyecek: %d gün" % K.yiyecek_gunu()
			satirlar.append(["Stok", "%.1f" % K.yiyecek, Tema.YAZI])
			satirlar.append(["Günlük tüketim", "-%.1f" % K.gunluk_yemek(), Tema.KIRMIZI])
			satirlar.append(["Yükteki yiyecekle", "%d gün" % K.Ikmal.toplam_gun(K.oyuncu()), Tema.YAZI])
			satirlar.append(["Biterse moral günde", "-15", Tema.KIRMIZI])
		"moral":
			baslik = "Moral: %d" % int(K.moral)
			var sm: float = K.Ikmal.sofra_morali(K.oyuncu())
			if sm > 0.0:
				satirlar.append(["Çeşitli sofra", "+%d/gün" % int(sm), Tema.YESIL])
			if K.Ikmal.yorgunluk_etkisi() > 0.0:
				satirlar.append(["Yorgunluk (%s)" % K.Ikmal.yorgunluk_adi().to_lower(), "-%.0f/gün" % (4.0 * K.Ikmal.yorgunluk_etkisi()), Tema.KIRMIZI])
			if K.Ikmal.maas_morali() != 0.0:
				satirlar.append(["Maaş düzeyi", "%+.0f/gün" % K.Ikmal.maas_morali(), Tema.YAZI])
			satirlar.append(["Doyurulmuş ordu", "+1/gün" if K.Ikmal.toplam_gun(K.oyuncu()) >= 1 else "-15/gün", Tema.YESIL if K.Ikmal.toplam_gun(K.oyuncu()) >= 1 else Tema.KIRMIZI])
			satirlar.append(["Maaş ödenmezse", "-20", Tema.KIRMIZI])
			satirlar.append(["Kazanılan savaş", "+8", Tema.YESIL])
			satirlar.append(["Moral her gün 70'e doğru yaklaşır", "", Tema.SOLUK])
			if K.moral < 20: satirlar.append(["20'nin altında askerler kaçar!", "", Tema.KIRMIZI])
		"can":
			baslik = "Can: %%%d" % int(K.can_yuzde)
			satirlar.append(["Günlük iyileşme", "+15", Tema.YESIL])
			satirlar.append(["Dost yerleşimde", "+30", Tema.YESIL])
			satirlar.append(["Hekimlik", "+%.1f" % (K.yetenek_al("hekimlik") * 0.1), Tema.YESIL])
		"un":
			baslik = "Ün: %d" % K.un
			satirlar.append(["Savaş kazandıkça ve turnuvada artar", "", Tema.SOLUK])
			satirlar.append(["Krallık kurmak için", str(K.KRALLIK_UN), Tema.YAZI])
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.panel(u * 0.8, false, 0.97))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	_ipucu = p
	_ipucu_sure = 5.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(u * 0.04))
	p.add_child(v)
	v.add_child(Tema.baslik(baslik, u, 0.32))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", int(u * 0.4))
	v.add_child(g)
	for sa in satirlar:
		var l := Label.new()
		l.text = sa[0]
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
		g.add_child(l)
		var d := Label.new()
		d.text = sa[1]
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
		d.add_theme_color_override("font_color", sa[2])
		g.add_child(d)
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	var ek := get_viewport().get_visible_rect().size
	var x := clampf(kutu.global_position.x + kutu.size.x * 0.5 - p.size.x * 0.5, u * 0.1, ek.x - p.size.x - u * 0.1)
	p.position = Vector2(x, _durum_panel.global_position.y - p.size.y - u * 0.1)

func kart_acik() -> bool:
	return _kart != null

func kart_kapat() -> void:
	if _kart != null:
		_kart.queue_free()
		_kart = null

## Basılı tutunca açılan bilgi kartı (yerleşim ya da ordu)
func bilgi_karti(nesne: Dictionary, yerlesim: bool, ekran: Vector2) -> void:
	kart_kapat()
	var K = Kampanya
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.panel(u * 0.85, true, 0.96))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	_kart = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(u * 0.05))
	v.custom_minimum_size.x = u * 5.2
	p.add_child(v)
	var kd: Dictionary = K.kr(nesne["krallik"]) if nesne.get("krallik", -1) >= 0 else {}
	var satir := func(simge: String, ad: String, deger: String, renk := Tema.YAZI):
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", int(u * 0.1))
		if simge != "":
			h.add_child(Ikon.kutu(simge, u * 0.34))
		var l := Label.new()
		l.text = ad
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
		l.add_theme_color_override("font_color", Tema.SOLUK)
		h.add_child(l)
		var d := Label.new()
		d.text = deger
		d.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
		d.add_theme_color_override("font_color", renk)
		h.add_child(d)
		v.add_child(h)
	if yerlesim:
		var y := nesne
		v.add_child(Tema.baslik(y["ad"], u, 0.4))
		var tur: String = {"sehir": "Şehir", "kale": "Kale", "koy": "Köy"}[y["tur"]]
		var alt := Label.new()
		var bag: bool = K.yer_krallik(y) < 0
		alt.text = "%s · %s" % [tur, "Bağımsız" if bag else kd.get("ad", "")]
		alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		alt.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
		alt.add_theme_color_override("font_color", Tema.YAZI if bag else kd.get("renk", Tema.YAZI).lightened(0.35))
		v.add_child(alt)
		v.add_child(Tema.ayrac(u))
		satir.call("karakter", "Sahibi", y["sahip"])
		satir.call("altin", "Refah", "%d · %s" % [int(K.refah(y)), K.refah_adi(y)])
		satir.call("asker", "Milis", str(K.milis(y)))
		if y["tur"] != "koy":
			satir.call("kalkan", "Garnizon", "%d asker" % Kampanya.toplam(K.garnizon(y)))
		if not K.oyuncuya_dusman(K.yer_krallik(y)) and y.has("gonullu"):
			satir.call("moral", "Gönüllüler", str(Kampanya.toplam(y["gonullu"])))
		satir.call("krallik", "Durum", "Tarafsız" if bag else ("Savaşta" if K.krallik_savasta(y["krallik"]) else "Barışta"),
			Tema.KIRMIZI if not bag and K.krallik_savasta(y["krallik"]) else Tema.YESIL)
		if K.oyuncuya_dusman(K.yer_krallik(y)):
			satir.call("", "Sana karşı", "Düşman", Tema.KIRMIZI)
		if K.turnuva_var_mi(y):
			satir.call("kupa", "Turnuva", "%d. güne kadar" % K.Turnuva.bitis(y), Tema.ALTIN_ACIK)
	else:
		var d := nesne
		var oy: bool = d["tur"] == "oyuncu"
		v.add_child(Tema.baslik("Senin ordun" if oy else String(d["ad"]), u, 0.38))
		var kim: String = {"haydut": "Haydutlar", "kervan": "Kervan", "lord": "Lord ordusu", "oyuncu": _statu_metni()}.get(d["tur"], d["tur"])
		var alt := Label.new()
		alt.text = kim + (" · " + kd["ad"] if not kd.is_empty() and d["tur"] != "haydut" else "")
		alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		alt.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
		alt.add_theme_color_override("font_color", Tema.SOLUK)
		v.add_child(alt)
		v.add_child(Tema.ayrac(u))
		var b: Dictionary = d["birlik"]
		satir.call("asker", "Toplam", "%d asker" % Kampanya.toplam(b))
		var simge := {"piyade": "kilic", "okcu": "yay", "suvari": "atli", "atli_okcu": "at"}
		for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
			if int(b[t]) > 0:
				satir.call(simge[t], "   " + K.TUR_ADI[t], str(b[t]))
		if not oy:
			var gm := _guc_metni(K.oyuncu(), d)
			satir.call("taktik", "Güç", gm.trim_prefix("Onlar ").trim_suffix("."), Tema.KIRMIZI if "güçlü" in gm else Tema.YESIL)
			var ne: String = {"gez": "Dolaşıyor", "bekle": "Bekliyor", "kovala": "Birini kovalıyor", "kac": "Kaçıyor", "kusat": "Kuşatıyor", "yardim": "Yardıma gidiyor", "kurtar": "Yardıma gidiyor"}.get(d.get("durum", ""), "—")
			satir.call("hedef", "Ne yapıyor", ne)
			if d["tur"] == "lord" and d["krallik"] < K.iliski.size():
				var il: int = int(K.iliski[d["krallik"]])
				satir.call("el", "Krallıkla ilişkin", "%+d" % il, Tema.YESIL if il >= 0 else Tema.KIRMIZI)
			var dus: bool = K.dusman_mi(K.oyuncu(), d)
			satir.call("", "Sana karşı", "Düşman" if dus else "Dost", Tema.KIRMIZI if dus else Tema.YESIL)
		else:
			satir.call("moral", "Moral", str(int(K.moral)))
			satir.call("yiyecek", "Yiyecek", "%d gün" % K.yiyecek_gunu())
	var ip := Label.new()
	ip.text = "Kapatmak için dokun"
	ip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	ip.add_theme_color_override("font_color", Color(Tema.SOLUK, 0.7))
	v.add_child(ip)
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	var ek := get_viewport().get_visible_rect().size
	var x := ekran.x + u * 0.6 if ekran.x < ek.x * 0.55 else ekran.x - p.size.x - u * 0.6
	var kenar := GuvenliAlan.pay(ek)
	p.position = Vector2(clampf(x, kenar.x + u * 0.1, ek.x - kenar.x - p.size.x - u * 0.1), clampf(ekran.y - p.size.y * 0.5, kenar.y + u * 0.1, ek.y - kenar.z - p.size.y - u * 1.4))

## Olay günlüğü ve görevler
func gunluk_penceresi(sekme := "olay") -> void:
	var K = Kampanya
	var v := _pencere_ac("Günlük", "", [], 16.0, true)
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", int(u * 0.1))
	v.add_child(sh)
	for t in [["olay", "Olaylar"], ["gorev", "Görevler"], ["hikaye", "Hikâye"]]:
		var tb := Button.new()
		tb.text = t[1]
		tb.toggle_mode = true
		tb.button_pressed = t[0] == sekme
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(u * 2.8, u * 0.62)
		if t[0] != sekme:
			tb.pressed.connect(func(): gunluk_penceresi(t[0]))
		sh.add_child(tb)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var liste := VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_theme_constant_override("separation", int(u * 0.06))
	sc.add_child(liste)
	if sekme == "hikaye":
		load("res://kod/kampanya/hikaye_arayuz.gd").sayfa(self, liste)
		return
	if sekme == "gorev":
		if K.gorevler.is_empty():
			var l := Label.new()
			l.text = "Henüz görevin yok."
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_color", Tema.SOLUK)
			liste.add_child(l)
		for g: Dictionary in K.gorevler:
			var bas := Label.new()
			var durum: String = {"aktif": "Sürüyor", "tamam": "Tamamlandı", "basarisiz": "Başarısız"}[g["durum"]]
			bas.text = "%s — %s" % [g["ad"], durum]
			bas.add_theme_font_override("font", Tema.baslik_fontu())
			bas.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
			bas.add_theme_color_override("font_color", Tema.ALTIN_ACIK if g["durum"] == "aktif" else Tema.SOLUK)
			liste.add_child(bas)
			var t := Label.new()
			var ipucu: String = K.gorev_ipucu(g) if g["durum"] == "aktif" else String(g.get("sonuc", ""))
			t.text = g["metin"] + ("\n" + ipucu if ipucu != "" else "")
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
			liste.add_child(t)
		if K.oyuncu_hikaye != "":
			var hb := Label.new()
			hb.text = "Hayat hikâyen"
			hb.add_theme_font_override("font", Tema.baslik_fontu())
			hb.add_theme_font_size_override("font_size", Tema.boy(u * 0.3))
			hb.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
			liste.add_child(hb)
			var ht := Label.new()
			ht.text = K.oyuncu_hikaye
			ht.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ht.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
			ht.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
			liste.add_child(ht)
		return
	if K.gunluk.is_empty():
		var l := Label.new()
		l.text = "Henüz kayda değer bir olay yok."
		l.add_theme_color_override("font_color", Tema.SOLUK)
		liste.add_child(l)
	var T: GDScript = K.Tarihce
	var sz := HFlowContainer.new()
	sz.add_theme_constant_override("h_separation", int(u * 0.08))
	liste.add_child(sz)
	for t in T.TURLER:
		var tb := Button.new()
		tb.text = t[1]
		tb.toggle_mode = true
		tb.button_pressed = t[0] == _haber_turu
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(0, u * 0.55)
		tb.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
		tb.pressed.connect(func():
			_haber_turu = t[0]
			gunluk_penceresi())
		sz.add_child(tb)
	var secilen: Array = K.gunluk.filter(func(m): return _haber_turu == "" or T.sinif(m)[0] == _haber_turu)
	if secilen.is_empty() and not K.gunluk.is_empty():
		_bos_satir(liste, "Bu türden haber yok.")
	var adlar: Array = T.adlar()
	for metin: String in T.topla(secilen).slice(0, 60):
		_haber_satiri(liste, metin, _olay_simgesi(metin), adlar)
	var tum := _dugme(liste, "Dünyanın tarihçesi", func(): Ansiklopedi.git(self, "tarih", null))
	tum.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_kaydirilir(liste)

var _haber_turu := ""

## Haber metni ve içinde geçen adların bağlantıları: ad ansiklopediyi, "Harita" yerini açar.
func _haber_satiri(liste: Control, metin: String, simge: String, adlar: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.14))
	liste.add_child(h)
	h.add_child(Ikon.kutu(simge, u * 0.42))
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	h.add_child(l)
	var yer := Vector2.INF
	for b in Kampanya.Tarihce.baglar(metin, adlar, 2):
		var d := Button.new()
		d.text = b[0]
		d.focus_mode = Control.FOCUS_NONE
		d.custom_minimum_size = Vector2(0, u * 0.55)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		d.add_theme_font_override("font", Tema.govde_fontu())
		d.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
		d.pressed.connect(func(): Ansiklopedi.git(self, b[2], b[3]))
		h.add_child(d)
		if yer == Vector2.INF:
			yer = Kampanya.Tarihce.konum(b[2], b[3])
	if yer != Vector2.INF:
		var hd := Button.new()
		hd.text = "Harita"
		hd.add_theme_font_override("font", Tema.govde_fontu())
		hd.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
		hd.focus_mode = Control.FOCUS_NONE
		hd.custom_minimum_size = Vector2(0, u * 0.55)
		hd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hd.pressed.connect(func(): haritada_goster(yer))
		h.add_child(hd)

func haritada_goster(konum: Vector2) -> void:
	_pencere_kapat()
	var hs := HaritaSahne.ornek
	if hs:
		hs.takip_et = false
		hs.odak = hs._v3(konum)

func _olay_simgesi(m: String) -> String:
	var k := m.to_lower()
	if "savaş ilan" in k or "savaşa" in k: return "kilic"
	if "barış" in k: return "el"
	if "kuşat" in k or "ele geçir" in k or "düştü" in k or "yağma" in k: return "kale"
	if "seviye" in k: return "kupa"
	if "turnuva" in k: return "kupa"
	if "kervan" in k: return "kervan"
	if "yiyecek" in k or "aç" in k: return "yiyecek"
	if "maaş" in k or "altın" in k: return "altin"
	if "esir" in k: return "kalkan"
	return "haber"


# ---------------------------------------------------------------- envanter

var _env_suzgec := "hepsi"

## Envanter: solda kuşanılan yuvalar ve karakter, sağda eşya listesi.
## y verilirse (şehir) ticaret modu: sağ sütunda dükkân ile envanterin arasında geçiş.
func envanter_penceresi(y: Dictionary = {}, kaynak := "") -> void:
	var K = Kampanya
	var ticaret := not y.is_empty()
	if kaynak == "":
		kaynak = "dukkan" if ticaret else "envanter"
	var v := _pencere_ac(("%s — Silahçı" % y["ad"]) if ticaret else "Envanter", "", [], 16.0, true, "" if ticaret else "envanter")
	var iki := HBoxContainer.new()
	iki.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iki.add_theme_constant_override("separation", int(u * 0.25))
	v.add_child(iki)
	# Sol: yuvalar + model
	var solp := PanelContainer.new()
	solp.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, false, 0.6))
	iki.add_child(solp)
	var solv := VBoxContainer.new()
	solp.add_child(solv)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", int(u * 0.12))
	solv.add_child(sh)
	var yv1 := VBoxContainer.new()
	yv1.add_theme_constant_override("separation", int(u * 0.06))
	sh.add_child(yv1)
	_model_kutusu(sh, Vector2(u * 3.2, u * 5.2))
	var yv2 := VBoxContainer.new()
	yv2.add_theme_constant_override("separation", int(u * 0.06))
	sh.add_child(yv2)
	for yv in ["bas", "govde", "eldiven", "bacak", "pelerin", "eyer"]:
		_yuva_dugmesi(yv1, yv, y, kaynak)
	for yv in ["silah1", "silah2", "silah3", "silah4", "at", "yadigar"]:
		_yuva_dugmesi(yv2, yv, y, kaynak)
	var gel: Dictionary = K.oyuncu_gelisimi()
	var ozet := Label.new()
	ozet.text = "Zırh %d  ·  Hasar ×%.2f  ·  Ok ×%.2f (%d)  ·  At ×%.2f  ·  Ağırlık %.1f" % [int(gel["can"]), gel["hasar"], gel["ok"], int(gel["ok_sayisi"]), gel["at"], K.esya_agirligi()]
	ozet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ozet.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
	ozet.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	solv.add_child(ozet)
	# Sağ: liste
	var sagp := PanelContainer.new()
	sagp.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, false, 0.6))
	sagp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iki.add_child(sagp)
	var sagv := VBoxContainer.new()
	sagv.add_theme_constant_override("separation", int(u * 0.06))
	sagp.add_child(sagv)
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", int(u * 0.08))
	sagv.add_child(ust)
	if ticaret:
		for kk in [["dukkan", "Dükkân"], ["envanter", "Envanterin"]]:
			var b := Button.new()
			b.text = kk[1]
			b.toggle_mode = true
			b.button_pressed = kk[0] == kaynak
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(u * 2.0, u * 0.58)
			b.pressed.connect(func(): envanter_penceresi(y, kk[0]))
			ust.add_child(b)
	else:
		ust.add_child(Tema.baslik("Eşyaların", u, 0.32))
	var bos := Control.new()
	bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(bos)
	if ticaret:  # süzgeçler ikinci satıra: tek satırda pencere taşıyor, Al düğmesi ekran dışında kalıyordu
		ust = HBoxContainer.new()
		ust.add_theme_constant_override("separation", int(u * 0.08))
		sagv.add_child(ust)
	for sz in [["hepsi", "Tümü"], ["silah", "Silah"], ["zirh", "Zırh"], ["at", "At"]]:
		var b := Button.new()
		b.text = sz[1]
		b.toggle_mode = true
		b.button_pressed = sz[0] == _env_suzgec
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(u * 1.15, u * 0.58)
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
		b.pressed.connect(func():
			_env_suzgec = sz[0]
			envanter_penceresi(y, kaynak))
		ust.add_child(b)
	var bilgi := Label.new()
	bilgi.text = "Altın: %d%s" % [K.altin, "   ·   Satış fiyatı alışın yaklaşık yarısıdır" if ticaret else "   ·   Ganimet ve turnuva ödülleri buraya gelir; satmak için bir şehrin silahçısına git"]
	bilgi.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
	bilgi.add_theme_color_override("font_color", Tema.SOLUK)
	bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sagv.add_child(bilgi)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sagv.add_child(sc)
	var liste := VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_theme_constant_override("separation", int(u * 0.05))
	sc.add_child(liste)
	var kaynak_st: Dictionary = K.dukkan(y) if (ticaret and kaynak == "dukkan") else K.envanter
	var idler := kaynak_st.keys().filter(func(id): return Esyalar.var_mi(id) and _suzgece_uyar(id))
	idler.sort_custom(func(a, b): return [Esyalar.tur(a), -Esyalar.kademe(a)] < [Esyalar.tur(b), -Esyalar.kademe(b)])
	for id: String in idler:
		_esya_satiri(liste, id, int(kaynak_st[id]), y, kaynak)
	if idler.is_empty():
		_bos_satir(liste, "Burada eşya yok." if kaynak == "dukkan" else "Envanterin boş. Savaş kazandıkça ganimet düşer; şehirlerin silahçısından eşya alabilirsin.")

func _suzgece_uyar(id: String) -> bool:
	var t := Esyalar.tur(id)
	match _env_suzgec:
		"silah": return t in Esyalar.SILAH_TURLERI
		"zirh": return t in ["bas", "govde", "eldiven", "bacak", "pelerin"]
		"at": return t in ["at", "eyer"]
	return true

func _yuva_dugmesi(ebeveyn: Control, yv: String, y: Dictionary, kaynak: String) -> void:
	var K = Kampanya
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(u * 2.5, u * 0.8)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", int(u * 0.5))
	b.add_theme_font_override("font", Tema.govde_fontu())
	b.add_theme_font_size_override("font_size", Tema.boy(u * 0.21))
	var id: String = K.kusanilan.get(yv, "")
	if Esyalar.var_mi(id):
		b.icon = Ikon.doku(Esyalar.simge(id))
		b.add_theme_color_override("icon_normal_color", Esyalar.renk(id))
		b.text = " " + Esyalar.ad(id)
		b.add_theme_color_override("font_color", Esyalar.renk(id))
		b.pressed.connect(func():
			K.esya_cikar(yv)
			envanter_penceresi(y, kaynak))
	else:
		b.icon = Ikon.doku(Esyalar.YUVA_SIMGE[yv])
		b.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.18))
		b.text = " " + Esyalar.YUVA_ADI[yv]
		b.add_theme_color_override("font_color", Color(Tema.SOLUK, 0.6))
	ebeveyn.add_child(b)

func _esya_satiri(ebeveyn: Control, id: String, adet: int, y: Dictionary, kaynak: String) -> void:
	var K = Kampanya
	var h := _kart_kutusu(ebeveyn)
	h.add_child(Ikon.kutu(Esyalar.simge(id), u * 0.52))
	(h.get_child(0) as TextureRect).modulate = Esyalar.renk(id)
	var orta := VBoxContainer.new()
	orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orta.add_theme_constant_override("separation", 0)
	h.add_child(orta)
	var ad := Label.new()
	ad.text = Esyalar.ad(id) + ("  ×%d" % adet if adet > 1 else "")
	ad.add_theme_font_override("font", Tema.kalin_font())
	ad.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	ad.add_theme_color_override("font_color", Esyalar.renk(id))
	orta.add_child(ad)
	var alt := Label.new()
	var karsi := ""
	var t := Esyalar.tur(id)
	for yv in K.kusanilan:
		var kid: String = K.kusanilan[yv]
		if Esyalar.var_mi(kid) and Esyalar.tur(kid) == t and not yv.begins_with("silah") or (yv.begins_with("silah") and Esyalar.var_mi(kid) and Esyalar.tur(kid) == t):
			var fark := Esyalar.deger(id) - Esyalar.deger(kid)
			if absf(fark) > 0.001:
				karsi = "  (%s%s)" % ["+" if fark > 0 else "", ("%d" % int(fark)) if absf(fark) >= 1.0 else ("%.2f" % fark)]
			break
	alt.text = "%s · %s%s · %.1f kg" % [Esyalar.TUR_ADI[t], Esyalar.aciklama(id), karsi, Esyalar.agirlik(id)]
	alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # özel eşyanın uzun tanımı pencereyi taşırmasın
	alt.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	alt.add_theme_color_override("font_color", Tema.SOLUK)
	orta.add_child(alt)
	var dugme := func(metin: String, f: Callable, acik := true) -> void:
		var b := Button.new()
		b.text = metin
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(u * 1.6, u * 0.56)
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.22))
		b.disabled = not acik
		b.pressed.connect(f)
		h.add_child(b)
	if kaynak == "dukkan" and not y.is_empty():
		var f: int = K.esya_alis_fiyati(id)
		dugme.call("Al %d" % f, func():
			var hata: String = K.esya_satin_al(y, id)
			if hata != "":
				kisa_mesaj(hata)
			envanter_penceresi(y, kaynak), K.altin >= f)
	else:
		dugme.call("Kuşan", func():
			var hata: String = K.esya_kusan(id)
			if hata != "":
				kisa_mesaj(hata)
			envanter_penceresi(y, kaynak))
		if not y.is_empty() and not Esyalar.yadigar_mi(id):
			dugme.call("Sat %d" % K.esya_satis_fiyati(id), func():
				K.esya_sat(y, id)
				envanter_penceresi(y, kaynak))

var _taht_secim := {}

## Tahtın kuruluşu: ad, başkent, yönetim biçimi
func _taht_kur(hata := "", kaydirma := 0) -> void:
	var K := Kampanya
	var T := K.Yonetim
	var adaylar: Array = T.baskent_adaylari()
	if not T.kral() or T.durum()["kuruldu"] or adaylar.is_empty():
		if adaylar.is_empty():
			kisa_mesaj("Başkent yapacak toprağın yok. Önce lordlarına vermediğin bir yer edin.")
		return
	if _taht_secim.is_empty() or not adaylar.any(func(y): return y["ad"] == _taht_secim["baskent"]):
		_taht_secim = {"ad": K.oyuncu_krallik_adi, "baskent": adaylar[0]["ad"], "bicim": "feodal"}
	var p := _kayan_pencere("Tahtını kur", 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var giris := AdGiris.new()
	giris.soru = "Krallığının adı"
	giris.text = _taht_secim["ad"]
	giris.max_length = 28
	giris.custom_minimum_size = Vector2(u * 6.0, u * 0.8)
	giris.text_changed.connect(func(t): _taht_secim["ad"] = t)
	var s := _kart_kutusu(ic)
	_isletme_yazisi(s, "Krallığının adı")
	s.add_child(giris)
	_dugme(s, "Başka ad", func():
		var kok: String = K.klan_adi() if K.klan_adi() != "" and randf() < 0.4 else ["Gökova", "Demirtaç", "Akhisar", "Yelkıran", "Kızılırmak", "Taşkale", "Aydüşü", "Karaçam", "Altınova", "Kuzgun", _taht_secim["baskent"]][randi() % 11]
		_taht_secim["ad"] = "%s %s" % [kok, ["Krallığı", "Tahtı", "Birliği", "Beyliği"][randi() % 4]]
		_taht_kur("", sc.scroll_vertical))
	s = _kart_kutusu(ic)
	_isletme_yazisi(s, "Başkent: %s\nVergisi %%15 artar%s, garnizonuna 8 yer açılır. Düşerse meşruiyetin ağır yara alır." % [_taht_secim["baskent"], ", sadakati 8 yükselir" if K.yerlesim_bul(_taht_secim["baskent"])["tur"] == "sehir" else ""])
	if adaylar.size() > 1:
		_dugme(s, "Sıradaki", func():
			var i := adaylar.find_custom(func(y): return y["ad"] == _taht_secim["baskent"])
			_taht_secim["baskent"] = adaylar[(i + 1) % adaylar.size()]["ad"]
			_taht_kur("", sc.scroll_vertical))
	ic.add_child(Tema.baslik("Yönetim biçimi", u, 0.36))
	for b in T.BICIMLER:
		s = _kart_kutusu(ic)
		_isletme_yazisi(s, "%s\n%s\n%s" % [T.BICIMLER[b]["ad"], T.BICIMLER[b]["ozet"], T.etki_yazisi(T.BICIMLER[b]["etki"])])
		_dugme(s, "Seçili" if b == _taht_secim["bicim"] else "Seç", func():
			_taht_secim["bicim"] = b
			_taht_kur("", sc.scroll_vertical)).disabled = b == _taht_secim["bicim"]
	_bos_satir(ic, "Yönetimi kırk gün sonra değiştirebilirsin. Bu, meşruiyetini 15, halk desteğini 10 azaltır.")
	_kaydirilir(ic)
	giris.mouse_filter = Control.MOUSE_FILTER_STOP
	_dugme(p[3], "Tahtı kur", func():
		var h: String = T.kur(_taht_secim["ad"], _taht_secim["baskent"], _taht_secim["bicim"])
		if h != "":
			_taht_kur(h, sc.scroll_vertical)
			return
		_taht_secim = {}
		_taht_penceresi()
		kisa_mesaj("%s kuruldu" % K.oyuncu_krallik_adi, 3.0))
	_dugme(p[3], "Geri", func(): Klan.ac(self, "krallik"))
	if hata != "":
		kisa_mesaj(hata, 3.0)

## Tam sayfa, kayan içerik, altta düğme sırası. Döner: [pencere, içerik, kaydırma, alt sıra]
func _kayan_pencere(baslik: String, genislik: float, kaydirma: int) -> Array:
	var v := _pencere_ac(baslik, "", [], genislik, true)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", int(u * 0.14))
	sc.add_child(ic)
	sc.set_deferred("scroll_vertical", kaydirma)
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", int(u * 0.3))
	v.add_child(alt)
	_kayan = sc
	return [v, ic, sc, alt]

## Son kayan pencerenin yeri; araya onay penceresi girip onu silmiş olsa da hatırlanır.
var _kayan: ScrollContainer = null
var _kayan_yer := 0

func _kayma() -> int:
	return _kayan.scroll_vertical if is_instance_valid(_kayan) and not _kayan.is_queued_for_deletion() else _kayan_yer

func _taht_penceresi(kaydirma := 0) -> void:
	var K := Kampanya
	var T := K.Yonetim
	if not T.kral() or not T.durum()["kuruldu"]:
		_taht_kur()
		return
	var d: Dictionary = T.durum()
	var p := _kayan_pencere(K.oyuncu_krallik_adi, 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(hata: String, basari: String):
		_taht_penceresi(sc.scroll_vertical)
		kisa_mesaj(hata if hata != "" else basari, 3.0)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", int(u * 0.12))
	ic.add_child(g)
	var h: float = T.mesruiyet_hedefi()
	_kent_karti(g, "Meşruiyet", "%d/100" % roundi(d["mesruiyet"]), "%s, hedef %d" % ["yükseliyor" if h > d["mesruiyet"] else "düşüyor", roundi(h)] if absf(h - d["mesruiyet"]) >= 1.0 else "değişmiyor", Tema.YESIL if d["mesruiyet"] >= 60 else (Tema.KIRMIZI if d["mesruiyet"] < 25 else Tema.YAZI))
	_kent_karti(g, "Halk desteği", "%d/100" % K.destek, "25'te isyan çıkar", Tema.KIRMIZI if K.destek <= 35 else Tema.YAZI)
	_kent_karti(g, "Başkent", String(d["baskent"]) if d["baskent"] != "" else "Yok", "vergisi %+d%%" % int(T.BASKENT["vergi"]) if d["baskent"] != "" else "meşruiyet hedefi -15", Tema.ALTIN_ACIK)
	_kent_karti(g, "Yönetim", T.BICIMLER[d["bicim"]]["ad"], "%d gündür" % (K.gun() - int(d["bicim_gun"])), Tema.ALTIN_ACIK)
	_bos_satir(ic, "Meşruiyet: %s. 40 üstündeki her puan vergiyi ve lord ikna şansını artırır, altındaki azaltır." % ", ".join(T.mesruiyet_kalemleri().map(func(x): return "%s %+d" % [x[0].to_lower(), roundi(x[1])])))
	if d["vekil"] != "":
		_bos_satir(ic, "Başvekil %s hazinenin anahtarını tutuyor: vergi gelecek seçime kadar %%15 az." % d["vekil"])
	var s := _kart_kutusu(ic)
	if int(d["tac"]) > 0:
		_isletme_yazisi(s, "%d. günde %s." % [d["tac"], "mührü kuşandın" if d["bicim"] == "cumhuriyet" else "taç giydin"])
	else:
		var te: String = T.tac_engeli()
		_isletme_yazisi(s, "%s · %d altın\nMeşruiyet +25, halk desteği +10, moral +10, ün +20. %s" % ["Mühür töreni" if d["bicim"] == "cumhuriyet" else "Taç giyme töreni", T.TAC_BEDELI, te])
		_dugme(s, "Töreni başlat", func(): tazele.call(T.tac_giy(), "Çanlar senin için çalıyor")).disabled = te != ""
	if T.secim_kalan() >= 0:
		s = _kart_kutusu(ic)
		_isletme_yazisi(s, "Seçime %d gün. Rakibin %s.\nGücün %d, onunki %d. Gücün meşruiyet, halk desteği ve verdiğin vaatlerden gelir." % [T.secim_kalan(), T.rakip_adi(), roundi(T.secim_gucu()), roundi(T.rakip_gucu())])
		_dugme(s, "Vaat ver · %d altın (%d/5)" % [T.VAAT_BEDELI, d["vaat"]], func(): tazele.call(T.vaat_ver(), "Meydanda adın anılıyor"))
	ic.add_child(Tema.baslik("Kanunlar", u, 0.36))
	_bos_satir(ic, "Beş günde bir kanun çıkarılabilir. %s" % ("Konseye sormazsın; konseye rağmen çıkan kanun halk desteğini 5 azaltır." if d["bicim"] == "mutlak" else "Halk temsilcisi, ordu sözcüsü ve loncalar oy verir. En az üç lordun varsa onlar da oylar. Çoğunluk gerekir."))
	for ad in T.KANUNLAR:
		var kanun: Array = T.KANUNLAR[ad]
		s = _kart_kutusu(ic)
		var simdi: int = d["kanun"][ad]
		_isletme_yazisi(s, "%s: %s\n%s" % [kanun[0], kanun[1][simdi][0], T.etki_yazisi(kanun[1][simdi][1])])
		for i in 3:
			if i != simdi:
				var oylar: Array = T.meclis(ad, i)
				_dugme(s, "%s (%d/%d)" % [kanun[1][i][0], oylar.filter(func(o): return o[1]).size(), oylar.size()], func(): _kanun_onay(ad, i, sc.scroll_vertical))
	ic.add_child(Tema.baslik("Yönetimi değiştir", u, 0.36))
	var be: String = T.bicim_engeli()
	_bos_satir(ic, be if be != "" else "Meşruiyet 15, halk desteği 10 azalır.")
	for b in T.BICIMLER:
		if b == d["bicim"]:
			continue
		s = _kart_kutusu(ic)
		_isletme_yazisi(s, "%s\n%s\n%s" % [T.BICIMLER[b]["ad"], T.BICIMLER[b]["ozet"], T.etki_yazisi(T.BICIMLER[b]["etki"])])
		_dugme(s, "Geç", func(): _taht_onay(T.BICIMLER[b]["ad"], "%s\n\nMeşruiyet 15, halk desteği 10 azalır. Kırk gün geri dönemezsin." % T.etki_yazisi(T.BICIMLER[b]["etki"]), func(): return T.bicim_degistir(b), "Yeni düzen ilan edildi", sc.scroll_vertical)).disabled = be != ""
	var diger: Array = T.baskent_adaylari().filter(func(y): return y["ad"] != d["baskent"])
	if not diger.is_empty():
		ic.add_child(Tema.baslik("Başkenti taşı", u, 0.36))
		_bos_satir(ic, "Taşınmak %d altın tutar, meşruiyeti 8 azaltır." % T.TASIMA_BEDELI)
		for y in diger.slice(0, 6):
			s = _kart_kutusu(ic)
			_isletme_yazisi(s, "%s · refah %d" % [y["ad"], int(K.refah(y))])
			_dugme(s, "Taşı", func(): _taht_onay("Başkenti taşı", "Yeni başkent %s olacak. %d altın öder, 8 meşruiyet kaybedersin." % [y["ad"], T.TASIMA_BEDELI], func(): return T.baskent_tasi(y["ad"]), "Yeni başkent " + y["ad"], sc.scroll_vertical)).disabled = K.altin < T.TASIMA_BEDELI
	_kaydirilir(ic)
	_dugme(p[3], "Soylular", func(): _soylular_penceresi())
	_dugme(p[3], "Konsey", func(): _konsey("", true))
	_dugme(p[3], "Geri", func(): Klan.ac(self, "krallik"))

func _taht_onay(baslik: String, metin: String, is_: Callable, basari: String, kaydirma: int) -> void:
	_pencere_ac(baslik, metin, [
		["Onayla", func():
			var h: String = is_.call()
			_taht_penceresi(kaydirma)
			kisa_mesaj(h if h != "" else basari, 3.0)],
		["Vazgeç", func(): _taht_penceresi(kaydirma)]], 12.0)

func _kanun_onay(ad: String, i: int, kaydirma: int, ic_kaydirma := 0) -> void:
	var K := Kampanya
	var T := K.Yonetim
	var k: Array = T.KANUNLAR[ad]
	var oylar: Array = T.meclis(ad, i)
	var h: String = T.kanun_engeli(ad, i)
	var p := _kayan_pencere(k[0], 14.0, ic_kaydirma)
	var kulis: bool = i != 1 and int(T.durum()["kanun"][ad]) != i and not T.cogunluk(ad, i)
	var ic: VBoxContainer = p[1]
	_bos_satir(ic, "%s: %s" % [k[1][i][0], T.etki_yazisi(k[1][i][1])])
	var evet: int = oylar.filter(func(o): return o[1]).size()
	ic.add_child(Tema.baslik("Oylar · %d evet, %d hayır" % [evet, oylar.size() - evet], u, 0.36))
	for o in oylar:
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s · %s%s" % [o[0], "evet" if o[1] else "hayır", " · %s" % K.Soylular.HUYLAR[K.Soylular.huy(o[0])][0].to_lower() if not K.Soylular.lord(o[0]).is_empty() else ""])
		if o[2] and kulis:
			_dugme(s, "Kulis yap · 60 altın", func():
				var m: String = K.Soylular.kulis(o[0])
				_kanun_onay(ad, i, kaydirma, p[2].scroll_vertical)
				kisa_mesaj(m if m != "" else "%s bu sefer yanında" % o[0]))
	if h != "":
		_bos_satir(ic, h)
	elif kulis:
		_bos_satir(ic, "Konseye rağmen çıkarırsan halk desteği 5 azalır.")
	_kaydirilir(ic)
	if h == "":
		_dugme(p[3], "Yürürlüğe koy", func():
			var s: String = T.kanun_cikar(ad, i)
			_taht_penceresi(kaydirma)
			kisa_mesaj(s if s != "" else "Tellallar yeni kanunu okuyor", 3.0))
	_dugme(p[3], "Geri", func(): _taht_penceresi(kaydirma))

## 0.66: istek, saray koltukları, lordlar ve tımarları, krallık vergisi, veraset
func _soylular_penceresi(kaydirma := 0) -> void:
	var K := Kampanya
	var S := K.Soylular
	if not K.Yonetim.kral():
		_pencere_kapat()
		return
	S.istek_tazele()
	S.varis_tazele()
	var d: Dictionary = S.durum()
	var p := _kayan_pencere("Soylular", 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(hata: String, basari: String):
		_soylular_penceresi(sc.scroll_vertical)
		if hata != "" or basari != "":
			kisa_mesaj(hata if hata != "" else basari, 3.0)
	var lordlar: Array = S.lordlar()
	if not d["istek"].is_empty() and not S.lord(d["istek"]["lord"]).is_empty():
		ic.add_child(Tema.baslik("%s bir şey istiyor" % d["istek"]["lord"], u, 0.36))
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s\nYanıt için %d gün. Kabul gönlünü alır, ret kırar." % [S.istek_metni(d["istek"]), maxi(0, S.ISTEK_SURE - (K.gun() - int(d["istek"]["gun"])))])
		_dugme(s, "Kabul et", func(): tazele.call(S.istek_yanitla(true), "Elini öptü, gözü güldü"))
		_dugme(s, "Reddet", func(): tazele.call(S.istek_yanitla(false), "Başını eğip çıktı"))
	ic.add_child(Tema.baslik("Saray koltukları", u, 0.36))
	for k in S.KOLTUKLAR:
		var s := _kart_kutusu(ic)
		var sahip: String = d["koltuk"].get(k, "")
		var e: Dictionary = S.koltuk_etkisi(k, sahip) if sahip != "" else S.KOLTUKLAR[k][1]
		_isletme_yazisi(s, "%s: %s\n%s" % [S.KOLTUKLAR[k][0], "%s (yeteneği %d/3)" % [sahip, S.yetenek(sahip, k)] if sahip != "" else "boş", ("" if sahip != "" else "Dolunca: ") + K.Yonetim.etki_yazisi(e)])
		_dugme(s, "Değiştir" if sahip != "" else "Ata", func(): _koltuk_penceresi(k, sc.scroll_vertical))
	ic.add_child(Tema.baslik("Lordların (%d)" % lordlar.size(), u, 0.36))
	if lordlar.is_empty():
		_bos_satir(ic, "Lordun yok. Yoldaşına toprak vererek, esirleri ya da başka krallıkların lordlarını ikna ederek lord edinirsin.")
	for o in lordlar:
		var ad: String = o["ad"]
		var b: float = S.bag(ad)
		var hedef: float = S.bag_hedefi(ad)
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s · %s · bağlılık %d, %s%s\n%s\n%s" % [ad, S.HUYLAR[S.huy(ad)][0].to_lower(), roundi(b), S.bag_adi(b), " (hedef %d)" % roundi(hedef) if absf(hedef - b) >= 1.0 else "",
			"Toprağı: " + ", ".join(S.toprak(ad).map(func(y): return y["ad"])) if not S.toprak(ad).is_empty() else "Toprağı yok",
			", ".join(S.bag_kalemleri(ad).map(func(x): return "%s %+d" % [x[0].to_lower(), roundi(x[1])]))])
		_dugme(s, "Armağan · %d" % S.HEDIYE, func(): tazele.call(S.hediye(ad), "%s armağanını aldı" % ad)).disabled = K.altin < S.HEDIYE
		_dugme(s, "Tımar", func(): _timar_penceresi(ad, sc.scroll_vertical))
	ic.add_child(Tema.baslik("Krallık vergisi", u, 0.36))
	var sv := _kart_kutusu(ic)
	_isletme_yazisi(sv, "Lordların tımar gelirinden payın: %s. Bugün %d altın.\nOnda bir bağlılıktan 6, beşte bir 14 puan götürür; açgözlü lordda iki katı." % [S.VERGI[d["vergi"]][0].to_lower(), S.krallik_vergisi()])
	for i in 3:
		_dugme(sv, S.VERGI[i][0], func(): tazele.call(S.vergi_sec(i), "")).disabled = i == int(d["vergi"])
	ic.add_child(Tema.baslik("Veraset", u, 0.36))
	for v in S.VERASET:
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s\n%s" % S.VERASET[v])
		_dugme(s, "Yürürlükte" if d["veraset"] == v else "Seç", func(): tazele.call(S.veraset_sec(v), "Veraset düzeni değişti")).disabled = d["veraset"] == v
	var vl: Array = S.varisler()
	if vl.is_empty():
		_bos_satir(ic, "Varis için önce bir evlilik bağı kur (Klan, Üyeler, Hanedan).")
	for i in vl.size():
		var s := _kart_kutusu(ic)
		var h: Array = S.VARIS_HUYU[vl[i][1]]
		_isletme_yazisi(s, "%s · %s%s\nTahta geçerse: %s" % [vl[i][0], h[0].to_lower(), " · varisin" if i == S.secili_varis() else "", h[1]])
		if d["veraset"] == "secilen" and i != S.secili_varis():
			_dugme(s, "Varis yap", func(): tazele.call(S.varis_sec(i), "Varisin %s" % vl[i][0]))
	_kaydirilir(ic)
	_dugme(p[3], "Tahta dön", func(): _taht_penceresi())

func _koltuk_penceresi(k: String, kaydirma: int) -> void:
	var K := Kampanya
	var S := K.Soylular
	var p := _kayan_pencere(S.KOLTUKLAR[k][0], 14.0, 0)
	var ic: VBoxContainer = p[1]
	var sahip: String = S.durum()["koltuk"].get(k, "")
	_bos_satir(ic, "Koltuğa bir lordun ya da yoldaşın oturur. Kişi tek koltuk tutar. Koltuktan indirilen lord kırılır.")
	var l: Array = S.koltuk_adaylari(k)
	if l.is_empty():
		_bos_satir(ic, "Boşta lordun ya da yoldaşın yok.")
	var ver := func(ad: String):
		var h: String = S.koltuk_ver(k, ad)
		_soylular_penceresi(kaydirma)
		kisa_mesaj(h if h != "" else ("%s koltuğa oturdu" % ad if ad != "" else "Koltuk boşaldı"), 3.0)
	for ad in l:
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s · %s · yetenek %d/3\n%s" % [ad, "yoldaş" if S.lord(ad).is_empty() else "lord, %s" % S.HUYLAR[S.huy(ad)][0].to_lower(), S.yetenek(ad, k), K.Yonetim.etki_yazisi(S.koltuk_etkisi(k, ad))])
		_dugme(s, "Koltukta" if ad == sahip else "Ata", ver.bind(ad)).disabled = ad == sahip
	_kaydirilir(ic)
	if sahip != "":
		_dugme(p[3], "Koltuğu boşalt", ver.bind(""))
	_dugme(p[3], "Geri", func(): _soylular_penceresi(kaydirma))

func _timar_penceresi(ad: String, kaydirma: int) -> void:
	var K := Kampanya
	var S := K.Soylular
	var p := _kayan_pencere("Tımar · " + ad, 14.0, 0)
	var ic: VBoxContainer = p[1]
	var bitir := func(h: String, basari: String):
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek._yerlesimleri_yenile()
		_soylular_penceresi(kaydirma)
		kisa_mesaj(h if h != "" else basari, 3.0)
	_bos_satir(ic, "Tımarın vergisi lordun olur, sen yalnız krallık vergisi alırsın. Geri almak onu çok, öteki lordları biraz kırar.")
	for y in S.toprak(ad):
		var s := _kart_kutusu(ic)
		var g: String = S.geri_engeli(y)
		_isletme_yazisi(s, "%s%s" % [y["ad"], "\n" + g if g != "" else " · senin verdiğin tımar"])
		if g == "":
			_dugme(s, "Geri al", func(): _pencere_ac("Tımarı geri al", "%s yeniden senin olur. %s çok kırılır (hatır -40), öteki lordlar da bunu not eder (-5)." % [y["ad"], ad], [
				["Geri al", func(): bitir.call(S.toprak_al(y), "%s yeniden senin" % y["ad"])], ["Vazgeç", func(): _timar_penceresi(ad, kaydirma)]], 12.0))
	for y in S.verilebilir():
		var s := _kart_kutusu(ic)
		_isletme_yazisi(s, "%s · %s · sana günde %d altın veriyor" % [y["ad"], {"sehir": "şehir", "kale": "kale", "koy": "köy"}[y["tur"]], K.vergi_geliri(y)])
		_dugme(s, "Ver", func(): _pencere_ac("Tımar ver", "%s artık %s adına yönetilir. Günde %d altın vergisini kaybedersin%s. Yirmi gün geri alamazsın." % [y["ad"], ad, K.vergi_geliri(y), ", süren inşaat da durur" if y.has("insaat") else ""], [
			["Ver", func(): bitir.call(S.toprak_ver(ad, y), "%s artık onun" % y["ad"])], ["Vazgeç", func(): _timar_penceresi(ad, kaydirma)]], 12.0))
	if S.verilebilir().is_empty():
		_bos_satir(ic, "Verecek toprağın yok. Başkent ve ayaklanan şehirler verilmez.")
	_kaydirilir(ic)
	_dugme(p[3], "Geri", func(): _soylular_penceresi(kaydirma))

func _hanedan(k := 0, onay := false, sonuc := "") -> void:
	var K := Kampanya
	K.Soylular.varis_tazele()
	var d := []
	var m := "%s · %d. kuşak · %d altın" % [K.oyuncu_adi, K.soy.size() + 1, K.altin]
	if K.statu == "kral":
		d.append(["Krallık konseyi · %d/100" % K.destek, func(): _konsey()])
		if not K.isyanci().is_empty():
			m += "\nTaht mücadelesi sürüyor."
		elif onay:
			m += "\nDevir desteği 15 azaltır." + (" İsyan çıkacak!" if K.destek <= 40 else "")
	if K.es.is_empty():
		var t := K.evlilik_teklifi(k)
		m += "\n%s · %s (%d yaşında)\nDüğün %d altın · İlişki +10" % [K.kr(k).ad, t.ad, t.yas, t.altin]
		if t.hata == "":
			d.append(["Evlen", func(): _hanedan(k, false, K.evlen(k))])
		else:
			m += "\n" + t.hata
		d.append(["Önceki saray", func(): _hanedan(posmod(k - 1, K.OYUNCU_K))])
		d.append(["Sonraki saray", func(): _hanedan((k + 1) % K.OYUNCU_K)])
	else:
		m += "\nEşin %s." % K.es.ad
	if K.Aile.varis_adi() != "":  # bekâr reis de yetişkin akrabasına devredebilir
		var vr: Dictionary = K.Aile.bul(K.Aile.varis_adi())
		m += "\nVarisin %s, %s." % [K.Aile.varis_adi(), "kuzenin" if vr.is_empty() else ("kardeşin" if vr["kardes"] else "çocuğun")]
		var engel := K.miras_engeli()
		if engel != "":
			m += "\n" + engel
		elif onay:
			m += "\nEmekli olacaksın. Varisin orduyu, hazineyi ve toprakları alacak. %d ün kaybedeceksin. Bu karar kalıcı." % ceili(K.un * 0.2)
			d.append(["Devri onayla", func(): _hanedan(k, false, K.miras_devret())])
			d.append(["Vazgeç", func(): _hanedan(k)])
		else:
			d.append(["Mirası devret", func(): _hanedan(k, true)])
	if sonuc != "":
		m += "\n" + sonuc
	if not K.soy.is_empty():
		m += "\nSon devir · " + K.soy.back()
	d.append(["Aile ve soy ağacı", func(): _aile_penceresi()])
	d.append(["Klana dön", func(): Klan.ac(self, "uyeler")])
	_pencere_ac("Hanedan", m, d)

## 0.72: yaş, eş, çocuklar, eğitim ve soy ağacı
func _aile_penceresi(kaydirma := 0) -> void:
	var K := Kampanya
	var F := K.Aile
	var d: Dictionary = F.durum()
	var p := _kayan_pencere("Aile ve soy ağacı", 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var tazele := func(hata: String, basari: String):
		_aile_penceresi(_kayma())
		if hata != "" or basari != "":
			kisa_mesaj(hata if hata != "" else basari, 3.0)
	var s := _kart_kutusu(ic)
	var etki := ""
	if F.yasli() > 0:
		etki = "\nYaşın yüzünden savaşta %d can eksik, lordları ikna şansın %s puan fazla." % [int(-F.can()), ("%.1f" % F.ikna()).replace(".", ",")]
	_isletme_yazisi(s, "%s · %d yaşında · %d. kuşak%s" % [K.oyuncu_adi, F.yas(), K.soy.size() + 1, etki])
	if K.es.is_empty():
		_bos_satir(ic, "Evli değilsin. Hanedan sayfasından bir sarayla evlilik bağı kurabilirsin; çocuklar evlilikten sonra gelir." + (" Varisin %s." % F.varis_adi() if F.varis_adi() != "" else ""))
	else:
		_bos_satir(ic, "Eşin %s, %d yaşında. Varisin %s.%s" % [K.es["ad"], int(F.es_yasi()), K.es["varis"], " Artık çocuk beklemiyorsunuz." if F.es_yasi() > 48.0 else ""])
	var kardes_basligi := false
	ic.add_child(Tema.baslik("Çocuklar (%d/%d)" % [F.ozler().size(), F.COCUK_AZAMI], u, 0.36))
	if F.ozler().is_empty():
		_bos_satir(ic, "Henüz çocuğun yok. Aile takviminde sekiz gün bir yaş sayılır; %d yaşına gelen çocuk varisin olabilir." % F.YETISKIN)
	for c in F.ozler() + F.kardesler():
		var ad: String = c["ad"]
		if c["kardes"] and not kardes_basligi:
			kardes_basligi = true
			ic.add_child(Tema.baslik("Kardeşler ve akrabalar", u, 0.36))
		var k := _kart_kutusu(ic)
		var m: Dictionary = F.mirasi(c)
		var ne: Array = []
		for b in m:
			if int(m[b]) > 0:
				ne.append("%s +%d" % [K.YETENEKLER[b][0], m[b]])
		var hal: String = "yetişkin · %s" % K.Soylular.VARIS_HUYU[F.huy(ad)][0].to_lower() if F.yetiskin(c) else ("dersleri: " + F.EGITIMLER[c["egitim"]][0].to_lower() if c["egitim"] != "" else ("eğitim çağında, hocası yok" if int(c["yas"]) >= F.EGITIM_YASI else "daha küçük"))
		_isletme_yazisi(k, "%s · %d yaşında · %s%s" % [ad, int(c["yas"]), hal, "\nBaşa geçerse: " + ", ".join(ne) if not ne.is_empty() else ""])
		_dugme(k, "Adı", func(): _cocuk_adi(ad))
		if F.yetiskin(c):
			_dugme(k, "Evlendir", func(): _cocuk_evlendir(ad))
		elif int(c["yas"]) >= F.EGITIM_YASI:
			_dugme(k, "Hoca tut", func(): _cocuk_egitim(ad))
	ic.add_child(Tema.baslik("Kurallar", u, 0.36))
	for a in [["yaslan", "Yaşlanma", "Yaşın ilerler. Elliden sonra canın azalır, sözün ağırlaşır."], ["olum", "Kalıcı ölüm", "Yenilgide ya da çok yaşlanınca ölebilirsin. Klan yıkılmaz: varisin başa geçer, ün ve halk desteği azalır."]]:
		var k := _kart_kutusu(ic)
		_isletme_yazisi(k, "%s: %s\n%s" % [a[1], "açık" if d[a[0]] else "kapalı", a[2]])
		_dugme(k, Ceviri.sec("Kapat", "Turn off") if d[a[0]] else Ceviri.sec("Aç", "Turn on"), func():
			F.ayar(a[0])
			tazele.call("", ""))
	ic.add_child(Tema.baslik("Soy ağacı", u, 0.36))
	if d["agac"].is_empty() and K.soy.is_empty():
		_bos_satir(ic, "Klanın ilk reisi sensin.")
	for i in range(d["agac"].size() - 1, -1, -1):
		var a: Dictionary = d["agac"][i]
		var k := _kart_kutusu(ic)
		_isletme_yazisi(k, "%s%s\n%d. gün %d yaşında %s · ün %d · %d çocuk" % [a["ad"], " ve " + a["es"] if a["es"] != "" else "", a["gun"], a["yas"], "öldü" if a["son"] == "öldü" else "reisliği bıraktı", a["un"], a["cocuk"]])
	if d["agac"].size() < K.soy.size():
		for x in K.soy.slice(0, K.soy.size() - d["agac"].size()):
			_bos_satir(ic, x)
	_kaydirilir(ic)
	_dugme(p[3], "Hanedana dön", func(): _hanedan())
	_dugme(p[3], "Kapat", _pencere_kapat)

func _cocuk_adi(ad: String) -> void:
	var p := _kayan_pencere("Çocuğunun adı", 12.0, 0)
	var g := AdGiris.new()
	g.soru = "Çocuğunun adı"
	g.text = ad
	g.max_length = 20
	g.custom_minimum_size = Vector2(0, u * 0.7)
	p[1].add_child(g)
	_dugme(p[3], "Tamam", func():
		var h: String = Kampanya.Aile.ad_ver(ad, g.text)
		_aile_penceresi(_kayan_yer)
		if h != "": kisa_mesaj(h))
	_dugme(p[3], "Vazgeç", func(): _aile_penceresi(_kayan_yer))

func _cocuk_egitim(ad: String) -> void:
	var F := Kampanya.Aile
	var c: Dictionary = F.bul(ad)
	var p := _kayan_pencere("%s için hoca" % ad, 15.0, 0)
	_bos_satir(p[1], "Aynı hocayla geçen süre bilgisini artırır, hoca değiştirince öğrendikleri kalır. Eğitim %d yaşında biter." % F.YETISKIN)
	for e in F.EGITIMLER:
		var s := _kart_kutusu(p[1])
		var x: Array = F.EGITIMLER[e]
		_isletme_yazisi(s, "%s · bilgi %d/100\n%s: %s" % [x[0], int(c.get("bilgi", {}).get(e, 0)), x[1], ", ".join(x[2].map(func(b): return Kampanya.YETENEKLER[b][0]))])
		_dugme(s, "Tut · %d" % F.EGITIM_BEDEL, func():
			var h: String = F.egit(ad, e)
			_aile_penceresi(0)
			kisa_mesaj(h if h != "" else "%s derse başladı" % ad)).disabled = F.egitim_engeli(c, e) != ""
	_kaydirilir(p[1])
	_dugme(p[3], "Geri", func(): _aile_penceresi(0))

func _cocuk_evlendir(ad: String) -> void:
	var K := Kampanya
	var F := K.Aile
	var c: Dictionary = F.bul(ad)
	var p := _kayan_pencere("%s için düğün" % ad, 15.0, 0)
	_bos_satir(p[1], "%s o sarayda yaşamaya gider ve mirastan çıkar. Çeyiz %d altın. İlişki 18, sana güvenleri 12 artar.%s" % [ad, F.CEYIZ, " Şu anki varisin o." if F.varis_adi() == ad else ""])
	for k in K.KRALLIKLAR.size():
		var e: String = F.evlendir_engeli(c, k)
		var s := _kart_kutusu(p[1])
		_isletme_yazisi(s, "%s · ilişki %d%s" % [K.kr(k)["ad"], int(K.iliski[k]), "\n" + e if e != "" else ""])
		_dugme(s, "Evlendir", func():
			_pencere_ac("Düğün", "%s, %s sarayına gider ve mirastan çıkar. Bu karar kalıcı.%s" % [ad, K.kr(k)["ad"], "\nŞu anki varisin o." if F.varis_adi() == ad else ""], [["Evlendir", func():
				var h: String = F.evlendir(ad, k)
				_aile_penceresi(0)
				kisa_mesaj(h if h != "" else "Düğün üç gün sürdü")], ["Vazgeç", func(): _cocuk_evlendir(ad)]], 11.0)).disabled = e != ""
	_kaydirilir(p[1])
	_dugme(p[3], "Geri", func(): _aile_penceresi(0))

func _konsey(sonuc := "", tahttan := false) -> void:
	var K := Kampanya
	var m := "Halk desteği %d/100 · %s\n25 ve altında isyan çıkar. Devir desteği 15 azaltır." % [K.destek, K.YASALAR.get(K.yasa, "Yasa yok")]
	var d := []
	var rakip := K.isyanci()
	if not rakip.is_empty():
		m += "\n%s · %d asker. Vergi geliri yarıya indi. Uzlaşma halk fermanını yürürlüğe koyar." % [rakip.ad, K.toplam(rakip.birlik)]
		d.append(["Uzlaş (500 altın)", func(): _konsey(K.uzlas(), tahttan)])
		if HaritaSahne.ornek != null:  # şehirde ve kampta yürüyüş emri verilmez
			d.append(["Rakibin üzerine yürü", func():
				_pencere_kapat()
				HaritaSahne.ornek.ordu_kovala(rakip)])
	else:
		m += "\nKonseye sormazsın; çoğunluk karşıysa halk desteği 5 azalır." if K.Yonetim.durum()["bicim"] == "mutlak" else "\nHalk temsilcisi, komutan ve hazinedardan iki oy gerekir."
		m += "\nHalk · vergi −%15, destek +3\nSefer · maaş −%15, destek −1\nHazine · vergi +%20, destek −3"
		m += "\nDestek günlük değişir. Yüksek şehir vergileri desteği azaltır."
		if K.destek < 100:
			d.append(["Halk sofrası (250 altın, +10 destek)", func(): _konsey(K.sofra_kur(), tahttan)])
		var kalan := K.oylama_gunu + 5 - K.gun()
		if kalan > 0:
			m += "\nSonraki oylamaya %d gün var." % kalan
		else:
			for t in K.YASALAR:
				if t == K.yasa:
					continue
				var ad: String = t
				d.append(["%s (%d/3)" % [K.YASALAR[t], K.konsey_oylari(t).count(true)], func(): _konsey(K.yasa_sec(ad), tahttan)])
	if sonuc != "":
		m += "\n" + sonuc
	d.append(["Tahta dön", func(): _taht_penceresi()] if tahttan else ["Hanedana dön", func(): _hanedan()])
	_pencere_ac("Krallık konseyi", m, d, 13.0)

func _kimlik(i := 0, j := 0) -> void:
	var K := Kampanya
	var d := []
	var m: String = K.Meslek.ADLAR.keys()[i] if K.meslek.is_empty() else K.meslek
	var t: String = K.MIZAC.keys()[j] if K.mizac.is_empty() else K.mizac
	var metin := "%s · %s\n" % [K.Meslek.ADLAR[m], K.MIZAC[t]]
	for y in K.Meslek.beceriler(m):
		var ad: String = y
		metin += "\n%s %d · öğrenme ×%.2f" % [K.YETENEKLER[y][0], K.yetenek_al(y), K.Meslek.carpan(m, y, K.yetenek_al(y))]
		if K.meslek != "" and K.ustalik == "" and K.yetenek_al(y) >= 25:
			d.append(["Uzmanlaş · " + K.YETENEKLER[y][0], func():
				K.ustalik_sec(ad)
				_kimlik()])
	if K.meslek.is_empty():
		metin += "\nMeslek ve kişilik bu kuşak için kalıcıdır."
		d.append(["Mesleği değiştir", func(): _kimlik((i + 1) % K.Meslek.ADLAR.size(), j)])
		d.append(["Kişiliği değiştir", func(): _kimlik(i, (j + 1) % K.MIZAC.size())])
		d.append(["Seçimleri onayla", func():
			K.kimlik_sec(m, t)
			_kimlik()])
	elif K.ustalik == "":
		metin += "\n25. düzeyde tek dal seçebilirsin. Öğrenme sınırı +15."
	else:
		metin += "\nUzmanlık · %s (öğrenme sınırı +15)" % K.YETENEKLER[K.ustalik][0]
	var renk := clampi(int(K.oyuncu_gorunus.get("sac", 1)), 0, 4)
	d.append(["Saç rengi · " + ["Siyah", "Kahve", "Kızıl", "Sarı", "Kır"][renk], func():
		K.oyuncu_gorunus.sac = (renk + 1) % 5
		_kimlik(i, j)])
	d.append(["Karaktere dön", karakter_penceresi])
	_pencere_ac("Kimlik", metin, d, 13.0)
