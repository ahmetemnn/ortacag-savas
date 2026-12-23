extends RefCounted
## Ekran koordinatları ile savaş alanı arasında tek dönüşüm.
## Plan uygulanana kadar sahnedeki askerlere dokunulmaz.
const ALAN := Rect2(-42, -30, 84, 66)
const BOLGE := Rect2(-39, 5, 78, 29)
const ALTIN := Color("ffcf76")
static var MAVI: Color:
	get: return Tema.harita_rengi(true)
static var KIZIL: Color:
	get: return Tema.harita_rengi(false)
var hedefler: Array[Vector2] = []
var secim := 0
var uyari := ""
var harita := Rect2()
var panel := Rect2()
var u := 1.0

func _init(s: Savas) -> void:
	sifirla(s)

func sifirla(s: Savas) -> void:
	hedefler.clear()
	for b in s.muttefik_birlikleri:
		hedefler.append(Vector2(b.merkez.x, b.merkez.z))
	uyari = ""

func boyut(ekran: Vector2) -> void:
	u = minf(ekran.x / 132.0, ekran.y / 84.0)
	var sol := ekran * 0.5 - Vector2(61, 33) * u
	harita = Rect2(sol, ALAN.size * u)
	panel = Rect2(sol + Vector2(87, 0) * u, Vector2(35, 66) * u)

func dugme(i: int) -> Rect2:
	return Rect2(panel.position + Vector2(0, 6 + i * 10) * u, Vector2(35, 8.8) * u)

func nokta(p: Vector2) -> Vector2:
	return harita.position + (p - ALAN.position) * u

func ad(b: Birlik) -> String:
	if b.tur == "suvari" and b.uyeler[0].tur == Atli.Tur.OKCU:
		return "Atlı okçu"
	return Birlik.tur_adi(b.tur)

func yerler(b: Birlik, hedef: Vector2) -> PackedVector2Array:
	var sonuc := PackedVector2Array()
	for a in b.uyeler:
		var d := b.yuva_konumu(a.yuva) - b.merkez
		sonuc.append(hedef + Vector2(d.x, d.z))
	return sonuc

func yerlestir(s: Savas, hedef: Vector2) -> void:
	var birlik := s.muttefik_birlikleri[secim]
	var aday := yerler(birlik, hedef)
	var atli := birlik.tur == "suvari"
	var engel := PackedVector2Array([Vector2(0, 11.5), Vector2(1.8, 12.2)])
	var pay := PackedFloat32Array([1.8, 2.6])
	for i in hedefler.size():
		if i == secim:
			continue
		var b := s.muttefik_birlikleri[i]
		for p in yerler(b, hedefler[i]):
			engel.append(p)
			pay.append(1.9 if b.tur == "suvari" else 1.1)
	if hedef.is_equal_approx(Vector2(birlik.merkez.x, birlik.merkez.z).round()):  # varsayılan yerine her zaman dönebilir
		hedefler[secim] = Vector2(birlik.merkez.x, birlik.merkez.z)
		uyari = ""
		return
	for p in aday:
		if not BOLGE.has_point(p):
			uyari = "Birliğin tamamı çerçevenin içinde kalmalı."
			return
		var yer := Vector3(p.x, 0, p.y)
		if Dunya.engelden_cik(yer, 1.2 if atli else 0.6) != yer:
			uyari = "Çadırların dışında bir yer seç."
			return
		for j in engel.size():
			if p.distance_to(engel[j]) < (maxf(pay[j], 1.9 if atli else 1.1) if j >= 2 else maxf(pay[j], 2.6 if atli else 1.8)):
				uyari = "Bu konum dolu. Biraz daha uzağa dokun."
				return
	hedefler[secim] = hedef
	uyari = ""

func dokun(s: Savas, p: Vector2) -> void:
	for i in hedefler.size():
		if dugme(i).has_point(p):
			secim = i
			uyari = ""
			return
	if dugme(4).has_point(p):
		sifirla(s)
	elif dugme(5).has_point(p):
		s.mevzi_onayla()
	elif harita.has_point(p):
		yerlestir(s, ((p - harita.position) / u + ALAN.position).round())

