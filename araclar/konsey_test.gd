extends Node
const YUVA := 902035
var K := Kampanya
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 2, false)
	denetle(K.yasa_sec("halk") != "" and K.yasa.is_empty(), "Yetki")
	K.krallik_kur("Gökova")
	var y: Dictionary = K.yerlesimler[0]
	y.sahip = "Sen"
	y.krallik = K.OYUNCU_K
	var gelir := K.gunluk_gelir()
	K.destek = 80
	var a := HaritaArayuz.new()
	add_child(a)
	a.set_process(false)
	a._hanedan()
	bas(a, "Krallık konseyi")
	bas(a, "Hazine payı")
	denetle(K.yasa == "hazine" and K.gunluk_gelir() > gelir, "Hazine payı")
	denetle(K.yasa_sec("halk") != "" and K.yasa == "hazine", "Bekleme")
	K.saat += 120
	var maas := K.gunluk_maas()
	K.yasa_sec("sefer")
	denetle(K.gunluk_maas() < maas, "Sefer indirimi")
	K.destek = 26
	K.konsey_gunu()
	var rakip := K.isyanci()
	denetle(not rakip.is_empty() and K.gunluk_gelir() == floori(gelir * 0.5), "İsyan")
	K.konsey_gunu()
	denetle(K.ordular.filter(func(o): return o.has("taht")).size() == 1, "Tek isyan")
	denetle(K.kaydet() and K.yukle() and K.isyanci().id == rakip.id and K.destek == 25 and K.yasa == "sefer", "Kayıt")
	K.es = {"ad":"Ay", "varis":"Ekin", "gun":K.gun() - 15}
	denetle(K.miras_devret() != "", "Taht kilidi")
	K.altin = 499
	denetle(K.uzlas() != "" and K.altin == 499, "Yetersiz hazine")
	K.altin = 500
	a._konsey()
	bas(a, "Uzlaş")
	denetle(K.altin == 0 and K.isyanci().is_empty() and K.yasa == "halk" and K.gunluk_gelir() < gelir, "Uzlaşma")
	K.destek = 40
	denetle(K.miras_devret() == "" and K.oyuncu_adi == "Ekin" and not K.isyanci().is_empty(), "Taht mücadelesi")
	K.yenildi(K.isyanci())
	denetle(K.isyanci().is_empty() and K.destek == 50, "Zafer")
	K.altin = 250
	K.sofra_kur()
	denetle(K.altin == 0 and K.destek == 60, "Sofra")
	K.saat += 120
	K.destek = 35
	K.yasa_sec("hazine")
	denetle(K.yasa == "halk", "Azınlıkla geçmez")
	K.kayit_sil(YUVA)
	print("KONSEY · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func bas(a: HaritaArayuz, ad: String) -> void:
	for b in a._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ad):
			denetle(true, ad)
			b.pressed.emit()
			return
	denetle(false, ad)
