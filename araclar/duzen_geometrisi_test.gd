extends Node
## DuzenGeometrisi saf geometri testi (başsız).

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _hepsi(tur: String, n: int, c: int) -> Array[Vector2]:
	var a: Array[Vector2] = []
	for i in n:
		a.append(DuzenGeometrisi.yuva(tur, i, n, c))
	return a

func _ready() -> void:
	denetle(DuzenGeometrisi.KIMLIKLER == ["cember", "kare", "hilal", "kaplumbaga", "mizrak", "bolme", "sutun"], "Kimlik listesi")
	var sayilar := [1, 2, 3, 4, 5, 7, 8, 9, 16, 17, 33, 50, 100, 150, 200, 250]
	var sutunlar := [1, 2, 3, 5, 10, 20]
	for tur in DuzenGeometrisi.KIMLIKLER:
		for n in sayilar:
			for c in sutunlar:
				var a := _hepsi(tur, n, c)
				var enk := INF
				var ort := Vector2.ZERO
				var tekil := {}
				for i in n:
					var p := a[i]
					denetle(p.is_finite(), "Sonlu %s %d/%d" % [tur, n, c])
					denetle(p == DuzenGeometrisi.yuva(tur, i, n, c), "Deterministik %s" % tur)
					tekil[p] = true
					ort += p
					for j in i:
						enk = minf(enk, p.distance_to(a[j]))
				denetle(tekil.size() == n, "Benzersiz %s %d/%d" % [tur, n, c])
				if n > 1:
					denetle(enk >= DuzenGeometrisi.MIN_ARALIK - 1e-4, "Mesafe %s n=%d c=%d en yakın=%.3f" % [tur, n, c, enk])
				if tur != "bolme" or n % 2 == 0:
					denetle(absf(ort.x / n) < 1e-3, "Yatay denge %s %d/%d" % [tur, n, c])
	# Eksik son sıra: 7 üye 3 sütun, son sıradaki tek yuva ortada
	for tur in ["kaplumbaga", "sutun", "mizrak"]:
		var son := DuzenGeometrisi.yuva(tur, 6, 7, 3)
		var onceki := DuzenGeometrisi.yuva(tur, 5, 7, 3)
		denetle(son.y > onceki.y - 1e-4, "Son sıra arkada %s" % tur)
	denetle(is_zero_approx(DuzenGeometrisi.yuva("kaplumbaga", 6, 7, 3).x), "Eksik sıra ortalı")
	denetle(DuzenGeometrisi.yuva("kaplumbaga", 0, 1, 5) == Vector2.ZERO, "Tek yuva")
	# Türler arası ayrım (n >= 2)
	for n in [2, 3, 5, 8, 17, 50, 100, 250]:
		for c in [1, 2, 4, 10]:
			var kume := {}
			for tur in DuzenGeometrisi.KIMLIKLER:
				var a := _hepsi(tur, n, c)
				kume[tur] = a
			for x in DuzenGeometrisi.KIMLIKLER.size():
				for y in x:
					var t1: String = DuzenGeometrisi.KIMLIKLER[x]
					var t2: String = DuzenGeometrisi.KIMLIKLER[y]
					denetle(kume[t1] != kume[t2], "Ayrım %s/%s n=%d c=%d" % [t1, t2, n, c])
	# Geçersiz girdi
	for tur in DuzenGeometrisi.KIMLIKLER:
		denetle(DuzenGeometrisi.yuva(tur, -1, 10, 3) == Vector2.ZERO, "i<0")
		denetle(DuzenGeometrisi.yuva(tur, 10, 10, 3) == Vector2.ZERO, "i>=toplam")
		denetle(DuzenGeometrisi.yuva(tur, 0, 0, 3) == Vector2.ZERO, "toplam 0")
		denetle(DuzenGeometrisi.yuva(tur, 0, 251, 3) == Vector2.ZERO, "toplam>250")
		denetle(DuzenGeometrisi.yuva(tur, 1, 10, 0) == Vector2.ZERO, "sütun 0")
		denetle(DuzenGeometrisi.yuva(tur, 1, 10, -2) == Vector2.ZERO, "sütun<0")
	denetle(DuzenGeometrisi.yuva("bilinmeyen", 1, 10, 3) == Vector2.ZERO, "Bilinmeyen tür")
	denetle(DuzenGeometrisi.yuva("", 1, 10, 3) == Vector2.ZERO, "Boş tür")
	print("DÜZEN GEOMETRİSİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
