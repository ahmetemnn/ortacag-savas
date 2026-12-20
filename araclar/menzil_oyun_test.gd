extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var eski := Ayarlar.menzilli_silah
	for tur in Ayarlar.Menzil.KIMLIKLER:
		Ayarlar.menzilli_silah = tur
		var o := Oyuncu.olustur(0, Color.BLUE)
		add_child(o)
		o.set_physics_process(false)
		var p := Ayarlar.Menzil.profil(tur)
		denetle(o.ok_sayisi == p.cephane and o.menzil_turu == tur, tur + " başlangıç")
		o.atta = true
		o.yay_kus(true)
		denetle(o.yay_elde == p.atli, tur + " atlı izin")
		if not p.atli:
			o._yay_at()
			denetle(o.ok_sayisi == p.cephane, tur + " yasak atış")
			o.atta = false
			o.yay_kus(true)
		var g := Dokunmatik.new()
		g.saldiri_tutuluyor = true
		o._yay_dovus(g, 0.01)
		o._yay_dovus(g, p.germe * 0.95)
		denetle(o.evre == Okcu.Evre.CEK, tur + " erken atış yok")
		o._yay_dovus(g, p.germe * 0.06)
		denetle(o.evre == Okcu.Evre.NISAN, tur + " nişan")
		g.saldiri_tutuluyor = false
		o._yay_dovus(g, 0.01)
		o._yay_dovus(g, p.toparlanma * 0.95)
		denetle(o.evre == Okcu.Evre.AT, tur + " yeniden kurma")
		o._yay_dovus(g, p.toparlanma * 0.06)
		denetle(o.evre == Okcu.Evre.HAZIR, tur + " tekrar hazır")
		g.free()
		denetle(o.ok_sayisi == p.cephane - 1, tur + " tüketim")
		var m: Ok
		for n in get_children():
			if n is Ok and n.atan == o.savasci:
				m = n
		denetle(m != null, tur + " atış")
		if m:
			denetle(is_equal_approx(m.hiz.length(), p.hiz) and is_equal_approx(m.hasar, p.hasar), tur + " hız ve hasar")
			denetle(m.muhimmat == Ok.cephane_turu(tur) and m.get_child_count() == 1, tur + " mühimmat")
			denetle(is_equal_approx(m.position.y, 2.3 if p.atli else 1.5), tur + " çıkış")
			m._birak()
		o.queue_free()
		await get_tree().process_frame
	Ayarlar.menzilli_silah = eski
	print("MENZİL OYUN · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(int(hata > 0))
