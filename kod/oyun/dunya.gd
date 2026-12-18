class_name Dunya
extends Node3D
## Gökyüzü, ışık, zemin ve dekoru (ağaçlar, kayalar, kamplar) koddan kurar.

var rng := RandomNumberGenerator.new()
var ortam: Environment
var gunes: DirectionalLight3D

func kur(tohum: int) -> void:
	rng.seed = tohum
	_ortam()
	_zemin()
	_agaclar()
	_kayalar()
	_kamp(Vector3(0, 0, 32), Savas.MAVI)
	_kamp(Vector3(0, 0, -32), Savas.KIRMIZI)
	_tepeler()

func _ortam() -> void:
	var we := WorldEnvironment.new()
	ortam = Environment.new()
	var gok := Sky.new()
	var gm := ProceduralSkyMaterial.new()
	gm.sky_top_color = Color("4a74b0")
	gm.sky_horizon_color = Color("c3cfd8")
	gm.ground_horizon_color = Color("a7ae9c")
	gm.ground_bottom_color = Color("4d5940")
	gm.sun_angle_max = 18
	gok.sky_material = gm
	ortam.background_mode = Environment.BG_SKY
	ortam.sky = gok
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ortam.ambient_light_energy = 1.0
	ortam.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ortam.tonemap_exposure = 1.0
	ortam.glow_enabled = true
	ortam.glow_intensity = 0.3
	ortam.fog_enabled = true
	ortam.fog_light_color = Color("b9c4cc")
	ortam.fog_density = 0.0055
	ortam.fog_sky_affect = 0.2
	ortam.adjustment_enabled = true
	ortam.adjustment_saturation = 0.95
	ortam.adjustment_contrast = 1.08
	if OS.has_feature("web"):
		# Web'deki basit render (Compatibility) daha soluk görünür; renkleri biraz canlandır.
		ortam.fog_density = 0.003
		ortam.ambient_light_energy = 0.6
		ortam.tonemap_exposure = 0.85
		ortam.adjustment_saturation = 1.2
		ortam.adjustment_contrast = 1.18
	we.environment = ortam
	add_child(we)

	gunes = DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-40, 150, 0)
	gunes.light_color = Color("fff0d8")
	gunes.light_energy = 1.3
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = 40
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(gunes)

func _m(renk: Color, puruz := 0.95) -> StandardMaterial3D:
	return Silahlar.malzeme(renk, puruz)

func _zemin() -> void:
	var gurultu := FastNoiseLite.new()
	gurultu.frequency = 0.018
	gurultu.fractal_octaves = 5
	var renk := Gradient.new()
	renk.set_color(0, Color("3b4a22"))
	renk.set_color(1, Color("6d6440"))
	renk.add_point(0.5, Color("53632c"))
	renk.add_point(0.75, Color("6f6a45"))
	var doku := NoiseTexture2D.new()
	doku.width = 1024; doku.height = 1024; doku.seamless = true
	doku.noise = gurultu
	doku.color_ramp = renk
	var ince := FastNoiseLite.new()
	ince.frequency = 0.25
	var normal := NoiseTexture2D.new()
	normal.width = 512; normal.height = 512; normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 5
	normal.noise = ince
	var m := StandardMaterial3D.new()
	m.albedo_texture = doku
	m.normal_enabled = true
	m.normal_texture = normal
	m.normal_scale = 0.7
	m.roughness = 1.0
	m.uv1_scale = Vector3(16, 16, 16)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var zemin := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(400, 400)
	mi.mesh = pm
	mi.material_override = m
	zemin.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	zemin.add_child(cs)
	add_child(zemin)

func _halka(en_az: float, en_cok: float) -> Vector3:
	var a := rng.randf() * TAU
	var r := sqrt(rng.randf_range(en_az * en_az, en_cok * en_cok))
	return Vector3(cos(a) * r, 0, sin(a) * r)

