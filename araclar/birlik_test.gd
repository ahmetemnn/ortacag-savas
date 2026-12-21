extends Node
## 0.55 kültürel birlikler, terfi, teçhizat, gazi, paralı asker, komutan ve kayıt uyumu.
const YUVA := 902057
var K := Kampanya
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
	_veri()
	_terfi()
	_kayip_ve_gazi()
	_parali()
	_garnizon()
	_kayit()
	_arayuz()
	await _savas()
	K.kayit_sil(YUVA)
	print("BİRLİK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _tutarli(o: Dictionary, ad: String) -> void:
	K.kademe_esitle(o)
	for t in B.TURLER:
		var top := 0
		for kd in 3:
			top += int(o["kademe"][t][kd])
			denetle(B.yuva_toplami(o, t, kd) <= int(o["kademe"][t][kd]), "kadro yuvayı aşmaz: %s %s %d" % [ad, t, kd])
		denetle(top == int(o["birlik"][t]), "kademe toplamı: %s %s" % [ad, t])
	for id in B.kadro(o):
		var s: Array = B.kadro(o)[id]
		denetle(int(s[0]) > 0 and int(s[1]) >= 0 and int(s[2]) >= 0 and int(s[1]) + int(s[2]) <= int(s[0]), "gazi ve paralı sayısı: %s" % id)

func _veri() -> void:
	denetle(B.LISTE.size() == 80, "80 birlik: %d" % B.LISTE.size())
	var adlar := {}
	var hedefler := {}
	for id in B.LISTE:
		var b: Array = B.LISTE[id]
		denetle(b.size() == 10 and not adlar.has(b[0]), "ad benzersiz: %s" % b[0])
		adlar[b[0]] = true
		denetle(b[2] in B.TURLER and b[3] in [0, 1, 2] and (b[7] == "" or K.MALLAR.has(b[7])), "alanlar: " + id)
		denetle((b[4] != "") == (b[2] == "piyade"), "silah yalnız yayada: " + id)
		denetle((b[3] == 2) == (b[7] != ""), "yalnız elit teçhizat ister: " + id)
		denetle(B.carpan(id) >= 1.0 and B.carpan(id) <= 1.25, "güç çarpanı ölçülü: " + id)
		for h in b[8]:
			hedefler[h] = true
			denetle(B.var_mi(h) and B.kultur(h) == b[1] and (B.kademe(h) == b[3] + 1 or B.komutan_mi(h)), "terfi yolu: %s → %s" % [id, h])
	for id in B.LISTE:
		if B.kademe(id) > 0:
			denetle(hedefler.has(id), "ulaşılır: " + id)
	for k in 8:
		denetle(B.kulturun(k).size() == 10 and B.kulturun(k).filter(B.komutan_mi).size() == 1, "kültür başına 10 birlik, 1 komutan")
		for t in ["piyade", "okcu"]:
			denetle(not B.yuvadakiler(k, t, 0).is_empty(), "köy gönüllüsü var: %d %s" % [k, t])

func _temiz(n := {}) -> Dictionary:
	var o := K.oyuncu()
	o["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	o["kademe"] = {}
	o["kadro"] = {}
	o["yuk"] = {}
	o.erase("donanim")
	K.altin = 5000
	for t in o["tecrube"]:
		o["tecrube"][t] = 200.0
	K.kademe_esitle(o)
	for id in n:
		K.asker_ekle(o, B.tur(id), n[id], B.kademe(id))
		B.ekle(o, id, n[id])
	return o

func _terfi() -> void:
	var koy: Dictionary = K.yerlesimler.filter(func(y): return y["krallik"] == 1 and y["tur"] == "koy" and not y.get("bagimsiz", false))[0]
	var o := _temiz()
	koy["gonullu"]["piyade"] = 3
	denetle(K.asker_al(koy, "piyade") == "" and B.adet(o, "kar_odun") == 1, "Karvhal köyünden Oduncu gelir")
	_tutarli(o, "toplama")
	denetle(B.terfi_engeli(o, "kar_odun", "piyade", 0, "kar_yemin") != "" and B.terfi_engeli(o, "kar_odun", "piyade", 0, "ald_mizrak") != "", "yolda olmayan birliğe geçilmez")
	var a := K.altin
	denetle(B.terfi_et(o, "kar_odun", "piyade", 0, "kar_balta") == "" and B.adet(o, "kar_balta") == 1 and B.adet(o, "kar_odun") == 0 and K.altin == a - K.yukseltme_bedeli(0), "terfi bir askeri taşır")
	# Teçhizat: bir yük demir dört askeri donatır
	o = _temiz({"kar_balta": 6})
	o["yuk"] = {"demir": 1}
	a = K.altin
	for i in 4:
		denetle(B.terfi_et(o, "kar_balta", "piyade", 1, "kar_yemin") == "", "yükten donanır %d" % i)
	denetle(not o["yuk"].has("demir") and K.altin == a - 4 * K.yukseltme_bedeli(1), "bir yük dört askere yeter")
	a = K.altin
	denetle(B.terfi_et(o, "kar_balta", "piyade", 1, "kar_yemin") == "" and K.altin < a - K.yukseltme_bedeli(1), "yük bitince teçhizat parayla")
	_tutarli(o, "teçhizat")
	# At bedeli ve tür değişimi
	o = _temiz({"ald_silahtar": 1})
	a = K.altin
	denetle(B.terfi_et(o, "ald_silahtar", "piyade", 1, "ald_sovalye") == "" and o["birlik"]["suvari"] == 1 and o["birlik"]["piyade"] == 0 and K.altin <= a - K.yukseltme_bedeli(1) - K.FIYAT["suvari"], "yayadan atlıya at bedeliyle")
	_tutarli(o, "atlı")
	# Engeller hiçbir şey harcamaz
	o = _temiz({"ald_yamak": 1})
	K.altin = 0
	denetle(B.terfi_et(o, "ald_yamak", "piyade", 0, "ald_mizrak") != "" and o["tecrube"]["piyade"] == 200.0 and B.adet(o, "ald_yamak") == 1, "parasız terfi yok")
	K.altin = 5000
	o["tecrube"]["piyade"] = 1.0
	denetle(B.terfi_et(o, "ald_yamak", "piyade", 0, "ald_mizrak") != "" and K.altin == 5000, "tecrübesiz terfi yok")
	# Komutan sınırı
	o = _temiz({"ald_muhafiz": 11})
	denetle(B.terfi_engeli(o, "ald_muhafiz", "piyade", 2, "ald_komutan") != "", "12 askerden az orduya komutan yok")
	K.asker_ekle(o, "piyade", 13, 0)
	var g := K.guc(o)
	denetle(B.terfi_et(o, "ald_muhafiz", "piyade", 2, "ald_komutan") == "" and K.guc(o) > g * 1.02, "komutan orduyu güçlendirir")
	denetle(B.etkin_komutan({"kadro": {"ald_komutan": [4, 0, 0]}, "birlik": {"piyade": 4}}) == 0, "askersiz komutanın etkisi yok")
	denetle(B.terfi_et(o, "ald_muhafiz", "piyade", 2, "ald_komutan") == "" and B.terfi_et(o, "ald_muhafiz", "piyade", 2, "ald_komutan") != "", "12 askere bir komutan")
	_tutarli(o, "komutan")
	# Karma asker kültüre girer; yolu biten ocak askeri karma elit olabilir
	o = _temiz()
	K.asker_ekle(o, "okcu", 1, 0)
	denetle(B.terfi_et(o, "", "okcu", 0, "vel_uzunyay") == "" and B.adet(o, "vel_uzunyay") == 1 and B.karma(o, "okcu", 0) == 0, "karma asker ocağa girer")
	o = _temiz({"ald_okcu": 1})
	denetle(B.karma_terfi(o, "ald_okcu") and B.adet(o, "ald_okcu") == 0 and o["kademe"]["okcu"] == [0, 0, 1], "yolu biten asker karma elit olur")
	o = _temiz({"vel_ulak": 1, "kar_kurt": 1})
	B.kadro(o)["kar_kurt"][2] = 1
	denetle(B.karma_terfi(o, "vel_ulak") and o["kademe"]["suvari"] == [0, 1, 0], "yolsuz atlı karma sırada yükselir")
	denetle(not B.karma_terfi(o, "kar_kurt"), "paralı karma sıraya kaçamaz")
	_tutarli(o, "karma")
	for id in B.LISTE:
		for h in B.LISTE[id][8]:
			var g0: float = K.GUC[B.tur(id)] * (1.0 + K.KADEME_GUC[B.kademe(id)]) * B.carpan(id)
			var g1: float = K.GUC[B.tur(h)] * (1.0 + K.KADEME_GUC[B.kademe(h)]) * B.carpan(h)
			denetle(g1 > g0, "terfi güçlendirir: %s → %s" % [id, h])
	# Seçkin asker daha pahalı ve daha güçlü
	o = _temiz()
	K.asker_ekle(o, "piyade", 10, 2)
	g = K.guc(o)
	var m := K.gunluk_maas()
	o = _temiz({"ost_duvar": 10})
	denetle(K.guc(o) > g and K.guc(o) < g * 1.25 and K.gunluk_maas() > m, "seçkin birlik ölçülü güçlü ve pahalı")

func _kayip_ve_gazi() -> void:
	var o := _temiz({"hal_lejyon": 20, "hal_kartal": 10, "hal_kohort": 10})
	K.asker_ekle(o, "piyade", 20, 1)
	denetle(B.savas_gordu(o, 1.0, 100.0) == 0, "kolay savaş gazi yapmaz")
	var yeni := 0
	for i in 5:
		yeni += B.savas_gordu(o, 100.0, 100.0)
	denetle(yeni > 0 and B.gazi_sayisi(o) == yeni, "zorlu savaş gazi yapar: %d" % yeni)
	var kadrolu := 0
	for i in 200:
		o = _temiz({"hal_lejyon": 10})
		K.asker_ekle(o, "piyade", 10, 1)
		K._kayip(o, 10)
		_tutarli(o, "kayıp") if i < 5 else K.kademe_esitle(o)
		kadrolu += 10 - B.adet(o, "hal_lejyon")
	denetle(absf(kadrolu / 200.0 - 5.0) < 0.6, "kayıp karma ve ocak askerine eşit düşer: %.2f" % (kadrolu / 200.0))
	K._kayip(o, 999)
	K.kademe_esitle(o)
	denetle(B.kadro(o).is_empty(), "ordu bitince kadro boşalır")

func _parali() -> void:
	var o := _temiz()
	K.un = 200
	var sehirler: Array = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and not B.parali_teklif(y).is_empty())
	denetle(sehirler.size() > 8 and sehirler.size() < 32, "bazı şehirlerde bölük var: %d" % sehirler.size())
	var y: Dictionary = sehirler[0]
	var t := B.parali_teklif(y)
	denetle(t == B.parali_teklif(y), "teklif değişmez")
	var a := K.altin
	denetle(B.parali_tut(y) == "" and B.adet(o, t["id"]) == t["sayi"] and K.altin == a - t["bedel"], "bölük tutulur")
	denetle(B.parali_teklif(y).is_empty() and B.parali_tut(y) != "", "aynı hafta ikinci bölük yok")
	var m := K.gunluk_maas()
	B.kadro(o)[t["id"]][2] = 0
	denetle(K.gunluk_maas() < m, "paralı fazladan maaş ister")
	B.kadro(o)[t["id"]][2] = t["sayi"]
	K.asker_ekle(o, "piyade", 5, 0)
	denetle(B.parali_dagil(o) == t["sayi"] and K.toplam(o["birlik"]) == 5, "maaşsız bölük dağılır, ötekiler kalır")
	_tutarli(o, "paralı")

func _garnizon() -> void:
	var y: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "kale")[0]
	y["sahip"] = "Sen"
	var o := _temiz({"ald_muhafiz": 3})
	B.kadro(o)["ald_muhafiz"][1] = 1
	var once := int(K.garnizon(y)["piyade"])
	denetle(B.garnizona_birak(o, y, "ald_muhafiz") != "", "dolu garnizon almaz") if K.toplam(K.garnizon(y)) >= K.garnizon_siniri(y) else null
	K.garnizon(y)["okcu"] = 0
	K.garnizon(y)["suvari"] = 0
	B.kadro(o)["ald_muhafiz"][2] = 1
	denetle(B.garnizona_birak(o, y, "ald_muhafiz") == "" and B.garnizona_birak(o, y, "ald_muhafiz") == "" and B.garnizona_birak(o, y, "ald_muhafiz") != "", "paralı surda beklemez")
	B.kadro(o)["ald_muhafiz"][2] = 0
	denetle(K.gunluk_maas() > 6, "garnizondaki elit yarım maaş alır: %d" % K.gunluk_maas())
	denetle(B.garnizona_birak(o, y, "ald_muhafiz") == "", "garnizona bırakılır")
	denetle(int(K.garnizon(y)["piyade"]) == once + 3 and K.toplam(o["birlik"]) == 0, "garnizon sayısı")
	denetle(B.garnizondan_al(o, y, "ald_muhafiz") and B.adet(o, "ald_muhafiz") == 1 and o["kademe"]["piyade"][2] == 1, "garnizondan rütbesiyle döner")
	K.garnizon(y)["piyade"] = 1
	denetle(int(B.garnizon_kadrosu(y).get("ald_muhafiz", [0])[0]) <= 1, "garnizon kaybı kadroya yansır")
	# Kayıp milis ve ocak askerine oranla düşer
	var kalan := 0
	for i in 200:
		K.garnizon(y)["piyade"] = 20
		y["garnizon_kadro"] = {"ald_muhafiz": [10, 0, 0]}
		y["garnizon_sayi"] = K.garnizon(y).duplicate()
		K.garnizon(y)["piyade"] = 10
		kalan += int(B.garnizon_kadrosu(y).get("ald_muhafiz", [0])[0])
	denetle(absf(kalan / 200.0 - 5.0) < 0.6, "garnizon kaybı oranlı: %.2f" % (kalan / 200.0))
	y["sahip"] = ""
	denetle(B.garnizon_kadrosu(y).is_empty() and not y.has("garnizon_kadro"), "yitirilen kalede kadro kalmaz")
	_tutarli(o, "garnizon")

