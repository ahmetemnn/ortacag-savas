extends Node3D
## Ana menü: gün batımında canlı bir ordugâh (ateş başında oturan askerler, nöbetçiler,
## dalgalanan sancaklar) ve solda menü. Kayıt yuvaları, yeni kampanya, hızlı savaş, ayarlar.

const KarakterOlustur := preload("res://kod/arayuz/karakter_olustur.gd")
const ATES := Vector3(-14, 0, 31)
const MERKEZ := Vector3(-13.0, 0.9, 32.5)

var _kam: Camera3D
var _isik: OmniLight3D
var _t := 0.0
var _u := 60.0
var _katman: CanvasLayer
var _sol: Control
var _icerik: VBoxContainer
var _baslik: Label

var _test := ""
var _ozel_panel: PanelContainer
var _ozel := {"m_k": 0, "d_k": 6, "m_sayi": 20, "d_sayi": 20, "m_duzen": 0, "d_duzen": 0, "biyom": "ova", "silah": -1}
const DUZENLER := [["Krallığın ordusu", []], ["Piyade ağırlıklı", [0.75, 0.2, 0.05, 0.0]], ["Okçu ağırlıklı", [0.4, 0.5, 0.1, 0.0]], ["Süvari ağırlıklı", [0.35, 0.15, 0.4, 0.1]]]
const ARAZILER := [["ova", "Ova"], ["orman", "Orman"], ["bozkir", "Bozkır"], ["col", "Çöl"], ["kar", "Karlı dağ"], ["volkan", "Volkanik"]]

func _ready() -> void:
	Ses.savas_ugultusu(false)
	Ses.ortam_muzik("kamp", "sakin")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu_eylem="):
			_test = a.get_slice("=", 1)
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	Dunya.biyom = "ova"
	Dunya.kusatma = ""
	Dunya.arena = false
	Ayarlar.vitrin(true)
	Dunya.vitrin = true
	var d := Dunya.new()
	add_child(d)
	d.kur(7)
	_gun_batimi(d)
	_ordugah()
	_kam = Camera3D.new()
	_kam.fov = 52.0
	_kam.h_offset = -2.2
	add_child(_kam)
	_kam.current = true
	_kamera_guncelle()
	_arayuz()
	_ana_sayfa()
	get_viewport().size_changed.connect(_olcu_degisti)
	Ayarlar.degisti.connect(_olcu_degisti)

# ---------------------------------------------------------------- sahne

func _gun_batimi(d: Dunya) -> void:
	# Güneş çadırların ardından alçaktan vurur: sıcak, uzun gölgeli bir akşam.
	d.gunes.look_at_from_position(Vector3.ZERO, Vector3(0.35, -0.2, -1.0).normalized(), Vector3.UP)
	d.gunes.light_color = Color("ff9f62")
	d.gunes.light_energy = 1.05
	d.gunes.directional_shadow_max_distance = 30
	var o := d.ortam
	o.ambient_light_energy *= 0.55
	o.background_energy_multiplier = 0.7
	o.fog_light_color = Color("b98563")
	o.fog_density *= 1.6
	o.fog_sun_scatter = 0.5
	o.adjustment_brightness = 0.88
	o.adjustment_saturation *= 0.95
	o.tonemap_exposure *= 0.95

