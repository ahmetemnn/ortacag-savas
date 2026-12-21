extends Node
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

func _ready() -> void:
	var a := Asker.olustur("paladin", 1, Color.RED, "Piyade", 0.5)
	add_child(a)
	a.set_physics_process(false)
	var s := a.savasci
	var dost := asker(1, Vector3(3, 0, 0))
	var rakip := asker(0, Vector3.FORWARD * 3)
	for tur in Ayarlar.Zorluk.KIMLIKLER:
		var p := Ayarlar.Zorluk.profil(tur)
		s.zorluk_uygula(p)
		s.moral = 80.0
		s.moral_degis(-10.0)
		denetle(is_equal_approx(s.moral, 80.0 - 10.0 * p.moral), tur + " moral")
		denetle(is_equal_approx(s.zeka_beceri(0.5, s.zeka_blok), 0.5 * p.blok), tur + " blok")
		denetle(s.zeka_tepki == p.tepki and s.zeka_tehdit == p.tehdit and s.zeka_saldirganlik == p.saldirganlik, tur + " AI profili")
	for i in 15:
		s.isabet_etti.emit(rakip, 10.0)
	s.isabet_etti.emit(dost, 10.0)
	denetle(s.zeka_tecrube == 10, "Sınırlı savaş tecrübesi")
	denetle(s.zeka_beceri(0.5, s.zeka_isabet) > 0.5 * s.zeka_isabet, "Tecrübe beceriyi artırır")
	var o := Okcu.olustur(1, Color.RED, "Okçu", 0.5)
	add_child(o)
	o.set_physics_process(false)
	var once := o.kacis_mesafesi()
	o.savasci.can = o.savasci.azami_can * 0.2
	denetle(o.kacis_mesafesi() > once, "Yaralı okçu mesafe açar")
	var atli := Atli.olustur("paladin", 1, Color.RED, "Süvari", 0.5, Atli.Tur.HUCUM)
	add_child(atli)
	atli.set_physics_process(false)
	atli.at.can = 1.0
	denetle(atli.yarali_manevra(0.1).dot(Vector3.BACK) > 0.99, "Yaralı atlı yeni hücum hattı açar")
	atli.yarali_manevra(3)
	denetle(atli.yarali_manevra(0.1) == Vector3.ZERO, "Atlı tekrar hücuma döner")
	var savas := Savas.new()
	savas.lider_belirle()
	denetle(s.birlik_lideri, "Piyade lideri seçildi")
	dost.moral = 80.0
	savas._birisi_oldu(s)
	denetle(dost.moral == 66.0, "Lider kaybında moral azalır")
	savas.zorluk_profili = Ayarlar.Zorluk.profil("cok_zor")
	savas.evre_suresi = 3.0
	savas._son_karar["koru"] = 0.0
	denetle(savas.karar_hazir("koru"), "Zor komutan hızlı tepki")
	savas.zorluk_profili = Ayarlar.Zorluk.profil("cok_kolay")
	denetle(not savas.karar_hazir("koru"), "Kolay komutan yavaş tepki")
	savas.free()
	# Farklı katlardaki askerler birbirini yatayda itmemeli.
	o.global_position = Vector3(20,0,0)
	atli.global_position = Vector3(20,0,0)
	var eski := dost.govde.global_position
	dost.govde.global_position = a.global_position + Vector3(0.2, 3.0, 0)
	denetle(a._ayrilma_hesap() == Vector3.ZERO, "Farklı katlar ayrıdır")
	dost.govde.global_position = a.global_position + Vector3(0.2, 0.0, 0)
	denetle(a._ayrilma_hesap().x < 0, "Aynı katta kalabalıktan ayrılma")
	dost.govde.global_position = eski
	print("ZEKA OYUN · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(int(hata > 0))
