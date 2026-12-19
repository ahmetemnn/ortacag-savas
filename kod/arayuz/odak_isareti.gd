class_name OdakIsareti
extends Control
## Odak puanlarını gösteren küçük elmaslar (dolu / boş).

var dolu := 0
var toplam := 5

func _draw() -> void:
	var r := size.y * 0.42
	var ara := size.x / float(toplam)
	for i in toplam:
		var m := Vector2(ara * (i + 0.5), size.y * 0.5)
		var p := PackedVector2Array([m + Vector2(0, -r), m + Vector2(r * 0.75, 0), m + Vector2(0, r), m + Vector2(-r * 0.75, 0)])
		if i < dolu:
			draw_colored_polygon(p, Tema.ALTIN_ACIK)
		else:
			draw_colored_polygon(p, Color(0, 0, 0, 0.45))
		var k := p.duplicate()
		k.append(p[0])
		draw_polyline(k, Tema.ALTIN_KOYU, maxf(1.0, r * 0.18))
