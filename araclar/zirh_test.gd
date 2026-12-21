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
	var g := AskerGorsel.new()
	add_child(g)
	g.kur("paladin", Color.BLUE)
	g.beden_uygula({"sac_tipi": 3, "sakal_tipi": 6})
	var sac := g._sac_ek
	var sakal := g._sakal_ek
	denetle(sac != null and sakal != null, "Önizleme saç ve sakal ekleri")
	g.beden_uygula({"sac_tipi": 5, "sakal_tipi": 5})
	denetle(sac.get_parent() == null and sakal.get_parent() == null, "Eski ekler aynı karede ayrılır")
	denetle(g._sac_ek != sac and g._sakal_ek != sakal, "Yeni ekler benzersiz")
	g.bas_parcalari_goster(false)
	denetle(not g._sac_ek.visible and not g._sakal_ek.visible, "Kask altında parça taşması engeli")
	g.queue_free()
	var eski := Ayarlar.oyuncu_silah
	var donanim := Kampanya.kusanilan
	denetle(Ayarlar.SILAH_SINIFLARI.slice(0, 4) == ["kilic", "balta", "mizrak", "iki_elli"], "Eski kayıt sırası")
	Ayarlar.oyuncu_silah = 99
	denetle(Ayarlar.silah_indisi() == 0, "Geçersiz seçim")
	Ayarlar.oyuncu_silah = 4
	Kampanya.kusanilan = {"bas": "kapali_migfer", "govde": "levha_zirh", "eldiven": "levha_eldiven", "bacak": "levha_bacaklik"}
	var gel := Kampanya.oyuncu_gelisimi()
	var o := Oyuncu.olustur(0, Color.BLUE)
	o.gelisim_uygula(gel)
	denetle(o.sinif == "topuz" and o.savasci.kalkan and o.savasci.silah_sinifi == "topuz", "Oyuncuda topuz ve kalkan")
	denetle(o.savasci.koruma == {"bas": 0.12, "govde": 0.14, "eldiven": 0.08, "bacak": 0.09}, "Dört zırh yuvası")
	denetle(o.gorsel.find_child("Topuz", true, false) != null, "Elde topuz modeli")
	add_child(o)
	o.set_physics_process(false)
	# Başsız sürücü, model silinirken kaplama kaynaklarını hâlâ sorgular.
	var malzemeler := []
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				malzemeler.append(mi.get_active_material(i))
	o.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	Kampanya.kusanilan = {"bas": "kapali_migfer"}
	denetle(Kampanya.oyuncu_gelisimi().koruma == {"bas": 0.12}, "Miğfer gövdeyi korumaz")
	Kampanya.kusanilan = donanim
	Ayarlar.oyuncu_silah = eski
	var a := asker(0, Vector3.ZERO)
	var b := asker(1, Vector3.FORWARD * 1.4)
	b.govde.rotation.y = PI
	b.koruma = gel.koruma
	for sinif in ["kilic", "mizrak", "topuz", "balta"]:
		Asker.sinif_uygula(a, sinif)
		a.dirilt(100)
		b.dirilt(100)
		a.yon = Savasci.Yon.DURT
		a._isabet_coz()
		var pay := 0.25 if sinif == "topuz" else (0.75 if sinif == "mizrak" else 1.0)
		var miktar := a.hasar * 0.9 * (1.0 - 0.14 * pay) * a._silah_carpani(b)
		denetle(is_equal_approx(100 - b.can, miktar), "Zırh etkisi " + sinif)
		b.dirilt(100)
		b.kalkan_can = 70
		b.blok_baslat(a.yon)
		b.durum_suresi = 1.0
		a._isabet_coz()
		var yuk := 1.4 if sinif == "balta" else (1.3 if sinif == "topuz" else 1.0)
		denetle(b.can == 100 and is_equal_approx(70 - b.kalkan_can, 7 * 1.3 * yuk), "Kalkan yükü " + sinif)
	a.dirilt(100)
	b.dirilt(100)
	b.govde.rotation.y = 0
	b.kalkan_can = 1
	b.blok_baslat(a.yon)
	a._isabet_coz()
	denetle(b.can < 100 and b.kalkan_can == 1, "Arkadan darbe kalkanı atlar")
	b.dirilt(100)
	b.govde.rotation.y = PI
	b.blok_baslat(a.yon)
	a._isabet_coz()
	denetle(b.can == 100 and not b.kalkan and b.kalkan_can == 0, "Kalkan son darbeyi tutup kırılır")
	print("ZIRH · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
