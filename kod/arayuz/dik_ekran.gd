class_name DikEkran
extends CanvasLayer
## Telefon dik tutulurken "yatay çevir" perdesi. Oyun yalnız yatayda oynanır (web'de tutuş kilitlenemez).
## Perde açıkken oyun durur; çevrilince önceki duruma döner.

var _perde: ColorRect
var _yazi: Label
var _onceki := false

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_perde = ColorRect.new()
	_perde.color = Color(0.05, 0.04, 0.03)
	_perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_perde)
	_yazi = Label.new()
	_yazi.text = "Oynamak için telefonu yatay çevir"
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yazi.add_theme_font_override("font", Tema.baslik_fontu())
	_yazi.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_perde.add_child(_yazi)
	hide()
	get_viewport().size_changed.connect(denetle)
	denetle()

static func dik_mi(b: Vector2) -> bool:
	return b.y > b.x * 1.05

func denetle() -> void:
	var b := get_viewport().get_visible_rect().size
	_yazi.add_theme_font_size_override("font_size", int(minf(b.x, b.y) * 0.07))
	if dik_mi(b) == visible:
		return
	visible = not visible
	if visible:
		_onceki = get_tree().paused
		get_tree().paused = true
		if is_instance_valid(Dokunmatik.ornek):
			Dokunmatik.ornek.harita_kapat()  # kalkışı görülmeyen parmak taktik haritayı kilitlemesin
			Dokunmatik.ornek.sifirla()
	else:
		get_tree().paused = _onceki

## Dokunuşlar perdenin ardındaki oyuna geçmesin.
func _input(_e: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()
