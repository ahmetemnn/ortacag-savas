class_name TaktikHarita
extends RefCounted
## Canlı savaşın kuzey-yukarı taktik haritası. Bırakılan hedef bir emir,
## hiçbir askerin konumu veya fizik durumu doğrudan değiştirilmez.
const ALAN := Rect2(-42, -39, 84, 78)
## Kampanya kuşatmasında harita iç avluyu da gösterir.
var alan := ALAN if not Dunya.ic_duzen else Rect2(-42, -60, 84, 99)
static var MAVI: Color:
	get: return Tema.harita_rengi(true)
static var KIZIL: Color:
	get: return Tema.harita_rengi(false)
const ALTIN := Color("ffcf76")
var harita := Rect2()
var panel := Rect2()
var u := 1.0
var secim: Birlik
var parmak := -1
var hedef := Vector2.ZERO
var uyari := ""

func boyut(ekran: Vector2) -> void:
	u = maxf(0.01, minf(ekran.x / 130.0, ekran.y / (alan.size.y + 18.0)))
	var sol := ekran * 0.5 - Vector2(61, alan.size.y * 0.5) * u
	harita = Rect2(sol, alan.size * u)
	panel = Rect2(sol + Vector2(87, 0) * u, Vector2(35, 78) * u)

func nokta(p: Vector2) -> Vector2:
	return harita.position + (p - alan.position) * u

func dunya(p: Vector2) -> Vector2:
	return (p - harita.position) / u + alan.position

func dugme(i: int) -> Rect2:
	# Altıncı birlikten sonra düğmeler incelir: hız ve kapat düğmelerine binmesin
	var n := Savas.ornek.muttefik_birlikleri.size() if Savas.ornek != null else 5
	var adim := minf(10.0, 50.0 / maxi(1, n))
	return Rect2(panel.position + Vector2(0, 7 + i * adim) * u, Vector2(35, adim - 1.2) * u)

func yavas_alani() -> Rect2:
	return Rect2(panel.position + Vector2(0, 57) * u, Vector2(35, 9) * u)

func kapat_alani() -> Rect2:
	return Rect2(panel.position + Vector2(0, 68) * u, Vector2(35, 9) * u)

func tasinabilir(s: Savas, b: Birlik) -> bool:
	return is_instance_valid(b) and s.muttefik_birlikleri.has(b) and not b.sur_hatti and b._canli_sayisi() > 0

func isaret(b: Birlik) -> Vector2:
	var p := b.canli_merkez()
	return nokta(Vector2(p.x, p.z))

func bas(s: Savas, i: int, p: Vector2) -> void:
	if parmak != -1 or not p.is_finite():
		return
	uyari = ""
	for j in s.muttefik_birlikleri.size():
		if dugme(j).has_point(p):
			var b := s.muttefik_birlikleri[j]
			secim = b if tasinabilir(s, b) else null
			if secim == null:
				uyari = "Bu birlik yer değiştiremez."
				if Dunya.savunma:
					uyari = "%s yerini bırakmaz." % (str(b.get_meta("ad")) if b.has_meta("ad") else "Surdaki okçular")
			return
	if not harita.has_point(p):
		return
	# İşareti tutarak sürükle; listeden seçilip boş haritaya da dokunulabilir.
	var en := 4.5 * u
	for b in s.muttefik_birlikleri:
		if tasinabilir(s, b):
			var d := isaret(b).distance_to(p)
			if d < en:
				en = d
				secim = b
	if tasinabilir(s, secim):
		parmak = i
		hedef = dunya(p)

func surukle(i: int, p: Vector2) -> void:
	if i == parmak and p.is_finite():
		hedef = dunya(p)

func bitir(s: Savas, i: int, p: Vector2, iptal: bool) -> bool:
	if parmak != i:
		return false
	parmak = -1
	if iptal or not p.is_finite() or not harita.has_point(p) or not tasinabilir(s, secim) or not s.savasiyor():
		return false
	hedef = dunya(p)
	if not hedef_gecerli(secim, hedef):
		uyari = "Açık ve savaş alanı içinde bir mevzi seç."
		return false
	secim.emir_ver(Birlik.Emir.TUT)
	secim.emirli = true
	secim.set_meta("elle", true)
	secim.merkez = Vector3(hedef.x, 0, hedef.y)
	secim.ek_emir = 12
	s.grup_sec(Savas.GRUPLAR.find(secim.tur))
	s._duyur((str(secim.get_meta("ad")) if secim.has_meta("ad") else Birlik.tur_adi(secim.tur)) + " yeni mevziye ilerliyor.", 1.6)
	return true

