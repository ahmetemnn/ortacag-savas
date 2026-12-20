extends Node
## Gerçek fizik dünyasında kule, basamak ve açık geçit.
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
	var a := asker(0, Vector3.ZERO)
	var b := asker(1, Vector3(0, 5, -1))
	denetle(a._hedef_bul() == null, "Yerden sura vurulamaz")
	b.govde.rotation.y = PI
	denetle(b._hedef_bul() == null, "Surdan zemine vurulamaz")
	b.govde.position.y = 0.45
	denetle(a._hedef_bul() == b, "Basamakta erişim korunur")
	b.govde.position = Vector3(0, 0, -1.5)
	var duvar := StaticBody3D.new()
	var sekil := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(0.45, 3, 0.15)
	sekil.shape = kutu
	duvar.position = Vector3(0, 1.5, -0.7)
	duvar.add_child(sekil)
	add_child(duvar)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dost := asker(0, Vector3(0, 0, -0.4))
	var kapsul := CollisionShape3D.new()
	var sekil2 := CapsuleShape3D.new()
	sekil2.radius = 0.15
	kapsul.shape = sekil2
	kapsul.position.y = 1
	dost.govde.add_child(kapsul)
	await get_tree().physics_frame
	denetle(a._hedef_bul() == null, "Aradaki asker duvarı gizlemez")
	a._isabet_coz()
	denetle(b.can == 100, "Duvar hasarı keser")
	a.tekmeliyor = true
	a._isabet_coz()
	denetle(b.can == 100, "Tekme de duvardan geçmez")
	a.tekmeliyor = false
	var c := asker(1, Vector3(1.1, 0, -1.6))
	denetle(a._hedef_bul() == c, "Kapalı hedef açık hedefi engellemez")
	c.govde.position.x = 8
	kutu.size.y = 1.30
	duvar.position.y = 0.65
	await get_tree().physics_frame
	await get_tree().physics_frame
	a.yon = Savasci.Yon.DURT
	a._isabet_coz()
	denetle(b.can == 100, "Alçak duvar gövdeye dürtüşü keser")
	a.yon = Savasci.Yon.TEPE
	a._isabet_coz()
	denetle(is_equal_approx(b.can, 100.0 - a.hasar * 1.15), "Duvarın üstünden başa tek darbe")
	c.govde.position.x = 1.1
	duvar.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	b.dirilt(100)
	denetle(a._hedef_bul() == b, "Engel kalkınca yakın hedef seçilir")
	a._isabet_coz()
	denetle(b.can < 100 and c.can == 100, "Açılan geçitten tek hedefe vurulur")
	b.govde.position = Vector3(0, 1.6, -2.2)
	c.govde.position.x = 8
	denetle(a._hedef_bul() == null, "Eğimli mesafe menzili aşar")
	b.govde.position = Vector3(0, 0, -1.7)
	a.tekmeliyor = true
	denetle(a._hedef_bul() == null, "Tekme silah kadar uzağa ulaşmaz")
	a.tekmeliyor = false
	b.govde.position = Vector3(0, 1.6, -2.2)
	a.menzil = 2.6
	denetle(a._hedef_bul() == b, "Uzun silahın erişim avantajı")
	print("ERİŞİM · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