func _ordugah() -> void:
	_isik = OmniLight3D.new()
	_isik.light_color = Color("ffa04a")
	_isik.light_energy = 1.9
	_isik.omni_range = 8.0
	_isik.position = ATES + Vector3(0, 0.9, 0)
	add_child(_isik)
	# Ateşin çevresinde kütükler ve oturan askerler
	var kutuk := StandardMaterial3D.new()
	kutuk.albedo_color = Color("4a3524")
	kutuk.roughness = 1.0
	var oturanlar := [["paladin", Savas.MAVI, 0.25], ["sovalye", Color("5b6a36"), 2.0], ["paladin", Color("8e4630"), 1.15], ["okcu", Savas.MAVI, 2.95]]
	for o in oturanlar:
		var a: float = o[2]
		var yer := ATES + Vector3(cos(a), 0, sin(a)) * 2.0
		var k := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.22
		cm.height = 1.3
		k.mesh = cm
		k.material_override = kutuk
		add_child(k)
		k.position = yer + Vector3(0, 0.2, 0)
		k.rotation = Vector3(0, -a, PI * 0.5)
		var g := _figur(o[0], o[1], "kilic", yer, ATES)
		g.bindir()
		g.binici_acilar = [86.0, 9.0, -92.0, 12.0]
		g.position.y = -0.52
		if g._kilic_ek: g._kilic_ek.visible = false
		if g._kalkan_ek: g._kalkan_ek.visible = false
		if g._yay_ek: g._yay_ek.visible = false
	# Ayakta sohbet edenler, nöbetçi, okçu
	_figur("sovalye", Savas.MAVI, "iki_elli", ATES + Vector3(3.6, 0, 2.6), ATES + Vector3(5.2, 0, 2.0))
	_figur("paladin", Savas.MAVI, "balta", ATES + Vector3(5.2, 0, 2.0), ATES + Vector3(3.6, 0, 2.6))
	_figur("paladin", Savas.MAVI, "mizrak", Vector3(-2.6, 0, 26.0), Vector3(-2.6, 0, 20.0))
	_figur("paladin", Savas.MAVI, "mizrak", Vector3(2.6, 0, 26.0), Vector3(2.6, 0, 20.0))
	_figur("okcu", Savas.MAVI, "kilic", ATES + Vector3(-3.4, 0, 3.4), ATES)
	# Kazığa bağlı atlar
	for i in 2:
		var at := AtModeli.olustur([Savas.MAVI, Color("6e5536")][i])
		add_child(at)
		at.position = ATES + Vector3(-5.5 - i * 2.2, 0, 6.5 + i * 0.6)
		at.rotation.y = 1.3 + i * 0.25

func _figur(model: String, renk: Color, sinif: String, konum: Vector3, bak: Vector3) -> AskerGorsel:
	var g := AskerGorsel.new()
	g.savasci = Savasci.new()  # ağaca eklenmez: savaşçı listesine girmez
	tree_exiting.connect(g.savasci.free)
	add_child(g)
	g.kur(model, renk, 0.3 if model == "sovalye" else 0.15, false, sinif)
	g.position = konum
	var v := bak - konum
	g.rotation.y = atan2(-v.x, -v.z)
	return g

func _kamera_guncelle() -> void:
	var a := -0.42 + 0.16 * sin(_t * 0.045)
	var r := 6.4 + 0.5 * sin(_t * 0.031)
	var p := MERKEZ + Vector3(sin(a), 0, -cos(a)) * r + Vector3(0, 1.35 + 0.15 * sin(_t * 0.06), 0)
	_kam.look_at_from_position(p, MERKEZ + Vector3(0, -0.1, 0), Vector3.UP)

func _process(delta: float) -> void:
	_t += delta
	if _yenile and not AyarMenusu.acik:
		_yeniden_kur()
	_kamera_guncelle()
	_isik.light_energy = 1.75 + 0.3 * sin(_t * 9.0) + 0.18 * sin(_t * 23.0 + 1.3)
	if _test != "" and _t > 2.5:
		var e := _test
		_test = ""
		match e:
			"hizli": AnaSahne.mod = "hizli"; get_tree().change_scene_to_file("res://sahneler/ana.tscn")
			"devam": _kampanya_ac(Kampanya.son_yuva())
			"yukle": _yukle_sayfa()
			"yeni": _yeni_sayfa()
			"ozel": _ozel_sayfa()
			"ozel_basla": _ozel_sayfa(); _ozel_basla()

## Telefon çevrilince ya da kenar payı değişince menü yeni ölçüyle kurulur; ayar menüsü açıksa kapanması beklenir.
func _olcu_degisti() -> void:
	var b := get_viewport().get_visible_rect().size
	if b.y <= b.x and (b != _olcu or GuvenliAlan.pay(b) != _olcu_pay):
		_yenile = true

var _yenile := false
var _olcu := Vector2.ZERO
var _olcu_pay := Vector3.ZERO

func _yeniden_kur() -> void:
	_yenile = false
	_katman.queue_free()
	_arayuz()
	_ana_sayfa()

# ---------------------------------------------------------------- arayüz

