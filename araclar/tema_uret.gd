extends Node
## arayuz/ortacag_tema.tres dosyasını ilk değerleriyle yazar. Sonradan Godot düzenleyicisinde değiştirilebilir;
## yeniden çalıştırmak elle yapılan değişiklikleri siler.
## godot --headless --path . res://araclar/tema_uret.tscn
const U := 60.0

func _suslu(zemin: Color, kenar: Color, sus: bool, dugme: bool) -> SusluKutu:
	var k := SusluKutu.new()
	k.u = U
	k.zemin = zemin
	k.kenar = kenar
	k.sus = sus
	k.dugme = dugme
	k.content_margin_left = U * (0.28 if dugme else 0.32)
	k.content_margin_right = k.content_margin_left
	k.content_margin_top = U * (0.12 if dugme else 0.32)
	k.content_margin_bottom = k.content_margin_top
	return k

func _duz(zemin: Color, kenar: Color, cizgi: int, kose: float, pay := 0.0) -> StyleBoxFlat:
	var k := StyleBoxFlat.new()
	k.bg_color = zemin
	k.border_color = kenar
	k.set_border_width_all(cizgi)
	k.set_corner_radius_all(int(U * kose))
	if pay > 0.0:
		k.set_content_margin_all(U * pay)
	return k

func _ready() -> void:
	var altin := Color(0.78, 0.61, 0.32)
	var koyu := Color(0.42, 0.32, 0.17)
	var t := Theme.new()
	t.default_font = load("res://assets/yazi/alegreya_sans_orta.ttf")
	t.default_font_size = int(U * 0.38)
	t.set_color("font_color", "Label", Tema.YAZI)
	var panel := _suslu(Color(0.17, 0.12, 0.08, 0.96), altin, true, false)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	var ince := _suslu(Color(0.15, 0.105, 0.07, 0.98), altin, false, false)
	ince.set_content_margin_all(U * 0.14)
	for tur in ["PopupMenu", "TooltipPanel", "PopupPanel"]:
		t.set_stylebox("panel", tur, ince)
	var d := {
		"normal": _suslu(Color(0.29, 0.195, 0.115, 0.97), altin, false, true),
		"hover": _suslu(Color(0.37, 0.25, 0.145, 0.98), altin.lightened(0.15), false, true),
		"pressed": _suslu(Color(0.5, 0.35, 0.16, 0.98), altin.lightened(0.25), false, true),
		"disabled": _suslu(Color(0.14, 0.115, 0.095, 0.85), koyu, false, true),
	}
	d["hover_pressed"] = d["pressed"]
	for tur in ["Button", "OptionButton"]:
		for ad in d:
			t.set_stylebox(ad, tur, d[ad])
		t.set_stylebox("focus", tur, StyleBoxEmpty.new())
		t.set_color("font_color", tur, Tema.ALTIN_ACIK)
		t.set_color("font_hover_color", tur, Color(1, 0.95, 0.8))
		t.set_color("font_pressed_color", tur, Color(1, 1, 0.9))
		t.set_color("font_disabled_color", tur, Color(0.5, 0.45, 0.38))
	t.set_font("font", "Button", Tema.baslik_fontu())
	t.set_font_size("font_size", "Button", int(U * 0.3))
	# Çubuklar: demir çerçeveli oluk, mat altın dolgu
	t.set_stylebox("background", "ProgressBar", _duz(Color(0.06, 0.05, 0.045, 0.85), Color(0.3, 0.3, 0.31), 2, 0.05))
	t.set_stylebox("fill", "ProgressBar", _duz(altin, altin.lightened(0.25), 1, 0.05))
	for ad in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", ad, _duz(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0, 0.06, 0.08))
		for tut in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(tut, ad, _duz(koyu if tut == "grabber" else altin, Color(0.2, 0.2, 0.21), 1, 0.06, 0.08))
	for ad in ["normal", "focus", "read_only"]:
		t.set_stylebox(ad, "LineEdit", _duz(Color(0.08, 0.06, 0.045, 0.9), altin if ad == "focus" else Color(0.34, 0.31, 0.27), 2, 0.05, 0.14))
	t.set_color("font_color", "LineEdit", Tema.YAZI)
	# Parşömen şerit: Tema.baslik kullanır
	var p := _suslu(Color(1, 1, 1), altin, false, false)
	p.parsomen = true
	p.content_margin_left = U * 0.75
	p.content_margin_right = U * 0.75
	p.content_margin_top = U * 0.03
	p.content_margin_bottom = U * 0.05
	t.set_stylebox("normal", "Parsomen", p)
	print("TEMA ", ResourceSaver.save(t, Tema.YOL))
	get_tree().quit()
