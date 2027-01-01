extends Node
## Üç Kıta'da yol, hat, görev süresi ve erzak. Geçerli bir kayıt dosyasına yazmaz.
var K := Kampanya
var hata := 0
var sayi := 0

func denetle(ok: bool, metin: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", metin)

func _ready() -> void:
	K.yeni_oyun("tuccar", 0, false)
	seed(150)
	var sehirler := K.yerlesimler.filter(func(y): return y.tur == "sehir")
	var koyler := {}
	var komsu := {}
	var yol_sayisi := 0
	for y in sehirler:
		komsu[y.ad] = []
	for bag in K.akis_yollari():
		var a: Dictionary = K.yerlesimler[bag[0]]
		var b: Dictionary = K.yerlesimler[bag[1]]
		var rota := K.yol_bul(a.konum, b.konum)
		denetle(not rota.is_empty() and rota[-1].is_equal_approx(b.konum), "Kesintisiz yol " + a.ad)
		var d := K.Sefer.uzunluk(a.konum, rota)
		if bag[2]:
			denetle(d < 320.0 and not koyler.has(a.ad), "Köy tek pazara bağlı " + a.ad)
			koyler[a.ad] = true
		else:
			denetle(d <= 390.0 and d > 140.0, "Şehirler arası menzil " + a.ad)
			komsu[a.ad].append(b.ad)
			komsu[b.ad].append(a.ad)
			yol_sayisi += 1
	var gorulen := {}
	var kuyruk := [sehirler[0].ad]
	while not kuyruk.is_empty():
		var ad: String = kuyruk.pop_back()
		if gorulen.has(ad):
			continue
		gorulen[ad] = true
		denetle(komsu[ad].size() >= 2, "İkinci çıkış " + ad)
		kuyruk.append_array(komsu[ad])
	denetle(gorulen.size() == 32 and koyler.size() == 135, "Bütün şehirler bağlı, 135 köy pazara ulaşıyor")
	print("Pazar ağı ", gorulen.size(), " şehir, ", yol_sayisi, " hat, ", koyler.size(), " köy")
	_kervan(sehirler)
	_gorev(sehirler)
	_yemek(sehirler)
	K._atlas_sec(false)
	denetle(K.sefer.hat_uygun(Vector2.ZERO, Vector2(140,0)) and not K.sefer.hat_uygun(Vector2.ZERO, Vector2(141,0)), "Eski kayıt 140 sınırı")
	K.aktif = false
	print("SEFER · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _kervan(ss: Array) -> void:
	var a: Dictionary = ss[0]
	var b: Dictionary = ss[1]
	K.altin = 6000
	denetle(K.kervan_kur(a) == "", "Kervan kuruldu")
	var k: Dictionary = K.kervanlar()[0]
	denetle(K.Ticaret.rota_ver(k, a.ad, b.ad) == "", "140 birimin ötesinde hat")
	var h := HaritaSahne.new()
	h.K = K
	for hedef in [b, a]:
		K.kervan_ticaret(k)
		denetle(k.get("hedef_yer", "") == hedef.ad and not k.yol.is_empty(), "Hedef " + hedef.ad)
		for i in 1200:
			if k.yol.is_empty():
				break
			h._yuru(k, 0.25 * K.hiz(k))
		denetle(k.yol.is_empty() and k.konum.distance_to(hedef.konum) < 8.0, "Yürüyerek varış " + hedef.ad)
	h.free()
	var dolambac := false
	for c in ss:
		for d in ss:
			if c.konum.distance_to(d.konum) < 520.0 and K.Sefer.uzunluk(c.konum, K.yol_bul(c.konum, d.konum)) > 530.0:
				dolambac = true
				denetle(K.Ticaret.rota_ver(k, c.ad, d.ad) != "" and k.rota == [a.ad, b.ad], "Kuş uçuşu yakın, gerçek hattı fazla uzun")
				break
		if dolambac:
			break
	denetle(dolambac, "Denizi dolanan bir çift bulundu")

func _gorev(ss: Array) -> void:
	var fark := false
	for a in ss:
		var g: Dictionary = K.Isler.hazirla(a, "takas/0")
		if g.is_empty():
			continue
		var b := K.yerlesim_bul(g.hedefler[0])
		var d := K.Sefer.uzunluk(a.konum, K.yol_bul(a.konum, b.konum)) + K.Sefer.uzunluk(b.konum, K.yol_bul(b.konum, a.konum))
		denetle(g.gun == maxi(24, ceili(d / 45.0) + 3), "Dönüşlü teslim süresi " + a.ad)
		if g.gun > maxi(24, ceili(2.0 * a.konum.distance_to(b.konum) / 45.0) + 3):
			fark = true
	denetle(fark, "Dolambaçlı görevde süre uzadı")

func _yemek(ss: Array) -> void:
	var o := K.oyuncu()
	o.konum = ss[0].konum
	o.yuk = {}
	K.saat = 23.9
	K.yiyecek = 0.0
	var yol := K.yol_bul(o.konum, ss[1].konum)
	var once := yol.duplicate()
	var t := K.Sefer.tahmin(o, yol)
	denetle(t.saat > 24.0 and t.ogun == floori((23.9 + t.saat) / 24.0) and t.eksik == t.ogun, "Gece yarısı erzak hesabı")
	denetle("eksik" in K.Sefer.ozet(o, yol) and o.konum == ss[0].konum and yol == once and K.saat == 23.9, "Önizleme oyunu ilerletmez")
	K.yiyecek = 3000.0
	denetle(K.Sefer.tahmin(o, yol).eksik == 0, "Yeterli erzak")
	denetle(K.Sefer.tahmin(o, PackedVector2Array()).ogun == 0, "Hareketsiz yol")
