extends Node
## Görsel yenileme bütçesi: malzemeler açılır, dokular en çok 1K, normal nor_gl, triplanar açık, EXR yok.
var hata := 0
var sayi := 0
func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var l := Array(DirAccess.get_files_at("res://materyaller")).filter(func(f): return f.ends_with(".tres"))
	denetle(l.size() >= 12, "malzeme sayısı %d" % l.size())
	for f in l:
		var m = load("res://materyaller/" + f)
		denetle(m is StandardMaterial3D and m.uv1_triplanar and m.normal_enabled, f)
		if m is StandardMaterial3D:
			denetle(m.albedo_texture != null and maxi(m.albedo_texture.get_width(), m.albedo_texture.get_height()) <= 1024, f + " renk")
			denetle(m.normal_texture != null and "nor_gl" in m.normal_texture.resource_path, f + " normal")
	for ad in ["varil", "sandik", "fener", "kova"]:
		var n: Node = load("res://modeller/cevre/%s/%s.gltf" % [ad, ad]).instantiate()
		var uc := 0
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				uc += mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() / 3
		denetle(uc > 0 and uc <= 12000, "%s üçgen %d" % [ad, uc])
		n.free()
	for ad in ["cit", "bariyer"]:
		var m: Mesh = load("res://modeller/cevre/%s/%s.res" % [ad, ad])
		denetle(m != null and m.get_surface_count() == 1 and m.surface_get_material(0) != null, ad)
	for k in ["res://dokular", "res://modeller"]:
		denetle(_exr(k) == 0, k + " içinde EXR/HDR yok")
	print("MATERYAL · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _exr(p: String) -> int:
	var n := 0
	for d in DirAccess.get_directories_at(p):
		n += _exr(p + "/" + d)
	for f in DirAccess.get_files_at(p):
		n += int(f.to_lower().get_extension() in ["exr", "hdr"])
	return n
