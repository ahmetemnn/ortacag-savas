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
	for k in 4:
		o.global_rotation.y += 0.3
		s._process(0.05)
	denetle(s.ders == 2, "Etrafa bakma")
	sv.blok_baslat(Savasci.Yon.TEPE)
	denetle(s.ders == 3, "Blok")
	sv.blok_birak()
	var rakip: Asker = s.dusman_birlikleri[0].uyeler[0]
	denetle(not rakip.is_physics_processing(), "Eğitmen bekliyor")
	denetle(o.at == null and not Dokunmatik.ornek.binek_gorunur, "Eğitimde at yok")
	# Yanındaki eğitmen dersler bitmeden yıkılmaz
	rakip.savasci.can = 1.0
	rakip.savasci.darbe_al(sv, 500.0)
	denetle(rakip.savasci.canli(), "Eğitmen ölmez")
	for yon in [Savasci.Yon.TEPE, Savasci.Yon.TEPE, Savasci.Yon.SOL]:
		o.son_kaydirmali = yon == Savasci.Yon.SOL
		sv.saldiri_baslat(yon)
		sv.saldiri_birak()
		sv._process(1.0)
		for k in 8:
			sv._process(0.3)
		denetle(s.ders == (4 if yon == Savasci.Yon.TEPE else 5), "Vuruş yönü %d" % yon)
	sv.tekme()
	denetle(s.ders == 6 and Talim.kimlik(6) == "sahte" and not rakip.is_physics_processing(), "Tekmeden sonra sahte hamle")
	for k in 8:
		sv._process(0.3)
	sv.saldiri_baslat(Savasci.Yon.SAG)
	sv._process(0.3)
	denetle(sv.sahte_hamle(), "Sahte hamle yapılır")
	denetle(s.ders == 7 and rakip.is_physics_processing() and s.dusman_birlikleri[0].emir == Birlik.Emir.SALDIR, "Sahte hamleden sonra düello başlar")
	for k in 8:
		sv._process(0.3)
	rakip.global_position = o.global_position - o.global_basis.z * 1.2
	var can := rakip.savasci.can
	sv.saldiri_baslat(Savasci.Yon.TEPE)
	sv.saldiri_birak()
	sv._process(1.0)
	sv._process(1.0)
	denetle(rakip.savasci.can < can, "Darbe hasarı")
	denetle(s.ders == 8 and Talim.kimlik(8) == "karsi", "İsabet")
	denetle(rakip.savasci.olmez, "Karşı vuruş dersinde eğitmen ayakta")
	for k in 8:
		sv._process(0.3)
	sv.karsi_firsat = 1.0
	sv.saldiri_baslat(Savasci.Yon.TEPE)
	sv.saldiri_birak()
	sv._process(0.5)
	denetle(not rakip.savasci.olmez, "Dersler bitince eğitmen yenilebilir")
	denetle(s.ders == Talim.SON and "tamam" in s.ders_metni(), "Karşı vuruş")
	for i in Talim.SON:
		denetle(Talim.metin(i, true) != "" and (Talim.dugme(i) in ["joystick", "bakis"] or DugmeDuzeni.ADLAR.has(Talim.dugme(i))), "adım %d düğme gösterir" % i)
	s._bitir(true)
	Ayarlar.blok_kilit = true
	denetle("dokun" in Talim.metin(2, true) and not "basılı" in Talim.metin(2, true), "Kilitli blok metni")
	Ayarlar.blok_kilit = false
	Dokunmatik.ornek.blok_tutuluyor = true
	s.baslat()
	denetle(not Dokunmatik.ornek.blok_tutuluyor, "Blok yeni talime taşınmaz")
	denetle(s.ders == 0 and Kampanya.altin == once and Kampanya.bekleyen_savas.is_empty(), "Yeniden başlat")
	print("TALİM · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