func uygula(s: Savas) -> void:
	for i in hedefler.size():
		var b := s.muttefik_birlikleri[i]
		var p := hedefler[i]
		if not Vector2(b.merkez.x, b.merkez.z).is_equal_approx(p):
			b.emirli = true  # oyuncunun seçtiği mevzi bırakılmaz
		b.merkez = Vector3(p.x, 0, p.y)
		for a in b.uyeler:
			a.global_position = Dunya.zemine(b.yuva_konumu(a.yuva) + Vector3.UP * 0.1, 0.2)
			a.reset_physics_interpolation()

func yaz(h: Hud, metin: String, r: Rect2, renk: Color, olcu := 3.3) -> void:
	h._yazi(metin, Vector2(r.position.x, r.get_center().y + u * olcu * 0.34), roundi(u * olcu), renk, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func ciz(h: Hud, s: Savas) -> void:
	var ekran := h.get_viewport_rect().size
	boyut(ekran)
	h.draw_rect(Rect2(Vector2.ZERO, ekran), Color("101519ed"))
	var bas := Rect2(harita.position - Vector2(0, 8) * u, Vector2(84, 7) * u)
	yaz(h, "SAVAŞ DÜZENİ", bas, ALTIN, 4.3)
	h.draw_rect(harita, Color("292f2a"))
	var bolge := Rect2(nokta(BOLGE.position), BOLGE.size * u)
	h.draw_rect(bolge, Color("213e52"))
	for x in range(-40, 41, 5):
		h.draw_line(nokta(Vector2(x, -30)), nokta(Vector2(x, 36)), Color("ffffff14"))
	for z in range(-30, 36, 5):
		h.draw_line(nokta(Vector2(-42, z)), nokta(Vector2(42, z)), Color("ffffff14"))
	h.draw_rect(harita, Color("927950"), false, 1.5)
	h.draw_rect(bolge, MAVI, false, 1.5)
	yaz(h, "DÜŞMAN", Rect2(harita.position, Vector2(84, 6) * u), KIZIL, 2.8)
	for t in Dunya.tepeler:
		for i in 3:
			h.draw_circle(nokta(Vector2(t.x, t.y)), t.z * (1.0 - i * 0.28) * u, Color(0.62, 0.56, 0.38, 0.28))
		yaz(h, "TEPE", Rect2(nokta(Vector2(t.x, t.y)) - Vector2(10, 2) * u, Vector2(20, 4) * u), ALTIN, 2.2)
	for e in Dunya.engeller:
		if ALAN.has_point(e[0]):
			h.draw_circle(nokta(e[0]), e[1] * u, Color("967451"))
	for b in s.gorunen_dusman():
		for a in b.uyeler:
			var p: Vector3 = a.global_position
			var pos := nokta(Vector2(p.x, p.z))
			if harita.has_point(pos):
				h.draw_circle(pos, u * 0.76, KIZIL)
	h.draw_dashed_line(nokta(Vector2(-42, 0)), nokta(Vector2(42, 0)), Color("a68f6b"), 1.5, u)
	for p in [Vector2(0, 11.5), Vector2(1.8, 12.2)]:
		h.draw_circle(nokta(p), u * 0.85, Color.WHITE)
	yaz(h, "BİRLİKLER", Rect2(panel.position, Vector2(35, 5) * u), ALTIN, 3.0)
	for i in hedefler.size():
		var b := s.muttefik_birlikleri[i]
		var renk := ALTIN if i == secim else MAVI
		var r := dugme(i)
		h._kutu(r, "secili" if i == secim else "normal", u * 10)
		yaz(h, "%s  ·  %d" % [ad(b), b.uyeler.size()], r, Color.WHITE if i == secim else renk)
		for p in yerler(b, hedefler[i]):
			if harita.has_point(nokta(p)):
				h.draw_circle(nokta(p), u * (1.05 if b.tur == "suvari" else 0.73), renk)
		if i == secim:
			h.draw_arc(nokta(hedefler[i]), 2.3 * u, 0, TAU, 32, renk, 2.0, true)
	for i in [4, 5]:
		h._kutu(dugme(i), "secili" if i == 5 else "normal", u * 10)
		yaz(h, "Savaşı başlat" if i == 5 else "Sıfırla", dugme(i), Color.WHITE)
	var alt := Rect2(harita.position + Vector2(0, 66) * u, Vector2(122, 7) * u)
	yaz(h, uyari if uyari else "Birlik seç ve çerçevenin içine dokun.  •  Beyaz işaretler sen ve atın.", alt, KIZIL if uyari else Color("e0d6bc"), 3.0)
