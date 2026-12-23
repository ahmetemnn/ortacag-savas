extends Node
## 0.91 hata avında bulunan ve düzeltilen hatalar. Her denetim eski kodda kalır.
const YUVA := 902160
var K := Kampanya
var h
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
	seed(91)
	_turkce()
	_kampanya()
	await _harita()
	await _arayuz()
	await _oyuncu()
	K.kayit_sil(YUVA)
	print("HATA91 · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _turkce() -> void:
	denetle(Turkce.buyuk("klan reisi") == "KLAN REİSİ" and Turkce.buyuk("ışık") == "IŞIK", "büyük harf")
	for x in [["Zahrun", "i", "Zahrun'u"], ["Zahrun", "e", "Zahrun'a"], ["Drakmor", "in", "Drakmor'un"], ["Aldrenhal", "den", "Aldrenhal'dan"], ["Ilwen", "i", "Ilwen'i"], ["Kurultay Kalesi", "i", "Kurultay Kalesi'ni"],
			["Kurultay Kalesi", "den", "Kurultay Kalesi'nden"], ["Sereth", "de", "Sereth'te"], ["Halvenia", "e", "Halvenia'ya"], ["Taş Köprü", "i", "Taş Köprü'yü"], ["Layla Banu", "i", "Layla Banu'yu"], ["Halvenia", "in", "Halvenia'nın"], ["Karvhal", "i", "Karvhal'ı"]]:
		denetle(Turkce.ek(x[0], x[1]) == x[2], "ek %s (%s)" % [Turkce.ek(x[0], x[1]), x[2]])

func _surlu(k: int) -> Dictionary:
	return K.yerlesimler.filter(func(y): return y["tur"] == "kale" and K.yer_krallik(y) == k)[0]

func _kampanya() -> void:
	# Eşya ve yetenek kampanya savaşlarında da işler
	K.yeni_oyun("lord", 0, false)
	var d: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord")[0]
	var kl := _surlu(3)
	for s in [K.savas_kurulumu(d), K.kusatma_kurulumu(kl), K.Kusatma.savunma_kurulumu(d, kl)]:
		denetle(s.get("oyuncu", {}) == K.oyuncu_gelisimi(), "kurulum oyuncunun gelişimini taşır")
	var ks: Dictionary = K.kusatma_kurulumu(kl)
	denetle(ks["d_kultur"] == 3 and ks["d_renk2"] == K.kr(3)["renk2"] and ks["m_kultur"] == K.kultur(K.oyuncu()), "kuşatmada kıyafetler kendi krallığının")
	# Seçilen silah elinde başlar; en iyi eşya bile tek vuruşta öldürmez
	var eski: int = Ayarlar.oyuncu_silah
	for i in Ayarlar.SILAH_SINIFLARI.size():
		Ayarlar.oyuncu_silah = i
		K.yeni_oyun("parali", -1, false)
		denetle(Esyalar.tur(K.kusanilan["silah1"]) == K.SILAH_YETENEGI[Ayarlar.SILAH_SINIFLARI[i]] and K.oyuncu_gelisimi()["hasar"] > 0.95, "başlangıç silahı " + Ayarlar.SILAH_SINIFLARI[i])
	Ayarlar.oyuncu_silah = Ayarlar.SILAH_SINIFLARI.find("kilic")
	K.yeni_oyun("lord", 0, false)
	var bas_h: float = K.oyuncu_gelisimi()["hasar"]
	for a in K.YETENEKLER:
		K.yetenek[a] = 150
	for a in K.OZELLIKLER:
		K.ozellik[a] = 10
	K.kusanilan["silah1"] = "efsanevi_kilic#5"
	K.kusanilan["govde"] = "levha_zirh#5"
	var en: Dictionary = K.oyuncu_gelisimi()
	denetle(en["hasar"] > bas_h * 1.35 and en["hasar"] * 40.0 < 95.0, "azalan getiri: hasar %.2f → %.2f" % [bas_h, en["hasar"]])
	Ayarlar.oyuncu_silah = eski
	# Vasallıktan kalma düşmanlık yeni tahta taşınmaz
	K.yeni_oyun("tuccar", -1, false)
	K.kisisel_dusman = [3]
	K.statu = "vasal"
	K.oyuncu_krallik = 2
	K.krallik_kur("Deneme")
	denetle(not K.savasta(3, K.OYUNCU_K), "eski düşmanlık canlanmaz")
	# Yenilen dost yere çekilir (tüccardan vasal olan)
	K.yeni_oyun("tuccar", -1, false)
	K.statu = "vasal"
	K.oyuncu_krallik = 0
	K.savaslar = [[0, 5, 1, 0, 0]]
	for y in K.yerlesimler.filter(func(v): return K.yer_krallik(v) == 5).slice(0, 6):
		K.oyuncu()["konum"] = y["konum"]
		K.yenilgi_uygula({"ad": "X", "tur": "lord", "krallik": 5, "birlik": {}, "id": -5})
		var p: Vector2 = K.oyuncu()["konum"] - Vector2(3, 3)
		denetle(K.yerlesimler.any(func(v): return (v["konum"] as Vector2).distance_to(p) < 0.1 and not K.oyuncuya_dusman(K.yer_krallik(v))), "yenilen dost yere çekilir " + y["ad"])
	K.statu = "haydut"
	K.oyuncu_krallik = -1
	var once: Vector2 = K.oyuncu()["konum"]
	K.yenilgi_uygula({"ad": "X", "tur": "lord", "krallik": 5, "birlik": {}, "id": -5})
	denetle(K.oyuncu()["konum"] != once, "haydut da bir yere çekilir")
	# Haftalık işler 48 saatte bir kez işler
	for g in [12, 13]:
		K.yeni_oyun("tuccar", -1, false)
		while K.gun() < g:
			K.saat_ekle(24.0)
		var n: int = K.Maliye.durum()["gecmis"].size()
		K.saat_ekle(48.0)
		denetle(K.gun() == g + 2 and K.Maliye.durum()["gecmis"].size() == n + 1, "%d. günden 48 saat: defter bir kez kapanır" % g)
	# Krallık kurunca süren savaş sürer, gücü ordunu sayar
	K.yeni_oyun("parali", -1, false)
	K.un = 60
	K.savas_ilan_et(3)
	K.kusatma_kazanildi(_surlu(3))
	denetle(K.statu == "kral" and K.savasta(3, K.OYUNCU_K), "savaş yeni tahta geçer")
	var g0: float = K.krallik_gucu(K.OYUNCU_K)
	K.asker_ekle(K.oyuncu(), "piyade", 100, 2)
	denetle(K.krallik_gucu(K.OYUNCU_K) > g0 + 50.0, "kendi ordun krallık gücüne girer")
	# Ambargo uzman malını tüketir, betik hatası vermez
	var s6: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and K.yer_krallik(y) == 6)[0]
	K.pazar_hazirla(s6)
	var mal: String = Kultur.uzmanlik(6)["mal"]
	var stok: float = s6["stok"][mal]
	K.Ticaret.durum()["ambargo"][6] = 1
	K.Ticaret._ambargo_gunu()
	denetle(s6["stok"][mal] < stok, "ambargo stoku düşürür")
	# Taç düşünce lordlar yeni krallığa geçer
	var l: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 2)[0]
	l["krallik"] = K.OYUNCU_K
	l["oyuncu_lordu"] = true
	K.un = 200
	K.iliski[1] = 80
	denetle(K.vasal_ol(1) == "" and l["krallik"] == 1 and K.lordlarim().is_empty(), "biat edince lordlar da geçer")
	l["krallik"] = K.OYUNCU_K
	K.kaydet()
	K.yukle(YUVA)
	denetle(K.lordlarim().is_empty(), "eski kayıttaki sahipsiz lord yerleşir")
	# Kervan adları
	K.yeni_oyun("tuccar", -1, false)
	K.ordular = K.ordular.filter(func(o): return o["tur"] != "kervan")
	K.altin = 90000
	var y: Dictionary = K.yerlesimler.filter(func(v): return v["tur"] == "sehir")[0]
	for i in 3:
		K.kervan_kur(y)
	K.ordular.erase(K.kervanlar()[0])
	K.kervan_kur(y)
	var adlar := {}
	for k in K.kervanlar():
		adlar[k["ad"]] = true
	denetle(adlar.size() == K.kervanlar().size(), "kervan adları tek")

