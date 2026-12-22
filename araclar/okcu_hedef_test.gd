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
	var o := Okcu.olustur(0, Color.BLUE, "Okçu", 0.8)
	add_child(o)
	o.set_physics_process(false)
	var yakin := asker(1, Vector3(0, 0, -10))
	# Okçu adıyla değil gövdesiyle tanınır (0.55'te birlik adları çoğaldı)
	var uo := Okcu.olustur(1, Color.RED, "Okçu", 0.8)
	uo.position = Vector3(10, 0, -10)
	add_child(uo)
	uo.set_physics_process(false)
	var uzak: Savasci = uo.savasci
	await get_tree().physics_frame
	denetle(o._hedef_sec() == uzak, "Tehlikeli okçu önceliği")
	uzak.kaciyor = true
	denetle(o._hedef_sec() == yakin, "Kaçan okçu önceliğini kaybeder")
	uzak.kaciyor = false
	var dost := asker(0, Vector3(0, 0, -2))
	await get_tree().physics_frame
	denetle(o._hedef_sec() == uzak, "Dostun kapattığı hat yerine açık hedef")
	o._hedef = yakin
	o._ok_at()
	var atis := 0
	for n in get_children():
		if n is Ok:
			atis += 1
	denetle(atis == 0, "Dost önündeyken atma")
	dost.govde.position.x = -9
	var duvar := StaticBody3D.new()
	var sekil := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(2, 4, 0.4)
	sekil.shape = kutu
	duvar.add_child(sekil)
	duvar.position = Vector3(0, 2, -5)
	add_child(duvar)
	await get_tree().physics_frame
	await get_tree().physics_frame
	denetle(o._hedef_sec() == uzak, "Duvar arkasındaki hedefi geç")
	o._ok_at()
	for n in get_children():
		if n is Ok:
			atis += 1
	denetle(atis == 0, "Duvara atma")
	duvar.position.x = -20
	uzak.kaciyor = true  # öncelik yeniden yakındakinde
	await get_tree().physics_frame
	await get_tree().physics_frame
	denetle(o._hedef_sec() == yakin, "Hat tekrar açıldı")
	o._ok_at()
	for n in get_children():
		if n is Ok:
			atis += 1
	denetle(atis == 1, "Açık hatta yeniden atış")
	print("OKÇU HEDEF · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(int(hata > 0))
