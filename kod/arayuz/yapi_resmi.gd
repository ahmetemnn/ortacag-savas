class_name YapiResmi
extends Control
## 0.62 şehir yapısının üç aşamalı çizimi: 1 ahşap ve sıva, 2 taş, 3 sancaklı ve süslü.
## Seviye 0 boş arsadır; insaat açıksa bir sonraki aşamanın önünde iskele görünür.

var tur := "pazar"
var seviye := 1
var insaat := false
var renk := Color(0.6, 0.2, 0.2)

const AHSAP := Color(0.42, 0.29, 0.17)
const SIVA := Color(0.78, 0.68, 0.5)
const TAS := Color(0.6, 0.58, 0.54)
const KIREMIT := Color(0.56, 0.27, 0.18)
const SAMAN := Color(0.66, 0.52, 0.27)
const KOYU := Color(0.13, 0.09, 0.07)
const YER := 0.84  # zemin çizgisi

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _p(x: float, y: float) -> Vector2:
	return Vector2(size.x * 0.5 + x * size.y, (YER - y) * size.y)

## x ortası, y tabanı (yerden yukarı); hepsi kutu yüksekliğinin oranı
func _k(x: float, y: float, w: float, h: float, c: Color) -> void:
	var a := _p(x - w * 0.5, y + h)
	draw_rect(Rect2(a, Vector2(w, h) * size.y), c)
	draw_rect(Rect2(a + Vector2(w * 0.72, 0) * size.y, Vector2(w * 0.28, h) * size.y), Color(0, 0, 0, 0.16))

func _u(noktalar: Array, c: Color) -> void:
	var v := PackedVector2Array()
	for n in noktalar:
		v.append(_p(n[0], n[1]))
	draw_colored_polygon(v, c)

func _cati(x: float, y: float, w: float, h: float, c: Color) -> void:
	_u([[x - w * 0.56, y], [x + w * 0.56, y], [x + w * 0.34, y + h], [x - w * 0.34, y + h]], c)
	draw_line(_p(x - w * 0.34, y + h), _p(x + w * 0.34, y + h), c.lightened(0.25), 1.5)

func _sivri(x: float, y: float, w: float, h: float, c: Color) -> void:
	_u([[x - w * 0.58, y], [x + w * 0.58, y], [x, y + h]], c)

func _kubbe(x: float, y: float, r: float, c: Color) -> void:
	var v := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		v.append(_p(x + cos(a) * r, y + sin(a) * r))
	draw_colored_polygon(v, c)
	draw_line(_p(x, y + r), _p(x, y + r * 1.3), Tema.ALTIN, 1.5)

func _daire(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(_p(x, y), r * size.y, c)

func _dis(x: float, y: float, w: float, n: int, c: Color) -> void:
	for i in n:
		_k(x - w * 0.5 + (i + 0.5) * w / n, y, w / n * 0.58, 0.045, c)

func _sancak(x: float, y: float, h := 0.2) -> void:
	draw_line(_p(x, y), _p(x, y + h), KOYU, 2.0)
	_u([[x, y + h], [x + 0.13, y + h - 0.045], [x, y + h - 0.09]], renk)

func _pencere(x: float, y: float) -> void:
	_k(x, y, 0.05, 0.075, KOYU)
	draw_rect(Rect2(_p(x - 0.014, y + 0.06), Vector2(0.028, 0.045) * size.y), Color(1.0, 0.76, 0.36, 0.85))

func _kapi(x: float, w := 0.1, h := 0.15) -> void:
	_k(x, 0, w, h, KOYU)
	_daire(x, h, w * 0.5, KOYU)

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * YER), Vector2(0, h * YER)]),
		PackedColorArray([Color(0.2, 0.25, 0.36), Color(0.2, 0.25, 0.36), Color(0.82, 0.62, 0.4), Color(0.82, 0.62, 0.4)]))
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * YER), Vector2(0, h * 0.66), Vector2(w * 0.3, h * 0.6), Vector2(w * 0.65, h * 0.7), Vector2(w, h * 0.62), Vector2(w, h * YER)]), Color(0.32, 0.3, 0.27))
	draw_rect(Rect2(0, h * YER, w, h * (1.0 - YER)), Color(0.27, 0.23, 0.15))
	var s := clampi(maxi(seviye, 1) if not insaat else seviye + 1, 1, 3)
	if seviye <= 0 and not insaat:
		_arsa()
	else:
		_yapi(s)
		if insaat:
			_iskele(s)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.9), false, 2.0)

func _arsa() -> void:
	for x in [-0.32, 0.32]:
		_k(x, 0, 0.025, 0.12, AHSAP)
	draw_line(_p(-0.32, 0.1), _p(0.32, 0.1), SAMAN, 1.5)
	for i in 3:
		_k(-0.1 + i * 0.09, 0, 0.08, 0.05, TAS)
	_k(-0.055, 0.05, 0.08, 0.05, TAS.lightened(0.1))

