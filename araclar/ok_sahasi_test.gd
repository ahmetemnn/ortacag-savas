extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var ana := preload("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	await get_tree().process_frame
	var s := Savas.ornek
	denetle(Ok.ruzgar(s._kok) == Vector3.ZERO, "Hızlı savaşta sakin hava")
	s.ok_ruzgari = Ok.cephe_ruzgari(24, "kiyi")
	s.baslat()
	s.mevzi_onayla()
	var o := s.oyuncu
	denetle(Ok.ruzgar(o.get_parent()) == s.ok_ruzgari, "Savaş kökü rüzgârı")
	o.yay_kus(true)
	o._yay_evre(Okcu.Evre.NISAN)
	o._nefes(true, 0.2)
	var once := o.ok_sayisi
	o._yay_at()
	var ok: Ok
	for n in s._kok.get_children():
		if n is Ok and n.atan == o.savasci:
			ok = n
	denetle(ok != null and o.ok_sayisi == once - 1, "Oyuncu bir ok attı")
	if ok != null:
		denetle(ok.ivme == Vector3.DOWN * Ok.YERCEKIMI + s.ok_ruzgari, "Oyuncu oku yer çekimini ve rüzgârı alır")
	await get_tree().process_frame
	await get_tree().process_frame
	print("OK SAHASI · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
