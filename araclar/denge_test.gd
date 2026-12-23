extends Node
## 0.92 denge sınırları: hızlı çözümde kayıp, çete avının getirisi, oyuncunun savaştaki gücü.
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _olc(ben: int, onlar: int) -> Array:
	var kayip := 0.0
	var zafer := 0
	for i in 300:
		var o := K.oyuncu()
		o["birlik"] = {"piyade": ben, "okcu": 0, "suvari": 0, "atli_okcu": 0}
		o["kademe"] = {}
		o["kadro"] = {}
		K.kademe_esitle(o)
		var d := K._ordu("haydut", "Çete", -1, Vector2.ZERO, {"piyade": onlar, "okcu": 0, "suvari": 0, "atli_okcu": 0})
		if K.otomatik_coz(o, d):
			zafer += 1
		kayip += ben - K.toplam(o["birlik"])
	return [kayip / 300.0, zafer / 300.0]

func _ready() -> void:
	K.yuva = 902170
	K.yeni_oyun("parali", -1, false)
	seed(92)
	for x in [[20, 10, 0.8, 3.5], [20, 16, 2.5, 7.0], [40, 20, 2.0, 6.0], [12, 10, 1.0, 5.0], [30, 30, 7.0, 15.0]]:
		var s := _olc(x[0], x[1])
		print("KAYIP %d'e %d: %.1f · kazanma %%%d" % [x[0], x[1], s[0], int(s[1] * 100)])
		denetle(s[0] >= x[2] and s[0] <= x[3] and s[1] > 0.9, "%d'e %d kayıp %.1f (%.1f-%.1f)" % [x[0], x[1], s[0], x[2], x[3]])
		if x[0] >= x[1] * 2:  # üstünken çete avlamak zarar ettirmez: ganimet, kaybedilen acemilerin ücretini karşılar
			var g: int = K.savas_ganimeti({"tur": "haydut", "birlik": {"piyade": x[1]}})
			denetle(g > s[0] * K.FIYAT["piyade"] * 1.2, "av kârlı: %d altın, %.1f kayıp" % [g, s[0]])
	denetle(K.savas_ganimeti({"tur": "lord", "birlik": {"piyade": 25}}) > K.savas_ganimeti({"tur": "haydut", "birlik": {"piyade": 12}}), "lord yenmek çeteden kazançlı")
	# Yağma yalnız gerçek çetede; büyük çete aynı boydaki lorddan zengin değil
	var kirk := {"piyade": 45}
	denetle(K.savas_ganimeti({"tur": "lord", "birlik": kirk}) > K.savas_ganimeti({"tur": "haydut", "birlik": kirk}), "45 kişide lord daha kazançlı")
	denetle(K.savas_ganimeti({"tur": "haydut", "birlik": kirk, "soygun": true}) == 20 + 45 * 6, "kervan korumasında çete yağması yok")
	# Hızlı çözüm, ganimeti savaştan önceki mevcuda göre öder (sahnedeki savaşla aynı)
	var h: Node = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	for i in 6:
		var o := K.oyuncu()
		o["birlik"] = {"piyade": 60, "okcu": 0, "suvari": 0, "atli_okcu": 0}
		o["kademe"] = {}
		o["kadro"] = {}
		K.kademe_esitle(o)
		var d := K._ordu("haydut", "Çete", -1, o["konum"], {"piyade": 10, "okcu": 0, "suvari": 0, "atli_okcu": 0})
		K.ordular.append(d)
		var bekle: int = K.savas_ganimeti(d)
		var altin := K.altin
		h.savas_sec(d, "otomatik")
		denetle(K.altin - altin >= int(bekle * 0.45), "hızlı çözüm ganimeti: %d / %d" % [K.altin - altin, bekle])
	h.queue_free()
	# Sur savunmasında ve garnizonla dağıtmada da kesir birikir
	var kayip := 0.0
	for i in 200:
		var a := {"tur": "lord", "krallik": 1, "birlik": {"piyade": 10}}
		var b := {"tur": "garnizon", "krallik": 0, "birlik": {"piyade": 20}}
		K.otomatik_coz(a, b, 1.5, true)
		kayip += 20 - K.toplam(b["birlik"])
	denetle(kayip / 200.0 < 2.6, "küçük savunmada kayıp %.1f" % (kayip / 200.0))
	K.yeni_oyun("parali", -1, false)
	# Biat eden aç kalmaz; toprağı arttıkça ödenek kesilir, toplam gelir düşmez
	K.statu = "vasal"
	K.oyuncu_krallik = 2
	denetle(K.lord_odenegi() == K.LORD_ODENEGI and K.gunluk_gelir() >= 40, "topraksız lordun ödeneği")
	var once := K.gunluk_gelir()
	for y in K.yerlesimler.filter(func(v): return v["krallik"] == 2).slice(0, 4):
		y["sahip"] = "Sen"
		denetle(K.gunluk_gelir() > once, "her yeni toprak geliri artırır")
		once = K.gunluk_gelir()
	denetle(K.lord_odenegi() == 0, "toprağı yetene ödenek yok")
	for y in K.yerlesimler.filter(func(v): return v["sahip"] == "Sen").slice(1):
		y["sahip"] = "Taç"
	var tek: Dictionary = K.yerlesimler.filter(func(v): return v["sahip"] == "Sen")[0]
	var od := K.lord_odenegi()
	if tek["tur"] == "sehir":
		var dengeli := K.gunluk_gelir()
		tek["vergi"] = 0
		denetle(K.lord_odenegi() == od, "düşük verginin farkını kral ödemez")
		denetle(K.gunluk_gelir() <= dengeli, "düşük vergi geliri düşürür")
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1
	denetle(K.hizmet_ucreti() == 0, "bağımsıza ücret yok")
	# Küçük paralı bölüğün ücreti maaşı ve azığı karşılar
	K.statu = "parali"
	K.oyuncu_krallik = 2
	for n in [10, 18, 30]:
		var o := K.oyuncu()
		o["birlik"] = {"piyade": n - n / 3, "okcu": n / 3, "suvari": 0, "atli_okcu": 0}
		o["kademe"] = {}
		o["kadro"] = {}
		K.kademe_esitle(o)
		var gider: float = K.gunluk_maas() + K.gunluk_yemek() * 7.0
		denetle(K.hizmet_ucreti() >= gider * 0.85, "%d kişilik bölük geçinir: ücret %d, gider %.0f" % [n, K.hizmet_ucreti(), gider])
	print("DENGE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
