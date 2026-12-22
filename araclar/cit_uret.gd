extends Node
## Poly Haven'da ahşap çit yok: köy çiti ve turnuva bariyeri burada üretilir (tek yüzey, tek çizim çağrısı).
## godot --headless --path . res://araclar/cit_uret.tscn
func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 61
	var cit: Array = []
	for x in [-1.15, 1.15]:
		cit.append([Vector3(0.13, 1.25, 0.13), Vector3(x, 0.52, 0), Vector3(r.randf_range(-3, 3), 8, r.randf_range(-3, 3))])
	for y in [0.35, 0.78]:
		cit.append([Vector3(2.5, 0.1, 0.05), Vector3(0, y, 0.08), Vector3(0, r.randf_range(-1, 1), r.randf_range(-1.5, 1.5))])
	_yaz("cit", cit)
	var b: Array = []
	for i in 8:
		var h := r.randf_range(1.02, 1.14)
		b.append([Vector3(0.28, h, 0.05), Vector3(-1.05 + i * 0.3, h * 0.5, 0), Vector3(0, 0, r.randf_range(-1.2, 1.2))])
	for y in [0.3, 0.85]:
		b.append([Vector3(2.4, 0.12, 0.07), Vector3(0, y, -0.06), Vector3.ZERO])
	for x in [-1.15, 1.15]:
		b.append([Vector3(0.14, 1.3, 0.14), Vector3(x, 0.6, -0.1), Vector3.ZERO])
	_yaz("bariyer", b)
	get_tree().quit()

func _yaz(ad: String, kutular: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in kutular:
		var bm := BoxMesh.new()
		bm.size = k[0]
		st.append_from(bm, 0, Transform3D(Basis.from_euler(k[2] * PI / 180.0), k[1]))
	st.generate_tangents()
	var m := st.commit()
	m.surface_set_material(0, load("res://materyaller/ahsap_kalas.tres"))
	var yol := "res://modeller/cevre/%s/" % ad
	DirAccess.make_dir_recursive_absolute(yol)
	print(ad, " ", ResourceSaver.save(m, yol + ad + ".res", ResourceSaver.FLAG_COMPRESS), " ucgen ", kutular.size() * 12)
