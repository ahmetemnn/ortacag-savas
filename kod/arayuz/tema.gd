class_name Tema
## Ortak arayüz teması: koyu ahşap, parşömen başlık, demir ve altın çerçeve, Cinzel yazı.
## Kaynak arayuz/ortacag_tema.tres (TABAN birime göre); burada ekran birimine ölçeklenir.
## Yazı tipleri: Cinzel ve Alegreya Sans (SIL Open Font License, assets/yazi).

const ALTIN := Color(0.86, 0.69, 0.38)
const ALTIN_ACIK := Color(1.0, 0.86, 0.55)
const ALTIN_KOYU := Color(0.45, 0.33, 0.16)
const MUREKKEP := Color(0.2, 0.12, 0.06)
const TABAN := 60.0
const YOL := "res://arayuz/ortacag_tema.tres"
const YAZI := Color(0.93, 0.88, 0.76)
const SOLUK := Color(0.72, 0.66, 0.55)
## Renk paletleri: [kötü, iyi, dost, düşman, dolu can, boş can, haritada dost, haritada düşman].
## Kırmızı-yeşil ve mavi-sarı renk körlüğünde de ayrılan çiftler; durum yalnız renkle anlatılmaz.
const PALETLER := [
	[Color(0.8, 0.36, 0.28), Color(0.58, 0.76, 0.44), Color("5a77a3"), Color("a3473a"), Color("6a9a4a"), Color("9e3a2e"), Color("74c4ff"), Color("fa8374")],
	[Color(0.95, 0.5, 0.1), Color(0.42, 0.74, 0.96), Color("2f7fc4"), Color("d9730d"), Color("4a9fd8"), Color("d9730d"), Color("74c4ff"), Color("ff9a3c")],
	[Color(0.9, 0.3, 0.32), Color(0.3, 0.8, 0.74), Color("1f8f86"), Color("b5303a"), Color("2f9f94"), Color("b5303a"), Color("5fe0d2"), Color("ff7d86")],
]
static var KIRMIZI: Color:
	get: return _palet()[0]
static var YESIL: Color:
	get: return _palet()[1]

static func _palet() -> Array:
	return PALETLER[palet]

static func taraf_rengi(dost: bool) -> Color:
	return _palet()[2 if dost else 3]

static func harita_rengi(dost: bool) -> Color:
	return _palet()[6 if dost else 7]

static func can_rengi(oran: float) -> Color:
	return (_palet()[5] as Color).lerp(_palet()[4], oran)

## Yazı boyu: küçük yazılar ayarlanan oranda büyür, zaten iri başlıklar neredeyse aynı kalır ki pencereler taşmasın.
## En küçük yazı: iPhone yatayda yaklaşık 10,5 nokta
const EN_KUCUK := 0.245

static func boy(px: float) -> int:
	var k := yazi
	px = maxf(px, _tema_u * EN_KUCUK)
	if k <= 1.0 or _tema_u <= 0.0:
		return int(px)
	return int(px * lerpf(k, 1.0, clampf((px / _tema_u - 0.26) / 0.24, 0.0, 1.0)))

static var _baslik_font: FontVariation
static var _govde_font: FontFile
static var _kalin_font: FontFile
static var _tema: Theme
static var _tema_u := 0.0
static var _tema_yazi := 1.0
# Ayarlar.uygula() yazar: bu sınıf tema kaynağıyla birlikte, Ayarlar'dan önce yüklenir.
static var yazi := 1.0
static var palet := 0

# Kutular dokunun yalnız RID'sini kullanır: başvuru burada tutulmazsa doku bellekten atılır ve beyaz çizilir.
static var _ahsap: Texture2D
static var _parsomen: Texture2D
static var _kaynak: Theme

static func ahsap_dokusu() -> Texture2D:
	if _ahsap == null:
		_ahsap = load("res://arayuz/ahsap.png")
	return _ahsap

static func parsomen_dokusu() -> Texture2D:
	if _parsomen == null:
		_parsomen = load("res://arayuz/parsomen.png")
	return _parsomen

static func kaynak() -> Theme:
	if _kaynak == null:
		_kaynak = load(YOL)
	return _kaynak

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

## Panel: ahşap zemin, demir çerçeve, köşebentler. Renk ve biçim temadan gelir.
static func panel(u: float, sus := true, opak := 0.96) -> SusluKutu:
	var k: SusluKutu = kaynak().get_stylebox("panel", "PanelContainer").duplicate()
	k.u = u
	k.sus = sus
	k.zemin.a = opak
	k.set_content_margin_all(u * (0.32 if sus else 0.18))
	return k

static func dugme(u: float, durum: String) -> SusluKutu:
	return _olcekle(kaynak().get_stylebox(durum, "Button"), u / TABAN)

static func _olcekle(kutu: StyleBox, o: float) -> StyleBox:
	var k: StyleBox = kutu.duplicate()
	for y in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		if kutu.get_content_margin(y) > 0.0:
			k.set_content_margin(y, kutu.get_content_margin(y) * o)
	if k is SusluKutu:
		k.u = kutu.u * o
	elif k is StyleBoxFlat:
		for y in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			k.set_border_width(y, maxi(1, roundi(kutu.get_border_width(y) * o)) if kutu.get_border_width(y) > 0 else 0)
		for y in 4:
			k.set_corner_radius(y, roundi(kutu.get_corner_radius(y) * o))
	return k

static func olustur(u: float) -> Theme:
	if _tema != null and is_equal_approx(_tema_u, u) and _tema_yazi == yazi:
		return _tema
	_tema_u = u
	_tema_yazi = yazi
	var a := kaynak()
	var t: Theme = a.duplicate()
	var o := u / TABAN
	govde_fontu()  # yedek yazı tipi bağlansın
	t.default_font_size = boy(a.default_font_size * o)
	for tur in a.get_stylebox_type_list():
		for ad in a.get_stylebox_list(tur):
			t.set_stylebox(ad, tur, _olcekle(a.get_stylebox(ad, tur), o))
	for tur in a.get_font_size_type_list():
		for ad in a.get_font_size_list(tur):
			t.set_font_size(ad, tur, boy(a.get_font_size(ad, tur) * o))
	_tema = t
	return t

## Başlık etiketi (Cinzel, altın)
static func baslik(metin: String, u: float, olcek := 0.5) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_override("font", baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(u * olcek))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if olcek >= 0.45:
		# Büyük pencere başlığı: parşömen şerit üstünde mürekkep
		l.add_theme_stylebox_override("normal", _olcekle(kaynak().get_stylebox("normal", "Parsomen"), u / TABAN))
		l.add_theme_color_override("font_color", MUREKKEP)
		return l
	l.add_theme_color_override("font_color", ALTIN_ACIK)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", int(maxf(1.0, u * 0.03)))
	return l

## Süslü ayraç çizgisi
static func ayrac(u: float) -> Control:
	var c := AyracCizgi.new()
	c.custom_minimum_size = Vector2(u * 2.0, u * 0.22)
	return c
