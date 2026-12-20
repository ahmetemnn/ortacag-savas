extends Node
var hata := 0
var kritik_sayisi := 0
var sayi := 0
var savusturma := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func kur(takim: int) -> Savasci:
	var govde := Node3D.new()
	add_child(govde)
	govde.position.z = -1.3 * takim
	govde.rotation.y = PI * takim
	var s := Savasci.new()
	s.takim = takim
	govde.add_child(s)
	return s

func _ready() -> void:
	var a := kur(0)
	var b := kur(1)
	a.savusturuldu.connect(func(): savusturma += 1)
	a.saldiri_baslat(-1)
	denetle(a.hareket_edebilir() and a.dayaniklilik == 100, "Geçersiz yön")
	for yon in 4:
		a.dirilt(100)
		b.dirilt(100)
		a.saldiri_baslat(yon)
		denetle(a.dayaniklilik == [86, 89, 89, 91][yon], "Yön bedeli")
		b.blok_baslat(Savasci.dogru_blok(yon))
		b.durum_suresi = Savasci.KUSURSUZ_PENCERE
		a._isabet_coz()
		denetle(b.can == 100 and is_equal_approx(b.dayaniklilik, 97.55), "Savuşturma bedeli")
		denetle(a.durum == Savasci.Durum.SERSEM and savusturma == yon + 1, "Sendeleme")
		b.saldiri_baslat(Savasci.Yon.DURT)
		denetle(is_equal_approx(b.dayaniklilik, 93.05) and b.karsi_firsat == 0, "Karşılık indirimi")
	a.dirilt(100)
	b.dirilt(100)
	a.saldiri_baslat(Savasci.Yon.SOL)
	b.blok_baslat(Savasci.Yon.SAG)
	b.durum_suresi = 0.29
	a._isabet_coz()
	denetle(b.dayaniklilik == 93 and b.karsi_firsat == 0 and savusturma == 4, "Geç blok")
	b.dayaniklilik = 3
	b.durum_suresi = 0.1
	b.karsi_firsat = 0.5
	a._isabet_coz()
	denetle(b.dayaniklilik == 0 and b.karsi_firsat == 0 and b.durum == Savasci.Durum.SERSEM, "Savunma çöküşü")
	b.dirilt(100)
	b.blok_baslat(Savasci.Yon.SOL)
	a._isabet_coz()
	denetle(b.can < 100 and savusturma == 4, "Yanlış yön")
	var asker := Asker.new()
	asker.savasci = b
	asker.blok_becerisi = 1.0
	asker._saldiri_bekleme = 1.0
	asker._tehdit = a
	a.sersemle(0.8)
	b.dirilt(100)
	b.blok_baslat(Savasci.Yon.SOL)
	b.karsi_firsat = 1.0
	asker._saldiri(0.0, 1.3)
	denetle(b.durum == Savasci.Durum.KALDIR and b._karsi_atak, "Becerili asker gecikmeden karşılık verir")
	asker.free()
	a.dirilt(100)
	b.dirilt(100)
	b.govde.rotation.y = 0.0
	b.sersemle(0.5)
	a.karsi_firsat = 1.0
	a.saldiri_baslat(Savasci.Yon.SOL)
	a.guc = 1.0
	a.kritik_vurdu.connect(func(_hedef, _miktar): kritik_sayisi += 1)
	a._isabet_coz()
	denetle(kritik_sayisi == 1, "Üç avantajla kritik isabet")
	denetle(is_equal_approx(b.can, 100.0 - a.hasar * 1.25 * 1.15 * 1.15 * 1.3), "Kritik çarpan bir kez uygulanır")
	b.dirilt(100)
	b.sersemle(0.5)
	a.dayaniklilik = 14.0
	a._isabet_coz()
	denetle(kritik_sayisi == 1, "Yorgunken kritik yok")
	b.dirilt(100)
	b.govde.rotation.y = PI
	b.blok_baslat(Savasci.Yon.SAG)
	a.dayaniklilik = 90.0
	a._isabet_coz()
	denetle(kritik_sayisi == 1 and b.can == 100, "Savunmayı aşmayan darbe kritik değil")
	_bolgeler(a, b)
	_gard(a, b)
	print("DÜELLO · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _bolgeler(a: Savasci, b: Savasci) -> void:
	# Yön, hedefin kotu, hedefin dönüşü ve beklenen net hasar oranı.
	for ornek in [
		[Savasci.Yon.TEPE, 0.0, PI, 1.15],
		[Savasci.Yon.TEPE, 0.6, PI, 1.0],
		[Savasci.Yon.DURT, 0.0, PI, 0.9],
		[Savasci.Yon.DURT, -0.9, PI, 0.9 * 1.15],
		[Savasci.Yon.DURT, 0.9, PI, 0.9 * 0.8],
		[Savasci.Yon.SOL, 0.0, PI, 0.9],
		[Savasci.Yon.SAG, 0.0, PI, 0.9],
		[Savasci.Yon.SOL, 0.0, 0.0, 1.15],
	]:
		a.dirilt(100)
		b.dirilt(100)
		b.govde.position.y = ornek[1]
		b.govde.rotation.y = ornek[2]
		a.saldiri_baslat(ornek[0])
		a.guc = 1.0
		a._isabet_coz()
		denetle(is_equal_approx(100.0 - b.can, a.hasar * ornek[3]), "Bölgesel hasar %s" % [ornek])

func _gard(a: Savasci, b: Savasci) -> void:
	b.govde.position.y = 0.0
	b.govde.rotation.y = PI
	for guc in [6.99, 7.0, 14.99, 15.0]:
		a.dirilt(100)
		b.dirilt(100)
		a.saldiri_baslat(Savasci.Yon.DURT)
		a.guc = 1.0
		b.blok_baslat(Savasci.Yon.DURT)
		b.dayaniklilik = guc
		a._isabet_coz()
		denetle((b.durum == Savasci.Durum.SERSEM) == (guc < 7.0), "Gard sınırı %s" % guc)
		denetle((b.karsi_firsat > 0.0) == (guc >= 15.0), "Savuşturma sınırı %s" % guc)
	denetle(is_equal_approx(b.karsi_firsat, 1.1), "Karşılık süresi")
	b._process(1.11)
	b.saldiri_baslat(Savasci.Yon.SAG)
	denetle(not b._karsi_atak, "Süresi geçen karşılık indirim sağlamaz")
	b.dirilt(100)
	b.karsi_firsat = 1.1
	b.darbe_al(a, 8.0, 0.3)
	b._process(0.31)
	b.saldiri_baslat(Savasci.Yon.SAG)
	denetle(not b._karsi_atak, "Darbe yiyen önceki karşılık hakkını kaybeder")
