extends Node
## 0.62: 20 yapı, etkileri, sadakat, güvenlik, nüfus, buyruklar, şehir planı, kayıt.
const YUVA := 902062
const Plan := preload("res://kod/sehir/sehir_plani.gd")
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
	K.yeni_oyun("tuccar", 0, false)
	seed(62)
	K.savaslar.clear()
	var sehirler: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir")
	_tablo()
	_plan(sehirler)
	var y: Dictionary = sehirler[0]
	y.sahip = "Sen"
	y.refah = 4000.0
	y.kamp_var = false
	K.garnizon(y)
	_etkiler(y)
	_gunler(y)
	_buyruklar(y)
	_fetih(sehirler)
	_kayit(sehirler[0].ad)
	_pencereler(K.yerlesim_bul(sehirler[0].ad))
	K.kayit_sil(YUVA)
	print("YAPI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _tablo() -> void:
	denetle(K.Insaat.TURLER.size() == 20 and K.Insaat.BINALAR.size() == 20, "20 yapı")
	for tur in K.Insaat.TURLER:
		var b: Array = K.Insaat.BINALAR[tur]
		denetle(b[1].size() == 3 and b[2].size() == 3 and b[1][0] < b[1][1] and b[1][1] < b[1][2], "bedel artar " + tur)
		denetle(K.Yapi.ETKI.has(tur) and K.Yapi.ACIKLAMA.has(tur) and not "%" + "d" in K.Yapi.etki_yazisi(tur), "etki ve metin " + tur)
		for ad in K.Yapi.ETKI[tur]:
			denetle(K.Yapi.ETKI_METNI.has(ad), "etki metni " + ad)

func _plan(sehirler: Array) -> void:
	var dolu := {}
	for t in K.Insaat.TURLER:
		dolu[t] = 2
	for y in sehirler:
		var kiyi: int = K.Yapi.kiyi(y.konum)
		var once := Plan.kur(y.ad, kiyi)
		var p := Plan.kur(y.ad, kiyi)
		Plan.yapilari_isle(p, dolu, {"tur": "hamam", "kalan": 2})
		var var_ := {}
		for i in p.binalar.size():
			var b: Dictionary = p.binalar[i]
			if b.tur == "yapi":
				var_[b.yapi] = b
			denetle(b.merkez == once.binalar[i].merkez and b.boyut == once.binalar[i].boyut, "arsa değişmez")
		denetle(var_.size() == Plan.ARSALI.size(), "%s: bütün yapılar yer buldu (%d)" % [y.ad, var_.size()])
		var kapali := 0
		for t in var_:
			var on := Rect2(var_[t].merkez + var_[t].yon * (absf((var_[t].boyut as Vector2).dot(var_[t].yon)) * 0.5 + 1.5) - Vector2(0.4, 0.4), Vector2(0.8, 0.8))
			if p.binalar.any(func(b): return on.intersects(Plan.alan(b))):
				kapali += 1
		denetle(kapali == 0, "%s: yapıların önü açık (%d kapalı)" % [y.ad, kapali])
		denetle(var_.hamam.insaat and not var_.lonca.insaat, "iskele yalnız süren işte")
		# Tek yapı kurulunca yeri, hepsi kuruluyken olduğu yerdir
		var tek := Plan.kur(y.ad, kiyi)
		Plan.yapilari_isle(tek, {"lonca": 1}, {})
		var l: Array = tek.binalar.filter(func(b): return b.tur == "yapi")
		denetle(l.size() == 1 and l[0].merkez == var_.lonca.merkez, "arsa sabit")

func _etkiler(y: Dictionary) -> void:
	y.erase("binalar")
	var taban: int = K.vergi_geliri(y)
	denetle(taban == 80 and is_equal_approx(K.Yapi.sur_carpani(y), K.SUR_CARPANI) and K.garnizon_siniri(y) == 32, "yapısız şehir eskisi gibi")
	denetle(K.Yapi.durum(y).sadakat == 55.0 and K.vergi_geliri(y) == taban, "olağan halde vergi değişmez")
	y.binalar = {"pazar": 1, "han": 1, "hazine": 1, "sur": 2, "gozetleme": 1, "kisla": 1, "ambar": 1}
	denetle(K.vergi_geliri(y) == roundi(80 * 1.21), "vergi yapıları toplanır")
	denetle(is_equal_approx(K.Yapi.sur_carpani(y), 1.6 * 1.28), "sur ve kule")
	denetle(K.garnizon_siniri(y) == 36, "kışla")
	y.kent.sadakat = 20.0
	denetle(K.vergi_geliri(y) < 97 * 0.85 and K.Yapi.sur_carpani(y) < 1.9, "küskün halk")
	y.kent.sadakat = 90.0
	denetle(K.vergi_geliri(y) > 97 and K.Yapi.sur_carpani(y) > 2.1, "seven halk")
	var kolay: float = K.kusatma_kurulumu(y).d_beceri
	y.binalar.sur = 3
	denetle(K.kusatma_kurulumu(y).d_beceri > kolay, "sur sahnedeki kuşatmayı da zorlaştırır")
	y.kent.sadakat = 73.0
	denetle(K.vergi_geliri(y) > 97, "tek ibadethane bile gelirde görünür")
	y.binalar.gozetleme = 3
	var d: Dictionary = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik != y.krallik)[0]
	var eski: Vector2 = d.konum
	d.konum = y.konum + Vector2(20, 0)
	K.savaslar.append([y.krallik, d.krallik])
	K.oyuncu_krallik = y.krallik
	K.statu = "vasal"
	K.Yapi._uyari.clear()
	K.Yapi._kule_uyarisi(y)
	denetle(K.Yapi._uyari.has(d.id), "kule düşmanı haber verir")
	d.konum = eski
	K.savaslar.clear()
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1
	y.kent.sadakat = 55.0
	var h: float = K.ogrenme_hizi("ticaret")
	y.binalar.medrese = 3
	denetle(is_equal_approx(K.ogrenme_hizi("ticaret"), h * 1.12), "medrese")
	# Sınır
	y.binalar = {}
	for t in K.Insaat.TURLER:
		y.binalar[t] = 3
	K.altin = 9000
	y.binalar.kuyu = 0
	denetle(K.insaat_baslat(y, "kuyu") != "" and K.altin == 9000, "nüfus sınırı")
	denetle(K.Yapi.yik(y, "hamam") == "" and y.binalar.hamam == 2, "yıkım")
	y.binalar = {}
	denetle(K.insaat_baslat(y, "kuyu") == "" and K.altin == 8850, "kuyu başlar")
	denetle(K.Yapi.yik(y, "kuyu") != "", "olmayan yapı yıkılmaz")
	K._insaat_gunu()
	K._insaat_gunu()
	denetle(K.bina_seviye(y, "kuyu") == 1 and not y.has("insaat"), "kuyu biter")
	for s in K.yerlesimler:
		if s.tur == "sehir":
			var e: String = K.Yapi.engel(s, "liman")
			denetle((e == "") == (K.Yapi.kiyi(s.konum) != 0), "liman kıyıda " + s.ad)
	# Hara
	y.binalar = {"hara": 3}
	y.gonullu = {"piyade": 9, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K._gonullu_yenile(y)
	denetle(y.gonullu.suvari == 3, "hara atlı gönüllü getirir")
	# Şifahane
	var a := ["piyade", 0, "", 0, 0, 10.0]
	K.Sifa.durum().sifahane = {y.ad: [a.duplicate()]}
	y.binalar = {"sifahane": 2}
	K.Sifa.gunluk(K.oyuncu(), false)
	denetle(is_equal_approx(K.Sifa.durum().sifahane[y.ad][0][5], 6.0), "şifahane hızlandırır")
	K.Sifa.durum().sifahane = {}

func _gunler(y: Dictionary) -> void:
	y.binalar = {}
	y.erase("kent")
	y.vergi = 1
	for i in 60:
		K.Yapi.gunluk()
	var olagan: float = y.kent.sadakat
	denetle(olagan >= 40.0 and olagan <= 75.0 and y.kent.guvenlik >= 40.0 and y.kent.guvenlik <= 75.0 and K.vergi_geliri(y) == 80, "yapısız dengeli şehir olağanda kalır (%s)" % [y.kent])
	y.vergi = 2
	for i in 60:
		K.Yapi.gunluk()
	denetle(y.kent.sadakat < olagan, "yüksek vergi soğutur")
	y.vergi = 0
	y.binalar = {"ibadethane": 3, "meydan": 3, "karakol": 2, "kuyu": 3, "firin": 3}
	var n: int = K.Yapi.nufus(y)
	for i in 90:
		K.Yapi.gunluk()
	denetle(y.kent.sadakat > 85.0 and K.Yapi.nufus(y) > n * 1.2, "yapılar sadakat ve nüfus getirir (%s)" % [y.kent])
	y.kamp_var = true
	y.binalar = {}
	y.vergi = 2
	y.garnizon = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	for i in 120:
		K.Yapi.gunluk()
	denetle(y.kent.guvenlik < 40.0 and y.kent.sadakat < 40.0 and y.kent.oran < 1.0 and y.kent.oran >= 0.5, "bakımsız şehir çöker (%s)" % [y.kent])
	denetle(K.vergi_geliri(y) >= 50 and K.vergi_geliri(y) < 100, "gelir azalır ama bitmez (%d)" % K.vergi_geliri(y))
	y.kamp_var = false
	y.vergi = 1

func _buyruklar(y: Dictionary) -> void:
	y.erase("kent")
	K.altin = 10
	denetle(K.Yapi.senlik(y) != "" and K.Yapi.devriye(y) != "" and K.altin == 10, "parasız buyruk olmaz")
	K.altin = 2000
	var b: int = K.Yapi.senlik_bedeli(y)
	denetle(K.Yapi.senlik(y) == "" and K.altin == 2000 - b and y.kent.sadakat == 63.0, "şenlik")
	denetle(K.Yapi.senlik(y) != "" and K.altin == 2000 - b, "şenlik üst üste olmaz")
	K.saat += 24.0 * 12
	denetle(K.Yapi.senlik(y) != "", "on ikinci gün bekler")
	K.saat += 24.0 * 9
	denetle(K.Yapi.senlik(y) == "", "yirminci günden sonra kurulur")
	var g: float = K.Yapi.hedef(y, "guvenlik")
	denetle(K.Yapi.devriye(y) == "" and K.Yapi.devriye(y) != "" and K.Yapi.hedef(y, "guvenlik") > g, "devriye")

func _fetih(sehirler: Array) -> void:
	var y: Dictionary = sehirler[1]
	K.yz_ele_gecir({"krallik": (int(y.krallik) + 1) % 8, "ad": "Test"}, y)
	denetle(not y.has("kent"), "lordun şehrinde kent durumu tutulmaz")
	K.statu = "vasal"
	K.oyuncu_krallik = 0
	K.kusatma_kazanildi(y)
	denetle(y.sahip == "Sen" and y.kent.sadakat < 40.0 and K.Yapi.hedef(y, "sadakat") > 40.0, "fethedilen halk küskün başlar, ısınır")
	var y2: Dictionary = sehirler[2]
	y2.sahip = "Sen"
	K.Yapi.durum(y2)
	K.yz_ele_gecir({"krallik": 3, "ad": "Test"}, y2)
	denetle(not y2.has("kent"), "kaybedilen şehrin durumu silinir")

func _kayit(ad: String) -> void:
	var y: Dictionary = K.yerlesim_bul(ad)
	y.kent = {"sadakat": 44.5, "guvenlik": 61.0, "oran": 1.1, "senlik": 5, "devriye": 9}
	y.binalar = {"hamam": 2, "pazar": 1}
	y.insaat = {"tur": "mahkeme", "kalan": 2}
	denetle(K.kaydet() and K.yukle(), "kayıt")
	y = K.yerlesim_bul(ad)
	denetle(y.kent == {"sadakat": 44.5, "guvenlik": 61.0, "oran": 1.1, "senlik": 5, "devriye": 9} and K.bina_seviye(y, "hamam") == 2 and y.insaat.tur == "mahkeme", "geri yüklendi")
	for bozuk in [null, 5, [], {"sadakat": NAN, "guvenlik": "x", "oran": 99}, {"sadakat": -8, "senlik": INF}, {}]:
		var z := {"tur": "sehir", "kent": bozuk}
		K.Yapi.dogrula(z)
		var k: Dictionary = K.Yapi.durum(z)
		denetle(k.size() == 5 and k.sadakat >= 0.0 and k.sadakat <= 100.0 and k.oran >= 0.5 and k.oran <= 2.0 and k.senlik is int, "bozuk kayıt %s" % [bozuk])
	var koy := {"tur": "koy", "kent": {}}
	K.Yapi.dogrula(koy)
	denetle(not koy.has("kent"), "köyde kent olmaz")

func _pencereler(y: Dictionary) -> void:
	var ui := HaritaArayuz.new()
	add_child(ui)
	K.altin = 5000
	y.erase("insaat")
	ui._sehir_yonet(y)
	var kapan := 0
	for c in ui._pencere.find_children("*", "ScrollContainer", true, false)[0].get_child(0).find_children("*", "Control", true, false):
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			kapan += 1
	denetle(kapan == 0, "liste her yerden kayar (%d)" % kapan)
	var kartlar := ui._pencere.find_children("Yapi_*", "Button", true, false)
	denetle(kartlar.size() == (20 if K.Yapi.kiyi(y.konum) != 0 else 19), "yapı kartları (%d)" % kartlar.size())
	for tur in K.Insaat.TURLER:
		ui._yapi_penceresi(y, tur)
		denetle(ui._pencere.find_children("*", "YapiResmi", true, false).size() == 3, "üç aşama " + tur)
	ui._yapi_penceresi(y, "hamam")
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with("Yükselt"):
			b.pressed.emit()
			break
	denetle(y.get("insaat", {}).get("tur", "") == "hamam" and K.altin == 5000 - 1400, "pencereden inşaat")
	ui._sehir_yonet(y)
	for ara in ["Şenlik", "Devriye"]:
		for b in ui._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with(ara):
				b.pressed.emit()
				break
	denetle(K.altin < 3600 and K.Yapi.deger(y, "devriye") > K.gun(), "pencereden buyruk")
	ui.free()
