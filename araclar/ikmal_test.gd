extends Node
## 0.56 ikmal: sofra, bozulma, ok, araba, yedek at, yorgunluk, üs, maaş, kayıt.
const YUVA := 902058
var K := Kampanya
var I := Kampanya.Ikmal
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 0, false)
	denetle(I.durum()["bozulma"] == true and not I.durum()["sofra"], "yeni oyunda bozulma açık, yük mühürlü")
	_sofra()
	_bozulma()
	_ok()
	_agirlik()
	_yorgunluk()
	_us()
	_maas()
	_kayit()
	_arayuz()
	K.kayit_sil(YUVA)
	print("İKMAL · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _temiz(b := {}) -> Dictionary:
	var o := K.oyuncu()
	o["birlik"] = {"piyade": 20, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	o["birlik"].merge(b, true)
	o["kademe"] = {}
	o["kadro"] = {}
	o["yuk"] = {}
	K.kademe_esitle(o)
	K.ikmal = {}
	I.durum()
	K.yiyecek = 30.0
	K.altin = 5000
	K.moral = 60.0
	return o

func _sofra() -> void:
	var o := _temiz()
	o["yuk"] = {"tahil": 2, "sarap": 5, "demir": 3}
	var a := K.yiyecek
	var r := I.ogun(o, 2.0)
	denetle(r[0] and r[1] == 1.0 and is_equal_approx(K.yiyecek, a - 2.0) and o["yuk"]["sarap"] == 5, "mühürlü yük yenmez")
	I.durum()["sofra"] = true
	denetle(I.sofra_morali(o) == 1.0, "iki çeşit +1")
	o["yuk"]["bal"] = 1
	o["yuk"]["peynir"] = 1
	denetle(I.sofra_morali(o) == 3.0 and I.sofra(o).size() == 4, "dört çeşit +3")
	var toplam := func() -> float:
		var t: float = K.yiyecek
		for m in I.sofra(o):
			t += I.GIDA[m][0] * int(o["yuk"][m])
		return t
	var once: float = toplam.call()
	for i in 10:
		I.ogun(o, 2.0)
	denetle(is_equal_approx(toplam.call(), once - 20.0) and o["yuk"]["demir"] == 3, "sofra yiyecek yaratmaz ya da kaybetmez")
	# Azık bitince yük açılır, mühürlü olsa bile
	o = _temiz()
	o["yuk"] = {"tahil": 1}
	K.yiyecek = 0.0
	r = I.ogun(o, 2.0)
	denetle(r[0] and is_equal_approx(K.yiyecek, 3.0) and not o["yuk"].has("tahil"), "açlıkta yük açılır")
	K.yiyecek = 0.0
	denetle(not I.ogun(o, 2.0)[0], "yiyecek yoksa aç kalır")
	# Memleket yemeği
	K.Birlikler.ekle(o, "ost_balikci", 12)
	o["yuk"] = {"balik": 1}
	I.durum()["sofra"] = true
	denetle(I.memleket_yemegi(o) == "balik" and I.sofra_morali(o) == 1.0, "Ostgardlılar balığı sever")

func _bozulma() -> void:
	var o := _temiz()
	o["yuk"] = {"uzum": 12, "bal": 3}
	K.yiyecek = 200.0
	denetle(I.boz(o) == "" and K.yiyecek == 200.0, "kapalıyken bozulmaz")
	I.durum()["bozulma"] = true
	var mesaj := ""
	for i in 10:
		mesaj += I.boz(o)
	var kalan := int(o["yuk"].get("uzum", 0))
	denetle(kalan < 12 and "üzüm" in mesaj and o["yuk"]["bal"] == 3 and K.yiyecek < 200.0, "üzüm ve fazla azık eskir, bal kalır: %d" % kalan)
	o = _temiz()
	I.durum()["bozulma"] = true
	o["yuk"] = {"uzum": 12, "tuz": 1}
	I.durum()["araba"] = 1
	for i in 10:
		I.boz(o)
	denetle(int(o["yuk"].get("uzum", 0)) > kalan, "tuz ve araba korur")
	K.yiyecek = K.gunluk_yemek() * 9.0
	var a := K.yiyecek
	I.boz(o)
	denetle(K.yiyecek == a, "on günlük azık bozulmaz")

func _ok() -> void:
	var o := _temiz({"okcu": 20, "piyade": 0})
	denetle(int(I.durum()["ok"]) == 40 and I.ok_orani(o) == 1.0, "eski kayıt iki savaşlık okla başlar")
	var g := K.guc(o)
	I.ok_harca(20, 4, true)
	denetle(int(I.durum()["ok"]) == 38, "küçük çeteye az ok gider")
	I.durum()["ok"] = 40
	I.ok_harca(20, 60, true)
	denetle(int(I.durum()["ok"]) == 26, "kazanınca okun üçte biri toplanır")
	I.durum()["ok"] = 0
	denetle(K.guc(o) < g * 0.65 and I.ok_gucu(o) == 0.55, "boş sadak okçuyu zayıflatır")
	denetle(I.ok_al(10) == "" and K.altin == 5000 - 10 * I.DEMET_FIYATI and int(I.durum()["ok"]) == 10, "ok alınır")
	denetle(I.ok_yont() != "", "kerestesiz ok yok")
	o["yuk"]["kereste"] = 1
	denetle(I.ok_yont() == "" and int(I.durum()["ok"]) == 16 and not o["yuk"].has("kereste"), "kereste ok olur")
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord")[0]
	denetle(is_equal_approx(K.savas_kurulumu(d)["m_ok"], 0.8), "savaşa ok oranı gider")
	var g0 := K.guc(d)
	I.durum()["ok"] = 0
	I.durum()["yorgun"] = 100.0
	denetle(K.guc(d) == g0, "öteki ordular etkilenmez")

func _agirlik() -> void:
	var o := _temiz()
	var k := K.kapasite(o)
	denetle(I.araba_al() == "" and K.kapasite(o) == k + I.ARABA_YUK, "araba yük taşır")
	for i in 9:
		I.araba_al()
	denetle(int(I.durum()["araba"]) == I.AZAMI_ARABA and K.altin == 5000 - I.AZAMI_ARABA * I.ARABA_FIYATI, "araba sınırı, fazlası ücretsiz")
	denetle(I.hiz_carpani("dag") < I.hiz_carpani("ova"), "araba engebede yavaş")
	o = _temiz()
	var v := K.hiz(o)
	for i in 30:
		I.at_al()
	denetle(int(I.durum()["yedek_at"]) == 20 and K.hiz(o) > v * 1.2, "yedek at yayaları hızlandırır, sayısı yayayı aşmaz")
	I.durum()["araba"] = 4
	I.bozgun()
	denetle(int(I.durum()["araba"]) == 2 and int(I.durum()["yedek_at"]) == 12, "bozgunda ağırlık kalır")

func _yorgunluk() -> void:
	var o := _temiz()
	var g := K.guc(o)
	var v := K.hiz(o)
	K.saat = 24.0 * 5 + 8.0
	for i in 38:
		I.yuru(1.0, true, "ova", false, false)
	denetle(float(I.durum()["yorgun"]) < 50.0 and K.guc(o) == g, "bir buçuk gün yürüyüş zayıflatmaz: %.0f" % I.durum()["yorgun"])
	for i in 60:
		I.yuru(1.0, true, "dag", false, false)
	denetle(I.yorgunluk_adi() == "Bitkin" and K.guc(o) < g * 0.9 and K.hiz(o) < v * 0.8, "bitkin ordu yavaş ve zayıf")
	I.yuru(10.0, false, "ova", false, true)
	denetle(is_equal_approx(I.durum()["yorgun"], 40.0), "on saat kamp dinlendirir")
	K.saat_ekle(24.0)
	denetle(float(I.durum()["yorgun"]) == 0.0, "yerleşimde bir gün yeter")
	I.durum()["yorgun"] = 100.0
	K.saat_ekle(24.0, 2.0)
	denetle(float(I.durum()["yorgun"]) == 52.0, "kuşatma hazırlığı tam dinlendirmez")
	denetle("bitkin" in I.uyari(o) or "yorgun" in I.uyari(o), "savaş penceresi yorgunluğu söyler")

func _us() -> void:
	var o := _temiz()
	var y: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "sehir" and not K.oyuncuya_dusman(x["krallik"]))[0]
	o["konum"] = y["konum"] + Vector2(25, 0)
	for x in K.ordular:
		if x["tur"] == "haydut":
			x["konum"] = Vector2(-9999, 0)
	I.durum()["us"] = y["ad"]
	denetle(I.us_gunu() == "", "azık varken araba gelmez")
	K.yiyecek = K.gunluk_yemek()
	var a := K.altin
	denetle("azık geldi" in I.us_gunu() and K.altin < a and K.yiyecek_gunu() == 4, "üs azık yollar")
	K.yiyecek = 0.0
	var c: Dictionary = K.ordular.filter(func(x): return x["tur"] == "haydut")[0]
	c["konum"] = y["konum"] + Vector2(12, 0)
	denetle("yağmaladı" in I.us_gunu() and K.yiyecek == 0.0, "yolu kesen çete arabayı alır")
	c["konum"] = Vector2(-9999, 0)
	o["konum"] = y["konum"] + Vector2(200, 0)
	denetle("uzakta" in I.us_gunu(), "menzil dışına ikmal gitmez")
	K.statu = "haydut"
	var koy: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "koy")[0]
	o["konum"] = koy["konum"]
	denetle(I.us_engeli(koy) == "", "haydut köyü üs yapabilir")
	K.statu = "bagimsiz"
	K.altin = 0
	o["konum"] = y["konum"]
	denetle("altın" in I.us_gunu(), "parasız ikmal yok")

