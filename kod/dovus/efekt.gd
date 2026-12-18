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
	m.albedo_texture = _daire()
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

static func _parcacik(konum: Vector3, sayi: int, mesh: Mesh, omur: float) -> CPUParticles3D:
	if kok == null or not is_instance_valid(kok):
		return null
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
	if _kan_mesh == null:
		_kan_mesh = QuadMesh.new()
		_kan_mesh.size = Vector2(0.06, 0.06)
		_kan_mesh.material = _malzeme(Color(0.45, 0.02, 0.02, 0.95))
	var p := _parcacik(konum, int(18 * olcek), _kan_mesh, 0.7)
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
	p.emitting = true

## Çelik çeliğe / kalkana çarpınca kıvılcım.
static func kivilcim(konum: Vector3, olcek := 1.0) -> void:
	if _kivilcim_mesh == null:
		_kivilcim_mesh = QuadMesh.new()
		_kivilcim_mesh.size = Vector2(0.03, 0.03)
		_kivilcim_mesh.material = _malzeme(Color(1.0, 0.85, 0.45), true)
	var p := _parcacik(konum, int(16 * olcek), _kivilcim_mesh, 0.35)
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
