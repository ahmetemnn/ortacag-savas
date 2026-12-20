extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

var isabet := 0

func kur(takim: int, uzaklik: float) -> Oyuncu:
	var o := Oyuncu.new()
	o.position.z = -uzaklik
	o.sinif = "mizrak"
	o.savasci = Savasci.new()
	o.savasci.takim = takim
	Asker.sinif_uygula(o.savasci, o.sinif)
	o.add_child(o.savasci)
	add_child(o)
	o.set_physics_process(false)
	o.savasci.set_process(false)
	return o

func _ready() -> void:
	var o := kur(0, 0)
	o.atta = true
	o.at_hiz = 10
	var a := o.savasci
	var uzak := kur(1, 3.2)
	var y := kur(1, 2.1)
	var b := y.savasci
	y.rotation.y = PI
	a.isabet_etti.connect(func(_h, _m): isabet += 1)
	a.saldiri_baslat(Savasci.Yon.DURT)
	o._kargi(Vector3.FORWARD, true)
	denetle(b.can == 10 and uzak.savasci.can == 100, "Önce en yakın hedef")
	o._kargi(Vector3.FORWARD, true)
	denetle(isabet == 1, "Tek kaldırışta tek kargı")
	a._process(1)
	a._process(1)
	denetle(isabet == 1 and b.can == 10, "Animasyon tekrar hasar vermez")
	uzak.position.x = 10
	a.dirilt(100)
	b.dirilt(100)
	y.position.z = -1.4
	o._cignenen.clear()
	o.at_hiz = 10
	a.saldiri_baslat(Savasci.Yon.DURT)
	o._kargi(Vector3.FORWARD, false)
	denetle(b.can == 100, "Dokunuşun bittiği fizik adımında kargı yok")
	a.saldiri_birak()
	o._kargi(Vector3.FORWARD, true)
	denetle(b.can == 100, "Bırakılan saldırı kargıya dönüşmez")
	a._process(1)
	a._process(1)
	denetle(b.can < 100, "Sonraki normal vuruş geçerli")
	a.dirilt(100)
	b.dirilt(100)
	o._cignenen.clear()
	var duvar := StaticBody3D.new()
	var sekil := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(2, 4, 0.2)
	sekil.shape = kutu
	duvar.add_child(sekil)
	duvar.position = Vector3(0, 1, -0.7)
	add_child(duvar)
	await get_tree().physics_frame
	await get_tree().physics_frame
	a.saldiri_baslat(Savasci.Yon.DURT)
	o._kargi(Vector3.FORWARD, true)
	denetle(b.can == 100, "Kargı duvarı aşmaz")
	var bekleme := {}
	Atli.hucum_darbesi(a, Vector3.FORWARD, 10, bekleme, 0.016)
	denetle(b.can == 100 and bekleme.is_empty(), "Çiğneme duvarı aşmaz")
	duvar.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	a.dirilt(100)
	b.dirilt(100)
	b.blok_baslat(Savasci.Yon.DURT)
	bekleme.clear()
	var hiz := Atli.hucum_darbesi(a, Vector3.FORWARD, 10, bekleme, 0.016)
	denetle(hiz == 1 and a.can == 50 and b.can == 100, "Sabit mızrak hücumu durdurur")
	Atli.hucum_darbesi(a, Vector3.FORWARD, 10, bekleme, 0.016)
	denetle(a.can == 50, "Aynı hedef ikinci kez çarpmaz")
	y.velocity.x = 2
	denetle(not Atli.mizrak_karsilar(b, Vector3.FORWARD, a, 10), "Koşarken mızrak duvarı yok")
	y.velocity.x = 0
	y.rotation.y = 0
	denetle(not Atli.mizrak_karsilar(b, Vector3.FORWARD, a, 10), "Arkadan hücum karşılanamaz")
	y.rotation.y = PI
	a.dirilt(100)
	var at := AtModeli.new()
	add_child(at)
	at.set_process(false)
	at.zirh = 0.2
	a.binek = at
	bekleme.clear()
	Atli.hucum_darbesi(a, Vector3.FORWARD, 10, bekleme, 0.016)
	denetle(is_equal_approx(at.can, 84) and is_equal_approx(a.can, 77.5), "Zırhlı at ile binici ayrı hasar alır")
	Atli.hucum_darbesi(a, Vector3.FORWARD, 10, bekleme, 0.016)
	denetle(is_equal_approx(at.can, 84) and is_equal_approx(a.can, 77.5), "Mızrak aynı temasta ikinci hasar vermez")
	print("SÜVARİ · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
