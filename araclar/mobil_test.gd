extends Node

var hata := 0
var sayi := 0
var g := Dokunmatik.new()

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func dokun(i: int, p: Vector2, bas: bool, iptal := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = bas
	e.canceled = iptal
	g._input(e)

func _ready() -> void:
	add_child(g)
	var p := get_viewport().get_visible_rect().size * Vector2(0.2, 0.65)
	dokun(0, p, true)
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = p + Vector2.RIGHT * g.joy_yaricap() * 2
	g._input(e)
	denetle(g.joy_aktif and g.hareket.is_equal_approx(Vector2.RIGHT), "Yürüme")
	e.position = p + Vector2.RIGHT * g.joy_yaricap() * 0.56
	g._input(e)
	denetle(is_equal_approx(g.hareket.x, 0.5), "Ölü bölgeden sonra doğrusal artış")
	var sal := g.saldiri_alani().get_center()
	dokun(1, sal, true)
	denetle(g.saldiri_basildi and g.saldiri_tutuluyor, "İkinci parmak")
	dokun(1, sal, false, true)
	denetle(g.saldiri_iptal and not g.saldiri_birakildi and not g.saldiri_basildi, "İptal vuruş üretmedi")
	denetle(g.joy_aktif and g.hareket.x > 0, "Diğer parmak korundu")
	g.kare_sonu()
	dokun(1, sal, true)
	dokun(1, sal, false)
	denetle(g.saldiri_birakildi and not g.saldiri_iptal, "Normal bırakma")
	g.bakis = Vector2.ONE
	g.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	denetle(not g.joy_aktif and g.hareket == Vector2.ZERO and g.bakis == Vector2.ZERO and not g.saldiri_birakildi, "Odak kaybı")
	for olay in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		g.emir_secimi = 2
		g.grup_secimi = 1
		g.taktik = 0
		g.duzen_istendi = true
		g.devral_istendi = true
		g.nara_istendi = true
		g.ayar_istendi = true
		g.komut_acik = true
		g.notification(olay)
		denetle(g.emir_secimi == -1 and g.grup_secimi == -1 and g.taktik == -1, "Arka planda bekleyen emirler silindi")
		denetle(not g.duzen_istendi and not g.devral_istendi and not g.nara_istendi, "Eski savaş eylemi kalmadı")
		denetle(not g.ayar_istendi and not g.komut_acik and g.saldiri_iptal, "Panel ve parmak iptali")
	g.komut_acik = true
	dokun(3, g.emir_sayfa_alani().get_center(), true)
	denetle(g.emir_sayfasi == 1 and g.komut_acik, "İkinci emir sayfası")
	dokun(3, g.emir_sayfa_alani().get_center(), false)
	dokun(4, g.emir_alani(0).get_center(), true)
	denetle(g.emir_secimi == 4 and not g.komut_acik, "Çekil emri dokunarak")
	dokun(4, g.emir_alani(0).get_center(), false)
	g.emir_secimi = -1
	g.emir_sayfasi = 0
	denetle(g.emir_sayfa_sayisi() == 5, "Beş emir sayfası")
	for sayfa in range(1, 5):
		g.komut_acik = true
		dokun(3, g.emir_sayfa_alani().get_center(), true)
		dokun(3, g.emir_sayfa_alani().get_center(), false)
		denetle(g.emir_sayfasi == sayfa, "Sayfaya dokunarak geç")
	dokun(4, g.emir_alani(3).get_center(), true)
	denetle(g.emir_secimi == 19 and not g.komut_acik, "Son emir dokunarak")
	dokun(4, g.emir_alani(3).get_center(), false)
	g.emir_secimi = -1
	g.emir_sayfasi = 0
	var o := Oyuncu.new()
	o.savasci = Savasci.new()
	o.add_child(o.savasci)
	o.savasci.saldiri_baslat(Savasci.Yon.SOL)
	o._bekleyen = true
	o.evre = Okcu.Evre.NISAN
	o._girdi_iptal()
	denetle(not o._bekleyen and o.evre == Okcu.Evre.HAZIR and o.savasci.durum == Savasci.Durum.BOSTA, "Kılıç ve yay iptali")
	o.savasci.tekme()
	o._girdi_iptal()
	denetle(o.savasci.durum == Savasci.Durum.KALDIR, "Tekme korunur")
	o.free()
	var birlik := Asker.new()
	birlik.savasci = Savasci.new()
	birlik.add_child(birlik.savasci)
	add_child(birlik)
	var yan := Node3D.new()
	yan.add_child(Savasci.new())
	add_child(yan)
	yan.position = Vector3(0.6, 3, 0)
	denetle(birlik._ayrilma_hesap() == Vector3.ZERO, "Farklı kat yatay itme yok")
	yan.position.y = 0
	denetle(birlik._ayrilma_hesap().is_equal_approx(Vector3(-0.75, 0, 0)), "Yakın asker yatay itme")
	yan.position = Vector3(0, 0, 1.2)
	denetle(birlik._ayrilma_hesap() == Vector3.ZERO, "Uzak asker elenir")
	var ok := Ok.new()
	ok.atan = birlik.savasci
	add_child(ok)
	denetle(not ok._carpisma(Vector3.UP, Vector3(0, 1, 2)), "Dost hedef atlanır")
	birlik.free()
	denetle(ok._carpisma(Vector3.UP, Vector3(0, 1, 2)) and ok.is_queued_for_deletion(), "Sahipsiz ok güvenle silinir")
	yan.free()
	for uret in [Silahlar.ok, Silahlar.yay, Silahlar.kilic, Silahlar.mizrak, Silahlar.balta, Silahlar.kalkan.bind(Color.RED)]:
		var a: Node3D = uret.call()
		var b: Node3D = uret.call()
		denetle(a != b and a.name == b.name and a.get_child(0).mesh == b.get_child(0).mesh, str(a.name))
		a.free()
		b.free()
	print("MOBİL · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
