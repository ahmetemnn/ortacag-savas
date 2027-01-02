extends RefCounted
## 0.52 şehir planını yürünebilir ölçekte çizer: hücre başına iki malzeme (taş/sıva, ahşap/saz),
## az çizim çağrısı. Biçim ve renkler kampanya haritasındaki kültür mimarisinden (mimari.gd) gelir.
## Çarpışma kutuları ayrı StaticBody3D altında toplanır.

const Plan := preload("res://kod/sehir/sehir_plani.gd")
const Hisar := preload("res://kod/sehir/hisar.gd")
const Mimari := preload("res://kod/kampanya/mimari.gd")
const PARCA := 60.0
const CATI := {"besik": 0.45, "uzun": 0.75, "tekne": 0.5, "dik": 0.95, "sira": 0.26, "cadir": 0.4, "blok": 0.35, "duz": 0.0}

const Kaplama := preload("res://kod/oyun/kaplama.gd")
## Kültürün çatı örtüsü; köylerde beşik çatı samandır
const CATI_MLZ := {"besik": "kiremit", "uzun": "saman", "tekne": "ahsap_kalas", "dik": "kiremit", "sira": "kiremit", "cadir": "keten", "blok": "kiremit", "duz": "siva_duvar"}
const ESYA_PARCA := 24.0  # mesafe öbek merkezine ölçülür: küçük öbek, yakındaki eşya silinmesin
const AHSAP := Color(0.34, 0.24, 0.15)
const MLZ := ["tas_duvar", "ahsap_kalas", "siva_duvar", "cati", "keten"]

var kok: Node3D
var govde: StaticBody3D
var b: Dictionary          # kültür biçimi
var renk: Color
var renk2: Color
var _parcalar := {}        # malzeme -> parça anahtarı -> SurfaceTool
var st: SurfaceTool        # taş
var sa: SurfaceTool        # ahşap
var sv: SurfaceTool        # sıva
var sc: SurfaceTool        # çatı örtüsü
var sk: SurfaceTool        # kumaş
var _cati_mlz := "kiremit"
var _dip: SurfaceTool      # bina diplerindeki yumuşak kararma (şehir başına tek ağ)
var _saman_kopya := false  # köyde kiremit yerine saman: renk de samana çekilir
var _esyalar := {}         # eşya adı -> parça anahtarı -> dönüşümler
var _kapilar: Array = []
# Yerel eksen: etkin binanın merkezi, baktığı yön, sağı
var _m := Vector3.ZERO
var _on := Vector3.BACK
var _sag := Vector3.RIGHT

func kur(ebeveyn: Node3D, plan: Dictionary, kultur: int, r1: Color, r2: Color, tohum: int) -> void:
	kok = Node3D.new()
	ebeveyn.add_child(kok)
	govde = StaticBody3D.new()
	kok.add_child(govde)
	b = Mimari.bicim(kultur)
	renk = r1
	renk2 = r2
	_cati_mlz = CATI_MLZ[b["ev"]]
	_saman_kopya = plan["koy"] and b["ev"] in ["besik", "dik"]
	if _saman_kopya:
		_cati_mlz = "saman"
	_kapilar = plan["kapilar"].values()
	for m in MLZ:
		_parcalar[m] = {}
	_dip = SurfaceTool.new()
	_dip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	if plan["koy"]:
		_koy_cevresi(plan, r)
	else:
		_surlar(plan["kiyi"], int(plan.get("sur_sv", 0)))
	for bina in plan["binalar"]:
		# Her binanın kendi tohumu: ekin ya da sürü değişince evler değişmez
		r.seed = hash([tohum, bina["merkez"]])
		_bina(bina, r)
	for t in plan["tezgahlar"]:
		_tezgah(t, r)
	_bitir()

func _parca_sec(p: Vector2) -> void:
	var a := Vector2i(floori(p.x / PARCA), floori(p.y / PARCA))
	if not _parcalar["tas_duvar"].has(a):
		for m in MLZ:
			var y := SurfaceTool.new()
			y.begin(Mesh.PRIMITIVE_TRIANGLES)
			_parcalar[m][a] = y
	st = _parcalar["tas_duvar"][a]
	sa = _parcalar["ahsap_kalas"][a]
	sv = _parcalar["siva_duvar"][a]
	sc = _parcalar["cati"][a]
	sk = _parcalar["keten"][a]

func _bitir() -> void:
	for ad in MLZ:
		var egik: bool = ad in ["cati", "keten"]
		var mlz := Kaplama.malzeme(_cati_mlz if ad == "cati" else ad, not egik)
		for a in _parcalar[ad]:
			var y: SurfaceTool = _parcalar[ad][a]
			var mesh: ArrayMesh = Kaplama.uv_yaz(y) if egik else y.commit()
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mlz
			mi.name = "Yapi_%s" % ad
			if ad == "keten":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(mi)
	var dip := _dip.commit()
	if dip != null and dip.get_surface_count() > 0:
		var dm := MeshInstance3D.new()
		dm.mesh = dip
		dm.name = "BinaDibi"
		dm.material_override = preload("res://kod/oyun/temas_golgesi.gd").malzeme()
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(dm)
	for ad in _esyalar:
		var mesh: Mesh = load("res://modeller/cevre/%s/%s.res" % [ad.trim_suffix("_hafif"), ad])
		for a in _esyalar[ad]:
			_esya_parcasi(ad, mesh, _esyalar[ad][a])

