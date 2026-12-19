class_name YerlesimResmi
extends Control
## Yerleşim menüsünün solundaki çizim: gün batımı göğü, tepeler ve yerleşimin
## (şehir, kale ya da köy) karanlık silüeti, krallık renginde sancak.

var tur := "sehir"
var renk := Color(0.6, 0.2, 0.2)
var biyom := "ova"
var tohum := 1

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var w := size.x
	var h := size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	# Gök
	var gok_ust := Color(0.16, 0.2, 0.32)
	var gok_alt := Color(0.95, 0.62, 0.32)
	match biyom:
		"col": gok_alt = Color(1.0, 0.72, 0.38)
		"kar": gok_ust = Color(0.25, 0.32, 0.45); gok_alt = Color(0.85, 0.78, 0.75)
		"volkan": gok_ust = Color(0.12, 0.08, 0.1); gok_alt = Color(0.8, 0.3, 0.15)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.75), Vector2(0, h * 0.75)]),
		PackedColorArray([gok_ust, gok_ust, gok_alt, gok_alt]))
	# Güneş
	draw_circle(Vector2(w * 0.72, h * 0.5), h * 0.09, Color(1.0, 0.9, 0.6, 0.9))
	draw_circle(Vector2(w * 0.72, h * 0.5), h * 0.14, Color(1.0, 0.85, 0.5, 0.18))
	# Uzak tepeler (iki kat)
	for kat in 2:
		var taban := h * (0.62 + kat * 0.08)
		var p := PackedVector2Array([Vector2(0, h)])
		var n := 9
		for i in n + 1:
			var x := w * float(i) / n
			p.append(Vector2(x, taban - rng.randf_range(0.0, h * (0.12 - kat * 0.04))))
		p.append(Vector2(w, h))
		var c := gok_ust.lerp(Color(0.1, 0.08, 0.07), 0.45 + kat * 0.3)
		draw_colored_polygon(p, c)
	var zemin := h * 0.8
	var koyu := Color(0.07, 0.05, 0.05)
	draw_rect(Rect2(0, zemin, w, h - zemin), koyu)
	match tur:
		"koy": _koy(w, h, zemin, koyu, rng)
		"kale": _kale(w, h, zemin, koyu)
		_: _sehir(w, h, zemin, koyu, rng)
	# Kenarlara doğru koyulaşma
	var kenar := Color(0, 0, 0, 0.55)
	var s := w * 0.12
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s, 0), Vector2(s, h), Vector2(0, h)]), PackedColorArray([kenar, Color(kenar, 0), Color(kenar, 0), kenar]))
	draw_polygon(PackedVector2Array([Vector2(w - s, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - s, h)]), PackedColorArray([Color(kenar, 0), kenar, kenar, Color(kenar, 0)]))
	draw_rect(r, Color(0, 0, 0, 0.9), false, 2.0)
	draw_rect(r.grow(-3), Tema.ALTIN, false, 2.0)

func _kule(x: float, taban: float, gen: float, boy: float, c: Color, sivri := false) -> void:
	draw_rect(Rect2(x - gen * 0.5, taban - boy, gen, boy), c)
	if sivri:
		draw_colored_polygon(PackedVector2Array([Vector2(x - gen * 0.62, taban - boy), Vector2(x + gen * 0.62, taban - boy), Vector2(x, taban - boy - gen * 1.3)]), c)
	else:
		var m := gen / 5.0
		for i in 3:
			draw_rect(Rect2(x - gen * 0.5 + i * 2 * m, taban - boy - m, m, m), c)

func _sancak(x: float, ust: float, boy: float) -> void:
	draw_line(Vector2(x, ust), Vector2(x, ust + boy), Color(0.07, 0.05, 0.05), maxf(2.0, boy * 0.05))
	var b := boy * 0.42
	draw_colored_polygon(PackedVector2Array([Vector2(x, ust + 2), Vector2(x + b * 1.2, ust + b * 0.15), Vector2(x + b * 0.95, ust + b * 0.5), Vector2(x + b * 1.25, ust + b * 0.85), Vector2(x, ust + b)]), renk)