func _arayuz() -> void:
	_katman = CanvasLayer.new()
	add_child(_katman)
	var kok := Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := get_viewport().get_visible_rect().size
	_u = GuvenliAlan.arayuz_birimi(b)
	var pay := GuvenliAlan.pay(b)
	_olcu = b
	_olcu_pay = pay
	kok.theme = Tema.olustur(_u)
	_katman.add_child(kok)
	# Sol tarafı karartan geçiş: menü okunur, sahne sağda görünür.
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.01, 0.9))
	g.set_color(1, Color(0.03, 0.02, 0.01, 0.0))
	g.add_point(0.55, Color(0.03, 0.02, 0.01, 0.72))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	var golge := TextureRect.new()
	golge.texture = gt
	golge.stretch_mode = TextureRect.STRETCH_SCALE
	golge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	golge.position = Vector2.ZERO
	golge.size = Vector2(b.x * 0.6, b.y)
	kok.add_child(golge)
	_sol = Control.new()
	_sol.position = Vector2(pay.x + _u * 0.9, pay.y)
	_sol.size = Vector2(_u * 6.2, b.y)
	kok.add_child(_sol)
	_baslik = Label.new()
	_baslik.text = "ORTAÇAĞ SAVAŞ"
	_baslik.add_theme_font_override("font", Tema.baslik_fontu())
	_baslik.add_theme_font_size_override("font_size", Tema.boy(_u * 0.95))
	_baslik.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_baslik.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_baslik.add_theme_constant_override("outline_size", int(_u * 0.1))
	_baslik.position = Vector2(0, _u * 0.45)
	_sol.add_child(_baslik)
	var cizgi := Tema.ayrac(_u)
	cizgi.position = Vector2(0, _u * 1.75)
	cizgi.size = Vector2(_u * 5.6, _u * 0.2)
	_sol.add_child(cizgi)
	_icerik = VBoxContainer.new()
	_icerik.add_theme_constant_override("separation", int(_u * 0.16))
	_icerik.position = Vector2(0, _u * 2.25)
	_icerik.size = Vector2(_u * 5.6, b.y - pay.y - pay.z - _u * 2.9)
	_sol.add_child(_icerik)
	# Büyük yazıda düğmeler ekranın altından taşarsa liste sığacak kadar küçülür
	var yer := b.y - pay.y - pay.z - _u * 2.45
	var ic := _icerik
	ic.minimum_size_changed.connect(func():
		var o := minf(1.0, yer / maxf(1.0, ic.get_combined_minimum_size().y))
		ic.scale = Vector2(o, o))
	var surum := Label.new()
	surum.text = "Sürüm " + AnaSahne.SURUM
	surum.add_theme_font_size_override("font_size", Tema.boy(_u * 0.22))
	surum.add_theme_color_override("font_color", Color(0.85, 0.78, 0.62, 0.7))
	surum.position = Vector2(b.x - pay.x - _u * 3.3, b.y - pay.z - _u * 0.55)
	surum.size.x = _u * 3.0
	surum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kok.add_child(surum)
	var dil := Button.new()
	dil.name = "Dil"
	dil.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dil.text = "Türkçe" if Ayarlar.dil == "en" else "English"
	dil.focus_mode = Control.FOCUS_NONE
	dil.position = Vector2(b.x - pay.x - _u * 2.3, pay.y + _u * 0.4)
	dil.size = Vector2(_u * 2.0, _u * 0.7)
	dil.pressed.connect(func():
		Ayarlar.ata("dil", "tr" if Ayarlar.dil == "en" else "en")
		dil.text = "Türkçe" if Ayarlar.dil == "en" else "English")
	kok.add_child(dil)

func _temizle() -> void:
	for c in _icerik.get_children():
		c.queue_free()
	if _ozel_panel != null:
		_ozel_panel.queue_free()
		_ozel_panel = null

func _dugme(metin: String, alt: String, eylem: Callable, etkin := true) -> Button:
	var b := Button.new()
	b.text = metin if alt == "" else metin + "\n" + alt
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Tema.baslik_fontu())
	b.add_theme_font_size_override("font_size", Tema.boy(_u * (0.34 if alt == "" else 0.3)))
	b.custom_minimum_size = Vector2(_u * 5.6, _u * (0.78 if alt == "" else 1.0))
	b.disabled = not etkin
	b.pressed.connect(eylem)
	_icerik.add_child(b)
	return b

