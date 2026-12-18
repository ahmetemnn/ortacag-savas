extends Node3D
## Bir animasyonu birkaç anda pozlayıp yan yana görüntü alır.
## godot --path . res://araclar/poz_test.tscn -- --cikti=dosya.png --anim=yol --anlar=0.1,0.5,0.9
var _cikti := "/tmp/poz.png"
var _yol := ""
var _anlar: Array = []
var _i := 0
var _kare := 0
var sk: Skeleton3D
var an: Animation
var izler := []
var _resimler: Array[Image] = []
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="): _cikti = a.get_slice("=", 1)
		elif a.begins_with("--anim="): _yol = a.substr(7)
		elif a.begins_with("--anlar="):
			for x in a.substr(8).split(","): _anlar.append(float(x))
	var model: Node3D = load("res://assets/karakterler/paladin.fbx").instantiate()
	add_child(model)
	model.rotation.y = PI
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	ap.stop()
	var ek := BoneAttachment3D.new(); ek.bone_name = "mixamorig_RightHand"; sk.add_child(ek)
	var k := Silahlar.kilic(true); ek.add_child(k); k.position = Vector3(0, 0.08, 0.03); k.rotation_degrees = Vector3(-90, 0, 0)
	var sahne: Node = load(_yol).instantiate()
	var o: AnimationPlayer = sahne.find_children("*", "AnimationPlayer", true, false)[0]
	an = o.get_animation(o.get_animation_list()[0])
	for ti in an.get_track_count():
		var bi := sk.find_bone(String(an.track_get_path(ti)).get_slice(":", 1))
		if bi >= 0: izler.append([ti, bi, an.track_get_type(ti)])
	var kam := Camera3D.new(); add_child(kam)
	kam.position = Vector3(0, 1.4, -3.6); kam.look_at(Vector3(0, 1.1, 0)); kam.current = true
	var isik := DirectionalLight3D.new(); add_child(isik); isik.rotation_degrees = Vector3(-40, 160, 0)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.55, 0.6); we.environment.ambient_light_color = Color.WHITE; we.environment.ambient_light_energy = 0.5
	add_child(we)
func _process(_d: float) -> void:
	_kare += 1
	if _i >= _anlar.size():
		var w := _resimler[0].get_width(); var h := _resimler[0].get_height()
		var out := Image.create(w * _resimler.size(), h, false, _resimler[0].get_format())
		for j in _resimler.size(): out.blit_rect(_resimler[j], Rect2i(0, 0, w, h), Vector2i(j * w, 0))
		out.save_png(_cikti)
		get_tree().quit(); return
	var t: float = _anlar[_i]
	for iz in izler:
		if iz[2] == Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(iz[1], an.rotation_track_interpolate(iz[0], t))
		elif iz[2] == Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(iz[1], an.position_track_interpolate(iz[0], t))
	if _kare % 3 == 0:
		_resimler.append(get_viewport().get_texture().get_image())
		_i += 1
