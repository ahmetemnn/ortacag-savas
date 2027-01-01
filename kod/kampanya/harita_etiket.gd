class_name HaritaEtiketleri
extends Control
## Haritadaki yerleşim ve ordu etiketleri (2D): krallık renginde kalkan, ad,
## şehir ve kalelerde garnizon ve refah, ordularda asker sayısı.

var u := 60.0
var _kalkanlar := {}
var _dolu: Array[Rect2] = []  # bu karede çizilen levhalar

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	u = GuvenliAlan.arayuz_birimi(get_viewport().get_visible_rect().size)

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
	_dolu.append(r)
	draw_rect(r, Color(0.09, 0.07, 0.05, 0.78))
	draw_rect(r, Color(Tema.ALTIN, 0.9 if vurgu else 0.45), false, maxf(1.0, u * 0.025))

func _draw() -> void:
	_dolu.clear()
	_yer_sayisi = 0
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
	# Panellerin ve düğmelerin altına etiket yazılmaz
	if h._arayuz != null:
		for c in h._arayuz.get_children():
			if not c is Control or not c.is_visible_in_tree():
				continue
			if c is BoxContainer:  # satırın boş yanı değil, içindeki düğmeler kapalı sayılır
				for d in c.get_children():
					if d is Control and d.visible:
						_dolu.append(d.get_global_rect())
			elif c.size.x > 1.0 and c.size.x < ekran.size.x * 0.95 and (c is Rehber or c.mouse_filter != MOUSE_FILTER_IGNORE):
				_dolu.append(c.get_global_rect())
	# Yakınlık ya da süzgeç değişince eski görünürlük unutulur
	var ayar := Vector2(h.mesafe, h.etiket_filtre)
	if ayar != _son_ayar:
		_son_ayar = ayar
		_gorundu.clear()
	# Önce ordular yer tutar, sonra şehir, kale ve köyler; çakışan küçük etiket çizilmez, yaklaşınca görünür
	_ordulari_olc(h, kam, ekran, gf)
	if _sira.size() != K.yerlesimler.size():
		_sira = K.yerlesimler.duplicate()
		var onem := {"sehir": 0, "kale": 1, "koy": 2}
		_sira.sort_custom(func(a, b): return onem[a["tur"]] < onem[b["tur"]])
	for y in _sira:
		if not h.yer_etiketi(y):
			continue
		var koy: bool = y["tur"] == "koy"
		if koy and not yakin and h.etiket_filtre != HaritaSahne.EtiketFiltre.TICARET:
			continue
		var p3: Vector3 = h.yer_v3(y) + Vector3(0, 11.0 if y["tur"] == "sehir" else 8.0, 0)
		if kam.is_position_behind(p3):
			continue
		var m := kam.unproject_position(p3)
		if not alan.has_point(m):
			continue
		var kd: Dictionary = K.kr(y["krallik"])
		var fs := int(u * (0.33 if not koy else 0.26))
		var f: Font = bf if not koy else gf
		var ad: String = y["ad"]
		ad = Ceviri.y(ad)
		var gw := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var kr_ := u * (0.17 if not koy else 0.12)
		var top := gw + kr_ * 2.6 + u * 0.2
		var yuk := u * (0.46 if not koy else 0.38)
		var sol := m - Vector2(top * 0.5, yuk * 0.5)
		var ayrinti: bool = not koy and h.mesafe < 95.0
		var kap := Rect2(sol, Vector2(top, yuk + (u * 0.38 if ayrinti else 0.0)))
		# Gidilen, kuşatılan ve kendi yerinin adı hep yazılır; yeri doluysa ordu levhalarının üstüne kayar
		if y["sahip"] == "Sen" or y["ad"] == h._hedef_yer.get("ad", "") or y.has("abluka"):
			for k in _ordu_kap:
				var q := Rect2(k[1], Vector2(k[2], k[3]))
				if q.intersects(kap):
					sol.y = q.position.y - kap.size.y - u * 0.03
					kap.position = sol
		elif not _yazilir("y" + y["ad"], kap):
			continue
		var dusman: bool = K.oyuncuya_dusman(K.yer_krallik(y))
		_levha(sol, top, yuk, y["sahip"] == "Sen")
		_yer_sayisi += 1
		if y.get("bagimsiz", false):
			_kalkan(sol + Vector2(kr_ + u * 0.08, yuk * 0.42), kr_, Color(0.5, 0.5, 0.52), Color(0.82, 0.82, 0.84))
		else:
			_kalkan(sol + Vector2(kr_ + u * 0.08, yuk * 0.42), kr_, kd["renk"], kd.get("renk2", Tema.ALTIN))
		var yr := Color(1, 0.7, 0.62) if dusman else (Tema.ALTIN_ACIK if not koy else Tema.YAZI)
		if not y.has("kesif_gunu"):
			yr = yr.darkened(0.14)  # henüz girilmemiş yer soluk yazılır
		draw_string_outline(f, sol + Vector2(kr_ * 2.3 + u * 0.12, yuk * 0.72), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 6), Color(0, 0, 0, 0.8))
		draw_string(f, sol + Vector2(kr_ * 2.3 + u * 0.12, yuk * 0.72), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yr)
		if ayrinti:
			# Alt satır: garnizon ve refah
			var gs := int(u * 0.245)
			var alt := sol + Vector2(top * 0.5 - u * 1.1, yuk + u * 0.04)
			_dolu.append(Rect2(alt, Vector2(u * 2.2, u * 0.34)))
			draw_rect(Rect2(alt, Vector2(u * 2.2, u * 0.34)), Color(0.05, 0.04, 0.03, 0.7))
			draw_texture_rect(Ikon.doku("kalkan"), Rect2(alt + Vector2(u * 0.06, u * 0.05), Vector2(u * 0.24, u * 0.24)), false, Ikon.renk("kalkan"))
			draw_string(gf, alt + Vector2(u * 0.34, u * 0.26), str(Kampanya.toplam(K.garnizon(y))), HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Tema.YAZI)
			draw_texture_rect(Ikon.doku("altin"), Rect2(alt + Vector2(u * 0.94, u * 0.05), Vector2(u * 0.24, u * 0.24)), false, Ikon.renk("altin"))
			draw_string(gf, alt + Vector2(u * 1.22, u * 0.26), Ceviri.y(K.refah_adi(y)), HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Tema.YAZI)
		if K.turnuva_var_mi(y):
			draw_texture_rect(Ikon.doku("kupa"), Rect2(sol + Vector2(top + u * 0.04, 0), Vector2(yuk, yuk)), false, Tema.ALTIN_ACIK)
	_kesif_ciz(h, alan, gf)
	for k in _ordu_kap:
		_ordu_ciz(k, gf)

