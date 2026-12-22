extends Node
## 0.80: ana hikâye: davet, adımlar, kararlar, altı son, kayıt, pencereler.
const YUVA := 902080
const H := preload("res://kod/kampanya/hikaye.gd")
const HA := preload("res://kod/kampanya/hikaye_arayuz.gd")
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
	_metinler()
	_davet()
	for c in [[0, "meclis"], [1, "tek_taht"], [2, "golge"], [0, "naip"], [2, "kirik_tac"], [-1, "kul"]]:
		_oyna(c[0], c[1])
	_ordu()
	_inceleme()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("HİKÂYE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni(bas := "lord") -> void:
	K.yeni_oyun(bas, 0, false)
	seed(80)
	K.altin = 5000

func _metinler() -> void:
	denetle(H.B.BOLUMLER.size() == 10 and H.B.SONLAR.size() == 6, "on bölüm, altı son")
	for b in H.B.BOLUMLER:
		for a in b["adimlar"]:
			denetle((String(a["metin"]).count("%s") == 1) == (a["tur"] == "git"), "adım metni: " + a["metin"])
		for s in b["secenekler"]:
			for e in s["etki"]:
				denetle(e in H.EKSEN + H.KISI + ["altin", "un", "moral", "asker", "iliski"], "bilinen etki: " + e)

func _davet() -> void:
	_yeni()
	denetle(H.denetle() == "", "ilk gün davet yok")
	K.saat += 72.0
	denetle(H.denetle() == "davet", "üçüncü günden sonra davet gelir")
	H.reddet()
	denetle(H.denetle() == "" and not H.suruyor(), "davet bir kez gelir")
	H.basla()
	denetle(H.denetle() == "giris", "sonradan başlatılabilir")
	H.yola_cik()
	denetle(H.adim()["tur"] == "git" and not K.yerlesim_bul(H.durum()["hedef"]).is_empty(), "ilk hedef gerçek bir köy")
	denetle(not H.adim_metni().contains("%s"), "hedef adı metinde")

func _adimi_bitir() -> void:
	var a := H.adim()
	if a["tur"] == "git":
		K.oyuncu()["konum"] = K.yerlesimler.filter(func(y): return y["ad"] != H.durum()["hedef"])[0]["konum"]
	denetle(H.denetle() == "", "adım kendiliğinden bitmez: " + a["metin"])
	match a["tur"]:
		"git": K.oyuncu()["konum"] = K.yerlesim_bul(H.durum()["hedef"])["konum"]
		"yen":
			var o := H.ordu()
			denetle(not o.is_empty() and K.dusman_mi(K.oyuncu(), o), "hikâye ordusu düşman")
			denetle(not K.yol_bul(K.oyuncu()["konum"], o["konum"]).is_empty(), "orduya yol var")
			K.oyuncu_yendi(o)
			K.yenildi(o)
		"asker": K.oyuncu()["birlik"]["piyade"] = mini(int(a["n"]), K.ordu_siniri())
		"un": K.un = int(a["n"])
		"dost":
			for k in int(a["n"]):
				K.iliski[k] = int(a["esik"])
		"zafer":
			for i in int(a["n"]):
				H.oldu("zafer")
		"fetih": H.oldu("fetih")
		"azik": K.yiyecek = K.gunluk_yemek() * (float(a["n"]) + 0.5)
		"bekle": K.saat += 24.0 * int(a["gun"])

func _oyna(yol: int, son: String) -> void:
	_yeni()
	H.basla()
	for b in 10:
		denetle(int(H.durum()["bolum"]) == b, "bölüm sırası")
		K.saat += 24.0
		denetle(H.denetle() == "giris", "bölüm girişi")
		H.yola_cik()
		for i in H.bolum()["adimlar"].size():
			# her adım baştan sınansın diye dünya sıfırlanır
			K.un = 0
			K.yiyecek = 0.0
			K.iliski.fill(0)
			K.oyuncu()["birlik"] = {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0}
			_adimi_bitir()
			denetle(H.denetle() == ("adim" if i + 1 < H.B.BOLUMLER[b]["adimlar"].size() else "karar"), "adım tamamlandı")
		denetle(H.ordu().is_empty(), "ordu geride kalmaz")
		if b < 9:
			K.altin = 5000
			denetle(H.karar_ver(yol if yol >= 0 else 1 + b % 2) != "", "karar verildi")
			denetle(H.karar_ver(0) == "", "karar iki kez verilemez")
	denetle(H.son_acik("kirik_tac"), "koşulsuz son her zaman açık")
	denetle(H.son_acik(son), "son açık: " + son)
	if yol == 0:
		denetle(not H.son_acik("tek_taht") and H.son_sec("tek_taht") == "", "kapalı son seçilemez")
	denetle(H.son_sec(son) != "" and H.durum()["asama"] == "bitti", "son yaşandı")
	denetle(H.denetle() == "" and not H.suruyor(), "sonra serbest oyun")
	H.basla()
	denetle(H.durum()["son"] == son, "biten hikâye sıfırlanmaz")

func _ordu() -> void:
	_yeni()
	K.iliski.fill(0)
	H.basla()
	H.durum()["asama"] = "karar"
	H.durum()["bolum"] = 3
	H.karar_ver(0)
	denetle(K.iliski.slice(0, 8).all(func(x): return int(x) == 6), "ilişki her krallıkta bir kez artar")
	_yeni("haydut")
	H.basla()
	H.yola_cik()
	H.vardi(H.durum()["hedef"])
	denetle(H.denetle() == "adim", "yerleşime girmek yeter")
	var o := H.ordu()
	denetle(K.dusman_mi(K.oyuncu(), o), "haydut oyuncu da dövüşebilir")
	var lord: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord")[0]
	denetle(not K.dusman_mi(lord, o), "lordlar karışmaz")
	K.ordular.erase(o)
	H.denetle()
	denetle(not H.ordu().is_empty(), "kaybolan ordu yeniden kurulur")
	H.durum()["asama"] = "karar"
	H.sahipsizleri_sil()
	denetle(H.ordu().is_empty(), "sahipsiz ordu silinir")

func _inceleme() -> void:
	_yeni()
	H.basla()
	H.durum()["asama"] = "adim"
	H.durum()["bolum"] = 5
	H.durum()["adim"] = 1
	var kale: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "kale" and K.yer_krallik(y) == 0)[0]
	var lord: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 1)[0]
	lord["konum"] = kale["konum"]
	H.yendin(lord)
	denetle(H.durum()["sayac"] == 0, "sıradan zafer savunma sayılmaz")
	lord["durum"] = "kusat"
	lord["hedef_yer"] = kale["ad"]
	H.yendin(lord)
	denetle(H.durum()["sayac"] == 1, "kuşatanı surların önünde yenmek savunmadır")
	# Pusu, sığmayan asker, saray, ordu boyu
	K.Kesif.durum()["hal"] = "pusu"
	denetle(not K.Kesif.pusuya_dustu({"hikaye": 8, "sabit": true, "tur": "haydut"}) and K.Kesif.pusuya_dustu({"tur": "haydut"}), "yerinden kıpırdamayan ordu pusuya düşmez")
	K.Kesif.durum()["hal"] = ""
	H.durum()["bolum"] = 1
	H.durum()["asama"] = "karar"
	K.oyuncu()["birlik"] = {"piyade": K.ordu_siniri(), "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var altin: int = K.altin
	denetle(H.karar_ver(1).contains("sığmayan 12") and K.altin == altin + 360, "sığmayan asker altına döner")
	H.durum()["bolum"] = 7
	H.durum()["asama"] = "adim"
	H._adim_kur(0)
	var saray: String = H.durum()["hedef"]
	H.durum()["bolum"] = 9
	H._adim_kur(1)
	denetle(H.durum()["hedef"] == saray and saray != "", "final aynı sarayda")
	H.durum()["bolum"] = 8
	K.oyuncu()["birlik"] = {"piyade": 10, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	H._adim_kur(1)
	denetle(K.toplam(H.ordu()["birlik"]) >= 50, "son ordunun tabanı var (%d)" % K.toplam(H.ordu()["birlik"]))

func _kayit() -> void:
	_yeni()
	H.basla()
	H.yola_cik()
	H.vardi(H.durum()["hedef"])
	H.denetle()
	H.durum()["golge"] = 3
	var once := H.durum().duplicate(true)
	K.kaydet()
	K.hikaye = {}
	denetle(K.yukle(YUVA) and K.hikaye == once, "kayıt birebir döner")
	denetle(not H.ordu().is_empty(), "hikâye ordusu kayıtta")
	denetle(H.dogrula(null).is_empty() and H.dogrula({"asama": 5}).is_empty(), "eski ve bozuk kayıt")
	var b := H.dogrula({"asama": "adim", "bolum": 99, "adim": 99, "secim": ["x", 9], "bekle": INF, "hedef": 4})
	denetle(b["bolum"] == 9 and b["adim"] == 1 and b["secim"] == [0, 2] and b["hedef"] == "", "sınır dışı değerler")
	denetle(H.dogrula({"asama": "bitti"})["asama"] == "karar", "sonsuz bitiş onarılır")

func _pencere() -> void:
	_yeni()
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	await get_tree().process_frame
	HA.davet(ui)
	denetle(ui.pencere_acik(), "davet penceresi")
	for asama in ["davet", "giris", "adim", "karar", "bitti"]:
		if asama == "giris":
			H.basla()
		elif asama == "adim":
			H.yola_cik()
		H.durum()["asama"] = asama
		if asama == "karar":
			H.durum()["secim"] = [0, 1, 2]
			HA.karar(ui)
			H.durum()["bolum"] = 9
			HA.karar(ui)
		if asama == "bitti":
			H.durum()["son"] = "meclis"
		ui.gunluk_penceresi("hikaye")
		denetle(ui.pencere_acik(), "günlük sayfası: " + asama)
		await get_tree().process_frame
	ui.queue_free()
