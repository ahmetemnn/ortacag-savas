extends Node

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	for biyom in ["ova", "orman", "bozkir", "col", "kar", "volkan", "kiyi", "dag"]:
		denetle(AraziProfili.akarsu_var(biyom, false, false, false) == AraziProfili.SU_BIYOMLARI.has(biyom), "Biyom")
		denetle(not AraziProfili.akarsu_var(biyom, true, false, false), "Kuşatma korunur")
		denetle(not AraziProfili.akarsu_var(biyom, false, true, false), "Arena korunur")
		denetle(not AraziProfili.akarsu_var(biyom, false, false, true), "Vitrin korunur")
	for tohum in [-97, -2, -1, 0, 1, 44, 9999, 123456789]:
		var kopru := AraziProfili.kopru(tohum)
		denetle(absf(kopru.x) >= 33 and absf(kopru.x) <= 37 and kopru.y == 0.0, "Köprü merkezi")
		for z in range(-46, 47):
			var x := AraziProfili.akarsu_x(tohum, z)
			var d := AraziProfili.yatak(tohum, x, z)
			denetle(is_finite(x) and absf(x) >= 33 and absf(x) <= 37, "Yan akarsu")
			denetle(d <= 0.0 and d >= -AraziProfili.DERINLIK, "Derinlik sınırı")
			denetle(AraziProfili.yatak(tohum, x + 7.0, z) == 0.0 and AraziProfili.yatak(tohum, 0.0, z) == 0.0, "Yatak sınırı ve merkezi cephe")
			denetle(AraziProfili.akarsu_x(tohum, z) == x, "Deterministik")
			var k := AraziProfili.su_kenarlari(tohum, z)
			denetle(k.x <= k.y and k.y - k.x <= 6.001 and is_equal_approx((k.x + k.y) * 0.5, x), "Su şeridi")
		denetle(AraziProfili.yatak(tohum, kopru.x, 0.0) < AraziProfili.SU_YUKSEKLIK, "Su tabanı")
		denetle(AraziProfili.yol_mesafesi(kopru.x, 0.0) < 2.8, "Patika köprüye ulaşır")
		denetle(AraziProfili.yatak(tohum, INF, 0.0) == 0.0, "Bozuk girdi")
	denetle(AraziProfili.akarsu_x(44, 0) != AraziProfili.akarsu_x(45, 0), "Farklı tohum")
	denetle(AraziProfili.sefer_tohumu(Vector2(1, 2), "ova") == AraziProfili.sefer_tohumu(Vector2(4, 4), "ova"), "Aynı kampanya hücresi")
	denetle(AraziProfili.sefer_tohumu(Vector2(1, 2), "ova") != AraziProfili.sefer_tohumu(Vector2(6, 2), "ova"), "Farklı kampanya hücresi")
	denetle(AraziProfili.sefer_tohumu(Vector2(INF, 0), "ova") == 7, "Geçersiz kampanya konumu")
	print("ARAZİ PROFİLİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
