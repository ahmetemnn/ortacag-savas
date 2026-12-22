class_name SusluKutu
extends StyleBox
## Koyu ahşap zeminli, dövme demir ve altın çerçeveli kutu (panel, düğme) ya da parşömen şerit.
## Renkler ve biçim arayuz/ortacag_tema.tres içinden düzenlenir.

const DEMIR := Color(0.2, 0.2, 0.21)
const DEMIR_ISIK := Color(0.44, 0.44, 0.45)

@export var u := 50.0
@export var zemin := Color(0.17, 0.12, 0.08, 0.96)
@export var kenar := Color(0.78, 0.61, 0.32)
@export var sus := true
@export var dugme := false
@export var parsomen := false

func _draw(ci: RID, r: Rect2) -> void:
	if parsomen:
		_serit(ci, r)
		return
	var rs := RenderingServer
	rs.canvas_item_add_rect(ci, r, Color(zemin, zemin.a * 0.9))
	rs.canvas_item_add_texture_rect(ci, r, Tema.ahsap_dokusu().get_rid(), true, Color(zemin.r * 1.75, zemin.g * 1.75, zemin.b * 1.75, zemin.a))
	# Kenarlara doğru koyulaşma (üst ışık, alt gölge)
	var g := minf(r.size.y * 0.5, u * (0.5 if not dugme else 0.35))
	var ust := Color(1, 0.9, 0.7, 0.1 if dugme else 0.04)
	var alt := Color(0, 0, 0, 0.42 if dugme else 0.35)
	_gecis(ci, Rect2(r.position, Vector2(r.size.x, g)), ust, Color(ust, 0))
	_gecis(ci, Rect2(Vector2(r.position.x, r.end.y - g), Vector2(r.size.x, g)), Color(alt, 0), alt)
	var w := maxf(1.0, u * 0.03)
	# Demir çember, üst kenarında ışık, içinde altın çizgi
	var d := w * (2.6 if sus else 1.7)
	_cerceve(ci, r.grow(-d * 0.5), Color(DEMIR, minf(1.0, zemin.a + 0.1)), d)
	rs.canvas_item_add_rect(ci, Rect2(r.position, Vector2(r.size.x, maxf(1.0, w * 0.5))), Color(DEMIR_ISIK, 0.8 * zemin.a))
	_cerceve(ci, r.grow(-d - w * 0.4), kenar, maxf(1.0, w * 0.8))
	if sus:
		var ic := r.grow(-u * 0.13)
		_cerceve(ci, ic, Color(kenar, 0.35), maxf(1.0, w * 0.5))
		# Köşelerde perçinli demir köşebent
		var s := minf(u * 0.42, minf(r.size.x, r.size.y) * 0.25)
		for k in 4:
			var x := 1.0 if k in [0, 3] else -1.0
			var y := 1.0 if k < 2 else -1.0
			var p := Vector2(r.position.x if x > 0 else r.end.x, r.position.y if y > 0 else r.end.y)
			var kb := PackedVector2Array([p, p + Vector2(s * x, 0), p + Vector2(s * 0.72 * x, s * 0.3 * y), p + Vector2(s * 0.3 * x, s * 0.72 * y), p + Vector2(0, s * y)])
			rs.canvas_item_add_polygon(ci, kb, PackedColorArray([DEMIR.lightened(0.06)]))
			kb.append(p)
			rs.canvas_item_add_polyline(ci, kb, PackedColorArray([Color(kenar, 0.75)]), maxf(1.0, w * 0.5))
			var pc := p + Vector2(s * 0.27 * x, s * 0.27 * y)
			rs.canvas_item_add_circle(ci, pc, s * 0.12, kenar.darkened(0.25))
			rs.canvas_item_add_circle(ci, pc - Vector2(s, s) * 0.03, s * 0.06, kenar.lightened(0.35))

## Uçları çatallı parşömen şerit: pencere başlıkları
func _serit(ci: RID, r: Rect2) -> void:
	var rs := RenderingServer
	var c := minf(r.size.y * 0.32, u * 0.3)
	var o := r.get_center().y
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - c, o), r.end, Vector2(r.position.x, r.end.y), Vector2(r.position.x + c, o)])
	var golge := PackedVector2Array()
	var uv := PackedVector2Array()
	for k in p:
		golge.append(k + Vector2(0, u * 0.05))
		uv.append((k - r.position) / maxf(256.0, r.size.x))
	rs.canvas_item_add_polygon(ci, golge, PackedColorArray([Color(0, 0, 0, 0.45)]))
	rs.canvas_item_add_polygon(ci, p, PackedColorArray([zemin]), uv, Tema.parsomen_dokusu().get_rid())
	p.append(p[0])
	rs.canvas_item_add_polyline(ci, p, PackedColorArray([Color(0.32, 0.2, 0.1, 0.9)]), maxf(1.0, u * 0.03))

func _gecis(ci: RID, r: Rect2, a: Color, b: Color) -> void:
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b]))

func _cerceve(ci: RID, r: Rect2, c: Color, w: float) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([c]), w)
