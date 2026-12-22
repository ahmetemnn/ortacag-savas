extends Node
## 0.75: kuşatma kampı, ambar ve açlık, işler, huruç, hücum payı, teslim, azık, yardım ordusu, yapay zekâ kuşatması, kayıt, pencere.
const YUVA := 902075
const Ku := preload("res://kod/kampanya/kusatma.gd")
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
	_kamp()
	_hucum()
	_teslim()
	_azik()
	_yardim()
	_kayit()
	_yz()
	await _pencere()
	K.kayit_sil(YUVA)
	print("KUŞATMA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni(asker := 100) -> Dictionary:
	K.yeni_oyun("lord", 0, false)
	seed(75)
	K.savaslar = [[0, 1, 1, 0, 0]]
	var o: Dictionary = K.oyuncu()
	o["birlik"] = {"piyade": asker, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(o)
	K.yiyecek = 9000
	K.altin = 50000
	var y: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == "kale" and K.yer_krallik(q) == 1)[0]
	o["konum"] = y["konum"]
	o["yol"] = PackedVector2Array()
	return y

## Harita olmadan zamanı saat saat akıtır.
func _gun(n: int) -> void:
	for i in n * 24:
		K.saat_ekle(1.0)
		if K.kusatma.is_empty() or not Ku.ilerle(1.0):
			return

func _kamp() -> void:
	var y := _yeni()
	denetle(Ku.kur(y) == "" and Ku.burada(y) and K.Kesif.hal() == "kamp", "kamp kuruldu")
	denetle(Ku.hucum_engeli(y) != "" and Ku.cagri_engeli() != "", "ilk gün hücum ve çağrı yok")
	var ilk: float = Ku.abluka(y)["erzak"]
	denetle(ilk > 10.0 and ilk < 40.0, "ambar %.1f" % ilk)
	var g0: int = K.toplam(K.garnizon(y))
	_gun(1)
	denetle(Ku.hucum_engeli(y) == "" and Ku.ilerleme("merdiven") > 30.0, "bir günde hücuma hazır (%.0f)" % Ku.ilerleme("merdiven"))
	denetle(absf(Ku.hucum_carpani(y) - 1.0) < 0.05, "bir günlük hazırlık eski hücum kadar (%.2f)" % Ku.hucum_carpani(y))
	denetle(Ku.abluka(y)["erzak"] < ilk, "ambar eksilir")
	seed(1)
	K.kusatma["huruc"] = 9999
	K.garnizon(y)["piyade"] = 10
	var az: int = K.toplam(K.garnizon(y))
	_gun(3)
	denetle(K.toplam(K.garnizon(y)) <= az, "kuşatılan yere takviye girmez")
	denetle(Ku.ilerleme("merdiven") == 100.0 and Ku.ilerleme("siper") > 0.0, "işler sırayla sürer %s" % [K.kusatma["isler"]])
	# Açlık
	Ku.abluka(y)["erzak"] = 0.0
	K.garnizon(y)["piyade"] = 40
	g0 = K.toplam(K.garnizon(y))
	_gun(3)
	denetle(K.toplam(K.garnizon(y)) < g0 * 0.9 and Ku.aclik_carpani(y) < 0.9, "açlık garnizonu eritir (%d → %d)" % [g0, K.toplam(K.garnizon(y))])
	# Uzaklaşınca kalkar, ambar yeniden dolar
	K.oyuncu()["konum"] += Vector2(12, 0)
	denetle(not Ku.ilerle(0.1) and K.kusatma.is_empty(), "uzaklaşınca kuşatma kalkar")
	denetle(Ku.abluka(y).is_empty() and Ku.abluka_tut(y)["erzak"] > 10.0, "ambar yeniden dolar")
	# Barış kuşatmayı bitirir
	y = _yeni()
	Ku.kur(y)
	K.savaslar = []
	denetle(not Ku.ilerle(0.1) and K.kusatma.is_empty(), "barışta kuşatma kalkar")
	# Huruç ve siper
	var kayip := []
	for s in [0.0, 100.0]:
		y = _yeni()
		Ku.kur(y)
		K.kusatma["isler"]["siper"] = s
		K.kusatma["isler"]["merdiven"] = 80.0
		var once: int = K.toplam(K.oyuncu()["birlik"])
		denetle(Ku.huruc(y) != "", "huruç")
		kayip.append(once - K.toplam(K.oyuncu()["birlik"]))
		denetle((Ku.ilerleme("merdiven") == 80.0) == (s == 100.0), "siper merdiveni korur")
		denetle(K.toplam(K.oyuncu()["birlik"]) == K.oyuncu()["kademe"]["piyade"].reduce(func(a, b): return a + b, 0), "kademe toplamı")
	denetle(kayip[0] > kayip[1], "siper kaybı azaltır %s" % [kayip])

func _hucum() -> void:
	var y := _yeni()
	var duz: float = K.sur_carpani(y)
	Ku.kur(y)
	denetle(K.sur_carpani(y) > duz, "hazırlıksız hücum zor")
	K.kusatma["isler"]["merdiven"] = 100.0
	denetle(K.sur_carpani(y) < duz, "tam hazırlık surları zayıflatır")
	var b1: float = K.kusatma_kurulumu(y)["d_beceri"]
	Ku.abluka(y)["ac"] = 5
	denetle(K.kusatma_kurulumu(y)["d_beceri"] < b1, "açlık sahnede de etkili")
	K.kusatma_kazanildi(y)
	denetle(K.kusatma.is_empty() and not y.has("abluka") and y["sahip"] == "Sen", "zafer kuşatmayı bitirir")

func _teslim() -> void:
	var y := _yeni(30)
	Ku.kur(y)
	_gun(1)
	var i0: float = Ku.irade(y)
	denetle(i0 > 40.0 and not Ku.teslim_iste(y, "kayitsiz")[0], "denk garnizon direnir (%.0f)" % i0)
	denetle(Ku.teslim_iste(y, "serbest")[1] == Ku.cagri_engeli() and Ku.cagri_engeli() != "", "elçi bekler")
	for kosul in Ku.KOSULLAR:
		y = _yeni(160)
		var lordlar: int = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 1).reduce(func(t, o): return t + K.toplam(o["birlik"]), 0)
		Ku.kur(y)
		_gun(1)
		Ku.abluka(y)["ac"] = 5
		var refah: float = K.refah(y)
		var tutsak: int = K.Sifa.tutsak_sayisi()
		var r: Array = Ku.teslim_iste(y, kosul)
		denetle(r[0] and "TESLİM" in r[1] and y["sahip"] == "Sen" and K.kusatma.is_empty(), "aç garnizon teslim olur: " + kosul)
		denetle(y["refah"] >= refah * 0.94, "yağma yok")
		denetle((K.Sifa.tutsak_sayisi() > tutsak) == (kosul == "kayitsiz"), "esirler " + kosul)
		if kosul == "serbest":
			var son: int = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 1).reduce(func(t, o): return t + K.toplam(o["birlik"]), 0)
			denetle(son > lordlar, "serbest çıkanlar lorda katılır")

