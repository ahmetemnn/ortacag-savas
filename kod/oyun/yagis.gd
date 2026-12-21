extends Node2D
## Kamera üzerindeki yağış. Dokunma yakalamaz, savaşın rastgelelik akışını etkilemez.
const Hava := preload("res://kod/oyun/hava.gd")
var tur := ""
var adet := 0
var sure := 0.0
var simsek := 0.0
var ruzgar := 1.0
var noktalar := PackedVector2Array()

func _init() -> void:
	z_index = -1
	set_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1830
	for i in 96:
		noktalar.append(Vector2(rng.randf(), rng.randf()))

func uygula(isik, saat: float, biyom: String, harita := false) -> void:
	var hava := Hava.durum(saat, biyom)
	isik.uygula(saat, hava, Ayarlar.golgeler)
	if tur != hava.tur:
		sure = 0.0
	tur = hava.tur
	simsek = hava.simsek
	ruzgar = hava.ruzgar
	var sinir: int = [32, 64, 96][clampi(Ayarlar.kalite, 0, 2)]
	adet = roundi(sinir * hava.yogunluk * (0.5 if harita else 1.0)) if tur in ["kar", "yagmur", "tipi", "saganak", "toz", "firtina"] else 0
	visible = adet > 0
	set_process(visible)
	queue_redraw()

func _process(delta: float) -> void:
	sure += delta
	queue_redraw()

func _draw() -> void:
	var alan := get_viewport_rect().size
	var kar := tur in ["kar", "tipi"]
	var toz := tur == "toz"
	# Seyrek, düşük yoğunluklu tek parlama (13 saniyede en çok bir kez).
	if simsek > 0.0 and sure > 12.0:
		var faz := fposmod(sure, 13.0)
		if faz < 0.18:
			draw_rect(Rect2(Vector2.ZERO, alan), Color(0.8, 0.87, 1.0, simsek * 0.12 * (1.0 - faz / 0.18)))
	var olcek := clampf(alan.y / 640.0, 0.7, 2.0)
	for i in adet:
		var hiz := (0.12 if kar else (0.08 if toz else 1.1)) * (1.0 + (i % 5) * 0.11)
		var t := sure * hiz
		var x := noktalar[i].x - t * (0.8 if toz else 0.08) * ruzgar
		if kar:
			x += 0.015 * sin(sure * 1.6 + i)
		var p := Vector2(fposmod(x, 1.0), fposmod(noktalar[i].y + t, 1.0)) * alan
		if toz:
			draw_circle(p, olcek * (1.0 + (i % 3)), Color(0.76, 0.58, 0.37, 0.28))
		elif kar:
			draw_circle(p, olcek * (1.1 + (i % 3) * 0.4), Color(0.94, 0.97, 1.0, 0.68))
		else:
			draw_line(p, p + Vector2(-2 * ruzgar, 13) * olcek, Color(0.72, 0.84, 1.0, 0.42), olcek)
