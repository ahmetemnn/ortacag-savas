extends RefCounted
## 1.4 at görünümü: don (kürk rengi), nişaneler ve koşum. Dokuz yüzeyli model tek yüzeye indirilir,
## renkler köşelere yazılır; ağlar önbellekte paylaşılır. İskelet ve animasyonlara dokunmaz.

## [gövde, bacak ucu, yele/kuyruk, burun, benek (0-1)]
const DONLAR := {
	"doru": [Color("56331e"), Color("1d1714"), Color("17120f"), Color("2a1e18"), 0.0],
	"kara": [Color("2b2523"), Color("1c1817"), Color("131010"), Color("1b1716"), 0.0],
	"al": [Color("693a24"), Color("5a321d"), Color("52291a"), Color("5c3426"), 0.0],
	"kula": [Color("94784f"), Color("33271d"), Color("1f1813"), Color("4a3a2c"), 0.0],
	"kir": [Color("a39f97"), Color("6b6864"), Color("8f8c86"), Color("4b4745"), 1.0],
	"demirkiri": [Color("6f6e6e"), Color("2c2b2c"), Color("2a292a"), Color("2b2a2b"), 0.8],
	"yagiz_doru": [Color("422a1d"), Color("19130f"), Color("120e0c"), Color("241913"), 0.0],
	"izabel": [Color("9c7544"), Color("8c683d"), Color("c0b190"), Color("7d5f48"), 0.0],
}
const SIRA := ["doru", "yagiz_doru", "al", "doru", "kara", "kula", "kir", "demirkiri", "izabel"]
const EYER_DERI := Color("4f301c")
const KECE := Color("a4906c")

static var _govdeler := {}
static var _kosumlar := {}
static var _kurk: StandardMaterial3D
static var _bez: StandardMaterial3D

static func don_sec(sayi: int) -> String:
	return SIRA[posmod(sayi, SIRA.size())]

static func _gurultu(p: Vector3) -> float:
	var s := sin(p.x * 12.9898 + p.y * 78.233 + p.z * 37.719) * 43758.5453
	return s - floorf(s)

## Kürk: boyuna uzanan ince tüy izleri. Küçük, renksiz ve bir kez üretilir.
static func _kurk_malzeme() -> StandardMaterial3D:
	if _kurk == null:
		var r := RandomNumberGenerator.new()
		r.seed = 41
		var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
		im.fill(Color(0.93, 0.93, 0.93))
		for i in 420:
			var x := r.randi() % 64
			var y := r.randi() % 64
			var t := r.randf_range(0.8, 1.0)
			for k in r.randi_range(4, 12):
				im.set_pixel((x + k) % 64, y, Color(t, t, t))
		im.generate_mipmaps()
		_kurk = StandardMaterial3D.new()
		_kurk.vertex_color_use_as_albedo = true
		_kurk.vertex_color_is_srgb = true
		_kurk.albedo_texture = ImageTexture.create_from_image(im)
		_kurk.roughness = 0.62
	return _kurk

static func _bez_malzeme() -> StandardMaterial3D:
	if _bez == null:
		_bez = StandardMaterial3D.new()
		_bez.vertex_color_use_as_albedo = true
		_bez.vertex_color_is_srgb = true
		_bez.roughness = 0.88
		_bez.disable_receive_shadows = true  # gövdenin gölgesi beze çizgi çizgi düşüyordu
		_bez.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _bez

