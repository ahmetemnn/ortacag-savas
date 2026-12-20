extends Node
## godot --headless --fixed-fps 60 res://araclar/garnizon_test.tscn
## Kuşatmada iç garnizon: kapı kapalıyken dışarı çıkmaz, kapı kırılınca geçidi kalkan
## duvarıyla tutar, içeri sızanlara karşı hücum eder, sonra mevzisine döner.
## Sur muhafızları ve okçular yerinde kalır; açık arazi ve turnuva etkilenmez.
## Gerçek ana sahne (surlu dünya, fizik) kullanılır. Kayıt dosyalarına dokunmaz.
var sayac := 0
var hata := 0
var sahne: Node

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	Kampanya.aktif = false
	seed(1212)
	await _kusatma_denetimleri()
	var s := _ac("kusatma")
	var g := _garnizon(s)
	var saldiran := _saldiranlar(s)
	_yerlestir(saldiran, Vector3(18, 0.1, -12))
	s._process(15.1)
	_komut(s, 16.0)
	denetle(Dunya.gedik and not Dunya.kapi_kirik, "Mancınık savaşta gedik açtı")
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.GEDIK and g.merkez.x == Dunya.GEDIK, "Gedik savunması")
	_yerlestir(saldiran, Vector3(18, 0.1, -32))
	_komut(s, 17.0)
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.KARSI_HUCUM, "Avluda karşı hücum")
	await _kusatma_savasi()
	await _acik_arazi_ve_turnuva()
	_temizle()
	Kampanya.bekleyen_savas = {}
	Dunya.kusatma = ""
	print("GARNİZON · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kurulum(tur: String) -> Dictionary:
	var k := {"muttefik": {"piyade": 10, "okcu": 3, "suvari": 0, "atli_okcu": 0},
		"dusman": {"piyade": 10, "okcu": 4, "suvari": 0, "atli_okcu": 0},
		"biyom": "ova", "dusman_adi": "Sınama", "d_beceri": 0.5, "m_beceri": 0.5,
		"m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[1]}
	if tur == "kusatma":
		k["kusatma"] = true
		k["sur_turu"] = "kale"
	elif tur == "turnuva":
		k["turnuva"] = true
		k["biyom"] = "ova"
	return k

func _temizle() -> void:
	if sahne != null:
		sahne.free()
		sahne = null

## Ana sahneyi verilen kurulumla açar (ana.gd kampanya savaşı gibi), savaşı başlatır.
func _ac(tur: String) -> Savas:
	_temizle()
	Kampanya.bekleyen_savas = {} if tur == "" else {"yerlesim": "Sınama", "kurulum": _kurulum(tur)}
	sahne = preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	var s := Savas.ornek
	if s.mevzi != null:
		s.mevzi_onayla()
	s._process(3.1)
	denetle(s.savasiyor(), "Savaş başladı (%s)" % tur)
	return s

func _garnizon(s: Savas) -> Birlik:
	for b in s.dusman_birlikleri:
		if b.tur == "piyade" and not b.has_meta("sur"):
			return b
	return null

func _sur(s: Savas) -> Birlik:
	for b in s.dusman_birlikleri:
		if b.has_meta("sur"):
			return b
	return null

func _okcular(s: Savas) -> Birlik:
	for b in s.dusman_birlikleri:
		if b.tur == "okcu":
			return b
	return null

func _saldiranlar(s: Savas) -> Array:
	return Savasci.hepsi.filter(func(x): return x.takim == 0 and x.savasiyor() and x != s.oyuncu.savasci)

func _yerlestir(liste: Array, p: Vector3, yayilim := 2.0) -> void:
	for x in liste:
		x.govde.global_position = p + Vector3(randf_range(-yayilim, yayilim), 0.1, randf_range(-yayilim, yayilim))
		x.govde.velocity = Vector3.ZERO

func _komut(s: Savas, sure: float) -> void:
	s.evre_suresi = sure
	s._dusman_komutani()

func _bekle(kare: int, gozle: Callable = Callable()) -> void:
	for i in kare:
		await get_tree().physics_frame
		if gozle.is_valid() and i % 6 == 0:
			gozle.call()

func _uyeler(b: Birlik) -> Array:
	return b.uyeler.filter(func(u): return is_instance_valid(u) and u.savasci.savasiyor())

func _kapiyi_kir() -> void:
	# Kapıyı elle silmeden koçbaşının hareket ve hasar hesabını kullan.
	denetle(Dunya.koc_guncelle(40.0, 4) and Dunya.kapi_kirik and Dunya.kapi_can == 0, "Koçbaşı geçidi açtı")

## Kararlar: durumlar arası geçiş, sur ve okçu görevleri.
func _kusatma_denetimleri() -> void:
	var s := _ac("kusatma")
	denetle(Dunya.kusatma == "kale" and not Dunya.kapi_kirik, "Surlu dünya, kapı sağlam")
	denetle(s.dusman_plani == 3, "Kuşatma planı")
	var g := _garnizon(s)
	var sur := _sur(s)
	var ok := _okcular(s)
	denetle(g != null and sur != null and ok != null, "Garnizon, sur muhafızı ve okçu birlikleri")
	if g == null or sur == null or ok == null:
		return
	for b in [sur, ok]:
		for u in b.uyeler:
			var p: Vector3 = u.global_position
			denetle(absf(p.x) > 6.75 and absf(p.x) < 20.3, "Muhafız kapı kemeri ve kule dışında")
			denetle(p.distance_to(b.yuva_konumu(u.yuva) + Vector3.UP * (Dunya.SUR_H + 0.3)) < 0.01, "Başlangıç yuvası")
	for x in [-13.0, 13.0, -33.0, 33.0]:
		var yon := Dunya.kusatma_yolu(Vector3(-x, 0, 0), Vector3(x, Dunya.SUR_H, Dunya.SUR_Z))
		denetle(yon.x * x > 0.0, "Hedefin bulunduğu sura çıkan rampayı seç")
	var yerler := {}
	for i in Birlik.SUR_KAPASITE:
		var x := Birlik.sur_x(i)
		denetle(not yerler.has(x) and (absf(x) < 16.0 or absf(x) > 27.6) and absf(x) > 6.75 and absf(x) < 42.0, "Çakışmayan ve gedikten uzak yuva")
		yerler[x] = true
	var sag := Vector3(13, Dunya.SUR_H, Dunya.SUR_Z)
	var sol := Vector3(-13, Dunya.SUR_H, Dunya.SUR_Z)
	denetle(Dunya.sur_gecisi(sag, sol) and Dunya.kusatma_yolu(sag, sol).z > 0.9, "Ayrı kuleye doğru önce in")
	denetle(not Dunya.sur_gecisi(sag, sag + Vector3.RIGHT), "Aynı surda doğrudan dövüş")
	var rampa := Vector3(12.2, 4.8, Dunya.SUR_Z + 2.2)
	var cikis := Dunya.kusatma_yolu(rampa, sag)
	denetle(cikis.x > 0.0 and cikis.z < -0.8, "Rampada mazgal ortasına yönel")
	var sur_merkez := sur.merkez
	var ok_merkez := ok.merkez
	var oyuncu := s.oyuncu.savasci
	s.oyuncu.global_position = Vector3(20, 0.1, 20)
	var hepsi := _saldiranlar(s)
	# Saldıranlar kapının önüne yığılır, kapı sağlam
	_yerlestir(hepsi, Vector3(0, 0, Dunya.SUR_Z + 5.0))
	for t in [1.0, 5.0, 12.0, 30.0]:
		_komut(s, t)
		denetle(s.garnizon_durumu(g) == Savas.Garnizon.YEDEK and g.emir == Birlik.Emir.TUT, "Kapı sağlam, garnizon yedekte (%.0f sn)" % t)
	denetle(is_equal_approx(g.merkez.z, Savas.YEDEK_Z), "Yedek hattı surun ardında")
	await _bekle(240)
	var disari := _uyeler(g).filter(func(u): return Dunya.taraf(u.global_position) != 2)
	denetle(disari.is_empty(), "Kapı kapalıyken garnizondan kimse dışarı çıkmaz (%d)" % disari.size())
	# Tek kişi merdivenden inip içeri sızar: kapı sağlamken karşı hücum
	var sizan: Savasci = hepsi[0]
	_yerlestir([sizan], Vector3(10, 0, Dunya.SUR_Z - 6.0), 0.3)
	_komut(s, 31.0)
	denetle(s.kusatma_tehdidi()[0] == 1, "Sızan sayılır")
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.KARSI_HUCUM and g.emir == Birlik.Emir.SALDIR, "İçeri inen saldırgana karşı hücum")
	denetle(sur.emir == Birlik.Emir.TUT and sur.merkez == sur_merkez, "Sur muhafızları yerinde")
	denetle(ok.merkez == ok_merkez and ok.emir == Birlik.Emir.TUT, "Okçular yerinde")
	# Sızan dışarı atıldı: bekleme süresi dolmadan dönmez, dolunca yedeğe döner
	_yerlestir([sizan], Vector3(0, 0, Dunya.SUR_Z + 6.0), 0.3)
	_komut(s, 31.5)
	var nobetci: Asker = _uyeler(g)[0]
	denetle(nobetci._hedef_sec(INF, nobetci.global_position) == null, "Bekleme süresinde dışarıdaki hedefi kovalama")
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.KARSI_HUCUM, "Karşı hücum hemen bırakılmaz")
	_komut(s, 31.0 + Savas.KARSI_HUCUM_SURESI + 0.1)
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.YEDEK and g.emir == Birlik.Emir.TUT and is_equal_approx(g.merkez.z, Savas.YEDEK_Z), "İçerisi temizlenince yedeğe döner")
	# Kapı kırıldı: geçidi kalkan duvarıyla tut
	_kapiyi_kir()
	_komut(s, 40.0)
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.GECIT and g.emir == Birlik.Emir.TUT, "Kapı kırılınca geçidi tutar")
	denetle(g.duzen == Birlik.Duzen.KALKAN_DUVARI and is_equal_approx(g.merkez.z, Savas.GECIT_Z) and absf(g.merkez.x) < 0.01, "Kalkan duvarı kapının iç ağzında")
	denetle(g.ileri().z > 0.99, "Kalkan duvarı kapıya bakar")
	await _bekle(240)
	var gecitte := _uyeler(g).filter(func(u): return absf(u.global_position.x) < Dunya.KAPI + 0.5 and u.global_position.z < Dunya.SUR_Z - 1.0 and u.global_position.z > Savas.GECIT_Z - 6.0)
	denetle(gecitte.size() >= mini(4, _uyeler(g).size()), "Garnizon geçide yerleşti (%d/%d)" % [gecitte.size(), _uyeler(g).size()])
	var on := _uyeler(g).filter(func(u): return u.global_position.z > Dunya.SUR_Z + 1.0)
	denetle(on.is_empty(), "Geçidi tutarken surun önüne taşmaz (%d)" % on.size())
	# Kapıda baskı varken tek sızan kalkan duvarını bozmaz (geçit çatışmasından sağ kalanlar)
	hepsi = _saldiranlar(s)
	denetle(hepsi.size() >= 3, "Sınama için yeterli saldıran (%d)" % hepsi.size())
	if hepsi.size() < 3:
		return
	sizan = hepsi[0]
	_yerlestir(hepsi, Vector3(0, 0, Dunya.SUR_Z + 3.0))
	_yerlestir([sizan], Vector3(-9, 0, Dunya.SUR_Z - 5.0), 0.3)
	_komut(s, 41.0)
	denetle(s.kusatma_tehdidi()[1] > 0, "Kapı baskısı sayılır")
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.GECIT, "Tek sızan için geçit bırakılmaz")
	# İki sızan: karşı hücum
	_yerlestir([hepsi[1]], Vector3(8, 0, Dunya.SUR_Z - 6.0), 0.3)
	_komut(s, 41.5)
	denetle(s.kusatma_tehdidi()[0] == 2, "İki sızan sayılır %s" % [s.kusatma_tehdidi()])
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.KARSI_HUCUM and g.duzen == Birlik.Duzen.SAF, "İçerideki saldırganlara karşı hücum")
	_komut(s, 45.0)
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.KARSI_HUCUM, "İçeride saldırgan varken hücum sürer")
	_yerlestir([sizan, hepsi[1]], Vector3(0, 0, Dunya.SUR_Z + 6.0), 0.3)
	_komut(s, 45.5)
	denetle(s.garnizon_durumu(g) == Savas.Garnizon.GECIT and g.emir == Birlik.Emir.TUT and g.duzen == Birlik.Duzen.KALKAN_DUVARI, "İçerisi temizlenince geçide döner")
	denetle(sur.emir == Birlik.Emir.TUT and sur.merkez == sur_merkez, "Sur muhafızları görevde")
	denetle(ok.merkez == ok_merkez, "Okçular görevde")
	denetle(sur.uyeler.all(func(u): return not is_instance_valid(u) or not u.savasci.savasiyor() or u.global_position.y > 3.0), "Sur muhafızları sur tepesinde")
	# Maliyet: 0,5 sn'de bir çağrılır, mobil için ucuz olmalı
	var t0 := Time.get_ticks_usec()
	for i in 200:
		_komut(s, 50.0 + i * 0.5)
	var ort := (Time.get_ticks_usec() - t0) / 200.0
	print("GARNİZON · komutan kararı %.1f µs" % ort)
	denetle(ort < 2000.0, "Kuşatma komutanı ucuz")
	denetle(oyuncu != null, "Oyuncu var")

