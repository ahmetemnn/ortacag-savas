extends Node
## 0.76: kampta araç yapımı, sahnede mürettebat, atış, onarım, kule, gedik, sur balistası ve oyuncu kontrolü.
const YUVA := 902076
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
	var y := _kamp()
	await _sahne(y)
	K.kayit_sil(YUVA)
	print("ARAÇ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kamp() -> Dictionary:
	K.yeni_oyun("lord", 0, false)
	seed(76)
	K.savaslar = [[0, 1, 1, 0, 0]]
	var o: Dictionary = K.oyuncu()
	o["birlik"] = {"piyade": 40, "okcu": 8, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(o)
	K.yiyecek = 9000
	K.altin = 5000
	var y: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == "kale" and K.yer_krallik(q) == 1)[0]
	o["konum"] = y["konum"]
	o["yol"] = PackedVector2Array()
	Ku.kur(y)
	K.kusatma["huruc"] = K.gun()
	var p: int = K.altin
	denetle(Ku.arac_yap("balista") == "" and K.altin == p - 110 and Ku.arac_yap("kule") != "", "yapım başlar, tek iş")
	for i in 60:
		Ku.ilerle(1.0)
	denetle(Ku.arac_sayisi("balista") == 1 and K.kusatma["yapim"].is_empty() and "Balista" in K.kusatma["haber"], "araç biter")
	var h1: float = Ku.hucum_carpani(y)
	K.kusatma["arac"] = {"balista": 2, "mancinik": 2, "kule": 2, "agir": 1}
	denetle(Ku.hucum_carpani(y) < h1 * 0.75 and Ku.hucum_carpani(y) > 0.4 and Ku.hucum_carpani(y, false) > Ku.hucum_carpani(y), "araçlar hücuma katkı verir")
	denetle(Ku.yapim_engeli("agir") != "", "üst sınır")
	K.kusatma["yapim"] = {"tur": "kule", "is": 12.0}
	var once: Dictionary = K.kusatma.duplicate(true)
	denetle(K.kaydet() and K.yukle() and K.kusatma == once, "kayıt birebir %s %s" % [once, K.kusatma])
	var bozuk := Ku.dogrula({"yer": y["ad"], "arac": {"kule": 99, "x": 4}, "yapim": {"tur": "x"}})
	denetle(bozuk["arac"] == {"kule": 2} and bozuk["yapim"].is_empty(), "bozuk araç kaydı")
	return K.yerlesim_bul(y["ad"])

func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _arac(t: String) -> KusatmaAraci:
	return KusatmaAraci.hepsi.filter(func(a): return a.tur == t)[0]

func _sahne(y: Dictionary) -> void:
	K.kusatma["isler"]["merdiven"] = 100.0
	K.bekleyen_savas = {"yerlesim": y["ad"], "kurulum": K.kusatma_kurulumu(y)}
	K.aktif = true
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await _bekle(2)
	var s := Savas.ornek
	denetle(KusatmaAraci.hepsi.size() == 8, "bütün araçlar kuruldu (%d)" % KusatmaAraci.hepsi.size())
	var kule := _arac("kule")
	denetle(not Dunya.cikis_acik(-13.0) and Dunya.cikis_acik(33.0), "kule yanaşmadan çıkış yok")
	s.evre = Savas.Evre.SAVAS
	s.evre_suresi = 0.0
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	s.oyuncu.savasci.azami_can = 1e6
	s.oyuncu.savasci.can = 1e6
	for x in Savasci.hepsi:  # savaş araçlar denenirken bitmesin
		x.azami_can = 1e6
		x.can = 1e6
		x.moral = 1e6
	var z0 := kule.position.z
	var atti := false
	for i in 240 * 5:
		await get_tree().physics_frame
		atti = atti or KusatmaAraci.gulleler.any(func(g): return g[3].takim == 0)
	print("DURUM evre ", s.evre, " bizim ", s.muttefik_canli, " düşman ", s.dusman_canli, " kapı ", Dunya.kapi_can, " ", KusatmaAraci.ozet())
	denetle(KusatmaAraci.hepsi.any(func(a): return a.takim == 0 and a.ekip > 0), "mürettebat araçların başında")
	denetle(kule.position.z < z0 or kule.kirik, "kule yürüyor (%.1f → %.1f)" % [z0, kule.position.z])
	denetle(atti, "araçlar atış yaptı")
	var piyade := Savasci.hepsi.filter(func(x): return x.takim == 0 and x.savasiyor() and x.govde is Asker)
	var gorevli := piyade.filter(func(x): return x.govde.has_meta("arac") or x.govde.has_meta("koc"))
	denetle(gorevli.size() <= int(piyade.size() * 0.5) + 4, "ordunun tamamı araçta değil (%d/%d)" % [gorevli.size(), piyade.size()])
	denetle(KusatmaAraci.hepsi.filter(func(a): return a.takim == 0 and a.calisir()).all(func(a): return a.ekip > 0 or a.tur == "balista"), "ekip araçlara dağılır: " + KusatmaAraci.ozet())
	# Sınır küçülünce ekip döner; surun üstündeki asker araca atanmaz
	var ust: Asker = piyade.filter(func(x): return not x.govde.has_meta("koc"))[0].govde
	ust.set_meta("arac", _arac("mancinik"))
	ust.set_meta("arac_yer", 1)
	ust.global_position = Vector3(8, 5.3, -26)
	KusatmaAraci.ekip_dagit()
	denetle(not ust.has_meta("arac"), "sur üstündeki ekipten çıkar")
	for b in s.muttefik_birlikleri:
		b.emir = Birlik.Emir.SALDIR
	var kk := Dunya.kapi_kirik
	Dunya.kapi_kirik = true
	KusatmaAraci.ekip_dagit()
	var kalan := piyade.filter(func(x): return x.savasiyor() and x.govde.has_meta("arac")).size()
	denetle(kalan <= int(piyade.size() * 0.2) and kalan < gorevli.size(), "hücumda ekip orduya döner (%d)" % kalan)
	Dunya.kapi_kirik = kk
	for b in s.muttefik_birlikleri:
		b.emir = Birlik.Emir.TUT
	# Surlar dururken garnizon kaçmaz
	denetle(s.dusman_kacan == 0 and not s._bozgun_duyuruldu[1], "garnizon savaşmadan dağılmaz")
	# Kırılma ve onarım
	var m := _arac("mancinik")
	m.kirik = false
	m.hasar_al(9999.0)
	denetle(m.kirik and m.durum().begins_with("onar"), "araç kırılır")
	m.onarim = KusatmaAraci.ONARIM - 0.01
	m.ekip = 2
	m._ekip_sayac = 1.0
	await _bekle(3)
	denetle(not m.kirik and m.can > 100.0, "mürettebat onarır")
	# Kule yanaşması
	kule.kirik = false
	kule.can = 500.0
	kule.position.z = Dunya.SUR_Z + 2.02
	kule.ekip = 3
	kule._ekip_sayac = 1.0
	await _bekle(6)
	denetle(kule.bitti and Dunya.cikis_acik(kule.position.x) and kule.durum() == "yanaştı", "kule yanaşır, yol açılır")
	var q := PhysicsRayQueryParameters3D.create(Vector3(kule.position.x, 8, -21.75), Vector3(kule.position.x, 0, -21.75))
	var iz: Dictionary = kule.get_world_3d().direct_space_state.intersect_ray(q)
	denetle(not iz.is_empty() and iz.position.y > 2.0, "rampa çarpışması açılır")
	# Oyuncu mancınığın başında
	s.oyuncu.global_position = m.global_position + Vector3(0, 0.1, 2.0)
	await _bekle(2)
	denetle(KusatmaAraci.yakin(s.oyuncu) == m, "araca uzanır")
	s.oyuncu.savasci.blok_baslat(Savasci.Yon.TEPE)
	m.gec(s.oyuncu)
	denetle(s.oyuncu.savasci.durum != Savasci.Durum.BLOK, "araca geçince blok iner")
	denetle(s.oyuncu.arac == m, "oyuncu araçta")
	m.sayac = 0.0
	var yon := Vector3(0.1, 0.05, -1).normalized()
	for i in 200:
		m.kullan(yon, true, false, 1.0 / 60.0)
	denetle(is_equal_approx(m.guc, 1.0), "güç dolar")
	var hz := m.atis_hizi(yon)
	var beklenen := m.dusus(hz)
	denetle(beklenen.z < -10.0, "menzil sura yeter (%s)" % beklenen)
	s.oyuncu._girdi_iptal()
	denetle(m.guc == 0.0, "iptalde güç sıfırlanır")
	m.guc = 1.0
	# Halka, taşın gerçekten çarptığı yerde
	var asagi := Vector3(0, -0.34, -0.94).normalized()
	m.guc = 0.8
	denetle(m.dusus(m.atis_hizi(asagi)).y < 4.0, "sur yüzüne çarpan atışın halkası surun üstünde değil")
	m.guc = 1.0
	var sayi := KusatmaAraci.gulleler.size()
	m.kullan(yon, false, true, 1.0 / 60.0)
	denetle(KusatmaAraci.gulleler.size() == sayi + 1 and m.sayac > 0.0, "atış")
	m.hasar_al(9999.0)
	denetle(s.oyuncu.arac == null and m.kullanan == null, "kırılan araçtan inilir")
	# Balista oku düşmanı vurur
	var b := _arac("balista")
	b.kirik = false
	b.can = 100.0
	var d: Array = Savasci.hepsi.filter(func(x): return x.takim == 1 and x.savasiyor())
	if not d.is_empty():
		var hedef: Savasci = d[0]
		var kendi := b.global_position
		b.global_position = hedef.govde.global_position + Vector3(0, 0.2, 5.0)
		b.rotation.y = 0.0
		var can: float = hedef.can
		b._at(Vector3(0, 0, -45))
		for i in 60:
			await get_tree().physics_frame
			if hedef.can < can:
				break
		denetle(hedef.can < can, "balista isabet eder")
		b.global_position = kendi
	denetle(KusatmaAraci.ozet().length() > 10 and KusatmaAraci.ozet().length() < 90, "özet satırı")
	# Oyuncu balistası nişan noktasını, mürettebat sur balistasını vurur
	b.gec(s.oyuncu)
	b.guc = 1.0
	await _bekle(1)
	var sd: Savasci = Savasci.hepsi.filter(func(x): return x.takim == 1 and x.savasiyor() and Dunya.taraf(x.govde.global_position) == 1)[0]
	var hd: Vector3 = sd.govde.global_position + Vector3.UP * 1.0
	var by := (hd - s.oyuncu.kamera.global_position).normalized()
	var hv := b.atis_hizi(by)
	var bp := b.cikis()
	while bp.z > hd.z:
		hv.y -= KusatmaAraci.YERCEKIMI * 0.002
		bp += hv * 0.002
	denetle(bp.distance_to(hd) < 1.2, "balista nişan noktasına gider (%s)" % bp)
	b.birak()
	var sur := _arac("sur")
	sur.kirik = false
	sur.can = 1e5
	for i in 12:
		var hh := sur.global_position + Vector3.UP
		b.rotation.y = atan2(-(hh - b.global_position).x, -(hh - b.global_position).z)
		b._at(b._hiz_bul(hh))
		await _bekle(90)
	denetle(sur.can < 1e5 - 300.0, "balista sur balistasına ulaşır (%.0f)" % (1e5 - sur.can))
	# Gedik
	var a := _arac("agir")
	for i in 8:
		if a.bitti:
			break
		Dunya.batarya.kalan = 1
		Dunya.batarya.zaman = 4.99
		a.kirik = false
		a.ekip = 2
		a._ekip_sayac = 1.0
		await _bekle(20)
	denetle(a.bitti and Dunya.gedik, "ağır mancınık gedik açar")
	KusatmaAraci.ekip_dagit()
	denetle(not Savasci.hepsi.any(func(x): return x.canli() and x.govde is Asker and x.govde.has_meta("arac") and x.govde.get_meta("arac") == a), "işi biten ekip döner")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	sahne.free()
	denetle(KusatmaAraci.hepsi.is_empty() and KusatmaAraci.gulleler.is_empty(), "sahneden sonra iz kalmaz")
	Dunya.araclar = {}
	Dunya.kusatma = ""
	K.bekleyen_savas = {}
	await get_tree().process_frame
