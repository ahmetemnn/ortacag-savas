extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var at := AtModeli.new()
	denetle(is_equal_approx(at.surus_carpani(0, 0), 1.0), "Dinç at")
	denetle(at.surus_carpani(1, 0) < 1.0, "Çamur")
	denetle(at.surus_carpani(0, 0.5) < 1.0, "Yokuş")
	at.dayaniklilik_isle(9.5, 0, 0, 3)
	var kuru := at.dayaniklilik
	denetle(kuru < 100.0 and kuru > 0.0, "Dörtnalda tüketim")
	at.dayaniklilik = 100
	at.dayaniklilik_isle(9.5, 1, 0.5, 3)
	denetle(at.dayaniklilik < kuru, "Ağır zeminde daha fazla tüketim")
	at.dayaniklilik_isle(10, 1, 1, 1000)
	denetle(at.dayaniklilik == 0 and at.surus_carpani(0, 0) < 0.6, "Yorgunluk alt sınırı")
	at.dayaniklilik_isle(0, 0, 0, 1000)
	denetle(at.dayaniklilik == at.dayaniklilik_azami, "Dinlenme üst sınırı")
	at.can *= 0.1
	denetle(at.surus_carpani(0, 0) < 0.8, "Yaralı at")
	at.olu = true
	at.dayaniklilik = 0
	at.dayaniklilik_isle(0, 0, 0, 100)
	denetle(at.dayaniklilik == 0, "Ölü at dinlenmez")
	var a := Atli.new()
	a.at = at
	at.olu = false
	at.dayaniklilik = 10.0
	denetle(a.dinlenme_hizi(9.5, false) == 1.8, "Yorgun AI atı dinlendirir")
	denetle(a.dinlenme_hizi(9.5, true) == 9.5, "Kaçışa izin")
	at.dayaniklilik = 30.0
	denetle(a.dinlenme_hizi(9.5, false) == 1.8, "Erken yeniden hücum yok")
	at.dayaniklilik = 45.0
	denetle(a.dinlenme_hizi(9.5, false) == 9.5, "Dinlenme tamamlandı")
	a.free()
	at.free()
	denetle(is_equal_approx(Savas.hava_camuru({"tur":"yagmur","yogunluk":0.8}, "ova"), 0.8), "Yağmurlu ova")
	denetle(Savas.hava_camuru({"tur":"kar","yogunluk":0.8}, "ova") == 0, "Kar çamur değil")
	denetle(Savas.hava_camuru({"tur":"yagmur","yogunluk":0.8}, "col") == 0, "Çöl çamur değil")
	for tur in Ayarlar.Binek.KIMLIKLER:
		var m := AtModeli.new()
		m.profil_uygula(tur)
		var p := Ayarlar.Binek.profil(tur)
		denetle(m.binek_turu == tur and m.azami_hiz == p.hiz and m.ivme == p.ivme and m.donus == p.donus, tur + " sürüş profili")
		denetle(m.can == p.can and m.zirh == p.zirh and m.dayaniklilik == p.dayaniklilik, tur + " sağlık profili")
		denetle(is_equal_approx(m.surus_carpani(1, 0), p.camur) and is_equal_approx(m.surus_carpani(0, 0.5), p.yokus), tur + " arazi profili")
		m.free()
	var eski := Ayarlar.binek_turu
	Ayarlar.binek_turu = "dag_ati"
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.ata_bin()
	denetle(not o.atta, "At yokken binilemez")
	o.yedek_at_koy(Vector3(10, 0, 0), 0, Color.BLUE)
	denetle(o.at.binek_turu == "dag_ati" and o.at.azami_hiz == 7.5, "Seçim gerçek oyuncu atına yansır")
	Ayarlar.binek_turu = eski
	o.ata_bin()
	denetle(not o.atta, "Uzak ata binilemez")
	o.at.global_position = o.global_position
	o.at.dayaniklilik = 31.0
	o.ata_bin()
	denetle(o.atta and o.savasci.binek == o.at, "Yakın ata binme")
	o.attan_in()
	denetle(not o.atta and o.savasci.binek == null, "İnme")
	o.attan_in()
	o.ata_bin()
	denetle(o.atta and is_equal_approx(o.at.dayaniklilik, 31.0), "Yeniden biniş dayanıklılığı sıfırlamaz")
	o.at.darbe_al(10000.0)
	denetle(o.at.olu and not o.atta and o.savasci.binek == null, "At ölürse binici düşer")
	o.at.global_position = o.global_position
	o.ata_bin()
	denetle(not o.atta, "Ölü ata binilmez")
	var suvari := Atli.olustur("sovalye", 0, Color.BLUE, "Test süvari", 0.5, Atli.Tur.HUCUM)
	add_child(suvari)
	suvari.set_physics_process(false)
	denetle(suvari.at.binek_turu == "agir_savas_ati" and suvari.at.zirh == 0.4, "Ağır süvari profili")
	var okcu := Atli.olustur("paladin", 0, Color.BLUE, "Test okçu", 0.5, Atli.Tur.OKCU)
	add_child(okcu)
	okcu.set_physics_process(false)
	denetle(okcu.at.binek_turu == "bozkir_ati" and okcu.at.donus == 2.8, "Atlı okçu profili")
	print("BİNEK SÜRÜŞÜ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(int(hata > 0))
