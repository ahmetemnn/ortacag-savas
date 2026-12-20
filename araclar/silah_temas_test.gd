extends Node
## Yaya hareketi ve gerçek isabet çözümü.
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func asker(takim: int, yer: Vector3) -> Savasci:
	var g := CharacterBody3D.new()
	g.position = yer
	add_child(g)
	var s := Savasci.new()
	s.takim = takim
	g.add_child(s)
	return s

func vur(a: Savasci, b: Savasci, uzaklik: float, hiz: Vector3) -> float:
	b.dirilt(100)
	b.govde.position.z = -uzaklik
	(a.govde as CharacterBody3D).velocity = hiz
	a._isabet_coz()
	return 100.0 - b.can

func _ready() -> void:
	var a := asker(0, Vector3.ZERO)
	var b := asker(1, Vector3.FORWARD)
	b.govde.rotation.y = PI
	Asker.sinif_uygula(a, "mizrak")
	a.yon = Savasci.Yon.DURT
	denetle(is_equal_approx(vur(a, b, 2, Vector3.ZERO), 27), "Menzilde dürtüş")
	denetle(vur(a, b, 0.9, Vector3.ZERO) < 24, "Dipte mızrak")
	denetle(is_equal_approx(vur(a, b, 2, Vector3.FORWARD * 1.6), 31.05), "Yaklaşma")
	denetle(is_equal_approx(vur(a, b, 2, Vector3.BACK * 1.6), 24.3), "Geri adım")
	denetle(is_equal_approx(vur(a, b, 2, Vector3(2, 4, 0)), 27), "Yanal ve dikey hız")
	a.binek = AtModeli.new()
	denetle(is_equal_approx(vur(a, b, 1, Vector3.BACK), 27), "Binek")
	a.binek.free()
	a.binek = null
	b.dirilt(100)
	b.blok_baslat(Savasci.dogru_blok(a.yon))
	a._isabet_coz()
	denetle(b.can == 100, "Doğru blok")
	a.dirilt(100)
	a.tekmeliyor = true
	denetle(is_equal_approx(vur(a, b, 1, Vector3.BACK), 6), "Tekme")
	var o := Oyuncu.new()
	add_child(o)
	o.set_physics_process(false)
	o.savasci = Savasci.new()
	o.add_child(o.savasci)
	Asker.sinif_uygula(o.savasci, "iki_elli")
	var g := Dokunmatik.new()
	g.hareket = Vector2.UP
	for evre in [Savasci.Durum.KALDIR, Savasci.Durum.VURUS, Savasci.Durum.TOPARLAN, Savasci.Durum.BLOK]:
		o.savasci.durum = evre
		o._yuru(g, true, 0.016)
		var oran := 1.0 if evre == Savasci.Durum.BLOK else 0.75
		denetle(is_equal_approx(-o.velocity.z, o.yurume_hizi * 0.5 * oran), "Oyuncu hareketi %s" % evre)
	g.free()
	print("SİLAH TEMAS · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
