class_name Ikon
## Simgeler: game-icons.net (CC BY 3.0) çizimleri, renklendirilerek kullanılır.

const RENK := {
	"tahil": Color(0.95, 0.8, 0.35), "tuz": Color(0.95, 0.95, 0.95), "balik": Color(0.6, 0.8, 0.95),
	"peynir": Color(1.0, 0.85, 0.4), "bal": Color(1.0, 0.7, 0.2), "uzum": Color(0.72, 0.5, 0.95),
	"sarap": Color(0.9, 0.3, 0.4), "bira": Color(0.95, 0.75, 0.35), "yun": Color(0.95, 0.92, 0.85),
	"kumas": Color(0.5, 0.72, 0.95), "deri": Color(0.8, 0.55, 0.35), "kurk": Color(0.75, 0.6, 0.45),
	"kereste": Color(0.72, 0.52, 0.32), "comlek": Color(0.88, 0.58, 0.38), "demir": Color(0.72, 0.75, 0.8),
	"alet": Color(0.78, 0.78, 0.82), "silah": Color(0.85, 0.88, 0.95), "zirh": Color(0.8, 0.83, 0.9),
	"baharat": Color(0.98, 0.5, 0.25), "ipek": Color(0.98, 0.62, 0.88),
	"komur": Color(0.55, 0.55, 0.6), "tas": Color(0.78, 0.76, 0.72), "ot": Color(0.5, 0.85, 0.45), "mum": Color(1.0, 0.88, 0.55),
	"kenevir": Color(0.8, 0.74, 0.5), "gumus": Color(0.85, 0.9, 0.97), "yag": Color(0.8, 0.8, 0.3), "boya": Color(0.75, 0.4, 0.85),
	"cam": Color(0.6, 0.92, 0.9), "taki": Color(1.0, 0.72, 0.35),
	"altin": Color(1.0, 0.82, 0.3), "asker": Color(0.88, 0.9, 0.95), "can": Color(0.95, 0.3, 0.3),
	"moral": Color(0.5, 0.75, 1.0), "yiyecek": Color(0.95, 0.65, 0.45), "katir": Color(0.75, 0.6, 0.45),
	"yuk": Color(0.85, 0.72, 0.5), "gun": Color(1.0, 0.9, 0.5), "un": Color(1.0, 0.82, 0.3),
	"atli": Color(0.88, 0.9, 0.95), "kale": Color(0.85, 0.8, 0.7), "mizrak": Color(0.88, 0.9, 0.95), "migfer": Color(0.85, 0.87, 0.92), "taktik": Color(0.85, 0.8, 0.7), "hekim": Color(0.6, 0.95, 0.6), "at": Color(0.8, 0.62, 0.45), "ikiel": Color(0.88, 0.9, 0.95), "kupa": Color(1.0, 0.82, 0.3), "kalkan": Color(0.88, 0.9, 0.95), "kilic": Color(0.88, 0.9, 0.95), "yay": Color(0.88, 0.9, 0.95),
}
static var _onbellek := {}

static func doku(ad: String) -> Texture2D:
	if not _onbellek.has(ad):
		var yol := "res://assets/ikon/%s.svg" % ad
		_onbellek[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return _onbellek[ad]

static func renk(ad: String) -> Color:
	return RENK.get(ad, Color.WHITE)

## Kare bir simge kutusu.
static func kutu(ad: String, boyut: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = doku(ad)
	t.custom_minimum_size = Vector2(boyut, boyut)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = renk(ad)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