## Parça merkezine göre yerleşen eşya öbeği: uzaktaki çizilmez.
func _esya_parcasi(ad: String, mesh: Mesh, yerler: Array) -> void:
	var o := Vector3.ZERO
	for t: Transform3D in yerler:
		o += t.origin
	o /= yerler.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = yerler.size()
	for i in yerler.size():
		mm.set_instance_transform(i, (yerler[i] as Transform3D).translated(-o))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = "Esya_%s" % ad
	mmi.position = o
	mmi.visibility_range_end = 60.0 if ad == "cit" else (45.0 if Ayarlar.kalite == 0 else 55.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.add_to_group(&"kucuk_dekor")
	kok.add_child(mmi)

func _esya(ad: String, p: Vector3, aci := 0.0, olcek := Vector3.ONE) -> void:
	var a := Vector2i(floori(p.x / ESYA_PARCA), floori(p.z / ESYA_PARCA))
	if not _esyalar.has(ad):
		_esyalar[ad] = {}
	if not _esyalar[ad].has(a):
		_esyalar[ad][a] = []
	_esyalar[ad][a].append(Transform3D(Basis(Vector3.UP, aci).scaled_local(olcek), p))

## Ev köşesine öbek: varil, sandık, kova. Kapı önü ve geçit boş kalır.
func _kose_esyasi(en: float, der: float, r: RandomNumberGenerator) -> void:
	var i := 1.0 if r.randf() < 0.5 else -1.0
	var x := i * (en * 0.5 - 0.45)
	var z := der * 0.5 + 0.5
	if en * 0.5 < 2.4:
		return
	var p := _nokta(x, 0, z)
	if _kapilar.any(func(k): return Vector2(p.x, p.z).distance_to(k) < 2.4):
		return
	var tur := r.randi() % 4
	match tur:
		0, 1:
			_esya("varil_hafif", p, r.randf() * TAU)
			if tur == 1:
				_esya("varil_hafif", _nokta(x - i * 0.82, 0, z - 0.05), r.randf() * TAU, Vector3.ONE * 0.92)
		2:
			_esya("sandik_hafif", p, atan2(_sag.x, _sag.z) + r.randf_range(-0.15, 0.15))
			_esya("sandik_hafif", p + Vector3(0, 0.455, 0), atan2(_sag.x, _sag.z) + r.randf_range(-0.3, 0.3), Vector3.ONE * 0.85)
		_:
			_esya("varil_hafif", p, r.randf() * TAU)
			_esya("kova_hafif", _nokta(x - i * 0.7, 0, z + 0.05), r.randf() * TAU)
	carpisma(_nokta(x - i * 0.3, 0.6, z), Vector3(1.5, 1.2, 0.9) if absf(_on.z) > 0.5 else Vector3(0.9, 1.2, 1.5))

func carpisma(orta: Vector3, boyut: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = boyut
	cs.shape = k
	cs.position = orta
	govde.add_child(cs)

## Yerel koordinatta kutu: yan (cephe boyunca), y (taban), ileri (cepheye doğru +); boyut (en, yükseklik, derinlik)
func _k(s: SurfaceTool, yan: float, y: float, ileri: float, boyut: Vector3, c: Color) -> void:
	var p := _m + _sag * yan + _on * ileri + Vector3(0, y + boyut.y * 0.5, 0)
	HaritaSahne.kutu(s, p, boyut if absf(_on.z) > 0.5 else Vector3(boyut.z, boyut.y, boyut.x), c)

## Köşe rengiyle gölgelenen gövde: dipte ve saçak altında kararır. Görünmeyen alt yüz çizilmez.
## alt/ust: o kenardaki parlaklık (1 kararma yok), serit: geçişin yüksekliği
func _govde(s: SurfaceTool, yan: float, y: float, ileri: float, boyut: Vector3, c: Color, alt: float, ust: float, serit := 0.9) -> void:
	var kat := [[0.0, alt]]
	serit = minf(serit, boyut.y * 0.35)  # alçak duvarın da ortası açık kalsın
	if boyut.y > 1.2:
		if alt < 1.0:
			kat.append([serit, 1.0])
		if ust < 1.0:
			kat.append([boyut.y - serit * 0.8, 1.0])
	kat.append([boyut.y, ust])
	var k := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	# Üst yüz: düz dam, mazgallı yapı ve hamam çatısızdır; üstü açık gövde güneşi de geçirir
	HaritaSahne._yuz(s, k.map(func(q): return _nokta(yan + q.x * boyut.x * 0.5, y + boyut.y, ileri + q.y * boyut.z * 0.5)), c, _nokta(yan, y, ileri))
	for i in 4:
		var a: Vector2 = k[i]
		var e: Vector2 = k[(i + 1) % 4]
		var n := (_sag * (a.x + e.x) + _on * (a.y + e.y)).normalized()
		for j in kat.size() - 1:
			var v := []
			for q in [[a, 0], [e, 0], [e, 1], [a, 1]]:
				var kt: Array = kat[j + q[1]]
				v.append([_nokta(yan + q[0].x * boyut.x * 0.5, y + float(kt[0]), ileri + q[0].y * boyut.z * 0.5), _koyu(c, kt[1])])
			# Godot'da ön yüz saat yönündedir
			var ters: bool = (v[1][0] - v[0][0]).cross(v[2][0] - v[0][0]).dot(n) > 0.0
			for q in ([0, 2, 1, 0, 3, 2] if ters else [0, 1, 2, 0, 2, 3]):
				s.set_color(v[q][1])
				s.set_normal(n)
				s.add_vertex(v[q][0])

static func _koyu(c: Color, oran: float) -> Color:
	return Color(c.r * oran, c.g * oran, c.b * oran, c.a)

## Binanın çevresinde zemine düşen yumuşak karartı
func _dip_golge(en: float, der: float, yay := 1.1, guc := 0.5) -> void:
	var ic := []
	var dis := []
	for v in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		ic.append(_nokta(v.x * en * 0.5, 0.05, v.y * der * 0.5))
		dis.append(_nokta(v.x * (en * 0.5 + yay), 0.05, v.y * (der * 0.5 + yay)))
	for i in 4:
		var j := (i + 1) % 4
		for q in [[ic[i], guc], [dis[i], 0.0], [dis[j], 0.0], [ic[i], guc], [dis[j], 0.0], [ic[j], guc]]:
			_dip.set_color(Color(0, 0, 0, q[1]))
			_dip.set_uv(Vector2(0.5, 0.5))
			_dip.set_normal(Vector3.UP)
			_dip.add_vertex(q[0])

## Saçak altı: çatının alt yüzü ve kenar tahtası
func _sacak(yan: float, y: float, ileri: float, en: float, der: float, c: Color, tahta := true) -> void:
	var v := [_nokta(yan - en * 0.5, y, ileri + der * 0.5), _nokta(yan + en * 0.5, y, ileri + der * 0.5), _nokta(yan + en * 0.5, y, ileri - der * 0.5), _nokta(yan - en * 0.5, y, ileri - der * 0.5)]
	HaritaSahne._yuz(sa, v, c.darkened(0.55), _nokta(yan, y + 1.0, ileri))
	if tahta:
		for i in [-1.0, 1.0]:
			var t := [_nokta(yan - en * 0.5, y - 0.1, ileri + i * der * 0.5), _nokta(yan + en * 0.5, y - 0.1, ileri + i * der * 0.5), _nokta(yan + en * 0.5, y + 0.12, ileri + i * der * 0.5), _nokta(yan - en * 0.5, y + 0.12, ileri + i * der * 0.5)]
			HaritaSahne._yuz(sa, t, c.darkened(0.35), _nokta(yan, y, ileri))

func _nokta(yan: float, y: float, ileri: float) -> Vector3:
	return _m + _sag * yan + _on * ileri + Vector3(0, y, 0)

## Mahya cepheye paralel beşik çatı
func _besik(yan: float, y: float, ileri: float, en: float, yuk: float, der: float, c: Color) -> void:
	HaritaSahne.prizma(sc, _nokta(yan, y, ileri), Vector3(der, yuk, en), c, PI / 2 if absf(_on.z) > 0.5 else 0.0)

func _piramit(s: SurfaceTool, yan: float, y: float, ileri: float, en: float, yuk: float, der: float, c: Color) -> void:
	var t := _nokta(yan, y + yuk, ileri)
	var k := []
	for v in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		k.append(_nokta(yan + v[0] * en * 0.5, y, ileri + v[1] * der * 0.5))
	for i in 4:
		HaritaSahne._yuz(s, [k[i], k[(i + 1) % 4], t], c.darkened(0.06 * (i % 2)), _nokta(yan, y + yuk * 0.3, ileri))

## Yalnız kamera kolu için: çatı gövdesi duvarın üstünde kaldığından yürümeyi etkilemez.
func _cati_carpisma(yan: float, y: float, ileri: float, en: float, yuk: float, der: float, tepe_en: float) -> void:
	if yuk < 0.4:
		return
	var n := PackedVector3Array()
	for v in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		n.append(_nokta(yan + v[0] * en * 0.5, y, ileri + v[1] * der * 0.5))
	for i in [-1.0, 1.0]:
		n.append(_nokta(yan + i * maxf(0.05, tepe_en * 0.5), y + yuk, ileri))
	var cs := CollisionShape3D.new()
	var k := ConvexPolygonShape3D.new()
	k.points = n
	cs.shape = k
	govde.add_child(cs)

func _cati(yan: float, y: float, ileri: float, en: float, der: float, c: Color) -> void:
	var tip: String = b["ev"]
	var yuk := maxf(0.0, float(CATI[tip])) * minf(en, der)
	match tip:
		"duz":
			for i in [-1.0, 1.0]:
				_k(sv, yan + i * (en * 0.5 - 0.15), y, ileri, Vector3(0.3, 0.5, der), b["duvar"].darkened(0.1))
				_k(sv, yan, y, ileri + i * (der * 0.5 - 0.15), Vector3(en, 0.5, 0.3), b["duvar"].darkened(0.1))
		"blok", "cadir":
			_piramit(sc, yan, y, ileri, en + 0.8, yuk, der + 0.8, c)
			_sacak(yan, y, ileri, en + 0.8, der + 0.8, AHSAP, false)
			_cati_carpisma(yan, y, ileri, en + 0.8, yuk, der + 0.8, 0.0)
		_:
			_besik(yan, y, ileri, en + 0.9, yuk, der + 1.3, c)
			_sacak(yan, y, ileri, en + 0.9, der + 1.3, AHSAP)
			_cati_carpisma(yan, y, ileri, en + 0.9, yuk, der + 1.3, en + 0.9)
			if tip == "tekne":
				_k(sa, yan, y + yuk, ileri, Vector3(en + 1.8, 0.22, 0.22), c.darkened(0.3))

## Kapı ve pencereler cephede; ana mekânlarda daha geniş kapı.
func _cephe(en: float, der: float, h: float, genis_kapi: bool) -> void:
	var kg := 2.2 if genis_kapi else 1.2
	var f := der * 0.5
	_k(sa, 0, 0, f + 0.04, Vector3(kg + 0.35, 2.65, 0.14), Color(0.3, 0.21, 0.13))
	_k(sa, 0, 0, f + 0.1, Vector3(kg, 2.4, 0.12), Color(0.17, 0.11, 0.07))
	var n := int((en - kg - 1.0) / 2.4)
	for kat in (2 if h > 5.0 else 1):
		var py := 1.35 + kat * 2.7
		for i in maxi(1, n):
			var x := (kg * 0.5 + 1.1 + i * 1.2) * (1.0 if i % 2 == 0 else -1.0)
			if absf(x) > en * 0.5 - 0.6:
				continue
			_k(sa, x, py, f + 0.04, Vector3(0.95, 1.05, 0.12), Color(0.33, 0.23, 0.14))
			_k(st, x, py + 0.12, f + 0.09, Vector3(0.68, 0.8, 0.08), Color(0.12, 0.11, 0.1))
			_pervaz(x, py, f, en)

## Pencere altlığı, orta kayıt ve açık kepenkler
func _pervaz(x: float, py: float, f: float, en: float) -> void:
	_k(sa, x, py - 0.07, f + 0.12, Vector3(1.15, 0.1, 0.24), AHSAP.lightened(0.12))
	for i in [-1.0, 1.0]:
		if absf(x + i * 0.86) > en * 0.5 - 0.05:  # köşeyi aşan kepenk havada kalırdı
			continue
		var v := [_nokta(x + i * 0.49, py + 0.08, f + 0.13), _nokta(x + i * 0.86, py + 0.08, f + 0.07), _nokta(x + i * 0.86, py + 0.96, f + 0.07), _nokta(x + i * 0.49, py + 0.96, f + 0.13)]
		HaritaSahne._yuz(sa, v, renk.lerp(AHSAP, 0.55), _nokta(x, py, f - 2.0))
	var o := [_nokta(x - 0.035, py + 0.12, f + 0.14), _nokta(x + 0.035, py + 0.12, f + 0.14), _nokta(x + 0.035, py + 0.92, f + 0.14), _nokta(x - 0.035, py + 0.92, f + 0.14)]
	HaritaSahne._yuz(sa, o, AHSAP, _nokta(x, py, f - 2.0))

func _bina(p: Dictionary, r: RandomNumberGenerator) -> void:
	_parca_sec(p["merkez"])
	_m = Vector3(p["merkez"].x, 0, p["merkez"].y)
	_on = Vector3(p["yon"].x, 0, p["yon"].y)
	_sag = Vector3(-_on.z, 0, _on.x)
	var en: float = p["boyut"].y if p["yon"].x != 0.0 else p["boyut"].x
	var der: float = p["boyut"].x if p["yon"].x != 0.0 else p["boyut"].y
	var h: float = p["h"]
	var tur: String = p["tur"]
	var ton := r.randf_range(0.9, 1.06)
	var duvar: Color = b["duvar"] * ton
	var cati: Color = (Color(0.62, 0.52, 0.34) if _saman_kopya else b["cati"] as Color) * r.randf_range(0.88, 1.1)
	if tur == "arena":
		_arena(en, h)
		return
	if tur == "cesme":
		HaritaSahne.silindir(st, _m, 1.5, 0.7, b["tas"], 10)
		HaritaSahne.silindir(st, _m, 0.3, 1.6, b["tas"].darkened(0.1), 6)
		HaritaSahne.silindir(st, _m + Vector3(0, 0.71, 0), 1.25, 0.02, Color(0.2, 0.36, 0.42), 10)
		carpisma(_m + Vector3(0, 0.8, 0), Vector3(2.8, 1.6, 2.8))
		return
	if tur in ["otag", "sifacadir", "cadir", "ates", "araba", "nobetkule"]:
		_kamp_yapisi(tur, p, en, der, h, r)
		return
	if tur == "yapi":  # açık yapıların çarpışması kendi parçalarında
		_yapi(p, en, der, h, duvar, cati)
		return
	carpisma(_m + Vector3(0, h * 0.5, 0), Vector3(p["boyut"].x, h, p["boyut"].y))
	if p.get("harap", false):
		_harabe(en, der, h, r)
		return
	if tur == "degirmen":
		_degirmen(h)
		return
	if tur == "ev" and b["ev"] == "cadir":
		var yr := minf(en, der) * 0.5
		HaritaSahne.silindir(sk, _m, yr, 2.0, duvar, 12)
		_dip_golge(yr * 1.6, yr * 1.6, yr * 0.2 + 0.9, 0.45)
		HaritaSahne.koni(sc, _m + Vector3(0, 2.0, 0), yr * 1.08, 1.5, cati, 12)
		_k(sa, 0, 0, yr, Vector3(1.0, 1.8, 0.2), renk.darkened(0.2))
		return
	if tur == "yoksul":
		_govde(sa, 0, 0, 0, Vector3(en * 0.9, h, der * 0.85), Color(0.42, 0.33, 0.24) * ton, 0.55, 0.6, 0.7)
		_dip_golge(en * 0.9, der * 0.85, 0.8)
		_sacak(0, h, 0, en, der, AHSAP, false)
		_besik(0, h, 0, en, 0.9, der, Color(0.5, 0.43, 0.28) * ton)
		_k(sa, 0, 0, der * 0.43, Vector3(1.0, 1.8, 0.08), Color(0.25, 0.2, 0.17))
		return
	var tasli: bool = tur in ["zindan", "saray", "kisla"] or b["ev"] in ["duz", "blok", "sira"]
	# Saray ve zindan kesme taş, kütük kültürü ahşap, kalanı sıva
	var gs: SurfaceTool = st if tur in ["zindan", "saray", "kisla"] else (sa if b["ev"] == "uzun" else sv)
	# Taş temel ve gövde
	_govde(st, 0, 0, 0, Vector3(en + 0.2, 0.5, der + 0.2), b["tas"].darkened(0.05), 0.55, 1.0)
	# Düz damda ve mazgallı taş yapıda saçak yoktur
	var ust := 1.0 if b["ev"] == "duz" or tur in ["zindan", "saray"] else 0.55
	_govde(gs, 0, 0.4, 0, Vector3(en, h - 0.4, der), b["tas"] if tur in ["zindan", "saray"] else duvar, 0.7, ust)
	_dip_golge(en + 0.2, der + 0.2)
	if not tasli and b["ev"] in ["besik", "dik", "tekne"]:
		# Ahşap karkas
		var kiris := Color(0.3, 0.21, 0.13)
		for i in [-1.0, 1.0]:
			for j in [-1.0, 0.0, 1.0]:
				_k(sa, i * en * 0.5, 0, j * (der * 0.5 - 0.1), Vector3(0.16, h, 0.24), kiris)
			for j in [-1.0, 1.0]:
				_k(sa, i * (en * 0.5 - 0.1), 0, j * der * 0.5, Vector3(0.24, h, 0.16), kiris)
		_k(sa, 0, h * 0.55, 0, Vector3(en + 0.12, 0.2, der + 0.12), kiris)
		_k(sa, 0, h - 0.2, 0, Vector3(en + 0.12, 0.2, der + 0.12), kiris)
	_cephe(en, der, h, tur != "ev")
	if tur == "ev":
		_kose_esyasi(en, der, r)
	elif tur != "zindan":
		# Kapı yanında fener
		_esya("fener_hafif", _nokta(1.75, 1.95, der * 0.5 + 0.32), atan2(_on.x, _on.z), Vector3.ONE * 1.15)
		_k(sa, 1.75, 2.48, der * 0.5 + 0.2, Vector3(0.07, 0.07, 0.42), Color(0.2, 0.14, 0.09))
	match tur:
		"saray": _saray(en, der, h)
		"zindan": _zindan(en, der, h)
		_: _cati(0, h, 0, en, der, renk.lerp(cati, 0.55) if tur in ["kisla", "han"] else cati)
	match tur:
		"silahci", "zirhci": _sundurma(en, der, tur == "silahci")
		"demirci": _demirci(en, der, h)
		"han": _han(en, der, h)
		"ahir": _ahir(en, der)
		"kisla": _kisla(en, der)
		"liman": _liman(der)

## 0.62 oyuncunun yapıları: birinci seviye sıva ve ahşap, ikinci taş, üçüncü sancaklı ve süslü.
func _yapi(p: Dictionary, en: float, der: float, h: float, duvar: Color, cati: Color) -> void:
	var tur: String = p["yapi"]
	var s: int = p["seviye"]
	var tas: Color = b["tas"].lightened(0.06 * maxi(0, s - 1))
	var ahsap := Color(0.36, 0.26, 0.16)
	var dolu: float = 1.5 if s == 0 else h
	if s == 0 or tur not in ["meydan", "kuyu"]:
		carpisma(_m + Vector3(0, dolu * 0.5, 0), Vector3(p["boyut"].x, dolu, p["boyut"].y))
	if p["insaat"]:
		# İskele: direkler, iki kat kalas
		var ih := h + 0.8
		for i in [-1.0, 1.0]:
			for j in [-1.0, 0.0, 1.0]:
				_k(sa, i * (en * 0.5 + 0.35), 0, j * (der * 0.5 + 0.3), Vector3(0.14, ih, 0.14), ahsap)
			for kat in 2:
				_k(sa, i * (en * 0.5 + 0.3), 1.5 + kat * 1.4, 0, Vector3(0.6, 0.1, der + 0.6), ahsap.lightened(0.15))
		_k(sa, 0, ih - 0.5, der * 0.5 + 0.32, Vector3(en + 0.8, 0.1, 0.5), ahsap.lightened(0.15))
		_k(st, -en * 0.28, 0, der * 0.5 + 0.7, Vector3(1.1, 0.5, 0.6), tas)
	if s == 0:
		for i in [-1.0, 1.0]:
			_k(st, i * (en * 0.5 - 0.2), 0, 0, Vector3(0.4, 1.5, der), tas)
			_k(st, 0, 0, i * (der * 0.5 - 0.2), Vector3(en, 0.9, 0.4), tas)
		return
	var f := der * 0.5
	match tur:
		"kuyu":
			for i in s:
				var yan := (i - (s - 1) * 0.5) * 1.8
				HaritaSahne.silindir(st, _nokta(yan, 0, 0.6), 0.75, 0.9, tas, 10)
				HaritaSahne.silindir(st, _nokta(yan, 0.91, 0.6), 0.6, 0.02, Color(0.16, 0.28, 0.33), 10)
				for j in [-1.0, 1.0]:
					_k(sa, yan + j * 0.75, 0, 0.6, Vector3(0.14, 2.2, 0.14), ahsap)
				_besik(yan, 2.2, 0.6, 1.8, 0.6, 1.5, cati)
				carpisma(_nokta(yan, 0.6, 0.6), Vector3(1.6, 1.2, 1.6))
			_k(st, 0, 0, -f + 0.3, Vector3(en, 1.2 + s * 0.5, 0.5), tas)
			carpisma(_nokta(0, 1.0, -f + 0.3), Vector3(en, 2.0, 0.5) if absf(_on.z) > 0.5 else Vector3(0.5, 2.0, en))
			return
		"meydan":
			_k(st, 0, 0, 0, Vector3(en, 0.06, der), tas.lightened(0.08))
			carpisma(_m + Vector3(0, 1.2, 0), Vector3(2.2, 2.4, 2.2))
			HaritaSahne.silindir(st, _m + Vector3(0, 0.06, 0), 1.3, 0.74, tas, 8)
			HaritaSahne.silindir(st, _m + Vector3(0, 0.8, 0), 0.4, 1.2 + s * 0.8, tas.lightened(0.1), 8)
			HaritaSahne.kure(st, _m + Vector3(0, 2.2 + s * 0.8, 0), 0.5, renk2)
			for i in s + 1:
				var yan := (i - s * 0.5) * en / (s + 1.0)
				_k(sa, yan, 0, f - 0.3, Vector3(0.1, 3.4, 0.1), ahsap)
				_sancak(_nokta(yan, 3.4, f - 0.25))
			return
		"degirmen":
			_degirmen(h + 1.6)
			return
		"gozetleme":
			_k(st if s > 1 else sa, 0, 0, 0, Vector3(en, h * 0.7, der), tas if s > 1 else ahsap)
			_kule(_nokta(0, h * 0.7, 0), h * 0.6 + 2.0 + s, minf(en, der) * 0.34)
			_cephe(en, der, h * 0.7, true)
			return
	var tasli: bool = s >= 2 or tur in ["hazine", "karakol", "mahkeme"]
	_govde(st, 0, 0, 0, Vector3(en + 0.2, 0.5, der + 0.2), tas.darkened(0.05), 0.55, 1.0)
	_govde(st if tasli else sv, 0, 0.4, 0, Vector3(en, h - 0.4, der), tas if tasli else duvar, 0.7, 0.6)
	_dip_golge(en + 0.2, der + 0.2)
	_cephe(en, der, h, tur in ["ambar", "hara", "ibadethane", "lonca"])
	if s >= 2:
		_k(st, 0, h - 0.3, 0, Vector3(en + 0.3, 0.3, der + 0.3), tas.lightened(0.12))
	if s >= 3:
		for i in [-1.0, 1.0]:
			_sancak(_nokta(i * en * 0.36, h - 0.2, f + 0.12))
	match tur:
		"hazine", "karakol":
			for i in 5:
				for j in [-1.0, 1.0]:
					_k(st, (i - 2.0) * en / 4.6, h, j * (f - 0.25), Vector3(0.7, 0.7, 0.5), tas.darkened(0.08))
			if tur == "karakol":
				_sancak(_nokta(0, h + 0.2, f + 0.12))
			return
		"hamam":
			var yr := minf(en, der) * 0.36
			HaritaSahne.kure(st, _nokta(0, h - 0.2, 0), yr, tas.lightened(0.15))
			for i in s - 1:
				HaritaSahne.kure(st, _nokta((i * 2 - 1) * en * 0.34, h - 0.1, f * 0.55), yr * 0.42, tas.lightened(0.1))
			return
	_cati(0, h, 0, en, der, renk.lerp(cati, 0.5) if s >= 3 else cati)
	match tur:
		"ibadethane":
			_k(st, -en * 0.5 + 0.8, h, f - 0.9, Vector3(1.5, 1.6 + s, 1.5), tas)
			_piramit(sc, -en * 0.5 + 0.8, h + 1.6 + s, f - 0.9, 1.9, 1.4 + s * 0.4, 1.9, cati)
		"medrese", "mahkeme":
			for i in 4:
				_k(st, (i - 1.5) * en / 3.6, 0, f + 0.55, Vector3(0.32, 2.7, 0.32), tas.lightened(0.15))
			_k(st, 0, 2.7, f + 0.45, Vector3(en, 0.3, 0.8), tas.lightened(0.08))
		"sifahane":
			_k(sk, en * 0.32, 2.35, f + 0.08, Vector3(0.9, 1.0, 0.06), Color(0.88, 0.86, 0.8))
			_k(sk, en * 0.32, 2.45, f + 0.12, Vector3(0.22, 0.8, 0.05), Color(0.3, 0.5, 0.3))
			_k(sk, en * 0.32, 2.74, f + 0.12, Vector3(0.65, 0.22, 0.05), Color(0.3, 0.5, 0.3))
		"firin":
			HaritaSahne.kure(st, _nokta(en * 0.3, 0.2, f + 0.1), 0.85, Color(0.55, 0.35, 0.25))
			_k(st, en * 0.3, h * 0.5, -f * 0.2, Vector3(0.8, h * 0.5 + 1.6 + s * 0.4, 0.8), tas.darkened(0.2))
		"ambar":
			for i in s + 1:
				_esya("varil_hafif", _nokta(-en * 0.42 + i * 0.75, 0, f + 0.6))
		"lonca":
			_sancak(_nokta(-en * 0.32, h - 0.1, f + 0.12))
			_sancak(_nokta(en * 0.32, h - 0.1, f + 0.12))
		"hara":
			for i in 2:
				_k(sa, 0, 0.55 + i * 0.5, f + 0.5, Vector3(en, 0.1, 0.1), ahsap)

## Dükkân önü sundurması ve sergi
func _sundurma(en: float, der: float, silah: bool) -> void:
	var f := der * 0.5
	var yan := en * 0.32
	_k(sk, yan, 2.5, f + 0.7, Vector3(2.6, 0.12, 1.4), renk)
	for i in [-1.0, 1.0]:
		_k(sa, yan + i * 1.2, 0, f + 1.3, Vector3(0.12, 2.5, 0.12), Color(0.3, 0.21, 0.13))
	_k(sa, yan, 0, f + 0.8, Vector3(2.2, 0.9, 0.6), Color(0.4, 0.28, 0.17))
	for i in 4:
		if silah:
			_k(st, yan - 0.8 + i * 0.5, 0.95, f + 0.8, Vector3(0.07, 0.95, 0.05), Color(0.75, 0.77, 0.8))
			_k(sa, yan - 0.8 + i * 0.5, 1.15, f + 0.8, Vector3(0.24, 0.06, 0.06), Color(0.3, 0.2, 0.1))
		elif i < 3:
			_k(st, yan - 0.7 + i * 0.7, 0.95, f + 0.8, Vector3(0.45, 0.6, 0.28), Color(0.56, 0.58, 0.62))
			HaritaSahne.kure(st, _nokta(yan - 0.7 + i * 0.7, 1.75, f + 0.8), 0.17, Color(0.62, 0.64, 0.68))

func _demirci(en: float, der: float, h: float) -> void:
	var f := der * 0.5
	_k(st, -en * 0.35, 0, -der * 0.25, Vector3(1.6, h + 3.2, 1.6), b["tas"].darkened(0.25))
	_k(st, en * 0.33, 0, f + 0.9, Vector3(1.4, 0.9, 1.0), b["tas"].darkened(0.3))
	_k(st, en * 0.33, 0.9, f + 0.9, Vector3(1.0, 0.12, 0.7), Color(1.0, 0.42, 0.1))
	_k(sa, en * 0.12, 0, f + 1.2, Vector3(0.5, 0.55, 0.5), Color(0.35, 0.25, 0.16))
	_k(st, en * 0.12, 0.55, f + 1.2, Vector3(0.85, 0.28, 0.34), Color(0.25, 0.26, 0.28))
	var i := OmniLight3D.new()
	i.position = _nokta(en * 0.33, 1.4, f + 1.0)
	i.light_color = Color(1.0, 0.55, 0.22)
	i.light_energy = 1.4
	i.omni_range = 6.0
	kok.add_child(i)

func _han(en: float, der: float, h: float) -> void:
	var f := der * 0.5
	_k(sa, 0, 3.0, f + 0.6, Vector3(en, 0.18, 1.2), Color(0.33, 0.23, 0.14))
	_k(sa, 0, 3.9, f + 1.15, Vector3(en, 0.1, 0.1), Color(0.33, 0.23, 0.14))
	for i in 6:
		_k(sa, (i - 2.5) * en / 5.4, 0 if i in [0, 5] else 3.1, f + 1.15, Vector3(0.14, 3.9 if i in [0, 5] else 0.8, 0.14), Color(0.33, 0.23, 0.14))
	for i in 3:
		_esya("varil_hafif", _nokta(-en * 0.38 + i * 0.85, 0, f + 0.6), i * 2.1)

func _ahir(en: float, der: float) -> void:
	var f := der * 0.5
	for i in 4:
		var x := (i - 1.5) * en / 4.2
		_k(sa, x, 0, f + 1.8, Vector3(0.14, 1.2, 0.14), Color(0.36, 0.25, 0.15))
	for i in [-1.0, 1.0]:
		_k(sa, i * en * 0.3, 0.7, f + 1.8, Vector3(en * 0.3, 0.1, 0.1), Color(0.36, 0.25, 0.15))
		_k(sa, i * en * 0.38, 0, f + 0.8, Vector3(1.4, 0.9, 1.0), Color(0.72, 0.6, 0.28))

func _kisla(en: float, der: float) -> void:
	var f := der * 0.5
	for i in [-1.0, 1.0]:
		var x: float = i * en * 0.36
		_k(sa, x, 0, f + 1.4, Vector3(0.14, 1.9, 0.14), Color(0.36, 0.25, 0.15))
		_k(sa, x, 1.2, f + 1.4, Vector3(1.1, 0.12, 0.12), Color(0.36, 0.25, 0.15))
		_k(sa, x, 0.8, f + 1.4, Vector3(0.42, 0.8, 0.3), Color(0.68, 0.57, 0.3))
		_sancak(_nokta(i * 1.9, 3.9, f + 0.25))

## 0.84 ordu kampı: otağ, çadırlar, ateş yeri, arabalar, nöbet kulesi.
func _kamp_yapisi(tur: String, p: Dictionary, en: float, der: float, h: float, r: RandomNumberGenerator) -> void:
	var ahsap := Color(0.36, 0.26, 0.17)
	var bez := Color(0.82, 0.76, 0.62) * r.randf_range(0.92, 1.05)
	if tur != "ates":
		carpisma(_m + Vector3(0, h * 0.5, 0), Vector3(p["boyut"].x, h, p["boyut"].y))
	match tur:
		"cadir":
			HaritaSahne.prizma(sk, _m, Vector3(en, h, der), bez, 0.0 if absf(_on.z) > 0.5 else PI / 2)
			_k(sk, 0, 0, der * 0.5 + 0.02, Vector3(0.9, 1.4, 0.05), Color(0.16, 0.13, 0.1))
			_k(sk, 0, h - 0.12, 0, Vector3(0.24, 0.16, der + 0.2), renk)
		"otag", "sifacadir":
			var govde_rengi := renk.lerp(bez, 0.35) if tur == "otag" else bez.lightened(0.15)
			_k(sk, 0, 0, 0, Vector3(en, h * 0.6, der), govde_rengi)
			_piramit(sk, 0, h * 0.6, 0, en + 0.6, h * 0.75, der + 0.6, renk if tur == "otag" else bez)
			_k(sk, 0, 0, der * 0.5 + 0.03, Vector3(1.5, h * 0.55, 0.06), Color(0.14, 0.11, 0.09))
			for i in [-1.0, 1.0]:
				_k(sa, i * en * 0.5, 0, der * 0.5, Vector3(0.14, h * 0.75, 0.14), ahsap)
				if tur == "otag":
					_k(sa, i * (en * 0.5 + 0.9), 0, der * 0.5 + 0.8, Vector3(0.1, 3.6, 0.1), ahsap)
					_sancak(_nokta(i * (en * 0.5 + 0.9), 3.5, der * 0.5 + 0.8) + _on * 0.1)
			if tur == "sifacadir":
				_k(sk, 0, h * 0.62, der * 0.5 + 0.1, Vector3(0.7, 0.18, 0.05), Color(0.6, 0.14, 0.12))
				_k(sk, 0, h * 0.62 - 0.26, der * 0.5 + 0.1, Vector3(0.18, 0.7, 0.05), Color(0.6, 0.14, 0.12))
		"ates":
			for i in 9:
				var a := TAU * i / 9.0
				HaritaSahne.kutu(st, _m + Vector3(cos(a), 0.12, sin(a)) * Vector3(0.85, 1, 0.85), Vector3(0.36, 0.26, 0.3), b["tas"].darkened(0.2))
			for i in 3:
				HaritaSahne.kutu(sa, _m + Vector3(0, 0.16 + i * 0.07, 0), Vector3(1.0, 0.13, 0.14) if i % 2 == 0 else Vector3(0.14, 0.13, 1.0), Color(0.2, 0.14, 0.1))
			carpisma(_m + Vector3(0, 0.4, 0), Vector3(1.8, 0.8, 1.8))
			for x in [Vector3(-1.9, 0.2, -1.2), Vector3(1.9, 0.2, -1.2)]:
				HaritaSahne.kutu(sa, _m + x, Vector3(0.36, 0.36, 1.5), ahsap)
		"araba":
			_k(sa, 0, 0.6, 0, Vector3(en, 0.16, der), ahsap.lightened(0.1))
			for i in [-1.0, 1.0]:
				_k(sa, i * en * 0.5, 0.76, 0, Vector3(0.1, 0.45, der), ahsap)
				for j in [-1.0, 1.0]:
					HaritaSahne.kutu(sa, _nokta(i * (en * 0.5 + 0.08), 0.45, j * der * 0.3), Vector3(0.9, 0.9, 0.12) if absf(_on.x) > 0.5 else Vector3(0.12, 0.9, 0.9), ahsap.darkened(0.25))
			for i in 3:
				_k(sk, 0, 0.76, (i - 1) * der * 0.28, Vector3(en * 0.8, 0.5, der * 0.24), bez.darkened(0.12 * i))
			_esya("varil_hafif", _nokta(en * 0.5 + 0.7, 0, der * 0.5 + 0.5), r.randf() * TAU)
		"nobetkule":
			for i in [-1.0, 1.0]:
				for j in [-1.0, 1.0]:
					_k(sa, i * en * 0.45, 0, j * der * 0.45, Vector3(0.18, h, 0.18), ahsap)
			_k(sa, 0, h * 0.62, 0, Vector3(en, 0.14, der), ahsap.lightened(0.08))
			_piramit(sc, 0, h, 0, en + 0.5, 0.9, der + 0.5, renk)

func _sancak(p: Vector3) -> void:
	HaritaSahne.kutu(sk, p + Vector3(0, -0.8, 0), Vector3(0.08, 1.7, 0.7) if absf(_on.x) > 0.5 else Vector3(0.7, 1.7, 0.08), renk)
	HaritaSahne.kutu(sk, p + Vector3(0, -0.8, 0) + _on * 0.05, Vector3(0.05, 0.9, 0.3) if absf(_on.x) > 0.5 else Vector3(0.3, 0.9, 0.05), renk2)

func _saray(en: float, der: float, h: float) -> void:
	for i in [-1.0, 1.0]:
		var p := _nokta(i * en * 0.5, 0, der * 0.5 - 1.0)
		HaritaSahne.silindir(st, p, 2.2, h + 3.0, b["tas"], 10)
		match b["ev"]:
			"duz": HaritaSahne.kure(st, p + Vector3(0, h + 3.0, 0), 2.1, renk)
			"sira", "cadir": HaritaSahne.silindir(st, p + Vector3(0, h + 3.0, 0), 2.6, 0.8, b["tas"].darkened(0.12), 10)
			_: HaritaSahne.koni(sc, p + Vector3(0, h + 3.0, 0), 2.6, 3.6 if b["ev"] != "dik" else 6.0, renk, 10)
		carpisma(p + Vector3(0, 4, 0), Vector3(4, 8, 4))
		_sancak(_nokta(i * 3.2, 6.4, der * 0.5 + 0.25))
		_sancak(_nokta(i * 7.0, 6.4, der * 0.5 + 0.25))
	_k(st, 0, 0, der * 0.5 + 0.5, Vector3(6, 0.18, 1.4), b["tas"].lightened(0.1))
	if b["ev"] == "duz":
		HaritaSahne.kure(st, _nokta(0, h, 0), 4.2, renk)
	elif b["ev"] == "sira":
		for i in 6:
			_k(st, (i - 2.5) * 2.8, 0.1, der * 0.5 + 1.0, Vector3(0.7, h - 1.5, 0.7), b["tas"].lightened(0.12))
		_besik(0, h, 0.6, en + 0.6, 3.0, der + 2.6, renk)
	elif b["ev"] == "cadir":
		HaritaSahne.koni(sc, _nokta(0, h, 0), 7.0, 5.0, renk, 12)
	else:
		_besik(0, h, 0, en - 2.0, 5.0 if b["ev"] != "dik" else 7.5, der, renk.lerp(b["cati"], 0.35))

func _zindan(en: float, der: float, h: float) -> void:
	for i in 5:
		for j in [-1.0, 1.0]:
			_k(st, (i - 2.0) * en / 4.4, h, j * (der * 0.5 - 0.3), Vector3(1.1, 0.8, 0.6), b["tas"].darkened(0.1))
	for i in 7:
		_k(st, (i - 3.0) * 0.32, 0, der * 0.5 + 0.2, Vector3(0.07, 2.4, 0.07), Color(0.3, 0.31, 0.33))

func _arena(cap: float, h: float) -> void:
	var n := 14
	var rr := cap * 0.5 - 1.2
	for i in n:
		var a := (i + 0.5) * TAU / n
		var y := Vector3(cos(a), 0, sin(a))
		var kapi := y.dot(_on) > 0.95
		var gen := 2.0 * rr * tan(PI / n) + 0.25
		var t := Transform3D(Basis(Vector3.UP, -a), _m + y * rr)
		if kapi:
			HaritaSahne.kutu(st, t.origin + Vector3(0, h - 0.5, 0), Vector3(1.6, 1.0, gen), b["tas"], -a)
			# Parmaklıklı kapı: arenaya turnuvayla girilir
			for j in 9:
				HaritaSahne.kutu(st, t.origin + y.cross(Vector3.UP) * (j - 4) * gen / 9.0 + Vector3(0, (h - 1.0) * 0.5, 0), Vector3(0.1, h - 1.0, 0.1), Color(0.3, 0.31, 0.33), -a)
			for j in 2:
				HaritaSahne.kutu(st, t.origin + Vector3(0, 0.8 + j * 1.2, 0), Vector3(0.12, 0.12, gen), Color(0.3, 0.31, 0.33), -a)
			continue
		HaritaSahne.kutu(st, t.origin + Vector3(0, h * 0.5, 0), Vector3(1.6, h, gen), b["tas"] * (0.94 if i % 2 == 0 else 1.0), -a)
		HaritaSahne.kutu(sa, t.origin + y * 0.4 + Vector3(0, h + 1.0, 0), Vector3(0.1, 2.0, 0.1), Color(0.3, 0.21, 0.13), -a)
		HaritaSahne.kutu(sk, t.origin + y * 0.4 + Vector3(0, h + 1.5, 0), Vector3(0.08, 0.9, 1.1), renk if i % 2 == 0 else renk2, -a)
	HaritaSahne.silindir(st, _m, rr, 0.06, Color(0.78, 0.66, 0.44), 14)
	var cs := CollisionShape3D.new()
	var sl := CylinderShape3D.new()
	sl.radius = rr + 0.8
	sl.height = h
	cs.shape = sl
	cs.position = _m + Vector3(0, h * 0.5, 0)
	govde.add_child(cs)

func _liman(der: float) -> void:
	# Liman binasının arkasında iskele ve iki rıhtım gemisi
	var tahta := Color(0.4, 0.3, 0.2)
	# Rıhtım kenarından (surun ekseni) denize uzanır
	var bas := -(Plan.YARI + 0.6 - absf(_m.x))
	_k(sa, 0, -0.1, bas - 6.0, Vector3(3.0, 0.25, 12.0), tahta)
	for i in 5:
		for j in [-1.0, 1.0]:
			_k(sa, j * 1.5, -1.2, bas - 0.8 - i * 2.6, Vector3(0.3, 2.0, 0.3), tahta.darkened(0.2))
	var rihtim := preload("res://kod/sehir/rihtim.gd").new()
	rihtim.name = "Rihtim"
	rihtim.position = _nokta(0, -0.02, bas - 7.5)
	rihtim.basis = Basis.looking_at(-_on)
	kok.add_child(rihtim)
	rihtim.kur()
	for i in 4:
		_esya("sandik_hafif", _nokta(-4.2 + i * 0.75, 0, der * 0.5 + 0.7), atan2(_on.x, _on.z), Vector3.ONE * 1.1)
		if i < 2:
			_esya("sandik_hafif", _nokta(-4.0 + i * 0.8, 0.5, der * 0.5 + 0.7), atan2(_on.x, _on.z) + 0.2)

## Baskında yanan ev: kararmış yarım duvarlar, çökmüş kirişler.
func _harabe(en: float, der: float, h: float, r: RandomNumberGenerator) -> void:
	var is_rengi: Color = b["duvar"].lerp(Color(0.1, 0.09, 0.08), 0.7)
	for i in [-1.0, 1.0]:
		_k(st, i * (en * 0.5 - 0.2), 0, 0, Vector3(0.4, h * r.randf_range(0.35, 0.8), der), is_rengi)
		_k(st, 0, 0, i * (der * 0.5 - 0.2), Vector3(en, h * r.randf_range(0.25, 0.6), 0.4), is_rengi.lightened(0.04))
	for i in 4:
		var p := _nokta(r.randf_range(-0.3, 0.3) * en, 0.5 + i * 0.25, r.randf_range(-0.3, 0.3) * der)
		HaritaSahne.kutu(sa, p, Vector3(en * 0.7, 0.22, 0.22), Color(0.12, 0.1, 0.09), r.randf() * PI)

func _degirmen(h: float) -> void:
	HaritaSahne.silindir(sv, _m, 3.0, h, b["duvar"], 10)
	HaritaSahne.koni(sc, _m + Vector3(0, h, 0), 3.4, 2.6, Color(0.62, 0.52, 0.34) if _saman_kopya else b["cati"], 10)
	_k(sa, 0, 0, 3.0, Vector3(1.5, 2.4, 0.3), Color(0.2, 0.14, 0.09))
	var goz := _nokta(0, h - 0.6, 3.5)
	_k(sa, 0, h - 0.75, 3.2, Vector3(0.3, 0.3, 1.0), Color(0.3, 0.21, 0.13))
	for i in 4:
		var a := i * PI / 2 + 0.4
		for j in 5:
			var u := 0.9 + j * 0.75
			HaritaSahne.kutu(sa, goz + _sag * cos(a) * u + Vector3(0, sin(a) * u, 0), Vector3(0.62, 0.62, 0.08) if absf(_on.z) > 0.5 else Vector3(0.08, 0.62, 0.62), Color(0.8, 0.74, 0.6) if j > 0 else Color(0.35, 0.25, 0.15))
	for i in 3:
		_k(sa, 1.9 + i * 0.7, 0, 3.4, Vector3(0.6, 0.55, 0.6), Color(0.72, 0.62, 0.42))

func _cit(a: Vector2, c: Vector2) -> void:
	var uz := a.distance_to(c)
	var n := maxi(1, roundi(uz / 2.4))
	var o := (a + c) * 0.5
	var yon := (c - a) / uz
	for i in n:
		var p := a + yon * uz * (i + 0.5) / n
		_esya("cit", Vector3(p.x, 0, p.y), -atan2(yon.y, yon.x), Vector3(uz / n / 2.43, 1, 1))
	carpisma(Vector3(o.x, 0.8, o.y), Vector3(absf(c.x - a.x) + 0.2, 1.6, absf(c.y - a.y) + 0.2))

## Köy çevresi: tarlalar, ağıl, sürü, sınır çiti ve ağaçlar.
func _koy_cevresi(plan: Dictionary, r: RandomNumberGenerator) -> void:
	var Y: float = plan["yari"]
	for k in [[Vector2(-Y, -Y), Vector2(Y, -Y)], [Vector2(-Y, -Y), Vector2(-Y, Y)], [Vector2(Y, -Y), Vector2(Y, Y)], [Vector2(-Y, Y), Vector2(-3.5, Y)], [Vector2(3.5, Y), Vector2(Y, Y)]]:
		_cit(k[0], k[1])
		# Çitin üstünden atlanmaz
		var o: Vector2 = (k[0] + k[1]) * 0.5
		carpisma(Vector3(o.x, 3, o.y), Vector3(absf(k[1].x - k[0].x) + 0.4, 6, absf(k[1].y - k[0].y) + 0.4))
	carpisma(Vector3(0, 3, Y + 0.6), Vector3(8, 6, 0.4))
	var a: Rect2 = plan["agil"]
	var kose := [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]
	for i in 4:
		_cit(kose[i], kose[(i + 1) % 4])
	r.seed = hash([plan["agil"], "agac"])
	_agaclar(plan, r)
	_ekinler(plan["tarlalar"], float(plan.get("ekin", 0.0)), r)
	r.seed = 77
	_suru(a, int(plan.get("suru", 0)), r)

func _coklu(mesh: Mesh, yerler: Array[Transform3D], ad: String, golge := true) -> void:
	if yerler.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = yerler.size()
	for i in yerler.size():
		mm.set_instance_transform(i, yerler[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = HaritaSahne.renkli_malzeme()
	mmi.name = ad
	if not golge:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mmi)

## Çit dışında koruluk, içeride birkaç gölgelik ağaç. Biyoma göre sıklık.
func _agaclar(plan: Dictionary, r: RandomNumberGenerator) -> void:
	var tur: String = plan.get("biyom", "ova")
	var sik: int = {"orman": 90, "dag": 60, "kar": 50, "kiyi": 45, "ova": 40, "bozkir": 14, "col": 8, "volkan": 8}.get(tur, 30)
	var cam := tur in ["dag", "kar", "kiyi"]
	var y := SurfaceTool.new()
	y.begin(Mesh.PRIMITIVE_TRIANGLES)
	HaritaSahne.silindir(y, Vector3.ZERO, 0.2, 2.2, Color(0.33, 0.24, 0.16), 6)
	var yaprak: Color = {"col": Color(0.5, 0.52, 0.3), "volkan": Color(0.28, 0.24, 0.2), "bozkir": Color(0.45, 0.5, 0.25)}.get(tur, Color(0.24, 0.38, 0.17))
	if cam:
		for i in 3:
			HaritaSahne.koni(y, Vector3(0, 1.4 + i * 1.3, 0), 1.7 - i * 0.4, 2.0, yaprak.darkened(0.15 - 0.05 * i), 7)
	else:
		HaritaSahne.kure(y, Vector3(0, 3.4, 0), 1.7, yaprak)
		HaritaSahne.kure(y, Vector3(0.9, 2.8, 0.4), 1.1, yaprak.darkened(0.08))
		HaritaSahne.kure(y, Vector3(-0.8, 2.9, -0.5), 1.2, yaprak.lightened(0.06))
	var yerler: Array[Transform3D] = []
	var Y: float = plan["yari"]
	for i in sik:
		var a := r.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * r.randf_range(Y * 1.45, Y * 2.0)
		if absf(p.x) < 6.0 and p.y > 0.0:
			continue
		yerler.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.9, 1.6)), Vector3(p.x, 0, p.y)))
	for i in 60:
		if yerler.size() >= sik + 7:
			break
		var p := Vector2(r.randf_range(-43, 43), r.randf_range(-43, 43))
		var alan := Rect2(p - Vector2(1.6, 1.6), Vector2(3.2, 3.2))
		if maxf(absf(p.x), absf(p.y)) < 23.0 or absf(p.x) < 6.0 or plan["tarlalar"].any(func(t): return t.intersects(alan)) or plan["agil"].intersects(alan) or plan["binalar"].any(func(x): return Plan.alan(x).grow(1.0).intersects(alan)) or plan["kapilar"].values().any(func(k): return k.distance_to(p) < 3.0):
			continue
		yerler.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r.randf_range(0.8, 1.1)), Vector3(p.x, 0, p.y)))
		carpisma(Vector3(p.x, 1.0, p.y), Vector3(0.5, 2.0, 0.5))
	_coklu(y.commit(), yerler, "Agaclar")

