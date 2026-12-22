extends Node
## 0.85: tasarım, maliyet, nitelik dağılımı, ekonomi, kuşanma, ad, nam, eritme, kayıt, pencere.
const YUVA := 902090
const D := preload("res://kod/kampanya/demirci.gd")
const DA := preload("res://kod/kampanya/demirci_arayuz.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("lord", 0, false)
	seed(85)
	_tasarim()
	_nitelik()
	_ekonomi()
	_dov()
	_nam()
	_erit()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("DEMİRCİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _hepsi() -> Array:
	for n in D.NADIR:
		D.nadir_ekle(n)
	var l: Array = []
	for t in D.TURLER:
		for m in D.malzemeler(t):
			for d in D.DENGE:
				for s in D.SUS:
					l.append({"tur": t, "malzeme": m, "denge": d, "sus": s})
	return l

func _doldur(t: Dictionary) -> void:
	K.altin = 50000
	K.oyuncu()["katir"] = 50
	K.oyuncu()["yuk"] = D.maliyet(t)["mal"].duplicate()
	if D.NADIR.has(t["malzeme"]):
		D.durum()["nadir"][t["malzeme"]] = 1

func _tasarim() -> void:
	var l := _hepsi()
	denetle(l.size() > 200, "tasarım çeşidi (%d)" % l.size())
	for t in l:
		K.oyuncu()["yuk"] = {}
		denetle(D.engel(t).begins_with("Eksik"), "malzemesiz dövülmez")
		_doldur(t)
		if D.engel(t) != "":
			denetle(false, "malzemeyle dövülür %s %s" % [t, D.engel(t)])
		var o := D.onizleme(t)
		if not (o["en_az"] < o["iyi"] and o["iyi"] < o["en_cok"] and o["agirlik"] > 0.0):
			denetle(false, "önizleme sırası %s" % t)
		# Katalogun en iyisini aşırı geçmesin
		var en := 0.0
		for id in Esyalar.LISTE:
			if Esyalar.LISTE[id][1] == D.TURLER[t["tur"]][1]:
				en = maxf(en, Esyalar.LISTE[id][5])
		if (o["en_cok"] > 1.68) if en < 2.0 else (o["en_cok"] / en > 1.45):
			denetle(false, "aşırı güçlü %s %.2f / %.2f" % [t, o["en_cok"], en])
	denetle(D.engel({"tur": "yay", "malzeme": "gok", "denge": "hafif", "sus": "sade"}) != "", "göktaşından yay olmaz")

func _nitelik() -> void:
	var t := {"tur": "kilic", "malzeme": "demir", "denge": "dengeli", "sus": "sade"}
	K.yetenek["zanaat"] = 0
	var acemi := D.sanslar(t)
	K.yetenek["zanaat"] = 120
	var usta := D.sanslar(t)
	K.yetenek["zanaat"] = 0
	denetle(absf(acemi.reduce(func(a, b): return a + b) - 1.0) < 0.001, "olasılıklar bir eder")
	denetle(acemi[5] < 0.01 and usta[5] > 0.05 and usta[0] < 0.02 and acemi[0] > usta[0], "ustalık niteliği yükseltir %s %s" % [acemi, usta])

## Pazardan alıp dövüp satmak ortalamada para basmaz (saat başına küçük kâr usta için olabilir).
func _ekonomi() -> void:
	for beceri in [0, 80, 150]:
		K.yetenek["zanaat"] = beceri
		for t in [{"tur": "kilic", "malzeme": "demir", "denge": "dengeli", "sus": "sade"}, {"tur": "zirh", "malzeme": "celik", "denge": "dengeli", "sus": "gumus"}, {"tur": "iki_elli", "malzeme": "celik", "denge": "agir", "sus": "deri"}, {"tur": "yay", "malzeme": "celik", "denge": "hafif", "sus": "sade"}]:
			var s := D.sanslar(t)
			var satis := 0.0
			for i in 6:
				satis += s[i] * D._masraf(t) * 1.9 * D.FIYAT_PAYI[i] * D.SUS[t["sus"]][3] * 0.45
			denetle(satis < D._masraf(t) * 1.45, "zanaat %d %s: satış %.0f, masraf %d" % [beceri, t["tur"], satis, D._masraf(t)])
	K.yetenek["zanaat"] = 0

func _dov() -> void:
	for t in [{"tur": "kilic", "malzeme": "celik", "denge": "dengeli", "sus": "deri"}, {"tur": "zirh", "malzeme": "kul", "denge": "agir", "sus": "sade"}, {"tur": "yay", "malzeme": "kemik", "denge": "hafif", "sus": "gumus"}, {"tur": "kalkan", "malzeme": "demir", "denge": "agir", "sus": "sade"}]:
		_doldur(t)
		var altin: int = K.altin
		var saat: float = K.saat
		var r := D.dov(t)
		denetle(r[0] == "" and int(K.envanter.get(r[1], 0)) == 1, "dövüldü %s" % r)
		denetle(K.yuk(K.oyuncu()).is_empty() and K.altin < altin and K.saat >= saat + 8.0, "malzeme, altın ve zaman gider")
		var id: String = r[1]
		denetle(Esyalar.var_mi(id) and Esyalar.deger(id) > 1.0 and Esyalar.fiyat(id) > 0 and Esyalar.aciklama(id).contains(D.NITELIK[D.kayit(id)["nitelik"]]), "katalogdan okunur")
		denetle(K.esya_kusan(id) == "", "kuşanılır")
	var g: Dictionary = K.oyuncu_gelisimi("kilic")
	denetle(K.kusanilan.values().filter(func(x): return Esyalar.tur(x) == "tek_el").size() == 1, "yay ve kalkan kılıcı indirmez")
	denetle(g["hasar"] > 1.1 and g["zirh"] >= 2, "savaşta sayılır %s" % g["hasar"])
	var id: String = K.kusanilan["govde"]
	denetle(D.adlandir(id, "  Kış\nbağrı%: ") == "" and Esyalar.ad(id) == "Kış bağrı", "ad temizlenir")
	denetle(D.adlandir(id, " ") != "" and D.ad_oner(id).length() > 3, "boş ad olmaz")
	# Şehirde satılıp geri alınabilir
	var y: Dictionary = K.yerlesimler.filter(func(z): return z["tur"] == "sehir")[0]
	K.esya_cikar("govde")
	K.dukkan(y)
	K.esya_sat(y, id)
	denetle(int(y["dukkan"].get(id, 0)) == 1 and K.esya_satin_al(y, id) == "" and Esyalar.ad(id) == "Kış bağrı", "satıp geri alma")
	K.esya_kusan(id)

func _nam() -> void:
	var id: String = K.kusanilan["govde"]
	var once := Esyalar.deger(id)
	for i in 10:
		D.yendin({"tur": "haydut"})
	denetle(D.nam(id) == "Tanınan" and Esyalar.deger(id) > once and Esyalar.aciklama(id).contains("Tanınan"), "on zaferde nam")
	seed(3)
	D.durum()["nadir"] = {}
	for i in 60:
		D.yendin({"tur": "lord"})
	denetle(not D.durum()["nadir"].is_empty(), "lordlardan nadir malzeme")

func _erit() -> void:
	K.envanter["kusatma_kalkani"] = 1
	K.oyuncu()["yuk"] = {}
	denetle(D.erit("kusatma_kalkani") == "" and K.yuk(K.oyuncu())["demir"] == 3 and not K.envanter.has("kusatma_kalkani"), "eritilir")
	denetle(D.erit("yun_pelerin") != "", "pelerin erimez")
	for x in Esyalar.LISTE:
		denetle(D.erit_kazanci(x) * 60 <= Esyalar.fiyat(x) * 0.75 + 1, "eritmek alıştan kârlı değil: " + x)

func _kayit() -> void:
	var once: Dictionary = K.ozel_esya.duplicate(true)
	var kus: Dictionary = K.kusanilan.duplicate()
	K.ozel_esya["ozel:77"] = once.values()[0].duplicate()  # hiçbir yerde yok
	K.envanter["ozel:88"] = 1  # kaydı yok
	K.kaydet()
	K.ozel_esya = {}
	denetle(K.yukle(YUVA) and K.kusanilan == kus and K.ozel_esya.size() == once.size() and not K.envanter.has("ozel:88"), "kayıt ve temizlik")
	for id in once:
		denetle(K.ozel_esya[id]["ad"] == once[id]["ad"] and is_equal_approx(K.ozel_esya[id]["deger"], once[id]["deger"]), "eşya birebir döner")
	denetle(D.esya_dogrula({"ozel:1": {"ad": 3}, 5: {}}).is_empty() and D.dogrula(7)["no"] == 1, "bozuk kayıt")
	denetle(D.durum()["no"] > 4, "numara çakışmaz")

func _pencere() -> void:
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	await get_tree().process_frame
	var y: Dictionary = K.yerlesimler.filter(func(z): return z["tur"] == "sehir")[0]
	_doldur({"tur": "kilic", "malzeme": "demir", "denge": "dengeli", "sus": "sade"})
	K.envanter["demir_kalkan"] = 1
	DA.ac(ui, y, ui._pencere_kapat)
	await get_tree().process_frame
	var dugme := func(ad: String) -> Array: return ui._pencere.find_children("*", "Button", true, false).filter(func(b): return b.text == ad and not b.is_queued_for_deletion())
	var n: int = K.ozel_esya.size()
	dugme.call("Döv")[0].pressed.emit()
	await get_tree().process_frame
	denetle(K.ozel_esya.size() == n + 1 and dugme.call("Adı ver").size() == 1, "pencereden dövülür")
	dugme.call("Ad öner")[0].pressed.emit()
	await get_tree().process_frame
	dugme.call("Adı ver")[0].pressed.emit()
	await get_tree().process_frame
	denetle(dugme.call("Döv")[0].disabled and dugme.call("Erit").size() >= 1, "malzeme bitince kapalı")
	dugme.call("Yay")[0].pressed.emit()
	await get_tree().process_frame
	denetle(DA._t["tur"] == "yay", "tür seçimi")
	DA._t["tur"] = "kilic"
	ui.envanter_penceresi(y, "envanter")
	await get_tree().process_frame
	denetle(ui.pencere_acik(), "envanterde özel eşya")
	ui.queue_free()
