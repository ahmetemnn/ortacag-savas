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