## Ekin öbekleri: boyu ve rengi olgunluğa göre (yeşil filizden altın başağa).
func _ekinler(tarlalar: Array, ekin: float, r: RandomNumberGenerator) -> void:
	if ekin < 0.04:
		return
	var y := SurfaceTool.new()
	y.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.34, 0.52, 0.2).lerp(Color(0.86, 0.68, 0.26), smoothstep(0.45, 0.95, ekin))
	# Öbek başına ince saplar; olgunlaşınca uçlarda başak
	for i in 9:
		var x := (i % 3 - 1) * 0.36 + (0.12 if i / 3 == 1 else 0.0)
		var z := (i / 3 - 1) * 0.42
		var boy := lerpf(0.15, 1.1, ekin) * (0.85 + 0.07 * (i * 5 % 4))
		HaritaSahne.prizma(y, Vector3(x, 0, z), Vector3(0.1, boy, 0.16), c.darkened(0.05 * (i % 4)), i * 0.7)
		if ekin > 0.6 and Ayarlar.kalite > 0:
			HaritaSahne.kutu(y, Vector3(x, boy * 0.95, z), Vector3(0.1, 0.24, 0.1), c.lightened(0.12), i * 0.7)
	var mesh := y.commit()
	for t: Rect2 in tarlalar:
		var yerler: Array[Transform3D] = []
		var z := t.position.y + 1.0
		while z < t.end.y - 0.5:
			var x := t.position.x + 1.0
			while x < t.end.x - 0.5:
				yerler.append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.25, 0.25)).scaled(Vector3(1, r.randf_range(0.8, 1.15), 1)), Vector3(x, 0.02, z)))
				x += 1.35
			z += 1.7
		# Tarla başına ayrı parça: görüş dışındaki çizilmez; ince saplar gölge düşürmez
		_coklu(mesh, yerler, "Ekin", false)