func _azik() -> void:
	var y := _yeni()
	Ku.kur(y)
	var l := Ku.azik_koyleri()
	denetle(not l.is_empty(), "yakında köy var")
	if l.is_empty():
		return
	var once: float = K.yiyecek
	var r: float = K.refah(l[0])
	Ku.azik_topla()
	denetle(K.yiyecek > once and l[0]["refah"] < r, "azık gelir, köy yoksullaşır")
	once = K.yiyecek
	Ku.azik_topla()
	denetle(K.yiyecek == once and Ku.azik_alindi() and not Ku.azik_koyleri().has(l[0]), "günde bir köy, aynı köy bekler")

func _yardim() -> void:
	var y := _yeni(60)
	Ku.kur(y)
	K.kusatma["isler"]["cember"] = 0.0
	var h := HaritaSahne.new()
	h.K = K
	var lordlar: Array = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 1)
	for i in lordlar.size():
		lordlar[i]["durum"] = "bekle"
		lordlar[i]["konum"] = y["konum"] + Vector2(20 + i, 0)
		lordlar[i]["birlik"] = {"piyade": 14, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var notlar: Array[String] = []
	for i in 40:
		if K.kusatma["yardim"].is_empty():
			Ku._yardim_gunu(y, 5, notlar)
	var yr: Dictionary = K.kusatma["yardim"]
	denetle(not yr.is_empty() and yr["destek"].size() >= 1, "yardım toplanır (%d)" % yr.get("destek", []).size())
	var destek: int = yr["destek"].size()
	var bizim: float = K.guc(K.oyuncu())
	denetle((destek + 1) * K.guc(lordlar[0]) <= bizim * 1.25, "yardım oyuncuyla orantılı")
	var lider: Dictionary = K.ordu_bul(yr["lider"])
	var toplam: int = K.toplam(lider["birlik"])
	for i in 48:
		for o in K.ordular.duplicate():
			if o["durum"] == "yardim":
				h._yz(o, 0.5, false)
	denetle(yr["destek"].is_empty() and K.toplam(lider["birlik"]) >= toplam + 9 * destek, "destek öndere katılır (%d)" % K.toplam(lider["birlik"]))
	Ku._yardim_gunu(y, 4, notlar)
	denetle(yr["yola"], "ordu yola çıkar")
	for i in 80:
		h._yz(lider, 0.5, false)
	denetle((lider["konum"] as Vector2).distance_to(y["konum"]) < 2.8, "ordu kampa varır (%.1f)" % (lider["konum"] as Vector2).distance_to(y["konum"]))
	var g: int = K.toplam(K.garnizon(y))
	var n: int = K.toplam(lider["birlik"])
	Ku.yardim_vardi(lider)
	Ku.yardim_vardi(lider)
	denetle(K.toplam(K.garnizon(y)) < g and K.toplam(lider["birlik"]) - n == g - K.toplam(K.garnizon(y)), "garnizon bir kez dışarı çıkar")
	denetle(Ku.savas_carpani(lider) == 1.0, "siper yokken pay yok")
	K.kusatma["isler"]["siper"] = 100.0
	denetle(Ku.savas_carpani(lider) < 1.0, "siper savaşta yarar")
	var i1 := Ku.irade(y)
	K.yenildi(lider)
	Ku._yardim_gunu(y, 5, notlar)
	denetle(K.kusatma["kirilan"] == 1 and Ku.irade(y) < i1 - 20.0, "yenilen yardım iradeyi kırar")
	# Kuşatma kalkınca yardım dağılır
	lordlar[1]["durum"] = "yardim"
	Ku.kaldir()
	denetle(lordlar[1]["durum"] == "bekle" and Ku.yardim_hedefi(lordlar[1]) == Vector2.INF, "yardım dağılır")
	h.free()

	# Kuşatma kalkınca toplanan asker evine döner
	y = _yeni(60)
	Ku.kur(y)
	var a: Dictionary = lordlar_ver(1)[0]
	var b: Dictionary = lordlar_ver(1)[1]
	a["birlik"] = {"piyade": 40, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	b["birlik"] = {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var g1: int = K.toplam(K.garnizon(y))
	K.kusatma["yardim"] = {"lider": a["id"], "destek": [], "gun": 1, "yola": true, "surdan": false, "oz": 20, "verilen": {b["id"]: {"piyade": 20}}}
	a["durum"] = "yardim"
	Ku.yardim_vardi(a)
	Ku.kaldir()
	denetle(K.toplam(a["birlik"]) == 20 and K.toplam(b["birlik"]) == 25 and K.toplam(K.garnizon(y)) == g1, "askerler geri döner (%d, %d)" % [K.toplam(a["birlik"]), K.toplam(b["birlik"])])
	# Yenilgi ve barış: zaman dururken de uzaktan hücum ve çağrı yok
	Ku.kur(y)
	K.kusatma["basla"] -= 48.0
	denetle(Ku.hucum_engeli(y) == "", "hücum açık")
	K.savaslar = []
	denetle(Ku.hucum_engeli(y) != "" and Ku.cagri_engeli() != "" and not Ku.teslim_iste(y, "serbest")[0], "barışta hücum ve çağrı yok")
	K.savaslar = [[0, 1, 1, 0, 0]]
	K.yenilgi_uygula(K.garnizon_ordusu(y))
	denetle(K.kusatma.is_empty() and not y.has("abluka"), "yenilgi kuşatmayı bitirir")

func lordlar_ver(k: int) -> Array:
	return K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == k)

func _kayit() -> void:
	var y := _yeni()
	Ku.kur(y)
	_gun(2)
	K.kusatma["yardim"] = {"lider": 5, "destek": [6, 7], "gun": 2, "yola": false, "surdan": false, "oz": 20, "verilen": {6: {"piyade": 4}}}
	var once: Dictionary = K.kusatma.duplicate(true)
	var a: Dictionary = y["abluka"].duplicate()
	denetle(K.kaydet() and K.yukle() and K.kusatma == once and K.yerlesim_bul(once["yer"])["abluka"] == a, "kayıt birebir")
	for bozuk in [null, 4, {"yer": "Yok"}, {"yer": once["yer"], "isler": 3, "basla": NAN, "yardim": {"lider": "x"}, "koyler": [1]}]:
		var d := Ku.dogrula(bozuk)
		denetle(d.is_empty() or (d["yardim"].is_empty() and d["isler"]["siper"] == 0.0 and is_finite(d["basla"])), "bozuk %s" % [bozuk])
	y = K.yerlesim_bul(once["yer"])
	for bozuk in [5, {"erzak": INF}]:
		y["abluka"] = bozuk
		Ku.abluka_dogrula(y)
		denetle(not y.has("abluka") or is_finite(y["abluka"]["erzak"]), "bozuk ambar")

func _yz() -> void:
	var y := _yeni()
	K.oyuncu()["konum"] += Vector2(60, 0)
	var h := HaritaSahne.new()
	h.K = K
	var d: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 0)[0]
	d["konum"] = y["konum"] + Vector2(3, 0)
	d["birlik"] = {"piyade": 45, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.garnizon(y).assign({"piyade": 36, "okcu": 0, "suvari": 0, "atli_okcu": 0})
	denetle(not Ku.abluka_hedefi(d).is_empty(), "aç bırakılacak yer bulunur")
	d["durum"] = "kusat"
	d["hedef_yer"] = y["ad"]
	d["kusat_sure"] = 0.0
	var gunler := 0
	while d["durum"] == "kusat" and gunler < 40:
		gunler += 1
		for i in 24:
			K.saat_ekle(1.0)
			d["durum"] = "kusat" if d["durum"] == "kusat" else d["durum"]
			h._yz_kusatma(d, 1.0)
			if d["durum"] != "kusat":
				break
	denetle(gunler >= 3 and gunler <= 26, "lord uzun kuşatır (%d gün, sahip %s)" % [gunler, y["sahip"]])
	# Oyuncu yerinde beklerken (harita akmaz) kuşatma çözülmez
	y = _yeni()
	d = lordlar_ver(0)[0]
	d["konum"] = y["konum"]
	d["durum"] = "kusat"
	d["hedef_yer"] = y["ad"]
	Ku.abluka_tut(y)["erzak"] = 1.0
	K.garnizon(y).assign({"piyade": 12, "okcu": 0, "suvari": 0, "atli_okcu": 0})
	for i in 4:
		K.saat_ekle(24.0)
	denetle(not Ku.abluka(y).is_empty() and Ku.abluka(y)["ac"] >= 3 and K.toplam(K.garnizon(y)) < 12, "bekleyince kuşatma sürer (%d)" % K.toplam(K.garnizon(y)))
	# Oyuncunun kuşatılan yerini kurtarırken garnizon yardım eder
	y = _yeni()
	y["krallik"] = 0
	y["sahip"] = "Sen"
	var e: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 1)[0]
	e["konum"] = y["konum"]
	e["durum"] = "kusat"
	e["hedef_yer"] = y["ad"]
	denetle(Ku.savas_carpani(e) == 1.0, "kuşatma başlamadan pay yok")
	Ku.abluka_tut(y)
	denetle(Ku.savas_carpani(e) < 1.0 and y["ad"] in Ku.savas_notu(e), "garnizon arkadan vurur")
	h.free()

func _pencere() -> void:
	var y := _yeni()
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	var bas := func(yazi: String) -> bool:
		for b in ui._pencere.find_children("*", "Button", true, false):
			if b.text == yazi and not b.disabled:
				b.pressed.emit()
				return true
		return false
	ui._kusatma_penceresi(y)
	denetle(bas.call("Kuşatma kampı kur") and Ku.burada(y), "kamp düğmesi")
	await get_tree().process_frame
	denetle(not bas.call("Otomatik çöz"), "ilk gün hücum kapalı")
	denetle(bas.call("Buna geç") and K.kusatma["is"] == "siper", "iş seçimi")
	await get_tree().process_frame
	denetle(bas.call("Azıkçı yolla"), "azıkçı")
	await get_tree().process_frame
	K.kusatma["basla"] -= 48.0
	Ku.abluka(y)["ac"] = 6
	K.kusatma["haber"] = "Deneme haberi"
	ui._kusatma_penceresi(y)
	denetle(ui._pencere.find_children("*", "Label", true, false).any(func(l): return l.text == "Deneme haberi") and K.kusatma["haber"] == "", "günün haberi")
	denetle(bas.call("Koşul öner"), "teslim penceresi")
	await get_tree().process_frame
	denetle(bas.call("Öner") and K.kusatma.is_empty() and y["sahip"] == "Sen", "teslim kabul")
	await get_tree().process_frame
	y = _yeni()
	Ku.kur(y)
	ui._kusatma_penceresi(y)
	denetle(bas.call("Kuşatmayı kaldır"), "kaldırma sorusu")
	await get_tree().process_frame
	denetle(bas.call("Kaldır") and K.kusatma.is_empty(), "kuşatma kaldırıldı")
	ui.free()
