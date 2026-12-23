class_name Kiyafet
## Askerlerin kültüre ve rütbeye göre görünüşü: miğferler, tabard, pelerin ve kalkan şekli.
## Parçalar ilkel şekillerden kurulur ve Silahlar._birlestir ile tek ağa (en çok iki yüzey)
## indirilip önbelleğe alınır: telefonda her asker için az çizim çağrısı.

## Kültür: krallık numarası (0-7), -1 haydut. Her rütbe (0 acemi, 1 asker, 2 elit) için miğfer.
## giysi: zırh üstündeki kumaşın biçimi (asker ve elit): önlük, sivri uçlu önlük, iki renkli önlük,
## kürk yaka, kuşaklı uzun etek, önü açık kaftan, şeritli savaş eteği.
const KULTUR := {
	0: {"migfer": ["", "burunlu", "kapali"], "kalkan": "ucgen", "giysi": "onluk", "pelerin": "kumas"},     # Aldrenor
	1: {"migfer": ["kurk", "burunlu", "burunlu"], "kalkan": "yuvarlak", "giysi": "kurk", "pelerin": "kurk"},  # Karvhal
	2: {"migfer": ["sarik", "sarikli", "sivri"], "kalkan": "yuvarlak", "giysi": "kusak", "pelerin": "kumas"},  # Sereth
	3: {"migfer": ["kurk", "sivri", "sivri"], "kalkan": "yuvarlak", "giysi": "kaftan", "pelerin": "kurk"},     # Tuvrak
	4: {"migfer": ["kukulete", "kukulete", "sapka"], "kalkan": "badem", "giysi": "capraz", "pelerin": "kumas"}, # Velmira
	5: {"migfer": ["", "burunlu", "burunlu"], "kalkan": "yuvarlak", "giysi": "kurk", "pelerin": "kurk"},     # Ostgard
	6: {"migfer": ["kukulete", "sapka", "kapali"], "kalkan": "ucgen", "giysi": "sivri", "pelerin": "kumas"},   # Drakmor
	7: {"migfer": ["sapka", "yuvarlak", "sorguclu"], "kalkan": "dikdortgen", "giysi": "serit", "pelerin": "kumas"}, # Halvenia
	-1: {"migfer": ["kukulete", "", "sapka"], "kalkan": "yuvarlak", "giysi": "", "pelerin": ""},       # haydut
}

const DEMIR := Color("7c7f84")
const KOYU_DEMIR := Color("4a4c50")
const KURK := Color("453d37")
const BEZ := Color("cbbf9e")

static func kultur(k: int) -> Dictionary:
	return KULTUR.get(k, KULTUR[0])

## Rütbe seçimi: ordunun ortalama kademesi (0-2) çevresinde rastgele.
static func rutbe_sec(ortalama: float) -> int:
	return clampi(roundi(ortalama + randf_range(-1.1, 1.1)), 0, 2)

static func _m(renk: Color, puruz := 0.85, metal := 0.0) -> StandardMaterial3D:
	return Silahlar.malzeme(renk, puruz, metal)

static func _p(mesh: Mesh, m: Material, konum := Vector3.ZERO, aci := Vector3.ZERO, olcek := Vector3.ONE) -> MeshInstance3D:
	var mi := Silahlar._parca(mesh, m, konum, aci)
	mi.scale = olcek
	return mi

static func _kure(r: float, yarim := false, segment := 14) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r if yarim else r * 2.0  # yarım kürede yükseklik yarıçaptır
	s.is_hemisphere = yarim
	s.radial_segments = segment
	s.rings = 6
	return s

static func _silindir(r1: float, r2: float, boy: float, segment := 14) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = boy
	c.radial_segments = segment
	c.rings = 1
	return c