func _suru(a: Rect2, adet: int, r: RandomNumberGenerator) -> void:
	var y := SurfaceTool.new()
	y.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yun := Color(0.88, 0.85, 0.78)
	HaritaSahne.kure(y, Vector3(0, 0.62, 0.12), 0.36, yun)
	HaritaSahne.kure(y, Vector3(0, 0.62, -0.22), 0.34, yun.darkened(0.04))
	HaritaSahne.kutu(y, Vector3(0, 0.78, -0.62), Vector3(0.2, 0.24, 0.32), Color(0.25, 0.21, 0.18))
	for i in 4:
		HaritaSahne.kutu(y, Vector3(0.16 * (1 if i % 2 == 0 else -1), 0.17, 0.26 if i < 2 else -0.3), Vector3(0.09, 0.36, 0.09), Color(0.25, 0.21, 0.18))
	var yerler: Array[Transform3D] = []
	for i in mini(adet, 30):
		var p := Vector2(r.randf_range(a.position.x + 1.2, a.end.x - 1.2), r.randf_range(a.position.y + 1.2, a.end.y - 1.2))
		yerler.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.1)), Vector3(p.x, 0, p.y)))
	_coklu(y.commit(), yerler, "Suru")

func _tezgah(p: Dictionary, r: RandomNumberGenerator) -> void:
	_parca_sec(p["merkez"])
	_m = Vector3(p["merkez"].x, 0, p["merkez"].y)
	_on = Vector3(p["yon"].x, 0, p["yon"].y)
	_sag = Vector3(-_on.z, 0, _on.x)
	var ahsap := Color(0.42, 0.3, 0.18)
	_k(sa, 0, 0, 0.3, Vector3(3.2, 0.95, 0.9), ahsap)
	for i in [-1.0, 1.0]:
		for j in [-1.0, 1.0]:
			_k(sa, i * 1.55, 0, j * 1.0, Vector3(0.12, 2.5 if j < 0 else 2.2, 0.12), ahsap.darkened(0.2))
	var c: Color = [renk, renk2, Color(0.72, 0.3, 0.2), Color(0.78, 0.68, 0.4)][r.randi() % 4]
	for i in 4:
		_k(sk, -1.35 + i * 0.9, 2.3, 0.1, Vector3(0.9, 0.08, 2.6), c if i % 2 == 0 else Color(0.86, 0.82, 0.72))
	for i in 6:
		var mal: Color = [Color(0.75, 0.25, 0.15), Color(0.8, 0.62, 0.2), Color(0.35, 0.5, 0.2), Color(0.55, 0.38, 0.24)][r.randi() % 4]
		_k(sa, -1.3 + i * 0.52, 0.95, 0.35, Vector3(0.42, r.randf_range(0.12, 0.3), 0.55), mal)
	# Pazar yükseldikçe: yan yük yığını, sancak
	var s := int(p.get("seviye", 0))
	for i in s:
		_k(sa, 1.95, 0.42 * i, 0.5 - 0.1 * i, Vector3(0.55, 0.4, 0.6), Color(0.6, 0.46, 0.26).darkened(0.08 * i))
	if s >= 2:
		_k(sa, -1.55, 2.5, -1.0, Vector3(0.1, 1.5, 0.1), ahsap.darkened(0.2))
		_k(sk, -1.1, 3.2, -1.0, Vector3(0.8, 0.7, 0.05), renk if s == 2 else renk2)
	carpisma(_m + Vector3(0, 1.1, 0), Vector3(3.4, 2.2, 2.2))