func _dokun(konum: Vector2, basili: bool, no := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = no
	e.position = konum
	e.pressed = basili
	h._unhandled_input(e)

func _harita() -> void:
	K.yeni_oyun("lord", 0, false)
	h = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	h._arayuz.set_process(false)
	await get_tree().process_frame
	# Başkası kuşatırken kaçış: kuşatma sürer
	var y := _surlu(0)
	var d: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 5)[0]
	K.savaslar = [[0, 5, 1, 0, 0]]
	d["durum"] = "kusat"
	d["hedef_yer"] = y["ad"]
	d["konum"] = y["konum"] + Vector2(0, 5)
	K.oyuncu()["konum"] = y["konum"] + Vector2(0, 4)
	K.oyuncu()["kacis"] = 0.0
	K.Kusatma.abluka_tut(y)
	denetle(K.Kusatma.savunulabilir(y), "savunulabilir")
	h._arayuz.karsilasma_ac(d)
	await get_tree().process_frame
	denetle(h._arayuz._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "Surlara gir"), "karşılaşmada surlara girilir")
	h.savas_sec(d, "kac")
	denetle(d["durum"] == "kusat" and K.oyuncu()["kacis"] > K.saat, "kaçan oyuncu kuşatmayı kaldırmaz")
	# Savunmadayken beklenir
	h._arayuz._pencere_kapat()
	K.oyuncu()["kacis"] = 0.0
	denetle(K.Kusatma.savunmaya_katil(y) == "", "savunmaya katılır")
	h._arayuz._pencere_kapat()
	await get_tree().process_frame
	h._carpismalar()
	denetle(not h._arayuz.pencere_acik(), "surların içinde karşılaşma açılmaz")
	K.savunma = {}
	h._carpismalar()
	denetle(h._arayuz.pencere_acik(), "surların dışında açılır")
	h._arayuz._pencere_kapat()
	await get_tree().process_frame
	# Hayalet parmak
	K.aktif = true
	_dokun(Vector2(300, 300), true, 0)
	_dokun(Vector2(400, 300), true, 1)
	h._arayuz.bilgi_goster("deneme")
	_dokun(Vector2(300, 300), false, 0)
	h._arayuz._pencere_kapat()
	await get_tree().process_frame
	_dokun(Vector2(400, 300), false, 1)
	denetle(h._dokunuslar.is_empty(), "pencere açılınca parmaklar bırakılır")
	_dokun(Vector2(500, 300), true, 0)
	denetle(h._dokunuslar.size() == 1 and not h._surukledi, "sonraki dokunuş temiz başlar")
	_dokun(Vector2(500, 300), false, 0)
	h._arayuz._pencere_kapat()
	h.queue_free()
	h = null
	await get_tree().process_frame

