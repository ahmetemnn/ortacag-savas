extends Node3D
## At ve binici pozunu kontrol için görüntüler. --acilar=a,b,c,d --y=0.6
var _kare := 0
var _cikti := "/tmp/at.png"
var _kam: Camera3D
var _resimler: Array[Image] = []
func _ready() -> void:
	var acilar := [72.0, 22.0, -95.0, 25.0]
	var y := 0.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="): _cikti = a.get_slice("=", 1)
		elif a.begins_with("--acilar="): acilar = Array(a.substr(9).split_floats(","))
		elif a.begins_with("--y="): y = float(a.substr(4))
	var d := Dunya.new(); add_child(d); d.kur(7)
	Efekt.kok = self
	var at: Node3D = load("res://assets/at/at.glb").instantiate()
	add_child(at)
	at.scale = Vector3.ONE * 0.42
	at.rotation.y = PI
	var ap: AnimationPlayer = at.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("Idle")
	var sv := Savasci.new(); add_child(sv)
	var g := AskerGorsel.new(); add_child(g)
	g.savasci = sv
	g.kur("paladin", Savas.MAVI, 0.15)
	g.bindir()
	g.binici_acilar = acilar
	g.position = Vector3(0, y, 0.25)
	_kam = Camera3D.new(); add_child(_kam); _kam.current = true; _kam.fov = 45
func _process(_d: float) -> void:
	_kare += 1
	var konumlar := [Vector3(5, 1.6, 0), Vector3(0, 1.8, -5.5), Vector3(3.5, 2.5, 3.5)]
	var i := (_kare - 20) / 10
	if i >= konumlar.size():
		var w := _resimler[0].get_width(); var h := _resimler[0].get_height()
		var out := Image.create(w * _resimler.size(), h, false, _resimler[0].get_format())
		for j in _resimler.size(): out.blit_rect(_resimler[j], Rect2i(0, 0, w, h), Vector2i(j * w, 0))
		out.save_png(_cikti)
		get_tree().quit(); return
	if i >= 0:
		_kam.position = konumlar[i]; _kam.look_at(Vector3(0, 1.4, 0))
		if (_kare - 20) % 10 == 9:
			_resimler.append(get_viewport().get_texture().get_image())
