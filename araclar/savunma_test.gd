extends Node
## 0.78: kuşatılan yerin savunması: katılma, sektör, tahliye, yardım, otomatik ve sahnede savaş, sonuç, geri alma, kayıt, pencere.
const YUVA := 902078
const Ku := preload("res://kod/kampanya/kusatma.gd")
var K := Kampanya
var sayac := 0
var hata := 0
var d: Dictionary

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
	_yonetim()
	_sonuclar()
	_kayit()
	await _pencere()
	await _sahne()
	K.kayit_sil(YUVA)
	print("SAVUNMA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni(asker := 30, dusman := 60) -> Dictionary:
	K.yeni_oyun("lord", 0, false)
	seed(78)
	K.savaslar = [[0, 1, 1, 0, 0]]
	var o: Dictionary = K.oyuncu()
	o["birlik"] = {"piyade": asker, "okcu": 6, "suvari": 2, "atli_okcu": 0}
	K.kademe_esitle(o)
	K.altin = 5000
	K.yiyecek = 5000
	var y: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == "sehir" and K.yer_krallik(q) == 0)[0]
	y["sahip"] = "Sen"
	K.garnizon(y).assign({"piyade": 14, "okcu": 8, "suvari": 0, "atli_okcu": 0})
	o["konum"] = y["konum"]
	o["yol"] = PackedVector2Array()
	d = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 1)[0]
	d["konum"] = y["konum"] + Vector2(0, 5)
	d["yol"] = PackedVector2Array()
	d["birlik"] = {"piyade": dusman - 12, "okcu": 12, "suvari": 0, "atli_okcu": 0}
	d["durum"] = "kusat"
	d["hedef_yer"] = y["ad"]
	d["kusat_sure"] = 0.0
	Ku.abluka_tut(y)
	return y

func _yonetim() -> void:
	var y := _yeni()
	denetle(Ku.savunulabilir(y) and not Ku.savunmada(y), "katılınabilir")
	denetle(Ku.savunmaya_katil(y) == "" and Ku.savunmada(y), "savunmaya katıldı")
	denetle(Ku.sektor_kaydir("kapi", true) and is_equal_approx(K.savunma["sektor"]["kapi"], 0.4) and is_equal_approx(K.savunma["sektor"]["yedek"], 0.2), "sektör artar")
	Ku.sektor_kaydir("kapi", true)
	Ku.sektor_kaydir("kapi", true)
	denetle(not Ku.sektor_kaydir("sol", true) and Ku.sektor_kaydir("kapi", false), "yedek bitince artmaz")
	var t := 0.0
	for a in K.savunma["sektor"]:
		t += K.savunma["sektor"][a]
	denetle(is_equal_approx(t, 1.0), "toplam yüz")
	# Oyuncu içerideyken lord daha temkinli, kapı kendiliğinden açılmaz
	d["birlik"]["piyade"] = 55
	Ku.abluka(y)["ac"] = 9
	Ku.abluka(y)["erzak"] = 0.0
	var teslim := false
	for i in 40:
		teslim = teslim or Ku.yz_gunu(d, y) == "teslim"
	denetle(not teslim, "içerideyken teslim yok")
	# Tahliye
	var r: float = K.refah(y)
	denetle(Ku.tahliye(y) == "" and K.refah(y) < r and Ku.tahliye(y) != "", "tahliye")
	Ku.abluka(y)["erzak"] = 10.0
	Ku.abluka(y)["gun"] = -1
	Ku.abluka_gunu(y, 1.0)
	denetle(Ku.abluka(y)["erzak"] > 9.0, "ambar yavaşlar")
	Ku._halk_don(y)
	denetle(absf(K.refah(y) - r) < 1.0, "halk döner")
	# Yardım
	for o in K.ordular:
		if o["tur"] == "lord" and o["krallik"] == 0:
			o["konum"] = y["konum"] + Vector2(15, 0)
			o["durum"] = "bekle"
	Ku.yardim_cagir(y)
	var gelen: Array = K.ordular.filter(func(o): return o.get("durum", "") == "kurtar")
	denetle(gelen.size() > 0 and gelen.size() <= 4 and Ku.cagri_engeli_dost(y) != "", "yardım gelir (%d)" % gelen.size())
	var h := HaritaSahne.new()
	h.K = K
	denetle(Ku.kurtarma(y) == "" or gelen.size() == 1, "toplanmadan vurmaz")
	for i in 40:
		for o in gelen:
			if o["durum"] == "kurtar":
				h._yz(o, 0.5, false)
	denetle(gelen.all(func(o): return (o["konum"] as Vector2).distance_to(Ku.toplanma_yeri(y)) < 4.0), "yardım toplanır")
	var asker: int = gelen.reduce(func(t, o): return t + K.toplam(o["birlik"]), 0)
	var km: String = Ku.kurtarma(y)
	denetle(km != "" and gelen.all(func(o): return o["durum"] == "bekle") and gelen.reduce(func(t, o): return t + K.toplam(o["birlik"]), 0) < asker, "birlikte vurur: " + km)
	d["durum"] = "bekle"
	gelen[0]["durum"] = "kurtar"
	h._yz(gelen[0], 0.5, false)
	denetle(gelen[0]["durum"] == "bekle", "kuşatma bitince döner")
	h.free()
	# Ayrılınca kapanır
	y = _yeni()
	Ku.savunmaya_katil(y)
	K.oyuncu()["konum"] += Vector2(9, 0)
	Ku.savunma_denetle()
	denetle(K.savunma.is_empty(), "surlardan ayrılınca biter")

