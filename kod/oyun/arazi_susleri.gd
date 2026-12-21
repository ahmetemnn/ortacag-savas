class_name AraziSusleri
extends RefCounted
## Savaş alanının yanlarındaki çiftlik ve harabe süsleri (0.45 arazi). Çarpışması yoktur, yalnız görseldir.
## plan(): tohumdan ve biyomdan deterministik yerleşim. olustur(): planı az sayıda MultiMesh ile kurar.
## Genel RNG kullanılmaz; her şey yerel RandomNumberGenerator ile üretilir.

const BIYOMLAR: PackedStringArray = ["ova", "orman", "bozkir", "col", "kar", "volkan", "kiyi", "dag"]
## Merkezlerin izinli x aralığı (mutlak), z sınırı, yarıçap aralığı. Ayak izi |x| < 50'ye girmez.
const X_EN_AZ := 58.0
const X_EN_COK := 100.0
const Z_SINIR := 65.0
const YARICAP_EN_AZ := 5.0
const YARICAP_EN_COK := 12.0
const ORDUGAH_X := 50.0
const BOSLUK := 2.0
const EN_COK_KAYIT := 8
const MESH_SINIRI := 70
## Görünürlük sınırları (m): ana parçalar, ince ayrıntılar.
const GORUS_ANA := 190.0
const GORUS_AYRINTI := 115.0

## [çiftlik adedi, harabe adedi] ve biyomun tarla/yapı renkleri.
const STIL := {
	"ova": {"c": 2, "h": 1, "tarla": Color("6f8a3a"), "tarla2": Color("8a7a45"), "cit": Color("6b4a2c"), "cati": Color("a8893c"), "duvar": Color("b9a78a"), "tas": Color("8d8a82")},
	"orman": {"c": 1, "h": 2, "tarla": Color("3f5a2a"), "tarla2": Color("5a4a2c"), "cit": Color("4a3320"), "cati": Color("5f5a30"), "duvar": Color("8a7a60"), "tas": Color("5d6358")},
	"bozkir": {"c": 2, "h": 1, "tarla": Color("c9a94a"), "tarla2": Color("a8873a"), "cit": Color("7a5a35"), "cati": Color("b89a4e"), "duvar": Color("c2ae88"), "tas": Color("a39a85")},
	"col": {"c": 0, "h": 3, "tarla": Color("c7a874"), "tarla2": Color("b08e5a"), "cit": Color("8a6a40"), "cati": Color("a5855a"), "duvar": Color("d3b88a"), "tas": Color("b8a07a")},
	"kar": {"c": 1, "h": 2, "tarla": Color("e4ebf2"), "tarla2": Color("a8b3bf"), "cit": Color("5a4a40"), "cati": Color("eef2f6"), "duvar": Color("b9bcc2"), "tas": Color("8f949c")},
	"volkan": {"c": 0, "h": 3, "tarla": Color("3a3331"), "tarla2": Color("4a3a33"), "cit": Color("2e2624"), "cati": Color("3a2e2a"), "duvar": Color("4a423f"), "tas": Color("2f2a29")},
	"kiyi": {"c": 2, "h": 1, "tarla": Color("5f8a58"), "tarla2": Color("7a9a68"), "cit": Color("d8d4c8"), "cati": Color("b0654a"), "duvar": Color("d6ccb8"), "tas": Color("9aa0a0")},
	"dag": {"c": 1, "h": 2, "tarla": Color("6a7a42"), "tarla2": Color("8a8a58"), "cit": Color("6a5a48"), "cati": Color("7a6a58"), "duvar": Color("a09a8c"), "tas": Color("7a7a78")},
}


static func _gecerli_biyom(b: Variant) -> String:
	if b is String and STIL.has(b):
		return b
	return "ova"