func _iskele(s: int) -> void:
	var g := 0.3 + s * 0.05
	for x in [-g, 0.0, g]:
		draw_line(_p(x, 0), _p(x, 0.3 + s * 0.09), SAMAN.lightened(0.1), 2.5)
	for i in s + 1:
		draw_line(_p(-g - 0.04, 0.12 + i * 0.12), _p(g + 0.04, 0.12 + i * 0.12), SAMAN, 3.0)
	draw_line(_p(-g, 0), _p(0, 0.24), SAMAN, 1.5)

## Ortak gövde: seviyeyle genişler, yükselir, taşa döner.
func _govde(s: int, en := 1.0) -> Array:
	var w := (0.4 + s * 0.1) * en
	var h := 0.17 + s * 0.07
	var c: Color = [SIVA, SIVA.lerp(TAS, 0.65), TAS.lightened(0.12)][s - 1]
	_k(0, 0, w, h, c)
	if s == 1:
		for x in [-w * 0.5 + 0.012, w * 0.5 - 0.012, w * 0.18]:
			_k(x, 0, 0.022, h, AHSAP)
	else:
		_k(0, 0, w + 0.03, 0.035, TAS.darkened(0.25))
		_k(0, h - 0.025, w + 0.03, 0.03, TAS.lightened(0.2))
	return [w, h, c]

func _sira_pencere(w: float, h: float, s: int) -> void:
	for i in s + 1:
		var x := -w * 0.5 + (i + 0.5) * w / (s + 1)
		if absf(x) > 0.08:
			_pencere(x, h * 0.45)

