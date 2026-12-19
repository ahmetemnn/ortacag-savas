extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		printerr("BAŞARISIZ · ", ad)
		hata += 1

func _ready() -> void:
	Dunya.kusatma = "kale"
	var d := Dunya.new()
	add_child(d)
	d._surlar()
	var yol := Dunya.koc_kapiya()
	Dunya.koc_guncelle(3.0, 0)
	denetle(Dunya.koc_kapiya() == yol and "Ekip bekliyor" in Dunya.koc_durumu(), "Ekip yokken bekle")
	Dunya.koc_guncelle(1.0, 1)
	denetle(is_equal_approx(yol - Dunya.koc_kapiya(), 0.75), "Tek itici")
	Dunya.koc_guncelle(Dunya.koc_kapiya() / 1.5 + 1.1, 9)
	denetle(Dunya.koc_ekibi == 4 and is_equal_approx(Dunya._vurus, 1.1), "Fazla süre ve ekip sınırı")
	denetle("Kapı %100" in Dunya.koc_durumu() and "4/4" in Dunya.koc_durumu(), "Gösterge")
	Dunya.koc_guncelle(2.0, 0)
	denetle(Dunya._vurus == 0 and is_equal_approx(Dunya._kutuk.position.z, -0.6), "Ekip dağılınca darbe iptal")
	Dunya.koc_guncelle(2.2, 1)
	denetle(is_equal_approx(Dunya.kapi_can, 537.0), "Tek kişilik darbe")
	Dunya.koc_guncelle(4.5, 4)
	denetle(is_equal_approx(Dunya.kapi_can, 357.0) and is_equal_approx(Dunya._vurus, 0.1), "İki darbe ve artan zaman")
	denetle(Dunya.koc_guncelle(10, 4) and Dunya._kapi.is_queued_for_deletion(), "Geçit açılır")
	denetle(Dunya.kapi_can == 0 and not Dunya.koc_guncelle(4, 4) and Dunya.koc_durumu() == "Geçit açık", "Tek kırılma")
	for fps in [30, 60, 120]:
		d.free()
		d = Dunya.new()
		add_child(d)
		d._surlar()
		denetle(Dunya._vurus == 0 and Dunya.koc_ekibi == 0 and not Dunya.kapi_kirik, "Yeni kuşatma")
		for i in range(fps * 23):
			Dunya.koc_guncelle(1.0 / fps, 4)
		denetle(is_equal_approx(Dunya.kapi_can, 420.0), "Kare hızından bağımsız hasar %d" % fps)
	d.free()
	print("KOÇBAŞI · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