func _surlar(kiyi: int, sv_sur := 0) -> void:
	var Y := Plan.YARI
	var h: float = 3.4 + float(b["sur_h"]) * 1.6 + sv_sur * 0.6
	var tas: Color = b["tas"]
	var ahsap: bool = b["ev"] == "uzun"
	var hisar := Hisar.new(b["ev"])
	for kenar in 4:
		_on = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][kenar]
		_sag = Vector3(-_on.z, 0, _on.x)
		_m = _on * Y
		var parcalar := [[-Y, -Y * 0.33], [-Y * 0.33, Y * 0.33], [Y * 0.33, Y]]
		if kenar == 2:
			parcalar = [[-Y, -Y * 0.5], [-Y * 0.5, -5.0], [5.0, Y * 0.5], [Y * 0.5, Y]]
		var deniz := (kenar == 1 and kiyi > 0) or (kenar == 3 and kiyi < 0)
		if deniz:
			# Rıhtım: liman hücresi boyunca sur açık, alçak taş kenar
			var z0: float = Plan.HUCRE[1].x - 2.0
			var z1: float = Plan.HUCRE[1].y + 2.0
			var s: float = _sag.z
			var a0 := minf(z0 * s, z1 * s)
			var a1 := maxf(z0 * s, z1 * s)
			parcalar = [[-Y, a0], [a1, Y]]
			_parca_sec(Vector2(_m.x * 0.98, (z0 + z1) * 0.5))
			_k(st, (a0 + a1) * 0.5, 0, 0, Vector3(a1 - a0, 0.5, 1.2), tas.darkened(0.2))
			carpisma(_nokta((a0 + a1) * 0.5, 2, 0), Vector3(1.2, 4, a1 - a0))
		for p in parcalar:
			var orta: float = (p[0] + p[1]) * 0.5
			var uz: float = p[1] - p[0]
			var w := _nokta(orta, 0, 0)
			_parca_sec(Vector2(w.x, w.z) * 0.98)
			var sur := sa if ahsap else st
			_govde(sur, orta, 0, 0, Vector3(uz, h, 1.8), tas, 0.69, 0.80)
			# Kaide ve seyirdim silmesi eski duvar örgüsüne katılır.
			_k(sur, orta, 0.12, 0, Vector3(uz, 0.48, 1.94), tas.darkened(0.18))
			_k(sur, orta, h - 0.31, 0, Vector3(uz, 0.26, 1.99), tas.lightened(0.08))
			carpisma(_nokta(orta, h * 0.5, 0), Vector3(uz, h, 1.8) if absf(_on.z) > 0.5 else Vector3(1.8, h, uz))
			var n := int(uz / 2.2)
			for i in n:
				_k(sa if ahsap else st, p[0] + (i + 0.5) * uz / n, h, 0.6, Vector3(1.1, 0.9, 0.5), tas.darkened(0.06))
		_hisar_kulesi(hisar, _nokta(-Y, 0, 0), h + 3.0, 2.6, kenar)
	# Kapı: iki kule, kemer, açık kanatlar; dışarı çıkış görünmez duvarla sınırlı
	_on = Vector3.BACK
	_sag = Vector3.LEFT
	_m = Vector3(0, 0, Y)
	_parca_sec(Vector2(0.5, Y * 0.98))
	for i in 2:
		var yer := _nokta(-5.6 if i == 0 else 5.6, 0, 0)
		_hisar_kulesi(hisar, yer, h + 2.4, 2.1, 4 + i)
		Hisar.flama(sk, sa, yer, h + 2.4, renk, renk2)
	hisar.kapi_kur(kok, _m, h + 2.4)
	carpisma(Vector3(0, 3, Y + 1.0), Vector3(9, 6, 0.5))

