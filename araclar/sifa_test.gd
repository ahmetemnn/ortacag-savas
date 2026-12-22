extends Node
## 0.57 yaralılar, hekim, şifahane, esir askerler, esir lordlar, ganimet ve kayıt.
const YUVA := 902059
var K := Kampanya
var S := Kampanya.Sifa
var B := Kampanya.Birlikler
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
	K.un = 300
	seed(57)  # yaralı payı 1200 örnekle ölçülür: şansa kalmasın
	_yarali()
	_bakim()
	_sifahane()
	_tutsak()
	_lord()
	_savaslar()
	_kayit()
	_arayuz()
	K.kayit_sil(YUVA)
	print("ŞİFA · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _temiz(n := {}, karma := 0) -> Dictionary:
	var o := K.oyuncu()
	o["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	o["kademe"] = {}
	o["kadro"] = {}
	o["yuk"] = {}
	K.sifa = {}
	S.durum()
	K.altin = 5000
	K.moral = 60.0
	K.yiyecek = 500.0
	K.kademe_esitle(o)
	for id in n:
		K.asker_ekle(o, B.tur(id), n[id], B.kademe(id))
		B.ekle(o, id, n[id])
	if karma > 0:
		K.asker_ekle(o, "okcu", karma, 1)
	return o

func _yarali() -> void:
	var toplam := 0
	for i in 100:
		var o := _temiz({"ald_muhafiz": 10}, 10)
		B.kadro(o)["ald_muhafiz"][1] = 4
		var once := S.cek(o)
		K._kayip(o, 12)
		K.kademe_esitle(o)
		var n := S.yarali_ayir(o, once, true)
		toplam += n
		if i == 0:
			var kayip_m: int = 10 - B.adet(o, "ald_muhafiz")
			var yazan: int = S.durum()["yarali"].filter(func(a): return a[2] == "ald_muhafiz").size()
			denetle(yazan <= kayip_m and S.durum()["yarali"].all(func(a): return a[2] != "" or a[0] == "okcu"), "yaralı kendi ocağıyla yazılır")
	denetle(absf(toplam / 1200.0 - S.YARALI_ZAFER) < 0.06, "kaybın payı yaralı kalır: %.2f" % (toplam / 1200.0))
	var o := _temiz({"ald_muhafiz": 5})
	S.yarali_ayir(o, S.cek(o), true)
	denetle(S.yarali_sayisi() == 0, "kayıpsız savaşta yaralı yok")
	# İyileşen aynı rütbe ve gazilikle döner
	S.durum()["yarali"] = [["piyade", 2, "ald_muhafiz", true, false, 0.1], ["okcu", 1, "", false, false, 0.1]]
	S.durum()["hekim"] = true
	for i in 3:
		S.gunluk(o, true)
	denetle(B.adet(o, "ald_muhafiz") >= 5 and S.yarali_sayisi() == 0, "iyileşen safa döner")

func _bakim() -> void:
	var olen := [0, 0, 0]
	for b in 3:
		var o := _temiz({}, 5)
		for tur in 40:
			S.durum()["yarali"] = []
			for i in 20:
				S.durum()["yarali"].append(["piyade", 0, "", false, false, 9.0])
			S.durum()["bez"] = 99999 if b == 1 else 0
			S.durum()["hekim"] = b == 2
			for g in 3:
				S.gunluk(o, false)
			olen[b] += 20 - S.yarali_sayisi()
	denetle(olen[0] > olen[1] and olen[1] > olen[2], "bakım ölümü azaltır: %s" % str(olen))
	var o := _temiz({}, 10)
	# Sargı yaralı başına harcanır; iyileşip yer bekleyen sonsuza dek kalmaz
	S.durum()["bez"] = 3
	for i in 10:
		S.durum()["yarali"].append(["piyade", 0, "", false, false, 9.0])
	S.gunluk(o, false)
	denetle(int(S.durum()["bez"]) == 0, "yetmeyen sargı biter")
	o = _temiz({}, K.ordu_siniri())
	S.durum()["yarali"] = [["piyade", 2, "", false, false, 0.0]]
	S.durum()["sifahane"] = {"Aldrenhal": [["piyade", 2, "", false, false, 0.0]]}
	denetle(S.yatan() == 0 and S.birak_bedeli() == 0, "iyileşen yatak istemez")
	for i in S.BEKLEME + 2:
		S.gunluk(o, false)
	denetle(S.yarali_sayisi() == 0 and S.durum()["sifahane"].is_empty(), "bekleyen sonunda evine döner")
	o = _temiz({}, 10)
	var y := K.gunluk_yemek()
	var v := K.hiz(o)
	for i in 10:
		S.durum()["yarali"].append(["piyade", 0, "", false, false, 9.0])
	denetle(K.gunluk_yemek() > y and K.hiz(o) < v, "yaralı yer ve yavaşlatır")
	K.Ikmal.durum()["araba"] = 2
	denetle(S.hiz_carpani(o) == 1.0, "araba yaralıyı taşır")
	K.Ikmal.durum()["araba"] = 0
	o["yuk"]["kumas"] = 1
	denetle(S.bez_kes() == "" and int(S.durum()["bez"]) == S.BEZ_KUMAS and not o["yuk"].has("kumas"), "kumaştan sargı")
	var m := K.gunluk_maas()
	denetle(S.hekim_tut() == "" and S.hekim_tut() != "" and K.gunluk_maas() > m, "hekim tutulur ve maaş alır")

func _sifahane() -> void:
	var y: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "sehir")[0]
	var o := _temiz({}, 5)
	for i in 6:
		S.durum()["yarali"].append(["piyade", 1, "ald_mizrak", false, false, 6.0])
	denetle(S.sifahaneye_birak(y) == "" and S.yarali_sayisi() == 0 and S.sifahanede(y).size() == 6 and K.altin == 5000 - 6 * S.SIFAHANE_BEDEL, "yaralılar bırakılır")
	denetle(S.taburcu(y) == 0, "iyileşmeden çıkılmaz")
	for i in 3:
		S.gunluk(o, false)
	denetle(S.taburcu(y) == 6 and B.adet(o, "ald_mizrak") == 6 and not S.durum()["sifahane"].has(y["ad"]), "üç günde hepsi ayakta, ölen yok")

func _tutsak() -> void:
	var o := _temiz({}, 20)
	var n := S.tutsak_al(2, 200)
	denetle(n == 10 and S.tutsak_sayisi() == 10, "ordunun yarısından fazlası güdülemez: %d" % n)
	var a := K.altin
	denetle("altın" in S.tutsak_fidye(2) and K.altin == a + 10 * S.TUTSAK_FIDYE and S.tutsak_sayisi() == 0, "esir asker fidyesi")
	S.durum()["tutsak"] = {-1: 5}
	S.tutsak_fidye(-1)
	denetle(S.tutsak_sayisi() == 5, "hayduda fidye yok")
	S.durum()["tutsak"] = {3: 8}
	var il: int = K.iliski[3]
	S.tutsak_saliver(3)
	denetle(K.iliski[3] == il + 1, "salıvermek ilişkiyi biraz düzeltir")
	S.durum()["tutsak"] = {3: 40}
	S.tutsak_saliver(3)
	denetle(K.iliski[3] == il + 1, "art arda salıvermek ilişki kazandırmaz")
	# Yer yoksa sorulmaz
	o = _temiz({}, K.ordu_siniri() - 1)
	S.durum()["tutsak"] = {3: 40}
	S.askere_al(3)
	denetle(K.toplam(o["birlik"]) == K.ordu_siniri() and S.tutsak_sayisi() > 0, "yer dolunca kalanlar esir kalır: %d" % S.tutsak_sayisi())
	K.yikik.append(2)
	S.durum()["tutsak"] = {2: 6}
	a = K.altin
	S.tutsak_fidye(2)
	denetle(K.altin == a and S.tutsak_sayisi() == 6, "yıkılan krallık fidye ödemez")
	K.yikik.erase(2)
	var gelen := 0
	for i in 40:
		o = _temiz({}, 20)
		S.durum()["tutsak"] = {5: 10}
		S.askere_al(5)
		gelen += B.adet(o, "ost_balikci")
	denetle(gelen > 40 and gelen < 300 and S.tutsak_sayisi() == 0, "bir kısmı kendi ocağıyla katılır: %d/400" % gelen)
	o = _temiz({}, 4)
	S.durum()["tutsak"] = {1: 10}
	S.gunluk(o, false)
	denetle(S.tutsak_sayisi() <= 2, "muhafızsız esir kaçar")

func _lord() -> void:
	_temiz({}, 10)
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and int(x["lord_no"]) == 1)[0]
	K.esir_al(d)
	var p := S.kacis_sansi(d)
	denetle(S.zindana_koy(d, {}) != "", "kalesiz zindan yok")
	var kale: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "kale")[0]
	kale["sahip"] = "Sen"
	denetle(S.zindana_koy(d, kale) == "" and S.kacis_sansi(d) < p * 0.3, "zindandan zor kaçılır")
	d["agirla"] = true
	denetle(not S.agirlandi(d), "bir tıkla ağırlama sayılmaz")
	for i in S.AGIRLAMA_GUN:
		S.gunluk(K.oyuncu(), false)
	denetle(S.agirlandi(d), "üç gün ağırlanan ısınır")
	denetle(S.gunluk_gider() == S.AGIRLA_GIDER, "ağırlama gideri")
	var a := K.altin
	var deger := S.fidye_degeri(d)
	var r: Array = S.fidye_iste(d, 0)
	denetle(r[0] and K.altin == a + int(deger * 0.7) and not d["esir"] and not d.has("zindan") and not d.has("agirla"), "düşük fidye kesin")
	var oldu := 0
	for i in 300:
		d["esir"] = true
		d.erase("pazarlik_gun")
		if S.fidye_iste(d, 2)[0]:
			oldu += 1
	denetle(oldu > 30 and oldu < 130, "yüksek fidye riskli: %d/300" % oldu)
	d["esir"] = true
	d["pazarlik_gun"] = K.gun()
	denetle(not S.fidye_iste(d, 0)[0] and d["esir"], "reddedilince elçi beklenir")
	S.zindana_koy(d, kale)
	kale["sahip"] = "Başkası"
	K._lord_gunu()
	denetle(not d["esir"], "kale düşünce esir kurtulur")
	# Krallığı yıkılan esir haritaya ordusuyla dönmez
	K.esir_al(d)
	var dir: float = d["dirilis"]
	K._krallik_yikildi(int(d["krallik"]))
	denetle(d["esir"] and d["dirilis"] == dir, "krallığı yıkılan esir zindanda kalır")
	K._serbest(d, 0.0)

