extends Node
## 0.95 tanı kaydı: hata yakalama, tekrar sayımı, beklenmedik kapanış, bozuk dosya, rapor ekranı.
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		print("KALDI · ", ad)

func _yeni() -> Tani:
	var t := Tani.new()
	add_child(t)
	return t

func _ready() -> void:
	get_window().size = Vector2i(1600, 738)
	await get_tree().process_frame
	denetle(Tani.ornek != null, "oyunla birlikte açılır")
	Tani.ornek.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tani.DOSYA))
	Tani._hatalar.clear()
	var t := _yeni()
	denetle(t.kapanis == 0 and Tani._hatalar.is_empty(), "ilk açılış temiz")
	for i in 3:
		Tani._hata_ekle("deneme hatası", "x.gd:1")
	for i in 50:
		Tani._hata_ekle("çeşit %d" % i, "x.gd:%d" % i)
	denetle(Tani._hatalar["x.gd:1 · deneme hatası"][0] == 3 and Tani._hatalar.size() == Tani.EN_COK, "yineleneni sayar, sınırı aşmaz")
	t.temizle()
	# Gerçek hata, Logger üzerinden; başka iş parçacığından da
	push_error("tanı denemesi")
	push_warning("uyarı sayılmaz")
	var is_ := Thread.new()
	is_.start(func(): push_error("iş parçacığı"))
	is_.wait_to_finish()
	denetle(Tani._hatalar.size() == 2 and "tanı denemesi" in t.rapor() and "iş parçacığı" in t.rapor(), "hata yakalanır: %s" % [Tani._hatalar])
	denetle("tani_test.gd:" in t.rapor() and not "variant_utility" in t.rapor(), "hatanın oyundaki yeri yazılır")
	# Çökme: açık bırakılan oturum sonraki açılışta sayılır, arkaya geçiş sayılmaz
	t._yaz()
	Tani._hatalar.clear()
	var t2 := _yeni()
	denetle(t2.kapanis == 1 and Tani._hatalar.size() == 2, "beklenmedik kapanış ve hatalar taşınır")
	t2.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var t3 := _yeni()
	denetle(t3.kapanis == 1, "arkaya geçiş çökme sayılmaz")
	t3.free()
	t2.free()
	t.free()
	# Bozuk dosya
	var c := ConfigFile.new()
	for x in [["kapanis", "abc"], ["hatalar", [1, 2]], ["hatalar", {3: 4, "a": "b", "c": [INF, null]}], ["acik", 7], ["son", {}]]:
		c.set_value("oturum", x[0], x[1])
		c.set_value("oturum", "surum", AnaSahne.SURUM)
		c.save(Tani.DOSYA)
		Tani._hatalar.clear()
		var b := _yeni()
		denetle(b.kapanis >= 0 and b.rapor() != "", "bozuk %s" % x[0])
		b.free()
	# Kayıtlı başka sürümün hataları atılır
	c = ConfigFile.new()
	c.set_value("oturum", "surum", "0.1")
	c.set_value("oturum", "hatalar", {"eski": [1, "x"]})
	c.save(Tani.DOSYA)
	Tani._hatalar.clear()
	var y := _yeni()
	denetle(Tani._hatalar.is_empty(), "eski sürümün hatası taşınmaz")
	# Rapor kişisel bilgi taşımaz, ekran sığar
	Kampanya.yuva = 902181
	Kampanya.yeni_oyun("lord", 0, false)
	Kampanya.oyuncu_adi = "Gizliad"
	denetle(not "Gizliad" in y.rapor() and "Kampanya:" in y.rapor(), "raporda ad yok")
	y._process(0.0)
	y._process(0.0)
	OS.delay_msec(700)
	y._process(0.0)
	denetle(y.kareler.values().any(func(k): return k[2] >= 1 and k[3] > 0.6), "uzun donma gerçek süresiyle yazılır")
	AyarMenusu.ac(self)
	var m: Node = get_child(get_child_count() - 1)
	var d: Button = m.find_child("SorunBildir", true, false)
	denetle(d != null, "ayarlarda düğme")
	d.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var e: SorunBildir = m.find_children("*", "SorunBildir", true, false)[0] if not m.find_children("*", "SorunBildir", true, false).is_empty() else null
	denetle(e != null and get_viewport().get_visible_rect().encloses(e.get_global_rect()), "ekran sığar")
	if e != null:
		e.dosyaya()
		denetle(FileAccess.file_exists("user://ortacag-savas-rapor-%s.txt" % AnaSahne.SURUM), "dosyaya kaydeder")
	# Hakkında: atıf isteyen lisanslar oyunda görünür
	(m.find_child("Hakkinda", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var h_: Array = m.find_children("*", "Hakkinda", true, false)
	denetle(h_.size() == 1 and get_viewport().get_visible_rect().encloses(h_[0].get_global_rect()), "hakkında ekranı sığar")
	var yazi := ""
	for l in h_[0].find_children("*", "Label", true, false):
		yazi += l.text
	for x in ["game-icons.net", "CC BY 3.0", "Mixamo", "Open Font License", "Permission is hereby granted", "Juan Linietsky", "FreeType", "veri göndermez"]:
		denetle(x in yazi, "hakkında: %s" % x)
	m._kapat()
	print("TANI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