## Yüzü açık başlık: tepeden enseye ve yanaklara inen, önü boş, iki yüzlü kumaş ya da zincir örgü.
static func _yuz_acik(yari: Vector3, aci_max: float, ust: float, alt: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var SU := 16
	var SV := 10
	for ic in 2:
		var kat := 1.0 - ic * 0.05
		for j in SV + 1:
			# Tepede sık halkalar: kubbe köşeli durmasın
			var v := float(j) / SV
			var y := lerpf(ust, alt, v * v)
			var k := sqrt(maxf(0.0, 1.0 - pow((y - 0.08) / yari.y, 2))) if y > 0.08 else 1.0
			# Alın hizasının üstünde öne kapanır, yüz hizasında açılır
			var aci := lerpf(180.0, aci_max, smoothstep(0.0, 1.0, clampf((ust - y) / maxf(ust - 0.125, 0.001), 0.0, 1.0))) if ust > 0.15 else aci_max
			for i in SU + 1:
				var rad := deg_to_rad(lerpf(-aci, aci, float(i) / SU))
				var n := Vector3(sin(rad), (y - 0.08) / yari.y if y > 0.08 else 0.0, -cos(rad)).normalized()
				st.set_normal(n if ic == 0 else -n)
				st.add_vertex(Vector3(sin(rad) * yari.x * k * kat, y, -cos(rad) * yari.z * k * kat))
	for ic in 2:
		var b := ic * (SU + 1) * (SV + 1)
		for j in SV:
			for i in SU:
				var a0 := b + j * (SU + 1) + i
				var b0 := a0 + SU + 1
				for x in ([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0] if ic == 0 else [a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]):
					st.add_index(x)
	return st.commit()

## Miğfer: baş kemiğinin uzayında (Y yukarı, +Z yüz). Boş tip için null.
static func migfer(tip: String, renk: Color, renk2: Color) -> Node3D:
	if tip == "":
		return null
	var n := Node3D.new()
	n.name = "Migfer"
	var demir := _m(DEMIR, 0.4, 0.85)
	var koyu := _m(KOYU_DEMIR, 0.5, 0.8)
	var r := 0.118
	match tip:
		"burunlu":
			n.add_child(_p(_kure(r, true), demir, Vector3(0, 0.1, 0.0), Vector3.ZERO, Vector3(1, 1.15, 1.08)))
			n.add_child(_p(_silindir(r * 1.02, r * 1.02, 0.03), koyu, Vector3(0, 0.1, 0.0)))
			var burun := BoxMesh.new(); burun.size = Vector3(0.025, 0.085, 0.012)
			n.add_child(_p(burun, demir, Vector3(0, 0.07, r * 1.05)))
		"kapali":
			n.add_child(_p(_silindir(r * 1.05, r * 1.08, 0.24), demir, Vector3(0, 0.08, 0.0)))
			n.add_child(_p(_kure(r * 1.05, true), demir, Vector3(0, 0.2, 0.0), Vector3.ZERO, Vector3(1, 0.35, 1)))
			var yarik := BoxMesh.new(); yarik.size = Vector3(0.17, 0.018, 0.02)
			n.add_child(_p(yarik, _m(Color("111111"), 1.0), Vector3(0, 0.1, r * 1.04)))
			var hac := BoxMesh.new(); hac.size = Vector3(0.022, 0.12, 0.01)
			n.add_child(_p(hac, _m(renk2, 0.7), Vector3(0, 0.05, r * 1.08)))
		"sivri":
			n.add_child(_p(_silindir(0.0, r * 1.03, 0.18), demir, Vector3(0, 0.215, 0.0)))
			n.add_child(_p(_silindir(r * 1.03, r * 1.03, 0.035), koyu, Vector3(0, 0.11, 0.0)))
			# Zincir zırh perdesi: ense ve yanakları örter
			n.add_child(_p(_yuz_acik(Vector3(0.122, 0.13, 0.122), 112.0, 0.1, -0.07), _m(Color("7a7d80"), 0.7, 0.0)))
		"sarik":
			n.add_child(_p(_kure(r * 1.08, true), _m(renk2.lerp(BEZ, 0.55), 0.95), Vector3(0, 0.09, 0.0), Vector3.ZERO, Vector3(1.05, 1.2, 1.05)))
			var t := TorusMesh.new(); t.inner_radius = r * 0.88; t.outer_radius = r * 1.22; t.rings = 14; t.ring_segments = 8
			n.add_child(_p(t, _m(BEZ, 0.95), Vector3(0, 0.1, 0.0), Vector3(-8, 0, 0)))
		"sarikli":
			var t2 := TorusMesh.new(); t2.inner_radius = r * 0.9; t2.outer_radius = r * 1.25; t2.rings = 14; t2.ring_segments = 8
			n.add_child(_p(t2, _m(BEZ, 0.95), Vector3(0, 0.1, 0.0), Vector3(-8, 0, 0)))
			n.add_child(_p(_silindir(0.0, r * 1.12, 0.21), demir, Vector3(0, 0.205, 0.0)))  # kukuleta önden taşmasın
		"kurk":
			n.add_child(_p(_silindir(r * 1.12, r * 1.15, 0.075), _m(KURK, 1.0), Vector3(0, 0.135, 0.0)))
			n.add_child(_p(_kure(r * 1.0, true), _m(renk.darkened(0.3), 0.95), Vector3(0, 0.16, 0.0), Vector3.ZERO, Vector3(1, 0.65, 1)))
		"kukulete":
			var kum := _m(renk.darkened(0.25).lerp(BEZ, 0.15), 1.0)
			n.add_child(_p(_yuz_acik(Vector3(0.108, 0.135, 0.125), 122.0, 0.215, -0.04), kum))
			# Omuzlara inen yaka
			n.add_child(_p(_silindir(r * 1.3, r * 2.0, 0.12), kum, Vector3(0, -0.07, -0.015)))
		"sapka":
			n.add_child(_p(_kure(r, true), demir, Vector3(0, 0.1, 0.0), Vector3.ZERO, Vector3(1, 1.05, 1)))
			n.add_child(_p(_silindir(r * 1.75, r * 1.75, 0.012, 18), demir, Vector3(0, 0.105, 0.0), Vector3(-6, 0, 0)))
		"yuvarlak", "sorguclu":
			n.add_child(_p(_kure(r, true), demir, Vector3(0, 0.1, 0.0), Vector3.ZERO, Vector3(1, 1.1, 1.06)))
			var yanak := BoxMesh.new(); yanak.size = Vector3(0.012, 0.09, 0.08)
			n.add_child(_p(yanak, demir, Vector3(r * 0.98, 0.065, 0.03)))
			n.add_child(_p(yanak, demir, Vector3(-r * 0.98, 0.065, 0.03)))
			var ense := BoxMesh.new(); ense.size = Vector3(0.18, 0.05, 0.012)
			n.add_child(_p(ense, demir, Vector3(0, 0.07, -r * 1.02), Vector3(-25, 0, 0)))
			var sorguc := BoxMesh.new(); sorguc.size = Vector3(0.025, 0.07 if tip == "sorguclu" else 0.03, 0.17)
			n.add_child(_p(sorguc, _m(renk2 if tip == "sorguclu" else KOYU_DEMIR, 0.9), Vector3(0, 0.235 if tip == "sorguclu" else 0.22, 0.0)))
	return Silahlar._birlestir(n, "migfer_%s_%s_%s" % [tip, renk.to_html(), renk2.to_html()])

## Gövdeyi saran bez: yükseklik satırları [y, yarı genişlik x, derinlik z, z kayması], merkez ±yari_aci (0 ön, 180 arka).
## boya: (u -1..1, v 0..1) -> renk; kenar: (u) -> alt kenarın aşağı uzaması.
static func _bez(satirlar: Array, merkez: float, yari_aci: float, boya: Callable, kenar := Callable(), dilim := 14) -> ArrayMesh:
	var kv := PackedVector3Array()
	var rv := PackedColorArray()
	var iv := PackedInt32Array()
	var n := satirlar.size()
	for j in n:
		var r: Array = satirlar[j]
		var v := float(j) / (n - 1)
		for i in dilim + 1:
			var u := float(i) / dilim * 2.0 - 1.0
			var a := deg_to_rad(merkez + u * yari_aci)
			var y: float = r[0] + (float(kenar.call(u)) * v if kenar.is_valid() else 0.0)
			kv.append(Vector3(sin(a) * float(r[1]), y, cos(a) * float(r[2]) + float(r[3])))
	for j in n - 1:
		for i in dilim:
			var a0 := j * (dilim + 1) + i
			var b0 := a0 + dilim + 1
			iv.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
	var nv := PackedVector3Array()
	nv.resize(kv.size())
	for t in range(0, iv.size(), 3):
		var nr := (kv[iv[t + 2]] - kv[iv[t]]).cross(kv[iv[t + 1]] - kv[iv[t]])
		for e in 3:
			nv[iv[t + e]] += nr
	# İki yüzlü: içi de görünür
	var m := kv.size()
	var tum := iv.duplicate()
	for t in range(0, iv.size(), 3):
		tum.append_array([m + iv[t], m + iv[t + 2], m + iv[t + 1]])
	for i in m:
		nv[i] = nv[i].normalized()
	for i in m:
		kv.append(kv[i])
		nv.append(-nv[i])
	# Renk her karenin ortasından okunur: şerit ve kenarlar keskin kalsın diye köşeler kareye özeldir
	var kk := PackedVector3Array()
	var nn := PackedVector3Array()
	for t in tum.size():
		kk.append(kv[tum[t]])
		nn.append(nv[tum[t]])
		var kare := (t % iv.size()) / 6
		var c: Color = boya.call((kare % dilim + 0.5) / dilim * 2.0 - 1.0, (kare / dilim + 0.5) / (n - 1))
		rv.append(c if t < iv.size() else c.darkened(0.35))
	var dizi := []
	dizi.resize(Mesh.ARRAY_MAX)
	dizi[Mesh.ARRAY_VERTEX] = kk
	dizi[Mesh.ARRAY_NORMAL] = nn
	dizi[Mesh.ARRAY_COLOR] = rv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi)
	return am