## Tohum ve biyomdan yerleşim listesi. Her kayıt: tur, merkez (x,z), yaricap, yon, olcek, biyom.
static func plan(tohum: int, biyom: String) -> Array[Dictionary]:
	var sonuc: Array[Dictionary] = []
	var b := _gecerli_biyom(biyom)
	var stil: Dictionary = STIL[b]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([tohum, b, "arazi_susleri"])
	var turler: Array[String] = []
	for i in int(stil["c"]):
		turler.append("ciftlik")
	for i in int(stil["h"]):
		turler.append("harabe")
	for tur in turler:
		for deneme in 40:
			var r := rng.randf_range(YARICAP_EN_AZ, YARICAP_EN_COK)
			var xmin := maxf(X_EN_AZ, ORDUGAH_X + 1.0 + r)
			if xmin > X_EN_COK:
				continue
			var x := rng.randf_range(xmin, X_EN_COK) * (1.0 if rng.randf() < 0.5 else -1.0)
			var zs := Z_SINIR
			var z := rng.randf_range(-zs, zs)
			var yon := rng.randf_range(-PI, PI)
			var olcek := rng.randf_range(0.8, 1.2)
			var m := Vector2(x, z)
			var cakisir := false
			for o in sonuc:
				if m.distance_to(o["merkez"]) < r + float(o["yaricap"]) + BOSLUK:
					cakisir = true
					break
			if cakisir:
				continue
			sonuc.append({"tur": tur, "merkez": m, "yaricap": r, "yon": yon, "olcek": olcek, "biyom": b})
			break
	return sonuc


## Kaydı doğrular; bozuksa boş sözlük döndürür.
static func _temizle(k: Variant) -> Dictionary:
	if not (k is Dictionary):
		return {}
	var d: Dictionary = k
	var tur: Variant = d.get("tur")
	if not (tur is String) or (tur != "ciftlik" and tur != "harabe"):
		return {}
	var m: Variant = d.get("merkez")
	if not (m is Vector2) or not (is_finite(m.x) and is_finite(m.y)):
		return {}
	var r: Variant = d.get("yaricap")
	var yon: Variant = d.get("yon", 0.0)
	var olcek: Variant = d.get("olcek", 1.0)
	if not (r is float or r is int) or not is_finite(float(r)):
		return {}
	if not (yon is float or yon is int) or not is_finite(float(yon)):
		yon = 0.0
	if not (olcek is float or olcek is int) or not is_finite(float(olcek)):
		olcek = 1.0
	r = clampf(float(r), YARICAP_EN_AZ, YARICAP_EN_COK)
	# Savaş şeridine (|x| < 50) ve saha dışına taşan kayıtlar atlanır.
	if absf(m.x) - r < ORDUGAH_X or absf(m.x) > X_EN_COK or absf(m.y) > Z_SINIR:
		return {}
	return {"tur": tur, "merkez": m, "yaricap": r, "yon": float(yon), "olcek": clampf(float(olcek), 0.8, 1.2), "biyom": _gecerli_biyom(d.get("biyom", "ova"))}


