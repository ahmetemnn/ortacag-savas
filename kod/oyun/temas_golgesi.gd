extends MultiMeshInstance3D
## 1.4.2 temas gölgesi: gerçek gölgesi olmayan asker ve atların altındaki yumuşak leke.
## Bütün lekeler tek çizim çağrısıdır. Üyeler "temas_golgesi" grubundaki AskerGorsel ve AtModeli düğümleridir.

const GRUP := &"temas_golgesi"
const EN_COK := 220
const UZAK := 60.0
const KOYULUK := 0.55
const ASKER := Vector2(0.95, 0.85)
const AT := Vector2(1.15, 2.7)
static var _mlz: ShaderMaterial

var _uyeler: Array = []
var _kare := 0
var _sayi := 0
var _gunes: DirectionalLight3D

static func malzeme() -> ShaderMaterial:
	if _mlz == null:
		_mlz = ShaderMaterial.new()
		_mlz.shader = load("res://assets/shader/temas.gdshader")
		_mlz.render_priority = -1
	return _mlz

func _ready() -> void:
	name = "TemasGolgesi"
	# Sıra her karede değişir: ara değerleme lekeyi bir askerden ötekine kaydırırdı
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 50  # askerler yerini aldıktan sonra
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.material = malzeme()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = EN_COK
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 200, 600))

## Gerçek gölge bu uzaklığa kadar düşer (gölge ayarı kapalıysa 0)
func _gercek_menzil() -> float:
	if not Ayarlar.golgeler or (is_instance_valid(_gunes) and not _gunes.shadow_enabled):  # gece ve yoğun siste güneş gölgesizdir
		return 0.0
	return [24.0, 29.0, 55.0][Ayarlar.kalite]

func _topla() -> void:
	if not is_instance_valid(_gunes):
		_gunes = get_parent().find_children("*", "DirectionalLight3D", true, false).pop_front()
	_uyeler.clear()
	var dunya := get_world_3d()
	for g: Node3D in get_tree().get_nodes_in_group(GRUP):
		if g.is_inside_tree() and g.get_world_3d() == dunya:
			_uyeler.append(g)

## Üyenin leke koyuluğu (0-1): gerçek gölgesi olan, binici ve ölen lekesizdir.
func koyuluk(g: Node3D, uzak: float, menzil: float) -> float:
	if not g.is_visible_in_tree():
		return 0.0
	var a := 1.0 - smoothstep(UZAK * 0.75, UZAK, uzak)
	if g is AskerGorsel:
		if g.binici:
			return 0.0
		if g._golgeli and uzak < menzil:
			return 0.0
		if is_instance_valid(g.savasci) and g.savasci.durum == Savasci.Durum.OLU:
			return 0.0
		if is_instance_valid(g.govde) and g.govde is CharacterBody3D and not g.govde.is_on_floor():
			a *= 0.35  # sıçrayan
	elif g is AtModeli:
		if g.olu or uzak < menzil:
			return 0.0
	return a

func _process(delta: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	if _kare % 20 == 0:
		_topla()
	_kare += 1
	var menzil := _gercek_menzil()
	var goz := kam.global_position
	var ileri := -kam.global_basis.z
	var adim := minf(delta * 5.0, 1.0)
	var mm := multimesh
	_sayi = 0
	for g in _uyeler:
		if not is_instance_valid(g) or not g.is_inside_tree():
			continue
		var yer: Transform3D = g.get_global_transform_interpolated()
		var p := yer.origin
		var fark := p - goz
		if fark.dot(ileri) < -3.0:
			continue
		var h := koyuluk(g, fark.length(), menzil)
		if h != g.temas:  # açılıp kapanırken ve ölünce yumuşak geçiş
			g.temas = move_toward(g.temas, h, adim)
		if g.temas <= 0.01:
			continue
		var b: CharacterBody3D = g.get_parent() as CharacterBody3D
		var ust := b.get_floor_normal() if b != null and b.is_on_floor() else Vector3.UP
		var boy: Vector2 = AT if g is AtModeli else ASKER
		var on := yer.basis.z
		var sag := ust.cross(on).normalized()
		if sag.is_zero_approx():
			continue
		on = sag.cross(ust)
		var o: float = 0.6 + 0.4 * g.temas  # sönerken küçülür
		mm.set_instance_transform(_sayi, Transform3D(sag * boy.x * o, ust, on * boy.y * o, p + ust * 0.03))
		mm.set_instance_color(_sayi, Color(0, 0, 0, KOYULUK * g.temas))
		_sayi += 1
		if _sayi >= EN_COK:
			break
	mm.visible_instance_count = _sayi
	visible = _sayi > 0