func _sonuclar() -> void:
	var y := _yeni(60, 40)
	Ku.savunmaya_katil(y)
	var g: int = K.toplam(K.garnizon(y))
	var u: int = K.un
	var m: String = Ku.savunma_sonucu(d, y, true, 0.2, 1.0)
	denetle("ZAFER" in m and y["sahip"] == "Sen" and d["durum"] == "yenik" or d.get("esir", false), "zafer")
	denetle(K.un > u and K.toplam(K.garnizon(y)) < g and K.savunma.is_empty() and not y.has("abluka"), "kayıp paylaşılır, kuşatma biter")
	y = _yeni(20, 90)
	Ku.savunmaya_katil(y)
	m = Ku.savunma_sonucu(d, y, false, 1.0, 0.3)
	denetle("düştü" in m and y["sahip"] == d["ad"] and K.toplam(d["birlik"]) < 90, "yenilgi")
	denetle(K.Sifa.yarali_sayisi() > 0, "yenilgide yaralı kurtulur")
	denetle(Ku.dost_halk(y) > 0, "halk eski sahibini bekler")
	K.oyuncu()["konum"] = y["konum"]
	K.oyuncu()["birlik"]["piyade"] = 50
	K.kademe_esitle(K.oyuncu())
	Ku.kur(y)
	var c1: float = Ku.hucum_carpani(y)
	var i1: float = Ku.irade(y)
	y.erase("dost_halk")
	denetle(Ku.hucum_carpani(y) > c1 and Ku.irade(y) > i1 + 10.0, "geri alma kolaylığı")
	# Otomatik: güçlü savunma çoğu kez tutar, zayıf düşer
	var tut := 0
	for i in 12:
		y = _yeni(45, 50)
		Ku.savunmaya_katil(y)
		seed(i)
		if "ZAFER" in Ku.savunma_otomatik(d, y):
			tut += 1
	var tut2 := 0
	for i in 12:
		y = _yeni(5, 120)
		Ku.savunmaya_katil(y)
		seed(i)
		if "ZAFER" in Ku.savunma_otomatik(d, y):
			tut2 += 1
	denetle(tut >= 10 and tut2 <= 2, "otomatik savunma (%d, %d)" % [tut, tut2])

	# Seçkin ordu otomatik savunmada da güçlüdür
	var sonuc := [0, 0]
	for sec in 2:
		for i in 8:
			y = _yeni(30, 78)
			K.oyuncu()["kademe"]["piyade"] = [30, 0, 0] if sec == 0 else [0, 0, 30]
			Ku.savunmaya_katil(y)
			seed(i)
			if "ZAFER" in Ku.savunma_otomatik(d, y):
				sonuc[sec] += 1
	denetle(sonuc[1] > sonuc[0], "seçkin ordu daha iyi savunur %s" % [sonuc])
	# Tahliye edilen halka yağma dokunmaz
	var kalan := []
	for tah in 2:
		y = _yeni()
		if tah == 1:
			Ku.tahliye(y)
		K.yz_ele_gecir(d, y)
		kalan.append(K.refah(y))
	denetle(kalan[1] > kalan[0], "tahliye yağmadan korur %s" % [kalan])
	# Oyuncunun kentine ilk iki gün hücum yok
	y = _yeni(5, 200)
	K.oyuncu()["konum"] += Vector2(50, 0)
	denetle(Ku.yz_gunu(d, y) == "bekle", "yetişecek zaman var")
	Ku.abluka(y)["basla"] -= 48.0
	denetle(Ku.yz_gunu(d, y) == "saldir", "iki gün sonra hücum")