## Gövde ağı. nisan: 0 yok, 1 alın akıtması, 2 akıtma ve iki seki, 3 dört seki
static func govde(kaynak: Mesh, don: String, nisan: int) -> ArrayMesh:
	var anahtar := "%s_%d" % [don, nisan]
	if _govdeler.has(anahtar):
		return _govdeler[anahtar]
	var d: Array = DONLAR[don]
	var kv := PackedVector3Array()
	var nv := PackedVector3Array()
	var rv := PackedColorArray()
	var uv := PackedVector2Array()
	var bv := PackedInt32Array()
	var wv := PackedFloat32Array()
	var iv := PackedInt32Array()
	for s in kaynak.get_surface_count():
		var a := kaynak.surface_get_arrays(s)
		var ad := String(kaynak.surface_get_material(s).resource_name)
		var bas := kv.size()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		kv.append_array(v)
		nv.append_array(n)
		bv.append_array(a[Mesh.ARRAY_BONES])
		wv.append_array(a[Mesh.ARRAY_WEIGHTS])
		for i in a[Mesh.ARRAY_INDEX]:
			iv.append(bas + i)
		for i in v.size():
			var p := v[i]
			uv.append(Vector2(p.z, p.y + p.x * 0.5) * 0.9)
			rv.append(_renk(ad, p, n[i], d, nisan))
	var dizi := []
	dizi.resize(Mesh.ARRAY_MAX)
	dizi[Mesh.ARRAY_VERTEX] = kv
	dizi[Mesh.ARRAY_NORMAL] = nv
	dizi[Mesh.ARRAY_COLOR] = rv
	dizi[Mesh.ARRAY_TEX_UV] = uv
	dizi[Mesh.ARRAY_BONES] = bv
	dizi[Mesh.ARRAY_WEIGHTS] = wv
	dizi[Mesh.ARRAY_INDEX] = iv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi, [], _uzak_agi(dizi))
	am.surface_set_material(0, _kurk_malzeme())
	_govdeler[anahtar] = am
	return am

