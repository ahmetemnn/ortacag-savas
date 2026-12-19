class_name Arma
extends Control
## Krallık arması: krallık renginde kalkan, ikinci renkte krallığa özgü bir desen.

var renk := Color(0.4, 0.4, 0.4)
var renk2 := Color(0.9, 0.85, 0.7)
var desen := 0
## Zemin bölünmesi: 0 düz, 1 dikey yarım, 2 yatay yarım, 3 dörde bölünmüş, 4 çapraz bant
var bolum := 0
var renk3 := Color(0.2, 0.2, 0.2)
## Simgenin boyu (1 = normal) ve dikey kayması (kalkan yarıçapı oranında), çerçeve: 0 altın, 1 gümüş, 2 demir
var olcek := 1.0
var kayma := 0.0
var cerceve := 0

## desen 0-9 çizilen işaretler; 10 ve sonrası bu simgeler (game-icons.net, CC BY 3.0).
const SIMGELER := ["kurt", "kartal", "aslan", "ayi", "geyik", "atkafa", "yaban_domuzu", "ejder", "grifon", "tekboynuz",
	"boga", "tilki", "baykus", "kuzgun", "yilan", "kule", "kale", "tac", "kilic", "balta", "ok", "anahtar",
	"capa", "nal", "gunes", "hilal", "yildiz", "zambak", "gul", "mese", "kafatasi"]
const CERCEVELER := [Color(0.83, 0.68, 0.36), Color(0.78, 0.79, 0.8), Color(0.32, 0.31, 0.3)]
static var _dokular := {}

static func simge_dokusu(i: int) -> Texture2D:
	if not _dokular.has(i):
		_dokular[i] = load("res://assets/ikon/arma/%s.svg" % SIMGELER[i])
	return _dokular[i]

static func yeni(k: int, boyut: float) -> Arma:
	var a := Arma.new()
	var kd: Dictionary = Kampanya.kr(k) if k >= 0 else {"renk": Color(0.35, 0.3, 0.25), "renk2": Color(0.7, 0.6, 0.45)}
	a.renk = kd["renk"]
	a.renk2 = kd["renk2"]
	a.desen = int(kd.get("desen", k if k >= 0 else 9))
	a.bolum = int(kd.get("bolum", 0))
	a.renk3 = kd.get("renk3", a.renk.darkened(0.3))
	a.olcek = float(kd.get("olcek", 1.0))
	a.kayma = float(kd.get("kayma", 0.0))
	a.cerceve = int(kd.get("cerceve", 0))
	a.custom_minimum_size = Vector2(boyut, boyut * 1.15)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a

