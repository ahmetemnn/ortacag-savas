class_name Efekt
## Kısa ömürlü parçacık efektleri: isabette kan, blokta kıvılcım.
## CPUParticles3D kullanılır (web / Compatibility render ile uyumlu).

static var kok: Node3D
static var _kan_mesh: QuadMesh
static var _kivilcim_mesh: QuadMesh

static func _malzeme(renk: Color, parlak := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = renk
	m.albedo_texture = _daire_parlak() if parlak else _daire()
	m.disable_fog = true  # sis saydam kenarları da boyar: parçacık kare görünürdü
	if parlak:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static var _daire_doku: GradientTexture2D

## Yumuşak kenarlı yuvarlak doku: parçacıklar kare görünmesin.
static func _daire() -> GradientTexture2D:
	if _daire_doku == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.55, Color(1, 1, 1, 0.9))
		_daire_doku = GradientTexture2D.new()
		_daire_doku.gradient = g
		_daire_doku.fill = GradientTexture2D.FILL_RADIAL
		_daire_doku.fill_from = Vector2(0.5, 0.5)
		_daire_doku.fill_to = Vector2(0.5, 0.0)
		_daire_doku.width = 32
		_daire_doku.height = 32
	return _daire_doku

static var _parlak_doku: GradientTexture2D

## Toplamalı (ışıklı) parçacıklar için: kenarda renk de sıfıra iner, böylece
## bazı sürücüler alfa'yı yok saysa bile kare görünmez.
static func _daire_parlak() -> GradientTexture2D:
	if _parlak_doku == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.4, Color(0.75, 0.75, 0.75, 0.75))
		_parlak_doku = GradientTexture2D.new()
		_parlak_doku.gradient = g
		_parlak_doku.fill = GradientTexture2D.FILL_RADIAL
		_parlak_doku.fill_from = Vector2(0.5, 0.5)
		_parlak_doku.fill_to = Vector2(0.5, 0.0)
		_parlak_doku.width = 32
		_parlak_doku.height = 32
	return _parlak_doku

static func _parcacik(konum: Vector3, sayi: int, mesh: Mesh, omur: float) -> CPUParticles3D:
	if kok == null or not is_instance_valid(kok):
		return null
	if Ayarlar.telefon():
		sayi = maxi(3, sayi / 2)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = sayi
	p.lifetime = omur
	p.explosiveness = 0.95
	p.mesh = mesh
	p.local_coords = false
	kok.add_child(p)
	p.global_position = konum
	p.finished.connect(p.queue_free)
	return p

## İsabette kan sıçraması; yon = darbenin geliş yönü.
static func kan(konum: Vector3, yon: Vector3, olcek := 1.0) -> void:
	if not Ayarlar.kan_efekti or olcek <= 0.0:
		return
	if _kan_mesh == null:
		_kan_mesh = QuadMesh.new()
		_kan_mesh.size = Vector2(0.06, 0.06)
		_kan_mesh.material = _malzeme(Color(0.45, 0.02, 0.02, 0.95))
	var p := _parcacik(konum, maxi(1, int(18 * olcek)), _kan_mesh, 0.7)
	if p == null:
		return
	var d := yon
	d.y = 0
	d = (d.normalized() + Vector3.UP * 0.5).normalized()
	p.direction = d
	p.spread = 40.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.03, 0.03, 1.0))
	g.set_color(1, Color(0.3, 0.0, 0.0, 0.0))
	p.color_ramp = g
	p.add_to_group("darbe_kan_efekti")
	p.emitting = true

## Çelik çeliğe / kalkana çarpınca kıvılcım.
static func kivilcim(konum: Vector3, olcek := 1.0) -> void:
	if not Ayarlar.kivilcim or olcek <= 0.0:
		return
	if _kivilcim_mesh == null:
		_kivilcim_mesh = QuadMesh.new()
		_kivilcim_mesh.size = Vector2(0.03, 0.03)
		_kivilcim_mesh.material = _malzeme(Color(1.0, 0.85, 0.45), true)
	var p := _parcacik(konum, maxi(1, int(16 * olcek)), _kivilcim_mesh, 0.35)
	if p == null:
		return
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -12.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	g.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
	p.color_ramp = g
	p.add_to_group("darbe_kivilcim")
	p.emitting = true

## Kırılan kalkanın tahta parçaları.
static var _kiymik_mesh: BoxMesh
static func kiymik(konum: Vector3) -> void:
	if _kiymik_mesh == null:
		_kiymik_mesh = BoxMesh.new()
		_kiymik_mesh.size = Vector3(0.16, 0.05, 0.025)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.42, 0.29, 0.17)
		m.roughness = 0.9
		_kiymik_mesh.material = m
	var p := _parcacik(konum, 14, _kiymik_mesh, 0.9)
	if p == null:
		return
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -11.0, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.emitting = true