static func _bez_boya(renk: Color, renk2: Color, bicim: String, etek := false) -> Callable:
	return func(u: float, v: float) -> Color:
		var c := renk.darkened(0.08 + 0.08 * sin(u * 9.0))
		if bicim != "serit" and v > 0.86 and etek:
			return renk2.darkened(0.1)
		match bicim:
			"onluk": return renk2 if absf(u) < 0.16 else c
			"capraz": return renk2.darkened(0.12) if u > 0.0 else c
			"serit": return renk2 if int((u + 1.0) * 7.0) % 3 == 1 else c
		return c

## Tabard göğüs kısmı (Spine2 kemiği uzayında): önde ve arkada göğsü saran bez.
static func tabard_gogus(renk: Color, renk2: Color, bicim := "onluk") -> Node3D:
	var n := Node3D.new()
	n.name = "Tabard"
	var kum := _m(Color.WHITE, 0.95)
	var boya := _bez_boya(renk, renk2, bicim)
	var on := [[0.15, 0.165, 0.13, 0.03], [0.08, 0.18, 0.165, 0.02], [0.0, 0.19, 0.175, 0.015], [-0.1, 0.185, 0.165, 0.012], [-0.2, 0.175, 0.15, 0.01]]
	n.add_child(_p(_bez(on, 0.0, 62.0, boya), kum))
	var arka := [[0.15, 0.17, 0.16, 0.0], [0.05, 0.19, 0.19, 0.0], [-0.08, 0.185, 0.175, 0.005], [-0.2, 0.175, 0.15, 0.01]]
	n.add_child(_p(_bez(arka, 180.0, 58.0, boya), kum))
	return Silahlar._birlestir(n, "tabard_g_%s_%s_%s" % [bicim, renk.to_html(), renk2.to_html()])

