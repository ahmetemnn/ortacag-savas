class_name Tema
## Ortak arayüz teması: koyu deri zemin, altın süslü kenarlar, Cinzel başlıklar.
## Yazı tipleri: Cinzel ve Alegreya Sans (SIL Open Font License, assets/yazi).

const ALTIN := Color(0.86, 0.69, 0.38)
const ALTIN_ACIK := Color(1.0, 0.86, 0.55)
const ALTIN_KOYU := Color(0.45, 0.33, 0.16)
const DERI := Color(0.16, 0.12, 0.09)
const YAZI := Color(0.93, 0.88, 0.76)
const SOLUK := Color(0.72, 0.66, 0.55)
const KIRMIZI := Color(0.85, 0.3, 0.25)
const YESIL := Color(0.55, 0.85, 0.45)

static var _deri_doku: ImageTexture
static var _baslik_font: FontVariation
static var _govde_font: FontFile
static var _kalin_font: FontFile
static var _tema: Theme
static var _tema_u := 0.0

static func deri_dokusu() -> ImageTexture:
	if _deri_doku == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.06
		n.fractal_octaves = 4
		var n2 := FastNoiseLite.new()
		n2.seed = 11
		n2.noise_type = FastNoiseLite.TYPE_CELLULAR
		n2.frequency = 0.09
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				var a := n.get_noise_2d(x, y) * 0.5 + 0.5
				var b := n2.get_noise_2d(x, y) * 0.5 + 0.5
				var v := 0.78 + a * 0.3 + b * 0.12
				img.set_pixel(x, y, Color(v, v, v))
		_deri_doku = ImageTexture.create_from_image(img)
	return _deri_doku

static func baslik_fontu() -> Font:
	if _baslik_font == null:
		_baslik_font = FontVariation.new()
		_baslik_font.base_font = load("res://assets/yazi/cinzel.ttf")
		_baslik_font.variation_opentype = {"wght": 700}
		_baslik_font.fallbacks = [govde_fontu()]
	return _baslik_font

static func govde_fontu() -> Font:
	if _govde_font == null:
		_govde_font = load("res://assets/yazi/alegreya_sans_orta.ttf")
		_govde_font.fallbacks = [ThemeDB.fallback_font]
	return _govde_font

static func kalin_font() -> Font:
	if _kalin_font == null:
		_kalin_font = load("res://assets/yazi/alegreya_sans_kalin.ttf")
		_kalin_font.fallbacks = [ThemeDB.fallback_font]
	return _kalin_font

## Panel: deri doku, kenara doğru koyulaşma, çift altın çizgi, köşe süsleri.
static func panel(u: float, sus := true, opak := 0.96) -> SusluKutu:
	var k := SusluKutu.new()
	k.u = u
	k.sus = sus
	k.zemin = Color(DERI, opak)
	k.set_content_margin_all(u * (0.32 if sus else 0.18))
	return k

static func dugme(u: float, durum: String) -> SusluKutu:
	var k := SusluKutu.new()
	k.u = u
	k.sus = false
	k.dugme = true
	match durum:
		"hover": k.zemin = Color(0.3, 0.22, 0.13, 0.97)
		"pressed": k.zemin = Color(0.46, 0.33, 0.16, 0.98)
		"disabled": k.zemin = Color(0.13, 0.11, 0.09, 0.85)
		_: k.zemin = Color(0.23, 0.17, 0.11, 0.97)
	k.kenar = ALTIN if durum != "disabled" else ALTIN_KOYU
	k.content_margin_left = u * 0.28
	k.content_margin_right = u * 0.28
	k.content_margin_top = u * 0.12
	k.content_margin_bottom = u * 0.12
	return k

static func olustur(u: float) -> Theme:
	if _tema != null and is_equal_approx(_tema_u, u):
		return _tema
	var t := Theme.new()
	t.default_font = govde_fontu()
	t.default_font_size = int(u * 0.38)
	t.set_color("font_color", "Label", YAZI)
	t.set_stylebox("panel", "PanelContainer", panel(u))
	t.set_stylebox("panel", "Panel", panel(u))
	for d in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(d, "Button", dugme(u, d))
	t.set_stylebox("hover_pressed", "Button", dugme(u, "pressed"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", baslik_fontu())
	t.set_font_size("font_size", "Button", int(u * 0.3))
	t.set_color("font_color", "Button", ALTIN_ACIK)
	t.set_color("font_hover_color", "Button", Color(1, 0.95, 0.8))
	t.set_color("font_pressed_color", "Button", Color(1, 1, 0.9))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.45, 0.38))
	var arka := StyleBoxFlat.new()
	arka.bg_color = Color(0, 0, 0, 0.5)
	arka.border_color = ALTIN_KOYU
	arka.set_border_width_all(1)
	arka.set_corner_radius_all(int(u * 0.08))
	var dolgu := StyleBoxFlat.new()
	dolgu.bg_color = ALTIN
	dolgu.set_corner_radius_all(int(u * 0.08))
	t.set_stylebox("background", "ProgressBar", arka)
	t.set_stylebox("fill", "ProgressBar", dolgu)
	var kay := StyleBoxFlat.new()
	kay.bg_color = Color(0, 0, 0, 0.35)
	kay.set_corner_radius_all(int(u * 0.06))
	kay.content_margin_left = u * 0.08
	kay.content_margin_right = u * 0.08
	var tut := StyleBoxFlat.new()
	tut.bg_color = ALTIN_KOYU
	tut.set_corner_radius_all(int(u * 0.06))
	tut.content_margin_left = u * 0.08
	tut.content_margin_right = u * 0.08
	for ad in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", ad, kay)
		t.set_stylebox("grabber", ad, tut)
		t.set_stylebox("grabber_highlight", ad, tut)
		t.set_stylebox("grabber_pressed", ad, tut)
	_tema = t
	_tema_u = u
	return t

## Başlık etiketi (Cinzel, altın)
static func baslik(metin: String, u: float, olcek := 0.5) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_override("font", baslik_fontu())
	l.add_theme_font_size_override("font_size", int(u * olcek))
	l.add_theme_color_override("font_color", ALTIN_ACIK)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", int(maxf(1.0, u * 0.03)))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## Süslü ayraç çizgisi
static func ayrac(u: float) -> Control:
	var c := AyracCizgi.new()
	c.custom_minimum_size = Vector2(u * 2.0, u * 0.22)
	return c
