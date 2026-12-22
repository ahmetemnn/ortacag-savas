extends Node
## 0.88: eyalet, vali, siyaset, istikrar, vergi, talep (üç yanıt ve kopuş), imparatorluk, ferman, kayıt, pencere.
const YUVA := 902096
const I := preload("res://kod/kampanya/imparatorluk.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ver(e: int, n: int) -> void:
	var l: Array = K.yerlesimler.filter(func(y): return not y.get("bagimsiz", false) and I.ulke(y) == e)
	l.sort_custom(func(a, b): return a["tur"] > b["tur"])  # sehir, koy, kale
	for i in mini(n, l.size()):
		l[i]["krallik"] = K.OYUNCU_K
		l[i]["sahip"] = "Sen"

func _kur(eyalet := 3) -> void:
	K.yeni_oyun("lord", 0, false)
	K.krallik_kur("Deneme")
	for e in 3:
		_ver(e, 6)
	var y: Dictionary = I.yerler(0)[0]
	K.Yonetim.kur("Deneme", y["ad"], "feodal")
	K.Yonetim.durum()["tac"] = 1
	K.altin = 50000
	for e in eyalet:
		I.kur(e)
	for i in 3:
		var o: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == i)[0]
		o["krallik"] = K.OYUNCU_K

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	seed(88)
	_eyalet()
	_vali()
	_istikrar()
	_talep()
	_imparator()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("İMPARATORLUK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _eyalet() -> void:
	K.yeni_oyun("tuccar", 0, false)
	denetle(I.kur_engeli(0) != "" and I.vergi_carpani(K.yerlesimler[0]) == 1.0 and I.etki("ordu") == 0.0, "kral olmayana etkisiz")
	_kur(0)
	var once := {}
	for y in I.yerler(1):
		once[y["ad"]] = K.vergi_geliri(y)
	denetle(once.size() == 6 and I.yerler(4).is_empty() and I.kur_engeli(4) != "", "yer sayısı")
	K.imparator = {}
	denetle(once.keys().all(func(a): return K.vergi_geliri(K.yerlesim_bul(a)) == once[a]), "eyaletsiz vergi değişmez")
	var altin: int = K.altin
	denetle(I.kur(1) == "" and K.altin == altin - I.EYALET_BEDEL and I.kur(1) != "", "kurulur, bir kez")
	denetle(I.dagit(1) == "" and I.eyalet(1).is_empty() and I.kur(1) != "", "kaldırılır, hemen yeniden kurulmaz")

func _vali() -> void:
	_kur()
	var l := I.adaylar()
	denetle(l.size() >= 3 and I.yetenek(l[0]) >= I.yetenek(l[-1]), "adaylar yeteneğe göre")
	var sehir: Dictionary = I.yerler(1).filter(func(y): return y["tur"] == "sehir")[0]
	var h := I.hedef(1)
	var v: float = I.vergi_carpani(sehir)
	denetle(I.vali_ata(1, l[0]) == "" and I.hedef(1) > h and I.vergi_carpani(sehir) > v, "vali istikrar ve vergi verir")
	denetle(I.vali_ata(2, l[0]) != "" and I.vali_ata(1, l[1]) != "" and not I.adaylar().has(l[0]), "bir valilik, bekleme süresi")
	denetle(I.vali_ata(2, "Yok Kimse") != "", "olmayan kişi")
	K.Soylular.lord(l[0])["krallik"] = 5
	I.gunluk()
	denetle(I.eyalet(1)["vali"] == "", "ayrılan lord valiliği bırakır")

func _istikrar() -> void:
	_kur()
	denetle(I.hedef(0) > I.hedef(1), "yurt daha sakin")
	var h := I.hedef(1)
	I.siyaset_sec(1, "siki")
	var sehir: Dictionary = I.yerler(1).filter(func(y): return y["tur"] == "sehir")[0]
	var siki: float = I.vergi_carpani(sehir)
	denetle(I.hedef(1) < h, "demir el istikrarı düşürür")
	I.siyaset_sec(1, "yumusak")
	denetle(I.hedef(1) > h and I.vergi_carpani(sehir) < siki and I.siyaset_sec(1, "yok") != "", "yumuşak el tersini yapar")
	I.eyalet(1)["istikrar"] = 10.0
	I.gunluk()
	denetle(is_equal_approx(I.eyalet(1)["istikrar"], 11.5), "istikrar hedefe yürür")
	var iyi := I.adaylar()
	for e in 3:
		I.vali_ata(e, iyi[e])
	for y in I.yerler(1):
		if y["tur"] != "koy":
			y["garnizon"] = {"piyade": K.garnizon_siniri(y), "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.Yonetim.durum()["mesruiyet"] = 60.0
	K.savaslar = []
	# Siyaset gerçek bir seçim: yerleşik istikrarda demir el yumuşak eli ezip geçmez
	var son := {}
	for s in I.SIYASET:
		I.siyaset_sec(1, s)
		I.eyalet(1)["istikrar"] = I.hedef(1)
		son[s] = I.vergi_carpani(sehir)
	denetle(son["siki"] - son["yumusak"] < 0.1 and son["yumusak"] > 1.0, "siyaset dengesi %s" % [son])
	I.siyaset_sec(1, "denge")
	denetle(I.hedef(1) >= 45.0, "iyi yönetilen eyalet sakin (%d)" % I.hedef(1))

func _talep_ac(e: int) -> void:
	I.eyalet(e)["istikrar"] = 5.0
	I.eyalet(e)["ofke"] = I.SABIR - 1
	I.gunluk()

func _talep() -> void:
	_kur()
	_talep_ac(1)
	var sehir: Dictionary = I.yerler(1).filter(func(y): return y["tur"] == "sehir")[0]
	denetle(int(I.eyalet(1)["talep"]) == K.gun() and I.vergi_carpani(sehir) == 0.5 and I.dagit(1) != "", "talep açılır, vergi yarıya iner")
	I.ozerklik_ver(1)
	denetle(I.eyalet(1)["ozerk"] and int(I.eyalet(1)["talep"]) == 0 and I.ozerklik_kaldir(1) != "", "özerklik yatıştırır")
	denetle(I.dagit(1) != "" and I.ozerklik_ver(1) != "", "özerk eyalet kaldırılmaz, iki kez özerk olmaz")
	_talep_ac(1)
	denetle(I.ozerklik_ver(1) != "" and int(I.eyalet(1)["talep"]) > 0, "özerk eyaleti özerklik yatıştırmaz")
	I.ihsan_dagit(1)
	I.eyalet(1)["istikrar"] = 80.0
	denetle(I.ozerklik_kaldir(1) == "" and not I.eyalet(1)["ozerk"], "özerklik kaldırılır")
	_talep_ac(1)
	var altin: int = K.altin
	var b := I.ihsan_bedeli(1)
	denetle(I.ihsan_dagit(1) == "" and K.altin == altin - b and int(I.eyalet(1)["talep"]) == 0 and I.ihsan_bedeli(1) > b, "ihsan yatıştırır, sonraki pahalanır")
	_talep_ac(1)
	var o := I.bastir(1)
	denetle(not o.is_empty() and I.bastir(1) == o and K.dusman_mi(K.oyuncu(), o), "isyancılar toplanır, bir kez")
	K.oyuncu_yendi(o)
	K.yenildi(o)
	denetle(int(I.eyalet(1)["talep"]) == 0 and I.isyancilar(1).is_empty() and float(I.eyalet(1)["istikrar"]) >= 38.0, "bastırılır")
	_talep_ac(2)
	var n := I.yerler(2).size()
	I.eyalet(2)["talep"] = K.gun() - I.TALEP_SURE
	if int(I.eyalet(2)["talep"]) <= 0:
		K.saat += 24.0 * 20
		I.eyalet(2)["talep"] = K.gun() - I.TALEP_SURE
	I.gunluk()
	denetle(I.yerler(2).size() == n - 1 and int(I.eyalet(2)["talep"]) == 0, "yanıtsız eyaletten bir yer kopar")

func _imparator() -> void:
	_kur()
	K.Yonetim.durum()["mesruiyet"] = 50.0
	denetle(I.ilan_et() != "" and I.ferman_yaz("af") != "", "şart tutmadan ilan ve ferman yok")
	K.Yonetim.durum()["mesruiyet"] = 80.0
	var sinir: int = K.ordu_siniri()
	denetle(I.ilan_et() == "" and I.imparator() and K.ordu_siniri() == sinir + 22, "ilan: " + I.ilan_engeli())
	denetle(I.ferman_yaz("sefer") == "" and K.ordu_siniri() == sinir + 40 and I.ferman_yaz("af") != "", "ferman bir tane")
	I.durum()["ferman_gun"] = K.gun() - 25
	denetle(I.ferman().is_empty() and K.ordu_siniri() == sinir + 22, "ferman süresi biter")
	for f in I.FERMANLAR:
		denetle(K.Yonetim.etki_yazisi(I.FERMANLAR[f][4]) != "", "ferman yazısı")
	for e in [1, 2]:
		for y in I.yerler(e):
			y["krallik"] = e
	I.gunluk()
	denetle(I.eyaletler() == [0] and not I.imparator() and I.ferman().is_empty(), "eyaletler gidince imparatorluk düşer")
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1
	I.gunluk()
	denetle(K.imparator.is_empty(), "taç düşünce temizlenir")

func _kayit() -> void:
	_kur()
	I.vali_ata(1, I.adaylar()[0])
	K.Yonetim.durum()["mesruiyet"] = 80.0
	I.ilan_et()
	I.ferman_yaz("yol")
	var once: Dictionary = K.imparator.duplicate(true)
	K.kaydet()
	K.imparator = {}
	denetle(K.yukle(YUVA) and K.imparator == once, "kayıt birebir")
	for v in [null, 3, {}, {"eyalet": 4}]:
		denetle(I.dogrula(v) == {}, "bozuk kayıt %s" % [v])
	var d := I.dogrula({"eyalet": {9: {}, "a": {}, 2: 5, 1: {"vali": 4, "siyaset": 7, "istikrar": NAN}}, "ferman": "yok", "ilan": -4})
	denetle(d["eyalet"].keys() == [1] and d["eyalet"][1]["istikrar"] == 50.0 and d["ferman"] == "" and d["ilan"] == 0, "bozuk alanlar")

func _pencere() -> void:
	var a = load("res://kod/kampanya/harita_arayuz.gd").new()
	add_child(a)
	a.set_process(false)
	await get_tree().process_frame
	var bul := func(ad: String): return a.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and b.text.begins_with(ad))
	_talep_ac(1)
	a.ImparatorlukArayuz.ac(a)
	await get_tree().process_frame
	denetle(not bul.call("Özerklik ver").is_empty() and not bul.call("Yaz").is_empty() and not bul.call("Demir el").is_empty(), "eyalet penceresi")
	denetle(I.sorulacak() == 1, "haritada sorulacak")
	a.ImparatorlukArayuz.talep_ac(a, 1)
	await get_tree().process_frame
	denetle(not bul.call("Eyaletlere bak").is_empty() and I.sorulacak() == -1, "talep penceresi bir kez açılır")
	I._yatisti(1, 60.0)
	a.ImparatorlukArayuz.ac(a)
	await get_tree().process_frame
	var n := I.eyaletler().size()
	bul.call("Eyaleti kaldır")[-1].pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	I.eyalet(2)["istikrar"] = 60.0
	bul.call("Kaldır")[0].pressed.emit()
	await get_tree().process_frame
	denetle(I.eyaletler().size() == n - 1 and not bul.call("Vali seç").is_empty(), "onaydan eyaletlere dönülür")
	bul.call("Vali seç")[0].pressed.emit()
	await get_tree().process_frame
	denetle(not bul.call("Ata").is_empty(), "vali penceresi")
	Klan.ac(a, "krallik")
	await get_tree().process_frame
	denetle(a._statu_metni().contains("imparatoru"), "unvan")
	a.queue_free()