## Etek (Hips kemiği uzayında): kültüre göre boyu, kesimi ve açıklığı değişir.
static func tabard_etek(renk: Color, renk2: Color, bicim := "onluk") -> Node3D:
	var n := Node3D.new()
	n.name = "Etek"
	var kum := _m(Color.WHITE, 0.95)
	var deri := _m(Color("3d281a"), 0.8)
	var boya := _bez_boya(renk, renk2, bicim, true)
	var boy := 0.36
	var aci := 50.0
	var kenar := Callable()
	match bicim:
		"sivri":
			boy = 0.34
			kenar = func(u: float) -> float: return -0.14 * (1.0 - absf(u))
		"kusak": boy = 0.46; aci = 74.0
		"kaftan": boy = 0.5; aci = 66.0
		"kurk": boy = 0.24; aci = 80.0
		"serit":
			boy = 0.26; aci = 84.0
			kenar = func(u: float) -> float: return 0.05 * absf(sin((u + 1.0) * 7.0 * PI / 2.0))
	var satir := func(z: float, kz: float) -> Array:
		return [[0.06, 0.178, z, kz], [-0.06, 0.205, z + 0.02, kz], [-0.06 - boy * 0.5, 0.232, z + 0.05, kz], [-0.03 - boy, 0.253, z + 0.072, kz], [-0.06 - boy, 0.255, z + 0.075, kz]]
	if bicim == "kurk":
		boya = func(u: float, v: float) -> Color: return KURK.darkened(0.08 + 0.05 * sin(u * 31.0) + 0.12 * v)
	if bicim == "kaftan":  # önü ortadan açık iki kanat ve arka
		for yan in [-1.0, 1.0]:
			n.add_child(_p(_bez(satir.call(0.175, 0.0), yan * 44.0, 34.0, boya, Callable(), 8), kum))
	else:
		n.add_child(_p(_bez(satir.call(0.19, 0.01), 0.0, aci, boya, kenar), kum))
	n.add_child(_p(_bez(satir.call(0.165, -0.005), 180.0, aci, boya, kenar), kum))
	# Bel: kemer ya da geniş kuşak
	var bel := 0.1 if bicim in ["kusak", "kaftan"] else 0.045
	var br := (renk2 if bicim in ["kusak", "kaftan"] else Color("3d281a"))
	n.add_child(_p(_bez([[0.03 + bel, 0.186, 0.178, 0.0], [0.03, 0.192, 0.192, 0.0]], 0.0, 180.0, func(_u, _v): return br, Callable(), 20), deri))
	var a := "tabard_e_%s_%s_%s" % [bicim, renk.to_html(), renk2.to_html()]
	var yeni := not Silahlar._aglar.has(a)
	var b := Silahlar._birlestir(n, a)
	if yeni:
		Silahlar._aglar[a] = _bacaga_bagla(Silahlar._aglar[a])
	(b.get_child(0) as MeshInstance3D).mesh = Silahlar._aglar[a]
	return b

