extends Node
## 0.81: 100 görevin hepsi hazırlanır ve baştan sona oynanır; ilan, süre, güvence, karar, kayıt, pencere.
const YUVA := 902081
const I := preload("res://kod/kampanya/isler.gd")
const IA := preload("res://kod/kampanya/isler_arayuz.gd")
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
	_yeni()
	_liste()
	for k in I.tumu():
		_oyna(k)
	_ilan()
	_inceleme()
	_basarisiz()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("İŞLER · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni() -> void:
	K.yeni_oyun("lord", 0, false)
	seed(81)

func _liste() -> void:
	denetle(I.L.LISTE.size() == 30 and I.tumu().size() == 100, "30 şablon, 100 görev")
	var adlar := {}
	for k in I.tumu():
		adlar[I._gorev(k)[0]] = true
	denetle(adlar.size() == 100, "her görevin adı ayrı")

func _veren(k: String) -> Dictionary:
	for y in K.yerlesimler:
		if y["tur"] == I._sablon(k)["kim"] and K.yer_krallik(y) == 0 and not I.hazirla(y, k).is_empty():
			return y
	return {}

func _oyna(k: String) -> void:
	K.gorevler.clear()
	K.altin = 20000
	K.oyuncu()["yuk"] = {}
	K.oyuncu()["birlik"] = {"piyade": 30, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var y := _veren(k)
	denetle(not y.is_empty(), "veren bulunur: " + k)
	if y.is_empty():
		return
	K.oyuncu()["konum"] = y["konum"]
	var g := I.hazirla(y, k)
	denetle(not g["metin"].contains("{") and g["metin"] == I.hazirla(y, k)["metin"], "metin dolu ve sabit: " + k)
	denetle(g["odul"] >= 60 and g["odul"] <= 2600, "ödül makul: %s %d" % [k, g["odul"]])
	denetle(I.al(g) == "", "alınır: " + k)
	var altin: int = K.altin
	var masraf := 0
	for tur in 12:
		if g["durum"] != "aktif":
			break
		var a := I.adim(g)
		var once: int = g["adim"]
		denetle(I.ipucu(g) != "", "ipucu")
		match a:
			"getir":
				denetle(I.teslim(g, y) != "" and g["adim"] == once and g["durum"] == "aktif", "eksik mal kabul edilmez")
				I._mal(g["mal"], g["n"])
				masraf += int(K.MALLAR[g["mal"]][1]) * int(g["n"])
				I.teslim(g, y)
			"gotur": I.teslim(g, K.yerlesim_bul(I._hedef(g)))
			"git": I.vardi(K.yerlesim_bul(I._hedef(g)))
			"don": I.vardi(y)
			"ara", "devriye":
				for h in g["hedefler"].slice(0, 3):
					if g["durum"] == "aktif" and g["adim"] == once:
						I.vardi(K.yerlesim_bul(h))
			"asker": I.teslim(g, y)
			"zafer":
				for i in I._zafer_sayisi(g):
					I.yendin({"tur": "haydut"})
			"avla":
				var o := I.ordu(g)
				denetle(not o.is_empty() and K.dusman_mi(K.oyuncu(), o) and not K.yol_bul(K.oyuncu()["konum"], o["konum"]).is_empty(), "çeteye ulaşılır: " + k)
				K.oyuncu_yendi(o)
				K.yenildi(o)
			"koru", "koru_hedef":
				K.oyuncu()["konum"] = (y if a == "koru" else K.yerlesim_bul(I._hedef(g)))["konum"]
				for i in int(I._sablon(k)["gun"]):
					I.gunluk()
			"karar": denetle(I.karar_ver(g, 0) != "", "karar verilir")
		denetle(g["durum"] != "aktif" or g["adim"] == once + 1, "adım ilerler: %s/%s" % [k, a])
	denetle(g["durum"] == "tamam", "biter: " + k)
	denetle(K.altin - altin > masraf + int(g["guvence"]), "kârlı: %s" % k)
	denetle(I.ordu(g).is_empty() and K.yuk(K.oyuncu()).is_empty(), "geride iz kalmaz: " + k)
	denetle(K.isler.has(k), "yapılan yazılır")

func _ilan() -> void:
	_yeni()
	var toplam := {}
	for y in K.yerlesimler:
		var l := I.ilanlar(y)
		denetle(l.size() <= 2 and l == I.ilanlar(y), "ilanlar sabit")
		for k in l:
			toplam[k] = true
			denetle(I._sablon(k)["kim"] == y["tur"], "ilan yere uygun")
	denetle(toplam.size() >= 60, "dünyada çeşit çok (%d)" % toplam.size())
	var y: Dictionary = K.yerlesimler.filter(func(z): return K.yer_krallik(z) == 0 and not I.ilanlar(z).is_empty() and not I.hazirla(z, I.ilanlar(z)[0]).is_empty())[0]
	var k: String = I.ilanlar(y)[0]
	K.altin = 9000
	var g := I.hazirla(y, k)
	g["guvence"] = 0
	denetle(I.al(g) == "" and not I.ilanlar(y).has(k), "alınan ilan kalkar")
	denetle(I.al(I.hazirla(y, k)) != "", "aynı iş iki kez alınmaz")

func _inceleme() -> void:
	_yeni()
	for y in K.yerlesimler:
		var h: Vector2 = K.kapi_onu(y)
		var yol: PackedVector2Array = K.yol_bul(K.oyuncu()["konum"], h)
		if yol.is_empty() or yol[-1].distance_to(y["konum"]) >= 9.0:
			denetle(false, "kapı önüne varılır: " + y["ad"])
		for k in I.ilanlar(y):
			var mal: String = I._gorev(k)[2].get("mal", "") if I._sablon(k)["adim"].has("getir") else ""
			if mal != "" and K.pazar_var(y):
				denetle(not y["uretim"].has(mal), "yer kendi ürününü aramaz")
				denetle(K.mal_al(y, mal).contains("tükendi"), "aranan mal burada satılmaz")
	var y := _veren("takviye/1")
	K.oyuncu()["birlik"] = {"piyade": 20, "okcu": 0, "suvari": 10, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	var once: int = K.toplam(K.garnizon(y))
	var g := I.hazirla(y, "takviye/1")
	I.al(g)
	I.teslim(g, y)
	denetle(K.oyuncu()["birlik"]["suvari"] == 10 and K.oyuncu()["birlik"]["piyade"] == 12, "önce piyade kalır")
	denetle(K.toplam(K.garnizon(y)) == once + 8 and g["durum"] == "tamam", "garnizon artar")
	# Ordu doluyken asker katan seçenek kapalı
	y = _veren("kan/0")
	g = I.hazirla(y, "kan/0")
	I.al(g)
	I.yendin({"is": "kan/0", "tur": "haydut"})
	K.oyuncu()["birlik"]["piyade"] = K.ordu_siniri()
	denetle(I.karar_ver(g, 2) == "" and I.adim(g) == "karar", "dolu ordu asker alamaz")
	K.yeni_oyun("haydut", 0, false)
	for z in K.yerlesimler:
		for k in I.ilanlar(z):
			if I._sablon(k)["adim"].has("getir"):
				denetle(false, "haydut mal getirme işi görmez")

func _basarisiz() -> void:
	_yeni()
	K.altin = 5000
	var y := _veren("yuk/1")
	K.oyuncu()["konum"] = y["konum"]
	var g := I.hazirla(y, "yuk/1")
	I.al(g)
	denetle(K.altin == 5000 - g["guvence"] and K.yuk(K.oyuncu())["kumas"] == 4, "güvence ve yük")
	I._mal("kumas", -2)
	K.saat += 24.0 * (g["gun"] + 1)
	I.gunluk()
	denetle(g["durum"] == "basarisiz" and not K.yuk(K.oyuncu()).has("kumas"), "süre dolar, yük geri alınır")
	denetle(K.altin == 5000 - g["guvence"] + g["guvence"] / 2, "eksik yük güvenceden kesilir")
	# Karar: sıfır çarpan ödül vermez
	y = _veren("sir/0")
	g = I.hazirla(y, "sir/0")
	K.gorevler.clear()
	I.al(g)
	I.vardi(K.yerlesim_bul(I._hedef(g)))
	denetle(is_same(I.karar_bekleyen(), g), "karar beklenir")
	var altin: int = K.altin
	I.karar_ver(g, 2)
	denetle(g["durum"] == "tamam" and K.altin == altin, "mektubu yakan para almaz")

func _kayit() -> void:
	_yeni()
	K.altin = 5000
	var y := _veren("cete/0")
	K.oyuncu()["konum"] = y["konum"]
	I.al(I.hazirla(y, "cete/0"))
	K.isler["yuk/0"] = 1
	K.gorevler.append({"tur": "is", "kimlik": "yok/9", "durum": "aktif"})
	K.kaydet()
	denetle(K.yukle(YUVA) and I.etkin().size() == 1 and I.etkin()[0]["kimlik"] == "cete/0", "geçerli iş yüklenir, bozuk düşer")
	denetle(not I.ordu(I.etkin()[0]).is_empty() and K.isler == {"yuk/0": 1}, "ordu ve geçmiş kayıtta")
	I.birak(I.etkin()[0])
	denetle(not K.ordular.any(func(o): return o.has("is")), "bırakınca çete dağılır")
	denetle(I.dogrula(5).is_empty() and I.dogrula({"yuk/0": "x", "a": 3}).is_empty(), "bozuk geçmiş")

func _pencere() -> void:
	_yeni()
	K.altin = 5000
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	await get_tree().process_frame
	var y := _veren("kan/0")
	K.oyuncu()["konum"] = y["konum"]
	var g := I.hazirla(y, "kan/0")
	I.al(g)
	IA.ac(ui, y)
	denetle(ui.pencere_acik(), "iş penceresi")
	await get_tree().process_frame
	ui.gunluk_penceresi("gorev")
	await get_tree().process_frame
	K.oyuncu_yendi(I.ordu(g))
	IA.karar(ui, g)
	denetle(ui.pencere_acik(), "karar penceresi")
	await get_tree().process_frame
	ui.yerlesim_ac(y)
	denetle(ui.pencere_acik(), "yerleşim penceresi")
	await get_tree().process_frame
	ui.queue_free()