func _aciklama(metin: String) -> void:
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_u * 5.6, 0)
	l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.27))
	l.add_theme_color_override("font_color", Color(0.93, 0.88, 0.76))
	_icerik.add_child(l)

func _ana_sayfa() -> void:
	_temizle()
	var son := Kampanya.son_yuva()
	if son > 0:
		var oz := Kampanya.yuva_ozeti(son)
		_dugme("Yedekten devam et" if oz.get("yedek", false) else ("Savaşa dön" if oz.get("savas", false) else "Devam et"), "%s · Gün %d · Yuva %d" % [oz.get("ad", "Adsız"), int(oz.get("gun", 1)), son], func(): _kampanya_ac(son), oz.get("uyumlu", false))
	_dugme("Yeni kampanya", "", _yeni_sayfa)
	_dugme("Kampanya yükle", "", _yukle_sayfa)
	_dugme("Özel savaş", "", _ozel_sayfa)
	_dugme("Eğitim", "Adım adım savaş dersi", func():
		AnaSahne.mod = "egitim"
		get_tree().change_scene_to_file("res://sahneler/ana.tscn"))
	_dugme("Hızlı savaş", "", func():
		AnaSahne.mod = "hizli"
		get_tree().change_scene_to_file("res://sahneler/ana.tscn"))
	_dugme("Ayarlar", "", func(): AyarMenusu.ac(_katman))

func _ozet_metni(y: int) -> Array:
	var oz := Kampanya.yuva_ozeti(y)
	if oz.is_empty():
		return ["Yuva %d — boş" % y, "", oz]
	var bas: String = Kampanya.Gecmis.LISTE.get(oz.get("gecmis", ""), Kampanya.BASLANGICLAR.get(oz.get("baslangic", ""), {})).get("ad", "")
	var tarih := Time.get_datetime_string_from_unix_time(int(oz["zaman"]) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60, true).substr(0, 16)
	var alt := "Gün %d · Seviye %d · %d altın · %d asker\n%s · %s" % [int(oz.get("gun", 1)), int(oz.get("seviye", 1)), int(oz.get("altin", 0)), int(oz.get("asker", 0)), bas, tarih]
	if not oz.get("uyumlu", true):
		alt = "Kayıt bozuk veya bu sürümle uyumsuz."
	if oz.get("yedek", false):
		alt = "Yedekten kurtarılacak · " + alt
	if oz.get("savas", false):
		alt = "Savaş başlangıcı · " + alt
	return ["Yuva %d — %s" % [y, oz.get("ad", "Adsız")], alt, oz]

