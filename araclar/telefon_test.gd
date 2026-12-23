extends Node
## 1.2: haritada çakışmayan etiketler, bölgelere ayrılan ağaçlar, en küçük yazı, sığan alt çubuk, uzak gölge.
const Y := 902212
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _kare(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	K.yuva = Y
	seed(7)
	K.yeni_oyun("lord", 0, false)
	for ekran in [Vector2i(1688, 780), Vector2i(1334, 750), Vector2i(1600, 1200)]:
		get_window().size = ekran
		await _kare()
		var h = load("res://sahneler/harita.tscn").instantiate()
		add_child(h)
		await _kare(4)
		var A = h._arayuz
		var alan := get_viewport().get_visible_rect()
		for b in A._durum_panel.find_children("*", "Button", true, false):
			denetle(alan.grow(1.0).encloses(b.get_global_rect()), "%s: alt çubukta %s ekranda" % [ekran, b.text])
		var en := INF
		for n in A.find_children("*", "Control", true, false):
			if (n is Label or n is Button) and n.is_visible_in_tree() and n.text.strip_edges() != "":
				en = minf(en, n.get_theme_font_size("font_size"))
		denetle(en >= A.u * 0.24 - 1.0, "%s: en küçük yazı %.0f" % [ekran, en])
		var E: HaritaEtiketleri = h.find_children("*", "HaritaEtiketleri", true, false)[0] if not h.find_children("*", "HaritaEtiketleri", true, false).is_empty() else A.find_children("*", "HaritaEtiketleri", true, false)[0]
		E._gorundu.clear()
		var gozcu: Button = A.find_children("*", "Button", true, false).filter(func(b): return b.text == "Gözcü")[0]
		var gr := gozcu.get_global_rect()
		denetle(not E._dolu.any(func(q): return q.has_point(gr.get_center() - Vector2(gr.size.x * 1.2, 0)) and q.size.y > 1.0 and q.intersects(gr)), "%s: düğmelerin yanındaki boşluk kapalı sayılmaz" % ekran)
		E._dolu.assign([Rect2(0, 0, 50, 50)])
		denetle(not E._yazilir("dene", Rect2(10, 10, 80, 20)) and not E._yazilir("dene", Rect2(200, 10, 80, 20)), "%s: gizlenen etiket hemen geri yanıp sönmez" % ekran)
		var ordu := 0
		for i in E._ordu_kap.size():
			for j in i:
				var a := Rect2(E._ordu_kap[i][1], Vector2(E._ordu_kap[i][2], E._ordu_kap[i][3]))
				var b := Rect2(E._ordu_kap[j][1], Vector2(E._ordu_kap[j][2], E._ordu_kap[j][3]))
				ordu += int(a.intersects(b))
		denetle(ordu == 0, "%s: ordu etiketleri üst üste binmez" % ekran)
		var l := get_tree().get_nodes_in_group("harita_agac")
		var n_agac := 0
		for m in l:
			n_agac += m.multimesh.instance_count
			denetle(m.get_aabb().size.x < 70.0, "ağaç bölgesi küçük") if m == l[0] else null
		denetle(l.size() > 20 and n_agac > 900, "ağaçlar bölgelere ayrıldı (%d bölge, %d ağaç)" % [l.size(), n_agac])
		h.free()
	# Uzak askerin gölgesi kapanır, yaklaşınca geri gelir
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var g := AskerGorsel.new()
	add_child(g)
	g.kur("paladin", Color.RED)
	var once := g.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON).size()
	AskerGorsel._kam_var = true
	AskerGorsel._telefon = true
	AskerGorsel._kam_konum = Vector3(0, 0, 30)
	g._golge_ayari()
	denetle(g.find_children("*", "MeshInstance3D", true, false).all(func(m): return m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON), "uzakta gölge yok")
	AskerGorsel._kam_konum = Vector3(0, 0, 5)
	g._golge_ayari()
	denetle(once > 0 and g.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON).size() == once, "yakında gölge döner")
	K.kayit_sil(Y)
	print("TELEFON · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
