class_name HaritaEtiketleri
extends Control
## Haritadaki yerleşim ve ordu etiketleri (2D): krallık renginde kalkan, ad,
## şehir ve kalelerde garnizon ve refah, ordularda asker sayısı.

var u := 60.0
var _kalkanlar := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	u = get_viewport().get_visible_rect().size.y / 10.0

func _process(_d: float) -> void:
	queue_redraw()

func _kalkan(m: Vector2, r: float, renk: Color, kenar: Color) -> void:
	var p := PackedVector2Array([m + Vector2(-r, -r), m + Vector2(r, -r), m + Vector2(r, r * 0.25),
		m + Vector2(r * 0.55, r * 0.85), m + Vector2(0, r * 1.2), m + Vector2(-r * 0.55, r * 0.85), m + Vector2(-r, r * 0.25)])
	draw_colored_polygon(p, renk)
	var k := p.duplicate()
	k.append(p[0])
	draw_polyline(k, Color(0, 0, 0, 0.8), maxf(2.0, r * 0.22))
	draw_polyline(k, kenar, maxf(1.0, r * 0.11))

func _levha(sol: Vector2, gen: float, yuk: float, vurgu: bool) -> void:
	var r := Rect2(sol, Vector2(gen, yuk))
	draw_rect(r, Color(0.09, 0.07, 0.05, 0.78))
	draw_rect(r, Color(Tema.ALTIN, 0.9 if vurgu else 0.45), false, maxf(1.0, u * 0.025))

