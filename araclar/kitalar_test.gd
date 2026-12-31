extends Node

var hata := 0

func denetle(ok: bool, mesaj: String) -> void:
	if not ok:
		hata += 1
		printerr(mesaj)

func _ready() -> void:
	var k := Kampanya
	var t := Time.get_ticks_msec()
	k.yeni_oyun("tuccar", 0, false)
	print("Kurulum ms ", Time.get_ticks_msec() - t)
	for turler in [["sehir"], ["sehir", "kale"]]:
		var mesafeler: Array[float] = []
		for a in k.yerlesimler:
			if a.tur not in turler:
				continue
			var yakin := INF
			for b in k.yerlesimler:
				if b.tur in turler and a.ad != b.ad:
					yakin = minf(yakin, a.konum.distance_to(b.konum))
			mesafeler.append(yakin)
		mesafeler.sort()
		print(turler, " adet ", mesafeler.size(), " en az ", mesafeler.min(), " ortalama ", mesafeler.reduce(func(a,b): return a+b, 0.0) / mesafeler.size())
		var sehir: bool = turler.size() == 1
		denetle(mesafeler.size() == (32 if sehir else 80), "Surlu yer sayısı")
		denetle(mesafeler.min() >= (140.0 if sehir else 75.0), "Surlu yerler çok yakın")
	denetle(k.yerlesimler.size() == 215, "Yerleşim sayısı")
	var ilk: Vector2 = k.yerlesimler[0].konum
	for y in k.yerlesimler:
		var p := k.kapi_onu(y)
		denetle(k.bagli_mi(p) and k.gecilir_mi(p), "Bağlantısız kapı " + y.ad)
		var yol := k.yol_bul(ilk, p)
		denetle(not yol.is_empty() and yol[-1].is_equal_approx(p), "Eksik yol " + y.ad)
	for n in k.Kesif.noktalar() + k.Kesif.kamplar():
		denetle(k.bagli_mi(n.konum), "Ulaşılamayan keşif noktası")
	var ada := Vector2.INF
	for j in k.izgara.region.size.y:
		for i in k.izgara.region.size.x:
			var p := k.izgara.get_point_position(Vector2i(i, j))
			if not k.bagli_mi(p) and k.gecilir_mi(p):
				ada = p
				break
		if ada.is_finite():
			break
	denetle(ada.is_finite() and k.yol_bul(ilk, ada).is_empty(), "Deniz üstünde sahte rota")
	denetle(k.kopruler().size() >= 15, "Köprü sayısı")
	print("Köprü ", k.kopruler().size(), " · hata ", hata)
	get_tree().quit(1 if hata else 0)
