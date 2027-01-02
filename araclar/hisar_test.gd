extends Node3D
## Sekiz kültürde aynı kent planını iki sur yüksekliğinde kurar.
const Plan := preload("res://kod/sehir/sehir_plani.gd")
const Gorsel := preload("res://kod/sehir/sehir_gorsel.gd")
const Mimari := preload("res://kod/kampanya/mimari.gd")
const Hisar := preload("res://kod/sehir/hisar.gd")

var sayi := 0
var hata := 0
var kuleler := {}
var kapilar := {}

func denetle(ok: bool, aciklama: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		push_error(aciklama)

func _ag(ag: Mesh, sinir: int, ad: String) -> void:
	denetle(ag.get_surface_count() == 1, ad + " tek yüzey")
	var malzeme := ag.surface_get_material(0) as StandardMaterial3D
	var doku := malzeme.albedo_texture
	denetle(doku != null and doku.get_width() <= 128 and doku.get_height() <= 128, ad + " küçük atlas")
	var n := ag.get_faces().size()
	denetle(n > 0 and n <= sinir * 3, ad + " üçgen bütçesi")

func _kutu(g: Gorsel, p: Vector3, boy: Vector3) -> bool:
	for cs: CollisionShape3D in g.govde.get_children():
		if cs.position.is_equal_approx(p) and cs.shape.size.is_equal_approx(boy):
			return true
	return false

func _gecit(kapi: MeshInstance3D) -> bool:
	var v := kapi.mesh.get_faces()
	for y in [0.3, 1.8, 2.3]:
		for x in [-2.55, 0.0, 2.55]:
			var a := Vector3(x, y / kapi.scale.y, -5)
			var b := a + Vector3.BACK * 10
			for i in range(0, v.size(), 3):
				if Geometry3D.segment_intersects_triangle(a, b, v[i], v[i+1], v[i+2]) != null:
					return false
	return true

func _sehir(kultur: int, sv: int) -> void:
	var p := Plan.kur("Hisar", kultur % 3 - 1)
	p["binalar"] = []
	p["tezgahlar"] = []
	p["sur_sv"] = sv
	var g := Gorsel.new()
	g.kur(self, p, kultur, Color.RED, Color.YELLOW, 42)
	var bicim := Mimari.bicim(kultur)
	var ad := "%s sv%d " % [bicim["ad"], sv]
	var h := 3.4 + float(bicim["sur_h"]) * 1.6 + sv * 0.6
	var merkez := Vector3.BACK * Plan.YARI
	var ilk: MeshInstance3D = g.kok.get_node("HisarKule0")
	var kapi: MeshInstance3D = g.kok.get_node("HisarKapi")
	_ag(ilk.mesh, 2100, ad + "kule")
	_ag(kapi.mesh, 2600, ad + "kapı")
	kuleler[hash(ilk.mesh.get_faces())] = true
	kapilar[hash(kapi.mesh.get_faces())] = true
	var yerler := {}
	for j in 6:
		var kule: MeshInstance3D = g.kok.get_node("HisarKule%d" % j)
		var r := 2.6 if j < 4 else 2.1
		var yuk := h + (3.0 if j < 4 else 2.4)
		var pos := kule.position
		yerler[pos] = true
		denetle(kule.mesh == ilk.mesh, ad + "altı kule aynı ağı paylaşır")
		denetle(kule.scale.is_equal_approx(Vector3(r/2.1, yuk/8.4, r/2.1)), ad + "ölçek")
		denetle(is_equal_approx(absf(pos.x), Plan.YARI if j < 4 else 5.6) and is_equal_approx(absf(pos.z) if j < 4 else pos.z, Plan.YARI) and is_zero_approx(pos.y), ad + "kule konumu")
		denetle(_kutu(g, pos + Vector3.UP * yuk * 0.5, Vector3(1.9*r, yuk, 1.9*r)), ad + "kule gövdesi")
	denetle(yerler.size() == 6, ad + "kuleler ayrı")
	denetle(kapi.position.is_equal_approx(merkez) and is_equal_approx(kapi.scale.y, (h + 2.4)/8.4), ad + "kemer")
	denetle(_gecit(kapi), ad + "açık kanatlar geçişi kapatmıyor")
	denetle(_kutu(g, merkez + Vector3(0, 3, 1), Vector3(9, 6, 0.5)), ad + "çıkış sınırı")
	var renkler := PackedColorArray()
	for mi in g.kok.get_children():
		if mi is MeshInstance3D and mi.name.begins_with("Yapi_keten"):
			renkler.append_array(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])
	denetle(renkler.has(Color.RED) and renkler.has(Color.YELLOW), ad + "iki sancak rengi")
	g.kok.free()

func _ready() -> void:
	for kultur in Mimari.BICIMLER.size():
		_sehir(kultur, 0)
		_sehir(kultur, 3)
	denetle(kuleler.size() == 8 and kapilar.size() == 3, "sekiz farklı kule ve üç farklı kapı")
	_ag(Hisar.kusatma_agi(), 1100, "Kuşatma kapısı")
	print("HİSAR · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
