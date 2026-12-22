extends Node
## 0.89: altı zafer yolu uçtan uca, ödüller, kutlama, Fırtına Çağı, zafer sonrası devam, eski kayıt, pencere.
const YUVA := 902098
const Z := preload("res://kod/kampanya/zafer.gd")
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
	seed(89)
	_bas()
	_yollar()
	_cag()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("ZAFER · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _bas() -> void:
	for yol in Z.YOLLAR:
		var l := Z.sartlar(yol)
		denetle(not l.is_empty() and l.all(func(s): return s.size() == 3 and s[2] > 0) and Z.oran(yol) < 0.6, "başta uzak: " + yol)
		denetle(ResourceLoader.exists("res://assets/ikon/%s.svg" % Z.YOLLAR[yol]["simge"]), "simge " + yol)
	Z.gunluk()
	denetle(K.zafer["kazanildi"].is_empty() and Z.cag_engeli() != "" and Z.ganimet() == 1.0 and Z.etki("can") == 0.0, "hiçbiri kendiliğinden kazanılmaz")

func _kazandi(yol: String) -> void:
	denetle(not Z.kazandi(yol), "önce kazanılmamış " + yol)
	var un: int = K.un
	Z.gunluk()
	denetle(Z.kazandi(yol) and Z.bekleyen() == yol, "kazanıldı %s %s" % [yol, Z.sartlar(yol)])
	denetle(yol == "ekonomi" or K.un == un + 60, "ün " + yol)
	Z.goruldu()
	Z.gunluk()
	denetle(Z.bekleyen() == "", "bir kez kutlanır " + yol)
	for e in Z.YOLLAR[yol]["etki"]:
		denetle(Z.etki(e) >= Z.YOLLAR[yol]["etki"][e] and K.perk(e) >= Z.YOLLAR[yol]["etki"][e], "ödül " + e)

func _yollar() -> void:
	# Fetih
	var n := {"sehir": 0, "kale": 0}
	K.krallik_kur("Deneme")
	for y in K.yerlesimler:
		if n.has(y["tur"]) and n[y["tur"]] < 14:
			n[y["tur"]] += 1
			y["krallik"] = K.OYUNCU_K
			y["sahip"] = "Sen"
	Z.gunluk()
	denetle(not Z.kazandi("fetih"), "imparatorluk olmadan fetih yok")
	K.Yonetim.durum()["kuruldu"] = true
	K.imparator = {"eyalet": {0: {}, 1: {}}, "ilan": 1, "ferman": "", "ferman_gun": -99}
	_kazandi("fetih")
	K.imparator = {}
	# Barış
	K.savaslar = []
	Z.durum()["baris"] = K.gun() - 40
	for k in 5:
		K.iliski[k] = 60
	for k in 3:
		K.Diplomasi.pakt_yap(k)
	K.savaslar = [[7, K.OYUNCU_K, 1, 0, 0]]
	Z.gunluk()
	denetle(not Z.kazandi("diplomasi") and int(Z.durum()["baris"]) == K.gun(), "savaş barış sayacını sıfırlar")
	K.savaslar = []
	Z.durum()["baris"] = K.gun() - 40
	_kazandi("diplomasi")
	# Hanedan
	K.soy = ["A · 1. gün", "B · 2. gün"]
	K.Aile.durum()["dugun"] = {1: 5, 2: 9}
	Z.evlendi(3)
	Z.evlendi(3)
	denetle(Z.akrabalar().size() == 3 and K.es.is_empty(), "evlilik bağı devirden sonra da sayılır")
	K.yikik = [0, 4, 5, 6, 7]
	K.zafer["akraba"] = []
	denetle(Z.sartlar("hanedan")[2][2] == 3 and Z.sartlar("hanedan")[2][1] == 2, "akraba hedefi yaşayan saraya göre")
	K.yikik = [0, 3, 4, 5, 6, 7]
	denetle(Z.sartlar("hanedan")[2][2] == 2, "saray kalmayınca hedef iner")
	K.yikik = []
	Z.evlendi(3)
	for ad in ["X", "Y", "Z"]:
		K.Aile.durum()["cocuklar"].append(K.Aile.uye(ad, 5.0))
	_kazandi("hanedan")
	# Şöhret
	K.un = 700
	K.seviye = 20
	K.Turnuva._sampiyon("Sen")
	K.Turnuva.durum()["unvan"] = []  # reis değişti ya da liste doldu
	denetle(int(Z.durum()["sampiyon"]) == 1, "şampiyonluk kalıcı sayılır")
	for i in 30:
		Z.yendin({"tur": "lord"})
	Z.yendin({"tur": "haydut"})
	denetle(int(Z.durum()["lord"]) == 30, "yalnız lord sayılır")
	_kazandi("sohret")
	# Ticaret: Maliye karar verir
	K.Maliye.durum()["zafer"] = K.gun()
	_kazandi("ekonomi")
	# Hikâye
	K.hikaye = K.Hikaye._bos()
	K.hikaye["asama"] = "bitti"
	K.hikaye["son"] = K.Hikaye.B.SONLAR.keys()[0]
	_kazandi("hikaye")
	denetle(Z.puan() > 6000, "puan %d" % Z.puan())
	denetle(K.gunluk.any(func(m): return "ZAFER" in String(m)), "haber %s" % [K.gunluk.slice(0, 3)])

func _cag() -> void:
	K.muttefik = -1
	K.diplomasi = {}
	K.savaslar = []
	var once: int = K.iliski[0]
	var g: float = K.ganimet_carpani()
	denetle(Z.cag_baslat() == "" and K.iliski[0] == once - 25 and K.ganimet_carpani() > g and Z.cag_baslat() != "", "fırtına başlar")
	Z.gunluk()
	denetle(K.savaslar.is_empty(), "ilk gün savaş yok")
	Z.durum()["cag_gun"] = K.gun() - Z.FIRTINA_ARA
	var en: int = range(8).reduce(func(a, b): return a if int(K.iliski[a]) <= int(K.iliski[b]) else b)
	K.Diplomasi.pakt_yap(en)
	Z.gunluk()
	denetle(K.savaslar.size() == 1 and K.krallik_savasta(K.OYUNCU_K) and not K.savasta(K.OYUNCU_K, en), "paktsız bir saray savaş açar")
	Z.gunluk()
	denetle(K.savaslar.size() == 1, "günde bir değil, aralıklı")
	Z.cag_bitir()
	denetle(Z.ganimet() == 1.0 and Z.cag_engeli() != "", "fırtına diner, hemen açılmaz")
	K.savaslar = []
	K.statu = "vasal"
	K.oyuncu_krallik = 2
	Z.durum()["cag"] = "firtina"
	Z.durum()["cag_gun"] = K.gun() - Z.FIRTINA_ARA
	Z.gunluk()
	denetle(K.krallik_savasta(2), "vasalken bağlı olduğun taca savaş açılır")
	Z.cag_bitir()
	K.savaslar = []
	K.statu = "kral"
	K.oyuncu_krallik = K.OYUNCU_K
	# Zafer sonrası dünya sürer
	var gun: int = K.gun()
	K.altin = 5000
	for i in 5:
		K.saat_ekle(24.0)
	denetle(K.gun() == gun + 5 and not K.yerlesimler.is_empty(), "oyun sürer")

func _kayit() -> void:
	var once: Dictionary = K.zafer.duplicate(true)
	K.kaydet()
	K.zafer = {}
	denetle(K.yukle(YUVA) and K.zafer == once, "kayıt birebir")
	var d := Z.dogrula(null)
	denetle(d["kazanildi"].has("ekonomi") and d["kazanildi"].has("hikaye") and d["bekleyen"].is_empty() and not d["kazanildi"].has("fetih"), "eski kayıttaki zaferler sessizce işlenir")
	d = Z.dogrula({"kazanildi": {"yok": 1, "fetih": INF, 4: 4}, "bekleyen": ["yok", "fetih"], "lord": "x", "cag": 3})
	denetle(d["kazanildi"].keys() == ["fetih"] and d["bekleyen"] == ["fetih"] and d["lord"] == 0 and d["cag"] == "", "bozuk kayıt")

func _pencere() -> void:
	var a = load("res://kod/kampanya/harita_arayuz.gd").new()
	add_child(a)
	a.set_process(false)
	await get_tree().process_frame
	var bul := func(ad: String): return a.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and b.text.begins_with(ad))
	a.ZaferArayuz.ac(a)
	await get_tree().process_frame
	denetle(not bul.call("Başlat").is_empty(), "yollar penceresi")
	for yol in Z.YOLLAR:
		Z.durum()["bekleyen"] = [yol]
		a.ZaferArayuz.kutla(a)
		await get_tree().process_frame
		denetle(not bul.call("Aynı dünyada").is_empty() and Z.bekleyen() == "", "kutlama " + yol)
	K.zafer = {}
	a.ZaferArayuz.ac(a)
	await get_tree().process_frame
	denetle(bul.call("Başlat").is_empty(), "zafersiz çağ başlamaz")
	a.queue_free()
