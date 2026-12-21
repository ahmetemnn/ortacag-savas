extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	for anahtar in ["kilic_cek", "ik_kilic_cek", "ok_kus"]:
		denetle(Anims.kutuphane.has_animation(anahtar), "Mevcut klip " + anahtar)
		if Anims.kutuphane.has_animation(anahtar):
			var a := Anims.kutuphane.get_animation(anahtar)
			denetle(a.length > 0.1 and a.loop_mode == Animation.LOOP_NONE and a.get_track_count() > 0, "Tek geçiş klibi " + anahtar)
			for t in a.get_track_count():
				if a.track_get_type(t) == Animation.TYPE_POSITION_3D and String(a.track_get_path(t)).ends_with("mixamorig_Hips"):
					var ilk: Vector3 = a.track_get_key_value(t, 0)
					for i in a.track_get_key_count(t):
						var v: Vector3 = a.track_get_key_value(t, i)
						denetle(is_equal_approx(v.x, ilk.x) and is_equal_approx(v.z, ilk.z), "Yerinde geçiş")
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.gorsel.set_process(false)
	o.menzil_turu = "kisa_yay"
	o.yay_kus(true)
	var g := o.gorsel
	g._process(0.016)
	denetle(o.yay_elde and g._yay_ek.visible and not g._kilic_ek.visible and g._anim == "ok_kus", "Yayı kuşanma")
	denetle(o.savasci.durum == Savasci.Durum.BOSTA and o.evre == Okcu.Evre.HAZIR, "Geçiş yalnız görsel")
	o.evre = Okcu.Evre.CEK
	g._process(0.016)
	denetle(g._silah_gecis.is_empty() and g._anim == "ok_cek", "Nişan hazırlığı geçişi keser")
	o.yay_kus(false)
	g._process(0.016)
	denetle(not o.yay_elde and g._kilic_ek.visible and not g._yay_ek.visible and g._anim.ends_with("kilic_cek"), "Kılıç çekme")
	o.savasci.durum = Savasci.Durum.SERSEM
	o.savasci._sersem = 0.4
	g._process(0.016)
	denetle(g._silah_gecis.is_empty() and "darbe" in g._anim, "Darbe geçişi keser")
	o.savasci.durum = Savasci.Durum.BOSTA
	o.yay_kus(true)
	g._process(0.016)
	g._process(0.60)
	g._process(0.016)
	denetle(g._silah_gecis.is_empty() and g._anim == "ok_bekle", "Süre sonunda hazır animasyonu")
	o.yay_kus(false)
	o.menzil_turu = "cirit"
	o.yay_kus(true)
	g._process(0.016)
	denetle(g._silah_gecis.is_empty() and g._anim == "ok_bekle", "Ciritte yay kuşanma klibi yok")
	print("SİLAH GEÇİŞİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