## Eteğin kemikleri (etek_derisi sırası): 0 kalça, 1 sol uyluk (+X), 2 sağ uyluk. Aşağı indikçe bacağı izler.
static func _bacaga_bagla(m: ArrayMesh) -> ArrayMesh:
	var am := ArrayMesh.new()
	for s in m.get_surface_count():
		var d := m.surface_get_arrays(s)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var bv := PackedInt32Array()
		var wv := PackedFloat32Array()
		for p in v:
			var bacak := 0.85 * smoothstep(0.02, -0.28, p.y) * (1.0 if p.z > 0.0 else 0.4)
			var sol := smoothstep(-0.1, 0.1, p.x)
			bv.append_array([0, 1, 2, 0])
			wv.append_array([1.0 - bacak, bacak * sol, bacak * (1.0 - sol), 0.0])
		d[Mesh.ARRAY_BONES] = bv
		d[Mesh.ARRAY_WEIGHTS] = wv
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		am.surface_set_material(s, m.surface_get_material(s))
	return am

static var _etek_deri := {}
static func etek_derisi(model_adi: String, isk: Skeleton3D) -> Skin:
	if not _etek_deri.has(model_adi):
		var sk := Skin.new()
		var kalca := isk.get_bone_global_rest(isk.find_bone("mixamorig_Hips"))
		for ad in ["mixamorig_Hips", "mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"]:
			sk.add_named_bind(ad, isk.get_bone_global_rest(isk.find_bone(ad)).affine_inverse() * kalca)
		_etek_deri[model_adi] = sk
	return _etek_deri[model_adi]

