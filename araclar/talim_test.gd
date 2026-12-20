extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	AnaSahne.mod = "egitim"
	var once := Kampanya.altin
	var ana := preload("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	await get_tree().create_timer(0.8).timeout
	var s := Savas.ornek
	denetle(s.kurulum.get("ozel", false) and s.kurulum.get("egitim", false) and s.mevzi == null, "Kampanyadan bağımsız")
	s._process(3.1)
	denetle(s.savasiyor() and s.dusman_canli == 1 and s.muttefik_canli == 1, "Düello")
	var o := s.oyuncu
	var sv := o.savasci
	sv.blok_baslat(Savasci.Yon.TEPE)
	denetle(s.ders == 0, "Sıra atlanamaz")
	sv.blok_birak()
	o.global_position.x += 3
	s._process(0.05)
	denetle(s.ders == 1, "Hareket")
	sv.blok_baslat(Savasci.Yon.TEPE)
	denetle(s.ders == 2, "Blok")
	sv.blok_birak()
	var rakip: Asker = s.dusman_birlikleri[0].uyeler[0]
	denetle(not rakip.is_physics_processing(), "Eğitmen bekliyor")
	rakip.global_position = o.global_position - o.global_basis.z * 1.2
	var can := rakip.savasci.can
	sv.saldiri_baslat(Savasci.Yon.TEPE)
	sv.saldiri_birak()
	sv._process(1.0)
	denetle(s.ders == 3 and rakip.is_physics_processing() and s.dusman_birlikleri[0].emir == Birlik.Emir.SALDIR, "Düello başlar")
	sv._process(1.0)
	denetle(rakip.savasci.can < can, "Darbe hasarı")
	denetle(s.ders == 4 and "tamam" in s.ders_metni(), "İsabet")
	s._bitir(true)
	s.baslat()
	denetle(s.ders == 0 and Kampanya.altin == once and Kampanya.bekleyen_savas.is_empty(), "Yeniden başlat")
	print("TALİM · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
