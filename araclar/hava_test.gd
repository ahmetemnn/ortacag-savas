extends Node
## godot --headless res://araclar/hava_test.tscn
## Kampanya havası: altı saatlik dilim sınırları, geçersiz girdi, biyom kuralları,
## yoğunluk aralığı, dağılım, belirlenimcilik ve global RNG'nin korunması.
const Hava := preload("res://kod/oyun/hava.gd")
const ORNEK := 12000
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_bicim()
	_gecersiz()
	_dilim_siniri()
	_biyom_kurallari()
	_dagilim()
	_belirlenimci()
	_global_rng()
	print("HAVA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _acik_mi(d: Dictionary) -> bool:
	return d.get("tur") == "acik" and is_equal_approx(float(d.get("yogunluk", -1.0)), 0.0)

## Dönüş tam iki anahtar, doğru tipler.
func _bicim() -> void:
	for b in Hava.BIYOMLAR:
		for s in [0.0, 7.5, 1234.25]:
			var d: Dictionary = Hava.durum(s, b)
			denetle(d.size() == 2 and d.has("tur") and d.has("yogunluk"), "Anahtarlar %s %s" % [b, s])
			denetle(typeof(d["tur"]) == TYPE_STRING, "tur String " + b)
			denetle(typeof(d["yogunluk"]) == TYPE_FLOAT, "yogunluk float " + b)
	# Dönen sözlük paylaşılmaz; değiştirmek sonraki çağrıyı bozmaz.
	var a: Dictionary = Hava.durum(30.0, "ova")
	var kopya := a.duplicate()
	a["tur"] = "bozuk"
	denetle(Hava.durum(30.0, "ova") == kopya, "Sözlük her çağrıda yeni")

func _gecersiz() -> void:
	for s in [NAN, INF, -INF, -0.001, -6.0, -1e9, Hava.AZAMI_SAAT, 1e300]:
		for b in ["ova", "kar"]:
			denetle(_acik_mi(Hava.durum(s, b)), "Geçersiz saat %s %s" % [s, b])
	for b in ["", "Ova", "KAR", "deniz", " ova", "ova ", "çöl", "null"]:
		for s in [0.0, 6.0, 100.0]:
			denetle(_acik_mi(Hava.durum(s, b)), "Geçersiz biyom '%s'" % b)
	# Sınırın hemen altı ve sıfır geçerli.
	denetle(Hava.TURLER.has(Hava.durum(0.0, "dag")["tur"]), "Saat 0 geçerli")
	denetle(Hava.TURLER.has(Hava.durum(-0.0, "dag")["tur"]), "Saat -0 geçerli")
	denetle(Hava.TURLER.has(Hava.durum(8.9e15, "kar")["tur"]), "Büyük geçerli saat")

## Aynı dilim içinde hava sabit; dilim [6k, 6k+6) aralığıdır.
func _dilim_siniri() -> void:
	var degisti := 0
	for b in Hava.BIYOMLAR:
		for k in 400:
			var bas := k * 6.0
			var d0: Dictionary = Hava.durum(bas, b)
			for ic in [0.001, 1.0, 3.0, 5.5, 5.999, 6.0 - 1e-9]:
				denetle(Hava.durum(bas + ic, b) == d0, "Dilim içi sabit %s k=%d +%s" % [b, k, ic])
			if Hava.durum(bas + 6.0, b) != d0:
				degisti += 1
	denetle(degisti > 400 * 8 / 2, "Dilim sınırında hava değişir (%d)" % degisti)

func _biyom_kurallari() -> void:
	for b in Hava.BIYOMLAR:
		for i in ORNEK:
			var d: Dictionary = Hava.durum(i * 6.0 + 2.0, b)
			var t: String = d["tur"]
			var y: float = d["yogunluk"]
			if not Hava.TURLER.has(t):
				denetle(false, "Bilinmeyen tür %s" % t)
				return
			if t == "kar" and not (b == "kar" or b == "dag"):
				denetle(false, "Kar yalnız kar/dag: %s dilim %d" % [b, i])
				return
			if (b == "col" or b == "volkan") and (t == "yagmur" or t == "kar"):
				denetle(false, "Yağışsız biyom %s dilim %d" % [b, i])
				return
			if t == "acik" and y != 0.0:
				denetle(false, "Açıkta yoğunluk 0: %s %f" % [b, y])
				return
			if t != "acik" and (y < 0.4 - 1e-6 or y > 1.0 + 1e-6):
				denetle(false, "Yoğunluk 0.4..1: %s %s %f" % [b, t, y])
				return
		denetle(true, "Biyom kuralları " + b)

## Gözlenen sıklık ağırlıklara ±4 puan yakın; yoğunluk aralığı yayılmış.
func _dagilim() -> void:
	for b in Hava.BIYOMLAR:
		var say := {"acik": 0, "sis": 0, "yagmur": 0, "kar": 0}
		var ymin := 2.0
		var ymax := -1.0
		var ytop := 0.0
		var yn := 0
		for i in ORNEK:
			var d: Dictionary = Hava.durum(i * 6.0, b)
			say[d["tur"]] += 1
			if d["tur"] != "acik":
				ymin = minf(ymin, d["yogunluk"])
				ymax = maxf(ymax, d["yogunluk"])
				ytop += d["yogunluk"]
				yn += 1
		var w: Array = Hava.AGIRLIK[b]
		for j in Hava.TURLER.size():
			var t: String = Hava.TURLER[j]
			var oran: float = 100.0 * int(say[t]) / ORNEK
			denetle(absf(oran - float(w[j])) <= 4.0, "Dağılım %s %s: %.1f%% beklenen %d%%" % [b, t, oran, w[j]])
			if int(w[j]) == 0:
				denetle(say[t] == 0, "Hiç görülmez %s %s" % [b, t])
		denetle(yn > 0 and ymin < 0.45 and ymax > 0.95, "Yoğunluk yayılımı %s [%.2f, %.2f]" % [b, ymin, ymax])
		if yn > 0:
			var ort := ytop / yn
			denetle(ort > 0.65 and ort < 0.75, "Yoğunluk ortalaması %s %.3f" % [b, ort])

func _belirlenimci() -> void:
	for b in Hava.BIYOMLAR:
		for s in [0.0, 6.0, 47.9, 1000.0, 123456.0, 7.77e12]:
			denetle(Hava.durum(s, b) == Hava.durum(s, b), "Belirlenimci %s %s" % [b, s])
	# Biyomlar birbirinin kopyası değil.
	var ayni := 0
	for i in 500:
		if Hava.durum(i * 6.0, "ova")["tur"] == Hava.durum(i * 6.0, "orman")["tur"] \
				and is_equal_approx(Hava.durum(i * 6.0, "ova")["yogunluk"], Hava.durum(i * 6.0, "orman")["yogunluk"]):
			ayni += 1
	denetle(ayni < 400, "Biyomlar bağımsız (%d/500 aynı)" % ayni)

func _global_rng() -> void:
	seed(4242)
	var beklenen := [randi(), randf(), randi_range(0, 1000)]
	seed(4242)
	for b in Hava.BIYOMLAR:
		for i in 300:
			Hava.durum(i * 3.7, b)
	Hava.durum(NAN, "ova")
	Hava.durum(5.0, "yok")
	var gercek := [randi(), randf(), randi_range(0, 1000)]
	denetle(gercek == beklenen, "Global RNG bozulmadı")
