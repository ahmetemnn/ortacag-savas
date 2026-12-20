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

var odul := 0

func at(a: Savasci) -> Ok:
	var ok := Ok.at(self, Vector3.UP, Vector3.FORWARD * 60, a, 20)
	ok.set_physics_process(false)
	ok._carpisma(Vector3.UP, Vector3.UP + Vector3.FORWARD * 6)
	return ok

func _ready() -> void:
	var eski := Ayarlar.dost_atesi
	Ayarlar.dost_atesi = false
	var a := asker(0, Vector3.ZERO)
	a.isabet_etti.connect(func(_s, _m): odul += 1)
	var uzak := asker(1, Vector3.FORWARD * 5)
	var yakin := asker(1, Vector3.FORWARD * 3)
	var dost := asker(0, Vector3.FORWARD * 1.4)
	at(a)
	denetle(yakin.can < 100 and uzak.can == 100, "Liste sırasından bağımsız ilk isabet")
	denetle(a.can == 100 and dost.can == 100, "Varsayılan dost ateşi kapalı")
	yakin.dirilt(100)
	uzak.dirilt(100)
	var duvar := StaticBody3D.new()
	var sekil := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(3, 3, 0.2)
	sekil.shape = kutu
	duvar.add_child(sekil)
	duvar.position = Vector3(0, 1, -2)
	add_child(duvar)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ok := at(a)
	denetle(yakin.can == 100 and uzak.can == 100 and ok._saplandi and ok.global_position.z > -2, "Siper arkadaki iki hedefi de korur")
	duvar.position.z = -4
	await get_tree().physics_frame
	await get_tree().physics_frame
	yakin.dirilt(100)
	uzak.dirilt(100)
	yakin.govde.rotation.y = PI
	yakin.kalkan_can = 70
	yakin.blok_baslat(Savasci.Yon.TEPE)
	at(a)
	denetle(yakin.kalkan_can < 70 and yakin.can == 100 and uzak.can == 100, "Duvar önündeki kalkan")
	denetle(not ok.is_in_group(&"yerdeki_ok"), "Duvardaki ok toplanmaz")
	Ayarlar.dost_atesi = true
	var eski_odul := odul
	at(a)
	denetle(dost.can < 100 and a.can == 100 and yakin.can == 100, "Dost ateşi açık, atıcı hariç")
	denetle(odul == eski_odul, "Dost isabetinden puan veya deneyim yok")
	dost.dirilt(100)
	dost.govde.rotation.y = PI
	dost.kalkan_can = 70
	dost.blok_baslat(Savasci.Yon.TEPE)
	at(a)
	denetle(dost.can == 100 and dost.kalkan_can < 70, "Dost kalkanı")
	Ayarlar.dost_atesi = eski
	var alt := Vector3.ZERO
	var ust := Vector3.UP * 2
	denetle(is_equal_approx(Ok._giris(Vector3.UP + Vector3.BACK, Vector3.FORWARD, alt, ust, 0.3), 0.7), "Ön yüz")
	denetle(is_equal_approx(Ok._giris(Vector3.UP * 4, Vector3.DOWN, alt, ust, 0.3), 1.7), "Düşey isabet")
	denetle(Ok._giris(Vector3.UP, Vector3.RIGHT, alt, ust, 0.3) == 0, "Kapsülün içi")
	denetle(Ok._giris(Vector3.UP + Vector3.BACK, Vector3.BACK, alt, ust, 0.3) == INF, "Uzaklaşan ok")
	var o := Oyuncu.new()
	o.savasci = Savasci.new()
	o.add_child(o.savasci)
	o.position = Vector3(6, 0, 0)
	add_child(o)
	o.set_physics_process(false)
	var yer := Ok.at(self, Vector3(6, 1, 0), Vector3.DOWN * 45, a, 10)
	yer.set_physics_process(false)
	yer._physics_process(0.02)
	denetle(yer.is_in_group(&"yerdeki_ok"), "Yerdeki ok alınabilir")
	o.ok_sayisi = o.ok_azami
	o._ok_topla()
	denetle(not yer._bosta and o.ok_sayisi == o.ok_azami, "Dolu sadak")
	o.ok_sayisi -= 2
	o.atta = true
	o._ok_topla()
	denetle(not yer._bosta, "At üstünde toplama yok")
	o.atta = false
	o.position.z = 3
	o._ok_topla()
	denetle(not yer._bosta, "Uzaktaki ok alınmaz")
	o.position.z = 1
	duvar.position = Vector3(6, 1, 0.5)
	await get_tree().physics_frame
	await get_tree().physics_frame
	o._ok_topla()
	denetle(not yer._bosta, "Duvar arkasından toplama yok")
	o.position.z = 0
	o._ok_topla()
	o._ok_topla()
	denetle(yer._bosta and o.ok_sayisi == o.ok_azami - 1, "Yaya yalnız bir kez toplar")
	await get_tree().process_frame
	await get_tree().process_frame
	var yeniden := Ok.at(self, Vector3(6, 1, 0), Vector3.RIGHT * 30, a, 10)
	denetle(yeniden == yer and not yeniden.is_in_group(&"yerdeki_ok"), "Havuzdan çıkan ok yeniden toplanamaz")
	print("ATIŞ HATTI · ", sayi, " denetim · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