class Toplayici:
	var kutu: Array[Transform3D] = []
	var kutu_renk: Array[Color] = []
	var cati: Array[Transform3D] = []
	var cati_renk: Array[Color] = []
	var silindir: Array[Transform3D] = []
	var silindir_renk: Array[Color] = []
	var tarla: Array[Transform3D] = []
	var tarla_renk: Array[Color] = []
	var cit: Array[Transform3D] = []
	var cit_renk: Array[Color] = []
	var moloz: Array[Transform3D] = []
	var moloz_renk: Array[Color] = []
	var yuk: Callable
	var duz := true

	func h(x: float, z: float) -> float:
		if duz:
			return 0.0
		var v: Variant = yuk.call(x, z)
		if (v is float or v is int) and is_finite(float(v)):
			return float(v)
		return 0.0

	## İki uç arasında, araziye eğilen ince kutu.
	func parca(a: Vector2, b: Vector2, kalin: float, yuk_m: float, yerden: float, hedef: Array[Transform3D], renkler: Array[Color], renk: Color) -> void:
		var ya := h(a.x, a.y)
		var yb := h(b.x, b.y)
		var d := Vector3(b.x - a.x, yb - ya, b.y - a.y)
		var u := d.length()
		if u < 0.01:
			return
		var xa := d / u
		var z0 := xa.cross(Vector3.UP)
		if z0.length() < 0.001:
			return
		z0 = z0.normalized()
		var ya_ := z0.cross(xa)
		var bas := Basis(xa * u, ya_ * yuk_m, z0 * kalin)
		var orta := Vector3((a.x + b.x) * 0.5, (ya + yb) * 0.5 + yerden + yuk_m * 0.5, (a.y + b.y) * 0.5)
		hedef.append(Transform3D(bas, orta))
		renkler.append(renk)

	func kutu_koy(p: Vector2, boyut: Vector3, yon: float, hedef: Array[Transform3D], renkler: Array[Color], renk: Color, gom := 0.0, egim := Vector2.ZERO) -> void:
		var bas := Basis(Vector3.UP, yon) * Basis(Vector3(1, 0, 0), egim.x) * Basis(Vector3(0, 0, 1), egim.y)
		bas = bas.scaled_local(boyut)
		hedef.append(Transform3D(bas, Vector3(p.x, h(p.x, p.y) + boyut.y * 0.5 - gom, p.y)))
		renkler.append(renk)


static func _yerel(m: Vector2, yon: float, l: Vector2) -> Vector2:
	var v := Vector2(l.x * cos(yon) + l.y * sin(yon), -l.x * sin(yon) + l.y * cos(yon))
	return m + v


static func _renk_oynat(rng: RandomNumberGenerator, c: Color, g := 0.08) -> Color:
	var k := 1.0 + rng.randf_range(-g, g)
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1))


