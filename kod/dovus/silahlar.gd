class_name Silahlar
## Kılıç, kalkan ve yayı koddan üretir (Mixamo karakterleri silahsız gelir).

static var _malzemeler := {}
## Birleştirilmiş silah ağları (anahtar -> ArrayMesh). Her silah tek ağ, en fazla iki
## yüzey (metal / metal olmayan): telefonda çizim çağrısı sayısını çok azaltır.
static var _aglar := {}
static var _birlesik_malzeme := {}

## Parçalardan oluşan silah düğümünü tek bir ağa çevirir (renkler köşe rengi olur).
static func _birlestir(n: Node3D, anahtar: String) -> Node3D:
	var ad := n.name
	if not _aglar.has(anahtar):
		var gruplar := [[], []]  # 0: metal olmayan, 1: metal
		for c in n.get_children():
			if c is MeshInstance3D:
				var m := (c as MeshInstance3D).material_override as StandardMaterial3D
				gruplar[1 if m.metallic > 0.5 else 0].append(c)
		var am := ArrayMesh.new()
		for g in 2:
			if gruplar[g].is_empty():
				continue
			var kv := PackedVector3Array()
			var nv := PackedVector3Array()
			var rv := PackedColorArray()
			var iv := PackedInt32Array()
			var puruz := 0.0
			for mi: MeshInstance3D in gruplar[g]:
				var mat := mi.material_override as StandardMaterial3D
				puruz += mat.roughness
				var dz := mi.transform
				for yi in mi.mesh.get_surface_count():
					var a := mi.mesh.surface_get_arrays(yi)
					var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
					var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
					var kr: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
					var bas := kv.size()
					for i in v.size():
						kv.append(dz * v[i])
						nv.append((dz.basis * nr[i]).normalized() if i < nr.size() else Vector3.UP)
						rv.append(kr[i] * mat.albedo_color if i < kr.size() else mat.albedo_color)
					var ix = a[Mesh.ARRAY_INDEX]
					if ix == null or (ix as PackedInt32Array).is_empty():
						for i in v.size():
							iv.append(bas + i)
					else:
						for i in ix:
							iv.append(bas + i)
			var dizi := []
			dizi.resize(Mesh.ARRAY_MAX)
			dizi[Mesh.ARRAY_VERTEX] = kv
			dizi[Mesh.ARRAY_NORMAL] = nv
			dizi[Mesh.ARRAY_COLOR] = rv
			dizi[Mesh.ARRAY_INDEX] = iv
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi)
			am.surface_set_material(am.get_surface_count() - 1, _birlesik(g == 1, puruz / gruplar[g].size(), anahtar))
		_aglar[anahtar] = am
	n.free()
	return _ornek(ad, anahtar)

static func _ornek(ad: StringName, anahtar: String) -> Node3D:
	var yeni := Node3D.new()
	yeni.name = ad
	var tek := MeshInstance3D.new()
	tek.mesh = _aglar[anahtar]
	if anahtar == "ok":
		tek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yeni.add_child(tek)
	return yeni

const Kaplama := preload("res://kod/oyun/kaplama.gd")
## Metal parçalar dövme demir, tabard ve pelerin keten, kalanı deri dokusu alır; renk köşeden gelir.
static func _birlesik(metal: bool, puruz: float, anahtar := "") -> StandardMaterial3D:
	var tur := "demir" if metal else ("keten" if anahtar.begins_with("tabard") or anahtar.begins_with("pelerin") else "deri")
	var k := "%s_%.1f" % [tur, puruz]
	if not _birlesik_malzeme.has(k):
		var m: StandardMaterial3D = Kaplama.malzeme(tur, true, {"demir": 2.2, "keten": 2.5, "deri": 2.5}[tur]).duplicate()
		m.uv1_world_triplanar = false  # silahla birlikte dönen yerel eksen
		m.albedo_color = Kaplama.carpan(tur, 0.15)
		if tur == "deri":  # renksiz desen: koyu mavi ve yeşil boyalar kaymasın
			m.albedo_texture = load("res://dokular/cevre/deri/deri_gri.png")
			m.albedo_color = Color(3.6, 3.6, 3.6).linear_to_srgb()
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.roughness_texture = null  # küçük parçada görünmez, okuma tasarrufu
		m.normal_scale = 0.6
		m.roughness = puruz
		m.metallic = 0.85 if metal else 0.0
		_birlesik_malzeme[k] = m
	return _birlesik_malzeme[k]

