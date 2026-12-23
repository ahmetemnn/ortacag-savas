class_name HaritaOrdu
extends Node3D
## Haritada gezen bir ordunun görünümü: yakından gerçek asker modeli (yürür/bekler),
## uzaktan sancaklı bir işaret; üstünde adı ve asker sayısı.

var kurulu_renk := Color.BLACK
var id := -1
var model: Node3D
var oynatici: AnimationPlayer
var sancak: MeshInstance3D
var etiket: Label3D
var _onceki := Vector3.ZERO
var _yuruyor := false
var _yakin := false

var durak := Vector2.INF
var durak_iceride := false
var _model_adi := ""
var _renk := Color.WHITE

func kur(model_adi: String, renk: Color, ad: String) -> void:
	_model_adi = model_adi
	_renk = renk

	# Sancak: direk + bayrak (her zaman görünür, uzaktan ordunun işareti)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	HaritaSahne.kutu(st, Vector3(1.2, 4.5, 0), Vector3(0.22, 9.0, 0.22), Color("4a3524"))
	HaritaSahne.kutu(st, Vector3(2.8, 7.6, 0), Vector3(3.2, 2.3, 0.1), renk)
	HaritaSahne.kutu(st, Vector3(2.8, 6.4, 0), Vector3(3.2, 0.15, 0.11), renk.lightened(0.4))
	sancak = MeshInstance3D.new()
	sancak.mesh = st.commit()
	sancak.material_override = HaritaSahne.renkli_malzeme()
	add_child(sancak)

	etiket = Label3D.new()
	etiket.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiket.fixed_size = true
	etiket.pixel_size = 0.0011
	etiket.font_size = 26
	etiket.visibility_range_end = 200.0
	etiket.outline_size = 10
	etiket.no_depth_test = true
	etiket.position = Vector3(0, 10.0, 0)
	etiket.text = ad
	add_child(etiket)
	etiket.visible = false  # adlar HaritaEtiketleri ile 2D çizilir
	_onceki = global_position

## Asker modeli ilk kez yakından göründüğünde kurulur; yerleşimdeki ve uzaktaki ordular modelsiz kalır.
func _model_kur() -> void:
	model = load(AskerGorsel.MODELLER[_model_adi]).instantiate()
	add_child(model)
	model.scale = Vector3.ONE * 2.8
	model.rotation.y = PI
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				AskerGorsel._orm_bagla(m)
				var d: StandardMaterial3D = m.duplicate()
				d.albedo_color = Color.WHITE.lerp(_renk, 0.1 if _model_adi == "sovalye" else 0.5)
				AskerGorsel._kumas_boya(d, _renk)
				mi.set_surface_override_material(i, d)
	oynatici = model.find_children("*", "AnimationPlayer", true, false)[0]
	oynatici.add_animation_library("a", Anims.kutuphane)
	oynatici.playback_default_blend_time = 0.25
	oynatici.play("a/yuru" if _yuruyor else "a/bekle")
	oynatici.seek(randf() * 2.0)

## yakin: model görünsün ve canlansın (uzakta ya da yerleşim içinde false)
func guncelle(konum: Vector3, metin: String, yakin: bool, delta: float) -> void:
	var hareket := konum - global_position
	global_position = konum
	etiket.text = metin
	if yakin != _yakin:
		_yakin = yakin
		if yakin and model == null:
			_model_kur()
		if model != null:
			model.visible = yakin
			oynatici.active = yakin
	var v := Vector2(hareket.x, hareket.z).length() / maxf(delta, 0.0001)
	var yuruyor := v > 0.4
	if Vector2(hareket.x, hareket.z).length() > 0.001:
		var hedef_aci := atan2(-hareket.x, -hareket.z)
		rotation.y = lerp_angle(rotation.y, hedef_aci, minf(1.0, delta * 8.0))
	if yuruyor != _yuruyor and yakin:
		_yuruyor = yuruyor
		oynatici.play("a/yuru" if yuruyor else "a/bekle")
	if yuruyor and yakin:
		oynatici.speed_scale = clampf(v / 3.0, 0.8, 2.2)
