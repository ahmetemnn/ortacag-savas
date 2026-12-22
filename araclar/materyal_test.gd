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
	_butce()
	_karakter()
	_tema()
	_kaplama()
	_atmosfer()
	for k in ["res://dokular", "res://modeller"]:
		denetle(_exr(k) == 0, k + " içinde EXR/HDR yok")
	print("MATERYAL · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

const Atmosfer := preload("res://kod/oyun/atmosfer.gd")
const Isik := preload("res://kod/oyun/gun_isigi.gd")
## Faz 3: her sahnenin ortamı ayrı kopyadır, güneşi vardır, gece siyaha gömülmez.
func _atmosfer() -> void:
	for ad in ["vitrin", "savas", "turnuva", "sehir", "koy"]:
		var e := Atmosfer.ortam(ad)
		denetle(e.sky != null and e.fog_enabled and e.tonemap_mode in [Environment.TONE_MAPPER_FILMIC, Environment.TONE_MAPPER_ACES], ad + " ortamı")
		denetle(e != Atmosfer.ortam(ad), ad + " kopya verir")
		if ad == "vitrin":
			continue
		var g := DirectionalLight3D.new()
		add_child(g)
		Atmosfer.gunes(ad, g, 0.0)
		var i := Isik.new(e, g)
		i.gece_poz = Atmosfer.GECE_POZ
		var poz := e.tonemap_exposure
		i.uygula(36.0, {"yogunluk": 0.0, "tur": "acik"}, true)
		denetle(is_equal_approx(e.tonemap_exposure, poz) and g.shadow_enabled, ad + " öğle temel ayarda")
		i.uygula(24.0, {"yogunluk": 0.0, "tur": "acik"}, true)
		i.uygula(24.0, {"yogunluk": 0.0, "tur": "acik"}, true)
		denetle(is_equal_approx(e.tonemap_exposure, poz * Atmosfer.GECE_POZ), ad + " gece pozlaması üst üste binmez")
		g.queue_free()
	Dunya.arena = true
	Dunya.vitrin = false
	var d := Dunya.new()
	add_child(d)
	d._ortam()
	d.kampanya_isigi(24.0 * 40)
	denetle(d.gunes.light_energy > 0.5, "turnuva gece başlasa da gündüzdür")
	Dunya.arena = false
	d.queue_free()

const Kaplama := preload("res://kod/oyun/kaplama.gd")
## Faz 4: köşe renkli kaplamalar, UV'li çatılar, hafif eşyalar ve sahnelere bağlanış
func _kaplama() -> void:
	for ad in Kaplama.ORTALAMA:
		var im: Image = load("res://materyaller/%s.tres" % ad).albedo_texture.get_image()
		if im.is_compressed():
			im.decompress()
		im.resize(32, 32, Image.INTERPOLATE_BILINEAR)
		var t := Vector3.ZERO
		for y in 32:
			for x in 32:
				var c := im.get_pixel(x, y).srgb_to_linear()
				t += Vector3(c.r, c.g, c.b) / 1024.0
		denetle((t - Kaplama.ORTALAMA[ad]).length() < 0.05, "%s doku ortalaması %s" % [ad, t])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	HaritaSahne.prizma(st, Vector3.ZERO, Vector3(4, 2, 6), Color.WHITE)
	var a := Kaplama.uv_yaz(st).surface_get_arrays(0)
	denetle(a[Mesh.ARRAY_TEX_UV].size() == a[Mesh.ARRAY_VERTEX].size() and Array(a[Mesh.ARRAY_TEX_UV]).all(func(u): return u.is_finite()), "çatı UV'si")
	var bos := SurfaceTool.new()
	bos.begin(Mesh.PRIMITIVE_TRIANGLES)
	denetle(Kaplama.uv_yaz(bos) == null, "boş örgü")
	for ad in ["varil", "sandik", "fener", "kova"]:
		var m: Mesh = load("res://modeller/cevre/%s/%s_hafif.res" % [ad, ad])
		var u := 0
		for i in m.get_surface_count():
			u += m.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() / 3
		denetle(u > 100 and u <= 2000 and m.get_surface_count() <= 2, "%s hafif: %d üçgen" % [ad, u])

## Faz 5: metal haritası bağlanır, iskelet ve animasyon değişmez, ten boyası giysiye taşmaz
func _karakter() -> void:
	for k in [["paladin", 67], ["sovalye", 66], ["okcu", 67]]:
		var g := AskerGorsel.new()
		add_child(g)
		g.kur(k[0], Color.RED)
		denetle(g.iskelet.get_bone_count() == k[1], "%s kemik sayısı" % k[0])
		g.gorunum_uygula(7, 2, Color.BLUE, Color.YELLOW)
		g.beden_uygula({"ten": 1, "sac_tipi": 0})
		var metal := 0
		var boyali := 0
		for mi: MeshInstance3D in g.model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m is ShaderMaterial:
					metal += int(m.get_shader_parameter("orm_var") == true)
					boyali += int(mi.skin == null and m.shader == AskerGorsel._ten_shader)
				elif m is StandardMaterial3D and m.metallic_texture != null:
					metal += 1
		denetle(metal > 0, "%s metal haritası" % k[0])
		denetle(boyali == 0, "%s ten boyası giysiye taşmaz" % k[0])
		g.queue_free()
	denetle(Anims.kutuphane.get_animation_list().size() == 60, "animasyon sayısı")

func _tema() -> void:
	denetle(ThemeDB.get_project_theme() != null, "tema projeye bağlı")
	var a := Tema.olustur(60.0)
	var b := Tema.olustur(120.0)
	for t in [a, b]:
		denetle(t.get_stylebox("normal", "Button") is SusluKutu and t.get_stylebox("panel", "PanelContainer") is SusluKutu and t.default_font != null, "tema kutuları")
	denetle(is_equal_approx(b.get_stylebox("normal", "Button").u, 120.0) and b.default_font_size == 2 * a.default_font_size, "tema ölçeklenir")
	denetle(is_equal_approx(Tema.kaynak().get_stylebox("normal", "Button").u, Tema.TABAN), "kaynak tema bozulmaz")
	denetle(Tema.dugme(30.0, "pressed").u == 30.0 and is_equal_approx(Tema.panel(40.0, false, 0.5).zemin.a, 0.5), "kutu üretimi")

## Mobil çizim bütçesi: ağır efekt yok, küçük dekor gölgesiz ve menzilli, dokular sıkıştırmalı
func _butce() -> void:
	for f in DirAccess.get_files_at("res://ortam"):
		var e: Environment = load("res://ortam/" + f)
		denetle(not (e.ssao_enabled or e.ssil_enabled or e.sdfgi_enabled or e.volumetric_fog_enabled or e.ssr_enabled) and e.fog_enabled, f + " ağır efektsiz")
	denetle(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "mobile" and int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) <= 1 and int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")) <= 2048, "çizici ayarları")
	for kok in ["res://dokular", "res://modeller", "res://assets/doga/dokular", "res://assets/karakterler"]:
		_import_denetle(kok)
	for ar in [false, true]:
		Dunya.arena = ar
		Dunya.vitrin = false
		var d := Dunya.new()
		add_child(d)
		d.kur(12)
		var kucuk := 0
		for n: GeometryInstance3D in d.find_children("*", "GeometryInstance3D", true, false):
			if n.is_in_group(&"kucuk_dekor"):
				kucuk += 1
				denetle(n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and n.visibility_range_end >= 45.0 and n.visibility_range_end <= 60.0, "küçük dekor menzili")
				# Öbek küçük olmalı: menzil merkezine ölçülür
				denetle(n.get_aabb().size.length() < 75.0, "dekor öbeği dar: %s" % n.get_aabb().size)
		denetle(kucuk > 0, "küçük dekor var")
		var golgeli := d.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled)
		denetle(golgeli.size() <= 1 and d.gunes.directional_shadow_mode != DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and d.gunes.directional_shadow_max_distance <= 70.0, "tek gölgeli güneş")
		d.queue_free()
	Dunya.arena = false

func _import_denetle(kok: String) -> void:
	for k in DirAccess.get_directories_at(kok):
		_import_denetle(kok + "/" + k)
	for f in DirAccess.get_files_at(kok):
		if f.ends_with(".jpg.import") or f.ends_with(".png.import"):
			var c := ConfigFile.new()
			c.load(kok + "/" + f)
			denetle(c.get_value("params", "compress/mode") == 2 and c.get_value("params", "mipmaps/generate") == true, f + " VRAM ve mipmap")

func _exr(p: String) -> int:
	var n := 0
	for d in DirAccess.get_directories_at(p):
		n += _exr(p + "/" + d)
	for f in DirAccess.get_files_at(p):
		n += int(f.to_lower().get_extension() in ["exr", "hdr"])
	return n