func _arayuz() -> void:
	K.yeni_oyun("lord", 0, false)
	K.altin = 105000
	K.un = 640
	for g in [Vector2i(1600, 900), Vector2i(1200, 900), Vector2i(1950, 900)]:
		var sv := SubViewport.new()
		sv.size = g
		add_child(sv)
		var a = load("res://kod/kampanya/harita_arayuz.gd").new()
		sv.add_child(a)
		for i in 4:
			await get_tree().process_frame
		var menu = a.find_children("*", "Button", true, false).filter(func(b): return b.text == "Menü")
		denetle(not menu.is_empty() and menu[0].get_global_rect().end.x <= g.x + 1.0, "Menü ekranda %s (%d)" % [g, menu[0].get_global_rect().end.x if not menu.is_empty() else -1])
		sv.queue_free()
		await get_tree().process_frame

func _oyuncu() -> void:
	var z := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(40, 0.2, 40)
	z.add_child(c)
	z.position.y = -0.1
	add_child(z)
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.gelisim_uygula({"hasar": 2.0, "can": 50.0})
	var once := [o.savasci.hasar, o.savasci.menzil, o.savasci.govde_ust, o.savasci.govde_yaricap, o.savasci.sersem_suresi]
	o.yedek_at_koy(o.global_position + Vector3(1.0, 0, 0), 0.0, Color.BLUE)
	await get_tree().process_frame
	o.ata_bin()
	denetle(o.atta and o.savasci.govde_ust > 2.0, "ata bindi")
	o.savasci.hasar *= 1.5
	o._attan_dus()
	denetle([o.savasci.hasar, o.savasci.menzil, o.savasci.govde_ust, o.savasci.govde_yaricap, o.savasci.sersem_suresi] == once, "attan düşünce yaya değerleri döner")
	var s := Savasci.new()
	denetle(not s.oldu_mu(), "canlı")
	s.sessiz_cik()
	denetle(not s.canli() and not s.oldu_mu(), "atı ölen binici öldürme sayılmaz")
	s.free()
	o.queue_free()
	await get_tree().process_frame
