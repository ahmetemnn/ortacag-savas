extends RefCounted
## Faz 4: materyaller/*.tres malzemelerini köşe rengiyle boyanan yapılara uyarlar.
## Doku ortalaması bire çekilir; böylece kültür ve bölge renkleri korunur, ayrıntı ve hafif ton dokudan gelir.

## Dokuların doğrusal ortalaması (araclar/materyal_test denetler)
const ORTALAMA := {
	"tas_duvar": Vector3(0.265, 0.218, 0.141), "siva_duvar": Vector3(0.326, 0.249, 0.169),
	"ahsap_kalas": Vector3(0.152, 0.131, 0.105), "kiremit": Vector3(0.272, 0.093, 0.039),
	"saman": Vector3(0.334, 0.242, 0.137), "camur": Vector3(0.076, 0.06, 0.039),
	"cimen": Vector3(0.311, 0.229, 0.101), "parke": Vector3(0.272, 0.221, 0.142),
	"arena_kumu": Vector3(0.224, 0.17, 0.107), "demir": Vector3(0.09, 0.066, 0.049),
	"deri": Vector3(0.082, 0.026, 0.005), "keten": Vector3(0.264, 0.188, 0.1),
}
static var _onbellek := {}

## ton: 0 yalnız desen (renk tamamen köşeden), 1 dokunun kendi rengi
static func carpan(ad: String, ton := 0.35) -> Color:
	var o: Vector3 = ORTALAMA[ad]
	var gri := o.x * 0.3 + o.y * 0.59 + o.z * 0.11
	var b := Vector3(lerpf(o.x, gri, ton), lerpf(o.y, gri, ton), lerpf(o.z, gri, ton))
	return Color(1.0 / b.x, 1.0 / b.y, 1.0 / b.z).linear_to_srgb()

static func malzeme(ad: String, triplanar := true, olcek := 0.0) -> StandardMaterial3D:
	var k := "%s%s%.2f" % [ad, triplanar, olcek]
	if not _onbellek.has(k):
		var m: StandardMaterial3D = load("res://materyaller/%s.tres" % ad).duplicate()
		m.set_meta(&"kaplama", ad)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = carpan(ad)
		m.uv1_triplanar = triplanar
		m.uv1_world_triplanar = triplanar
		m.uv1_triplanar_sharpness = 4.0
		if olcek > 0.0:
			m.uv1_scale = Vector3.ONE * olcek
		_onbellek[k] = m
	return _onbellek[k]

## Zemin parçası: düz renkli (köşe rengi yok), dünya ölçekli
static func zemin(ad: String, renk: Color, olcek: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = malzeme(ad, true, olcek).duplicate()
	m.vertex_color_use_as_albedo = false
	m.albedo_color = (renk.srgb_to_linear() * carpan(ad, 0.5).srgb_to_linear()).linear_to_srgb()
	m.roughness_texture = null  # geniş yüzeyde bir doku okuması tasarruf
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_BACK
	return m

## Eğimli yüzeyler (çatı, bez): doku eğim boyunca aksın diye UV'yi yüzey düzleminden yazar.
static func uv_yaz(st: SurfaceTool) -> ArrayMesh:
	var a := st.commit_to_arrays()
	if a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_VERTEX].is_empty():
		return null
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	var tg := PackedFloat32Array()
	uv.resize(v.size())
	tg.resize(v.size() * 4)
	for i in v.size():
		var y := Vector3.UP.cross(n[i])
		y = y.normalized() if y.length_squared() > 0.001 else Vector3.RIGHT
		var ust := n[i].cross(y)
		uv[i] = Vector2(v[i].dot(y), -v[i].dot(ust))
		tg[i * 4] = y.x
		tg[i * 4 + 1] = y.y
		tg[i * 4 + 2] = y.z
		tg[i * 4 + 3] = 1.0
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TANGENT] = tg
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