## Sürekli yanan kamp ateşi: alev, duman ve titreyen ışık.
static func ates(ebeveyn: Node3D, konum: Vector3) -> void:
	var alev_mesh := QuadMesh.new()
	alev_mesh.size = Vector2(0.45, 0.45)
	alev_mesh.material = _malzeme(Color(1.0, 0.55, 0.18), true)
	var alev := CPUParticles3D.new()
	alev.amount = 28
	alev.lifetime = 0.8
	alev.mesh = alev_mesh
	alev.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	alev.emission_sphere_radius = 0.25
	alev.direction = Vector3.UP
	alev.spread = 12.0
	alev.gravity = Vector3(0, 1.5, 0)
	alev.initial_velocity_min = 0.6
	alev.initial_velocity_max = 1.3
	alev.scale_amount_min = 0.6
	alev.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.8, 0.35, 1.0))
	g.set_color(1, Color(0.8, 0.15, 0.02, 0.0))
	alev.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6)); c.add_point(Vector2(0.3, 1.0)); c.add_point(Vector2(1, 0.1))
	alev.scale_amount_curve = c
	ebeveyn.add_child(alev)
	alev.position = konum

	var duman_mesh := QuadMesh.new()
	duman_mesh.size = Vector2(1.2, 1.2)
	var dm := _malzeme(Color(0.35, 0.33, 0.3, 0.35))
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	duman_mesh.material = dm
	var duman := CPUParticles3D.new()
	duman.amount = 14
	duman.lifetime = 4.5
	duman.mesh = duman_mesh
	duman.direction = Vector3.UP
	duman.spread = 10.0
	duman.gravity = Vector3(0.35, 0.5, 0)
	duman.initial_velocity_min = 0.8
	duman.initial_velocity_max = 1.4
	duman.scale_amount_min = 0.7
	duman.scale_amount_max = 1.6
	var gd := Gradient.new()
	gd.set_color(0, Color(0.4, 0.38, 0.35, 0.0))
	gd.add_point(0.15, Color(0.4, 0.38, 0.35, 0.4))
	gd.set_color(gd.get_point_count() - 1, Color(0.6, 0.6, 0.6, 0.0))
	duman.color_ramp = gd
	var cd := Curve.new()
	cd.add_point(Vector2(0, 0.4)); cd.add_point(Vector2(1, 2.2))
	duman.scale_amount_curve = cd
	ebeveyn.add_child(duman)
	duman.position = konum + Vector3(0, 0.9, 0)

	var isik := OmniLight3D.new()
	isik.light_color = Color(1.0, 0.6, 0.25)
	isik.light_energy = 1.6
	isik.omni_range = 7.0
	ebeveyn.add_child(isik)
	isik.position = konum + Vector3(0, 0.8, 0)
	var tw := isik.create_tween().set_loops()
	tw.tween_property(isik, "light_energy", 1.1, 0.13)
	tw.tween_property(isik, "light_energy", 1.8, 0.17)
	tw.tween_property(isik, "light_energy", 1.4, 0.11)

static var _toz_mesh: QuadMesh

## Dörtnala giden atın toynaklarından kalkan toz (atın altına eklenir, sürekli).
static func toz_bulutu(ebeveyn: Node3D) -> CPUParticles3D:
	if _toz_mesh == null:
		_toz_mesh = QuadMesh.new()
		_toz_mesh.size = Vector2(0.7, 0.7)
		var m := _malzeme(Color(0.62, 0.55, 0.42, 0.32))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_toz_mesh.material = m
	var p := CPUParticles3D.new()
	p.mesh = _toz_mesh
	p.amount = 14
	p.lifetime = 1.3
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.35, 0.05, 0.8)
	p.position = Vector3(0, 0.15, 0.2)
	p.direction = Vector3(0, 1, 0.6)
	p.spread = 35.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.15, 0)
	p.damping_min = 0.8
	p.damping_max = 1.5
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4)); c.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	p.emitting = false
	ebeveyn.add_child(p)
	return p

static var _gol_malzeme: StandardMaterial3D
static var _gol_mesh: QuadMesh

## Düzensiz kenarlı kan gölü dokusu (gürültüyle kesilmiş daire).
static func _gol_dokusu() -> ImageTexture:
	var n := 128
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var g := FastNoiseLite.new()
	g.seed = 7
	g.frequency = 0.06
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5, y - n * 0.5).length() / (n * 0.5)
			var e := d + g.get_noise_2d(x, y) * 0.45
			var a := clampf((0.8 - e) * 6.0, 0.0, 1.0)
			var koyu := 0.75 + 0.25 * clampf(1.0 - d, 0.0, 1.0)
			im.set_pixel(x, y, Color(koyu, koyu, koyu, a))
	return ImageTexture.create_from_image(im)

## Ölen askerin altında yavaşça yayılan kan gölü.
static func kan_golu(konum: Vector3) -> void:
	if not Ayarlar.kan_efekti or not is_instance_valid(kok) or Ayarlar.kalite == 0:
		return
	if _gol_mesh == null:
		_gol_malzeme = StandardMaterial3D.new()
		_gol_malzeme.albedo_texture = _gol_dokusu()
		_gol_malzeme.albedo_color = Color(0.22, 0.015, 0.015, 0.92)
		_gol_malzeme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_gol_malzeme.roughness = 0.15
		_gol_malzeme.metallic_specular = 0.7
		_gol_mesh = QuadMesh.new()
		_gol_mesh.size = Vector2(1.4, 1.4)
		_gol_mesh.orientation = PlaneMesh.FACE_Y
		_gol_mesh.material = _gol_malzeme
	var mi := MeshInstance3D.new()
	mi.mesh = _gol_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)
	mi.add_to_group("darbe_kan_efekti")
	mi.global_position = Dunya.zemine(Vector3(konum.x, 0.025, konum.z), 0.03) + Vector3(0, randf() * 0.01, 0)
	mi.rotation.y = randf() * TAU
	var son := randf_range(0.7, 1.2)
	mi.scale = Vector3.ONE * 0.1
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE * son, 6.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