## Kuzeylilerin omuz kürkü (Spine2 uzayında)
static func kurk_yaka() -> Node3D:
	var n := Node3D.new()
	n.name = "KurkYaka"
	var boya := func(u: float, v: float) -> Color: return KURK.darkened(0.05 + 0.05 * sin(u * 41.0) + 0.15 * v)
	var tuy := func(u: float) -> float: return -0.025 * absf(sin(u * 23.0))
	n.add_child(_p(_bez([[0.21, 0.09, 0.1, -0.005], [0.2, 0.15, 0.145, -0.005], [0.15, 0.225, 0.19, 0.0], [0.05, 0.27, 0.215, 0.0]], 180.0, 180.0, boya, tuy, 26), _m(Color.WHITE, 1.0)))
	return Silahlar._birlestir(n, "pelerin_yaka")

## Pelerin (Spine2 uzayında): omuzlardan sırta dökülür, kıvrımlıdır.
static func pelerin(tur: String, renk: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Pelerin"
	var ana := KURK if tur == "kurk" else renk.darkened(0.2)
	var kum := _m(Color.WHITE, 1.0)
	var boya := func(u: float, v: float) -> Color: return ana.darkened(0.1 + 0.16 * sin(u * 14.0) * v)
	# Aşağı indikçe genişleyen ve dalgalanan yüzey
	var satirlar := [[0.17, 0.13, 0.13, -0.02], [0.1, 0.2, 0.19, -0.02], [-0.15, 0.225, 0.22, -0.03], [-0.45, 0.255, 0.25, -0.05], [-0.8, 0.3, 0.28, -0.08]]
	n.add_child(_p(_bez(satirlar, 180.0, 82.0, boya, func(u: float) -> float: return 0.05 * cos(u * PI), 16), kum))
	var yb := ana.darkened(0.1)
	n.add_child(_p(_bez([[0.21, 0.1, 0.1, -0.015], [0.16, 0.16, 0.15, -0.015], [0.1, 0.205, 0.195, -0.02]], 180.0, 112.0, func(_u, _v): return yb), kum))
	return Silahlar._birlestir(n, "pelerin_%s_%s" % [tur, renk.to_html()])

## Kalkan şekilleri (sol ön kol uzayında, Silahlar.kalkan ile aynı yerleşim: yüz +Z).
static func kalkan(sekil: String, renk: Color, renk2: Color, uzun := false) -> Node3D:
	if sekil == "yuvarlak" or sekil == "":
		return Silahlar.kalkan(renk, renk2, uzun)
	var n := Node3D.new()
	n.name = "Kalkan"
	var yuz := _m(renk, 0.8)
	var kenar := _m(Color("6f6a62"), 0.45, 0.85)
	var arma := _m(renk2, 0.8)
	match sekil:
		"ucgen":  # üstü düz, altı sivri (şövalye kalkanı)
			var ust := BoxMesh.new(); ust.size = Vector3(0.58, 0.36, 0.035)
			n.add_child(_p(ust, yuz, Vector3(0, 0.14, 0)))
			var alt := PrismMesh.new(); alt.size = Vector3(0.58, 0.42, 0.035)
			n.add_child(_p(alt, yuz, Vector3(0, -0.25, 0), Vector3(0, 0, 180)))
			var cizgi := BoxMesh.new(); cizgi.size = Vector3(0.62, 0.03, 0.045)
			n.add_child(_p(cizgi, kenar, Vector3(0, 0.33, 0)))
			var dik := BoxMesh.new(); dik.size = Vector3(0.1, 0.62, 0.01)
			n.add_child(_p(dik, arma, Vector3(0, 0.0, 0.02)))
			var yat := BoxMesh.new(); yat.size = Vector3(0.5, 0.09, 0.01)
			n.add_child(_p(yat, arma, Vector3(0, 0.12, 0.021)))
		"badem":  # uzun damla
			var ust2 := _kure(0.3)
			n.add_child(_p(ust2, yuz, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3(1, 0.75, 0.06)))
			var alt2 := PrismMesh.new(); alt2.size = Vector3(0.58, 0.75, 0.035)
			n.add_child(_p(alt2, yuz, Vector3(0, -0.2, 0), Vector3(0, 0, 180)))
			var dik2 := BoxMesh.new(); dik2.size = Vector3(0.08, 0.9, 0.01)
			n.add_child(_p(dik2, arma, Vector3(0, -0.05, 0.02)))
			var gobek := _kure(0.06)
			n.add_child(_p(gobek, kenar, Vector3(0, 0.12, 0.02)))
		"dikdortgen":  # büyük, kavisli dikdörtgen
			for i in 3:
				var dilim := BoxMesh.new(); dilim.size = Vector3(0.2, 0.95, 0.035)
				var x := (i - 1) * 0.19
				n.add_child(_p(dilim, yuz, Vector3(x, 0, -absf(x) * 0.35), Vector3(0, -x * 90.0, 0)))
			var bant := BoxMesh.new(); bant.size = Vector3(0.6, 0.035, 0.05)
			n.add_child(_p(bant, kenar, Vector3(0, 0.46, -0.02)))
			n.add_child(_p(bant, kenar, Vector3(0, -0.46, -0.02)))
			var gobek2 := _kure(0.07)
			n.add_child(_p(gobek2, kenar, Vector3(0, 0, 0.025)))
			var kanat := BoxMesh.new(); kanat.size = Vector3(0.07, 0.8, 0.01)
			n.add_child(_p(kanat, arma, Vector3(0, 0, 0.02)))
	return Silahlar._birlestir(n, "kalkan_%s_%s_%s" % [sekil, renk.to_html(), renk2.to_html()])

const KALKAN_Z := -90.0

## Modele göre takma noktaları (kemik uzayında konum düzeltmesi).
const KUKULETA_OLCEK := {"sovalye": Vector3(1.2, 1.2, 1.32), "okcu": Vector3(1.12, 1.12, 1.2)}
const BAS_KAYMA := {"paladin": Vector3(0, 0.0, 0.01), "sovalye": Vector3(0, -0.045, 0.015), "okcu": Vector3(0, -0.02, 0.005)}

# ---------------------------------------------------------------- oyuncunun saçı ve sakalı (baş kemiği uzayı, paladin başı)

const SAC_TIPLERI := ["Kısa", "Kazıtılmış", "Omuz hizası", "Uzun", "At kuyruğu", "Örgülü", "Tepe topuzu"]
const SAKAL_TIPLERI := ["Yok", "Kirli sakal", "Bıyık", "Keçi sakalı", "Kısa sakal", "Gür sakal", "Uzun sakal"]
static var _sac_mat := {}

static func sac_malzeme(renk: Color) -> ShaderMaterial:
	var a := renk.to_html()
	if not _sac_mat.has(a):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shader/sac.gdshader")
		m.set_shader_parameter("renk", renk)
		_sac_mat[a] = m
	return _sac_mat[a]

## Baş ölçüleri (paladin, baş kemiği uzayı, köşe noktalarından ölçüldü):
## çene y≈-0.03, ağız (0, 0.02, 0.104), burun ucu z≈0.124, tepe y≈0.184; y=0.09'da x ±0.072, z -0.083..0.11.
const BAS_MERKEZ := Vector3(0, 0.08, 0.012)
const BAS_YARI := Vector3(0.074, 0.105, 0.097)

## Saç perdesi: başın arkasını tepeden saran, sonra dümdüz aşağı dökülen tek parça yüzey.
## aci: 0 = ense, ±aci_max = kulak önü. UV.x yay boyunca, UV.y yukarıdan aşağı.
static func _sac_perdesi(aci_max: float, ust: float, alt: float, kabarma := 1.07) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var SU := 18
	var SV := 14
	for j in SV + 1:
		var v := float(j) / SV
		var y := lerpf(ust, alt, v)
		for i in SU + 1:
			var u := float(i) / SU
			var rad := deg_to_rad(lerpf(-aci_max, aci_max, u))
			var k := 1.0
			if y > BAS_MERKEZ.y:
				k = sqrt(maxf(0.0, 1.0 - pow((y - BAS_MERKEZ.y) / (BAS_YARI.y * 1.0), 2)))
			var acil := maxf(0.0, BAS_MERKEZ.y - y) * 0.12
			var rx := BAS_YARI.x * k * kabarma + acil
			var rz := BAS_YARI.z * k * kabarma + acil
			# Ön kenarda (kulak önü) saç yüzden biraz geri çekilir
			var on := pow(absf(u - 0.5) * 2.0, 6.0)
			var p := Vector3(sin(rad) * rx, y, BAS_MERKEZ.z - cos(rad) * rz - on * 0.012)
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3(sin(rad), 0.25, -cos(rad)).normalized())
			st.add_vertex(p)
	for j in SV:
		for i in SU:
			var a0 := j * (SU + 1) + i
			var b0 := a0 + SU + 1
			st.add_index(a0); st.add_index(a0 + 1); st.add_index(b0)
			st.add_index(a0 + 1); st.add_index(b0 + 1); st.add_index(b0)
	return st.commit()