func _kayit() -> void:
	var o := _temiz({"dra_volkan": 2, "dra_cekic": 3})
	denetle(K.kaydet() and K.yukle(YUVA) and B.adet(K.oyuncu(), "dra_volkan") == 2, "kadro kayda geçer")
	o = K.oyuncu()
	o["kadro"] = {"yok_boyle": [3, 0, 0], "dra_cekic": [99, 200, 5], "dra_kor": "bozuk"}
	denetle(K.kaydet() and K.yukle(YUVA), "bozuk kadro yüklenir")
	_tutarli(K.oyuncu(), "bozuk kayıt")
	K.oyuncu().erase("kadro")
	denetle(K.kaydet() and K.yukle(YUVA) and K.guc(K.oyuncu()) > 0.0 and K.gunluk_maas() > 0, "kadrosuz eski kayıt çalışır")

func _arayuz() -> void:
	var o := _temiz({"ald_silahtar": 2, "ald_okcu": 1, "ald_komutan": 1})
	K.asker_ekle(o, "piyade", 3, 0)
	B.kadro(o)["ald_silahtar"][1] = 1
	var e := HaritaArayuz.new()
	add_child(e)
	e._ordu_penceresi()
	var yazi := ""
	for l in e._pencere.find_children("*", "Label", true, false):
		yazi += l.text + "\n"
	denetle("Silahtar" in yazi and "1 gazi" in yazi and "Sancak beyi" in yazi, "ordu ekranı ocakları gösterir")
	e._birlik_yollari("ald_silahtar")
	var bas := false
	for b in e._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with("Yeminli şövalye"):
			b.pressed.emit()
			bas = true
			break
	denetle(bas and B.adet(o, "ald_sovalye") == 1, "terfi düğmesi")
	e._karma_terfi("piyade", 0)
	denetle(e._pencere.find_children("*", "Button", true, false).size() >= 4, "karma terfi seçenekleri")
	for id in ["ald_yamak", "vel_porsuk", "piyade"]:
		Ansiklopedi.sekme = "asker"
		Ansiklopedi.secim = id
		Ansiklopedi.ac(e)
		denetle(e.pencere_acik(), "ansiklopedi sayfası: " + id)
	e.free()

