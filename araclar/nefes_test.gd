extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var o := Oyuncu.new()
	o.savasci = Savasci.new()
	o.add_child(o.savasci)
	o.kamera = Camera3D.new()
	o.add_child(o.kamera)
	add_child(o)
	o.set_physics_process(false)
	o.yay_elde = true
	o.ok_sayisi = 2
	var g := Dokunmatik.new()
	g.blok_tutuluyor = true
	g.saldiri_tutuluyor = true
	o._yay_dovus(g, 0.01)
	denetle(o.evre == Okcu.Evre.CEK and not o.nefes_tutuyor, "Germe")
	g.saldiri_tutuluyor = false
	o._yay_dovus(g, 0.1)
	denetle(o.evre == Okcu.Evre.HAZIR and o.ok_sayisi == 2, "Erken bırakış")
	g.saldiri_tutuluyor = true
	o._yay_dovus(g, 0.01)
	o._yay_dovus(g, Oyuncu.YAY_CEKME)
	denetle(o.evre == Okcu.Evre.NISAN and o.savasci.dayaniklilik == 100, "Nişana geçiş")
	o._yay_dovus(g, 0.5)
	denetle(o.nefes_tutuyor and o.savasci.dayaniklilik == 94, "Nefes bedeli")
	g.blok_tutuluyor = false
	o._yay_dovus(g, 0.1)
	denetle(not o.nefes_tutuyor and o.nefes_suresi == 0.5, "Bırakmak süreyi yenilemez")
	g.blok_tutuluyor = true
	o._yay_dovus(g, 1.6)
	denetle(not o.nefes_tutuyor and o.savasci.dayaniklilik == 76, "İki saniye sınırı")
	o._girdi_iptal()
	denetle(o.nefes_suresi == 0 and o.ok_sayisi == 2, "İptal sıfırlar")
	o._yay_evre(Okcu.Evre.NISAN)
	o.savasci.dayaniklilik = 14
	o._yay_dovus(g, 0.1)
	denetle(not o.nefes_tutuyor and o.savasci.dayaniklilik == 14, "Yorgunken nefes yok")
	o.savasci.dayaniklilik = 100
	o._yay_dovus(g, 0.1)
	g.saldiri_tutuluyor = false
	o._yay_dovus(g, 0.01)
	denetle(o.ok_sayisi == 1 and o.evre == Okcu.Evre.AT and not o.nefes_tutuyor, "Tek ok ve nefes sıfırlama")
	g.free()
	print("NEFES · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