func hedef_gecerli(b: Birlik, p: Vector2) -> bool:
	if not p.is_finite() or not alan.has_point(p):
		return false
	var yer := Vector3(p.x, 0, p.y)
	if not Dunya.engelden_cik(yer, 1.2 if b.tur == "suvari" else 0.6).is_equal_approx(yer):
		return false
	if Dunya.kusatma != "" and absf(p.y - Dunya.SUR_Z) < 2.5:
		return false
	if Dunya.ic_duzen and (absf(p.y - Dunya.IC_Z) < 1.6 or (absf(p.x) > 5.5 and p.y < -38.5 and p.y > Dunya.IC_Z)):
		return false  # iç sur ve evler
	return true

func _duvar(h: Hud, z: float, bosluk: Array) -> void:
	bosluk.sort_custom(func(a, b): return a[0] < b[0])
	var x := -42.0
	for b in bosluk + [[42.0, 0.0]]:
		if b[0] - b[1] > x:
			h.draw_line(nokta(Vector2(x, z)), nokta(Vector2(b[0] - b[1], z)), Color("b5a898"), u * 2)
		x = b[0] + b[1]

func yaz(h: Hud, metin: String, r: Rect2, renk: Color, olcu := 3.2) -> void:
	h._yazi(metin, Vector2(r.position.x, r.get_center().y + u * olcu * 0.33), maxi(12, roundi(u * olcu)), renk, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func ciz(h: Hud, s: Savas) -> void:
	var ekran := h.get_viewport_rect().size
	boyut(ekran)
	h.draw_rect(Rect2(Vector2.ZERO, ekran), Color("101519f5"))
	yaz(h, "TAKTİK HARİTASI", Rect2(harita.position - Vector2(0, 8) * u, Vector2(84, 7) * u), ALTIN, 4.3)
	h.draw_rect(harita, Color("292f2a"))
	for x in range(-40, 41, 10):
		h.draw_line(nokta(Vector2(x, alan.position.y)), nokta(Vector2(x, 39)), Color("ffffff16"))
	for z in range(-30 if not Dunya.ic_duzen else -50, 31, 10):
		h.draw_line(nokta(Vector2(-42, z)), nokta(Vector2(42, z)), Color("ffffff16"))
	if Dunya.patika_aktif:
		for x in range(-40, 40, 2):
			var z0 := sin(x * 0.085) * 1.5 * smoothstep(8.0, 25.0, 48.0 - absf(x))
			var z1 := sin((x + 2) * 0.085) * 1.5 * smoothstep(8.0, 25.0, 48.0 - absf(x + 2))
			h.draw_line(nokta(Vector2(x, z0)), nokta(Vector2(x + 2, z1)), Color("776148"), u * 2.5)
	if Dunya.akarsu_aktif:
		for z in range(-39, 39, 2):
			h.draw_line(nokta(Vector2(AraziProfili.akarsu_x(Dunya.arazi_tohumu, z), z)), nokta(Vector2(AraziProfili.akarsu_x(Dunya.arazi_tohumu, z + 2), z + 2)), Color("4b8998"), u * 5.0)
		var p := AraziProfili.kopru(Dunya.arazi_tohumu)
		# Harita kenarındaki köprünün dışarı taşan kısmını çizme.
		var a := clampf(p.x - AraziProfili.KOPRU_YARI.x, -42.0, 42.0)
		var b := clampf(p.x + AraziProfili.KOPRU_YARI.x, -42.0, 42.0)
		h.draw_line(nokta(Vector2(a, p.y)), nokta(Vector2(b, p.y)), Color("c2a071"), u * 4.0)
	for t in Dunya.tepeler:
		for i in 3:
			h.draw_circle(nokta(Vector2(t.x, t.y)), t.z * (1.0 - i * 0.28) * u, Color(0.62, 0.56, 0.38, 0.28))
	for e in Dunya.engeller:
		if alan.has_point(e[0]):
			h.draw_circle(nokta(e[0]), e[1] * u, Color("967451"))
	if Dunya.kusatma != "":
		# Açık kapı ve gediklerde çizgi kesilir
		var bosluk: Array = []
		for x in Dunya.gedikler:
			bosluk.append([x, 2.0])
		if Dunya.kapi_kirik:
			bosluk.append([0.0, Dunya.KAPI])
		_duvar(h, Dunya.SUR_Z, bosluk)
		if Dunya.savunma:  # oyuncu güneye bakar: solu haritanın sağında
			yaz(h, "Sağ sur", Rect2(nokta(Vector2(-40, Dunya.SUR_Z + 2.0)), Vector2(20, 5) * u), MAVI, 3.0)
			yaz(h, "Sol sur", Rect2(nokta(Vector2(20, Dunya.SUR_Z + 2.0)), Vector2(20, 5) * u), MAVI, 3.0)
		if Dunya.ic_duzen:
			_duvar(h, Dunya.IC_Z, [[0.0, Dunya.KAPI]] if Dunya.ic_kapi_kirik else [])
			for yan in [-1.0, 1.0]:
				for i in 7 if Dunya.kusatma == "sehir" else 4:
					var ex: float = yan * (8.6 + i * 6.6)
					if absf(ex) < 40.0:
						h.draw_rect(Rect2(nokta(Vector2(ex - 2.5, -43.9)), Vector2(5.0, 4.6) * u), Color("6e5b48"))
	h.draw_rect(harita, ALTIN.darkened(0.45), false, 1.5)
	for b in s.muttefik_birlikleri + s.gorunen_dusman():
		var dost := s.muttefik_birlikleri.has(b)
		var renk := (ALTIN if b == secim else MAVI) if dost else KIZIL
		for a in b.uyeler:
			if not is_instance_valid(a) or not a.savasci.savasiyor():
				continue
			var p: Vector3 = a.global_position
			if alan.has_point(Vector2(p.x, p.z)):
				h.draw_circle(nokta(Vector2(p.x, p.z)), u * 0.7, renk)
		if dost and tasinabilir(s, b):
			var k := isaret(b)
			if harita.has_point(k):
				h.draw_arc(k, u * 2.8, 0, TAU, 28, renk, 2.0, true)
				var merkez := nokta(Vector2(b.merkez.x, b.merkez.z))
				if harita.has_point(merkez) and k.distance_to(merkez) > u * 3:
					h.draw_dashed_line(k, merkez, renk, 1.5, u * 1.8)
	if is_instance_valid(s.oyuncu):
		var p := s.oyuncu.global_position
		if alan.has_point(Vector2(p.x, p.z)):
			h.draw_circle(nokta(Vector2(p.x, p.z)), u * 1.2, Color.WHITE)
	if parmak != -1 and tasinabilir(s, secim) and alan.has_point(hedef):
		var renk := ALTIN if hedef_gecerli(secim, hedef) else KIZIL
		h.draw_line(isaret(secim), nokta(hedef), renk, 2.0)
		h.draw_arc(nokta(hedef), u * 3.0, 0, TAU, 28, renk, 2.0, true)
	yaz(h, "MÜTTEFİKLER", Rect2(panel.position, Vector2(35, 6) * u), ALTIN)
	for i in s.muttefik_birlikleri.size():
		var b := s.muttefik_birlikleri[i]
		var r := dugme(i)
		h._kutu(r, "secili" if b == secim else ("normal" if tasinabilir(s, b) else "soluk"), u * 10)
		yaz(h, "%s · %d" % [b.get_meta("ad") if b.has_meta("ad") else Birlik.tur_adi(b.tur), b._canli_sayisi()], r, Color.WHITE, 3.0)
	h._kutu(yavas_alani(), "secili" if Ayarlar.taktik_yavas else "normal", u * 10)
	yaz(h, "Hız: %s (Y)" % ("Yavaş" if Ayarlar.taktik_yavas else "Normal"), yavas_alani(), Color.WHITE)
	h._kutu(kapat_alani(), "normal", u * 10)
	yaz(h, "Kapat (M)", kapat_alani(), Color.WHITE)
	yaz(h, uyari if uyari else "Listedeki birliğini haritada tut ve sürükle. Beyaz işaret sensin.", Rect2(harita.position + Vector2(0, alan.size.y) * u, Vector2(122, 7) * u), KIZIL if uyari else Color("e0d6bc"), 2.8)