func _agaclar() -> void:
	# Ağaç parçaları MultiMesh ile çizilir: yüzlerce ağaç, birkaç çizim çağrısı.
	var govde := CylinderMesh.new(); govde.top_radius = 0.14; govde.bottom_radius = 0.24; govde.height = 1.0; govde.radial_segments = 6
	var koni := CylinderMesh.new(); koni.top_radius = 0.0; koni.bottom_radius = 1.0; koni.height = 1.0; koni.radial_segments = 8
	var yuvarlak := SphereMesh.new(); yuvarlak.radius = 1.0; yuvarlak.height = 1.6; yuvarlak.radial_segments = 9; yuvarlak.rings = 6
	var govdeler: Array[Transform3D] = []
	var koniler: Array[Transform3D] = []
	var yuvarlaklar: Array[Transform3D] = []
	for i in 220:
		var p := _halka(30, 140)
		var s := rng.randf_range(0.9, 1.7)
		var donus := Basis(Vector3.UP, rng.randf() * TAU)
		govdeler.append(Transform3D(donus.scaled(Vector3(s, 2.6 * s, s)), p + Vector3(0, 1.3 * s, 0)))
		if rng.randf() < 0.6:
			for k in 4:
				var gen := (2.1 - k * 0.42) * s
				koniler.append(Transform3D(donus.rotated(Vector3.UP, k * 0.7).scaled(Vector3(gen, 2.0 * s, gen)), p + Vector3(0, (2.4 + k * 1.15) * s, 0)))
		else:
			yuvarlaklar.append(Transform3D(donus.scaled(Vector3(2.0, 1.7, 2.0) * s), p + Vector3(0, 3.6 * s, 0)))
			yuvarlaklar.append(Transform3D(donus.scaled(Vector3(1.4, 1.2, 1.4) * s), p + Vector3(0.9 * s, 3.0 * s, 0.4 * s)))
	_coklu(govde, _m(Color("4a3624")), govdeler)
	_coklu(koni, _m(Color("22382a")), koniler)
	_coklu(yuvarlak, _m(Color("3b5226")), yuvarlaklar)

func _coklu(mesh: Mesh, m: Material, donusumler: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = donusumler.size()
	for i in donusumler.size():
		mm.set_instance_transform(i, donusumler[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	add_child(mmi)

func _kayalar() -> void:
	var kaya := SphereMesh.new(); kaya.radius = 1.0; kaya.height = 1.3; kaya.radial_segments = 7; kaya.rings = 4
	var d: Array[Transform3D] = []
	for i in 60:
		var s := rng.randf_range(0.4, 2.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.3, 0.75, 1.0) * s)
		d.append(Transform3D(b, _halka(18, 110) + Vector3(0, s * 0.15, 0)))
	_coklu(kaya, _m(Color("807d75"), 0.85), d)

func _kutu(boyut: Vector3, konum: Vector3, m: Material, aci := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = boyut
	mi.mesh = bm
	mi.material_override = m
	mi.position = konum
	mi.rotation_degrees = aci
	add_child(mi)

func _kamp(merkez: Vector3, renk: Color) -> void:
	var bez := _m(Color("cfc4a4"))
	var takim := _m(renk.darkened(0.15))
	var agac := _m(Color("5a3f27"))
	var yon := signf(merkez.z)
	for i in range(-3, 4):
		var cadir := MeshInstance3D.new()
		var pm := PrismMesh.new(); pm.size = Vector3(3.2, 2.6, 4.2)
		cadir.mesh = pm
		cadir.material_override = bez if i % 2 == 0 else takim
		cadir.position = merkez + Vector3(i * 6.5 + rng.randf_range(-1, 1), 1.3, absf(i) * 1.6 * yon)
		cadir.rotation.y = rng.randf_range(-0.2, 0.2)
		add_child(cadir)
		_kutu(Vector3(0.08, 3.8, 0.08), cadir.position + Vector3(0, 0.6, 0), agac)
		_kutu(Vector3(0.8, 0.5, 0.03), cadir.position + Vector3(0.42, 2.2, 0), takim)
	for i in [-1, 1]:
		var p: Vector3 = merkez + Vector3(i * 11, 0, -yon * 9)
		_kutu(Vector3(0.15, 6, 0.15), p + Vector3(0, 3, 0), agac)
		_kutu(Vector3(1.5, 2.6, 0.05), p + Vector3(0.78, 4.5, 0), takim)
	for i in range(-7, 8):
		var p: Vector3 = merkez + Vector3(i * 2.4, 0.6, -yon * 6.5)
		_kutu(Vector3(0.14, 1.2, 0.14), p, agac)
		if i < 7:
			_kutu(Vector3(2.4, 0.1, 0.07), p + Vector3(1.2, 0.25, 0), agac)

func _tepeler() -> void:
	var kure := SphereMesh.new(); kure.radius = 1.0; kure.height = 2.0; kure.radial_segments = 16; kure.rings = 8
	var d: Array[Transform3D] = []
	for i in 22:
		var a := i / 22.0 * TAU + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(165, 200)
		var h := rng.randf_range(18, 45)
		var w := rng.randf_range(45, 85)
		d.append(Transform3D(Basis().scaled(Vector3(w, h, w)), Vector3(cos(a) * r, -h * 0.35, sin(a) * r)))
	_coklu(kure, _m(Color("4f5f3e")), d)
