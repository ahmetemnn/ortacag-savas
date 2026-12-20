extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if FileAccess.file_exists(Ayarlar.DOSYA):
		printerr("Boş bir test veri dizini kullanın.")
		get_tree().quit(2)
		return
	var eski := ConfigFile.new()
	eski.set_value("ayar", "oyuncu_silah", 3)
	eski.set_value("ayar", "titresim", false)
	eski.save(Ayarlar.DOSYA)
	Ayarlar._ready()
	denetle(Ayarlar.kan_efekti and Ayarlar.kivilcim and Ayarlar.hasar_yonu, "Eski kayıtta açık varsayılanlar")
	denetle(Ayarlar.oyuncu_silah == 3 and not Ayarlar.titresim, "Eski tercihler")
	var kok := Node3D.new()
	add_child(kok)
	Efekt.kok = kok
	Ayarlar.kalite = 1
	Efekt.kan(Vector3.ZERO, Vector3.FORWARD)
	Efekt.kan_golu(Vector3.ZERO)
	Efekt.kivilcim(Vector3.ZERO)
	denetle(kok.get_child_count() == 3, "Üç efekt")
	Ayarlar.ata("kan_efekti", false)
	denetle(not kok.get_child(0).visible and not kok.get_child(1).visible and kok.get_child(2).visible, "Kan kapanınca kıvılcım kalır")
	Ayarlar.ata("kivilcim", false)
	await get_tree().process_frame
	await get_tree().process_frame
	Efekt.kan(Vector3.ZERO, Vector3.FORWARD)
	Efekt.kan_golu(Vector3.ZERO)
	Efekt.kivilcim(Vector3.ZERO)
	denetle(kok.get_child_count() == 0, "Kapalıyken üretim yok")
	var o := Oyuncu.new()
	add_child(o)
	o.set_physics_process(false)
	var kaynak := Node3D.new()
	add_child(kaynak)
	var s := Savasci.new()
	kaynak.add_child(s)
	for v in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		kaynak.position = v * 2 + Vector3.UP
		o._darbe_aldi(s, 10)
		var beklenen := Vector2(v.x, v.z)
		denetle(Hud.darbe_yonu(o.hasar_kaynagi, Basis.IDENTITY).is_equal_approx(beklenen), "Yön %s" % v)
		denetle(Hud.darbe_yonu(o.hasar_kaynagi, Basis(Vector3.UP, PI)).is_equal_approx(-beklenen), "Dönüş %s" % v)
	denetle(Hud.darbe_yonu(Vector3.LEFT, Basis(Vector3.UP, PI * 0.5)).is_equal_approx(Vector2.UP), "Sola bakış")
	o._physics_process(0.86)
	denetle(o.hasar_suresi == 0, "İşaret söner")
	o._darbe_aldi(null, 8)
	denetle(o.hasar_suresi == 0, "Kaynaksız düşüş")
	Ayarlar.ata("hasar_yonu", false)
	o._darbe_aldi(s, 10)
	denetle(o.hasar_suresi == 0, "Yön kapalı")
	Ayarlar.hasar_yonu = true
	Ayarlar.kivilcim = true
	Ayarlar.kan_efekti = true
	Ayarlar._ready()
	denetle(not Ayarlar.kan_efekti and not Ayarlar.kivilcim and not Ayarlar.hasar_yonu, "Yeniden yükleme")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ayarlar.DOSYA))
	print("DARBE · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