static func malzeme(renk: Color, puruz := 0.85, metal := 0.0) -> StandardMaterial3D:
	var anahtar := "%s_%.2f_%.2f" % [renk.to_html(), puruz, metal]
	if not _malzemeler.has(anahtar):
		var m := StandardMaterial3D.new()
		m.albedo_color = renk
		m.roughness = puruz
		m.metallic = metal
		_malzemeler[anahtar] = m
	return _malzemeler[anahtar]

static func _parca(mesh: Mesh, m: Material, konum := Vector3.ZERO, aci := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = konum
	mi.rotation_degrees = aci
	return mi

static func topuz() -> Node3D:
	if _aglar.has("topuz"):
		return _ornek("Topuz", "topuz")
	var n := Node3D.new()
	n.name = "Topuz"
	var celik := malzeme(Color("8995a0"), 0.32, 0.85)
	var sap := CylinderMesh.new()
	sap.top_radius = 0.024
	sap.bottom_radius = 0.021
	sap.height = 0.76
	sap.radial_segments = 10
	n.add_child(_parca(sap, malzeme(Color("583724")), Vector3.UP * 0.26))
	var kanat := BoxMesh.new()
	kanat.size = Vector3(0.17, 0.15, 0.024)
	for i in 3:
		n.add_child(_parca(kanat, celik, Vector3.UP * 0.56, Vector3(0, i * 60, 0)))
	var halka := CylinderMesh.new()
	halka.top_radius = 0.044
	halka.bottom_radius = 0.035
	halka.height = 0.025
	halka.radial_segments = 12
	for y in [-0.11, 0.47, 0.64]:
		n.add_child(_parca(halka, malzeme(Color("bf9554"), 0.4, 0.8), Vector3.UP * y))
	return _birlestir(n, "topuz")

static func kilic(iki_elli := false) -> Node3D:
	var anahtar := "kilic_%s" % iki_elli
	if _aglar.has(anahtar):
		return _ornek("Kilic", anahtar)
	var n := Node3D.new()
	n.name = "Kilic"
	var boy := 1.15 if iki_elli else 0.82
	var celik := malzeme(Color("d0d5dc"), 0.22, 0.95)
	var pirinc := malzeme(Color("8a7347"), 0.4, 0.8)
	var bicak := BoxMesh.new(); bicak.size = Vector3(0.048, boy, 0.008)
	n.add_child(_parca(bicak, celik, Vector3(0, 0.09 + boy * 0.5, 0)))
	# uç
	var uc := PrismMesh.new(); uc.size = Vector3(0.048, 0.07, 0.008)
	n.add_child(_parca(uc, celik, Vector3(0, 0.09 + boy + 0.035, 0)))
	var balcak := BoxMesh.new(); balcak.size = Vector3(0.3 if iki_elli else 0.22, 0.025, 0.035)
	n.add_child(_parca(balcak, pirinc, Vector3(0, 0.08, 0)))
	var kabza := CylinderMesh.new(); kabza.top_radius = 0.016; kabza.bottom_radius = 0.017
	kabza.height = 0.3 if iki_elli else 0.16
	n.add_child(_parca(kabza, malzeme(Color("3a2616")), Vector3(0, -0.07 if iki_elli else 0.0, 0)))
	var topuz := SphereMesh.new(); topuz.radius = 0.028; topuz.height = 0.056
	n.add_child(_parca(topuz, pirinc, Vector3(0, -0.23 if iki_elli else -0.09, 0)))
	return _birlestir(n, anahtar)

static func kalkan(renk: Color, arma_rengi := Color("e8dcc0"), uzun := false) -> Node3D:
	var anahtar := "kalkan_%s_%s_%s" % [renk.to_html(), arma_rengi.to_html(), uzun]
	if _aglar.has(anahtar):
		return _ornek("Kalkan", anahtar)
	var n := Node3D.new()
	n.name = "Kalkan"
	if uzun:
		n.scale = Vector3(0.85, 1.35, 1.0)  # mızraklılar için uzun (badem) kalkan
	var yuz := CylinderMesh.new(); yuz.top_radius = 0.36; yuz.bottom_radius = 0.36; yuz.height = 0.035; yuz.radial_segments = 28
	n.add_child(_parca(yuz, malzeme(renk, 0.8), Vector3.ZERO, Vector3(90, 0, 0)))
	var kenar := TorusMesh.new(); kenar.inner_radius = 0.34; kenar.outer_radius = 0.38; kenar.rings = 28
	n.add_child(_parca(kenar, malzeme(Color("6f6a62"), 0.45, 0.85), Vector3.ZERO, Vector3(90, 0, 0)))
	var gobek := SphereMesh.new(); gobek.radius = 0.08; gobek.height = 0.08
	n.add_child(_parca(gobek, malzeme(Color("a59a82"), 0.35, 0.85), Vector3(0, 0, 0.02)))
	var serit := BoxMesh.new(); serit.size = Vector3(0.12, 0.68, 0.01)
	n.add_child(_parca(serit, malzeme(arma_rengi, 0.8), Vector3(0, 0, 0.019), Vector3(0, 0, 35)))
	return _birlestir(n, anahtar)

static func yay() -> Node3D:
	var anahtar := "yay"
	if _aglar.has(anahtar):
		return _ornek("Yay", anahtar)
	var n := Node3D.new()
	n.name = "Yay"
	var agac := malzeme(Color("6b4a2b"), 0.6)
	var parca_sayisi := 7
	var boy := 1.5
	for i in parca_sayisi:
		var t0 := float(i) / parca_sayisi - 0.5
		var t1 := float(i + 1) / parca_sayisi - 0.5
		var p0 := Vector3(-0.18 * (1.0 - pow(t0 * 2.0, 2)), t0 * boy, 0)
		var p1 := Vector3(-0.18 * (1.0 - pow(t1 * 2.0, 2)), t1 * boy, 0)
		var b := BoxMesh.new(); b.size = Vector3(0.03, p0.distance_to(p1) + 0.01, 0.025)
		var mi := _parca(b, agac, (p0 + p1) * 0.5)
		mi.rotation.z = -atan2(p1.x - p0.x, p1.y - p0.y)
		n.add_child(mi)
	var kiris := CylinderMesh.new(); kiris.top_radius = 0.003; kiris.bottom_radius = 0.003; kiris.height = boy
	n.add_child(_parca(kiris, malzeme(Color("ddd6c4"))))
	return _birlestir(n, anahtar)

## Ok: -Z yönüne bakar, ucu (0,0,-0.4)'te.
static func ok() -> Node3D:
	var anahtar := "ok"
	if _aglar.has(anahtar):
		return _ornek("Ok", anahtar)
	var n := Node3D.new()
	n.name = "Ok"
	var sap := CylinderMesh.new(); sap.top_radius = 0.006; sap.bottom_radius = 0.006; sap.height = 0.8; sap.radial_segments = 5; sap.rings = 1
	n.add_child(_parca(sap, malzeme(Color("b89a6a"), 0.7), Vector3.ZERO, Vector3(90, 0, 0)))
	var uc := CylinderMesh.new(); uc.top_radius = 0.0; uc.bottom_radius = 0.016; uc.height = 0.06; uc.radial_segments = 4; uc.rings = 1
	n.add_child(_parca(uc, malzeme(Color("5d5f63"), 0.4, 0.8), Vector3(0, 0, -0.43), Vector3(-90, 0, 0)))
	var tuy := BoxMesh.new(); tuy.size = Vector3(0.002, 0.035, 0.12)
	var beyaz := malzeme(Color("e8e2d4"), 0.9)
	n.add_child(_parca(tuy, beyaz, Vector3(0, 0, 0.33)))
	n.add_child(_parca(tuy, beyaz, Vector3(0, 0, 0.33), Vector3(0, 0, 90)))
	return _birlestir(n, anahtar)

## Savaş baltası: kısa sap, tek ağızlı demir baş. +Y sap boyunca.
static func balta() -> Node3D:
	var anahtar := "balta"
	if _aglar.has(anahtar):
		return _ornek("Balta", anahtar)
	var n := Node3D.new()
	n.name = "Balta"
	var sap := CylinderMesh.new(); sap.top_radius = 0.018; sap.bottom_radius = 0.022; sap.height = 0.85; sap.radial_segments = 6; sap.rings = 1
	n.add_child(_parca(sap, malzeme(Color("5a3d22"), 0.8), Vector3(0, 0.25, 0)))
	var demir := malzeme(Color("8d9096"), 0.35, 0.9)
	# Ağız: sapın tepesinde öne uzanan yamuk
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0.012
	var on := [Vector3(0, -0.05, 0), Vector3(0.2, -0.11, 0), Vector3(0.22, 0.13, 0), Vector3(0, 0.06, 0)]
	for yuz in [k, -k]:
		var d: Array = []
		for p in on:
			d.append(p + Vector3(0, 0, yuz))
		var idx := [0, 1, 2, 0, 2, 3] if yuz > 0 else [0, 2, 1, 0, 3, 2]
		for i in idx:
			st.set_normal(Vector3(0, 0, signf(yuz)))
			st.add_vertex(d[i])
	for i in 4:
		var a: Vector3 = on[i]
		var b: Vector3 = on[(i + 1) % 4]
		var nrm := (b - a).cross(Vector3(0, 0, 1)).normalized()
		for v in [a + Vector3(0, 0, k), b + Vector3(0, 0, k), b - Vector3(0, 0, k), a + Vector3(0, 0, k), b - Vector3(0, 0, k), a - Vector3(0, 0, k)]:
			st.set_normal(nrm)
			st.add_vertex(v)
	n.add_child(_parca(st.commit(), demir, Vector3(0, 0.6, 0)))
	var halka := CylinderMesh.new(); halka.top_radius = 0.03; halka.bottom_radius = 0.03; halka.height = 0.09; halka.radial_segments = 8; halka.rings = 1
	n.add_child(_parca(halka, demir, Vector3(0, 0.6, 0)))
	return _birlestir(n, anahtar)

## Mızrak: uzun sap, yaprak biçimli uç. Elden öne doğru uzar.
static func mizrak() -> Node3D:
	var anahtar := "mizrak"
	if _aglar.has(anahtar):
		return _ornek("Mizrak", anahtar)
	var n := Node3D.new()
	n.name = "Mizrak"
	var boy := 2.3
	var sap := CylinderMesh.new(); sap.top_radius = 0.016; sap.bottom_radius = 0.02; sap.height = boy; sap.radial_segments = 6; sap.rings = 1
	n.add_child(_parca(sap, malzeme(Color("6b4a2b"), 0.8), Vector3(0, boy * 0.5 - 0.7, 0)))
	var uc := CylinderMesh.new(); uc.top_radius = 0.0; uc.bottom_radius = 0.035; uc.height = 0.28; uc.radial_segments = 4; uc.rings = 1
	n.add_child(_parca(uc, malzeme(Color("9aa0a8"), 0.3, 0.9), Vector3(0, boy - 0.7 + 0.14, 0)))
	return _birlestir(n, anahtar)

static func menzilli(tur: String) -> Node3D:
	if tur == "firlatma_baltasi":
		return balta()
	if tur == "cirit":
		var cirit := mizrak()
		cirit.scale = Vector3(0.9, 0.67, 0.9)
		return cirit
	var y := yay()
	if tur.ends_with("arbalet"):
		var govde := Node3D.new()
		var kundak := BoxMesh.new()
		kundak.size = Vector3(0.08, 0.09, 0.78)
		govde.add_child(_parca(kundak, malzeme(Color("72452b")), Vector3(0, 0, -0.12)))
		y.rotation_degrees = Vector3(0, -90, 90)
		y.scale *= 0.64 if tur == "agir_arbalet" else 0.49
		y.position.z = -0.33
		govde.add_child(y)
		return govde
	y.scale *= float({"kisa_yay": 0.78, "uzun_yay": 1.18, "av_yayi": 0.88, "savas_yayi": 1.09}.get(tur, 1.0))
	return y