func _draw() -> void:
	var h := HaritaSahne.ornek
	var K = Kampanya
	if h == null or h.kamera == null or not K.aktif:
		return
	var kam := h.kamera
	var ekran := get_viewport_rect()
	var alan := ekran.grow(u)
	var bf := Tema.baslik_fontu()
	var gf := Tema.kalin_font()
	var yakin: bool = h.mesafe < 150.0
	if h.etiket_filtre == HaritaSahne.EtiketFiltre.TICARET:
		_ticaret_baglari(h, alan)
	# Yerleşimler
	for y in K.yerlesimler:
		if not h.yer_etiketi(y):
			continue
		var koy: bool = y["tur"] == "koy"
		if koy and not yakin and h.etiket_filtre != HaritaSahne.EtiketFiltre.TICARET:
			continue
		var p3: Vector3 = h._v3(y["konum"]) + Vector3(0, 11.0 if y["tur"] == "sehir" else 8.0, 0)
		if kam.is_position_behind(p3):
			continue
		var m := kam.unproject_position(p3)
		if not alan.has_point(m):
			continue
		var kd: Dictionary = K.kr(y["krallik"])
		var fs := int(u * (0.3 if not koy else 0.22))
		var f: Font = bf if not koy else gf
		var ad: String = y["ad"]
		if not y.has("kesif_gunu"):
			ad = "? " + ad
		var gw := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var kr_ := u * (0.17 if not koy else 0.12)
		var top := gw + kr_ * 2.6 + u * 0.2
		var yuk := u * (0.44 if not koy else 0.34)
		var sol := m - Vector2(top * 0.5, yuk * 0.5)
		var dusman: bool = K.oyuncuya_dusman(K.yer_krallik(y))
		_levha(sol, top, yuk, y["sahip"] == "Sen")
		if y.get("bagimsiz", false):
			_kalkan(sol + Vector2(kr_ + u * 0.08, yuk * 0.42), kr_, Color(0.5, 0.5, 0.52), Color(0.82, 0.82, 0.84))
		else:
			_kalkan(sol + Vector2(kr_ + u * 0.08, yuk * 0.42), kr_, kd["renk"], kd.get("renk2", Tema.ALTIN))
		var yr := Color(1, 0.7, 0.62) if dusman else (Tema.ALTIN_ACIK if not koy else Tema.YAZI)
		draw_string_outline(f, sol + Vector2(kr_ * 2.3 + u * 0.12, yuk * 0.72), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 6), Color(0, 0, 0, 0.8))
		draw_string(f, sol + Vector2(kr_ * 2.3 + u * 0.12, yuk * 0.72), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yr)
		if not koy and yakin:
			# Alt satır: garnizon ve refah
			var gs := int(u * 0.19)
			var alt := sol + Vector2(top * 0.5 - u * 0.95, yuk + u * 0.04)
			draw_rect(Rect2(alt, Vector2(u * 1.9, u * 0.3)), Color(0.05, 0.04, 0.03, 0.7))
			draw_texture_rect(Ikon.doku("kalkan"), Rect2(alt + Vector2(u * 0.06, u * 0.03), Vector2(u * 0.24, u * 0.24)), false, Ikon.renk("kalkan"))
			draw_string(gf, alt + Vector2(u * 0.34, u * 0.23), str(Kampanya.toplam(K.garnizon(y))), HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Tema.YAZI)
			draw_texture_rect(Ikon.doku("altin"), Rect2(alt + Vector2(u * 0.86, u * 0.03), Vector2(u * 0.24, u * 0.24)), false, Ikon.renk("altin"))
			draw_string(gf, alt + Vector2(u * 1.14, u * 0.23), K.refah_adi(y), HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Tema.YAZI)
		if K.turnuva_var_mi(y):
			draw_texture_rect(Ikon.doku("kupa"), Rect2(sol + Vector2(top + u * 0.04, 0), Vector2(yuk, yuk)), false, Tema.ALTIN_ACIK)
	# Ordular
	for o in K.ordular:
		if not h.ordu_etiketi(o):
			continue
		if o.get("durum", "") == "yenik" or not h._figurler.has(o["id"]):
			continue
		var fig: Node3D = h._figurler[o["id"]]
		if not fig.visible:
			continue
		var p3 := fig.global_position + Vector3(0, 6.5, 0)
		if kam.is_position_behind(p3) or kam.global_position.distance_to(p3) > 230.0:
			continue
		var m := kam.unproject_position(p3)
		if not ekran.has_point(m):
			continue
		var oy: bool = o["tur"] == "oyuncu"
		var fs := int(u * 0.23)
		var ad: String = "Sen" if oy else String(o["ad"])
		var sayi := str(Kampanya.toplam(o["birlik"]))
		var gw := gf.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var sw := gf.get_string_size(sayi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var kr_ := u * 0.11
		var top := kr_ * 2.4 + gw + sw + u * 0.3
		var yuk := u * 0.34
		var sol := m - Vector2(top * 0.5, yuk * 0.5)
		_levha(sol, top, yuk, oy)
		var renk: Color = K.renk(o)
		_kalkan(sol + Vector2(kr_ + u * 0.06, yuk * 0.42), kr_, renk, Tema.ALTIN if o["tur"] != "haydut" else Color(0.5, 0.5, 0.5))
		var dusman: bool = o["tur"] == "haydut" or (not oy and K.oyuncuya_dusman(o["krallik"]))
		var yr := Tema.ALTIN_ACIK if oy else (Color(1, 0.62, 0.55) if dusman else Tema.YAZI)
		var x := sol.x + kr_ * 2.2 + u * 0.1
		draw_string(gf, Vector2(x, sol.y + yuk * 0.76), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yr)
		draw_string(gf, Vector2(x + gw + u * 0.1, sol.y + yuk * 0.76), sayi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.75))


## Ekonominin gerçek pazar bağlantıları, fiziksel yol çizgisi değildir.
## Açık ilişki düz turkuaz, savaşla kapalı ilişki kesik kırmızı.
func _ticaret_baglari(h: HaritaSahne, alan: Rect2) -> void:
	var K := Kampanya
	var kam := h.kamera
	var cizilen := 0
	for bag in K.akis_yollari():
		if cizilen >= 200:
			break
		var a: Dictionary = K.yerlesimler[bag[0]]
		var b: Dictionary = K.yerlesimler[bag[1]]
		var a3 := h._v3(a.konum) + Vector3(0, 4, 0)
		var b3 := h._v3(b.konum) + Vector3(0, 4, 0)
		if kam.is_position_behind(a3) or kam.is_position_behind(b3):
			continue
		var ap := kam.unproject_position(a3)
		var bp := kam.unproject_position(b3)
		if not Rect2(ap, bp - ap).abs().grow(3.0).intersects(alan):
			continue
		if K.akis_acik(a, b):
			draw_line(ap, bp, Color(0.25, 0.85, 0.75, 0.8), 2.0, true)
		else:
			draw_dashed_line(ap, bp, Color(0.95, 0.40, 0.28, 0.85), 2.0, 8.0, true)
		cizilen += 1
