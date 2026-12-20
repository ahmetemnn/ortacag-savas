extends RefCounted
## Konuşlanmış ahşap kuşatma kulesi (merdivenin yerine).
## Yerel eksen: x = 0 merkez, z = 0 surun ön yüzü (sur z < 0 tarafında), y = 0 zemin.
## Kule 3.6 m genişlikte, z = 0..6.5 arasında durur. İçinden geçen 2.4 m genişlikte
## çarpışmalı rampa (z = 6.5, y = 0) noktasından (z = 0, y = 5) noktasına çıkar;
## önde surun üstüne uzanan düz geçiş platformu (z = 0..-1.3, y = 5) vardır.
## Mobil: bütün görsel tek ArrayMesh + tek köşe renkli malzeme (tek çizim çağrısı),
## arka yüzler ayıklanır, doku yok; ağ ve malzeme bütün kuleler arasında paylaşılır.
## Çarpışma yalnız 4 kutu: rampa, platform, iki yan siper.

const GENISLIK := 3.6
const RAMPA_GENISLIK := 2.4
const RAMPA_Z := 6.5          # rampanın zemine değdiği z
const SUR_H := 5.0            # rampanın ve platformun üst yüzü
const PLATFORM_Z := -1.3      # geçiş platformunun sur üstündeki ucu
const KULE_H := 7.6           # çatı kirişlerinin üstü
const SIPER_H := 1.1          # yan siperin rampa yüzeyinden yüksekliği
const SIPER_X := 1.25         # yan siperin orta düzlemi (kalınlık 0.1: 1.2..1.3)
const RAMPA_KALINLIK := 0.3

const _AHSAP := Color(0.36, 0.25, 0.15)
const _TAHTA := Color(0.5, 0.36, 0.22)
const _DERI := Color(0.55, 0.42, 0.29)
const _DEMIR := Color(0.2, 0.2, 0.22)

static var _ag: ArrayMesh
static var _malzeme: StandardMaterial3D

## Rampa yüzeyinin z'deki yüksekliği (z = 0..6.5 dışında sınırlanır).
static func rampa_y(z: float) -> float:
	return SUR_H * clampf((RAMPA_Z - z) / RAMPA_Z, 0.0, 1.0)

## Rampanın eğim açısı (radyan, ~37.6°; CharacterBody3D varsayılan 45° sınırının altında).
static func egim() -> float:
	return atan2(SUR_H, RAMPA_Z)

static func kur() -> Node3D:
	var kok := Node3D.new()
	kok.name = "KusatmaKulesi"
	kok.set_meta("rampa_alt", Vector3(0, 0, RAMPA_Z))
	kok.set_meta("rampa_ust", Vector3(0, SUR_H, 0))
	kok.set_meta("platform_ucu", Vector3(0, SUR_H, PLATFORM_Z))
	var mi := MeshInstance3D.new()
	mi.name = "Govde"
	mi.mesh = _govde_agi()
	mi.material_override = _govde_malzemesi()
	kok.add_child(mi)
	kok.add_child(_carpisma())
	return kok

# ---------------------------------------------------------------- çarpışma

static func _carpisma() -> StaticBody3D:
	var g := StaticBody3D.new()
	g.name = "Carpisma"
	var a := egim()
	var bs := Basis(Vector3.RIGHT, a)  # +z aşağı-öne, +y eğim normali
	var n := bs.y
	var boy := Vector2(SUR_H, RAMPA_Z).length()
	var orta := Vector3(0, SUR_H * 0.5, RAMPA_Z * 0.5)
	# Rampa: üst yüzü tam (6.5, 0) - (0, 5) doğrusunda. Alt uç 0.4 m zemine gömülü
	# uzatılır ki girişte basamak oluşmasın (yüzey doğrusu değişmez).
	var uzatma := 0.4
	_kutu_sekli(g, "Rampa", Vector3(RAMPA_GENISLIK, RAMPA_KALINLIK, boy + uzatma),
		Transform3D(bs, orta - n * RAMPA_KALINLIK * 0.5 + bs.z * uzatma * 0.5))
	# Geçiş platformu: z = 0..-1.3, üstü y = 5.
	var pk := 0.3
	_kutu_sekli(g, "Platform", Vector3(RAMPA_GENISLIK, pk, -PLATFORM_Z),
		Transform3D(Basis.IDENTITY, Vector3(0, SUR_H - pk * 0.5, PLATFORM_Z * 0.5)))
	# Yan siperler: rampa boyunca dikey paralelkenar levha (z = 0..6.5 dışına taşmaz),
	# yüzeyin 0.3 m altından SIPER_H üstüne.
	for taraf: float in [-1.0, 1.0]:
		var cs := CollisionShape3D.new()
		cs.name = "SiperSol" if taraf < 0 else "SiperSag"
		var cv := ConvexPolygonShape3D.new()
		cv.points = PackedVector3Array(_siper_koseleri(taraf * SIPER_X, 0.1, -RAMPA_KALINLIK, SIPER_H))
		cs.shape = cv
		g.add_child(cs)
	return g