static func _ciftlik(t: Toplayici, k: Dictionary, stil: Dictionary) -> void:
	var r: float = k["yaricap"]
	var m: Vector2 = k["merkez"]
	var yon: float = k["yon"]
	var ol: float = k["olcek"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([m.x, m.y, "ciftlik"])
	# Tarla: yerel x boyunca sıralar, üç parçaya bölünür (eğimi izlesin).
	var fx := 0.5 * r
	var fz := 0.44 * r
	var fm := Vector2(0.15 * r, 0.0)
	var aralik := 1.15
	var n := int(floorf(2.0 * fz / aralik))
	for i in n:
		var lz := fm.y - fz + (i + 0.5) * aralik
		var renk: Color = stil["tarla"] if i % 2 == 0 else stil["tarla2"]
		renk = _renk_oynat(rng, renk, 0.06)
		var parca_n := 3
		for j in parca_n:
			var x0 := fm.x - fx + 2.0 * fx * j / parca_n
			var x1 := fm.x - fx + 2.0 * fx * (j + 1) / parca_n
			t.parca(_yerel(m, yon, Vector2(x0, lz)), _yerel(m, yon, Vector2(x1, lz)), 0.5, 0.22, -0.04, t.tarla, t.tarla_renk, renk)
	# Çit: tarlayı çevreler, bir kenarında kapı boşluğu.
	var cx := fx + 0.04 * r
	var cz := fz + 0.04 * r
	var koseler: Array[Vector2] = [Vector2(-cx, -cz), Vector2(cx, -cz), Vector2(cx, cz), Vector2(-cx, cz)]
	var kapi_kenar := rng.randi_range(0, 3)
	var cit_renk: Color = stil["cit"]
	for e in 4:
		var a: Vector2 = koseler[e] + fm
		var b: Vector2 = koseler[(e + 1) % 4] + fm
		var uzun := a.distance_to(b)
		var adet := maxi(2, int(ceilf(uzun / 2.2)))
		for s in adet:
			var p0 := a.lerp(b, float(s) / adet)
			var p1 := a.lerp(b, float(s + 1) / adet)
			var w0 := _yerel(m, yon, p0)
			var w1 := _yerel(m, yon, p1)
			t.kutu_koy(w0, Vector3(0.18, 1.1, 0.18), 0.0, t.cit, t.cit_renk, cit_renk, 0.1)
			if e == kapi_kenar and s == adet / 2:
				continue
			t.parca(w0, w1, 0.08, 0.1, 0.35, t.cit, t.cit_renk, cit_renk)
			t.parca(w0, w1, 0.08, 0.1, 0.8, t.cit, t.cit_renk, cit_renk)
	# Küçük yapı ve ot yığını.
	var bh := 0.2 * r * ol
	var yap := _yerel(m, yon, Vector2(-0.62 * r, 0.0))
	var boy := Vector3(bh * 2.0, 2.0, bh * 1.5)
	t.kutu_koy(yap, boy, yon, t.kutu, t.kutu_renk, stil["duvar"])
	var cy := t.h(yap.x, yap.y) + boy.y
	var cb := Basis(Vector3.UP, yon).scaled_local(Vector3(boy.x * 1.15, 1.1, boy.z * 1.15))
	t.cati.append(Transform3D(cb, Vector3(yap.x, cy + 0.55, yap.y)))
	t.cati_renk.append(stil["cati"])
	var ot := _yerel(m, yon, Vector2(-0.5 * r, 0.42 * r))
	t.silindir.append(Transform3D(Basis().scaled(Vector3(1.4, 1.3, 1.4)), Vector3(ot.x, t.h(ot.x, ot.y) + 0.65, ot.y)))
	t.silindir_renk.append(_renk_oynat(rng, stil["cati"] if str(k["biyom"]) != "kar" else stil["tarla2"]))


static func _harabe(t: Toplayici, k: Dictionary, stil: Dictionary) -> void:
	var r: float = k["yaricap"]
	var m: Vector2 = k["merkez"]
	var yon: float = k["yon"]
	var ol: float = k["olcek"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([m.x, m.y, "harabe"])
	var duvar_r := 0.68 * r
	var kenar := 7
	for i in kenar:
		if rng.randf() < 0.28:
			continue  # çökmüş kenar
		var a := TAU * i / kenar + rng.randf_range(-0.1, 0.1)
		var uzun := minf(2.0 * duvar_r * tan(PI / kenar) * 0.9, 0.67 * r * 1.6) * ol * 0.85
		var yuk_m := rng.randf_range(0.6, 2.2) * ol
		var orta := _yerel(m, yon, Vector2(cos(a), sin(a)) * duvar_r)
		var duvar_yon := yon - a + PI * 0.5
		var renk := _renk_oynat(rng, stil["duvar"], 0.1)
		t.kutu_koy(orta, Vector3(uzun, yuk_m, 0.7), duvar_yon, t.kutu, t.kutu_renk, renk, 0.15, Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.04, 0.04)))
		# Tepede kırık taş.
		if rng.randf() < 0.6:
			var ust := orta + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
			t.kutu_koy(ust, Vector3(0.7, 0.4, 0.6), rng.randf() * TAU, t.moloz, t.moloz_renk, _renk_oynat(rng, stil["tas"]), -yuk_m + 0.3)
	# Köşe kulesi kalıntısı ve kırık sütunlar.
	var kule := _yerel(m, yon, Vector2(0.0, 0.0) + Vector2(cos(rng.randf() * TAU), sin(rng.randf() * TAU)) * 0.2 * r)
	t.kutu_koy(kule, Vector3(1.8, 2.6 * ol, 1.8), yon, t.kutu, t.kutu_renk, _renk_oynat(rng, stil["duvar"], 0.08), 0.1)
	for i in 2:
		var s := _yerel(m, yon, Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * r)
		var sh := rng.randf_range(0.8, 2.4)
		t.silindir.append(Transform3D(Basis().scaled(Vector3(0.9, sh, 0.9)), Vector3(s.x, t.h(s.x, s.y) + sh * 0.5 - 0.05, s.y)))
		t.silindir_renk.append(_renk_oynat(rng, stil["tas"]))
	# Enkaz: serpilmiş küçük taş ve kiriş parçaları.
	for i in 14:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.78 * r
		var p := _yerel(m, yon, Vector2(cos(a), sin(a)) * d)
		var bu := rng.randf_range(0.3, 0.9)
		var rengi: Color = stil["tas"] if i % 3 != 0 else stil["cit"]
		t.kutu_koy(p, Vector3(bu * rng.randf_range(0.8, 2.2), bu * 0.6, bu), rng.randf() * TAU, t.moloz, t.moloz_renk, _renk_oynat(rng, rengi, 0.12), 0.05, Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)))


