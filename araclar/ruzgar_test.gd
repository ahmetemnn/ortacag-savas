extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var v := Ok.cephe_ruzgari(0, "ova")
	denetle(v == Ok.cephe_ruzgari(5.99, "ova") and v != Ok.cephe_ruzgari(6, "ova"), "Hava dilimi")
	denetle(Ok.cephe_ruzgari(NAN, "ova") == Vector3.ZERO and Ok.cephe_ruzgari(1, "?") == Vector3.ZERO, "Geçersiz hava")
	for biyom in Ok.Hava.BIYOMLAR:
		for saat in range(0, 240, 6):
			var ivme := Ok.cephe_ruzgari(saat, biyom)
			denetle(ivme.is_finite() and ivme.y == 0 and ivme.length() <= 3.001, "Rüzgâr sınırı")
	var kok := Node3D.new()
	add_child(kok)
	var atan := Savasci.new()
	kok.add_child(atan)
	var ilk: Ok
	for hz in [30, 60, 120]:
		kok.set_meta(&"ok_ruzgari", Vector3.RIGHT * 2)
		var ok := Ok.at(kok, Vector3.UP * 10, Vector3.FORWARD * 50, atan, 42)
		ok.set_physics_process(false)
		for i in hz:
			ok._physics_process(1.0 / hz)
		denetle(ok.global_position.distance_to(Vector3(1, 5.1, -50)) < 0.001, "Bir saniyelik uçuş %s" % hz)
		denetle(ok.hiz.distance_to(Vector3(2, -9.8, -50)) < 0.001, "Çıkış hızı %s" % hz)
		ilk = ok
		ok._birak()
		await get_tree().process_frame
		await get_tree().process_frame
	kok.remove_meta(&"ok_ruzgari")
	var sakin := Ok.at(kok, Vector3.UP * 10, Vector3.FORWARD * 50, atan, 42)
	denetle(sakin == ilk and sakin.ivme == Vector3.DOWN * Ok.YERCEKIMI, "Havuzda önceki rüzgâr kalmaz")
	var o := Oyuncu.new()
	kok.add_child(o)
	o.set_physics_process(false)
	var g := Node3D.new()
	g.position = Vector3.FORWARD * 50
	kok.add_child(g)
	var hedef := Savasci.new()
	g.add_child(hedef)
	kok.set_meta(&"ok_ruzgari", Vector3.RIGHT * 2)
	var nokta := o._ok_nisan_noktasi(hedef, Vector3.UP * 1.25)
	denetle(nokta.distance_to(Vector3(-1, 6.15, -50)) < 0.001, "Nişan yardımı ters yönde telafi eder")
	print("RÜZGÂR · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