func _sehir(w: float, h: float, zemin: float, c: Color, rng: RandomNumberGenerator) -> void:
	# Arkadaki evler ve çatılar
	var x := w * 0.05
	while x < w * 0.95:
		var gen := rng.randf_range(w * 0.05, w * 0.09)
		var boy := rng.randf_range(h * 0.07, h * 0.14)
		var taban := zemin - h * 0.06
		draw_rect(Rect2(x, taban - boy, gen, boy), c.lightened(0.04))
		draw_colored_polygon(PackedVector2Array([Vector2(x - gen * 0.1, taban - boy), Vector2(x + gen * 1.1, taban - boy), Vector2(x + gen * 0.5, taban - boy - gen * 0.6)]), c.lightened(0.04))
		x += gen * 0.9
	# Sur ve kuleler
	var sur := zemin - h * 0.13
	draw_rect(Rect2(0, sur, w, zemin - sur), c)
	var m := w * 0.025
	var i := 0.0
	while i < w:
		draw_rect(Rect2(i, sur - m, m, m), c)
		i += m * 2.0
	for k in [0.1, 0.36, 0.64, 0.9]:
		_kule(w * k, zemin, w * 0.08, h * 0.24, c, k == 0.36 or k == 0.64)
	# İç kale (en yüksek)
	_kule(w * 0.5, zemin - h * 0.05, w * 0.1, h * 0.4, c)
	_sancak(w * 0.5, zemin - h * 0.62, h * 0.18)
	# Kapı
	draw_rect(Rect2(w * 0.46, zemin - h * 0.08, w * 0.08, h * 0.08), Color(0.35, 0.2, 0.08, 0.9))

func _kale(w: float, h: float, zemin: float, c: Color) -> void:
	# Tepe
	var tepe := zemin - h * 0.06
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.05, zemin), Vector2(w * 0.3, tepe), Vector2(w * 0.7, tepe), Vector2(w * 0.95, zemin)]), c)
	var sur := tepe - h * 0.16
	draw_rect(Rect2(w * 0.22, sur, w * 0.56, tepe - sur), c)
	var m := w * 0.03
	var i := w * 0.22
	while i < w * 0.78:
		draw_rect(Rect2(i, sur - m, m, m), c)
		i += m * 2.0
	_kule(w * 0.22, tepe, w * 0.1, h * 0.27, c)
	_kule(w * 0.78, tepe, w * 0.1, h * 0.27, c)
	_kule(w * 0.5, tepe, w * 0.16, h * 0.42, c)
	_sancak(w * 0.5, tepe - h * 0.62, h * 0.2)
	_sancak(w * 0.22, tepe - h * 0.4, h * 0.12)
	draw_rect(Rect2(w * 0.475, tepe - h * 0.09, w * 0.05, h * 0.09), Color(0.35, 0.2, 0.08, 0.9))

func _koy(w: float, h: float, zemin: float, c: Color, rng: RandomNumberGenerator) -> void:
	# Tarla çizgileri
	for i in 5:
		var y := zemin + (h - zemin) * (0.15 + i * 0.18)
		draw_line(Vector2(0, y), Vector2(w, y + rng.randf_range(-4, 4)), Color(0.25, 0.2, 0.08, 0.8), 2.0)
	# Evler
	for k in [0.15, 0.32, 0.55, 0.78]:
		var gen := w * rng.randf_range(0.11, 0.15)
		var boy := h * rng.randf_range(0.08, 0.11)
		var x: float = w * k - gen * 0.5
		var taban := zemin + h * rng.randf_range(-0.01, 0.02)
		draw_rect(Rect2(x, taban - boy, gen, boy), c)
		draw_colored_polygon(PackedVector2Array([Vector2(x - gen * 0.12, taban - boy), Vector2(x + gen * 1.12, taban - boy), Vector2(x + gen * 0.5, taban - boy - gen * 0.55)]), c)
		draw_rect(Rect2(x + gen * 0.35, taban - boy * 0.6, gen * 0.18, boy * 0.25), Color(1.0, 0.7, 0.3, 0.85))
	# Değirmen ve ağaç
	var dx := w * 0.92
	draw_colored_polygon(PackedVector2Array([Vector2(dx - w * 0.04, zemin), Vector2(dx - w * 0.025, zemin - h * 0.2), Vector2(dx + w * 0.025, zemin - h * 0.2), Vector2(dx + w * 0.04, zemin)]), c)
	var mrk := Vector2(dx, zemin - h * 0.2)
	for a in 4:
		var yon := Vector2.from_angle(a * PI / 2.0 + 0.4)
		draw_line(mrk, mrk + yon * h * 0.12, c, maxf(2.0, w * 0.012))
	draw_circle(Vector2(w * 0.04, zemin - h * 0.1), h * 0.07, c)
	draw_rect(Rect2(w * 0.035, zemin - h * 0.05, w * 0.012, h * 0.05), c)
	_sancak(w * 0.42, zemin - h * 0.3, h * 0.14)
