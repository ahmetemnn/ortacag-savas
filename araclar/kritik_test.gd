extends Node
## godot --headless res://araclar/kritik_test.tscn
## Kritik vuruş çarpanı: eşik sınırları, geçersiz girdi, sekiz avantaj kombinasyonu,
## dönüş kümesi, belirlenimcilik ve global RNG'nin korunması.
const Kritik := preload("res://kod/dovus/kritik.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_kombinasyonlar()
	_guc_siniri()
	_dayaniklilik_siniri()
	_gecersiz()
	_donus_kumesi()
	_belirlenimci()
	_global_rng()
	print("KRITIK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

## Avantaj sayısına göre beklenen çarpan.
func _beklenen(k: bool, a: bool, c: bool) -> float:
	var n := int(k) + int(a) + int(c)
	return 1.3 if n == 3 else (1.2 if n == 2 else 1.0)

## Pozitif x'in bir ULP aşağı (yon=-1) veya yukarı (yon=1) komşusu.
func _komsu(x: float, yon: int) -> float:
	var b := PackedFloat64Array([x]).to_byte_array()
	var bit := b.decode_s64(0) + yon
	b.encode_s64(0, bit)
	return b.decode_double(0)

func _esit(x: float, y: float) -> bool:
	return is_equal_approx(x, y)

func _kombinasyonlar() -> void:
	for maske in 8:
		var k := bool(maske & 1)
		var a := bool(maske & 2)
		var c := bool(maske & 4)
		for g in [0.9, 0.95, 1.0]:
			for d in [15.0, 50.0, 100.0]:
				var r := Kritik.carpan(g, d, k, a, c)
				denetle(_esit(r, _beklenen(k, a, c)), "Kombinasyon %d g=%s d=%s → %s" % [maske, g, d, r])
	# Açık yazılmış örnekler.
	denetle(_esit(Kritik.carpan(1.0, 100.0, false, false, false), 1.0), "Avantajsız 1.0")
	denetle(_esit(Kritik.carpan(1.0, 100.0, true, false, false), 1.0), "Yalnız karşı 1.0")
	denetle(_esit(Kritik.carpan(1.0, 100.0, false, true, false), 1.0), "Yalnız arkadan 1.0")
	denetle(_esit(Kritik.carpan(1.0, 100.0, false, false, true), 1.0), "Yalnız açık 1.0")
	denetle(_esit(Kritik.carpan(1.0, 100.0, true, true, false), 1.2), "Karşı+arkadan 1.2")
	denetle(_esit(Kritik.carpan(1.0, 100.0, true, false, true), 1.2), "Karşı+açık 1.2")
	denetle(_esit(Kritik.carpan(1.0, 100.0, false, true, true), 1.2), "Arkadan+açık 1.2")
	denetle(_esit(Kritik.carpan(1.0, 100.0, true, true, true), 1.3), "Üçü 1.3")

func _guc_siniri() -> void:
	var alt := _komsu(0.9, -1)
	for maske in 8:
		var k := bool(maske & 1)
		var a := bool(maske & 2)
		var c := bool(maske & 4)
		denetle(_esit(Kritik.carpan(0.9, 100.0, k, a, c), _beklenen(k, a, c)), "Güç 0.9 dahil %d" % maske)
		denetle(_esit(Kritik.carpan(alt, 100.0, k, a, c), 1.0), "Güç 0.9 altı %d" % maske)
		for g in [0.0, -0.0, 0.5, 0.6, 0.7, 0.89, 0.8999]:
			denetle(_esit(Kritik.carpan(g, 100.0, k, a, c), 1.0), "Düşük güç %s %d" % [g, maske])
	# Savasci'daki yorgun vuruş (1.0 × 0.7) hiçbir zaman kritik olmaz.
	denetle(_esit(Kritik.carpan(1.0 * 0.7, 100.0, true, true, true), 1.0), "Yorgun vuruş kritik değil")
	# Tam güç sınırı dahil, üstü geçersiz.
	denetle(_esit(Kritik.carpan(1.0, 100.0, true, true, true), 1.3), "Güç 1.0 dahil")
	denetle(_esit(Kritik.carpan(_komsu(1.0, 1), 100.0, true, true, true), 1.0), "Güç 1.0 üstü")

func _dayaniklilik_siniri() -> void:
	var alt := _komsu(15.0, -1)
	for maske in 8:
		var k := bool(maske & 1)
		var a := bool(maske & 2)
		var c := bool(maske & 4)
		denetle(_esit(Kritik.carpan(1.0, 15.0, k, a, c), _beklenen(k, a, c)), "Dayanıklılık 15 dahil %d" % maske)
		denetle(_esit(Kritik.carpan(1.0, alt, k, a, c), 1.0), "Dayanıklılık 15 altı %d" % maske)
		for d in [0.0, -0.0, 1.0, 7.0, 14.0, 14.999]:
			denetle(_esit(Kritik.carpan(1.0, d, k, a, c), 1.0), "Düşük dayanıklılık %s %d" % [d, maske])
	# Büyük ama sonlu dayanıklılık geçerli.
	denetle(_esit(Kritik.carpan(0.95, 1e9, true, true, false), 1.2), "Büyük dayanıklılık geçerli")

func _gecersiz() -> void:
	var bozuk := [NAN, INF, -INF]
	for maske in 8:
		var k := bool(maske & 1)
		var a := bool(maske & 2)
		var c := bool(maske & 4)
		for x in bozuk:
			denetle(_esit(Kritik.carpan(x, 100.0, k, a, c), 1.0), "Geçersiz güç %s %d" % [x, maske])
			denetle(_esit(Kritik.carpan(1.0, x, k, a, c), 1.0), "Geçersiz dayanıklılık %s %d" % [x, maske])
			for y in bozuk:
				denetle(_esit(Kritik.carpan(x, y, k, a, c), 1.0), "İkisi geçersiz %s %s %d" % [x, y, maske])
		for g in [-1.0, -0.9, 1.5, 2.0, 1e9]:
			denetle(_esit(Kritik.carpan(g, 100.0, k, a, c), 1.0), "Aralık dışı güç %s %d" % [g, maske])
		for d in [-1.0, -100.0, -1e9]:
			denetle(_esit(Kritik.carpan(1.0, d, k, a, c), 1.0), "Negatif dayanıklılık %s %d" % [d, maske])

## Her girdi için dönüş float ve yalnız {1.0, 1.2, 1.3}.
func _donus_kumesi() -> void:
	var gucler := [-1.0, 0.0, 0.5, 0.89, 0.9, 0.93, 1.0, 1.1, NAN, INF]
	var dayaniklar := [-5.0, 0.0, 14.9, 15.0, 15.1, 60.0, 100.0, NAN, -INF]
	for g in gucler:
		for d in dayaniklar:
			for maske in 8:
				var r: Variant = Kritik.carpan(g, d, bool(maske & 1), bool(maske & 2), bool(maske & 4))
				denetle(typeof(r) == TYPE_FLOAT, "Dönüş float %s %s" % [g, d])
				denetle(_esit(r, 1.0) or _esit(r, 1.2) or _esit(r, 1.3), "Dönüş kümesi %s %s %d → %s" % [g, d, maske, r])

func _belirlenimci() -> void:
	for i in 200:
		var g := 0.85 + 0.001 * i
		var d := 10.0 + 0.05 * i
		var m := i % 8
		var r1 := Kritik.carpan(g, d, bool(m & 1), bool(m & 2), bool(m & 4))
		var r2 := Kritik.carpan(g, d, bool(m & 1), bool(m & 2), bool(m & 4))
		denetle(r1 == r2, "Belirlenimci %d" % i)

## Çağrılar global RNG durumunu değiştirmez.
func _global_rng() -> void:
	seed(12345)
	var beklenen := randi()
	seed(12345)
	for i in 500:
		Kritik.carpan(0.9 + 0.0002 * i, 15.0 + i, bool(i & 1), bool(i & 2), bool(i & 4))
	denetle(randi() == beklenen, "Global RNG korunuyor")
