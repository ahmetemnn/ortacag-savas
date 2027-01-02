extends Node
## godot --headless res://araclar/gemi_test.tscn
const Rihtim := preload("res://kod/sehir/rihtim.gd")
const YUVA := 902171
var hata := 0
var sayi := 0

func denetle(oldu: bool, notu: String) -> void:
	sayi += 1
	if not oldu:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	var k := Kampanya
	if k.kayit_var(YUVA):
		get_tree().quit(2)
		return
	k.yuva = YUVA
	k.yeni_oyun("tuccar", 0, false)
	k.savaslar = []
	k.kisisel_dusman = []
	k.deniz.kur()
	GuvenliAlan.deneme = Vector3(69, 9, 30)
	var ornek := {}
	for y in k.yerlesimler:
		if y.tur == "sehir":
			var yon := SehirSahnesi.kiyi_yonu(y.konum)
			if not ornek.has(yon) and (yon == 0 or k.deniz.rihtim.has(y.ad)):
				ornek[yon] = y
	denetle(ornek.size() == 3, "Doğu kıyısı, batı kıyısı ve iç şehir bulundu")
	for yon in ornek:
		var y: Dictionary = ornek[yon]
		print(y.ad, " kıyı ", yon)
		k.oyuncu().konum = k.kapi_onu(y)
		SehirSahnesi.hedef_sehir = y.ad
		var s: SehirSahnesi = load("res://sahneler/sehir.tscn").instantiate()
		add_child(s)
		await get_tree().process_frame
		var r := s._yapi.get_node_or_null("Rihtim") as Rihtim
		if yon == 0:
			denetle(r == null, "İç şehirde gemi yok")
		else:
			denetle(r != null and r.gemiler.size() == 2, "İskelede iki gemi")
			if r:
				_aglari_denetle(r, yon)
				await _bakis(s, r)
		s._cikiyor = true
		s.queue_free()
		await get_tree().process_frame
	GuvenliAlan.deneme = Vector3(-1, 0, 0)
	k.kayit_sil(YUVA)
	print("GEMİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _aglari_denetle(r: Rihtim, yon: int) -> void:
	denetle((-r.global_basis.z).dot(Vector3.RIGHT * yon) > 0.99, "Pruva açık denize bakıyor")
	for g in r.gemiler:
		var parcalar := g.find_children("*", "MeshInstance3D", true, false)
		denetle(parcalar.size() == 1, "Bir örgü")
		var ag: MeshInstance3D = parcalar[0]
		var m: ArrayMesh = ag.mesh
		denetle(m.get_surface_count() == 1, "Tek malzeme yüzeyi")
		var mat: StandardMaterial3D = m.surface_get_material(0)
		denetle(mat.albedo_texture != null and mat.albedo_texture.get_width() == 128 and mat.roughness_texture != null, "Renk ve pürüzlülük atlasları yüklendi")
		var ucgen := m.surface_get_array_index_len(0) / 3
		print(ag.name, " · ", ucgen, " üçgen")
		denetle(ucgen > 1000 and ucgen <= 4000, "Mobil geometri bütçesi")
		var kutu := m.get_aabb()
		denetle(kutu.position.y < -0.45 and kutu.end.y > 8.0, "Su hattı omurga ile direk arasında")
		denetle(absf(g.position.x) - kutu.size.x * 0.5 > 1.84, "Kürek ve seren iskeleye değmiyor")
		var once := g.transform
		r._process(0.27)
		denetle(g.transform != once and absf(g.position.y) < 0.05 and absf(g.rotation.z) < 0.025, "Sınırlı salınım")

func _bas(ui: SehirArayuz, metin: String) -> bool:
	for d in ui._pencere.find_children("*", "Button", true, false):
		if d.text == metin and not d.disabled:
			d.pressed.emit()
			return true
	return false

func _bakis(s: SehirSahnesi, r: Rihtim) -> void:
	var ui := s.arayuz
	var eski := s._kamera
	var durum := [Kampanya.saat, Kampanya.altin, Kampanya.oyuncu().konum]
	s.mekan_ac("liman")
	denetle(_bas(ui, "Gemileri incele"), "Limandan incelemeye geçildi")
	await get_tree().process_frame
	var b := ui._pencere as Rihtim.Bakis
	if not b:
		denetle(false, "İnceleme açılmadı")
		return
	denetle(b.kamera.current and not eski.current and b.secim == 0, "Yelkenli kamerası etkin")
	await get_tree().process_frame
	var pay := GuvenliAlan.pay(b.size)
	var alan := Rect2(pay.x, pay.y, b.size.x - 2.0 * pay.x, b.size.y - pay.y - pay.z)
	for d in b.find_children("*", "Button", true, false):
		denetle(alan.encloses(d.get_global_rect()), "Güvenli alanda · " + d.text)
	var dokun := InputEventScreenTouch.new()
	dokun.position = b.size * 0.5
	dokun.pressed = true
	dokun.index = 2
	get_viewport().push_input(dokun, true)
	var kaydir := InputEventScreenDrag.new()
	kaydir.relative = Vector2(185, 42)
	kaydir.position = dokun.position + kaydir.relative
	var ilk := b.kamera.global_transform
	b._gui_input(kaydir)
	denetle(b.kamera.global_transform == ilk, "İkinci dokunuş kamerayı kapmaz")
	kaydir.index = 2
	get_viewport().push_input(kaydir, true)
	denetle(b.kamera.global_transform != ilk, "Sürükle ve yükselt")
	dokun.pressed = false
	get_viewport().push_input(dokun, true)
	denetle(b.parmak == -1, "Parmak serbest")
	for i in [1, 0]:
		denetle(_bas(ui, Rihtim.ADLAR[i]) and b.secim == i, "Diğer gemiye geç")
		for d in [Vector2.ZERO, Vector2(-9999,-9999), Vector2(9999,9999)]:
			b._surukle(d)
			var p := r.to_local(b.kamera.global_position)
			denetle(p.x * r.gemiler[i].position.x > 0.0 and p.z < 7.5, "Kamera iskeleye ya da karaya girmedi")
			var ag: MeshInstance3D = r.gemiler[i].find_children("*","MeshInstance3D",true,false)[0]
			var iceride := true
			for v in ag.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if v.y >= 0 and not b.kamera.is_position_in_frustum(ag.to_global(v)):
					iceride = false
					break
			denetle(iceride, "Gemi kadrajda · %s · %s" % [i, d])
	denetle(_bas(ui, "Limana dön"), "Limana geri dön")
	await get_tree().process_frame
	denetle(eski.current, "Oyuncu kamerası geri geldi")
	denetle(_bas(ui, "Gemileri incele"), "İkinci kez incele")
	await get_tree().process_frame
	var tus := InputEventKey.new()
	tus.keycode = KEY_ESCAPE
	tus.pressed = true
	get_viewport().push_input(tus, true)
	await get_tree().process_frame
	denetle(eski.current and not ui.pencere_acik(), "Esc ile sokağa dön")
	s.mekan_ac("liman")
	denetle(_bas(ui, "Gemileri incele") and _bas(ui, "Deniz seferleri"), "Doğrudan rotalara geç")
	await get_tree().process_frame
	denetle(eski.current and ui.pencere_acik() and not ui._pencere is Rihtim.Bakis, "Seyir defterine dönüş")
	denetle(durum == [Kampanya.saat, Kampanya.altin, Kampanya.oyuncu().konum], "İnceleme ücret, süre veya hareket yaratmadı")
