extends Node3D
const IK := preload("res://kod/dovus/ayak_ik.gd")
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _zemin(konum: Vector3, boy: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = boy
	c.shape = box
	b.add_child(c)
	b.position = konum
	add_child(b)
	return b

func _ready() -> void:
	_zemin(Vector3(0,-0.1,0), Vector3(8,0.2,8))
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.savasci.set_process(false)
	o.gorsel.set_process(false)
	var g := o.gorsel
	var s := g.iskelet
	var ik := g._ayak_ik
	denetle(ik != null and ik._bacaklar.size() == 2, "Gerçek model kemikleri")
	g.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	g.oynatici.advance(0.1)
	var b: Vector3i = ik._bacaklar[0]
	var a := s.get_bone_global_pose(b.x)
	var m := s.get_bone_global_pose(b.y)
	var u := s.get_bone_global_pose(b.z)
	var hedef := u.origin + Vector3.UP * 0.07
	denetle(IK.poz_uygula(s, b, hedef), "Gerçek kemik çözümü")
	denetle(s.get_bone_global_pose(b.z).origin.distance_to(hedef) < 0.002, "Gerçek ayak hedefe taşındı")
	denetle(absf(s.get_bone_global_pose(b.x).origin.distance_to(s.get_bone_global_pose(b.y).origin) - a.origin.distance_to(m.origin)) < 0.002 and absf(s.get_bone_global_pose(b.y).origin.distance_to(s.get_bone_global_pose(b.z).origin) - m.origin.distance_to(u.origin)) < 0.002, "Kemik boyları korunur")
	# Animasyonun pozuna geri dön, gerçek ray ile küçük zemin farkı.
	g.oynatici.advance(0.0)
	for i in 3:
		await get_tree().physics_frame
		o.velocity = Vector3.DOWN
		o.move_and_slide()
	denetle(o.is_on_floor() and ik.uygun(), "Gerçek yerde duran oyuncu")
	var p := s.to_global(s.get_bone_global_pose(b.z).origin)
	_zemin(Vector3(p.x, 0.06, p.z), Vector3(0.13,0.12,0.13))
	await get_tree().physics_frame
	await get_tree().physics_frame
	ik.active = true
	# Gerçek SkeletonModifier3D callback'i animasyon/iskelet güncellemesinde çalışır.
	for i in 5:
		g.oynatici.advance(0.0)
		await get_tree().process_frame
	denetle(ik._isinlar > 0 and ik._duzeltmeler > 0, "Gerçek zemin ışını ve etkin SkeletonModifier")
	var once: int = ik._isinlar
	g.binici = true
	ik._process_modification()
	denetle(ik._isinlar == once and not ik.uygun(), "Binek IK uygulamaz")
	g.binici = false
	o.savasci.durum = Savasci.Durum.VURUS
	ik._process_modification()
	denetle(ik._isinlar == once and not ik.uygun(), "Temas animasyonu IK uygulamaz")
	print("AYAK IK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
