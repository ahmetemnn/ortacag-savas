extends Node3D
## 1.4.3: sahte hamle, karşı vuruş, süvari kargısı, kalkan kırılması, vuruş duraksaması, toplu sesler, klavye.
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _asker(takim: int, beceri: float, yer: Vector3, yon: float, sinif := "kilic") -> Asker:
	var a := Asker.olustur("paladin", takim, Color.RED, "a%d%s" % [takim, yer], beceri, sinif)
	add_child(a)
	a.set_physics_process(false)
	a.savasci.set_process(false)
	a.global_position = yer
	a.rotation.y = yon
	return a

func _ready() -> void:
	seed(143)
	_sahte()
	_kalkan()
	await _kargi()
	await _oyuncu()
	_sesler()
	print("DÖVÜŞ143 · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sahte() -> void:
	var a := _asker(0, 0.5, Vector3.ZERO, 0.0)
	var s := a.savasci
	denetle(not s.sahte_hamle(), "vuruş kaldırılmadan sahte olmaz")
	s.saldiri_baslat(Savasci.Yon.SOL)
	denetle(not s.sahte_hamle(), "rakip görmeden bozulmaz")
	s._process(0.2)
	var once := s.dayaniklilik
	denetle(s.sahte_hamle() and s.durum == Savasci.Durum.BOSTA, "kaldırılan vuruş bozulur")
	denetle(s.dayaniklilik < once, "dayanıklılık harcar")
	s.saldiri_baslat(Savasci.Yon.SOL)
	s._process(0.2)
	s.saldiri_birak()
	denetle(not s.sahte_hamle(), "bırakılan vuruş bozulmaz")
	s._gec(Savasci.Durum.BOSTA)
	# Acemi çoğunlukla aldanır, usta çoğunlukla aldanmaz
	var sonuc := []
	for beceri in [0.05, 0.95]:
		var d := _asker(1, beceri, Vector3(0, 0, -1.5), PI)
		d._hedef = s
		var kandi := 0
		for i in 200:
			s.dayaniklilik = 100.0
			s._gec(Savasci.Durum.BOSTA)
			d.savasci._gec(Savasci.Durum.BOSTA)
			d.savasci.aldandi = 0.0
			s.saldiri_baslat(Savasci.Yon.SOL)
			s._process(0.2)
			s.sahte_hamle()
			if d.savasci.aldandi > 0.0:
				kandi += 1
				if i < 5:
					denetle(d.savasci.durum == Savasci.Durum.BLOK and d.savasci.yon == Savasci.dogru_blok(Savasci.Yon.SOL), "aldanan eski yöne gard alır")
		sonuc.append(kandi)
		# Aldanan asker başka yönden gelen vuruşu karşılayamaz, süre dolunca toparlanır
		d.savasci._gec(Savasci.Durum.BLOK)
		d.savasci.aldandi = 0.5
		d.savasci.yon = Savasci.Yon.TEPE
		d._savunma(0.1)
		d._saldiri(0.1, 1.5)
		denetle(d.savasci.durum == Savasci.Durum.BLOK and d.savasci.yon == Savasci.Yon.TEPE, "aldanırken gard yerinde")
		d.savasci._process(0.6)
		denetle(d.savasci.aldandi == 0.0, "aldanma geçicidir")
		# Arkası dönük olan aldanmaz
		d.rotation.y = 0.0
		d.savasci._gec(Savasci.Durum.BOSTA)
		s._gec(Savasci.Durum.BOSTA)
		s.saldiri_baslat(Savasci.Yon.SOL)
		s._process(0.2)
		s.sahte_hamle()
		denetle(d.savasci.aldandi == 0.0, "arkası dönük görmez")
		d.free()
	s.dayaniklilik = 0.0
	s._gec(Savasci.Durum.BOSTA)
	s.saldiri_baslat(Savasci.Yon.SOL)
	s._process(0.2)
	denetle(not s.sahte_hamle(), "yorgunken sahte hamle yok")
	denetle(sonuc[0] > 140 and sonuc[1] < 60, "acemi %d, usta %d / 200 aldandı" % sonuc)
	a.free()

func _kalkan() -> void:
	var a := _asker(0, 0.5, Vector3.ZERO, 0.0, "balta")
	var d := _asker(1, 0.5, Vector3(0, 0, -1.4), PI)
	d.savasci.kalkan = true
	d.savasci.kalkan_can = 1.0
	d.savasci.kalkan_azami = 70.0
	var kirdi := [0]
	a.savasci.kalkan_kirdi.connect(func(_h): kirdi[0] += 1)
	d.savasci._gec(Savasci.Durum.BLOK)
	d.savasci.yon = Savasci.dogru_blok(Savasci.Yon.TEPE)
	d.savasci.durum_suresi = 2.0
	a.savasci.yon = Savasci.Yon.TEPE
	a.savasci.guc = 1.0
	a.savasci._isabet_coz()
	denetle(kirdi[0] == 1 and not d.savasci.kalkan, "kalkanı kıran bilir")
	denetle(a.savasci.agir_silah() and not d.savasci.agir_silah(), "balta tok, kılıç ince duyulur")
	a.free()
	d.free()

func _kargi() -> void:
	var D := Savasci.SilahDengesi
	denetle(D.kargi_hasari(5.0, false) == 0.0 and D.kargi_hasari(NAN, true) == 0.0, "yavaş at mızrak saplamaz")
	denetle(D.kargi_hasari(9.0, true) == 85.0 and D.kargi_hasari(9.0, false) < 60.0, "yapay zekâ kargısı daha hafif")
	var kac := 0
	for i in 60:
		var t := Atli.olustur("paladin", 0, Color.RED, "Süvari %d" % i, 0.5, Atli.Tur.HUCUM)
		kac += int(t.kargili)
		denetle(t.gorsel.sinif == ("mizrak" if t.kargili else "kilic"), "elindeki silah görevine uyar") if i < 6 else null
		t.free()
	denetle(kac > 14 and kac < 40, "süvarilerin bir bölümü kargılı (%d/60)" % kac)
	for durum in ["bos", "kalkan", "mizrak"]:
		var t: Atli = Atli.olustur("paladin", 0, Color.RED, "k", 0.5, Atli.Tur.HUCUM)
		add_child(t)
		t.kargi_ver()
		t.set_physics_process(false)
		t.savasci.set_process(false)
		t.global_position = Vector3.ZERO
		var d := _asker(1, 0.5, Vector3(0, 0, -8.0), PI, "mizrak" if durum == "mizrak" else "kilic")
		await get_tree().physics_frame
		d.savasci.kalkan = durum == "kalkan"
		if durum == "kalkan":
			d.savasci._gec(Savasci.Durum.BLOK)
		t._hedef = d.savasci
		t.hiz = 9.0
		t._kargi(0.03)
		denetle(t.savasci.durum == Savasci.Durum.KALDIR and t._kargi_sure > 0.0, durum + ": mızrak iner")
		denetle(d.savasci.can == d.savasci.azami_can, durum + ": uzaktan değmez")
		t.global_position = Vector3(0, 0, -5.0)
		var can := d.savasci.can
		var at_can := t.at.can
		t._kargi(0.03)
		var yara := can - d.savasci.can
		match durum:
			"bos": denetle(yara > 40.0 and t.hiz < 9.0 and t.hiz > 6.0, "mızrak saplanır (%.0f)" % yara)
			"kalkan": denetle(yara > 5.0 and yara < 20.0 and d.savasci.kalkan_can < d.savasci.kalkan_azami, "kalkan darbeyi keser (%.0f)" % yara)
			"mizrak": denetle(yara == 0.0 and t.hiz == 1.0 and t.at.can < at_can, "mızraklı piyade atı durdurur")
		denetle(t._kargi_sure == 0.0, durum + ": tek darbe")
		t.free()
		d.free()
	var y := Atli.olustur("paladin", 0, Color.RED, "y", 0.5, Atli.Tur.HUCUM)
	add_child(y)
	y.set_physics_process(false)
	y.kargili = true
	y._kargi_sure = 1.0
	y.savasci.saldiri_baslat(Savasci.Yon.DURT)
	y.hiz = 3.0
	y._kargi(0.03)
	denetle(y._kargi_sure == 0.0 and y.savasci.durum == Savasci.Durum.BOSTA, "yavaşlayınca mızrak kalkar")
	y.free()

func _tus(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	Dokunmatik.ornek._fare_klavye(e)

func _oyuncu() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var ana: Node = load("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	await get_tree().create_timer(0.6).timeout
	var s := Savas.ornek
	if s.mevzi != null:
		s.mevzi_onayla()
	s._process(3.1)
	var o := s.oyuncu
	var g := Dokunmatik.ornek
	var sv := o.savasci
	o.set_physics_process(false)
	sv.set_process(false)
	# SALDIR basılıyken BLOK: sahte hamle ve gard
	sv.saldiri_baslat(Savasci.Yon.SAG)
	sv._process(0.3)
	g.saldiri_tutuluyor = true
	g.blok_tutuluyor = false
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.KALDIR, "yalnız tutunca vuruş hazır bekler")
	g.blok_tutuluyor = true
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.BLOK, "BLOK vuruşu bozar ve gard aldırır")
	g.saldiri_tutuluyor = false
	g.saldiri_birakildi = true
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.BLOK, "parmak kalkınca gard sürer")
	g.kare_sonu()
	# BLOK erken basılırsa istek bekler
	sv._gec(Savasci.Durum.BOSTA)
	sv.dayaniklilik = 100.0
	g.saldiri_tutuluyor = true
	g.blok_tutuluyor = false
	o._dovus(g, 0.03)
	sv.saldiri_baslat(Savasci.Yon.SAG)
	g.blok_tutuluyor = true
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.KALDIR, "vuruş henüz görünmedi")
	sv._process(0.2)
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.BLOK, "erken BLOK kaybolmaz")
	g.sifirla()
	o._dovus(g, 0.03)
	g.kare_sonu()
	g.blok_tutuluyor = true
	o._dovus(g, 0.03)
	# Blok önceden kilitliyse saldırı kendiliğinden bozulmaz
	sv._gec(Savasci.Durum.BOSTA)
	sv.saldiri_baslat(Savasci.Yon.SAG)
	sv._process(0.3)
	g.saldiri_tutuluyor = true
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.KALDIR, "önceden basılı blok sahte sayılmaz")
	g.blok_basildi = true
	o._dovus(g, 0.03)
	denetle(sv.durum == Savasci.Durum.BLOK, "kilitli blokta yeni dokunuş sahte hamledir")
	g.sifirla()
	sv._gec(Savasci.Durum.BOSTA)
	# Duraksama yalnız ağır vuruşta
	Ayarlar._vurus_etkin = false
	var d: Savasci = s.dusman_birlikleri[0].uyeler[0].savasci
	sv.guc = 0.6
	sv.isabet_etti.emit(d, 5.0)
	denetle(not Ayarlar._vurus_etkin, "hafif vuruş oyunu tutmaz")
	sv.guc = 1.0
	sv.isabet_etti.emit(d, 5.0)
	denetle(Ayarlar._vurus_etkin, "tam güçte vuruş bir an tutar")
	await get_tree().create_timer(0.2, true, false, true).timeout
	denetle(Engine.time_scale == 1.0, "hız geri gelir")
	# Klavye
	_tus(KEY_F3)
	denetle(g.emir_secimi == 2, "F3 saldır emri")
	g.emir_secimi = -1
	_tus(KEY_2)
	denetle(g.emir_secimi == -1 and g.silah_istegi == 1, "2 yay seçer, emir vermez")
	g.komut_acik = true
	_tus(KEY_2)
	denetle(g.emir_secimi == 1, "komut penceresinde 2 emirdir")
	g.komut_acik = false
	g.kare_sonu()
	_tus(KEY_3)
	denetle(g.binek_degisti, "3 ata bindirir")
	_tus(KEY_H)
	denetle(g.kisayol_acik, "H listeyi açar")
	_tus(KEY_ESCAPE)
	denetle(not g.kisayol_acik and not g.ayar_istendi, "Esc önce listeyi kapatır")
	g._dokunma_var = true
	var w := InputEventKey.new()
	w.keycode = KEY_W
	w.pressed = true
	g._input(w)
	denetle(not g.dokunmatik_mi(), "klavyeye geçince parmak düğmeleri kalkar")
	ana.free()

func _sesler() -> void:
	Ses._ok_an.clear()
	Ses._yaylim_son = -10000
	var kac := 0
	for i in 12:
		kac += int(Ses.ok_atildi(Vector3.ZERO))
	denetle(kac == 1, "yaylımda tek ok yağmuru sesi (%d)" % kac)
	for ad in ["kalkan_kir", "kalkan_vur", "dur", "cekil", "ok_yagmur"]:
		denetle(Ses._sec(ad) != null and Ses._sec(ad).get_length() < 2.0, ad + " kısa ses")