func _yukle_sayfa() -> void:
	_temizle()
	_aciklama("Hangi kaydı açmak istersin?")
	for y in range(1, Kampanya.YUVA_SAYISI + 1):
		var m := _ozet_metni(y)
		var oz: Dictionary = m[2]
		var satir := HBoxContainer.new()
		satir.add_theme_constant_override("separation", int(_u * 0.1))
		_icerik.add_child(satir)
		var b := _dugme(m[0], m[1], func(): _kampanya_ac(y), not oz.is_empty() and oz.get("uyumlu", false))
		b.custom_minimum_size = Vector2(0, _u * 1.15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		satir.custom_minimum_size = Vector2(_u * 5.6, 0)
		b.reparent(satir)
		var sil := Button.new()
		sil.text = "Sil"
		sil.focus_mode = Control.FOCUS_NONE
		sil.disabled = oz.is_empty()
		sil.custom_minimum_size = Vector2(_u * 1.0, _u * 1.15)
		var yd := Button.new()
		yd.text = "Yedekler"
		yd.focus_mode = Control.FOCUS_NONE
		yd.custom_minimum_size = Vector2(_u * 1.25, _u * 1.15)
		yd.pressed.connect(_yedek_sayfa.bind(y))
		satir.add_child(yd)
		sil.pressed.connect(func(): _onay("Yuva %d silinsin mi? Bu geri alınamaz." % y, func():
			Kampanya.kayit_sil(y)
			_yukle_sayfa(), _yukle_sayfa))
		satir.add_child(sil)
	_dugme("Geri", "", _ana_sayfa)

## Yuvanın yedekleri, dosyaya aktarma ve dosyadan alma
func _yedek_sayfa(y: int, haber := "") -> void:
	_temizle()
	var oz := Kampanya.yuva_ozeti(y)
	_aciklama(haber if haber != "" else "Yuva %d. Kaydını dosyaya aktarırsan telefon değişse ya da tarayıcı verisi silinse bile geri alabilirsin." % y)
	for k in Kampanya.yedekler(y):
		_dugme(k[1], "%s · Gün %d · %d altın" % [k[5], k[2], k[3]], func(): _onay("%d. güne dönülsün mü? Şimdiki kaydın \"Bıraktığın ilerleme\" olarak bu sayfada kalır." % k[2], func():
			_yedek_sayfa(y, "Kayıt geri alındı." if Kampanya.yedege_don(y, k[0]) else "Kayıt geri alınamadı."), _yedek_sayfa.bind(y)))
	_dugme("Dosyaya aktar", "", func(): _yedek_sayfa(y, KayitAktar.cikar(y)), oz.get("uyumlu", false))
	var al := func(): KayitAktar.al(self, y, func(h: String): _yedek_sayfa(y, h if h != "" else "Kayıt yuvaya alındı."))
	_dugme("Dosyadan al", "", al if oz.is_empty() else func(): _onay("Dosyadaki kayıt bu yuvaya (Yuva %d) konsun mu? Şimdiki kaydın \"Bıraktığın ilerleme\" olarak bu sayfada kalır." % y, func():
		_yedek_sayfa(y)
		al.call(), _yedek_sayfa.bind(y)))
	_dugme("Geri", "", _yukle_sayfa)

func _yeni_sayfa() -> void:
	_temizle()
	_aciklama("Yeni kampanya hangi yuvaya kaydedilsin?")
	for y in range(1, Kampanya.YUVA_SAYISI + 1):
		var m := _ozet_metni(y)
		var oz: Dictionary = m[2]
		var b := _dugme(m[0], m[1] if not oz.is_empty() else "Boş yuva", func():
			if oz.is_empty():
				_yeni_basla(y)
			else:
				_onay("Yuva %d dolu. Yerine yeni kampanya başlasın mı? Eski kaydın Yedekler sayfasında kalır." % y, func(): _yeni_basla(y), _yeni_sayfa))
		b.custom_minimum_size = Vector2(_u * 5.6, _u * 1.15)
	_dugme("Geri", "", _ana_sayfa)

func _onay(soru: String, evet: Callable, hayir: Callable) -> void:
	_temizle()
	_aciklama(soru)
	_dugme("Evet", "", evet)
	_dugme("Vazgeç", "", hayir)

func _yeni_basla(y: int) -> void:
	_temizle()
	_aciklama("Hemen oynamak ister misin, yoksa karakterini kendin mi kurarsın?")
	for k in [["Hızlı başla", "Hazır karakter, doğrudan haritaya", true], ["Karakterini yarat", "Köken, geçmiş, yüz ve sancak seç", false]]:
		_dugme(k[0], k[1], _karaktere_git.bind(y, k[2]))
	_dugme("Geri", "", _yeni_sayfa)

## Yuva ancak karakter tamamlanıp ilk kayıt doğrulanınca değişir.
func _karaktere_git(y: int, hizli: bool) -> void:
	KarakterOlustur.hizli = hizli
	Kampanya.yuva = y
	Kampanya.aktif = false
	get_tree().change_scene_to_file("res://sahneler/karakter_olustur.tscn" if ResourceLoader.exists("res://sahneler/karakter_olustur.tscn") else "res://sahneler/harita.tscn")

func _kampanya_ac(y: int) -> void:
	if not Kampanya.yukle(y):
		_yukle_sayfa()
		return
	var sahne := "harita" if Kampanya.bekleyen_savas.is_empty() else "ana"
	get_tree().change_scene_to_file("res://sahneler/%s.tscn" % sahne)

# ---------------------------------------------------------------- özel savaş

func _ozel_sayfa() -> void:
	_temizle()
	if _ozel["silah"] < 0:
		_ozel["silah"] = Ayarlar.silah_indisi()
	_aciklama("Tarafları, ordu büyüklüğünü ve araziyi seç.")
	_dugme("Savaşı başlat", "", _ozel_basla)
	_dugme("Geri", "", _ana_sayfa)
	var b := get_viewport().get_visible_rect().size
	_ozel_panel = PanelContainer.new()
	_ozel_panel.add_theme_stylebox_override("panel", Tema.panel(_u))
	var pay := GuvenliAlan.pay(b)
	_ozel_panel.position = Vector2(pay.x + _u * 7.2, pay.y + _u * 1.95)
	_ozel_panel.size = Vector2(b.x - pay.x * 2.0 - _u * 7.55, b.y - pay.y - pay.z - _u * 2.3)
	_sol.get_parent().add_child(_ozel_panel)
	var kay := ScrollContainer.new()
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ozel_panel.add_child(kay)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(_u * 0.1))
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kay.add_child(v)
	for taraf in ["m", "d"]:
		_ozel_baslik(v, "Senin tarafın" if taraf == "m" else "Düşman")
		var g := _ozel_izgara(v, 4)
		for i in Kampanya.KRALLIKLAR.size():
			var kr: Dictionary = Kampanya.KRALLIKLAR[i]
			_ozel_secenek(g, kr["ad"], _ozel[taraf + "_k"] == i, func(): _ozel[taraf + "_k"] = i, (kr["renk"] as Color).darkened(0.15))
		var satir := HBoxContainer.new()
		satir.add_theme_constant_override("separation", int(_u * 0.1))
		v.add_child(satir)
		var eksi := _ozel_dugme("−", func(): _ozel[taraf + "_sayi"] = ozel_adim(int(_ozel[taraf + "_sayi"]), false))
		satir.add_child(eksi)
		var l := Label.new()
		l.text = "%d asker" % int(_ozel[taraf + "_sayi"])
		l.custom_minimum_size = Vector2(_u * 1.6, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.28))
		satir.add_child(l)
		satir.add_child(_ozel_dugme("+", func(): _ozel[taraf + "_sayi"] = ozel_adim(int(_ozel[taraf + "_sayi"]), true)))
		var g2 := _ozel_izgara(v, 4)
		for i in DUZENLER.size():
			_ozel_secenek(g2, DUZENLER[i][0], _ozel[taraf + "_duzen"] == i, func(): _ozel[taraf + "_duzen"] = i)
	_ozel_baslik(v, "Arazi")
	var g3 := _ozel_izgara(v, 4)
	for a in ARAZILER:
		_ozel_secenek(g3, a[1], _ozel["biyom"] == a[0], func(): _ozel["biyom"] = a[0])
	_ozel_baslik(v, "Silahın")
	var g4 := _ozel_izgara(v, 4)
	for i in Ayarlar.SILAHLAR.size():
		_ozel_secenek(g4, Ayarlar.SILAHLAR[i], _ozel["silah"] == i, func(): _ozel["silah"] = i)
	var not_ := Label.new()
	not_.text = "Aynı anda en çok %d asker savaşır (Ayarlar, sahadaki asker). Büyük ordular oranla küçülür. Kamptan gelen takviyelerle savaşa toplam en çok %d asker katılır." % [roundi(45.0 * Ayarlar.asker_sayisi), roundi(135.0 * Ayarlar.asker_sayisi)]
	not_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_.custom_minimum_size = Vector2(_u * 6, 0)
	not_.add_theme_font_size_override("font_size", Tema.boy(_u * 0.2))
	not_.add_theme_color_override("font_color", Color(0.8, 0.75, 0.65))
	v.add_child(not_)