func _savaslar() -> void:
	var o := _temiz({"ald_muhafiz": 20}, 20)
	var d := K._ordu("haydut", "Deneme çetesi", -1, o["konum"], {"piyade": 20, "okcu": 9, "suvari": 0, "atli_okcu": 0})
	K.ordular.append(d)
	K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": K.savas_kurulumu(d)}
	S.durum()["pay"] = true
	var top: int = K.toplam(o["birlik"])
	B.kadro(o)["ald_muhafiz"][1] = 20
	K.savas_sonucu(true, 0.5, 1.0)
	denetle(S.durum()["yarali"].filter(func(x): return x[2] == "ald_muhafiz").all(func(x): return x[3]), "yaralı gazi gazi kalır")
	var metin := String(K.get_meta("sonuc"))
	denetle("yaralı" in metin and "Sahadan" in metin and S.tutsak_sayisi() > 0, "zafer metni: " + metin.replace("\n", " | "))
	denetle(K.toplam(o["birlik"]) < top and K._savas_once.is_empty(), "kayıp ve temiz kayıt")
	o = _temiz({"ald_muhafiz": 20}, 20)
	S.durum()["tutsak"] = {2: 5}
	d = K._ordu("haydut", "Deneme çetesi", -1, o["konum"], {"piyade": 60, "okcu": 9, "suvari": 0, "atli_okcu": 0})
	K.ordular.append(d)
	K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": K.savas_kurulumu(d)}
	K.savas_sonucu(false, 0.8, 0.2)
	denetle(S.tutsak_sayisi() == 0 and "yaralı" in String(K.get_meta("sonuc")), "bozgunda esirler dağılır")
	K.remove_meta("sonuc")