var _yer_sayisi := 0  # bu karede yazılan yerleşim
var _son_ayar := Vector2.ZERO
var _gorundu := {}  # etiket -> son yer kapladığı an (ms); gizliyse eksi

## Titremesin: görünen etiket az çakışmaya katlanır, gizlenen yarım saniye boş kalınca döner
func _yazilir(ad: String, kap: Rect2) -> bool:
	var simdi := Time.get_ticks_msec()
	var once: int = _gorundu.get(ad, 0)
	var olc := kap.grow(-u * 0.05) if once >= 0 else kap.grow(u * 0.05)
	var dolu := false
	for q in _dolu:
		if q.intersects(olc):
			dolu = true
			break
	if dolu:
		_gorundu[ad] = -simdi - 1
		return false
	if once < 0 and simdi + once < 500:
		return false
	_gorundu[ad] = 1
	return true

var _sira: Array = []
var _ordu_kap: Array = []  # [ordu, levha köşesi, genişlik, yükseklik, ad, ad genişliği]

func _ordulari_olc(h: HaritaSahne, kam: Camera3D, ekran: Rect2, gf: Font) -> void:
	var K := Kampanya
	_ordu_kap.clear()
	var sira: Array = K.ordular.duplicate()
	var p: Vector2 = K.oyuncu()["konum"]
	sira.sort_custom(func(a, b): return (a["konum"] as Vector2).distance_squared_to(p) < (b["konum"] as Vector2).distance_squared_to(p))
	for o in sira:
		if not h.ordu_etiketi(o) or o.get("durum", "") == "yenik" or not h._figurler.has(o["id"]):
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
		var fs := int(u * 0.26)
		var ad: String = Ceviri.y("Sen" if oy else String(o["ad"]))
		var gw := gf.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var sw := gf.get_string_size(str(Kampanya.toplam(o["birlik"])), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var top := u * 0.264 + gw + sw + u * 0.3
		var kap := Rect2(m - Vector2(top * 0.5, u * 0.19), Vector2(top, u * 0.38))
		if not oy and not _yazilir("o%d" % o["id"], kap):
			continue
		_dolu.append(kap)
		_ordu_kap.append([o, kap.position, top, u * 0.38, ad, gw])

func _ordu_ciz(k: Array, gf: Font) -> void:
	var K := Kampanya
	var o: Dictionary = k[0]
	var sol: Vector2 = k[1]
	var yuk: float = k[3]
	var oy: bool = o["tur"] == "oyuncu"
	var fs := int(u * 0.26)
	var kr_ := u * 0.11
	_levha(sol, k[2], yuk, oy)
	_kalkan(sol + Vector2(kr_ + u * 0.06, yuk * 0.42), kr_, K.renk(o), Tema.ALTIN if o["tur"] != "haydut" else Color(0.5, 0.5, 0.5))
	var dusman: bool = o["tur"] == "haydut" or (not oy and K.oyuncuya_dusman(o["krallik"]))
	var yr := Tema.ALTIN_ACIK if oy else (Color(1, 0.62, 0.55) if dusman else Tema.YAZI)
	var x := sol.x + kr_ * 2.2 + u * 0.1
	draw_string(gf, Vector2(x, sol.y + yuk * 0.74), k[4], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yr)
	draw_string(gf, Vector2(x + k[5] + u * 0.1, sol.y + yuk * 0.74), str(Kampanya.toplam(o["birlik"])), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.75))


