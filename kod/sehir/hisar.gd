extends RefCounted
## Bir şehrin altı kulesi tek örgü ve tek malzeme paylaşır. Her birinin ayrı
## görünürlük kutusu vardır. Harita simgeleri ve köy yapıları bu modelleri yüklemez.

const KLASOR := "res://assets/hisar/"
const KAPI_TIPI := {"uzun": "uzun", "tekne": "uzun", "duz": "duz", "cadir": "duz"}
var kule: Mesh
var kapi: Mesh

func _init(ev: String) -> void:
	kule = _oku("kule_" + ev)
	kapi = _oku("kapi_" + KAPI_TIPI.get(ev, "besik"))

static func _oku(ad: String) -> Mesh:
	var kok := (load(KLASOR + ad + ".glb") as PackedScene).instantiate()
	var parca := kok.get_child(0) as MeshInstance3D
	var ag := parca.mesh
	kok.free()
	return ag

static func _ekle(ust: Node3D, ad: String, ag: Mesh, yer: Vector3, boy: Vector3) -> void:
	var model := MeshInstance3D.new()
	model.name = ad
	model.mesh = ag
	model.position = yer
	model.scale = boy
	ust.add_child(model)

func kule_kur(ust: Node3D, yer: Vector3, h: float, r: float, no: int) -> void:
	_ekle(ust, "HisarKule%d" % no, kule, yer, Vector3(r / 2.1, h / 8.4, r / 2.1))

func kapi_kur(ust: Node3D, yer: Vector3, h: float) -> void:
	_ekle(ust, "HisarKapi", kapi, yer, Vector3(1, h / 8.4, 1))

static func kusatma_agi() -> Mesh:
	return _oku("kusatma_kapisi")

## Çarpışmayı ve hasarı üstteki gövde yönetir. Kırılınca görsel de onunla silinir.
static func kanat_kur(govde: StaticBody3D, boy: Vector3, ag: Mesh) -> void:
	_ekle(govde, "MeseKanatlar", ag, Vector3.ZERO, boy / Vector3(6.4, 3.5, 0.5))

## Kumaş şehrin kurucusuna değil bugünkü sahibine aittir. Dolayısıyla renkler
## modelin atlasına yazılmaz. Keten yüzeyine işlenir, yeni malzeme oluşturulmaz.
static func flama(st: SurfaceTool, ahsap: SurfaceTool, kule_yeri: Vector3, h: float, renk: Color, isaret: Color) -> void:
	var birim := h / 8.4
	var m := kule_yeri + Vector3(0, 6.22 * birim, -2.24)
	HaritaSahne.kutu(ahsap, m, Vector3(1.69, 0.092, 0.09), Color("674329"))
	for s in [-1.0, 1.0]:
		HaritaSahne.kutu(ahsap, m + Vector3(s * 0.69, 0, 0.23), Vector3(0.08, 0.085, 0.51), Color("514232"))
	var x := Vector3.RIGHT * 0.58
	var y := Vector3.DOWN * birim
	var merkez := m + Vector3.BACK
	HaritaSahne._yuz(st, [m-x, m+x, m+x+y*2.20, m-x+y*2.20], renk, merkez)
	HaritaSahne._yuz(st, [m-x+y*2.20, m+x+y*2.20, m+y*2.85], renk, merkez)
	m.z -= 0.021
	HaritaSahne._yuz(st, [m+y*0.46, m+x*0.58+y*1.15, m+y*1.84, m-x*0.58+y*1.15], isaret, merkez)
	for v in [-x, x]:
		HaritaSahne._yuz(st, [m+v, m+v*0.89, m+v*0.89+y*2.22, m+v+y*2.22], isaret, merkez)
		HaritaSahne._yuz(st, [m+v+y*2.20, m+v*0.89+y*2.16, m+y*2.71, m+y*2.85], isaret, merkez)