const OZEL_BOYLAR := [60, 80, 100, 150, 200, 300, 400, 500]

## Kırka kadar ikişer, sonra büyük adımlarla.
static func ozel_adim(n: int, artir: bool) -> int:
	if artir:
		if n < 40:
			return mini(40, n + 2)
		for b in OZEL_BOYLAR:
			if b > n:
				return b
		return OZEL_BOYLAR[-1]
	if n <= 40:
		return maxi(6, n - 2)
	for i in range(OZEL_BOYLAR.size() - 1, -1, -1):
		if OZEL_BOYLAR[i] < n:
			return OZEL_BOYLAR[i]
	return 40

func _ozel_baslik(v: Control, metin: String) -> void:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.28))
	l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	v.add_child(l)

func _ozel_izgara(v: Control, sutun: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = sutun
	g.add_theme_constant_override("h_separation", int(_u * 0.08))
	g.add_theme_constant_override("v_separation", int(_u * 0.08))
	v.add_child(g)
	return g

func _ozel_dugme(metin: String, eylem: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(_u * 0.65, _u * 0.55)
	b.pressed.connect(func():
		eylem.call()
		_ozel_yenile())
	return b

func _ozel_secenek(g: Control, metin: String, secili: bool, eylem: Callable, zemin := Color(0, 0, 0, 0)) -> void:
	var b := _ozel_dugme(metin, eylem)
	b.custom_minimum_size = Vector2(_u * 1.75, _u * 0.55)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", Tema.govde_fontu())
	# Büyük yazıda sığmayan metin kesilmek yerine sığacak kadar küçülür
	var boy := Tema.boy(_u * 0.21)
	while boy > int(_u * 0.15) and Tema.govde_fontu().get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > _u * 1.2:
		boy -= 1
	b.add_theme_font_size_override("font_size", boy)
	b.clip_text = true
	if zemin.a > 0.0 or secili:
		var st := StyleBoxFlat.new()
		st.bg_color = zemin if zemin.a > 0.0 else Color(0.42, 0.3, 0.15, 0.95)
		st.border_color = Tema.ALTIN_ACIK if secili else Color(0, 0, 0, 0.6)
		st.set_border_width_all(int(_u * (0.07 if secili else 0.025)))
		st.set_corner_radius_all(4)
		st.set_content_margin_all(_u * 0.06)
		for d in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(d, st)
	g.add_child(b)

## Seçim değişince paneli yeniden kur (kaydırma yeri korunur).
func _ozel_yenile() -> void:
	var kay := 0
	if _ozel_panel != null:
		kay = (_ozel_panel.get_child(0) as ScrollContainer).scroll_vertical
	_ozel_sayfa()
	(_ozel_panel.get_child(0) as ScrollContainer).set_deferred("scroll_vertical", kay)

func _ozel_birlik(k: int, sayi: int, duzen: int) -> Dictionary:
	var oran: Array = DUZENLER[duzen][1]
	if oran.is_empty():
		oran = Kampanya.KRALLIKLAR[k]["oran"]
	var t := ["piyade", "okcu", "suvari", "atli_okcu"]
	var b := {}
	var kalan := sayi
	for i in range(1, 4):
		b[t[i]] = roundi(sayi * float(oran[i]))
		kalan -= b[t[i]]
	b["piyade"] = maxi(1, kalan)
	return b

func _ozel_basla() -> void:
	var mk: Dictionary = Kampanya.KRALLIKLAR[_ozel["m_k"]]
	var dk: Dictionary = Kampanya.KRALLIKLAR[_ozel["d_k"]]
	var dr: Color = dk["renk"]
	if _ozel["m_k"] == _ozel["d_k"]:
		dr = Savas.KIRMIZI if _ozel["m_k"] != 3 else Color("3f5537")
	Ayarlar.ata("oyuncu_silah", _ozel["silah"])
	AnaSahne.ozel_kurulum = {"ozel": true,
		"muttefik": _ozel_birlik(_ozel["m_k"], _ozel["m_sayi"], _ozel["m_duzen"]),
		"dusman": _ozel_birlik(_ozel["d_k"], _ozel["d_sayi"], _ozel["d_duzen"]),
		"m_renk": mk["renk"], "d_renk": dr, "m_model": mk["model"], "d_model": dk["model"],
		"m_boluk": mk["piyade"], "d_boluk": dk["piyade"], "m_beceri": float(mk["beceri"]), "d_beceri": float(dk["beceri"]),
		"biyom": _ozel["biyom"], "dusman_adi": String(dk["ad"]),
		"m_kultur": _ozel["m_k"], "d_kultur": _ozel["d_k"], "m_kademe": 1.0, "d_kademe": 1.0,
		"m_renk2": mk["renk2"], "d_renk2": dk["renk2"]}
	AnaSahne.mod = "ozel"
	get_tree().change_scene_to_file("res://sahneler/ana.tscn")