static func _coklu(adlar: String, mesh: Mesh, donusum: Array[Transform3D], renkler: Array[Color], mat: Material, gorus: float) -> MultiMeshInstance3D:
	if donusum.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = donusum.size()
	var merkez := Vector3.ZERO
	for tr in donusum:
		merkez += tr.origin
	merkez /= donusum.size()
	for i in donusum.size():
		var tr := donusum[i]
		tr.origin -= merkez
		mm.set_instance_transform(i, tr)
		mm.set_instance_color(i, renkler[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = adlar
	mi.position = merkez
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = gorus
	mi.visibility_range_end_margin = 10.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	return mi


## Planı kurar. Yükseklik: Callable(x, z) -> float. Geçersizse zemin düz (0) sayılır.
static func olustur(veri: Array[Dictionary], yukseklik: Callable) -> Node3D:
	var kok := Node3D.new()
	kok.name = "AraziSusleri"
	var t := Toplayici.new()
	t.yuk = yukseklik
	t.duz = not (yukseklik.is_valid() and yukseklik.get_argument_count() == 2)
	var biyom := "ova"
	var adet := 0
	for k in veri:
		if adet >= EN_COK_KAYIT:
			break
		var d := _temizle(k)
		if d.is_empty():
			continue
		adet += 1
		biyom = d["biyom"]
		var stil: Dictionary = STIL[biyom]
		if d["tur"] == "ciftlik":
			_ciftlik(t, d, stil)
		else:
			_harabe(t, d, stil)
	if adet == 0:
		return kok
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	var kutu := BoxMesh.new()
	var cati := PrismMesh.new()
	cati.size = Vector3.ONE
	var sil := CylinderMesh.new()
	sil.top_radius = 0.5
	sil.bottom_radius = 0.5
	sil.height = 1.0
	sil.radial_segments = 8
	sil.rings = 1
	var parcalar: Array = [
		_coklu("Yapi", kutu, t.kutu, t.kutu_renk, mat, GORUS_ANA),
		_coklu("Cati", cati, t.cati, t.cati_renk, mat, GORUS_ANA),
		_coklu("Silindir", sil, t.silindir, t.silindir_renk, mat, GORUS_ANA),
		_coklu("Tarla", kutu, t.tarla, t.tarla_renk, mat, GORUS_AYRINTI),
		_coklu("Cit", kutu, t.cit, t.cit_renk, mat, GORUS_AYRINTI),
		_coklu("Moloz", kutu, t.moloz, t.moloz_renk, mat, GORUS_AYRINTI),
	]
	# Başsız (dummy) çizicide MultiMesh dönüşümleri okunamaz; testler için kopyası meta olarak tutulur.
	var kayit := {"Yapi": t.kutu, "Cati": t.cati, "Silindir": t.silindir, "Tarla": t.tarla, "Cit": t.cit, "Moloz": t.moloz}
	kok.set_meta("donusumler", kayit)
	for p in parcalar:
		if p:
			kok.add_child(p)
	return kok