## Serbest akan kuşatma: saldıranlar hücumda, kapı bir süre sonra kırılır.
func _kusatma_savasi() -> void:
	var s := _ac("kusatma")
	var g := _garnizon(s)
	if g == null:
		denetle(false, "Garnizon yok")
		return
	s.oyuncu.savasci.azami_can = 5000.0
	s.oyuncu.savasci.can = 5000.0
	s.emir_ver(Birlik.Emir.SALDIR)
	var ihlal := [0]
	var durumlar := {}
	var gozle := func():
		var d := s.garnizon_durumu(g)
		durumlar[d] = true
		if not Dunya.kapi_kirik:
			for u in _uyeler(g):
				if Dunya.taraf(u.global_position) != 2:
					ihlal[0] += 1
		elif d != Savas.Garnizon.KARSI_HUCUM:
			for u in _uyeler(g):
				if u.global_position.z > Dunya.SUR_Z + 8.0:
					ihlal[0] += 1
		for x in Savasci.hepsi:
			if not x.govde.global_position.is_finite():
				ihlal[0] += 1000
	await _bekle(60 * 12, gozle)
	denetle(ihlal[0] == 0, "Kapı sağlamken garnizon içeride kaldı (ihlal %d)" % ihlal[0])
	denetle(not durumlar.has(Savas.Garnizon.GECIT), "Kapı sağlamken geçit durumu yok")
	_kapiyi_kir()
	await _bekle(60 * 20, gozle)
	print("GARNİZON · durumlar=", durumlar.keys(), " müttefik=", s.muttefik_canli, " düşman=", s.dusman_canli, " bitti=", s.bitti())
	denetle(durumlar.has(Savas.Garnizon.GECIT) or s.bitti() or _uyeler(g).is_empty(), "Kapı kırılınca geçide geçildi")
	denetle(ihlal[0] == 0, "Garnizon karşı hücum dışında surdan uzaklaşmadı (ihlal %d)" % ihlal[0])

## Açık arazi ve turnuvada garnizon mantığı hiç çalışmaz.
func _acik_arazi_ve_turnuva() -> void:
	for tur in ["", "turnuva"]:
		var s := _ac(tur)
		denetle(s.dusman_plani != 3, "Kuşatma planı yok: '%s'" % tur)
		for i in 20:
			_komut(s, 1.0 + i * 0.5)
		await _bekle(30)
		denetle(s.dusman_birlikleri.all(func(b): return not b.has_meta("garnizon")), "Garnizon kararı yok: '%s'" % tur)
		denetle(s.dusman_birlikleri.all(func(b): return not b.has_meta("sur")), "Sur birliği yok: '%s'" % tur)
