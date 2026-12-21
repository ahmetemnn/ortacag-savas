extends Node
## godot --headless res://araclar/kultur_test.tscn
## 0.51 kültür uzmanlığı: kaynak bağı (stratejik mal doygunluğu → uzman birlik gücü).
const YUVA := 902051
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	if K.kayit_var(YUVA):
		printerr("Test yuvası dolu, işlem yapılmadı.")
		get_tree().quit(2)
		return
	K.yuva = YUVA
	_veri()
	K.yeni_oyun("tuccar", 2, false)
	for y in K.yerlesimler:
		if K.pazar_var(y):
			K.pazar_hazirla(y)
	_kaynak_bagi()
	_kayit()
	K.kayit_sil(YUVA)
	print("KÜLTÜR · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _veri() -> void:
	denetle(Kultur.UZMANLIK.size() == K.KRALLIKLAR.size(), "her krallığa bir uzmanlık")
	for k in Kultur.UZMANLIK.size():
		var u: Dictionary = Kultur.uzmanlik(k)
		denetle(K.MALLAR.has(u["mal"]), "stratejik mal gerçek: %s" % u["mal"])
		denetle(u["birlik"] == "" or K.GUC.has(u["birlik"]), "uzman birlik gerçek: %s" % u["birlik"])
		denetle(Kultur.bonus(k, u["birlik"] if u["birlik"] != "" else "piyade", 1.0) > 0.0, "tam doygunlukta bonus %d" % k)
		denetle(Kultur.bonus(k, "piyade", 0.0) == 0.0, "sıfır doygunlukta bonus yok %d" % k)
		denetle(Kultur.bonus(k, "suvari", 5.0) <= Kultur.AZAMI_BONUS, "bonus sınırlı %d" % k)
	denetle(Kultur.uzmanlik(-1).is_empty() and Kultur.uzmanlik(99).is_empty(), "geçersiz krallık boş")
	denetle(Kultur.bonus(-1, "suvari", 1.0) == 0.0 and Kultur.bonus(0, "suvari", NAN) == 0.0, "geçersiz girdi güvenli")
	denetle(Kultur.bonus(0, "okcu", 1.0) == 0.0, "uzman olmayan türe bonus yok")
	denetle(is_equal_approx(Kultur.bonus(7, "okcu", 1.0), Kultur.KARMA_BONUS), "karma ordu tüm türlere")

func _stok_ayarla(k: int, oran: float) -> void:
	var mal: String = Kultur.uzmanlik(k)["mal"]
	for y in K.yerlesimler:
		if K.yer_krallik(y) == k and y["tur"] != "koy" and y.has("stok"):
			y["stok"][mal] = K._stok_hedefi(y, mal) * oran
	K._kultur_doygunluk = PackedFloat32Array()

func _kaynak_bagi() -> void:
	for k in K.KRALLIKLAR.size():
		var d := K.kultur_doygunlugu(k)
		denetle(d >= 0.0 and d <= 1.0, "doygunluk aralıkta %d: %.2f" % [k, d])
	# Batı ağır süvari: demir dolu → +%15, demir yok → bonus yok
	var lord := {"tur": "lord", "krallik": 0, "birlik": {"piyade": 0, "okcu": 0, "suvari": 20, "atli_okcu": 0}}
	var piyade := {"tur": "lord", "krallik": 0, "birlik": {"piyade": 20, "okcu": 0, "suvari": 0, "atli_okcu": 0}}
	_stok_ayarla(0, 2.0)
	var dolu := K.guc(lord)
	var dolu_p := K.guc(piyade)
	_stok_ayarla(0, 0.0)
	var bos := K.guc(lord)
	var bos_p := K.guc(piyade)
	denetle(is_equal_approx(dolu / bos, 1.0 + Kultur.AZAMI_BONUS), "demir dolu süvari +%%15 (%.3f)" % (dolu / bos))
	denetle(is_equal_approx(dolu_p, bos_p), "uzman olmayan piyade değişmez")
	_stok_ayarla(0, 0.5)
	denetle(is_equal_approx(K.guc(lord) / bos, 1.0 + Kultur.AZAMI_BONUS * 0.5), "yarı doygunluk yarı bonus")
	# Haydut ve krallıksız ordu bonus almaz
	var haydut := {"tur": "haydut", "krallik": 0, "birlik": {"piyade": 0, "okcu": 0, "suvari": 20, "atli_okcu": 0}}
	var hb := K.guc(haydut)
	_stok_ayarla(0, 2.0)
	denetle(is_equal_approx(K.guc(haydut), hb), "haydut kaynak bağından yararlanmaz")
	var oyuncu_k := {"tur": "lord", "krallik": K.OYUNCU_K, "birlik": {"piyade": 5, "okcu": 5, "suvari": 5, "atli_okcu": 5}}
	denetle(K.kultur_carpani(K.OYUNCU_K, "suvari") == 1.0 and K.guc(oyuncu_k) > 0.0, "oyuncu krallığı güvenli")
	# Oyuncu: bonus güncel bağlılığı izler, eğitimli askerler de tam pay alır
	var o: Dictionary = K.oyuncu()
	var eski_b: Dictionary = o["birlik"]
	var eski_k: Dictionary = o["kademe"]
	o["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 100, "atli_okcu": 0}
	for seviye in [0, 2]:
		o["kademe"] = {"piyade": [0, 0, 0], "okcu": [0, 0, 0], "suvari": [0, 0, 0], "atli_okcu": [0, 0, 0]}
		o["kademe"]["suvari"][seviye] = 100
		K.oyuncu_krallik = -1
		var yalniz := K.guc(o)
		K.oyuncu_krallik = 0
		var bagli := K.guc(o)
		K.oyuncu_krallik = K.OYUNCU_K
		var kral := K.guc(o)
		denetle(is_equal_approx(kral, yalniz) and bagli > yalniz * 1.14, "oyuncu bonusu güncel krallığa bağlı, kademe %d: x%.3f" % [seviye, bagli / yalniz])
	K.oyuncu_krallik = -1
	o["birlik"] = eski_b
	o["kademe"] = eski_k
	# Günlük pazar sonrası yeniden hesap
	K._pazar_gunu()
	denetle(K._kultur_doygunluk.is_empty() or K._kultur_doygunluk.size() == K.KRALLIKLAR.size(), "pazar günü önbelleği yeniler")

func _kayit() -> void:
	_stok_ayarla(4, 2.0)
	var d := K.kultur_doygunlugu(4)
	denetle(K.kaydet() and K.yukle(YUVA), "kayıt/yükleme")
	denetle(is_equal_approx(K.kultur_doygunlugu(4), d), "yüklemede stoklardan aynı doygunluk")
