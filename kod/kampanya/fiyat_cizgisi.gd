class_name FiyatCizgisi
extends Control
## Fiyat geçmişi çizgisi: üç günde bir örnek, olağan fiyat kesik çizgi, bugünkü değer dolu nokta.

var u := 60.0
var degerler := PackedFloat32Array()
var simdi := 0.0
var son_ara := 0  # son örneğin üstünden geçen gün
var taban := 0.0
var renk := Color.WHITE

func _draw() -> void:
	var f := Tema.kalin_font()
	var fs := int(u * 0.24)
	var d := degerler.duplicate()
	if son_ara == 0 and not d.is_empty():
		d[-1] = simdi  # örnek bugün alındı
	else:
		d.append(simdi)
	var toplam := (d.size() - 1) * 3 if son_ara == 0 else (d.size() - 2) * 3 + son_ara
	var en_az := taban
	var en_cok := taban
	for x in d:
		en_az = minf(en_az, x)
		en_cok = maxf(en_cok, x)
	var pay := maxf(1.0, (en_cok - en_az) * 0.15)
	en_az = maxf(0.0, en_az - pay)
	en_cok += pay
	var r := Rect2(u * 1.1, u * 0.3, size.x - u * 2.2, size.y - u * 0.9)
	var yer := func(x: float) -> float: return r.end.y - (x - en_az) / (en_cok - en_az) * r.size.y
	draw_rect(r, Color(0, 0, 0, 0.25))
	for x in [en_az + pay, en_cok - pay]:
		draw_line(Vector2(r.position.x, yer.call(x)), Vector2(r.end.x, yer.call(x)), Color(1, 1, 1, 0.08), 1.0)
		draw_string(f, Vector2(r.position.x - u * 0.95, yer.call(x) + fs * 0.35), str(roundi(x)), HORIZONTAL_ALIGNMENT_RIGHT, u * 0.8, fs, Tema.SOLUK)
	draw_dashed_line(Vector2(r.position.x, yer.call(taban)), Vector2(r.end.x, yer.call(taban)), Color(Tema.ALTIN, 0.7), 2.0, u * 0.15)
	draw_string(f, Vector2(r.end.x + u * 0.08, yer.call(taban) + fs * 0.35), Ceviri.y("olağan"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Tema.ALTIN, 0.9))
	if d.size() < 2:
		draw_string(f, Vector2(r.position.x, r.get_center().y), Ceviri.y("Fiyatlar üç günde bir deftere yazılır, henüz kayıt yok."), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Tema.SOLUK)
		return
	var p := PackedVector2Array()
	for i in d.size():
		p.append(Vector2(r.position.x + r.size.x * (1.0 if i == d.size() - 1 else i * 3.0 / toplam), yer.call(d[i])))
	draw_polyline(p, renk, maxf(2.0, u * 0.05), true)
	draw_circle(p[-1], u * 0.1, renk)
	draw_string(f, Vector2(r.position.x, r.end.y + fs * 1.3), Ceviri.y("%d gün önce" % toplam), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Tema.SOLUK)
	draw_string(f, Vector2(r.position.x, r.end.y + fs * 1.3), Ceviri.y("bugün"), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, fs, Tema.SOLUK)
