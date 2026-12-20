extends Node2D
## Kamera üzerindeki yağış. Dokunma yakalamaz, savaşın rastgelelik akışını etkilemez.
const Hava := preload("res://kod/oyun/hava.gd")
var tur := ""
var adet := 0
var sure := 0.0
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
	tur = hava.tur
	var sinir: int = [32, 64, 96][clampi(Ayarlar.kalite, 0, 2)]
	adet = roundi(sinir * hava.yogunluk * (0.5 if harita else 1.0)) if tur in ["kar", "yagmur"] else 0
	visible = adet > 0
	set_process(visible)
	queue_redraw()

func _process(delta: float) -> void:
	sure += delta
	queue_redraw()

func _draw() -> void:
	var alan := get_viewport_rect().size
	var kar := tur == "kar"
	var olcek := clampf(alan.y / 640.0, 0.7, 2.0)
	for i in adet:
		var hiz := (0.12 if kar else 1.1) * (1.0 + (i % 5) * 0.11)
		var t := sure * hiz
		var x := noktalar[i].x - t * 0.08
		if kar:
			x += 0.015 * sin(sure * 1.6 + i)
		var p := Vector2(fposmod(x, 1.0), fposmod(noktalar[i].y + t, 1.0)) * alan
		if kar:
			draw_circle(p, olcek * (1.1 + (i % 3) * 0.4), Color(0.94, 0.97, 1.0, 0.68))
		else:
			draw_line(p, p + Vector2(-2, 13) * olcek, Color(0.72, 0.84, 1.0, 0.42), olcek)
