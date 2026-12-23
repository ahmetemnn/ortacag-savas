class_name DugmeYerlesimi
extends Control
## Savaş düğmelerini sürükleyerek yerleştirme ekranı (Ayarlar içinden açılır).

var _tut := ""
var _parmak := -1
var _bas := Vector2.ZERO
var _yer := Rect2()
var _uyari: Label
var _u := 80.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var b := _ekran()
	_u = DugmeDuzeni.birim(b)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", int(_u * 0.12))
	add_child(v)
	var l := Label.new()
	l.text = "Düğmeyi parmağınla sürükle, istediğin yerde bırak."
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	_uyari = Label.new()
	_uyari.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_uyari.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_uyari.text = " " if DugmeDuzeni.gecerli(b) else "Kayıtlı yerler bu ekrana sığmıyor; baştaki yerler gösteriliyor."
	v.add_child(_uyari)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", int(_u * 0.2))
	v.add_child(h)
	for t in [["Baştaki yerler", sifirla], ["Bitti", queue_free]]:
		var d := Button.new()
		d.text = t[0]
		d.custom_minimum_size = Vector2(_u * 1.9, _u * 0.6)
		d.pressed.connect(t[1])
		h.add_child(d)
	resized.connect(queue_redraw)

func _ekran() -> Vector2:
	return get_viewport().get_visible_rect().size

func sifirla() -> void:
	Ayarlar.ata("dugme_yerleri", {})
	_uyari.text = "Düğmeler baştaki yerine döndü."
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	# Projede dokunma fareye çevrilmez: ikisi de ayrı işlenir. Yalnız tutan parmak sürükler.
	if e is InputEventScreenTouch:
		if e.pressed and _parmak == -1:
			_parmak = e.index
			tut(e.position)
		elif not e.pressed and e.index == _parmak:
			_parmak = -1
			if e.canceled:
				_tut = ""
				queue_redraw()
			else:
				birak()
	elif e is InputEventScreenDrag:
		if e.index == _parmak:
			surukle(e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			tut(e.position)
		else:
			birak()
	elif e is InputEventMouseMotion:
		surukle(e.position)

func tut(p: Vector2) -> void:
	_tut = ""
	for id: String in DugmeDuzeni.ADLAR:
		if DugmeDuzeni.gorunur(id) and DugmeDuzeni.alan(id, _ekran()).has_point(p):
			_tut = id
			_yer = DugmeDuzeni.alan(id, _ekran())
			_bas = p - _yer.position
	queue_redraw()

func surukle(p: Vector2) -> void:
	if _tut != "" and p.is_finite():
		_yer.position = p - _bas
		_yer = DugmeDuzeni.sigdir(_yer, _ekran())
		queue_redraw()

func birak() -> void:
	if _tut == "":
		return
	var id := _tut
	_tut = ""
	queue_redraw()
	var b := _ekran()
	if DugmeDuzeni.binen(id, _yer, b) != "":
		_uyari.text = "Orası dolu, düğme yerine döndü."
		return
	var d := (_yer.position - DugmeDuzeni.varsayilan(id, b).position) / DugmeDuzeni.birim(b)
	if Ayarlar.solak:
		d.x = -d.x
	var yeni: Dictionary = Ayarlar.dugme_yerleri.duplicate() if DugmeDuzeni.gecerli(b) else {}
	yeni[id] = d
	Ayarlar.ata("dugme_yerleri", yeni)
	_uyari.text = "Kaydedildi."

func _draw() -> void:
	var b := _ekran()
	draw_rect(Rect2(Vector2.ZERO, b), Color(0.05, 0.04, 0.03, 0.93))
	var s := DugmeDuzeni.ust_serit(b)
	draw_rect(s, Color(1, 1, 1, 0.08))
	for id: String in DugmeDuzeni.ADLAR:
		if not DugmeDuzeni.gorunur(id):
			continue
		var r := _yer if id == _tut else DugmeDuzeni.alan(id, b)
		var renk := Tema.ALTIN
		if id == _tut:
			renk = Tema.KIRMIZI if DugmeDuzeni.binen(id, r, b) != "" else Tema.YESIL
		if id in ["saldiri", "blok", "tekme", "can"]:
			draw_circle(r.get_center(), r.size.x * 0.5, Color(renk, 0.25))
			draw_arc(r.get_center(), r.size.x * 0.5, 0, TAU, 40, renk, 3.0)
		else:
			draw_rect(r, Color(renk, 0.25))
			draw_rect(r, renk, false, 3.0)
		draw_string(ThemeDB.fallback_font, Vector2(r.position.x - _u, r.get_center().y + _u * 0.06), Ceviri.y(DugmeDuzeni.ADLAR[id]),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x + _u * 2.0, int(_u * 0.16), Color.WHITE)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