## Uzaktaki atın seyrek ağları. Şekil bütün donlarda aynı olduğundan bir kez hesaplanır.
static var _uzak := {}
static func _uzak_agi(dizi: Array) -> Dictionary:
	if _uzak.is_empty():
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, dizi)
		im.generate_lods(25.0, 60.0, [])
		for i in im.get_surface_lod_count(0):
			_uzak[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
	return _uzak

static func _renk(ad: String, p: Vector3, n: Vector3, d: Array, nisan: int) -> Color:
	var g := _gurultu(p.snapped(Vector3.ONE * 0.02))
	match ad:
		&"Eye_White": return Color("3a2c22")
		&"Eye_Black": return Color("0b0908")
		&"Hooves": return Color("3a322b").lerp(Color("5d5246"), g * 0.5)
		&"Hair": return (d[2] as Color).lerp((d[2] as Color).lightened(0.18), g * 0.7)
		&"Veter_Blaze": return Color("e4ddcd") if nisan > 0 else (d[0] as Color)
		&"Muzzle": return d[3]
	var c: Color = d[0]
	if ad == "Main_Dark":  # kulak içi ve yüz gölgesi
		c = c.darkened(0.22)
	# Sırt güneşte açılır, karın altı ve bacak arası koyulur
	c = c.lightened(0.07 * maxf(0.0, n.y)) if n.y > 0.0 else c.darkened(0.32 * -n.y)
	if absf(p.x) < 0.3 and p.y < 2.4 and n.x * signf(p.x) < 0.0:
		c = c.darkened(0.25)
	# Kır donda sağrı ve omuzda benekler
	if float(d[4]) > 0.0 and p.y > 1.7:
		c = c.darkened(0.3 * float(d[4]) * smoothstep(0.45, 0.9, _gurultu(p.snapped(Vector3.ONE * 0.22))))
	# Bacaklar dizden aşağı koyulaşır
	c = c.lerp(d[1], 1.0 - smoothstep(0.75, 1.75, p.y + g * 0.15))
	if nisan >= 2 and p.y < 0.62 and (nisan == 3 or p.z < 0.0):
		c = Color("d9d2c4")
	# Burun ve ağız çevresi
	if p.z > 2.9 and p.y > 3.0:
		c = c.lerp(d[3], smoothstep(3.05, 3.35, p.z) * 0.8)
	return c.lerp(c.darkened(0.12), g)

## Gövde kesiti: her z diliminde sırt yüksekliği, yarı genişlik ve merkezden (0, KESIT_Y) çevreye
## gerçek uzaklıklar (0 yukarı, 90 yana). Örtü bu ölçülere oturur, gövde bezi delmez.
const KESIT_Y := 2.5
const KESIT_Z0 := -1.86
const KESIT_ADIM := 0.12
const KESIT_ACI := 10
static var _kesit := []
static func _kesit_cikar(kaynak: Mesh) -> void:
	var a := kaynak.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ham := []
	for k in 29:
		var z := KESIT_Z0 + k * KESIT_ADIM
		var ust := 0.0
		var gen := 0.0
		var isin := PackedFloat32Array()
		isin.resize(KESIT_ACI)
		for t in range(0, ix.size(), 3):
			# Üçgenin z düzlemiyle kesişimi: en çok iki uçlu bir doğru parçası
			var uc := []
			for e in 3:
				var p := v[ix[t + e]]
				var q := v[ix[t + (e + 1) % 3]]
				if (p.z - z) * (q.z - z) <= 0.0 and not is_equal_approx(p.z, q.z):
					uc.append(p.lerp(q, (z - p.z) / (q.z - p.z)))
			for r: Vector3 in uc:
				if r.y > 1.95:
					gen = maxf(gen, absf(r.x))
				if absf(r.x) < 0.12:
					ust = maxf(ust, r.y)
			if uc.size() < 2:
				continue
			var m := Vector2(0, KESIT_Y)
			for n in KESIT_ACI:
				var aci := maxf(PI * 0.5 * n / (KESIT_ACI - 1), 0.04)  # tam orta çizgi dikişe denk gelip boşa düşer
				var c = Geometry2D.segment_intersects_segment(m, m + Vector2(sin(aci), cos(aci)) * 1.45, Vector2(uc[0].x, uc[0].y), Vector2(uc[1].x, uc[1].y))
				if c != null:
					isin[n] = maxf(isin[n], m.distance_to(c))
		for n in KESIT_ACI:  # boyun hizasında ışın boşa çıkarsa komşu ölçü
			if isin[n] == 0.0:
				isin[n] = isin[n - 1] if n > 0 and isin[n - 1] > 0.0 else 0.8
		ham.append([ust, gen, isin])
	# Komşu dilimlerin en genişi: iki dilim arasında kalan kabarıklık da örtülür
	for k in ham.size():
		var enb: Array = [ham[k][0], ham[k][1], ham[k][2].duplicate()]
		for d in [maxi(k - 1, 0), mini(k + 1, ham.size() - 1)]:
			for n in KESIT_ACI:
				enb[2][n] = maxf(enb[2][n], lerpf(ham[k][2][n], ham[d][2][n], 0.6))
		_kesit.append(enb)

static func _dilim(z: float) -> Vector2:
	var f := clampf((z - KESIT_Z0) / KESIT_ADIM, 0.0, _kesit.size() - 1.001)
	return Vector2(int(f), f - int(f))

## x: sırt yüksekliği, y: yarı genişlik
static func _kesit_al(z: float) -> Vector2:
	var d := _dilim(z)
	return Vector2(lerpf(_kesit[int(d.x)][0], _kesit[int(d.x) + 1][0], d.y), lerpf(_kesit[int(d.x)][1], _kesit[int(d.x) + 1][1], d.y))

## Gövde yüzeyinin pay kadar dışında nokta; aci 0 sırt, 1 yan
static func _yuzey(z: float, aci: float, pay: float) -> Vector3:
	var d := _dilim(z)
	var f := clampf(aci, 0.0, 1.0) * (KESIT_ACI - 1)
	var n := mini(int(f), KESIT_ACI - 2)
	var r := 0.0
	for k in 2:
		var s: PackedFloat32Array = _kesit[int(d.x) + k][2]
		r += lerpf(s[n], s[n + 1], f - n) * (d.y if k == 1 else 1.0 - d.y)
	r += pay
	return Vector3(sin(aci * PI * 0.5) * r, KESIT_Y + cos(aci * PI * 0.5) * r, z)

## Gövde kemikleri boyunca ağırlık: örtü dörtnalda sırtla birlikte bükülür
const OMURGA := [[-1.43, &"Back"], [-0.72, &"Torso"], [0.09, &"Torso2"], [1.02, &"Torso3"]]

class Orucu:
	var kv := PackedVector3Array()
	var rv := PackedColorArray()
	var bv := PackedInt32Array()
	var wv := PackedFloat32Array()
	var iv := PackedInt32Array()
	var kemikler := {}
	func kose(p: Vector3, c: Color) -> int:
		var a := 0
		while a < OMURGA.size() - 2 and p.z > OMURGA[a + 1][0]:
			a += 1
		var t := clampf((p.z - OMURGA[a][0]) / (OMURGA[a + 1][0] - OMURGA[a][0]), 0.0, 1.0)
		kv.append(p)
		rv.append(c)
		bv.append_array([kemikler[OMURGA[a][1]], kemikler[OMURGA[a + 1][1]], 0, 0])
		wv.append_array([1.0 - t, t, 0.0, 0.0])
		return kv.size() - 1
	func dortgen(a: int, b: int, c: int, d: int) -> void:
		iv.append_array([a, b, c, b, d, c])

## Sırtı saran bez yüzey. z0..z1 arası; etek: sırttan aşağı inen yükseklik (dilim başına dalgalı kenar)
static func _ortu(o: Orucu, z0: float, z1: float, alt: float, pay: float, renk: Color, renk2: Color, disli: float, SZ: int) -> void:
	# Yarı yaydaki sıralar; son üçü keskin kenar şeridi için
	var yay := [0.0, 0.08, 0.16, 0.24, 0.32, 0.4, 0.49, 0.58, 0.72, 0.86, 0.93, 0.931, 1.0]
	var SA := yay.size() - 1
	var ilk := o.kv.size()
	for i in SZ + 1:
		var u := float(i) / SZ
		var z := lerpf(z0, z1, u)
		var k := _kesit_al(z)
		var y1 := alt - disli * (0.5 + 0.5 * cos(u * TAU * float(SZ) / 4.0))
		for j in SA * 2 + 1:
			var w := signf(j - SA)
			var h: float = yay[absi(j - SA)]
			var p: Vector3
			if h <= 0.58:  # sırtın kavisi
				p = _yuzey(z, h / 0.58, pay + 0.07 * smoothstep(-0.2, -1.2, z))  # sağrı dörtnalda kabarır
			else:  # yanlardan dökülen etek, hafif dalgalı
				var t := (h - 0.58) / 0.42
				var bol := pay + 0.07 * smoothstep(-0.2, -1.2, z)
				var yan := _yuzey(z, 1.0, bol)
				p = Vector3(lerpf(yan.x, maxf(yan.x, k.y + bol), minf(t * 2.0, 1.0)) + t * 0.06 + sin(u * 23.0) * 0.025 * t, lerpf(yan.y, y1, t), z)
			p.x *= signf(w)
			var c := renk
			if h > 0.9305:
				c = renk2
			c = c.darkened(0.1 * (0.5 + 0.5 * sin(u * 23.0)) * h)
			o.kose(p, c)
	var en := SA * 2 + 1
	for i in SZ:
		for j in SA * 2:
			var a := ilk + i * en + j
			o.dortgen(a, a + en, a + 1, a + en + 1)

## Oval kesitli halka parça (kolan, göğüslük): yalnız dış yüzü çizilir
static func _kusak(o: Orucu, z: float, en: float, renk: Color) -> void:
	var k := _kesit_al(z)
	var ilk := o.kv.size()
	for i in 17:
		var a := TAU * i / 16.0
		for s in 2:
			var zs := z + (s - 0.5) * en
			var p := _yuzey(zs, 1.0 - absf(1.0 - absf(wrapf(a, -PI, PI)) / (PI * 0.5)), 0.075)
			if cos(a) < 0.0:  # karın altı
				p.y = lerpf(KESIT_Y, 1.98, -cos(a))
				p.x = maxf(k.y, _yuzey(zs, 1.0, 0.0).x) * absf(sin(a)) + 0.05 * absf(sin(a))
			p.x *= signf(sin(a)) if absf(sin(a)) > 0.001 else 0.0
			o.kose(p, renk)
	for i in 16:
		var a := ilk + i * 2
		o.dortgen(a, a + 1, a + 2, a + 3)

static func _eyer(o: Orucu, renk: Color) -> void:
	# Oturak ortada alçak, önde ve arkada kaşlar yüksek
	var ilk := o.kv.size()
	var profil := [[-0.62, 0.34, 0.24], [-0.5, 0.4, 0.34], [-0.34, 0.17, 0.44], [0.0, 0.11, 0.46], [0.3, 0.16, 0.4], [0.46, 0.38, 0.26], [0.56, 0.3, 0.18]]
	for pr in profil:
		var k := _kesit_al(pr[0])
		for j in 9:
			var a := (float(j) / 8.0 - 0.5) * PI
			var p := Vector3(sin(a) * float(pr[2]), k.x - 0.1 + (float(pr[1]) + 0.1) * cos(a), pr[0])
			o.kose(p, renk.lightened(0.12 * cos(a)))
	for i in profil.size() - 1:
		for j in 8:
			var a := ilk + i * 9 + j
			o.dortgen(a, a + 9, a + 1, a + 10)
	for x in [-1.0, 1.0]:  # yan kanat ve üzengi kayışı
		var f := o.kv.size()
		for pq in [[-0.4, 0.28], [0.44, 0.28], [-0.38, 0.52], [0.44, 0.52], [-0.34, 0.76], [0.4, 0.76], [-0.2, 1.0], [0.26, 1.0], [-0.04, 1.18], [0.1, 1.18]]:
			var p := _yuzey(pq[0], pq[1], 0.13)
			if float(pq[1]) > 1.0:  # yandan sonra düz sarkar
				p = _yuzey(pq[0], 1.0, 0.14) - Vector3(0, float(pq[1]) - 1.0, 0)
			p.x *= x
			o.kose(p, renk.darkened(0.04 + 0.12 * float(pq[1])))
		for r in 4:
			o.dortgen(f + r * 2, f + r * 2 + 1, f + r * 2 + 2, f + r * 2 + 3)

## Koşum ağı: tur 0 küçük eyer örtüsü, 1 yarım örtü, 2 dizlere inen savaş örtüsü
static func kosum(kaynak: Mesh, deri: Skin, isk: Skeleton3D, tur: int, renk: Color, renk2: Color) -> ArrayMesh:
	var anahtar := "%d_%s_%s" % [tur, renk.to_html(false), renk2.to_html(false)]
	if _kosumlar.has(anahtar):
		return _kosumlar[anahtar]
	if _kesit.is_empty():
		_kesit_cikar(kaynak)
	var o := Orucu.new()
	for i in deri.get_bind_count():
		var ad := String(deri.get_bind_name(i))
		o.kemikler[ad if ad != "" else String(isk.get_bone_name(deri.get_bind_bone(i)))] = i
	match tur:
		0: _ortu(o, -0.75, 0.7, 2.45, 0.045, renk.lerp(KECE, 0.35), renk2, 0.0, 8)
		1: _ortu(o, -1.5, 0.85, 2.2, 0.045, renk, renk2, 0.18, 12)
		2: _ortu(o, -1.75, 1.3, 1.55, 0.06, renk, renk2, 0.22, 16)
	if tur < 2:
		_kusak(o, 0.45, 0.13, EYER_DERI.darkened(0.25))
	_eyer(o, EYER_DERI)
	# Düzgün normal: komşu üçgenlerden
	var nv := PackedVector3Array()
	nv.resize(o.kv.size())
	for t in range(0, o.iv.size(), 3):
		var n := (o.kv[o.iv[t + 2]] - o.kv[o.iv[t]]).cross(o.kv[o.iv[t + 1]] - o.kv[o.iv[t]])
		for e in 3:
			nv[o.iv[t + e]] += n
	for i in nv.size():
		nv[i] = nv[i].normalized() if nv[i].length_squared() > 1e-12 else Vector3.UP
	var dizi := []
	dizi.resize(Mesh.ARRAY_MAX)
	dizi[Mesh.ARRAY_VERTEX] = o.kv
	dizi[Mesh.ARRAY_NORMAL] = nv
	dizi[Mesh.ARRAY_COLOR] = o.rv
	dizi[Mesh.ARRAY_BONES] = o.bv
	dizi[Mesh.ARRAY_WEIGHTS] = o.wv
	dizi[Mesh.ARRAY_INDEX] = o.iv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi)
	am.surface_set_material(0, _bez_malzeme())
	_kosumlar[anahtar] = am
	return am