func _draw() -> void:
	var w := size.x
	var h := size.y
	var r := minf(w * 0.46, h * 0.4)
	var m := Vector2(w * 0.5, h * 0.42)
	var p := PackedVector2Array([m + Vector2(-r, -r), m + Vector2(r, -r), m + Vector2(r, r * 0.25),
		m + Vector2(r * 0.55, r * 0.85), m + Vector2(0, r * 1.2), m + Vector2(-r * 0.55, r * 0.85), m + Vector2(-r, r * 0.25)])
	draw_colored_polygon(p, renk)
	if bolum > 0:
		var kes: Array = []
		var b := r * 1.4
		match bolum:
			1: kes = [PackedVector2Array([m + Vector2(0, -b), m + Vector2(b, -b), m + Vector2(b, b), m + Vector2(0, b)])]
			2: kes = [PackedVector2Array([m + Vector2(-b, -r * 0.2), m + Vector2(b, -r * 0.2), m + Vector2(b, b), m + Vector2(-b, b)])]
			3: kes = [PackedVector2Array([m + Vector2(0, -b), m + Vector2(b, -b), m + Vector2(b, -r * 0.2), m + Vector2(0, -r * 0.2)]),
				PackedVector2Array([m + Vector2(-b, -r * 0.2), m + Vector2(0, -r * 0.2), m + Vector2(0, b), m + Vector2(-b, b)])]
			4: kes = [PackedVector2Array([m + Vector2(-b, -b), m + Vector2(-b + r * 0.6, -b), m + Vector2(b, b - r * 0.6), m + Vector2(b, b)])]
		for k in kes:
			for parca in Geometry2D.intersect_polygons(p, k):
				draw_colored_polygon(parca, renk3)
	var c := renk2
	var t := r * 0.28 * olcek
	if desen >= 10 and desen - 10 < SIMGELER.size():
		var tx := simge_dokusu(desen - 10)
		var en := r * 1.5 * olcek
		var mm := m + Vector2(0, r * (0.05 + kayma))
		draw_texture_rect(tx, Rect2(mm - Vector2(en, en) * 0.5, Vector2(en, en)), false, c)
		desen = -desen  # aşağıdaki çizimleri atla
	m += Vector2(0, r * kayma)
	r *= olcek
	match desen:
		0:  # haç
			draw_rect(Rect2(m.x - t * 0.5, m.y - r, t, r * 2.15), c)
			draw_rect(Rect2(m.x - r, m.y - r * 0.35 - t * 0.5, r * 2.0, t), c)
		1:  # çift balta: çapraz
			draw_line(m + Vector2(-r * 0.8, -r * 0.8), m + Vector2(r * 0.6, r * 0.75), c, t * 0.7)
			draw_line(m + Vector2(r * 0.8, -r * 0.8), m + Vector2(-r * 0.6, r * 0.75), c, t * 0.7)
		2:  # güneş
			draw_circle(m + Vector2(0, -r * 0.05), r * 0.38, c)
			for i in 12:
				var a := TAU * i / 12.0
				draw_line(m + Vector2(0, -r * 0.05) + Vector2(cos(a), sin(a)) * r * 0.45, m + Vector2(0, -r * 0.05) + Vector2(cos(a), sin(a)) * r * 0.68, c, t * 0.25)
		3:  # hilal ve ok
			draw_arc(m, r * 0.5, PI * 0.15, PI * 1.85, 24, c, t * 0.6)
			draw_line(m + Vector2(-r * 0.2, 0), m + Vector2(r * 0.85, 0), c, t * 0.3)
		4:  # ağaç
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r * 0.8), m + Vector2(r * 0.55, r * 0.3), m + Vector2(-r * 0.55, r * 0.3)]), c)
			draw_rect(Rect2(m.x - t * 0.3, m.y + r * 0.3, t * 0.6, r * 0.5), c)
		5:  # dalga bantları
			for i in 3:
				var y := m.y - r * 0.55 + i * r * 0.55
				var pts := PackedVector2Array()
				for j in 9:
					pts.append(Vector2(m.x - r * 0.9 + j * r * 0.225, y + sin(j * 1.6) * r * 0.08))
				draw_polyline(pts, c, t * 0.35)
		6:  # alev
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r * 0.85), m + Vector2(r * 0.25, -r * 0.2), m + Vector2(r * 0.5, -r * 0.45),
				m + Vector2(r * 0.45, r * 0.5), m + Vector2(0, r * 0.85), m + Vector2(-r * 0.45, r * 0.5), m + Vector2(-r * 0.5, -r * 0.45), m + Vector2(-r * 0.25, -r * 0.2)]), c)
		7:  # taç
			draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.6, r * 0.35), m + Vector2(-r * 0.6, -r * 0.4), m + Vector2(-r * 0.3, -r * 0.05),
				m + Vector2(0, -r * 0.55), m + Vector2(r * 0.3, -r * 0.05), m + Vector2(r * 0.6, -r * 0.4), m + Vector2(r * 0.6, r * 0.35)]), c)
		8:  # oyuncu: kılıç
			draw_line(m + Vector2(0, -r * 0.85), m + Vector2(0, r * 0.8), c, t * 0.45)
			draw_line(m + Vector2(-r * 0.4, r * 0.25), m + Vector2(r * 0.4, r * 0.25), c, t * 0.45)
		9:  # yatay bant
			draw_rect(Rect2(m.x - r, m.y - t, r * 2.0, t * 2.0), c)
		_:
			pass
	if desen < 0:
		desen = -desen
	m -= Vector2(0, r / olcek * kayma)
	r /= olcek
	var k := p.duplicate()
	k.append(p[0])
	draw_polyline(k, Color(0, 0, 0, 0.85), maxf(2.0, r * 0.16))
	draw_polyline(k, CERCEVELER[clampi(cerceve, 0, 2)], maxf(1.0, r * 0.08))
