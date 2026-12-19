class_name AyracCizgi
extends Control
## Ortada elmas süslü yatay altın çizgi.

func _draw() -> void:
	var y := size.y * 0.5
	var c := Tema.ALTIN
	var m := size.x * 0.5
	var s := size.y * 0.4
	draw_line(Vector2(0, y), Vector2(m - s * 2.0, y), Color(c, 0.0), 1.0)
	var pts := PackedVector2Array()
	var renk := PackedColorArray()
	for i in 2:
		var x0 := 0.0 if i == 0 else m + s * 1.6
		var x1 := m - s * 1.6 if i == 0 else size.x
		pts = PackedVector2Array([Vector2(x0, y - 1), Vector2(x1, y - 1), Vector2(x1, y + 1), Vector2(x0, y + 1)])
		var a := Color(c, 0.0)
		renk = PackedColorArray([a if i == 0 else c, c if i == 0 else a, c if i == 0 else a, a if i == 0 else c])
		draw_polygon(pts, renk)
	draw_colored_polygon(PackedVector2Array([Vector2(m - s, y), Vector2(m, y - s), Vector2(m + s, y), Vector2(m, y + s)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(m - s * 0.4, y), Vector2(m, y - s * 0.4), Vector2(m + s * 0.4, y), Vector2(m, y + s * 0.4)]), Color(0.25, 0.15, 0.08))