func _maas() -> void:
	var o := _temiz()
	# Moral dengesi: sofra ve maaş fark yaratır, yarım maaş sürdürülemez
	var denge := func(cesit: int, duzey: int) -> float:
		var m := 70.0
		for i in 120:
			m = clampf(m + I.moral_payi(1.0 + [0, 0, 1, 2, 3][cesit] + I.MAAS_MORAL[duzey], m) + (70.0 - m) * 0.05, 0.0, 100.0)
		return m
	denetle(denge.call(0, 1) < denge.call(2, 1) - 2.0 and denge.call(2, 1) < denge.call(4, 1) - 2.0 and denge.call(4, 2) < 97.0, "çeşit moralde fark yaratır: %.0f %.0f %.0f" % [denge.call(0, 1), denge.call(2, 1), denge.call(4, 2)])
	denetle(denge.call(4, 0) < 20.0, "yarım maaş uzun süre taşınmaz")
	# Nakliye emaneti yenmez, bozulmaz
	o["yuk"] = {"uzum": 8}
	K.gorevler = [{"tur": "nakliye", "durum": "aktif", "mal": "uzum", "ad": "Deneme", "hedef": "x", "koy": "y"}]
	I.durum()["sofra"] = true
	I.durum()["bozulma"] = true
	K.yiyecek = 0.0
	for i in 12:
		I.boz(o)
		I.ogun(o, 2.0)
	denetle(o["yuk"]["uzum"] == 8 and I.sofra(o).is_empty(), "emanet yüke dokunulmaz")
	K.gorevler = []
	_temiz()
	var tam := K.gunluk_maas()
	I.durum()["maas"] = 0
	var kale: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "kale")[0]
	kale["sahip"] = "Sen"
	kale["garnizon_kadro"] = {"ald_muhafiz": [10, 0, 0]}
	denetle(K.gunluk_maas() >= ceili(tam * 0.5) + 15, "garnizon maaşı yarıya inmez")
	kale.erase("garnizon_kadro")
	kale["sahip"] = ""
	denetle(K.gunluk_maas() == ceili(tam * 0.5) and I.maas_morali() < 0.0, "yarım maaş")
	I.durum()["maas"] = 2
	denetle(K.gunluk_maas() > tam and I.maas_morali() > 0.0, "cömert maaş")