## İzler (ok uçları) ve bilinen kalıntı/kamp adları.
func _kesif_ciz(h: HaritaSahne, alan: Rect2, gf: Font) -> void:
	var K := Kampanya
	var kam := h.kamera
	var p: Vector2 = K.oyuncu()["konum"]
	var gorus := K.Kesif.gorus()
	for i in K.Kesif.izler:
		var q: Vector2 = i[0]
		if q.distance_to(p) > gorus or h._gorunen.has(i[5]):
			continue
		var a3 := h._v3(q) + Vector3(0, 0.4, 0)
		if kam.is_position_behind(a3):
			continue
		var y: Vector2 = i[1]
		var a := kam.unproject_position(a3)
		if not alan.has_point(a):
			continue
		var uc := kam.unproject_position(a3 + Vector3(y.x, 0, y.y) * 1.8)
		var yon := (uc - a).normalized()
		var renk := Color(0.95, 0.82, 0.55, clampf(1.0 - (K.saat - float(i[2])) / K.Kesif.IZ_OMUR, 0.15, 0.9))
		for s in [-1.0, 1.0]:
			draw_line(uc, uc - yon.rotated(0.6 * s) * u * 0.16, renk, maxf(2.0, u * 0.035), true)
	if h.mesafe > 170.0 or h.etiket_filtre in [HaritaSahne.EtiketFiltre.ORDU, HaritaSahne.EtiketFiltre.TICARET]:
		return
	var fs := int(u * 0.245)
	for n in h.bilinen_duraklar:
		_nokta_yaz(h, alan, gf, n.konum, n.ad, fs, Color("ffd58a"))
	for n in K.Kesif.bilinen_noktalar():
		_nokta_yaz(h, alan, gf, n["konum"], n["ad"], fs, Tema.SOLUK if K.Kesif.nokta_secildi(n) else Tema.ALTIN_ACIK)
	for k in K.Kesif.bilinen_kamplar():
		_nokta_yaz(h, alan, gf, k["konum"], "Haydut kampı", fs, Color(1, 0.62, 0.55))

func _nokta_yaz(h: HaritaSahne, alan: Rect2, gf: Font, q: Vector2, ad: String, fs: int, renk: Color) -> void:
	var a3 := h.nokta_v3(q) + Vector3(0, 5.0, 0)
	if h.kamera.is_position_behind(a3):
		return
	var a := h.kamera.unproject_position(a3)
	if not alan.has_point(a):
		return
	ad = Ceviri.y(ad)
	var g := gf.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(a - Vector2(g * 0.5 + u * 0.08, fs), Vector2(g + u * 0.16, fs * 1.4))
	if _dolu.any(func(q: Rect2): return q.intersects(r)):
		return  # yerleşim levhasının üstüne yazma; yaklaşınca görünür
	_dolu.append(r)
	draw_rect(r, Color(0.09, 0.07, 0.05, 0.66))
	draw_string(gf, a - Vector2(g * 0.5, 0), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, renk)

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
		var a3 := h.yer_v3(a) + Vector3(0, 4, 0)
		var b3 := h.yer_v3(b) + Vector3(0, 4, 0)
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
