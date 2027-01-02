extends Node3D
## Yerel -Z açık denize bakar, Y=0 su seviyesidir. Gemi ölçüleri metredir.
## Yalnız liman kurulurken yükle. İç şehirler model ve dokuları belleğe almaz.
const MODELLER := ["res://assets/gemi/yelkenli.glb", "res://assets/gemi/kadirga.glb"]
const ADLAR := ["Yük yelkenlisi", "Refakatli kadırga"]
const ARALIK := 4.9
var gemiler: Array[Node3D] = []
var _an := 0.0

func kur() -> void:
	for i in MODELLER.size():
		var gemi := (load(MODELLER[i]) as PackedScene).instantiate() as Node3D
		gemi.position.x = ARALIK * (-1 if i == 0 else 1)
		add_child(gemi)
		gemiler.append(gemi)
		for ag in gemi.find_children("*", "MeshInstance3D", true, false):
			ag.visibility_range_end = 94.0
			ag.visibility_range_end_margin = 5.0

func _process(delta: float) -> void:
	_an = fmod(_an + delta, TAU * 10.0)
	for i in gemiler.size():
		var faz := _an * (1.4 if i == 0 else 1.1) + i * 2.0
		var g := gemiler[i]
		g.position.y = 0.042 * sin(faz)
		g.rotation.z = 0.019 * sin(faz + 0.75)
		g.rotation.x = 0.008 * cos(_an * 0.8 + i)

## Sahnedeki gemileri aynı ekranda göster. İkinci bir çizim alanı oluşturma.
func incele(ui: SehirArayuz) -> void:
	ui._pencere_kapat()
	var pencere := Bakis.new()
	pencere.name = "GemiInceleme"
	ui._pencere = pencere
	ui.add_child(pencere)
	pencere.kur(ui, self)

class Bakis extends Control:
	var rihtim: Node3D
	var kamera := Camera3D.new()
	var onceki: Camera3D
	var secim := 0
	var dugmeler: Array[Button] = []
	var aci := 0.82
	var yukseklik := 0.29
	var parmak := -1

	func kur(ui: SehirArayuz, yer: Node3D) -> void:
		rihtim = yer
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		onceki = get_viewport().get_camera_3d()
		kamera.fov = 53.0
		kamera.near = 0.25
		kamera.far = 225.0
		add_child(kamera)
		var pay := GuvenliAlan.pay(get_viewport_rect().size)
		var bas := HBoxContainer.new()
		add_child(bas)
		bas.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		bas.offset_left = pay.x + 0.24 * ui.u
		bas.offset_right = -bas.offset_left
		bas.offset_top = pay.y + 0.16 * ui.u
		ui._dugme(bas, "Limana dön", ui.sahne.mekan_ac.bind("liman"))
		var ipucu := Label.new()
		ipucu.text = "Bakmak için sürükle"
		ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ipucu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ipucu.clip_text = true
		ipucu.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
		ipucu.add_theme_color_override("font_outline_color", Color.BLACK)
		ipucu.add_theme_constant_override("outline_size", int(ui.u * 0.07))
		ipucu.add_theme_font_size_override("font_size", Tema.boy(ui.u * 0.32))
		bas.add_child(ipucu)
		if Kampanya.deniz.liman_mi(ui.sahne.y):
			ui._dugme(bas, "Deniz seferleri", Kampanya.deniz.pencere.bind(ui, ui.sahne.y))
		var sec := HBoxContainer.new()
		add_child(sec)
		sec.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		sec.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sec.alignment = BoxContainer.ALIGNMENT_CENTER
		sec.offset_bottom = -pay.z - ui.u * 0.18
		sec.offset_top = sec.offset_bottom - ui.u * 0.96
		sec.add_theme_constant_override("separation", int(ui.u * 0.2))
		for i in ADLAR.size():
			var dugme := ui._dugme(sec, ADLAR[i], goster.bind(i))
			dugme.custom_minimum_size.x = ui.u * 4.7
			dugmeler.append(dugme)
		goster(0)
		kamera.make_current()

	func goster(i: int) -> void:
		secim = i
		aci = 0.82 if i == 0 else 1.20
		yukseklik = 0.29
		for j in dugmeler.size():
			dugmeler[j].disabled = j == i
		_kadraj()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed and not e.canceled and parmak == -1:
				parmak = e.index
			elif e.index == parmak and (not e.pressed or e.canceled):
				parmak = -1
		elif e is InputEventScreenDrag and e.index == parmak:
			_surukle(e.relative)
		elif e is InputEventMouseMotion and parmak == -1 and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_surukle(e.relative)

	func _surukle(d: Vector2) -> void:
		# Dış bordada kal. İskele ve öteki gemi kamerayı kapatmasın.
		aci = clampf(aci + (1 if secim == 0 else -1) * 3.4 * d.x / maxf(size.x, 1.0), 0.08, 1.91)
		yukseklik = clampf(yukseklik + 1.1 * d.y / maxf(size.y, 1.0), 0.06, 0.56)
		_kadraj()

	func _kadraj() -> void:
		var yon := -1.0 if secim == 0 else 1.0
		var hedef := Vector3(yon * ARALIK, 3.85, -0.40)
		var yatay := Vector3(yon * sin(aci), 0.0, -cos(aci))
		var dis := yatay * cos(yukseklik) + Vector3.UP * sin(yukseklik)
		var uzaklik := 14.7 + 2.7 * sin(yukseklik) * absf(cos(aci))
		kamera.global_position = rihtim.to_global(hedef + dis * uzaklik)
		kamera.look_at(rihtim.to_global(hedef))
		kamera.reset_physics_interpolation()

	func _exit_tree() -> void:
		if is_instance_valid(onceki) and onceki.is_inside_tree() and kamera.current:
			onceki.make_current()