func _kayit() -> void:
	# Başka bir yer kuşatılırken sıradan çeteden kaçılabilir (0.78-0.89: düğme betik hatasıyla boşa düşüyordu)
	_yeni()
	denetle(Ku.kusatan({}).is_empty(), "hedefsiz ordu kimseyi kuşatmaz")
	var y := _yeni()
	Ku.savunmaya_katil(y)
	Ku.sektor_kaydir("sol", true)
	Ku.tahliye(y)
	var once: Dictionary = K.savunma.duplicate(true)
	denetle(K.kaydet() and K.yukle() and K.savunma == once and K.yerlesim_bul(once["yer"]).has("tahliye"), "kayıt birebir")
	for bozuk in [null, 3, {"yer": "Yok", "sektor": {}}, {"yer": once["yer"], "sektor": {"sol": NAN, "kapi": 0.3}, "cagri": "x"}]:
		var s := Ku.savunma_dogrula(bozuk)
		denetle(s.is_empty() or s["sektor"] == Ku.SEKTOR_ILK, "bozuk %s" % [bozuk])

func _pencere() -> void:
	var y := _yeni()
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	var bas := func(yazi: String) -> bool:
		for b in ui._pencere.find_children("*", "Button", true, false):
			if b.text.strip_edges() == yazi and not b.disabled:
				b.pressed.emit()
				return true
		return false
	ui.yerlesim_ac(y)
	denetle(bas.call("Savunmaya katıl") and Ku.savunmada(y), "katılma düğmesi")
	await get_tree().process_frame
	denetle(bas.call("Artır") and is_equal_approx(K.savunma["sektor"]["sol"], 0.3), "sektör düğmesi")
	await get_tree().process_frame
	denetle(bas.call("Ulak yolla"), "ulak düğmesi")
	await get_tree().process_frame
	denetle(bas.call("Tahliye · 120 altın") and y.has("tahliye"), "tahliye düğmesi")
	await get_tree().process_frame
	K.savunma["hucum"] = true
	ui.savunma_savasi(d, y)
	denetle(bas.call("Savunma düzeni"), "hücum penceresi")
	await get_tree().process_frame
	denetle(not bas.call("Bekle") and bas.call("Surlara!"), "hücum ertelenemez")
	await get_tree().process_frame
	K.savunma["hucum"] = false
	ui.karsilasma_ac(d)
	denetle(not bas.call("Kaç") and bas.call("Surlara dön") and d["durum"] == "kusat", "huruçtan vazgeçmek kuşatmayı kaldırmaz")
	await get_tree().process_frame
	ui.free()

