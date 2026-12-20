extends Node
## godot --headless res://araclar/silah_dengesi_test.tscn
## Silah dengesi: sınırlar, nötr değer, geçersiz girdi, mesafe ve hız monotonluğu,
## sınıf sıralaması, belirlenimcilik ve global RNG'nin korunması.
const SD := preload("res://kod/dovus/silah_dengesi.gd")
const SINIFLAR := ["kilic", "balta", "mizrak", "iki_elli", "topuz"]
const EPS := 1e-9
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_hareket()
	_notr()
	_sinirlar()
	_gecersiz()
	_mesafe_monoton()
	_hiz_monoton()
	_siniflar()
	_ornekler()
	_belirlenimci()
	_global_rng()
	_tablo()
	print("SILAH_DENGESI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _hareket() -> void:
	for s in SINIFLAR:
		var h := SD.hareket_carpani(s)
		denetle(h >= SD.HAREKET_EN_AZ and h <= SD.HAREKET_EN_COK, "Hareket sınırı %s → %s" % [s, h])
	denetle(is_equal_approx(SD.hareket_carpani("kilic"), 1.1), "Kılıç hareketi 1.1")
	denetle(is_equal_approx(SD.hareket_carpani("mizrak"), 1.0), "Mızrak hareketi 1.0")
	denetle(is_equal_approx(SD.hareket_carpani("balta"), 0.9), "Balta hareketi 0.9")
	denetle(is_equal_approx(SD.hareket_carpani("iki_elli"), 0.75), "İki elli hareketi 0.75")
	for s in ["", "yay", "KILIC", "kılıç", "kalkan"]:
		denetle(SD.hareket_carpani(s) == 1.0, "Bilinmeyen hareket %s" % s)
	# Ağır silah daha yavaş.
	denetle(SD.hareket_carpani("iki_elli") < SD.hareket_carpani("balta"), "İki elli < balta")
	denetle(SD.hareket_carpani("balta") < SD.hareket_carpani("mizrak"), "Balta < mızrak")
	denetle(SD.hareket_carpani("mizrak") < SD.hareket_carpani("kilic"), "Mızrak < kılıç")

func _notr() -> void:
	for s in SINIFLAR:
		var esik: float = SD.SINIFLAR[s].esik
		for menzil in [0.8, 1.6, 2.5]:
			for oran in [esik, (esik + 1.0) * 0.5, 1.0, 1.4]:
				for durt in [false, true]:
					var r := SD.hasar_carpani(s, oran * menzil, menzil, 0.0, durt)
					denetle(absf(r - 1.0) < 1e-6, "Nötr %s oran=%s durt=%s → %s" % [s, oran, durt, r])

func _sinirlar() -> void:
	var en_az := 10.0
	var en_cok := 0.0
	for s in SINIFLAR:
		for durt in [false, true]:
			for i in 41:
				var oran := i * 0.05
				for j in 81:
					var hiz := -10.0 + j * 0.25
					var r := SD.hasar_carpani(s, oran * 2.0, 2.0, hiz, durt)
					en_az = minf(en_az, r)
					en_cok = maxf(en_cok, r)
					if r < SD.HASAR_EN_AZ - EPS or r > SD.HASAR_EN_COK + EPS:
						denetle(false, "Hasar sınırı %s oran=%s hız=%s → %s" % [s, oran, hiz, r])
	denetle(en_az >= 0.65 - EPS, "Taramada en az ≥ 0.65 (%s)" % en_az)
	denetle(en_cok <= 1.15 + EPS, "Taramada en çok ≤ 1.15 (%s)" % en_cok)
	# Uçlar gerçekten ulaşılır.
	denetle(is_equal_approx(SD.hasar_carpani("mizrak", 0.0, 2.0, -5.0, true), 0.65), "Alt sınır ulaşılır")
	denetle(is_equal_approx(SD.hasar_carpani("mizrak", 2.0, 2.0, 1.6, true), 1.15), "Üst sınır ulaşılır")
	# Aşırı değerler.
	for s in SINIFLAR:
		for hiz in [-1e300, -1e9, 1e9, 1e300]:
			for m in [0.0, 1e-300, 1e300]:
				var r := SD.hasar_carpani(s, m, 2.0, hiz, true)
				denetle(r >= 0.65 - EPS and r <= 1.15 + EPS, "Aşırı %s m=%s hız=%s → %s" % [s, m, hiz, r])

func _gecersiz() -> void:
	var gecersiz := [
		["kilic", NAN, 2.0, 0.0], ["kilic", 1.0, NAN, 0.0], ["kilic", 1.0, 2.0, NAN],
		["mizrak", INF, 2.0, 0.0], ["mizrak", 0.1, INF, 1.6], ["mizrak", 0.1, 2.0, INF],
		["mizrak", 0.1, 2.0, -INF], ["balta", -0.1, 2.0, 1.0], ["balta", 0.1, 0.0, 1.0],
		["iki_elli", 0.1, -2.0, 1.0], ["iki_elli", 0.0, 0.0, 0.0],
		["", 0.1, 2.0, 1.0], ["yay", 0.0, 2.0, 1.0], ["MIZRAK", 0.0, 2.0, 1.6],
		["kılıç", 0.0, 2.0, 1.0],
	]
	for g in gecersiz:
		for durt in [false, true]:
			var r := SD.hasar_carpani(g[0], g[1], g[2], g[3], durt)
			denetle(r == 1.0, "Geçersiz %s durt=%s → %s" % [g, durt, r])

func _mesafe_monoton() -> void:
	for s in SINIFLAR:
		for durt in [false, true]:
			for hiz in [-3.0, -0.5, 0.0, 0.7, 1.4, 3.0, 8.0]:
				var onceki := -1.0
				for i in 121:
					var r := SD.hasar_carpani(s, i * 0.025, 2.0, hiz, durt)
					if r < onceki - EPS:
						denetle(false, "Mesafe monoton değil %s durt=%s hız=%s i=%d" % [s, durt, hiz, i])
					onceki = r
				denetle(true, "Mesafe monoton %s durt=%s hız=%s" % [s, durt, hiz])

## Hız: kontrollü hıza dek azalmaz, sonra artmaz; 3× kontrollü üstü ve 0 nötr.
func _hiz_monoton() -> void:
	for s in SINIFLAR:
		var k: float = SD.SINIFLAR[s].kontrollu
		for durt in [false, true]:
			var onceki := -1.0
			var onceki_hiz := -INF
			var tepe := SD.hasar_carpani(s, 2.0, 2.0, k, durt)
			for i in 201:
				var hiz := -2.0 * k + i * (5.0 * k / 200.0)
				var r := SD.hasar_carpani(s, 2.0, 2.0, hiz, durt)
				if hiz <= k and r < onceki - EPS:
					denetle(false, "Hız artan kolda düştü %s hız=%s" % [s, hiz])
				if onceki_hiz >= k and r > onceki + EPS:
					denetle(false, "Hız azalan kolda arttı %s hız=%s" % [s, hiz])
				if r > tepe + EPS:
					denetle(false, "Tepe aşıldı %s hız=%s" % [s, hiz])
				onceki = r
				onceki_hiz = hiz
			denetle(tepe > 1.0, "Kontrollü yaklaşma bonusu %s durt=%s → %s" % [s, durt, tepe])
			denetle(is_equal_approx(SD.hasar_carpani(s, 2.0, 2.0, 3.0 * k, durt), 1.0), "Denetimsiz koşu nötr %s" % s)
			denetle(is_equal_approx(SD.hasar_carpani(s, 2.0, 2.0, 50.0, durt), 1.0), "Çok hızlı nötr %s" % s)
			denetle(is_equal_approx(SD.hasar_carpani(s, 2.0, 2.0, -k, durt), 0.9), "Geri çekilme 0.9 %s" % s)
			denetle(is_equal_approx(SD.hasar_carpani(s, 2.0, 2.0, -50.0, durt), 0.9), "Geri çekilme tabanı %s" % s)

func _siniflar() -> void:
	# Çok yakında uzun silah dezavantajı (oran 0.1, nötr hız).
	for durt in [false, true]:
		var k := SD.hasar_carpani("kilic", 0.2, 2.0, 0.0, durt)
		var b := SD.hasar_carpani("balta", 0.2, 2.0, 0.0, durt)
		var i := SD.hasar_carpani("iki_elli", 0.2, 2.0, 0.0, durt)
		var m := SD.hasar_carpani("mizrak", 0.2, 2.0, 0.0, durt)
		denetle(m < i, "Yakında mızrak < iki elli durt=%s (%s, %s)" % [durt, m, i])
		denetle(i < b, "Yakında iki elli < balta durt=%s (%s, %s)" % [durt, i, b])
		denetle(b < k, "Yakında balta < kılıç durt=%s (%s, %s)" % [durt, b, k])
	# Mızrak dürtüşü kontrollü yaklaşmada en yüksek; kesmede kazanç küçük.
	var md := SD.hasar_carpani("mizrak", 2.0, 2.0, 1.6, true)
	var mk := SD.hasar_carpani("mizrak", 2.0, 2.0, 1.6, false)
	denetle(md > mk, "Mızrak dürtüşü > mızrak kesme")
	for s in ["kilic", "balta", "iki_elli"]:
		var k: float = SD.SINIFLAR[s].kontrollu
		denetle(SD.hasar_carpani(s, 2.0, 2.0, k, true) < md, "Mızrak dürtüşü en yüksek (%s)" % s)
	# Ağır kesme silahı kesmede dürtüşten çok kazanır.
	denetle(SD.hasar_carpani("iki_elli", 2.0, 2.0, 1.0, false) > SD.hasar_carpani("iki_elli", 2.0, 2.0, 1.0, true), "İki elli kesme > dürtme")
	denetle(SD.hasar_carpani("balta", 2.0, 2.0, 1.2, false) > SD.hasar_carpani("balta", 2.0, 2.0, 1.2, true), "Balta kesme > dürtme")
	# Mızrak yakında dürtüşte kesmeden çok kaybeder.
	denetle(SD.hasar_carpani("mizrak", 0.0, 2.0, 0.0, true) < SD.hasar_carpani("mizrak", 0.0, 2.0, 0.0, false), "Mızrak yakın dürtme < kesme")

func _ornekler() -> void:
	var ornek := [
		["kilic", 0.0, 0.0, false, 0.9], ["kilic", 0.0, 0.0, true, 0.92],
		["balta", 0.0, 0.0, false, 0.85], ["balta", 0.0, 0.0, true, 0.8],
		["mizrak", 0.0, 0.0, false, 0.75], ["mizrak", 0.0, 0.0, true, 0.65],
		["iki_elli", 0.0, 0.0, false, 0.8], ["iki_elli", 0.0, 0.0, true, 0.75],
		["mizrak", 0.65, 0.0, true, 0.825], # oran yarı eşik (0.325)
		["kilic", 2.0, 0.7, false, 1.025], # yarı kontrollü hız
		["mizrak", 2.0, 3.2, true, 1.075], # kontrollü..sınır ortası
		["iki_elli", 2.0, 1.0, false, 1.12],
		["mizrak", 0.0, 1.6, true, 0.7475], # 0.65 × 1.15
	]
	for o in ornek:
		var r := SD.hasar_carpani(o[0], o[1], 2.0, o[2], o[3])
		denetle(absf(r - o[4]) < 1e-9, "Örnek %s → %s (beklenen %s)" % [o, r, o[4]])

func _belirlenimci() -> void:
	for s in SINIFLAR:
		var a := SD.hasar_carpani(s, 0.37, 2.0, 1.13, true)
		for _i in 50:
			if SD.hasar_carpani(s, 0.37, 2.0, 1.13, true) != a:
				denetle(false, "Belirlenimci değil %s" % s)
				break
		denetle(true, "Belirlenimci %s" % s)

func _global_rng() -> void:
	seed(12345)
	var beklenen := randi()
	seed(12345)
	for s in SINIFLAR:
		SD.hareket_carpani(s)
		SD.hasar_carpani(s, 0.3, 2.0, 1.0, false)
	denetle(randi() == beklenen, "Global RNG korunur")

## Teslim için değer tablosu (menzil 2.0).
func _tablo() -> void:
	print("sinif     hareket | oran0 kes/durt | oran.25 kes/durt | kontrollu kes/durt | geri")
	for s in SINIFLAR:
		var k: float = SD.SINIFLAR[s].kontrollu
		print("%-9s %.2f    | %.3f/%.3f    | %.3f/%.3f      | %.2f %.3f/%.3f    | %.3f" % [
			s, SD.hareket_carpani(s),
			SD.hasar_carpani(s, 0.0, 2.0, 0.0, false), SD.hasar_carpani(s, 0.0, 2.0, 0.0, true),
			SD.hasar_carpani(s, 0.5, 2.0, 0.0, false), SD.hasar_carpani(s, 0.5, 2.0, 0.0, true),
			k, SD.hasar_carpani(s, 2.0, 2.0, k, false), SD.hasar_carpani(s, 2.0, 2.0, k, true),
			SD.hasar_carpani(s, 2.0, 2.0, -k, false)])