func _kayit() -> void:
	_temiz({}, 10)
	S.durum()["yarali"] = [["piyade", 2, "ald_muhafiz", true, false, 3.0]]
	S.durum()["tutsak"] = {-1: 3, 4: 2}
	S.durum()["sifahane"] = {"Aldrenhal": [["okcu", 1, "", false, false, 2.0]]}
	denetle(K.kaydet() and K.yukle(YUVA) and S.yarali_sayisi() == 1 and S.tutsak_sayisi() == 5 and S.durum()["sifahane"]["Aldrenhal"].size() == 1, "kayda geçer")
	K.sifa = {"yarali": [["fil", 9], 4, ["piyade", 1, "yok", true, true, 2.0]], "tutsak": {"a": 3, 99: 4}, "bez": "x", "sifahane": 7}
	denetle(K.kaydet() and K.yukle(YUVA) and S.yarali_sayisi() == 1 and S.tutsak_sayisi() == 0 and int(S.durum()["bez"]) == 0, "bozuk kayıt ayıklanır")
	K.sifa = {}
	denetle(K.kaydet() and K.yukle(YUVA) and S.yarali_sayisi() == 0, "eski kayıt boş başlar")
	K.saat_ekle(24.0 * 4)

func _arayuz() -> void:
	var o := _temiz({"ald_muhafiz": 6}, 10)
	o["yuk"]["kumas"] = 1
	S.durum()["yarali"] = [["piyade", 2, "ald_muhafiz", true, false, 3.0], ["okcu", 1, "", false, false, 2.0]]
	S.durum()["tutsak"] = {-1: 3, 4: 2}
	var e := HaritaArayuz.new()
	add_child(e)
	var bas := func(ad: String) -> bool:
		for b in e._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with(ad) and not b.disabled:
				b.pressed.emit()
				return true
		return false
	e._sifa_penceresi()
	denetle(bas.call("Kumaştan") and int(S.durum()["bez"]) > 0, "sargı düğmesi")
	denetle(bas.call("Orduya çağır") and S.tutsak_sayisi() < 5, "çağır düğmesi")
	denetle(bas.call("Ganimet") and S.durum()["pay"], "pay düğmesi")
	var y: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "sehir")[0]
	e._sifahane_penceresi(y)
	denetle(bas.call("Yaralıları") and S.yarali_sayisi() == 0 and bas.call("Hekim") and S.durum()["hekim"], "şifahane düğmeleri")
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and int(x["lord_no"]) == 2 and x.get("durum", "") != "yenik")[0]
	K.esir_al(d)
	e._esir_penceresi()
	denetle(bas.call("Yönet") and bas.call("Ağırla") and d["agirla"] and bas.call("Fidye") and not d["esir"], "esir lord düğmeleri")
	e.free()
