extends Node
## 0.87: suç ve aranma, kapı, rüşvet, haraç, yağma, kervan, avcılar, kelle, af, kefaret, sığınak, sözleşme, kayıt, pencereler.
const YUVA := 902094
const N := preload("res://kod/kampanya/kanun.gd")
const NA := preload("res://kod/kampanya/kanun_arayuz.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _yeni(bas := "tuccar") -> void:
	K.yeni_oyun(bas, 0, false)
	K.altin = 10000
	K.oyuncu()["birlik"] = {"piyade": 40, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())

func _yer(tur: String, k := -1) -> Dictionary:
	for y in K.yerlesimler:
		if y["tur"] == tur and not y.get("bagimsiz", false) and (k < 0 or y["krallik"] == k):
			return y
	return {}

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	_yeni()
	seed(87)
	_aranma()
	_koyler()
	_kervan()
	_avci()
	_kelle()
	_af()
	_siginak()
	_sozlesme()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("KANUN · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _aranma() -> void:
	var y := _yer("sehir", 0)
	denetle(N.odul() == 0 and N.kapi_engeli(y) == "" and not K.oyuncuya_dusman(0), "temiz başlar")
	N.suc(0, 30.0)
	denetle(N.seviye(0) == 1 and N.kapi_engeli(y) == "", "şüpheliye kapı açık")
	N.suc(0, 20.0)
	denetle(N.seviye(0) == 2 and N.kapi_engeli(y) != "" and K.Ticaret.pazar_engeli(y) != "" and SehirSahnesi.engel(y) != "", "aranana kapı ve pazar kapalı")
	denetle(N.kapi_engeli(_yer("koy", 0)) == "" and N.kapi_engeli(_yer("sehir", 1)) == "", "köy ve başka ülke açık")
	denetle(not K.oyuncuya_dusman(0) and K.parali_olabilir(0) != "" and K.vasal_olabilir(0) != "", "arayan ülke işe almaz")
	var girdi := 0
	for i in 40:
		N.durum()["rusvet"] = {}
		N.durum()["aranma"][0] = 50.0
		var r := N.rusvet_ver(y)
		if r[1]:
			girdi += 1
			denetle(N.kapi_engeli(y) == "", "rüşvet kapıyı açar")
		else:
			denetle(N.aranma(0) > 50.0, "yakalanan rüşvet suçtur")
	denetle(girdi > 15 and girdi < 40, "rüşvet şansı %d/40" % girdi)
	N.durum()["aranma"][0] = 80.0
	denetle(K.oyuncuya_dusman(0) and not K.oyuncuya_dusman(1), "azılıya ordular düşman")
	var once: int = K.altin
	var c := N.ceza(0)
	denetle(N.ceza_ode(0) == "" and K.altin == once - c and N.aranma(0) == 0.0 and not K.oyuncuya_dusman(0), "ceza siler")
	N.suc(3, 10.0)
	N.gunluk()
	denetle(N.aranma(3) < 10.0, "suç soğur")
	N.suc(K.OYUNCU_K, 50.0)
	N.suc(-1, 50.0)
	denetle(N.aranma(K.OYUNCU_K) == 0.0, "yalnız sekiz saray arar")
	K.kanun = {}

func _koyler() -> void:
	var y := _yer("koy", 2)
	y["refah"] = 300.0
	var altin: int = K.altin
	var r := N.harac_iste(y)
	denetle(r[0] == "" and N.aranma(2) > 5.0 and N.harac_iste(y)[0] != "", "haraç bir kez")
	denetle(K.altin >= altin, "haraç para götürmez")
	N.durum()["harac"] = {}
	var g: float = K.KoyYasami.guven(y)
	altin = K.altin
	var o := N.yagma_ordusu(y)
	denetle(not o.is_empty() and K.dusman_mi(K.oyuncu(), o) and K.toplam(o["birlik"]) == N.milis(y), "milis savunur")
	K.oyuncu_yendi(o)
	K.yenildi(o)
	denetle(K.altin > altin and K.refah(y) < 200.0 and N.aranma(2) > 30.0 and K.KoyYasami.guven(y) <= g and K.ordu_bul(o["id"]).is_empty(), "yağma sonucu")
	N.durum()["harac"] = {}
	o = N.yagma_ordusu(y)
	K.Kesif.kampa_don(o)
	denetle(K.ordu_bul(o["id"]).is_empty(), "kaçılan milis haritada kalmaz")
	N.durum()["harac"] = {}
	o = N.yagma_ordusu(y)
	N.gunluk()
	denetle(K.ordu_bul(o["id"]).is_empty(), "yarım kalan soygun temizlenir")
	K.kanun = {}
	var bk: Dictionary = K.yerlesimler.filter(func(v): return v["tur"] == "koy" and v.get("bagimsiz", false))[0]
	N.harac_iste(bk)
	denetle(range(8).all(func(k): return N.aranma(k) == 0.0), "bağımsız köy hiçbir sarayda suç yazmaz")
	K.kanun = {}
	K.statu = "vasal"
	K.oyuncu_krallik = 2
	denetle(N.koy_engeli(y) != "" and N.koy_engeli(_yer("koy", 3)) == "", "kendi ülkesi korunur")
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1

func _kervan() -> void:
	K.Kesif.durum()["hal"] = "pusu"
	var p: Vector2 = K.oyuncu()["konum"]
	var t := {}
	for i in 400:
		t = N.kervan_gecti()
		if not t.is_empty():
			break
	denetle(not t.is_empty() and t["krallik"] == K.bolge(p.x, p.y), "pusuda kervan geçer")
	denetle(range(200).all(func(_i): return N.kervan_gecti().is_empty()), "aynı gün ikinci kervan geçmez")
	K.oyuncu()["yuk"] = {}
	K.oyuncu()["katir"] = 30
	var o := N.kervan_ordusu(t)
	denetle(K.Kesif.pusuya_dustu(o), "pusudaki kervan baskın yer")
	K.oyuncu_yendi(o)
	K.yenildi(o)
	for m in t["yuk"]:
		denetle(int(K.yuk(K.oyuncu()).get(m, 0)) > 0, "kervan yükü alınır " + m)
	denetle(N.aranma(t["krallik"]) >= 20.0, "kervan suçtur")
	K.Kesif.durum()["hal"] = ""
	denetle(N.kervan_gecti().is_empty(), "pusu yoksa kervan yok")
	K.kanun = {}

func _avci() -> void:
	N.suc(1, 60.0)
	denetle(N.odul() >= N.AVCI_ODUL, "ödül birikir")
	for i in 200:
		N._avci_gunu()
	var a := N.avcilar()
	denetle(a.is_empty() or K.gun() >= N.AVCI_ARA, "ara dolmadan avcı çıkmaz")
	N.durum()["avci"] = -99
	for i in 200:
		N._avci_gunu()
		if not N.avcilar().is_empty(): break
	a = N.avcilar()
	denetle(not a.is_empty() and K.dusman_mi(K.oyuncu(), a), "avcı çıkar")
	var h = load("res://kod/kampanya/harita.gd").new()
	h.K = K
	a["birlik"] = {"piyade": 8, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.oyuncu()["kacis"] = 0.0
	h._yz_karar(a)
	denetle(a["durum"] == "kovala" and int(a["takip"]) == int(K.oyuncu()["id"]), "avcı güce bakmadan kovalar")
	K.Kesif.durum()["hal"] = "pusu"
	a["konum"] = K.oyuncu()["konum"] + Vector2(20, 0)
	h._yz_karar(a)
	denetle(a["durum"] == "bekle", "pusu izi kaybettirir")
	K.Kesif.durum()["hal"] = ""
	h.free()
	var lord: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord")[0]
	denetle(not K.dusman_mi(lord, a), "lordlar avcıya karışmaz")
	K.statu = "haydut"
	denetle(K.dusman_mi(K.oyuncu(), a), "haydut reisine de düşman")
	K.statu = "bagimsiz"
	var metin: String = K.yenilgi_uygula(a)
	denetle("zindan" in metin and N.aranma(1) < 30.0 and N.avcilar().is_empty(), "avcıya yenilen cezasını çeker")
	N.suc(1, 60.0)
	a = N.avci_cikar()
	K.oyuncu_yendi(a)
	K.yenildi(a)
	denetle(N.avcilar().is_empty(), "yenilen avcı gider")
	a = N.avci_cikar()
	a["avci"] = K.gun() - 1
	N._avci_gunu()
	denetle(N.avcilar().is_empty(), "süresi dolan avcı gider")
	K.kanun = {}
	_doldur()

func _doldur() -> void:
	K.altin = 10000
	K.oyuncu()["birlik"] = {"piyade": 40, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())

func _kelle() -> void:
	var y := {}
	for s in K.yerlesimler:
		if s["tur"] == "sehir" and not N.kelle_ilani(s).is_empty():
			y = s
			break
	denetle(not y.is_empty(), "bazı şehirlerde ilan var")
	var t := N.kelle_ilani(y)
	denetle(N.kelle_ilani(y) == t and N.kelle_al(y) == "" and N.kelle_ilani(y).is_empty() and N.kelle_al(y) != "", "ilan bir kez alınır")
	var o: Dictionary = K.ordu_bul(int(N.durum()["kelle"]["id"]))
	N.suc(t["krallik"], 30.0)
	var once: int = K.altin
	K.oyuncu_yendi(o)
	K.yenildi(o)
	denetle(K.altin == once + int(t["odul"]) and N.durum()["kelle"].is_empty() and is_equal_approx(N.aranma(t["krallik"]), 15.0), "ödül ödenir, suç azalır")
	N.durum()["kelle"] = {"ad": "X", "id": 999999, "odul": 5, "krallik": 0, "bitis": K.gun() + 5}
	N._kelle_gunu()
	denetle(N.durum()["kelle"].is_empty(), "kaybolan ilan düşer")
	K.kanun = {}

func _af() -> void:
	N.suc(4, 50.0)
	denetle(N.kefaret_al(4) == "" and N.kefaret_al(4) != "", "bir kefaret")
	for i in N.KEFARET_CETE:
		var h: Dictionary = K._ordu("haydut", "Çete", -1, K.oyuncu()["konum"], {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0})
		K.oyuncu_yendi(h)
	denetle(N.aranma(4) == 0.0 and N.durum()["kefaret"].is_empty(), "kefaret siler")
	N.suc(4, 25.0)
	N.kefaret_al(4)
	N.suc(4, 40.0)
	for i in N.KEFARET_CETE:
		K.oyuncu_yendi(K._ordu("haydut", "Çete", -1, K.oyuncu()["konum"], {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0}))
	denetle(is_equal_approx(N.aranma(4), 40.0), "kefaret sonraki suçu silmez")
	K.kanun = {}
	# Yalnız azılılıktan doğan düşmanlık: barış satılmaz, kuşatma savaş ilanıdır
	N.suc(2, 90.0)
	K.altin = 5000
	denetle("ceza" in K.baris_teklif(2, true) and K.altin == 5000, "azılıya barış satılmaz")
	var kale := _yer("kale", 2)
	var eski_yer: Vector2 = K.oyuncu()["konum"]
	K.oyuncu()["konum"] = kale["konum"] + Vector2(1, 1)
	denetle(K.Kusatma.kur(kale) == "" and K.kisisel_dusman.has(2), "kuşatma savaş ilanıdır")
	N.durum()["aranma"][2] = 0.0
	denetle(K.Kusatma.gecerli(kale), "suç soğuyunca kuşatma sürer")
	K.Kusatma.kaldir()
	K.oyuncu()["konum"] = eski_yer
	for k in 3:
		N.suc(k, 95.0)
	N.gunluk()
	denetle(K.statu == "haydut" and K.oyuncuya_dusman(6), "üç sarayda azılı olan haydut ilan edilir")
	K.altin = 10000
	K.kisisel_dusman = [5]
	var b := N.af_bedeli()
	denetle(b > N.HAYDUT_AF and N.genel_af(5) == "" and K.statu == "bagimsiz" and K.altin == 10000 - b, "genel af")
	denetle(not K.kisisel_dusman.has(5), "affeden sarayla savaş biter")
	denetle(N.aranma(5) == 0.0 and N.aranma(0) < N.ARANIYOR and not K.oyuncuya_dusman(0), "aftan sonra kovalanmaz")
	N.gunluk()
	denetle(K.statu == "bagimsiz", "af hemen bozulmaz")
	_yeni("haydut")
	denetle(K.statu == "haydut" and is_equal_approx(N.aranma(0), N.HAYDUT_ARANMA), "haydut aranarak başlar")
	denetle(N.yandas_engeli() != "", "kalabalık çeteye katılmazlar")
	K.oyuncu()["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	denetle(N.yandas_al() == "" and K.toplam(K.oyuncu()["birlik"]) == 7 and N.yandas_al() != "", "adamsız hayduda kamptan yedi kişi katılır")
	N.genel_af(1)
	denetle(K.Ticaret.pazar_engeli(_yer("sehir", 1)) == "" and K.gonullu_fiyat(_yer("koy", 1), "piyade") < 60, "affedilen haydut ticaret yapar")
	_yeni()

func _siginak() -> void:
	var o: Dictionary = K.oyuncu()
	o["konum"] = _yer("koy")["konum"]
	denetle(N.siginak_engeli() != "", "köy dibinde olmaz")
	var bulundu := false
	for i in 3000:
		o["konum"] = Vector2(randf_range(-200, 200), randf_range(-200, 200))
		if K.gecilir_mi(o["konum"]) and N.siginak_engeli() == "":
			bulundu = true
			break
	denetle(bulundu and N.siginak_kur() == "" and N.siginakta() and N.siginak_kur() != "", "kurulur")
	denetle(N.kasa(5000) == "" and int(N.siginak()["kasa"]) == 1500, "kasa sınırlı")
	denetle(N.kasa(-500) == "" and int(N.siginak()["kasa"]) == 1000, "çekilir")
	var once: int = K.toplam(o["birlik"])
	o["birlik"]["piyade"] = 5
	K.kademe_esitle(o)
	N.siginak()["adam"] = 6
	denetle(N.adam_al(5) == "" and K.toplam(o["birlik"]) == 10 and int(N.siginak()["adam"]) == 1, "adam alınır")
	o["yuk"] = {"demir": 4}
	var altin: int = K.altin
	var f := N.calinti_degeri()
	denetle(f > 0 and N.calinti_sat() == "" and K.altin == altin + f and K.yuk(o).is_empty(), "aracı alır")
	denetle(N.siginak_buyut() == "" and int(N.siginak()["seviye"]) == 2, "büyür")
	N.baskin_baslat()
	var b := N._baskin_ordusu()
	denetle(K.dusman_mi(o, b), "bekçiler düşman")
	K.oyuncu_yendi(b)
	K.yenildi(b)
	denetle(int(N.siginak()["baskin"]) == 0, "baskın savuşturulur")
	for i in 2:
		N.baskin_baslat()
		N.siginak()["baskin"] = K.gun() - 1
		if K.gun() <= 1:
			N.siginak()["baskin"] = 1
			K.saat += 48.0
		N._siginak_gunu()
	denetle(N.siginak().is_empty() and N._baskin_ordusu().is_empty(), "savunulmayan sığınak yanar")
	denetle(once > 0, "ordu vardı")
	_doldur()
	K.kanun = {}

func _sozlesme() -> void:
	K.statu = "bagimsiz"
	K.kisisel_dusman = []
	var altin: int = K.altin
	denetle(K.parali_ol(3) == "" and K.altin == altin + N.pesinat(), "peşinat")
	K.savaslar = [[3, 5, 1, 0, 0]]
	var l: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 5)[0]
	K.oyuncu_yendi(l)
	denetle(int(N.sozlesme()["zafer"]) == 1, "zafer sayılır")
	N.sozlesme()["bitis"] = K.gun()
	altin = K.altin
	N._sozlesme_gunu()
	denetle(K.altin == altin + 280 and int(N.durum()["itibar"]) == 1 and int(N.sozlesme()["zafer"]) == 0, "prim ve yenileme")
	denetle(N.sozlesme()["serbest"] and N.dogrula(K.kanun)["sozlesme"]["serbest"], "süresini dolduran serbesttir")
	altin = K.altin
	var iliski: int = K.iliski[3]
	denetle(K.ayril() == "" and K.altin == altin and int(N.durum()["itibar"]) == 1 and K.iliski[3] == iliski and K.parali_olabilir(4) == "", "süresini dolduran cezasız ayrılır")
	K.kanun = {}
	K.statu = "parali"
	K.oyuncu_krallik = 3
	denetle(N.sozlesme()["serbest"] and K.ayril() == "" and K.parali_olabilir(4) == "", "eski kayıttaki paralı asker cezasız ayrılır")
	K.parali_ol(3)
	N.durum()["itibar"] = 1
	N.fethetti()
	denetle(int(N.sozlesme()["zafer"]) == 2, "alınan kale sayılır")
	N.sozlesme()["pesin"] = 100
	altin = K.altin
	denetle(K.ayril() == "" and K.altin == altin - 100 and int(N.durum()["itibar"]) == 0 and K.parali_olabilir(4) != "", "erken bozan öder")
	N.durum()["bozdu"] = -99
	denetle(K.parali_olabilir(4) == "", "süre geçince anlaşılır")
	K.savaslar = []
	K.kanun = {}

func _kayit() -> void:
	N.suc(2, 33.0)
	N.durum()["siginak"] = {"konum": Vector2(5, 7), "seviye": 2, "kasa": 700, "adam": 3, "gun": 1, "baskin": 0}
	N.durum()["harac"]["X"] = 1
	N.durum()["itibar"] = 2
	var once: Dictionary = K.kanun.duplicate(true)
	K.kaydet()
	K.kanun = {}
	denetle(K.yukle(YUVA) and K.kanun == once, "kayıt birebir")
	for v in [null, 5, {}, {"aranma": [1, 2]}, {"aranma": "x"}]:
		denetle(N.dogrula(v) == {}, "bozuk kayıt boş %s" % [v])
	var d := N.dogrula({"aranma": [INF, 500, "a", 1, 2, 3, 4, 5], "siginak": {"konum": Vector2.INF}, "kelle": {"ad": 3}, "kefaret": {"krallik": 40}, "itibar": 99, "sozlesme": 4})
	denetle(d["aranma"][0] == 0.0 and d["aranma"][1] == 100.0 and d["siginak"].is_empty() and d["kelle"].is_empty() and d["kefaret"].is_empty() and d["itibar"] == N.AZAMI_ITIBAR, "bozuk alanlar ayıklanır")

func _pencere() -> void:
	var a = load("res://kod/kampanya/harita_arayuz.gd").new()
	add_child(a)
	a.set_process(false)
	await get_tree().process_frame
	var var_mi := func(ad: String) -> bool:
		return a.find_children("*", "Button", true, false).any(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion() and (b.text.strip_edges().begins_with(ad) or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(ad))))
	N.suc(0, 60.0)
	NA.ac(a)
	await get_tree().process_frame
	denetle(var_mi.call("Cezanı öde") and var_mi.call("Kefaret"), "namın penceresi")
	a.yerlesim_ac(_yer("sehir", 0))
	await get_tree().process_frame
	denetle(var_mi.call("Rüşvet") and not var_mi.call("Pazar"), "kapıda durdurulur")
	a.yerlesim_ac(_yer("koy", 0))
	await get_tree().process_frame
	denetle(var_mi.call("Köyü sıkıştır"), "köy düğmesi")
	NA.koy(a, _yer("koy", 0))
	await get_tree().process_frame
	denetle(var_mi.call("Yağmala"), "köy penceresi")
	NA.kervan(a, {"krallik": 1, "koruma": 10, "yuk": {"tuz": 3}})
	NA.siginak_ac(a)
	await get_tree().process_frame
	denetle(var_mi.call("Kasaya koy"), "sığınak penceresi")
	K.statu = "haydut"
	NA.ac(a)
	a._krallik_gorusme(2, {})
	await get_tree().process_frame
	denetle(var_mi.call("Genel af"), "af düğmesi")
	K.statu = "bagimsiz"
	a.queue_free()
