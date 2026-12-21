extends Node

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func dokun(g: Dokunmatik, i: int, p: Vector2, bas: bool, iptal := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = bas
	e.canceled = iptal
	g._input(e)

func kaydir(g: Dokunmatik, i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	g._input(e)

func tus(g: Dokunmatik, kod: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = kod
	e.pressed = true
	g._input(e)

func tikla(g: Dokunmatik, p: Vector2, bas: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = bas
	g._input(e)

func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	seed(4400)
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	var s := Savas.ornek
	var g := Dokunmatik.ornek
	if s.mevzi != null:
		s.mevzi_onayla()
	denetle(not g.harita_ac(s), "Geri sayımda açılamaz")
	s._process(3.1)
	Ayarlar.taktik_yavas = false
	dokun(g, 0, g.harita_alani().get_center(), true)
	denetle(g.taktik_harita != null and Engine.time_scale == 1.0, "Dokunarak aç, normal hız")
	if g.taktik_harita == null:
		get_tree().quit(1)
		return
	var h := g.taktik_harita
	for ekran in [Vector2(1280, 720), Vector2(844, 390), Vector2(568, 320)]:
		h.boyut(ekran)
		for p in [Vector2.ZERO, Vector2(-41, -38), Vector2(40, 37)]:
			denetle(h.dunya(h.nokta(p)).is_equal_approx(p), "Harita dönüşümü")
		denetle(Rect2(Vector2.ZERO, ekran).encloses(h.harita) and Rect2(Vector2.ZERO, ekran).encloses(h.kapat_alani()), "Ekrana sığar")
	h.boyut(get_viewport().get_visible_rect().size)
	var b := s.muttefik_birlikleri[0]
	var diger := s.muttefik_birlikleri[1]
	var eski := b.merkez
	var diger_eski := diger.merkez
	var asker_eski: Vector3 = b.uyeler[0].global_position
	var hedef := Vector2.ZERO
	for p in [Vector2(6, 4), Vector2(-8, 4), Vector2(0, 5), Vector2(12, 9)]:
		if h.hedef_gecerli(b, p):
			hedef = p
			break
	denetle(hedef != Vector2.ZERO, "Geçerli hedef bulundu")
	var q := h.nokta(hedef)
	dokun(g, 1, h.isaret(b), true)
	kaydir(g, 1, q)
	denetle(h.secim == b and h.parmak == 1 and b.merkez == eski, "Sürüklemede yalnız önizleme")
	dokun(g, 2, q, false)
	denetle(h.parmak == 1 and b.merkez == eski, "Başka parmak emri bitirmez")
	dokun(g, 1, q, false, true)
	denetle(h.parmak == -1 and b.merkez == eski, "İptal konumu değiştirmez")
	dokun(g, 1, h.isaret(b), true)
	kaydir(g, 1, q)
	dokun(g, 1, q, false)
	denetle(b.merkez.is_equal_approx(Vector3(hedef.x, 0, hedef.y)) and b.emir == Birlik.Emir.TUT and b.ek_emir == 12, "Mevzi emri")
	denetle(b.uyeler[0].global_position == asker_eski and diger.merkez == diger_eski, "Işınlama ve başka grup değişimi yok")
	var merkez := b.merkez
	dokun(g, 3, h.dugme(0).get_center(), true)
	dokun(g, 3, h.dugme(0).get_center(), false)
	dokun(g, 3, q, true)
	dokun(g, 3, h.harita.position - Vector2.ONE, false)
	denetle(b.merkez == merkez, "Saha dışı bırakma reddedilir")
	b.sur_hatti = true
	denetle(not h.tasinabilir(s, b), "Sur birliği taşınamaz")
	b.sur_hatti = false
	denetle(not h.hedef_gecerli(b, Vector2(INF, 0)), "Sonlu olmayan hedef")
	dokun(g, 4, h.yavas_alani().get_center(), true)
	denetle(Ayarlar.taktik_yavas and is_equal_approx(Engine.time_scale, 0.35), "Yavaş hız seçeneği")
	Ayarlar.vurus_yavaslat()
	denetle(is_equal_approx(Engine.time_scale, 0.3), "Darbe sırasında daha düşük ölçek")
	await get_tree().create_timer(0.12, true, false, true).timeout
	denetle(is_equal_approx(Engine.time_scale, 0.35), "Darbe bitince taktik hız geri gelir")
	g.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	denetle(g.taktik_harita == null and Engine.time_scale == 1.0 and not g.saldiri_birakildi, "Odak kaybında kapanır ve hız geri gelir")
	tus(g, KEY_M)
	denetle(g.taktik_harita != null and is_equal_approx(Engine.time_scale, 0.35), "Klavye ile aç")
	tus(g, KEY_Y)
	denetle(not Ayarlar.taktik_yavas and Engine.time_scale == 1.0, "Klavye ile normal hız")
	tus(g, KEY_ESCAPE)
	denetle(g.taktik_harita == null and not g.ayar_istendi, "Escape haritayı kapatır")
	denetle(g.harita_ac(s), "Fare için tekrar aç")
	h = g.taktik_harita
	tikla(g, h.dugme(0).get_center(), true)
	tikla(g, h.dugme(0).get_center(), false)
	tikla(g, h.nokta(hedef), true)
	denetle(h.parmak == -2, "Fareyle hedef tut")
	tus(g, KEY_M)
	tikla(g, q, false)
	denetle(not g.saldiri_birakildi, "Harita kapatılırken fare bırakması saldırı üretmez")
	denetle(g.harita_ac(s), "Yeniden aç")
	Ayarlar.taktik_yavas = true
	Ayarlar.taktik_zaman(true)
	Ayarlar.vurus_yavaslat()
	g.harita_kapat()
	denetle(is_equal_approx(Engine.time_scale, 0.3), "Kapanan harita etkin darbeyi bozmaz")
	await get_tree().create_timer(0.12, true, false, true).timeout
	denetle(Engine.time_scale == 1.0, "Darbe ve harita kapalıyken normal hız")
	denetle(g.harita_ac(s), "Savaş sonu testi")
	s._bitir(true)
	denetle(g.taktik_harita == null and Engine.time_scale == 1.0, "Savaş sonunda hız geri gelir")
	denetle(not g.harita_ac(s), "Bitmiş savaşta açılamaz")
	sahne.free()
	Ayarlar.taktik_yavas = false
	print("TAKTİK HARİTA · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
