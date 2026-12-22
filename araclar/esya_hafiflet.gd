extends Node
## Poly Haven eşyalarının sokakta kullanılan hafif örgüleri: modeller/cevre/<ad>/<ad>_hafif.res
## godot --headless --path . res://araclar/esya_hafiflet.tscn
const HEDEF := {"varil": 450, "sandik": 700, "fener": 700, "kova": 500}

func _ready() -> void:
	for ad in HEDEF:
		var n: Node3D = load("res://modeller/cevre/%s/%s.gltf" % [ad, ad]).instantiate()
		var cikti := ArrayMesh.new()
		var toplam := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var u: Node = mi
			while u != n:
				t = (u as Node3D).transform * t
				u = u.get_parent()
			for i in mi.mesh.get_surface_count():
				var d := _sadelestir(mi.mesh.surface_get_arrays(i), int(HEDEF[ad] * mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() / 3.0 / _ucgen(n)), t)
				cikti.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
				var m: StandardMaterial3D = mi.get_active_material(i).duplicate()
				cikti.surface_set_material(cikti.get_surface_count() - 1, m)
				toplam += d[Mesh.ARRAY_INDEX].size() / 3
		cikti = _birlestir(cikti)
		var yol := "res://modeller/cevre/%s/%s_hafif.res" % [ad, ad]
		print(ad, " ", _ucgen(n), " -> ", toplam, " yüzey ", cikti.get_surface_count(), " ", cikti.get_aabb(), " ", ResourceSaver.save(cikti, yol, ResourceSaver.FLAG_COMPRESS))
		n.free()
	get_tree().quit()

## Aynı dokuyu kullanan yüzeyler tek çizim çağrısı olsun
func _birlestir(m: ArrayMesh) -> ArrayMesh:
	var grup := {}
	for i in m.get_surface_count():
		var k: StandardMaterial3D = m.surface_get_material(i)
		var a := k.albedo_texture.resource_path if k.albedo_texture else str(i)
		if not grup.has(a):
			grup[a] = []
		grup[a].append(i)
	var y := ArrayMesh.new()
	for a in grup:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in grup[a]:
			st.append_from(m, i, Transform3D.IDENTITY)
		st.set_material(m.surface_get_material(grup[a][0]))
		st.commit(y)
	return y

func _ucgen(n: Node) -> int:
	var u := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			u += mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() / 3
	return u

func _sadelestir(a: Array, hedef: int, t: Transform3D) -> Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		ix = im.get_surface_lod_indices(0, l)
		if ix.size() / 3 <= hedef:
			break
	# Kullanılmayan köşeleri at
	var yeni := {}
	var sira := PackedInt32Array()
	for x in ix:
		if not yeni.has(x):
			yeni[x] = yeni.size()
		sira.append(yeni[x])
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var tg := PackedFloat32Array()
	for x in yeni:
		v.append(t * a[Mesh.ARRAY_VERTEX][x])
		nn.append((t.basis * a[Mesh.ARRAY_NORMAL][x]).normalized())
		uv.append(a[Mesh.ARRAY_TEX_UV][x])
		if a[Mesh.ARRAY_TANGENT] != null:
			var q := t.basis * Vector3(a[Mesh.ARRAY_TANGENT][x * 4], a[Mesh.ARRAY_TANGENT][x * 4 + 1], a[Mesh.ARRAY_TANGENT][x * 4 + 2])
			tg.append_array([q.x, q.y, q.z, a[Mesh.ARRAY_TANGENT][x * 4 + 3]])
	s[Mesh.ARRAY_VERTEX] = v; s[Mesh.ARRAY_NORMAL] = nn; s[Mesh.ARRAY_TEX_UV] = uv; s[Mesh.ARRAY_INDEX] = sira
	if not tg.is_empty():
		s[Mesh.ARRAY_TANGENT] = tg
	return s
