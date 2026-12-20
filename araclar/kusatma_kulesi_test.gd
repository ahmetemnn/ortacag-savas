extends Node
## godot --headless res://araclar/kusatma_kulesi_test.tscn
## Kuşatma kulesi: görsel ağ (tek yüzey, sınırlar, sarım, üçgen bütçesi, açık
## koridor, rampa görseli = çarpışma), çarpışma kutuları, ışın testleri ve
## CharacterBody3D ile tırmanış / iniş / yan siper.
## Görüntü: godot res://araclar/kusatma_kulesi_test.tscn -- --cekim=<dosya.png> [--aci=yan|arka|ust]
const Kule := preload("res://kod/oyun/kusatma_kulesi.gd")
const EPS := 0.02
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cekim="):
			_cekim(a.substr(8))
			return
	_gorsel()
	await _fizik()
	print("KUSATMA_KULESI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

# ---------------------------------------------------------------- görsel

func _ucgenler(mesh: ArrayMesh) -> Array:
	var d := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
	var idx = d[Mesh.ARRAY_INDEX]
	var u := []
	if idx == null or (idx as PackedInt32Array).is_empty():
		for i in range(0, v.size(), 3):
			u.append([v[i], v[i + 1], v[i + 2], n[i]])
	else:
		for i in range(0, idx.size(), 3):
			u.append([v[idx[i]], v[idx[i + 1]], v[idx[i + 2]], n[idx[i]]])
	return u

func _gorsel() -> void:
	var k: Node3D = Kule.kur()
	denetle(k is Node3D and k.name == "KusatmaKulesi", "kök Node3D")
	var mi := k.get_node_or_null("Govde") as MeshInstance3D
	denetle(mi != null, "Govde MeshInstance3D")
	if mi == null:
		k.free()
		return
	var mesh := mi.mesh as ArrayMesh
	denetle(mesh != null and mesh.get_surface_count() == 1, "tek yüzey (tek çizim çağrısı)")
	var mat := mi.material_override as StandardMaterial3D
	denetle(mat != null and mat.vertex_color_use_as_albedo and mat.albedo_texture == null, "köşe renkli, dokusuz malzeme")
	denetle(mat != null and mat.cull_mode == BaseMaterial3D.CULL_BACK, "arka yüz ayıklama")
	var k2: Node3D = Kule.kur()
	var mi2 := k2.get_node("Govde") as MeshInstance3D
	denetle(mi2.mesh == mesh and mi2.material_override == mat, "ağ ve malzeme kuleler arasında paylaşılır")
	k2.free()
	var aabb := mesh.get_aabb()
	print("KULE AABB ", aabb)
	denetle(aabb.position.x >= -Kule.GENISLIK * 0.5 - EPS and aabb.end.x <= Kule.GENISLIK * 0.5 + EPS, "genişlik 3.6 m içinde")
	denetle(aabb.size.x >= Kule.GENISLIK - 0.1, "genişlik 3.6 m'ye yakın")
	denetle(absf(aabb.position.x + aabb.end.x) < EPS, "x = 0 merkezli")
	denetle(aabb.position.y >= -EPS and aabb.position.y < 0.05, "y = 0 zemine oturur")
	denetle(aabb.position.z >= Kule.PLATFORM_Z - EPS and aabb.end.z <= Kule.RAMPA_Z + 0.1, "z sınırları")
	denetle(aabb.end.y > Kule.SUR_H + 2.0 and aabb.end.y <= Kule.KULE_H + EPS, "kule yüksekliği")
	var u := _ucgenler(mesh)
	print("KULE üçgen ", u.size())
	denetle(u.size() > 300 and u.size() <= 2500, "mobil üçgen bütçesi (%d)" % u.size())
	var ters := 0
	var bozuk := 0
	for t: Array in u:
		var c: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
		if c.length() < 1e-7:
			bozuk += 1
		elif c.dot(t[3]) >= 0.0:
			ters += 1
	denetle(ters == 0, "bütün üçgenler saat yönünde (%d ters)" % ters)
	denetle(bozuk == 0, "dejenere üçgen yok (%d)" % bozuk)
	# Koridor: rampa üstünde 2.2 m, platform üstünde 2.3 m boşluk; hiçbir üçgen kesmez.
	var kesen := 0
	for x: float in [-1.15, -0.8, -0.4, 0.0, 0.4, 0.8, 1.15]:
		for zi in 27:
			var z := -1.25 + zi * 0.3
			var y0 := Kule.rampa_y(z) + 0.1
			var a := Vector3(x, y0, z)
			var b := Vector3(x, y0 + (2.3 if z <= 0.0 else 2.2), z)
			for t: Array in u:
				if Geometry3D.segment_intersects_triangle(a, b, t[0], t[1], t[2]) != null:
					kesen += 1
					printerr("koridoru kesen üçgen x=%.2f z=%.2f" % [x, z])
					break
	denetle(kesen == 0, "iç koridor açık")
	# Rampa görseli çarpışma yüzeyiyle örtüşür (çıtalar en çok 0.06 m üstte).
	var sapma := 0.0
	for x: float in [-1.1, -0.5, 0.05, 0.5, 1.1]:
		for zi in 13:
			var z := 0.25 + zi * 0.5
			var ry := Kule.rampa_y(z)
			var en := -INF
			for t: Array in u:
				var h = Geometry3D.segment_intersects_triangle(Vector3(x, ry + 1.0, z), Vector3(x, ry - 1.0, z), t[0], t[1], t[2])
				if h != null and h.y > en:
					en = h.y
			sapma = maxf(sapma, absf(en - ry) if en > -INF else 99.0)
	denetle(sapma <= 0.11, "rampa görseli yüzeyde (en büyük sapma %.3f)" % sapma)
	# Tekerlekler: zemine değen alt noktalar her iki yanda
	var teker := {-1: 0, 1: 0}
	for t: Array in u:
		for p: Vector3 in [t[0], t[1], t[2]]:
			if p.y < 0.02 and absf(p.x) > 1.6:
				teker[int(signf(p.x))] += 1
	denetle(teker[-1] > 0 and teker[1] > 0, "iki yanda tekerlek zemine değer")
	# Çarpışma kutuları
	var g := k.get_node_or_null("Carpisma") as StaticBody3D
	denetle(g != null, "Carpisma StaticBody3D")
	if g != null:
		denetle(g.get_child_count() == 4, "4 çarpışma şekli")
		for ad in ["Rampa", "Platform", "SiperSol", "SiperSag"]:
			denetle(g.get_node_or_null(ad) is CollisionShape3D, "%s şekli" % ad)
		var rs := (g.get_node("Rampa") as CollisionShape3D).shape as BoxShape3D
		denetle(is_equal_approx(rs.size.x, Kule.RAMPA_GENISLIK), "rampa genişliği 2.4")
	denetle(k.get_meta("rampa_alt") == Vector3(0, 0, 6.5) and k.get_meta("rampa_ust") == Vector3(0, 5, 0), "rampa uç meta verileri")
	denetle(is_equal_approx(Kule.rampa_y(6.5), 0.0) and is_equal_approx(Kule.rampa_y(0.0), 5.0), "rampa_y uçları")
	denetle(Kule.egim() < deg_to_rad(45.0), "eğim 45° altında")
	k.free()

# ---------------------------------------------------------------- fizik

func _isin(uz: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, haric: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 0xFFFFFFFF, haric)
	return uz.intersect_ray(q)

func _fizik() -> void:
	var dunya := Node3D.new()
	add_child(dunya)
	# Zemin
	var zemin := StaticBody3D.new()
	var zs := CollisionShape3D.new()
	var zb := BoxShape3D.new()
	zb.size = Vector3(40, 1, 40)
	zs.shape = zb
	zs.position = Vector3(0, -0.5, 0)
	zemin.add_child(zs)
	dunya.add_child(zemin)
	# Sur benzeri: z < 0, üstü y = 5
	var sur := StaticBody3D.new()
	var ss := CollisionShape3D.new()
	var sb := BoxShape3D.new()
	sb.size = Vector3(20, 5, 4)
	ss.shape = sb
	ss.position = Vector3(0, 2.5, -2.0)
	sur.add_child(ss)
	dunya.add_child(sur)
	# Kule dünyada kaydırılmış ve döndürülmüş de doğru çalışmalı; önce yerel konumda.
	var k: Node3D = Kule.kur()
	dunya.add_child(k)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var uz := k.get_world_3d().direct_space_state
	var en_sapma := 0.0
	var normal_ok := true
	var bek_n := Vector3(0, cos(Kule.egim()), sin(Kule.egim()))
	for x: float in [-1.15, -0.6, 0.0, 0.6, 1.15]:
		for zi in 14:
			var z := 0.1 + zi * 0.48
			var h := _isin(uz, Vector3(x, 9, z), Vector3(x, -1, z))
			if h.is_empty():
				en_sapma = 99.0
				continue
			en_sapma = maxf(en_sapma, absf(h.position.y - Kule.rampa_y(z)))
			if h.normal.distance_to(bek_n) > 0.01:
				normal_ok = false
	denetle(en_sapma < 0.005, "ışın rampa yüzeyine oturur (sapma %.4f)" % en_sapma)
	denetle(normal_ok, "rampa normali eğime uygun")
	var alt := _isin(uz, Vector3(0, 3, 6.45), Vector3(0, -1, 6.45))
	denetle(not alt.is_empty() and absf(alt.position.y - Kule.rampa_y(6.45)) < 0.01, "giriş zemin hizasında")
	for z: float in [-0.2, -0.65, -1.2]:
		var p := _isin(uz, Vector3(0.9, 9, z), Vector3(0.9, 4, z), [sur.get_rid()])
		denetle(not p.is_empty() and absf(p.position.y - 5.0) < 0.005, "platform y=5 (z=%.2f)" % z)
	for taraf: float in [-1.0, 1.0]:
		var s := _isin(uz, Vector3(taraf * 1.25, 9, 3.25), Vector3(taraf * 1.25, -1, 3.25))
		denetle(not s.is_empty() and s.position.y > Kule.rampa_y(3.25) + 1.0, "siper rampadan 1.1 m yüksek (%s)" % taraf)
		var d := _isin(uz, Vector3(taraf * 1.5, 9, 3.25), Vector3(taraf * 1.5, 0.05, 3.25))
		denetle(d.is_empty(), "koridor dışı engel yok (%s)" % taraf)
	# Tırmanış: asker gibi kapsül (r 0.35, h 1.8), yerçekimi 20, hız 3.5.
	var kb := _kapsul(dunya, Vector3(0, 0.95, 9.0))
	var t := await _yuru(kb, Vector3(0, 0, -1), 3.5, 8.0, func(): return kb.global_position.z < -1.5)
	var ayak := kb.global_position.y - 0.9
	print("TIRMANIŞ %.2f sn · ayak y=%.2f z=%.2f" % [t, ayak, kb.global_position.z])
	denetle(t < 6.0, "rampadan 6 sn içinde sura çıkar")
	denetle(absf(ayak - 5.0) < 0.1 and kb.is_on_floor(), "sur üstünde ayakta")
	denetle(absf(kb.global_position.x) < 0.05, "tırmanışta yana kaymaz")
	# İniş
	t = await _yuru(kb, Vector3(0, 0, 1), 3.5, 8.0, func(): return kb.global_position.z > 8.0)
	denetle(t < 6.0 and absf(kb.global_position.y - 0.9) < 0.1, "rampadan zemine iner")
	kb.queue_free()
	# Yan siper: rampanın ortasında yana itilen kapsül düşmez.
	for taraf: float in [-1.0, 1.0]:
		var yb := _kapsul(dunya, Vector3(0, Kule.rampa_y(3.25) + 1.0, 3.25))
		await _yuru(yb, Vector3(taraf, 0, 0), 4.0, 2.0, func(): return false)
		var x := yb.global_position.x
		denetle(absf(x) <= Kule.RAMPA_GENISLIK * 0.5 - 0.3, "siper tutar (%s) x=%.2f" % [taraf, x])
		denetle(yb.global_position.y > 1.5, "rampadan düşmez (%s)" % taraf)
		yb.queue_free()
	# Döndürülmüş ve taşınmış kule: dünya dönüşümü çarpışmaya uygulanır.
	k.queue_free()
	sur.queue_free()
	var k2: Node3D = Kule.kur()
	k2.position = Vector3(13, 0, -25)
	k2.rotation.y = PI * 0.5
	dunya.add_child(k2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var yerel := Vector3(0, 9, 3.25)
	var h2 := _isin(uz, k2.transform * yerel, k2.transform * Vector3(0, -1, 3.25))
	denetle(not h2.is_empty() and absf(h2.position.y - Kule.rampa_y(3.25)) < 0.005, "taşınmış kulede rampa")
	dunya.queue_free()
	await get_tree().physics_frame

func _kapsul(ust: Node3D, p: Vector3) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.35
	c.height = 1.8
	cs.shape = c
	b.add_child(cs)
	ust.add_child(b)
	b.global_position = p
	return b

func _yuru(b: CharacterBody3D, yon: Vector3, hiz: float, azami: float, bitti: Callable) -> float:
	var t := 0.0
	var dt := 1.0 / Engine.physics_ticks_per_second
	while t < azami:
		await get_tree().physics_frame
		if not b.is_on_floor():
			b.velocity.y -= 20.0 * dt
		else:
			b.velocity.y = -0.5
		b.velocity.x = yon.x * hiz
		b.velocity.z = yon.z * hiz
		b.move_and_slide()
		t += dt
		if bitti.call():
			break
	return t

# ---------------------------------------------------------------- görüntü

func _cekim(yol: String) -> void:
	var aci := "yan"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aci="):
			aci = a.substr(6)
	var kok := Node3D.new()
	add_child(kok)
	var ortam := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.62)
	ortam.environment = env
	kok.add_child(ortam)
	var gunes := DirectionalLight3D.new()
	gunes.rotation = Vector3(deg_to_rad(-50), deg_to_rad(35), 0)
	gunes.shadow_enabled = true
	kok.add_child(gunes)
	var zm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	zm.mesh = pm
	var zmat := StandardMaterial3D.new()
	zmat.albedo_color = Color(0.42, 0.5, 0.3)
	zm.material_override = zmat
	kok.add_child(zm)
	var sm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(16, 5, 4)
	sm.mesh = bm
	sm.position = Vector3(0, 2.5, -2)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.74, 0.72, 0.68)
	sm.material_override = smat
	kok.add_child(sm)
	kok.add_child(Kule.kur())
	# Ölçek için kapsül askerler rampada
	var am := CapsuleMesh.new()
	am.radius = 0.35
	am.height = 1.8
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.7, 0.15, 0.12)
	for z: float in [5.0, 2.8, 0.7, -0.7]:
		var a := MeshInstance3D.new()
		a.mesh = am
		a.material_override = amat
		a.position = Vector3(0.3 if z > 2 else -0.3, Kule.rampa_y(z) + 0.9, z)
		kok.add_child(a)
	var kam := Camera3D.new()
	kam.fov = 55
	kok.add_child(kam)
	match aci:
		"arka":
			kam.look_at_from_position(Vector3(2.5, 4.0, 15.0), Vector3(0, 3.0, 2.0))
		"ust":
			kam.look_at_from_position(Vector3(9.0, 14.0, 11.0), Vector3(0, 3.0, 2.0))
		_:
			kam.look_at_from_position(Vector3(13.0, 5.5, 7.5), Vector3(0, 3.2, 2.5))
	kam.current = true
	for i in 8:
		await get_tree().process_frame
	var im := get_viewport().get_texture().get_image()
	im.save_png(yol)
	print("KULE ÇEKİM ", yol, " ", im.get_size())
	get_tree().quit()
