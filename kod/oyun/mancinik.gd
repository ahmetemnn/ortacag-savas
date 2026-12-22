extends Node3D
## Sabit batarya. Her atışta yeniden gerilen kol ve sabit ivmeli taş.
const SURE := 5.0
const UCUS := 2.6
const DARBE := 3
var kalan := DARBE
var zaman := 0.0
var kol := Node3D.new()
var tas := MeshInstance3D.new()
var hedef := Vector3.ZERO
var duvar: StaticBody3D
var cikis := Vector3(0, 3.5, 0)

func kur(parca: StaticBody3D, ahsap: Material) -> void:
	duvar = parca
	hedef = parca.position + Vector3(0, 0.5, 2)
	position = Vector3(hedef.x, 0, 8)
	for yan in [-1.0, 1.0]:
		_kiris(self, Vector3(yan, 0.35, 0), Vector3(0.32, 0.4, 4.2), ahsap)
		_kiris(self, Vector3(yan, 1, 0), Vector3(0.25, 2, 0.3), ahsap)
	for z in [-1.6, 0.0, 1.6]:
		_kiris(self, Vector3(0, 0.4, z), Vector3(2.4, 0.3, 0.25), ahsap)
	_kiris(self, Vector3(0, 1.9, 0), Vector3(2.5, 0.3, 0.3), ahsap)
	add_child(kol)
	kol.position.y = 1.9
	_kiris(kol, Vector3(0, 0.4, 0), Vector3(0.25, 2.4, 0.25), ahsap)
	_kiris(kol, Vector3(0, 1.6, 0), Vector3(0.9, 0.16, 0.9), ahsap)
	_kiris(kol, Vector3(0, -0.8, 0), Vector3(0.85, 0.6, 0.75), ahsap)
	var kure := SphereMesh.new()
	kure.radius = 0.38
	kure.height = 0.76
	kure.radial_segments = 12
	kure.rings = 6
	tas.mesh = kure
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("524942")
	tas.material_override = m
	add_child(tas)
	cikis.y = 3.95
	ilerle(0)

## Yeni hedefe döner; hedef yerel eksende tutulur.
func yonel(p: Vector3, parca: StaticBody3D) -> void:
	duvar = parca
	kalan = DARBE
	zaman = 0.0
	var f := p - position
	rotation.y = atan2(-f.x, -f.z)
	hedef = position + transform.basis.inverse() * f
	tas.show()
	ilerle(0)

func _kiris(kok: Node3D, p: Vector3, boy: Vector3, m: Material) -> void:
	var k := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boy
	k.mesh = b
	k.material_override = m
	k.position = p
	kok.add_child(k)

func ilerle(delta: float) -> bool:
	if kalan <= 0:
		return false
	zaman += maxf(delta, 0.0)
	while zaman + 0.000001 >= SURE:
		zaman = maxf(0.0, zaman - SURE)
		kalan -= 1
		Ses.cal("temas_tas", hedef, 2.0, 0.6)
		if kalan == 0:
			if is_instance_valid(duvar):
				duvar.queue_free()
			tas.hide()
			return true
	var t := zaman - (SURE - UCUS)
	if t < 0.0:
		kol.rotation.x = 1.25 * minf(1.0, -t / 0.32)
		tas.position = kol.transform * Vector3(0, 2.05, 0)
	else:
		kol.rotation.x = 1.25 * smoothstep(0.4, UCUS, t)
		tas.position = cikis.lerp(hedef - position, t / UCUS) + Vector3.UP * 4.905 * t * (UCUS - t)
	return false
