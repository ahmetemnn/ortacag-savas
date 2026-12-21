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
	var a := Asker.olustur("paladin", 0, Color.BLUE, "Asker", 0.5, "kilic")
	add_child(a)
	a.set_physics_process(false)
	var s := a.savasci
	var rakip := asker(1, Vector3.FORWARD * 3)
	denetle(a.yarali_cekilme(0.1) == Vector3.ZERO, "Sağlıklı asker dövüşür")
	s.can = s.azami_can * 0.2
	var geri := a.yarali_cekilme(0.1)
	denetle(geri.dot(Vector3.BACK) > 0.99 and not s.kaciyor, "Yaralı asker kısa mesafe açar")
	denetle(a.yarali_cekilme(1) == geri, "Çekilme devam eder")
	a.yarali_cekilme(1.1)
	denetle(a.yarali_cekilme(0.1) == Vector3.ZERO, "Yeniden hücum aralığı")
	rakip.govde.position = Vector3.FORWARD * 10
	denetle(a.yarali_cekilme(9) == Vector3.ZERO, "Uzak tehditte çekilme yok")
	rakip.govde.position = Vector3.FORWARD * 3
	s.kaciyor = true
	denetle(a.yarali_cekilme(1) == Vector3.ZERO, "Bozgun ayrı")
	s.kaciyor = false
	a.set_meta("koc", 0)
	denetle(a.yarali_cekilme(1) == Vector3.ZERO, "Koçbaşı görevi korunur")
	print("YARALI ÇEKİLME · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(int(hata > 0))
