extends Node3D
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	for ad in ["ok_yuru", "ok_yan_sol", "ok_yan_sag", "ok_yuru_geri", "ok_zafer", "dusus", "inis", "inis_kos"]:
		denetle(Anims.kutuphane.has_animation(ad) and Anims.kutuphane.get_animation(ad).length > 0.0, "Mevcut klip " + ad)
	var zemin := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12,0.2,12)
	c.shape = box
	zemin.position.y = -0.1
	zemin.add_child(c)
	add_child(zemin)
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.savasci.set_process(false)
	o.gorsel.set_process(false)
	var g := o.gorsel
	o.position.y = 2.0
	o.velocity = Vector3.DOWN * 4.5
	for i in 4:
		g._process(0.04)
	denetle(g._anim == "dusus" and g._dusus_gosterildi, "Gerçek havada düşüş")
	for i in 25:
		await get_tree().physics_frame
		o.velocity = Vector3.DOWN * 4.5
		o.move_and_slide()
		g._process(1.0/30.0)
		if o.is_on_floor():
			break
	denetle(o.is_on_floor() and g._anim == "inis", "Gerçek fizik inişi")
	for i in 15:
		g._process(0.04)
	denetle(g._inis_kalan == 0 and not g._dusus_gosterildi and g._anim != "inis", "Ayağa kalkış tamam")
	o.savasci.sersemle(1.3)
	g.binek_dusus()
	g._process(0.04)
	denetle(g._anim == "inis" and o.savasci.durum == Savasci.Durum.SERSEM, "Binek kaybı görsel düşüş, mevcut sersem")
	o.savasci.durum_suresi = 0.8
	g._process(0.04)
	o.savasci.sersemle(0.5)
	g._process(0.04)
	denetle(not g._binek_dusus and "darbe" in g._anim, "Yeni darbe düşüşü keser")
	o.savasci.durum = Savasci.Durum.BOSTA
	g.bindir()
	g._binici_pozu(0.10)
	denetle(g.binici and g._binis_kalan > 0.0, "Biniş kademeli")
	g._binici_pozu(0.30)
	denetle(g._binis_kalan == 0.0, "Biniş oturma pozu tamam")
	g.indir()
	denetle(not g.binici and g._inis_kalan > 0.0, "İniş geçişi")
	g._inis_kalan = 0.0
	o.menzil_turu = "kisa_yay"
	o.yay_kus(true)
	g._silah_gecis = ""
	o.evre = Okcu.Evre.HAZIR
	for a in [[Vector3(0,0,-1.5), "ok_yuru"], [Vector3(0,0,-3.5), "ok_kos"], [Vector3(0,0,1.5), "ok_yuru_geri"], [Vector3(0,0,3.5), "ok_geri"], [Vector3(-1.5,0,0), "ok_yan_sol"], [Vector3(1.5,0,0), "ok_yan_sag"]]:
		o.velocity = a[0]
		g._okcu_animasyonu(Savasci.Durum.BOSTA, false)
		denetle(g._anim == a[1], "Yön/hız klibi " + a[1])
	print("HAREKET GEÇİŞİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
