extends "res://araclar/ceviri_test.gd"
## 0.96: pencere dışındaki yazılar. Ana menü, karakter oluşturma, savaş ekranı, şehir ve otuz günün haberleri.
const Sim := preload("res://araclar/dunya_sim.gd")

func _metin(x: String, yer: String) -> void:
	var c := Ceviri._tek
	_toplam[x] = true
	c.eksikler.clear()
	c._bellek.erase(x)
	c.cevir(x)
	for e in c.eksikler:
		if not _ozel_ad(e):
			_eksik[e] = "%s ← %s" % [yer, x.left(100).replace("\n", "⏎")]

func _ready() -> void:
	get_window().size = Vector2i(1600, 738)
	await _bekle()
	Ayarlar.ata("dil", "en")
	Ceviri._tek.denetim = true
	K.yuva = 902183
	K.yeni_oyun("lord", 0, false)
	var m: Node = load("res://sahneler/ana_menu.tscn").instantiate()
	add_child(m)
	await _bekle()
	for s in ["_ana_sayfa", "_yeni_sayfa", "_yukle_sayfa", "_ozel_sayfa"]:
		m.call(s)
		await _bekle()
		_tara(m, "menü" + s)
	m.free()
	var k: Node = load("res://sahneler/karakter_olustur.tscn").instantiate()
	add_child(k)
	for a in k.ADIMLAR.size():
		k._adim = a
		k._goster()
		await _bekle()
		_tara(k, "karakter %d" % a)
	k.free()
	# Savaş ekranı: elle çizilen yazılar da motordan geçer
	K.yeni_oyun("lord", 0, false)
	K.savaslar = [[0, 1, 1, 0, 0]]
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 1)[0]
	d["birlik"] = {"piyade": 8, "okcu": 4, "suvari": 2, "atli_okcu": 0}
	K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": K.savas_kurulumu(d)}
	K.aktif = true
	Ceviri._tek._bellek.clear()
	Ceviri._tek.eksikler.clear()
	add_child(load("res://sahneler/ana.tscn").instantiate())
	await _bekle(4)
	var s := Savas.ornek
	s.mevzi_onayla() if s.mevzi != null else null
	s.evre = Savas.Evre.SAVAS
	s.evre_suresi = 0.0
	var g := Dokunmatik.ornek
	g._dokunma_var = true
	for sayfa in 5:
		g.komut_acik = true
		g.emir_sayfasi = sayfa
		await _bekle(3)
	g.harita_ac(s)
	await _bekle(3)
	g.harita_kapat()
	for i in Talim.SON + 1:
		_metin(Talim.metin(i, true), "talim")
	s._bitir(true)
	await _bekle(3)
	for e in Ceviri._tek.eksikler:
		if not _ozel_ad(e):
			_eksik[e] = "savaş"
	for x in Ceviri._tek._bellek:
		_toplam[x] = true
	for c in get_children():
		c.free()
	# Otuz günün haberleri ve tarihçe
	var sim := Sim.new()
	sim.set_meta("sinama", true)
	add_child(sim)
	await sim.kur(3)
	await sim.ilerlet(30, 1.0)
	for x in K.gunluk:
		_metin(x, "haber")
	for r in Rehber.ADIMLAR:
		_metin(r[1], "rehber")
	sim.free()
	for e in _eksik:
		if "dok" in OS.get_cmdline_user_args():
			print("EKSİK\t", JSON.stringify(e), "\t", _eksik[e])
	if "dok" in OS.get_cmdline_user_args():
		for x in _toplam:
			if not Ceviri._tek._tam.has(x) and Ceviri.y(x) != x:
				print("ÇİFT\t", JSON.stringify(x), "\t", JSON.stringify(Ceviri.y(x)))
	var oran := 1.0 - float(_eksik.size()) / maxf(1.0, _toplam.size())
	print("KAPSAM %d metin · eksik parça %d · %%%.1f" % [_toplam.size(), _eksik.size(), oran * 100.0])
	denetle(oran > 0.95, "çeviri kapsamı %%%.1f" % (oran * 100.0))
	Ayarlar.ata("dil", "tr")
	K.kayit_sil(902183)
	print("ÇEVİRİ SAHNE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
