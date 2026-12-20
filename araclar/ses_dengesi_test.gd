extends Node
## godot --headless res://araclar/ses_dengesi_test.tscn
## Ses dengesi: efekt kapsamı, aralık sınırları, mobil/masaüstü ilişkisi, öncelik sırası,
## kısma sınırları, geçersiz girdi ve doluluğa göre monotonluk.
const Denge := preload("res://kod/oyun/ses_dengesi.gd")
const Ses := preload("res://kod/ses.gd")
const KALABALIK := ["toynak", "savur"]
const ONEMLI := ["celik", "darbe"]
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_kapsam()
	_aralik_siniri()
	_oncelik()
	_kisma_siniri()
	_kisma_gecersiz()
	_kisma_monoton()
	_kisma_oncelik()
	print("SES_DENGESI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _adlar() -> Array:
	var l: Array = Ses.EFEKTLER.keys()
	l.append_array(["", "bilinmeyen", "TOYNAK", " celik"])
	return l

## Ses.EFEKTLER içindeki her efektin açık ayarı var.
func _kapsam() -> void:
	for ad in Ses.EFEKTLER:
		denetle(Denge.ARALIK_MOBIL.has(ad), "Mobil aralık eksik " + ad)
		denetle(Denge.ARALIK_MASAUSTU.has(ad), "Masaüstü aralık eksik " + ad)
		denetle(Denge.ONEMSIZLIK.has(ad), "Önemsizlik eksik " + ad)
	for ad in Denge.ARALIK_MOBIL:
		denetle(Ses.EFEKTLER.has(ad), "Fazla efekt " + ad)

func _aralik_siniri() -> void:
	for ad in _adlar():
		var m: int = Denge.aralik_ms(ad, true)
		var p: int = Denge.aralik_ms(ad, false)
		denetle(m >= 35 and m <= 140, "Mobil aralık %s=%d" % [ad, m])
		denetle(p >= 10 and p <= 70, "Masaüstü aralık %s=%d" % [ad, p])
		denetle(p <= m, "Masaüstü mobili aşıyor %s" % ad)
		denetle(Denge.aralik_ms(ad, true) == m, "Belirlenimci %s" % ad)

## Kalabalık sesler önemli geri bildirimden seyrek geçer.
func _oncelik() -> void:
	for k in KALABALIK:
		for o in ONEMLI:
			for mobil in [true, false]:
				denetle(Denge.aralik_ms(k, mobil) > Denge.aralik_ms(o, mobil),
					"Aralık sırası %s>%s mobil=%s" % [k, o, mobil])
	denetle(Denge.aralik_ms("toynak", true) == 140, "Toynak mobil üst sınır")
	denetle(Denge.aralik_ms("celik", true) == 35, "Çelik mobil alt sınır")
	denetle(Denge.aralik_ms("toynak", false) == 70, "Toynak masaüstü üst sınır")
	denetle(Denge.aralik_ms("darbe", false) == 10, "Darbe masaüstü alt sınır")

func _kisma_siniri() -> void:
	for ad in _adlar():
		for kap in [1, 3, 10, 24]:
			for aktif in range(-3, kap + 6):
				var d: float = Denge.kisma_db(ad, aktif, kap)
				denetle(d >= -9.0 and d <= 0.0 and is_finite(d), "Kısma aralığı %s %d/%d=%f" % [ad, aktif, kap, d])
			denetle(is_zero_approx(Denge.kisma_db(ad, 0, kap)), "Boşta 0 %s" % ad)
	denetle(is_equal_approx(Denge.kisma_db("toynak", 10, 10), -9.0), "Dolu havuzda toynak -9")
	denetle(is_equal_approx(Denge.kisma_db("toynak", 50, 10), -9.0), "Taşan havuz -9'da kalır")
	denetle(is_zero_approx(Denge.kisma_db("zafer", 10, 10)), "Zafer kısılmaz")

func _kisma_gecersiz() -> void:
	for ad in _adlar():
		for kap in [0, -1, -24, -2147483648]:
			for aktif in [-5, 0, 1, 5, 100]:
				denetle(Denge.kisma_db(ad, aktif, kap) == 0.0, "Geçersiz kapasite %s %d/%d" % [ad, aktif, kap])
		denetle(Denge.kisma_db(ad, -4, 10) == 0.0, "Negatif aktif %s" % ad)

## Havuz doldukça kısma azalmaz (dB artmaz).
func _kisma_monoton() -> void:
	for ad in _adlar():
		for kap in [1, 7, 10, 24]:
			var onceki := 0.0
			for aktif in range(0, kap + 4):
				var d: float = Denge.kisma_db(ad, aktif, kap)
				denetle(d <= onceki + 1e-6, "Monoton %s %d/%d" % [ad, aktif, kap])
				onceki = d

## Aynı doluluktaki kalabalık sesler önemli seslerden çok kısılır.
func _kisma_oncelik() -> void:
	for kap in [10, 24]:
		for aktif in range(1, kap + 1):
			for k in KALABALIK:
				for o in ONEMLI:
					denetle(Denge.kisma_db(k, aktif, kap) < Denge.kisma_db(o, aktif, kap),
						"Kısma sırası %s<%s %d/%d" % [k, o, aktif, kap])
	denetle(Denge.kisma_db("celik", 24, 24) >= -3.0, "Çelik dolu havuzda bile duyulur")