func _yapi(s: int) -> void:
	var cati: Color = [SAMAN, KIREMIT, KIREMIT.lerp(renk, 0.55)][s - 1]
	match tur:
		"pazar":
			for i in s + 1:
				var x := (i - s * 0.5) * 0.27
				_k(x, 0, 0.2, 0.09, AHSAP)
				for j in [-0.09, 0.09]:
					_k(x + j, 0, 0.016, 0.24, AHSAP.darkened(0.2))
				_u([[x - 0.12, 0.2], [x + 0.12, 0.2], [x + 0.08, 0.3], [x - 0.08, 0.3]], renk if i % 2 == 0 else SIVA)
				for j in 3:
					_daire(x - 0.05 + j * 0.05, 0.105, 0.022, [KIREMIT, SAMAN, Tema.YESIL][j])
			if s == 3:
				_sancak(0, 0.3, 0.22)
			return
		"kuyu":
			for i in s:
				var x := (i - (s - 1) * 0.5) * 0.3
				_k(x, 0, 0.2, 0.11, TAS)
				_k(x, 0.1, 0.23, 0.025, TAS.lightened(0.2))
				for j in [-0.085, 0.085]:
					_k(x + j, 0.12, 0.018, 0.16, AHSAP)
				_sivri(x, 0.27, 0.22, 0.1, cati)
				draw_line(_p(x, 0.27), _p(x, 0.17), SAMAN, 1.5)
			return
		"meydan":
			_k(0, 0, 0.6 + s * 0.12, 0.04, TAS)
			_k(0, 0.04, 0.2, 0.06, TAS.darkened(0.1))
			_k(0, 0.1, 0.07, 0.12 + s * 0.07, TAS.lightened(0.15))
			_daire(0, 0.25 + s * 0.07, 0.04, Tema.ALTIN)
			for i in s + 1:
				var x := (i - s * 0.5) * 0.6 / s
				if absf(x) > 0.05:
					_sancak(x, 0.04, 0.34)
			return
		"degirmen":
			var g := 0.1 + s * 0.025
			_u([[-g * 1.3, 0], [g * 1.3, 0], [g * 0.85, 0.3 + s * 0.05], [-g * 0.85, 0.3 + s * 0.05]], SIVA if s < 2 else TAS)
			_sivri(0, 0.3 + s * 0.05, g * 1.8, 0.12, cati)
			_kapi(0, 0.08, 0.1)
			var o := _p(0, 0.31 + s * 0.05)
			for i in 4:
				var y := Vector2.from_angle(i * PI / 2 + 0.5)
				var uz := (0.22 + s * 0.02) * size.y
				draw_line(o, o + y * uz, AHSAP, 2.5)
				var yan := y.orthogonal() * size.y * 0.05
				draw_colored_polygon(PackedVector2Array([o + y * uz * 0.25, o + y * uz, o + y * uz + yan, o + y * uz * 0.25 + yan]), Color(0.86, 0.8, 0.66))
			for i in s:
				_k(0.27 + i * 0.09, 0, 0.08, 0.08, SAMAN)
			return
		"gozetleme":
			var boy := 0.34 + s * 0.08
			var c: Color = AHSAP if s == 1 else TAS
			_k(0, 0, 0.17, boy, c)
			_k(0, boy, 0.24, 0.08, c.lightened(0.1))
			if s == 1:
				_sivri(0, boy + 0.12, 0.26, 0.1, SAMAN)
			else:
				_dis(0, boy + 0.08, 0.24, 4, c)
			for i in s:
				_pencere(0, 0.14 + i * 0.13)
			if s == 3:
				_k(0.24, 0, 0.3, 0.16, TAS.darkened(0.1))
				_dis(0.24, 0.16, 0.3, 4, TAS.darkened(0.1))
				_sancak(0, boy + 0.1, 0.16)
			return
		"sur":
			var boy := 0.14 + s * 0.07
			_k(0, 0, 1.3, boy, TAS.darkened(0.08))
			_dis(0, boy, 1.3, 11, TAS.darkened(0.08))
			for sira in s + 1:
				for i in 7:
					_k(-0.57 + i * 0.19 + (sira % 2) * 0.08, 0.02 + sira * 0.07, 0.08, 0.03, TAS.darkened(0.22))
			for x in ([0.0] if s == 1 else [-0.38, 0.38]):
				_k(x, 0, 0.2, boy + 0.13, TAS)
				_dis(x, boy + 0.13, 0.22, 3, TAS)
				if s == 3:
					_sancak(x, boy + 0.16, 0.18)
			_kapi(0, 0.13, 0.12)
			return
		"liman":
			draw_rect(Rect2(0, size.y * 0.78, size.x, size.y * 0.22), Color(0.2, 0.34, 0.42))
			_k(-0.25, 0.03, 0.62, 0.035, AHSAP)
			for i in 4:
				_k(-0.5 + i * 0.17, -0.06, 0.025, 0.1, AHSAP.darkened(0.3))
			_k(-0.38, 0.06, 0.2 + s * 0.03, 0.13 + s * 0.03, SIVA if s < 2 else TAS)
			_cati(-0.38, 0.19 + s * 0.03, 0.24 + s * 0.03, 0.09, cati)
			for i in mini(s, 2):
				var x := 0.26 + i * 0.28
				_u([[x - 0.15, 0.09], [x + 0.17, 0.09], [x + 0.1, 0.0], [x - 0.1, 0.0]], AHSAP.lightened(0.05))
				draw_line(_p(x, 0.09), _p(x, 0.42), AHSAP.darkened(0.3), 2.0)
				_u([[x + 0.01, 0.4], [x + 0.13, 0.15], [x + 0.01, 0.13]], renk if i == 1 or s == 3 else SIVA)
			if s == 3:  # yük vinci
				draw_line(_p(-0.12, 0.06), _p(-0.12, 0.36), AHSAP, 3.0)
				draw_line(_p(-0.12, 0.36), _p(0.06, 0.32), AHSAP, 3.0)
				draw_line(_p(0.06, 0.32), _p(0.06, 0.2), SAMAN, 1.0)
				_k(0.06, 0.13, 0.07, 0.07, SAMAN.darkened(0.2))
			return
	var g := _govde(s, {"hara": 1.25, "ambar": 0.9, "firin": 0.75, "gozetleme": 0.6}.get(tur, 1.0))
	var w: float = g[0]
	var h: float = g[1]
	match tur:
		"kisla", "karakol", "hazine":
			_dis(0, h, w, 5 + s, g[2])
			if tur != "hazine":
				_k(-w * 0.5, 0, 0.12, h + 0.1, g[2])
				_dis(-w * 0.5, h + 0.1, 0.14, 3, g[2])
			if tur == "kisla" and s >= 2:
				_k(w * 0.5, 0, 0.12, h + 0.1, g[2])
				_dis(w * 0.5, h + 0.1, 0.14, 3, g[2])
			if tur == "hazine":
				_daire(0, h * 0.72, 0.055, Tema.ALTIN)
				_daire(0, h * 0.72, 0.032, Tema.ALTIN_KOYU)
				for i in s:
					_daire(w * 0.32 + i * 0.05, 0.03, 0.03, Tema.ALTIN)
			else:
				_sancak(-w * 0.5, h + 0.12)
				for i in s:  # mızraklık
					draw_line(_p(w * 0.16 + i * 0.045, 0), _p(w * 0.18 + i * 0.045, 0.2), KOYU, 2.0)
			_kapi(0, 0.12, 0.1)
		"hamam":
			_kubbe(0, h, 0.1 + s * 0.025, TAS.lightened(0.22))
			for i in s - 1:
				_kubbe((i * 2 - 1) * w * 0.34, h, 0.07, TAS.lightened(0.15))
			for i in s:
				_daire(0.06 + i * 0.05, h + 0.24 + i * 0.05, 0.03, Color(1, 1, 1, 0.25))
			_kapi(0)
		"ibadethane":
			_sivri(0, h, w, 0.14 + s * 0.02, cati)
			_k(-w * 0.5, 0, 0.13, h + 0.1 + s * 0.03, g[2])
			_sivri(-w * 0.5, h + 0.1 + s * 0.03, 0.15, 0.13 + s * 0.02, cati)
			_daire(0, h + 0.03, 0.04, Color(0.45, 0.62, 0.8))
			_kapi(0)
			_sira_pencere(w, h, s)
		"medrese", "mahkeme":
			_k(0, h, w + 0.05, 0.035, TAS.lightened(0.15))
			if tur == "medrese":
				_kubbe(0, h + 0.03, 0.08 + s * 0.02, renk.lerp(TAS, 0.3))
			else:
				_sivri(0, h + 0.03, w, 0.13, TAS.lightened(0.08))
			for i in 3 + s:
				_k(-w * 0.45 + i * w * 0.9 / (2 + s), 0, 0.035, h, TAS.lightened(0.3))
			_kapi(0, 0.09, 0.12)
			if tur == "mahkeme":  # terazi
				var o := _p(0, h + 0.1)
				var t := size.y * 0.05
				draw_line(o - Vector2(t, 0), o + Vector2(t, 0), Tema.ALTIN, 2.0)
				for i in [-1.0, 1.0]:
					draw_circle(o + Vector2(t * i, t * 0.6), t * 0.32, Tema.ALTIN)
		"ambar":
			_cati(0, h, w, 0.13, cati)
			_k(0, 0, 0.18, h * 0.8, AHSAP.darkened(0.15))
			draw_line(_p(-0.09, 0), _p(0.09, h * 0.8), AHSAP.lightened(0.2), 2.0)
			for i in s + 1:
				_daire(w * 0.5 + 0.03 + i * 0.07, 0.04, 0.045, SAMAN)
		"hara":
			_cati(0, h * 0.85, w, 0.1, cati)
			for i in s + 1:
				var x := -w * 0.5 + (i + 0.5) * w / (s + 1)
				_k(x, 0, w / (s + 1) * 0.62, h * 0.62, KOYU)
				# At başı
				_u([[x - 0.02, 0.05], [x + 0.03, 0.05], [x + 0.03, 0.13], [x + 0.075, 0.1], [x + 0.08, 0.125], [x + 0.03, 0.185], [x - 0.01, 0.17]], Color(0.5, 0.34, 0.2))
			for j in 2:
				_k(0, 0.03 + j * 0.05, w + 0.2, 0.014, AHSAP.lightened(0.15))
		"firin":
			_cati(0, h, w, 0.1, cati)
			_k(w * 0.28, h + 0.02, 0.07, 0.13 + s * 0.02, TAS.darkened(0.2))
			for i in s:
				_daire(w * 0.3 + i * 0.045, h + 0.22 + i * 0.055, 0.028 + i * 0.008, Color(0.85, 0.85, 0.85, 0.35))
			_daire(-w * 0.16, 0.08, 0.08, KIREMIT.darkened(0.2))
			_daire(-w * 0.16, 0.07, 0.05, Color(1.0, 0.6, 0.2))
			_kapi(w * 0.22, 0.08, 0.11)
		_:  # han, lonca, sifahane: çatılı konak
			_cati(0, h, w, 0.12, cati)
			_kapi(0)
			_sira_pencere(w, h, s)
			match tur:
				"sifahane":
					_k(w * 0.32, 0.06, 0.12, 0.12, Color(0.92, 0.9, 0.84))
					_k(w * 0.32, 0.075, 0.03, 0.09, Color(0.3, 0.52, 0.3))
					_k(w * 0.32, 0.105, 0.09, 0.03, Color(0.3, 0.52, 0.3))
				"han":
					_k(-w * 0.5 - 0.06, h * 0.72, 0.12, 0.015, KOYU)
					_k(-w * 0.5 - 0.08, h * 0.72 - 0.09, 0.09, 0.08, renk)
					_k(w * 0.24, h + 0.05, 0.05, 0.12, TAS.darkened(0.2))
				"lonca":
					_daire(0, h + 0.055, 0.04, Tema.ALTIN)
					for i in [-1.0, 1.0]:
						_u([[i * w * 0.36 - 0.035, h * 0.92], [i * w * 0.36 + 0.035, h * 0.92], [i * w * 0.36 + 0.035, h * 0.4], [i * w * 0.36, h * 0.28], [i * w * 0.36 - 0.035, h * 0.4]], renk)
	if s == 3 and tur in ["han", "sifahane", "medrese", "hara", "ambar", "mahkeme", "hazine"]:
		_sancak(w * 0.42, h + 0.08, 0.18)
