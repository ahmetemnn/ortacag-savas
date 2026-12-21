extends Node3D
## Gerçek zemin ve köprü çarpışması, 8 biyom ve özel sahne korumaları.
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func ray(p: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 20, p.y), Vector3(p.x, -5, p.y))
	return get_world_3d().direct_space_state.intersect_ray(q)

func kopru_yur(k: Vector2) -> void:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new()
	kapsul.height = 1.8
	kapsul.radius = 0.35
	cs.shape = kapsul
	b.add_child(cs)
	b.floor_snap_length = 0.4
	add_child(b)
	b.global_position = Vector3(k.x - 9.5, 1.0, k.y)
	var asgari := 1.0
	for i in 150:
		await get_tree().physics_frame
		b.velocity.x = 4.5
		b.velocity.y -= 9.8 * get_physics_process_delta_time()
		b.move_and_slide()
		asgari = minf(asgari, b.global_position.y)
	denetle(b.global_position.x > k.x + 9.0 and asgari > 0.72, "Yürüyen gövde köprüyü takılmadan geçer")
	b.free()

func _ready() -> void:
	Ayarlar.kalite = 0
	Ayarlar.cimen = 0.0
	var tohum := 7
	for biyom in ["ova", "orman", "bozkir", "col", "kar", "volkan", "kiyi", "dag"]:
		Dunya.biyom = biyom
		Dunya.kusatma = ""
		Dunya.arena = false
		Dunya.vitrin = false
		var d := Dunya.new()
		add_child(d)
		d.kur(tohum)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var su := AraziProfili.SU_BIYOMLARI.has(biyom)
		denetle(Dunya.akarsu_aktif == su and Dunya.patika_aktif, biyom + " arazi seçimi")
		denetle(d.has_node("Akarsu") == su and d.has_node("AkarsuKoprusu") == su, biyom + " mesh/fizik")
		denetle(d.has_node("AraziSusleri") and d.get_node("AraziSusleri").get_child_count() > 0, biyom + " dekor")
		for dekor in d.get_node("AraziSusleri").get_children():
			denetle(not dekor.has_meta("donusumler"), "Test kopyası sahnede tutulmaz")
			for m in dekor.get_children():
				denetle(absf(m.position.x) >= 50 and m.visibility_range_end > 0, "Dekor konuma göre LOD")
		var merkez := ray(Vector2(0, 8))
		denetle(not merkez.is_empty() and absf(merkez.position.y) < 0.02, biyom + " merkez düz")
		var k := AraziProfili.kopru(tohum)
		var z := 15.0
		var x := AraziProfili.akarsu_x(tohum, z)
		var nehir := ray(Vector2(x, z))
		denetle(not nehir.is_empty() and (nehir.position.y < -0.35 if su else absf(nehir.position.y) < 0.02), biyom + " gerçek sığ yatak")
		if su:
			denetle(d._yerde_dekor_yasak(x, z, 0.0), "Suda bitki veya taş yok")
			for dx in [-6.0, -3.0, 0.0, 3.0, 6.0]:
				var r := ray(k + Vector2(dx, 0))
				denetle(not r.is_empty() and absf(r.position.y) < 0.025, "Kesintisiz köprü güvertesi")
			var rb := ray(k)
			denetle(rb.get("collider") == d.get_node("AkarsuKoprusu"), "Köprü gerçek çarpışma")
			if biyom == "ova":
				await kopru_yur(k)
		denetle(d._yerde_dekor_yasak(0.0, 0.0, 0.0), "Patika boş")
		for kayit in d._sus_plani:
			var p: Vector2 = kayit.merkez
			denetle(d._yerde_dekor_yasak(p.x, p.y, 0.0), "Dekor ayak izi bitkiden temiz")
		for m in d._bitki_ayrinti:
			denetle(is_equal_approx(m.visibility_range_end, 22.0 if m.has_meta("saz") else 85.0) and m.position.length() > 10.0, "Bölgesel düşük kalite ayrıntı sınırı")
		denetle(d.has_node("KiyiSaz0") == su, "Kıyı bitkisi yalnız sulak biyom")
		d.free()
		await get_tree().physics_frame
		tohum += 1
	for mod in ["kale", "arena", "vitrin"]:
		Dunya.biyom = "ova"
		Dunya.kusatma = "kale" if mod == "kale" else ""
		Dunya.arena = mod == "arena"
		Dunya.vitrin = mod == "vitrin"
		var d := Dunya.new()
		add_child(d)
		d.kur(7)
		denetle(not Dunya.akarsu_aktif and not Dunya.patika_aktif and not d.has_node("AraziSusleri") and d.has_node("AraziZemin"), mod + " korunur")
		d.free()
		await get_tree().physics_frame
	Dunya.kusatma = ""
	Dunya.arena = false
	Dunya.vitrin = false
	print("ARAZİ SAHNESİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
