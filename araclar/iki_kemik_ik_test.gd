extends Node
## OC-0041 · İki kemik ters kinematik geometrisi başsız testi.
##
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless araclar/iki_kemik_ik_test.tscn

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func yakin(a: Vector3, b: Vector3, e: float = 1.0e-4) -> bool:
	return a.distance_to(b) <= e

func uzunluk_ok(k: Vector3, o: Vector3, u: Vector3, r: Dictionary, e: float = 1.0e-4) -> bool:
	return absf(k.distance_to(r["orta"]) - k.distance_to(o)) <= e \
		and absf(r["orta"].distance_to(r["uc"]) - o.distance_to(u)) <= e

func _ready() -> void:
	var neredeyse_zit := Vector3(0.0008, 0.0, -1.0).normalized()
	var q := IkiKemikIK._en_kisa(Vector3.BACK, neredeyse_zit)
	denetle((q * Vector3.BACK).distance_to(neredeyse_zit) < 0.00001, "Zıt yöne yakın dönüş açısı korunur")
	var k := Vector3.ZERO
	var o := Vector3(0, 0, 1)      # kol: 1 + 1, hafif kıvrık
	var u := Vector3(0, 1, 1)
	var h := Vector3(1.2, 0.5, 0.8)
	var kut := Vector3(0, 0, 3)

	# 1. Erişilebilir hedef: uç hedefe oturur, uzunluklar korunur.
	var r := IkiKemikIK.coz(k, o, u, h, kut)
	denetle(r["ok"] and r["eristi"], "erişilebilir hedef")
	denetle(yakin(r["uc"], h), "uç hedefte")
	denetle(uzunluk_ok(k, o, u, r), "iki kemik uzunluğu")

	# 2. Erişilemeyen hedef: max erişime sınırlanır, hedef yönünde.
	var uzak := Vector3(0, 0, 10)
	r = IkiKemikIK.coz(k, Vector3(0, 0.5, 0.5), Vector3(0, 0, 1), uzak, Vector3(0, 1, 0))
	denetle(r["ok"] and not r["eristi"], "erişilemeyen hedef işareti")
	var k2 := Vector3.ZERO
	var o2 := Vector3(0, 0.5, 0.5)
	var u2 := Vector3(0, 0, 1.2)
	var l_top := o2.length() + o2.distance_to(u2)
	r = IkiKemikIK.coz(k2, o2, u2, uzak, Vector3(0, 1, 0))
	denetle(absf(r["uc"].length() - l_top) < 1e-3, "max erişim")
	denetle(r["uc"].normalized().dot(Vector3.BACK) > 0.9999, "max erişim yönü")
	denetle(uzunluk_ok(k2, o2, u2, r), "max erişimde uzunluk")

	# 3. Min erişim (hedef köke çok yakın, kısa kemik farkı).
	var o3 := Vector3(0, 0, 2)
	var u3 := Vector3(0, 0, 3)     # l1=2, l2=1 → min=1
	r = IkiKemikIK.coz(Vector3.ZERO, o3, u3, Vector3(0.1, 0, 0), Vector3(0, 1, 0))
	denetle(r["ok"] and not r["eristi"], "min erişim işareti")
	denetle(absf(r["uc"].length() - 1.0) < 1e-3, "min erişim")
	denetle(uzunluk_ok(Vector3.ZERO, o3, u3, r), "min erişimde uzunluk")

	# 4. Kutup seçimi: aynı hedef, zıt kutup → orta zıt tarafa bükülür; düzlem kutuptan geçer.
	var ra := IkiKemikIK.coz(k, o, u, h, Vector3(0, 5, 0))
	var rb := IkiKemikIK.coz(k, o, u, h, Vector3(0, -5, 0))
	denetle(ra["orta"].y > rb["orta"].y, "kutup yönü")
	denetle(yakin(ra["uc"], rb["uc"]), "kutup uç değiştirmez")
	var ekseni := h.normalized()
	var dik_a: Vector3 = (ra["orta"] - ekseni * ra["orta"].dot(ekseni)).normalized()
	var dik_p := (Vector3(0, 5, 0) - ekseni * Vector3(0, 5, 0).dot(ekseni)).normalized()
	denetle(dik_a.dot(dik_p) > 0.9999, "orta kutup düzleminde")

	# 5. Ağırlık.
	var r0 := IkiKemikIK.coz(k, o, u, h, kut, 0.0)
	denetle(r0["ok"] and r0["orta"] == o and r0["uc"] == u, "ağırlık 0 kesin özgün poz")
	denetle(r0["kok_donus"] == Quaternion.IDENTITY and r0["orta_donus"] == Quaternion.IDENTITY, "ağırlık 0 birim dönüş")
	var rh := IkiKemikIK.coz(k, o, u, h, kut, 0.5)
	denetle(yakin(rh["uc"], u.lerp(h, 0.5)), "ağırlık 0.5 yarı yol")
	denetle(uzunluk_ok(k, o, u, rh), "ağırlıkta uzunluk")
	var r1 := IkiKemikIK.coz(k, o, u, h, kut, 7.0)
	denetle(yakin(r1["uc"], h), "ağırlık >1 kırpılır")
	var rn := IkiKemikIK.coz(k, o, u, h, kut, -3.0)
	denetle(rn["orta"] == o and rn["uc"] == u, "ağırlık <0 → özgün poz")
	for bozuk in [NAN, INF, -INF]:
		var rb2 := IkiKemikIK.coz(k, o, u, h, kut, bozuk)
		denetle(not rb2["ok"] and rb2["orta"] == o and rb2["uc"] == u, "bozuk ağırlık yedek %s" % bozuk)

	# 6. Doğrusal dizi: deterministik yedek düzlem, kutup çakışık da olsa.
	var dd := Vector3(0, 0, 1)
	var dl := Vector3(0, 0, 2)
	var s1 := IkiKemikIK.coz(k, dd, dl, Vector3(1, 0, 1), Vector3(0, 0, 5))
	var s2 := IkiKemikIK.coz(k, dd, dl, Vector3(1, 0, 1), Vector3(0, 0, 5))
	denetle(s1["ok"] and s1["orta"] == s2["orta"] and s1["uc"] == s2["uc"], "doğrusal yedek deterministik")
	denetle(uzunluk_ok(k, dd, dl, s1) and yakin(s1["uc"], Vector3(1, 0, 1)), "doğrusal yedek geçerli")
	# Kutup, hedef ekseninde (zıt yön dahil) → yine geçerli.
	var s3 := IkiKemikIK.coz(k, dd, dl, Vector3(0, 1, 1), Vector3(0, -4, -4))
	denetle(s3["ok"] and uzunluk_ok(k, dd, dl, s3) and yakin(s3["uc"], Vector3(0, 1, 1)), "kutup eksende zıt yön")

	# 7. Sıfır uzunluk ve çakışık hedef.
	var z1 := IkiKemikIK.coz(k, k, Vector3(0, 0, 1), Vector3(1, 0, 0), kut)
	denetle(z1["ok"] and z1["orta"].length() < 1e-5 and absf(z1["uc"].length() - 1.0) < 1e-4, "kök-orta sıfır uzunluk")
	var z2 := IkiKemikIK.coz(k, k, k, Vector3(1, 2, 3), kut)
	denetle(z2["ok"] and z2["orta"] == k and z2["uc"].length() < 1e-5, "iki kemik sıfır uzunluk")
	var z3 := IkiKemikIK.coz(k, o, u, k, kut)
	denetle(z3["ok"] and uzunluk_ok(k, o, u, z3), "hedef köke çakışık")
	var esit := IkiKemikIK.coz(k, Vector3(0, 1, 0), Vector3(0, 1, 1), k, kut)
	denetle(esit["ok"] and uzunluk_ok(k, Vector3(0, 1, 0), Vector3(0, 1, 1), esit), "esit uzunlukta sıfır mesafe")

	# 8. NaN / INF girdi: güvenli yedek, çökme yok.
	var kotu := [Vector3(NAN, 0, 0), Vector3(0, INF, 0), Vector3(0, 0, -INF)]
	for v in kotu:
		for deney in [IkiKemikIK.coz(v, o, u, h, kut), IkiKemikIK.coz(k, v, u, h, kut), IkiKemikIK.coz(k, o, v, h, kut), IkiKemikIK.coz(k, o, u, v, kut)]:
			denetle(not deney["ok"] and _sonlu(deney["orta"]) and _sonlu(deney["uc"]), "NaN/INF yedek")
	var rk := IkiKemikIK.coz(k, o, u, h, Vector3(NAN, 0, 0))
	denetle(rk["ok"] and yakin(rk["uc"], h) and uzunluk_ok(k, o, u, rk), "bozuk kutup: mevcut büküme düşer")

	# 9. Quaternion yönü ve normalizasyon.
	r = IkiKemikIK.coz(k, o, u, h, kut)
	denetle(yakin(r["kok_donus"] * (o - k).normalized(), (r["orta"] - k).normalized()), "kök dönüş yönü")
	denetle(yakin(r["orta_donus"] * (u - o).normalized(), (r["uc"] - r["orta"]).normalized()), "orta dönüş yönü")
	denetle(absf(r["kok_donus"].length() - 1.0) < 1e-5 and absf(r["orta_donus"].length() - 1.0) < 1e-5, "birim quaternion")
	# Zıt yön: kök segmenti tam tersine döner.
	var zt := IkiKemikIK.coz(k, Vector3(0, 0, 1), Vector3(0, 0, 2), Vector3(0, 0, -2), Vector3(0, 1, 0))
	denetle(yakin(zt["kok_donus"] * Vector3(0, 0, 1), Vector3(0, 0, -1)) and absf(zt["kok_donus"].length() - 1.0) < 1e-5, "zıt yön kök dönüşü")
	denetle(not is_nan(zt["kok_donus"].x), "zıt yön NaN yok")

	# 10. Simetri: x aynalaması sonuçları aynalar.
	var ayna := Vector3(-1, 1, 1)
	var sol := IkiKemikIK.coz(k, o + Vector3(0.3, 0, 0), u + Vector3(0.3, 0, 0), h, kut)
	var sag := IkiKemikIK.coz(k, (o + Vector3(0.3, 0, 0)) * ayna, (u + Vector3(0.3, 0, 0)) * ayna, h * ayna, kut * ayna)
	denetle(yakin(sol["orta"] * ayna, sag["orta"]) and yakin(sol["uc"] * ayna, sag["uc"]), "ayna simetrisi")

	# 11. Bacak (aşağı doğru zincir, diz öne) ve çoklu düzlemler.
	var kalca := Vector3(0, 1, 0)
	var diz := Vector3(0, 0.5, 0.1)
	var ayak := Vector3(0, 0, 0)
	var rb3 := IkiKemikIK.coz(kalca, diz, ayak, Vector3(0.1, 0.2, 0.4), Vector3(0, 0.6, 2))
	denetle(rb3["ok"] and rb3["eristi"] and uzunluk_ok(kalca, diz, ayak, rb3), "bacak")
	denetle(rb3["orta"].z > rb3["uc"].z * 0.0, "diz kutup tarafında")
	for eks in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 1, 1), Vector3(-1, 2, -3)]:
		var e := (eks as Vector3).normalized()
		var rr := IkiKemikIK.coz(k, e * 0.5 + _dik_bul(e) * 0.3, e * 1.4, e * 1.1 + _dik_bul(e) * 0.2, _dik_bul(e) * 3.0)
		denetle(rr["ok"] and rr["eristi"], "düzlem erişim %s" % eks)

	# 12. Mutasyon yok.
	var gk := Vector3(1, 2, 3); var go := Vector3(1, 2, 4); var gu := Vector3(1, 3, 4)
	var gh := Vector3(2, 2, 2); var gp := Vector3(0, 9, 0)
	IkiKemikIK.coz(gk, go, gu, gh, gp, 0.7)
	denetle(gk == Vector3(1, 2, 3) and go == Vector3(1, 2, 4) and gu == Vector3(1, 3, 4) and gh == Vector3(2, 2, 2) and gp == Vector3(0, 9, 0), "girdi değişmez")

	# 13. 1000 tohumlu örnek: değişmezler + deterministik tekrar.
	var rng := RandomNumberGenerator.new()
	var imza := _toplu(rng)
	var imza2 := _toplu(rng)
	denetle(imza == imza2, "1000 örnek deterministik")

	print("iki_kemik_ik_test: %d denetim, %d hata" % [sayi, hata])
	get_tree().quit(1 if hata > 0 else 0)