## Sakal perdesi: çene hattı boyunca (0 = çene ucu) aşağı ve hafif öne dökülen yüzey.
static func _sakal_perdesi(boy: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var SU := 16
	var SV := 8
	for j in SV + 1:
		var v := float(j) / SV
		for i in SU + 1:
			var u := float(i) / SU
			var aci := lerpf(-88.0, 88.0, u)
			var rad := deg_to_rad(aci)
			var yan := absf(sin(rad))
			var uz := boy * (1.0 - yan * 0.6)
			var ust := 0.004 + yan * 0.045
			var y := ust - v * uz
			var r := 1.0 - v * 0.35 * (1.0 - yan)
			var p := Vector3(sin(rad) * 0.069 * r, y, 0.028 + cos(rad) * 0.078 + v * uz * 0.25)
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3(sin(rad), -0.2, cos(rad)).normalized())
			st.add_vertex(p)
	for j in SV:
		for i in SU:
			var a0 := j * (SU + 1) + i
			var b0 := a0 + SU + 1
			st.add_index(a0); st.add_index(b0); st.add_index(a0 + 1)
			st.add_index(a0 + 1); st.add_index(b0); st.add_index(b0 + 1)
	return st.commit()

## Saç: 0 kısa ve 1 kazıtılmış dokuyla yapılır (null döner); diğerlerine saç perdesi ya da tutam eklenir.
static func sac(tip: int, renk: Color) -> Node3D:
	if tip <= 1:
		return null
	var n := Node3D.new()
	n.name = "Sac"
	var m := sac_malzeme(renk)
	match tip:
		2:  # omuz hizası
			n.add_child(_p(_sac_perdesi(100.0, 0.172, -0.06), m))
		3:  # uzun: sırta dökülür
			n.add_child(_p(_sac_perdesi(102.0, 0.172, -0.2), m))
		4:  # at kuyruğu: toplanmış saç, ensede bağ, sarkan kuyruk
			n.add_child(_p(_kure(0.017), m, Vector3(0, 0.1, -0.098)))
			n.add_child(_p(_silindir(0.017, 0.006, 0.2, 10), m, Vector3(0, -0.005, -0.112), Vector3(-8, 0, 0)))
		5:  # ensede iki örgü
			for yan in [-1.0, 1.0]:
				for i in 12:
					n.add_child(_p(_kure(0.0115 - i * 0.0004), m, Vector3(yan * 0.032, 0.085 - i * 0.015, -0.09 - i * 0.002), Vector3(0, 0, yan * 25.0), Vector3(1, 1.5, 0.9)))
		6:  # tepe topuzu
			n.add_child(_p(_kure(0.027), m, Vector3(0, 0.178, -0.04), Vector3.ZERO, Vector3(1, 0.85, 1)))
	return n

## Sakal: kısa olanlar yüze boyanır (ten.gdshader); gür ve uzun olanlara çene hattı boyunca sakal perdesi eklenir.
static func sakal(tip: int, renk: Color) -> Node3D:
	if tip < 5:
		return null
	var n := Node3D.new()
	n.name = "Sakal"
	n.add_child(_p(_sakal_perdesi(0.04 if tip == 5 else 0.12), sac_malzeme(renk)))
	return n
