extends Node3D
## Ana menü: gün batımında canlı bir ordugâh (ateş başında oturan askerler, nöbetçiler,
## dalgalanan sancaklar) ve solda menü. Kayıt yuvaları, yeni kampanya, hızlı savaş, ayarlar.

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

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu_eylem="):
			_test = a.get_slice("=", 1)
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	Dunya.biyom = "ova"
	Dunya.kusatma = ""
	Dunya.arena = false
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

# ---------------------------------------------------------------- arayüz

func _arayuz() -> void:
	_katman = CanvasLayer.new()
	add_child(_katman)
	var kok := Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := get_viewport().get_visible_rect().size
	_u = b.y / 10.0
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
	_sol.position = Vector2(_u * 0.9, 0)
	_sol.size = Vector2(_u * 6.2, b.y)
	kok.add_child(_sol)
	_baslik = Label.new()
	_baslik.text = "ORTAÇAĞ SAVAŞ"
	_baslik.add_theme_font_override("font", Tema.baslik_fontu())
	_baslik.add_theme_font_size_override("font_size", int(_u * 0.95))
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
	_icerik.size = Vector2(_u * 5.6, b.y - _u * 2.9)
	_sol.add_child(_icerik)
	var surum := Label.new()
	surum.text = "Sürüm " + AnaSahne.SURUM
	surum.add_theme_font_size_override("font_size", int(_u * 0.22))
	surum.add_theme_color_override("font_color", Color(0.85, 0.78, 0.62, 0.7))
	surum.position = Vector2(_u * 0.9, b.y - _u * 0.55)
	kok.add_child(surum)

func _temizle() -> void:
	for c in _icerik.get_children():
		c.queue_free()

func _dugme(metin: String, alt: String, eylem: Callable, etkin := true) -> Button:
	var b := Button.new()
	b.text = metin if alt == "" else metin + "\n" + alt
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Tema.baslik_fontu())
	b.add_theme_font_size_override("font_size", int(_u * (0.34 if alt == "" else 0.3)))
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
	l.add_theme_font_size_override("font_size", int(_u * 0.27))
	l.add_theme_color_override("font_color", Color(0.93, 0.88, 0.76))
	_icerik.add_child(l)

func _ana_sayfa() -> void:
	_temizle()
	var son := Kampanya.son_yuva()
	if son > 0:
		var oz := Kampanya.yuva_ozeti(son)
		_dugme("Devam et", "%s · Gün %d · Yuva %d" % [oz.get("ad", "Adsız"), int(oz.get("gun", 1)), son], func(): _kampanya_ac(son), oz.get("uyumlu", false))
	_dugme("Yeni kampanya", "", _yeni_sayfa)
	_dugme("Kampanya yükle", "", _yukle_sayfa)
	_dugme("Hızlı savaş", "", func():
		AnaSahne.mod = "hizli"
		get_tree().change_scene_to_file("res://sahneler/ana.tscn"))
	_dugme("Ayarlar", "", func(): AyarMenusu.ac(_katman))

func _ozet_metni(y: int) -> Array:
	var oz := Kampanya.yuva_ozeti(y)
	if oz.is_empty():
		return ["Yuva %d — boş" % y, "", oz]
	var bas: String = Kampanya.BASLANGICLAR.get(oz.get("baslangic", ""), {}).get("ad", "")
	var tarih := Time.get_datetime_string_from_unix_time(int(oz["zaman"]) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60, true).substr(0, 16)
	var alt := "Gün %d · Seviye %d · %d altın · %d asker\n%s · %s" % [int(oz.get("gun", 1)), int(oz.get("seviye", 1)), int(oz.get("altin", 0)), int(oz.get("asker", 0)), bas, tarih]
	if not oz.get("uyumlu", true):
		alt = "Bu kayıt eski bir sürümden, açılamıyor."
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
		sil.pressed.connect(func(): _onay("Yuva %d silinsin mi? Bu geri alınamaz." % y, func():
			Kampanya.kayit_sil(y)
			_yukle_sayfa(), _yukle_sayfa))
		satir.add_child(sil)
	_dugme("Geri", "", _ana_sayfa)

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
				_onay("Yuva %d'deki kayıt silinip yerine yeni kampanya başlasın mı?" % y, func(): _yeni_basla(y), _yeni_sayfa))
		b.custom_minimum_size = Vector2(_u * 5.6, _u * 1.15)
	_dugme("Geri", "", _ana_sayfa)

func _onay(soru: String, evet: Callable, hayir: Callable) -> void:
	_temizle()
	_aciklama(soru)
	_dugme("Evet", "", evet)
	_dugme("Vazgeç", "", hayir)

func _yeni_basla(y: int) -> void:
	Kampanya.kayit_sil(y)
	Kampanya.yuva = y
	Kampanya.aktif = false
	get_tree().change_scene_to_file("res://sahneler/karakter_olustur.tscn" if ResourceLoader.exists("res://sahneler/karakter_olustur.tscn") else "res://sahneler/harita.tscn")

func _kampanya_ac(y: int) -> void:
	Kampanya.yuva = y
	Kampanya.aktif = false
	get_tree().change_scene_to_file("res://sahneler/harita.tscn")