func _kayit() -> void:
	_temiz()
	I.durum()["yorgun"] = 33.0
	I.durum()["araba"] = 2
	denetle(K.kaydet() and K.yukle(YUVA) and float(I.durum()["yorgun"]) == 33.0 and int(I.durum()["araba"]) == 2, "ikmal kayda geçer")
	K.ikmal = {"yorgun": "çok", "araba": 900, "us": 5, "maas": -3, "sayac": []}
	denetle(K.kaydet() and K.yukle(YUVA) and int(I.durum()["araba"]) == I.AZAMI_ARABA and I.durum()["us"] == "" and int(I.durum()["maas"]) == 0, "bozuk ikmal düzelir")
	K.ikmal = {}
	denetle(K.kaydet() and K.yukle(YUVA) and not I.durum()["bozulma"] and int(I.durum()["maas"]) == 1, "eski kayıtta bozulma kapalı")
	K.saat_ekle(24.0 * 5)
	denetle(K.moral > 0.0, "beş gün hatasız geçer")

func _arayuz() -> void:
	var o := _temiz({"okcu": 5})
	o["yuk"] = {"balik": 2, "sarap": 1, "kereste": 1}
	var e := HaritaArayuz.new()
	add_child(e)
	e._ikmal_penceresi()
	var bas := func(ad: String) -> bool:
		for b in e._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with(ad):
				b.pressed.emit()
				return true
		return false
	denetle(bas.call("Sofraya aç") and I.durum()["sofra"], "sofra düğmesi")
	denetle(bas.call("Keresteden") and not o["yuk"].has("kereste"), "ok yontma düğmesi")
	denetle(bas.call("Değiştir") and int(I.durum()["maas"]) == 2, "maaş düğmesi")
	var y: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "sehir")[0]
	e._agirlik_penceresi(y, e._pencere_kapat)
	denetle(bas.call("Araba") and int(I.durum()["araba"]) == 1, "araba düğmesi")
	denetle(bas.call("10 demet"), "ok düğmesi")
	e.free()