func _toplu(rng: RandomNumberGenerator) -> String:
	var imza := 0.0
	for i in 1000:
		rng.seed = 1000 + i
		var kk := _rv(rng, 3.0)
		var oo := kk + _rv(rng, 2.0)
		var uu := oo + _rv(rng, 2.0)
		var hh := kk + _rv(rng, 6.0)
		var pp := kk + _rv(rng, 4.0)
		var ww := rng.randf()
		var rs := IkiKemikIK.coz(kk, oo, uu, hh, pp, ww)
		var iyi: bool = rs["ok"] and _sonlu(rs["orta"]) and _sonlu(rs["uc"]) and uzunluk_ok(kk, oo, uu, rs, 1.0e-3)
		var tg := uu.lerp(hh, ww)
		var kok_l := kk.distance_to(oo)
		var uc_l := oo.distance_to(uu)
		var ulas: bool = tg.distance_to(kk) <= kok_l + uc_l - 1.0e-3 and tg.distance_to(kk) >= absf(kok_l - uc_l) + 1.0e-3
		if ulas and not (rs["uc"] as Vector3).is_equal_approx(tg):
			if rs["uc"].distance_to(tg) > 1.0e-3:
				iyi = false
		if kk.distance_to(oo) > 1.0e-3 and kk.distance_to(rs["orta"]) > 1.0e-3 and oo.distance_to(rs["orta"]) > 0.0:
			var q: Quaternion = rs["kok_donus"]
			if absf(q.length() - 1.0) > 1.0e-4:
				iyi = false
			if (q * (oo - kk).normalized()).distance_to((rs["orta"] - kk).normalized()) > 1.0e-3:
				iyi = false
		denetle(iyi, "örnek %d" % i)
		imza += rs["uc"].x * 1.3 + rs["orta"].y * 0.7 + rs["orta_donus"].w
	return "%.6f" % imza

func _rv(rng: RandomNumberGenerator, a: float) -> Vector3:
	return Vector3(rng.randf_range(-a, a), rng.randf_range(-a, a), rng.randf_range(-a, a))

func _sonlu(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)

func _dik_bul(e: Vector3) -> Vector3:
	var ax := Vector3.UP if absf(e.y) < 0.9 else Vector3.RIGHT
	return e.cross(ax).normalized()