func _hisar_kulesi(hisar: Hisar, p: Vector3, h: float, r: float, no: int) -> void:
	hisar.kule_kur(kok, p, h, r, no)
	carpisma(p + Vector3(0, h * 0.5, 0), Vector3(r * 1.9, h, r * 1.9))

## Köydeki küçük gözetleme kulesi eski ölçekte kalır.
func _kule(p: Vector3, h: float, yr: float) -> void:
	var tas: Color = b["tas"].darkened(0.05)
	var s: SurfaceTool = sa if b["ev"] == "uzun" else st
	match b["kule"]:
		"koni", "dik":
			HaritaSahne.silindir(s, p, yr, h, tas, 10)
			HaritaSahne.koni(sc, p + Vector3(0, h, 0), yr * 1.2, yr * (1.5 if b["kule"] == "koni" else 2.6), renk, 10)
		"sivri":
			HaritaSahne.silindir(s, p, yr * 1.1, h, tas, 6)
			HaritaSahne.koni(sc, p + Vector3(0, h, 0), yr * 1.1, yr * 2.8, tas.lerp(renk, 0.35), 6)
		"piramit":
			HaritaSahne.kutu(s, p + Vector3(0, h * 0.5, 0), Vector3(yr * 1.8, h, yr * 1.8), tas)
			HaritaSahne.koni(sc, p + Vector3(0, h, 0), yr * 1.7, yr * 1.4, renk, 4)
		_:
			HaritaSahne.kutu(s, p + Vector3(0, h * 0.5, 0), Vector3(yr * 1.8, h, yr * 1.8), tas)
			HaritaSahne.kutu(s, p + Vector3(0, h + 0.3, 0), Vector3(yr * 2.1, 0.6, yr * 2.1), renk.lerp(tas, 0.5))
	carpisma(p + Vector3(0, h * 0.5, 0), Vector3(yr * 1.9, h, yr * 1.9))
