extends Node3D
## Sadece dünyayı kurup birkaç açıdan ekran görüntüsü alır (görsel ayar için).
## godot --path . res://araclar/manzara_test.tscn -- --cikti=klasor
var _cikti := "/tmp"
var _kare := 0
var _kamera: Camera3D
const ACILAR := [
	[Vector3(0, 1.7, 14), Vector3(0, 1.4, -10)],
	[Vector3(-30, 2.0, 10), Vector3(-70, 6, -5)],
	[Vector3(10, 8, 40), Vector3(0, 0, 0)],
	[Vector3(-2, 1.0, 30), Vector3(-14, 0.6, 31)],
]
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="):
			_cikti = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_cikti)
	var d := Dunya.new()
	add_child(d)
	d.kur(7)
	Efekt.kok = self
	_kamera = Camera3D.new()
	_kamera.fov = 70
	add_child(_kamera)
	_kamera.current = true
func _process(_d: float) -> void:
	_kare += 1
	var i := (_kare - 20) / 15
	if i >= ACILAR.size():
		get_tree().quit()
		return
	if i >= 0:
		_kamera.position = ACILAR[i][0]
		_kamera.look_at(ACILAR[i][1])
		if (_kare - 20) % 15 == 14:
			get_viewport().get_texture().get_image().save_png("%s/m%d.png" % [_cikti, i])
