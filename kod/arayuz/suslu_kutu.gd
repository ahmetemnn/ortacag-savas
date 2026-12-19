class_name SusluKutu
extends StyleBox
## Deri dokulu, altın kenarlı kutu (panel ve düğmeler).

var u := 50.0
var zemin := Color(0.16, 0.12, 0.09, 0.96)
var kenar := Color(0.86, 0.69, 0.38)
var sus := true
var dugme := false

func _draw(ci: RID, r: Rect2) -> void:
	var rs := RenderingServer
	var dk := Tema.deri_dokusu()
	rs.canvas_item_add_rect(ci, r, zemin)
	rs.canvas_item_add_texture_rect(ci, r, dk.get_rid(), true, Color(zemin.r * 1.4, zemin.g * 1.4, zemin.b * 1.4, zemin.a * 0.55))
	# Kenarlara doğru koyulaşma (üst ışık, alt gölge)
	var g := minf(r.size.y * 0.5, u * (0.5 if not dugme else 0.35))
	var ust := Color(1, 0.9, 0.7, 0.07 if dugme else 0.04)
	var alt := Color(0, 0, 0, 0.35 if dugme else 0.3)
	rs.canvas_item_add_polygon(ci, PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.position + Vector2(r.size.x, g), r.position + Vector2(0, g)]),
		PackedColorArray([ust, ust, Color(ust, 0), Color(ust, 0)]))
	var ay := r.position.y + r.size.y
	rs.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(r.position.x, ay - g), Vector2(r.end.x, ay - g), Vector2(r.end.x, ay), Vector2(r.position.x, ay)]),
		PackedColorArray([Color(alt, 0), Color(alt, 0), alt, alt]))
	var w := maxf(1.0, u * 0.03)
	# Dış koyu çizgi + altın çizgi
	_cerceve(ci, r.grow(-w * 0.5), Color(0, 0, 0, 0.8), w)
	_cerceve(ci, r.grow(-w * 1.5), kenar, w)
	if sus:
		var ic := r.grow(-u * 0.11)
		_cerceve(ci, ic, Color(kenar, 0.45), maxf(1.0, w * 0.6))
		# Köşe süsleri: altın kare + çapraz çizgiler
		var s := u * 0.13
		for k in [ic.position, Vector2(ic.end.x, ic.position.y), ic.end, Vector2(ic.position.x, ic.end.y)]:
			var p: Vector2 = k
			rs.canvas_item_add_polygon(ci, PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), PackedColorArray([kenar]))
			rs.canvas_item_add_polygon(ci, PackedVector2Array([p + Vector2(0, -s * 0.45), p + Vector2(s * 0.45, 0), p + Vector2(0, s * 0.45), p + Vector2(-s * 0.45, 0)]), PackedColorArray([Color(0.25, 0.15, 0.08)]))
		# Üst ve alt ortada küçük süs
		for y in [ic.position.y, ic.end.y]:
			var m := Vector2(ic.get_center().x, y)
			rs.canvas_item_add_polygon(ci, PackedVector2Array([m + Vector2(-s * 1.6, 0), m + Vector2(0, -s * 0.55), m + Vector2(s * 1.6, 0), m + Vector2(0, s * 0.55)]), PackedColorArray([kenar]))

func _cerceve(ci: RID, r: Rect2, c: Color, w: float) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([c]), w)
