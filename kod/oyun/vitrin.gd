extends Node3D
## Test vitrini: kalkan ve kılıç takılma açılarını farklı pozlarda yan yana göstermek için.
## `godot -- --vitrin=klasor --poz=blok --aci=0,-90,0;0,0,0;...` gibi çalıştırılır.

var _klasor := ""
var _t := 0.0
var _kare := 0

func kur(klasor: String) -> void:
	_klasor = klasor
	var poz := "blok"
	var acilar := ["0,-90,0", "0,0,0", "0,90,0", "0,180,0"]
	var kilic_acilari: Array = []
	var zaman := 0.4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--poz="): poz = a.substr(6)
		if a.begins_with("--aci="): acilar = a.substr(6).split(";")
		if a.begins_with("--kaci="): kilic_acilari = a.substr(7).split(";")
		if a.begins_with("--zaman="): zaman = float(a.substr(8))
	var gunes := DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-40, 30, 0)
	add_child(gunes)
	var ortam := WorldEnvironment.new()
	ortam.environment = Environment.new()
	ortam.environment.background_mode = Environment.BG_COLOR
	ortam.environment.background_color = Color(0.5, 0.6, 0.7)
	ortam.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	ortam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(ortam)
	for i in acilar.size():
		var m: Node3D = load(AskerGorsel.MODELLER["sovalye"]).instantiate()
		add_child(m)
		m.position = Vector3((i - (acilar.size() - 1) * 0.5) * 1.6, 0, 0)
		m.rotation.y = PI * 0.5 if OS.get_cmdline_user_args().has("--yan") else 0.0  # Mixamo +Z: kameraya doğru (yan: sağa)
		var isk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var op: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		op.add_animation_library("a", Anims.kutuphane)
		op.play("a/" + poz)
		op.seek(zaman, true)
		op.pause()
		var v: PackedFloat64Array = acilar[i].split_floats(",")
		var ek := BoneAttachment3D.new()
		ek.bone_name = "mixamorig_LeftForeArm"
		isk.add_child(ek)
		var k := Silahlar.kalkan(Color(0.7, 0.15, 0.1))
		ek.add_child(k)
		k.position = Vector3(0, 0.18, -0.08)
		k.rotation_degrees = Vector3(v[0], v[1], v[2])
		var ek2 := BoneAttachment3D.new()
		ek2.bone_name = "mixamorig_RightHand"
		isk.add_child(ek2)
		var s := Silahlar.kilic()
		ek2.add_child(s)
		s.position = Vector3(0, 0.08, 0.03)
		var kv := PackedFloat64Array([-90, 0, 0])
		if i < kilic_acilari.size():
			kv = kilic_acilari[i].split_floats(",")
		s.rotation_degrees = Vector3(kv[0], kv[1], kv[2])
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.3, 4.6)
	kam.look_at(Vector3(0, 1.1, 0))
	kam.fov = 60
	kam.current = true

func _process(delta: float) -> void:
	_t += delta
	_kare += 1
	if _kare == 8:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_klasor + "/vitrin.png")
		get_tree().quit()