func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _sahne() -> void:
	var y := _yeni(24, 60)
	Ku.savunmaya_katil(y)
	var kur: Dictionary = Ku.savunma_kurulumu(d, y)
	denetle(kur["muttefik"]["piyade"] == 24 + 2 + 14 and kur["muttefik"]["suvari"] == 0 and kur["m_kadro"]["piyade"].size() == 40, "garnizon safa katılır")
	kur["araclar"]["mancinik"] = 1
	kur["araclar"]["kule"] = 1
	kur["araclar"]["agir"] = 1
	K.bekleyen_savas = {"savunma_yeri": y["ad"], "dusman_id": d["id"], "kurulum": kur}
	K.aktif = true
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await _bekle(3)
	var s := Savas.ornek
	denetle(Dunya.savunma and Dunya.saldiran() == 1, "savunma sahnesi")
	var adlar: Array = s.muttefik_birlikleri.map(func(b): return b.get_meta("ad") if b.has_meta("ad") else b.tur)
	denetle(adlar == ["Sol sur", "Sağ sur", "Kapı", "Yedek", "okcu"], "bölükler %s" % [adlar])
	var sol: Birlik = s.muttefik_birlikleri[0]
	denetle(sol.uyeler.all(func(a): return a.global_position.x > 0.0 and Dunya.taraf(a.global_position) == 1), "sol sur bölüğü yerinde")
	denetle(Dunya.taraf(s.oyuncu.global_position) == 1, "oyuncu surda")
	denetle(KusatmaAraci.hepsi.filter(func(a): return a.takim == 0).all(func(a): return a.tur == "sur") and KusatmaAraci.hepsi.filter(func(a): return a.takim == 1).size() == 3, "araç tarafları")
	s.evre = Savas.Evre.SAVAS
	s.evre_suresi = 0.0
	s.emir_ver(Birlik.Emir.SALDIR)
	denetle(sol.emir == Birlik.Emir.TUT and s.muttefik_birlikleri[3].emir == Birlik.Emir.SALDIR, "surdakiler yerini bırakmaz")
	s.emir_ver(Birlik.Emir.TUT)
	s.oyuncu.savasci.azami_can = 1e6
	s.oyuncu.savasci.can = 1e6
	# Oyuncu rampadan iner ve çıkar
	s.oyuncu.global_position = Vector3(10, 0.2, Dunya.SUR_Z - 9.5)
	for i in 90:
		s.oyuncu.velocity.z = 0.0
		s.oyuncu.rotation.y = PI
		Dokunmatik.ornek.hareket = Vector2(0, -1)
		await get_tree().physics_frame
	Dokunmatik.ornek.hareket = Vector2.ZERO
	denetle(Dunya.taraf(s.oyuncu.global_position) == 1, "içeriden sura çıkılır %s" % s.oyuncu.global_position)
	# Yol: sokaktan sura iç merdivenle çıkılır
	for bas in [Vector3(0, 0, -31), Vector3(-20, 0, -30), Vector3(9.5, 0, -30.5), Vector3(3, 0, -40)]:
		var p: Vector3 = bas
		for i in 500:
			var on := p
			p += Dunya.kusatma_yolu(p, Vector3(9, 5, -26.5)) * 0.1
			# merdiven yüksekliği
			var rx := 10.0 * signf(p.x)
			var yk := Dunya.SUR_H * clampf((p.z + 35.5) / 6.5, 0.0, 1.0)
			p.y = yk if absf(p.x - rx) < 1.2 and (on.y > 0.0 or on.z < -34.9) and p.z < -28.9 and p.z > -35.5 else (5.0 if p.z >= -28.9 and on.y > 4.5 else 0.0)
			if p.z > -28.0 and p.y > 4.0:
				break
		denetle(p.y > 4.0, "iç merdiven yolu %s → %s" % [bas, p])
	# Uçtan uca: savaş biter
	s.oyuncu.savasci.azami_can = 100.0
	s.oyuncu.savasci.can = 100.0
	Engine.time_scale = 6.0
	Engine.physics_ticks_per_second = 180
	Engine.max_physics_steps_per_frame = 30
	var ekip := false
	for i in 30 * 240:
		await get_tree().physics_frame
		ekip = ekip or KusatmaAraci.hepsi.any(func(a): return a.takim == 1 and a.ekip > 0)
		if s.bitti():
			break
	print("SAVUNMA SAHNE süre %.0f bizim %d düşman %d kapı %.0f gedik %s kazandı %s" % [s.evre_suresi, s.muttefik_canli, s.dusman_canli, Dunya.kapi_can, Dunya.gedik, s.kazandi])
	Engine.time_scale = 1.0
	denetle(ekip, "düşman mürettebatı çalışır")
	denetle(s.hucum_basladi and s.bitti(), "düşman hücum eder ve savaş biter")
	var o: Array = s.kayip_oranlari()
	K.savas_sonucu(s.kazandi, o[0], o[1])
	denetle(K.bekleyen_savas.is_empty() and K.savunma.is_empty() and (y["sahip"] == "Sen") == s.kazandi, "sonuç haritaya işlenir")
	sahne.free()
	Dunya.savunma = false
	Dunya.ic_duzen = false
	Dunya.araclar = {}
	Dunya.kusatma = ""
	await get_tree().process_frame