## Rampa boyunca dikey paralelkenar prizmanın 8 köşesi (bit0 x, bit1 y, bit2 z sırası).
static func _siper_koseleri(x: float, kal: float, alt: float, ust: float) -> Array:
	var k := []
	for i in 8:
		var px := x + (kal if i & 1 else -kal) * 0.5
		var z := 0.0 if i & 4 else RAMPA_Z
		var y := rampa_y(z) + (ust if i & 2 else alt)
		k.append(Vector3(px, y, z))
	return k

static func _kutu_sekli(g: StaticBody3D, ad: String, boyut: Vector3, t: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.name = ad
	var b := BoxShape3D.new()
	b.size = boyut
	cs.shape = b
	cs.transform = t
	g.add_child(cs)

# ---------------------------------------------------------------- görsel

static func _govde_malzemesi() -> StandardMaterial3D:
	if _malzeme == null:
		_malzeme = StandardMaterial3D.new()
		_malzeme.vertex_color_use_as_albedo = true
		_malzeme.vertex_color_is_srgb = true
		_malzeme.roughness = 0.92
		_malzeme.cull_mode = BaseMaterial3D.CULL_BACK
	return _malzeme

static func _govde_agi() -> ArrayMesh:
	if _ag != null:
		return _ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 25
	var ton := func(c: Color) -> Color:
		return c * r.randf_range(0.88, 1.08)
	var dik := [0.35, 2.4, 4.45, 6.3]  # direk sıraları (z)
	var dx := 1.45                      # direk ekseni (x)
	# Tekerlekler (3 dingil) ve dingil başları
	for tz: float in [0.9, 3.25, 5.6]:
		for taraf: float in [-1.0, 1.0]:
			_teker(st, Vector3(taraf * 1.71, 0.55, tz), 0.55, 0.16, _AHSAP * 0.85)
			_kutu(st, Vector3(taraf * 1.6, 0.55, tz), Vector3(0.36, 0.12, 0.12), Basis.IDENTITY, _DEMIR)
	# Taban kirişleri (boyuna) ve ön taban traversi (rampanın altında)
	for taraf: float in [-1.0, 1.0]:
		_kutu(st, Vector3(taraf * dx, 0.85, 3.3), Vector3(0.28, 0.26, 6.5), Basis.IDENTITY, ton.call(_AHSAP))
	_kutu(st, Vector3(0, 0.85, 0.35), Vector3(dx * 2.0, 0.24, 0.24), Basis.IDENTITY, ton.call(_AHSAP))
	# Direkler
	for z: float in dik:
		for taraf: float in [-1.0, 1.0]:
			_kutu(st, Vector3(taraf * dx, (0.72 + KULE_H) * 0.5, z), Vector3(0.22, KULE_H - 0.72, 0.22), Basis.IDENTITY, ton.call(_AHSAP))
	# Yan boyuna kuşaklar
	for y: float in [2.6, 5.0, KULE_H - 0.12]:
		for taraf: float in [-1.0, 1.0]:
			_kutu(st, Vector3(taraf * dx, y, 3.325), Vector3(0.2, 0.2, 6.25), Basis.IDENTITY, ton.call(_AHSAP))
	# Çapraz kirişler (yan yüzlerde X)
	for i in dik.size() - 1:
		for taraf: float in [-1.0, 1.0]:
			var x := taraf * (dx + 0.08)
			for kat: Vector2 in [Vector2(0.95, 2.6), Vector2(2.6, 5.0)]:
				_cubuk(st, Vector3(x, kat.x, dik[i]), Vector3(x, kat.y, dik[i + 1]), 0.12, ton.call(_AHSAP))
				_cubuk(st, Vector3(x, kat.y, dik[i]), Vector3(x, kat.x, dik[i + 1]), 0.12, ton.call(_AHSAP))
	# Rampa altı traversler (rampanın altında kalır, koridoru kesmez)
	for z: float in dik:
		var y := rampa_y(z) - 0.42
		if y > 1.0:
			_kutu(st, Vector3(0, y, z), Vector3(dx * 2.0, 0.2, 0.2), Basis.IDENTITY, ton.call(_AHSAP))
	# Tepe traversleri (platformun 2.4 m üstünde)
	for z: float in dik:
		_kutu(st, Vector3(0, KULE_H - 0.12, z), Vector3(dx * 2.0 + 0.2, 0.2, 0.2), Basis.IDENTITY, ton.call(_AHSAP))
	# Rampa güvertesi, kaymaz çıtalar ve yan siperler
	var a := egim()
	var bs := Basis(Vector3.RIGHT, a)
	var n := bs.y
	var boy := Vector2(SUR_H, RAMPA_Z).length()
	var orta := Vector3(0, SUR_H * 0.5, RAMPA_Z * 0.5)
	var dk := 0.12
	var plank := 6
	var z_alt := RAMPA_Z - dk * RAMPA_Z / SUR_H  # güverte altının zemine değdiği z
	for i in plank:
		var w := RAMPA_GENISLIK / plank
		var px := -RAMPA_GENISLIK * 0.5 + w * (i + 0.5)
		var k := []
		for j in 8:
			var x := px + (w - 0.015) * (0.5 if j & 1 else -0.5)
			if j & 4:
				k.append(Vector3(x, SUR_H - (0.0 if j & 2 else dk), 0.0))
			else:
				k.append(Vector3(x, 0.0, RAMPA_Z if j & 2 else z_alt))
		_sekizgen(st, k, ton.call(_TAHTA))
	var cita := 16
	for i in cita:
		var t := (i + 0.5) / cita
		var p := Vector3(0, SUR_H * t, RAMPA_Z * (1.0 - t))
		_kutu(st, p + n * 0.03, Vector3(RAMPA_GENISLIK - 0.2, 0.06, 0.08), bs, _AHSAP * 0.8)
	for taraf: float in [-1.0, 1.0]:
		var sx := taraf * SIPER_X
		_sekizgen(st, _siper_koseleri(sx, 0.1, 0.0, SIPER_H), ton.call(_TAHTA))
		_sekizgen(st, _siper_koseleri(sx, 0.16, SIPER_H, SIPER_H + 0.1), ton.call(_AHSAP))
		# Siper dikmeleri (dış yüzde, dikey)
		for j in 5:
			var z := RAMPA_Z * (1.0 - (j + 0.5) / 5.0)
			_kutu(st, Vector3(sx + taraf * 0.08, rampa_y(z) + SIPER_H * 0.5, z), Vector3(0.06, SIPER_H + 0.1, 0.1), Basis.IDENTITY, _AHSAP * 0.85)
	# Üst kat göğüs siperi (deri kaplı kalkan tahtası) ve ön yan kalkanlar
	for taraf: float in [-1.0, 1.0]:
		_kutu(st, Vector3(taraf * (dx + 0.13), 5.75, 3.325), Vector3(0.06, 1.3, 6.2), Basis.IDENTITY, ton.call(_DERI))
		_kutu(st, Vector3(taraf * 1.42, 6.1, 0.22), Vector3(0.36, 2.0, 0.08), Basis.IDENTITY, ton.call(_TAHTA))
	# Geçiş platformu: indirilmiş köprü, sur üstüne uzanır
	var kb := 4
	for i in kb:
		var z0 := PLATFORM_Z * float(i) / kb
		var z1 := PLATFORM_Z * float(i + 1) / kb
		_kutu(st, Vector3(0, SUR_H - 0.07, (z0 + z1) * 0.5), Vector3(RAMPA_GENISLIK, 0.14, absf(z1 - z0) - 0.02), Basis.IDENTITY, ton.call(_TAHTA))
	for taraf: float in [-1.0, 1.0]:
		_kutu(st, Vector3(taraf * 1.05, SUR_H - 0.2, PLATFORM_Z * 0.5), Vector3(0.14, 0.14, -PLATFORM_Z), Basis.IDENTITY, _AHSAP)
		# Köprü zincirleri: ön direk tepesinden köprü ucuna
		_cubuk(st, Vector3(taraf * 1.36, KULE_H - 0.3, 0.35), Vector3(taraf * 1.16, SUR_H + 0.03, PLATFORM_Z + 0.1), 0.05, _DEMIR)
	# Demir bağlantı plakaları
	for z: float in dik:
		for taraf: float in [-1.0, 1.0]:
			_kutu(st, Vector3(taraf * (dx + 0.12), 5.0, z), Vector3(0.03, 0.34, 0.3), Basis.IDENTITY, _DEMIR)
	_ag = st.commit()
	return _ag

## Yönlü kutu: 6 dörtgen, düz normaller, Godot ön yüz sarımı (saat yönü).
static func _kutu(st: SurfaceTool, m: Vector3, b: Vector3, bs: Basis, renk: Color) -> void:
	var ex := bs.x * b.x * 0.5
	var ey := bs.y * b.y * 0.5
	var ez := bs.z * b.z * 0.5
	for e: Array in [[ex, ey, ez], [-ex, ey, ez], [ey, ez, ex], [-ey, ez, ex], [ez, ex, ey], [-ez, ex, ey]]:
		var y: Vector3 = e[0]
		var u: Vector3 = e[1]
		var v: Vector3 = e[2]
		var c := m + y
		_dortgen(st, [c - u - v, c + u - v, c + u + v, c - u + v], y.normalized(),
			renk * (0.82 + 0.18 * clampf(y.normalized().y * 0.5 + 0.5, 0.0, 1.0)))

## 8 köşeli (bit0 x, bit1 y, bit2 z) dışbükey altı yüzlü; normaller merkezden dışa.
static func _sekizgen(st: SurfaceTool, k: Array, renk: Color) -> void:
	var m := Vector3.ZERO
	for p: Vector3 in k:
		m += p
	m /= 8.0
	for y: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var v := [k[y[0]], k[y[1]], k[y[2]], k[y[3]]]
		var nrm: Vector3 = (v[1] - v[0]).cross(v[2] - v[0]).normalized()
		if nrm.dot((v[0] + v[1] + v[2] + v[3]) * 0.25 - m) < 0.0:
			nrm = -nrm
		_dortgen(st, v, nrm, renk * (0.82 + 0.18 * clampf(nrm.y * 0.5 + 0.5, 0.0, 1.0)))

## a ile b arasında kare kesitli çubuk.
static func _cubuk(st: SurfaceTool, a: Vector3, b: Vector3, k: float, renk: Color) -> void:
	var d := b - a
	var z := d.normalized()
	var x := Vector3.UP.cross(z)
	if x.length_squared() < 0.0001:
		x = Vector3.RIGHT
	x = x.normalized()
	var y := z.cross(x).normalized()
	_kutu(st, (a + b) * 0.5, Vector3(k, k, d.length()), Basis(x, y, z), renk)

## x eksenli tekerlek (n kenarlı prizma).
static func _teker(st: SurfaceTool, m: Vector3, r: float, kal: float, renk: Color, n := 10) -> void:
	var h := Vector3(kal * 0.5, 0, 0)
	var nokta := func(i: int) -> Vector3:
		var t := TAU * i / n
		return m + Vector3(0, cos(t) * r, sin(t) * r)
	for i in n:
		var p0: Vector3 = nokta.call(i)
		var p1: Vector3 = nokta.call(i + 1)
		var dis := ((p0 + p1) * 0.5 - m).normalized()
		_dortgen(st, [p0 - h, p1 - h, p1 + h, p0 + h], dis, renk * (0.85 + 0.15 * dis.y))
		for s: float in [-1.0, 1.0]:
			_ucgen(st, m + h * s, p0 + h * s, p1 + h * s, Vector3(s, 0, 0), renk * 1.1)

static func _dortgen(st: SurfaceTool, v: Array, nrm: Vector3, renk: Color) -> void:
	_ucgen(st, v[0], v[1], v[2], nrm, renk)
	_ucgen(st, v[0], v[2], v[3], nrm, renk)

static func _ucgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, renk: Color) -> void:
	# Godot'da ön yüz saat yönündedir: (b-a)x(c-a) normale ters bakmalı.
	if (b - a).cross(c - a).dot(nrm) > 0.0:
		var t := b
		b = c
		c = t
	st.set_color(renk)
	st.set_normal(nrm)
	st.add_vertex(a)
	st.set_color(renk)
	st.set_normal(nrm)
	st.add_vertex(b)
	st.set_color(renk)
	st.set_normal(nrm)
	st.add_vertex(c)