func _savas() -> void:
	var o := _temiz({"kar_buzkiran": 4, "kar_kalkan": 4, "vel_uzunyay": 4, "ald_sovalye": 2, "tuv_golge": 2, "kar_jarl": 1})
	B.kadro(o)["kar_buzkiran"][1] = 4
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 5)[0]
	var kur := K.savas_kurulumu(d)
	denetle(kur["m_kadro"]["piyade"].size() == 9 and kur["m_komutan"] == 1, "kurulumda kadro")
	var kale: Dictionary = K.yerlesimler.filter(func(x): return x["tur"] == "kale")[3]
	var kk := K.kusatma_kurulumu(kale)
	for t in B.TURLER:
		denetle(kk["m_kadro"][t].size() == int(kk["muttefik"][t]), "kuşatmada kadro sayıya uyar: " + t)
	denetle(kk["m_kadro"]["piyade"].any(func(x): return x[0] == "ald_sovalye"), "attan inen şövalye yaya safta")
	denetle(B.alan_adi(5, "piyade", "balta", 0) != "" and B.alan_adi(-1, "piyade", "balta", 0) == "", "düşman birlik adı")
	K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": kur}
	var ana = load("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	for i in 4:
		await get_tree().process_frame
	var adlar := {}
	var can := 0.0
	for x in Savasci.hepsi:
		if x.takim == 0:
			adlar[x.tur_adi] = int(adlar.get(x.tur_adi, 0)) + 1
			if x.tur_adi == "Buzkıran (gazi)":
				can = x.can
				denetle(x.azami_can >= 132.0 and is_equal_approx(x.can, x.azami_can), "seçkin can: %.0f/%.0f" % [x.can, x.azami_can])
	print("  savaş alanı: ", adlar)
	adlar.erase("Sen")
	var beklenen := ["Buzkıran (gazi)", "Geçit bekçisi", "Klan reisi", "Uzun yaylı", "Yeminli şövalye", "Boran okçusu"]
	# Sahne, cihazın asker sınırına göre orduyu seyreltir; hepsi kadrodan gelmeli
	denetle(adlar.size() >= 4 and adlar.keys().all(func(x): return x in beklenen), "ocaklar savaş alanında")
	K.bekleyen_savas = {}
	ana.free()
