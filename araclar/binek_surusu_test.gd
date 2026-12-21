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
	at.free()
	denetle(is_equal_approx(Savas.hava_camuru({"tur":"yagmur","yogunluk":0.8}, "ova"), 0.8), "Yağmurlu ova")
	denetle(Savas.hava_camuru({"tur":"kar","yogunluk":0.8}, "ova") == 0, "Kar çamur değil")
	denetle(Savas.hava_camuru({"tur":"yagmur","yogunluk":0.8}, "col") == 0, "Çöl çamur değil")
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.ata_bin()
	denetle(not o.atta, "At yokken binilemez")
	o.yedek_at_koy(Vector3(10, 0, 0), 0, Color.BLUE)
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
	print("BİNEK SÜRÜŞÜ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(int(hata > 0))
