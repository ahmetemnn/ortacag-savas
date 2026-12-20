extends Node
const YUVA := 902034
var K := Kampanya
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	K.yeni_oyun("tuccar", 2, false)
	var sehirler := K.yerlesimler.filter(func(y): return y.tur == "sehir" and y.krallik == 2)
	var a: Dictionary = sehirler[0]
	var b: Dictionary = sehirler[1]
	for y in K.yerlesimler:
		if y.tur == "sehir":
			K.pazar_hazirla(y)
			for m in K.MALLAR:
				y.stok[m] = 24.0
	for m in K.MALLAR:
		a.stok[m] = 60.0
		b.stok[m] = 1.0
		var plan := K.kervan_teklif(a, b, m, 100000, 200)
		denetle(plan.adet > 0 and a.stok[m] == 60.0 and b.stok[m] == 1.0, "Teklif stok tüketmez")
		denetle(K.kervan_teklif(a, b, m, 0, 200).adet == 0, "Sermaye")
		denetle(K.kervan_teklif(a, b, m, 100000, K.MALLAR[m][2]).adet == 1, "Ağırlık")
		var maliyet := 0
		var gelir := 0
		for i in plan.adet:
			maliyet += K.alis_fiyati(a, m)
			gelir += K.satis_fiyati(b, m)
			a.stok[m] -= 1
			b.stok[m] += 1
		denetle(maliyet == plan.maliyet and gelir - maliyet == plan.kar, "Birim fiyatları")
		denetle(K.alis_fiyati(a, m) >= K.satis_fiyati(b, m), "Zarardan önce durdu")
		a.stok[m] = 24.0
		b.stok[m] = 24.0
	K.altin = 10000
	denetle(K.kervan_kur(a).is_empty(), "Kervan kur")
	var k: Dictionary = K.kervanlar()[0]
	a.stok.tahil = 100.0
	b.stok.tahil = 0.0
	K.kervan_ticaret(k)
	denetle(k.tahmin > 0 and k.sermaye >= 0 and not k.yol.is_empty(), "Kârlı rota")
	denetle(K.yuk_agirligi(k) <= K.kapasite(k) and k.yuk.get("tahil", 0) == 100 - a.stok.tahil, "Stok dengesi")
	print("TİCARET · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
