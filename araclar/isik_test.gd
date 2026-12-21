extends Node
const Hava := preload("res://kod/oyun/hava.gd")
const Isik := preload("res://kod/oyun/gun_isigi.gd")
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	denetle(absf(Isik.gunduz_suresi(45 * 24) - 15.0) < 0.001, "Yaz gündüzü 15 saat")
	denetle(absf(Isik.gunduz_suresi(105 * 24) - 9.0) < 0.001, "Kış gündüzü 9 saat")
	denetle(Isik.gunes_yuksekligi(45 * 24 + 5.5) > 0.0 and Isik.gunes_yuksekligi(105 * 24 + 5.5) < 0.0, "Yaz erken doğuş")
	denetle(Isik.gunes_yuksekligi(45 * 24 + 19.0) > 0.0 and Isik.gunes_yuksekligi(105 * 24 + 19.0) < 0.0, "Yaz geç batış")
	for saat in range(0, 120 * 24, 6):
		var d := Isik.gunduz_suresi(saat)
		var y := Isik.gunes_yuksekligi(saat)
		denetle(d >= 9.0 and d <= 15.0 and y >= -1.0001 and y <= 1.0001 and is_finite(y), "Yıl boyunca güneş sınırları")
		denetle(is_equal_approx(d, Isik.gunduz_suresi(saat + 120 * 24)), "Yıllık döngü")
	denetle(is_finite(Isik.gunes_yuksekligi(NAN)), "Geçersiz saat")
	var e := Environment.new()
	e.fog_density = 0.002
	var g := DirectionalLight3D.new()
	add_child(g)
	g.rotation_degrees = Vector3(-45, -35, 0)
	var gun := Isik.new(e, g)
	var acik := {"tur": "acik", "yogunluk": 0.0}
	gun.uygula(12, acik, true)
	var ogle := g.light_energy
	denetle(g.shadow_enabled, "Öğle gölgeleri")
	gun.uygula(0, acik, true)
	denetle(not g.shadow_enabled and g.light_energy < ogle and g.light_energy > 0, "Gece görüşü")
	var gece := g.light_color
	gun.uygula(24, acik, true)
	denetle(g.light_color.is_equal_approx(gece), "Gece yarısı")
	gun.uygula(12, {"tur": "sis", "yogunluk": 1.0}, true)
	denetle(not g.shadow_enabled and e.fog_density > 0.006, "Yoğun sis")
	gun.uygula(36, acik, false)
	denetle(not g.shadow_enabled and is_equal_approx(ogle, g.light_energy) and is_equal_approx(e.fog_density, 0.002), "Ayar ve başlangıç değerleri")
	for saat in 24:
		gun.uygula(saat, acik, true)
		denetle(g.rotation.is_finite() and g.light_energy > 0 and e.background_energy_multiplier > 0, "Saat %d" % saat)
	var h := HaritaSahne.new()
	h.K = Kampanya
	h._ortam()
	Kampanya.saat = 0
	h._saati_uygula()
	var karanlik := h._gunes.light_energy
	Kampanya.saat = 12
	h._saati_uygula()
	denetle(h._gunes.light_energy > karanlik, "Harita saati")

	var d := Dunya.new()
	add_child(d)
	d._ortam()
	d.kampanya_isigi(0)
	d._ayarlar_uygula()
	denetle(not d.gunes.shadow_enabled and d.gunes.light_energy < 0.5, "Savaş gecesi ayar değişimi")
	d.kampanya_isigi(12)
	denetle(d.gunes.light_energy > 0.5, "Kapalı havada savaş öğlesi")
	var gorulen := {}
	for i in 120:
		var saat := i * 6
		var hava := Hava.durum(saat, "ova")
		Kampanya.saat = saat
		h._saati_uygula()
		d.kampanya_isigi(saat)
		gorulen[hava.tur] = true
		denetle(h._yagis.tur == hava.tur and d._yagis.tur == hava.tur, "Harita ve savaş uyumu")
		denetle(d._yagis.is_processing() == (hava.tur == "yagmur"), "Yağış işlemi")
		denetle(h._yagis.adet <= d._yagis.adet and d._yagis.adet <= 96, "Yağış bütçesi")
		if hava.tur == "sis":
			denetle(d.ortam.fog_density > d._isik.ilk_sis, "Sis yoğunluğu")
		if hava.tur == "acik" and saat % 24 == 12:
			denetle(is_equal_approx(d.gunes.light_energy, d._isik.ilk_enerji), "Açık öğle")
		if hava.tur == "acik" and saat % 24 == 0:
			denetle(d.gunes.light_energy < d._isik.ilk_enerji * 0.3, "Açık gece")
	denetle(gorulen.has_all(["acik", "yagmur", "sis"]), "Ova hava çeşitleri")
	Dunya.biyom = "kar"
	for i in 120:
		d.kampanya_isigi(i * 6)
		if d._yagis.tur == "kar":
			break
	denetle(d._yagis.visible and d._yagis.tur == "kar", "Kar yağışı")
	Dunya.biyom = "ova"
	h.free()
	d.free()
	print("IŞIK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
