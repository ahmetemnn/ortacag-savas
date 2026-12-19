class_name Hud
extends Control
## Ekran arayüzü: can, ordu sayıları, gelen saldırı göstergesi, joystick ve düğmeler,
## geri sayım ve savaş sonu ekranı.

var _fps := 60.0
var _yeniden_alani := Rect2()
var _kirmizi := 0.0
var _onceki_can := -1.0

var _kutular := {}
var _kutu_u := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Tema.olustur(get_viewport_rect().size.y / 10.0)

## Deri zeminli, altın kenarlı kutu (düğmeler ve paneller için)
func _kutu(r: Rect2, durum := "normal", u := 60.0) -> void:
	if not is_equal_approx(_kutu_u, u):
		_kutular.clear()
		_kutu_u = u
	if not _kutular.has(durum):
		var k: SusluKutu
		match durum:
			"panel": k = Tema.panel(u * 0.8, true, 0.9)
			"secili":
				k = Tema.dugme(u * 0.8, "pressed")
				k.zemin = Color(0.6, 0.43, 0.18, 0.92)
			"soluk":
				k = Tema.dugme(u * 0.8, "disabled")
				k.zemin = Color(0.1, 0.08, 0.06, 0.55)
			_:
				k = Tema.dugme(u * 0.8, "normal")
				k.zemin = Color(0.2, 0.15, 0.1, 0.82)
		_kutular[durum] = k
	(_kutular[durum] as SusluKutu).draw(get_canvas_item(), r)

## Yuvarlak düğme: koyu zemin, altın halka
func _yuvarlak(m: Vector2, r: float, aktif: bool, aktif_renk: Color) -> void:
	draw_circle(m, r, Color(0.12, 0.09, 0.06, 0.55) if not aktif else Color(aktif_renk, 0.6))
	draw_arc(m, r - 1.5, 0, TAU, 48, Color(0, 0, 0, 0.7), 3.0, true)
	draw_arc(m, r - 3.5, 0, TAU, 48, Color(Tema.ALTIN, 0.85), 2.0, true)
	draw_arc(m, r * 0.86, 0, TAU, 48, Color(Tema.ALTIN, 0.3), 1.0, true)

func _baslik_yazi(metin: String, konum: Vector2, boyut: int, renk: Color, genislik: float) -> void:
	var f := Tema.baslik_fontu()
	draw_string_outline(f, konum, metin, HORIZONTAL_ALIGNMENT_CENTER, genislik, boyut, maxi(3, boyut / 6), Color(0, 0, 0, 0.75))
	draw_string(f, konum, metin, HORIZONTAL_ALIGNMENT_CENTER, genislik, boyut, renk)

func _process(delta: float) -> void:
	if delta > 0.0:
		_fps = lerpf(_fps, 1.0 / delta * Engine.time_scale, 0.05)
	var s := Savas.ornek
	if s != null and s.oyuncu != null and is_instance_valid(s.oyuncu):
		var can := s.oyuncu.savasci.can
		if _onceki_can >= 0.0 and can < _onceki_can:
			_kirmizi = clampf(_kirmizi + (_onceki_can - can) / 40.0, 0.0, 1.0)
		_onceki_can = can
	_kirmizi = maxf(0.0, _kirmizi - delta * 1.6)
	var g := Dokunmatik.ornek
	if g != null and g.ayar_istendi:
		g.ayar_istendi = false
		AyarMenusu.ac(get_parent())
	queue_redraw()

func _input(e: InputEvent) -> void:
	var s := Savas.ornek
	if s == null or not s.bitti():
		return
	var p := Vector2(-1, -1)
	if e is InputEventScreenTouch and e.pressed:
		p = e.position
	elif e is InputEventMouseButton and e.pressed:
		p = e.position
	if _yeniden_alani.has_point(p):
		if s.kurulum.get("turnuva", false):
			Kampanya.savas_kazanimi(s.oyuncu.kazanim)
			var tm: String = Kampanya.turnuva_sonucu(s.kazandi)
			if tm == "":
				Kampanya.bekleyen_savas = {"turnuva": true, "kurulum": Kampanya.turnuva_kurulumu()}
				Kampanya.kaydet()
				get_tree().change_scene_to_file("res://sahneler/ana.tscn")
			else:
				Kampanya.bekleyen_savas = {}
				Kampanya.set_meta("sonuc", tm)
				Kampanya.kaydet()
				get_tree().change_scene_to_file("res://sahneler/harita.tscn")
		elif not s.kurulum.is_empty():
			Kampanya.savas_kazanimi(s.oyuncu.kazanim)
			var o: Array = s.kayip_oranlari()
			var sv: Savasci = s.oyuncu.savasci
			Kampanya.can_yuzde = clampf(sv.can / sv.azami_can * 100.0, 15.0, 100.0) if sv.canli() else 15.0
			Kampanya.savas_sonucu(s.kazandi, o[0], o[1])
			get_tree().change_scene_to_file("res://sahneler/harita.tscn")
		else:
			s.baslat()

## Yuvarlak gösterge: koyu zemin, oranı kadar renkli halka, ortada değer.
func _halka(m: Vector2, r: float, oran: float, renk: Color, deger: String, ad: String, u: float) -> void:
	draw_circle(m, r, Color(0.08, 0.06, 0.04, 0.7))
	draw_arc(m, r, 0, TAU, 48, Color(Tema.ALTIN, 0.9), maxf(2.0, r * 0.06), true)
	var kalinlik := r * 0.24
	draw_arc(m, r - kalinlik * 0.5, 0, TAU, 40, Color(1, 1, 1, 0.12), kalinlik, true)
	if oran > 0.001:
		draw_arc(m, r - kalinlik * 0.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(oran, 0.0, 1.0), 40, renk, kalinlik, true)
	_yazi(deger, m + Vector2(-r, u * 0.07), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
	_yazi(ad, m + Vector2(-r, r + u * 0.17), int(u * 0.15), Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)

func _yazi(metin: String, konum: Vector2, boyut: int, renk := Color.WHITE, hiza := HORIZONTAL_ALIGNMENT_LEFT, genislik := -1.0) -> void:
	var f := get_theme_default_font()
	draw_string_outline(f, konum, metin, hiza, genislik, boyut, maxi(2, boyut / 7), Color(0, 0, 0, 0.6))
	draw_string(f, konum, metin, hiza, genislik, boyut, renk)

static func yon_kaymasi(y: int) -> Vector2:
	match y:
		Savasci.Yon.TEPE: return Vector2(0, -1)
		Savasci.Yon.SOL: return Vector2(-1, 0)
		Savasci.Yon.SAG: return Vector2(1, 0)
	return Vector2(0, 1)

func _draw() -> void:
	var s := Savas.ornek
	var g := Dokunmatik.ornek
	if s == null or g == null or s.oyuncu == null:
		return
	var b := get_viewport_rect().size
	var u := g.birim()
	var o := s.oyuncu.savasci

	_kenar_kizilligi(b, o)

	# Can ve dayanıklılık: sağ altta, saldırı düğmesinin üstünde yuvarlak göstergeler
	var sa := g.saldiri_alani()
	var r := u * 0.36
	var oran := o.can / o.azami_can
	var can_renk := Color("c42a2a").lerp(Color("3fbf4a"), oran)
	_halka(Vector2(sa.get_center().x - u * 0.46, sa.position.y - r - u * 0.22), r, oran, can_renk, "%d" % ceili(o.can * 100.0 / o.azami_can), "Can", u)
	var dor := o.dayaniklilik / Savasci.AZAMI_DAYANIKLILIK
	var dr_renk := Color(0.95, 0.8, 0.3) if not o.yorgun() else Color(1.0, 0.4, 0.2, 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 10.0))
	_halka(Vector2(sa.get_center().x + u * 0.46, sa.position.y - r - u * 0.22), r, dor, dr_renk, "%d" % roundi(dor * 100.0), "Güç", u)

	# Ordu gücü çubuğu (üst orta): mavi müttefik, kırmızı düşman
	if not s.kurulum.get("turnuva", false):
		_emirler(g, u, s)
	var cw := u * 4.6
	var cr := Rect2(b.x * 0.5 - cw * 0.5, u * 0.22, cw, u * 0.5)
	_kutu(cr.grow(u * 0.08), "normal", u)
	var toplam := maxf(1.0, float(s.muttefik_canli + s.dusman_canli))
	var mo := s.muttefik_canli / toplam
	var cic := cr.grow(-u * 0.06)
	draw_rect(Rect2(cic.position, Vector2(cic.size.x * mo, cic.size.y)), Color(0.25, 0.42, 0.78, 0.95))
	draw_rect(Rect2(cic.position + Vector2(cic.size.x * mo, 0), Vector2(cic.size.x * (1.0 - mo), cic.size.y)), Color(0.72, 0.2, 0.16, 0.95))
	draw_line(cic.position + Vector2(cic.size.x * mo, -u * 0.04), cic.position + Vector2(cic.size.x * mo, cic.size.y + u * 0.04), Tema.ALTIN_ACIK, maxf(2.0, u * 0.04))
	_yazi("%d" % s.muttefik_canli, cic.position + Vector2(u * 0.12, cic.size.y * 0.78), int(u * 0.26), Color.WHITE)
	_yazi("%d" % s.dusman_canli, cic.position + Vector2(cic.size.x - u * 1.12, cic.size.y * 0.78), int(u * 0.26), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, u * 1.0)
	_yazi(("Leş %d   %d fps" % [s.oldurulen, roundi(_fps)]) if Ayarlar.fps_goster else ("Leş %d" % s.oldurulen), Vector2(b.x - u * 2.6, u * 0.55), int(u * 0.17))

	# Öldürme listesi (sağ üst, ayarlar düğmesinin solunda): öldüren ⚔ ölen
	var ky := u * 1.2
	var fs := int(u * 0.15)
	var font := ThemeDB.fallback_font
	for k in s.olumler:
		var a := clampf(k[4], 0.0, 1.0)
		var renkler := [Color(0.62, 0.75, 1.0, a), Color(1.0, 0.6, 0.6, a), Color(0.85, 0.85, 0.85, a)]
		var x := g.ayar_alani().position.x - u * 0.2
		var parcalar := [[k[2], renkler[k[3]] if k[3] >= 0 else renkler[2]], [" ⚔ ", Color(1, 1, 1, a)],
			[k[0], renkler[k[1]] if k[1] >= 0 else renkler[2]]]
		for p in parcalar:
			var w := font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			x -= w
			_yazi(p[0], Vector2(x, ky), fs, p[1])
		ky += u * 0.24

	# Kamera düğmesi
	var aa := g.ayar_alani()
	_kutu(aa, "normal", u)
	_disli(aa.get_center(), aa.size.y * 0.32)
	var ka := g.kamera_alani()
	_kutu(ka, "normal", u)
	_yazi("3. şahıs" if not s.oyuncu.ucuncu_sahis else "1. şahıs", ka.position + Vector2(0, ka.size.y * 0.65), int(u * 0.16), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, ka.size.x)

	# Silah düğmesi
	var sl := g.silah_alani()
	_kutu(sl, "secili" if s.oyuncu.yay_elde else "normal", u)
	_yazi("Kılıç" if s.oyuncu.yay_elde else "Yay", sl.position + Vector2(0, sl.size.y * 0.45), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sl.size.x)
	_yazi("ok %d" % s.oyuncu.ok_sayisi, sl.position + Vector2(0, sl.size.y * 0.85), int(u * 0.13), Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, sl.size.x)

	# At düğmesi
	if g.binek_gorunur:
		var bl := g.binek_alani()
		var atta: bool = s.oyuncu.atta
		var hizli: bool = atta and absf(s.oyuncu.at_hiz) >= 2.5
		_kutu(bl, "soluk" if hizli else ("secili" if not atta else "normal"), u)
		_yazi("Attan in" if atta else "Ata bin", bl.position + Vector2(0, bl.size.y * 0.62), int(u * 0.16),
			Color(1, 1, 1, 0.45 if hizli else 1.0), HORIZONTAL_ALIGNMENT_CENTER, bl.size.x)
		if atta:
			_yazi("%d km/sa" % roundi(absf(s.oyuncu.at_hiz) * 3.6), Vector2(u * 0.3, u * 3.2), int(u * 0.18))

	# Nişangâh
	var c := b * 0.5
	if s.oyuncu.yay_elde:
		var gr := s.oyuncu.gerginlik()
		var ac := lerpf(u * 0.35, u * 0.08, gr)
		var renk := Color(1, 1, 1, 0.8) if gr < 0.99 else Color(1, 0.85, 0.3, 0.95)
		for k in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + k * ac, c + k * (ac + u * 0.14), renk, maxf(2.0, u * 0.025))
	draw_circle(c, u * 0.035, Color(1, 1, 1, 0.7))
	# Yayla nişan alınan düşman: etrafında halka
	var oh: Savasci = s.oyuncu.ok_hedefi
	if oh != null and is_instance_valid(oh) and oh.canli() and s.oyuncu.yay_elde:
		var kam2 := get_viewport().get_camera_3d()
		var op := oh.govde.global_position + Vector3.UP * 1.2
		if kam2 != null and not kam2.is_position_behind(op):
			draw_arc(kam2.unproject_position(op), u * 0.22, 0.0, TAU, 24, Color(1, 0.85, 0.3, 0.85), maxf(2.0, u * 0.025))
	# Kilitlenilen hedefin başının üstünde kırmızı işaret
	var hk: Savasci = s.oyuncu.hedef_kilit
	if hk != null and is_instance_valid(hk) and hk.canli() and not s.oyuncu.yay_elde:
		var kam := get_viewport().get_camera_3d()
		var tp := hk.govde.global_position + Vector3.UP * 2.15
		if kam != null and not kam.is_position_behind(tp):
			var ep := kam.unproject_position(tp)
			var yk := u * 0.16
			var menzilde: bool = hk.govde.global_position.distance_to(s.oyuncu.global_position) <= s.oyuncu.savasci.menzil + 0.3
			var hr := Color(1, 0.25, 0.2, 0.95) if menzilde else Color(1, 0.85, 0.3, 0.8)
			draw_colored_polygon(PackedVector2Array([ep + Vector2(-yk, -yk), ep + Vector2(yk, -yk), ep + Vector2(0, 0)]), hr)
	if s.oyuncu.isabet_isareti > 0.0:
		var ia := s.oyuncu.isabet_isareti / 0.3
		var ir := Color(1, 0.3, 0.2, ia) if s.oyuncu.isabet_oldurdu else Color(1, 1, 1, ia)
		var ic := u * (0.12 + 0.06 * (1.0 - ia))
		for k in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + k * ic * 0.45, c + k * ic, ir, maxf(2.0, u * 0.035))

	# Gelen saldırı göstergesi: hangi yöne blok yapılacağını gösterir
	if o.canli() and s.savasiyor() and not s.oyuncu.yay_elde:
		var t := o.tehdit_bul(o.menzil + 1.5)
		if t != null:
			var gereken := Savasci.dogru_blok(t.yon)
			var nabiz := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 18.0)
			var k := yon_kaymasi(gereken) * u * 1.3
			draw_circle(c + k, u * 0.22, Color(1, 0.25, 0.15, nabiz))
			_yazi("BLOK: " + Savasci.yon_adi(gereken), c + k + Vector2(-u, u * 0.5), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)
		if o.durum == Savasci.Durum.KALDIR:
			draw_circle(c + yon_kaymasi(o.yon) * u * 0.8, u * (0.08 + 0.1 * o.kaldirma_orani()), Color(1, 0.9, 0.4, 0.9))
		elif o.durum == Savasci.Durum.BLOK:
			var k2 := yon_kaymasi(o.yon) * u * 0.8
			draw_rect(Rect2(c + k2 - Vector2(u, u) * 0.12, Vector2(u, u) * 0.24), Color(0.5, 0.8, 1.0, 0.85))

	_kontroller(g, u, o)

	var oy := s.oyuncu
	if oy.bildirim_suresi > 0.0:
		var ba := clampf(oy.bildirim_suresi * 2.5, 0.0, 1.0)
		_yazi(oy.bildirim, Vector2(0, b.y * 0.36), int(u * 0.26), Color(oy.bildirim_rengi, ba), HORIZONTAL_ALIGNMENT_CENTER, b.x)
	if o.karsi_firsat > 0.0:
		# Karşı saldırı penceresi: nişangâhın etrafında daralan altın halka
		draw_arc(c, u * (0.2 + 0.25 * o.karsi_firsat), 0.0, TAU, 32, Color(1, 0.85, 0.3, 0.9), maxf(2.0, u * 0.04))

	if s.duyuru_suresi > 0.0 and s.duyuru != "":
		var a := clampf(s.duyuru_suresi * 2.0, 0.0, 1.0)
		_baslik_yazi(s.duyuru, Vector2(0, b.y * 0.27), int(u * 0.3), Color(Tema.ALTIN_ACIK, a), b.x)

	if s.devir_adayi != null and not s.bitti():
		var da := g.devral_alani()
		_yazi("Öldün", Vector2(0, da.position.y - u * 0.5), int(u * 0.4), Color(1, 0.8, 0.75), HORIZONTAL_ALIGNMENT_CENTER, b.x)
		_kutu(da, "secili", u)
		var etiket := "Bir askerinin yerine geç" if g.dokunmatik_mi() else "Bir askerinin yerine geç (Boşluk)"
		_yazi(etiket, da.position + Vector2(0, da.size.y * 0.62), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, da.size.x)

	if s.geri_sayimda():
		var n := ceili(3.0 - s.evre_suresi)
		_baslik_yazi(str(n) if n > 0 else "Savaş!", Vector2(0, b.y * 0.4), int(u * 0.75), Tema.ALTIN_ACIK, b.x)
		_yazi("BLOK'a darbe gelmeden hemen önce bas: kusursuz blok ve güçlü karşı saldırı · Sarı çubuk dayanıklılığın",
			Vector2(0, b.y * 0.4 + u * 0.6), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.x)

	if s.bitti():
		draw_rect(Rect2(Vector2.ZERO, b), Color(0, 0, 0, 0.5))
		_kutu(Rect2(b.x * 0.5 - u * 3.6, b.y * 0.35 - u * 1.25, u * 7.2, u * 3.5 + (b.y * 0.6 - b.y * 0.35)), "panel", u)
		_baslik_yazi("Zafer" if s.kazandi else "Yenilgi", Vector2(0, b.y * 0.35), int(u * 0.75), Tema.ALTIN_ACIK if s.kazandi else Color(0.95, 0.45, 0.38), b.x)
		if s.kazandi and s.dusman_kacan > 0:
			_yazi("Düşman bozguna uğradı · %d asker kaçtı" % s.dusman_kacan, Vector2(0, b.y * 0.35 + u * 1.0), int(u * 0.2), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.x)
		_yazi("Öldürdüğün düşman: %d" % s.oldurulen, Vector2(0, b.y * 0.35 + u * 0.6), int(u * 0.24), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.x)
		_yeniden_alani = Rect2(b.x * 0.5 - u * 1.5, b.y * 0.6, u * 3.0, u * 0.8)
		_kutu(_yeniden_alani, "normal", u)
		var dugme_yazi := "Haritaya dön" if not s.kurulum.is_empty() else "Yeniden Savaş"
		if s.kurulum.get("turnuva", false):
			dugme_yazi = "Sonraki tur" if s.kazandi and s.kurulum.get("tur_adi", "") != "Final" else "Haritaya dön"
		_baslik_yazi(dugme_yazi, _yeniden_alani.position + Vector2(0, _yeniden_alani.size.y * 0.64), int(u * 0.26), Tema.ALTIN_ACIK, _yeniden_alani.size.x)

func _kontroller(g: Dokunmatik, u: float, o: Savasci) -> void:
	if not g.dokunmatik_mi():
		_yazi("WASD yürü · fare bak · sol tık saldırı, sağ tık blok (yön = fare hareketi) · V kamera · Q kılıç/yay · E tekme · F ata bin/in · Esc ayarlar",
			Vector2(u * 0.3, get_viewport_rect().size.y - u * 0.3), int(u * 0.16))
		return
	if g.joy_aktif:
		draw_circle(g.joy_merkez, g.joy_yaricap(), Color(1, 1, 1, 0.13))
		draw_circle(g.joy_topuz, u * 0.36, Color(1, 1, 1, 0.42))
	else:
		draw_circle(Vector2(u * 1.7, get_viewport_rect().size.y - u * 1.7), g.joy_yaricap(), Color(1, 1, 1, 0.07))

	var sa := g.saldiri_alani()
	var aktif := o.durum == Savasci.Durum.KALDIR
	_yuvarlak(sa.get_center(), sa.size.x * 0.5, aktif, Color(1, 0.75, 0.3))
	_yazi("ÇEK / AT" if Savas.ornek.oyuncu.yay_elde else "SALDIR", sa.get_center() + Vector2(-u, u * 0.08), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)
	_isaretler(sa.get_center(), sa.size.x * 0.42, u)

	var ba := g.blok_alani()
	var bl := o.durum == Savasci.Durum.BLOK
	_yuvarlak(ba.get_center(), ba.size.x * 0.5, bl, Color(0.5, 0.8, 1))
	_yazi("BLOK", ba.get_center() + Vector2(-u, u * 0.08), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)
	_isaretler(ba.get_center(), ba.size.x * 0.42, u)

	if not Savas.ornek.oyuncu.atta and not Savas.ornek.oyuncu.yay_elde:
		var te := g.tekme_alani()
		var tk := o.tekmeliyor and o.durum != Savasci.Durum.BOSTA
		_yuvarlak(te.get_center(), te.size.x * 0.5, tk, Color(1, 0.75, 0.3))
		_yazi("TEKME", te.get_center() + Vector2(-u, u * 0.06), int(u * 0.15), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)

func _isaretler(m: Vector2, r: float, u: float) -> void:
	for i in 4:
		draw_circle(m + yon_kaymasi(i) * r, u * 0.045, Color(1, 1, 1, 0.5))

## Hasar alınca ekran kenarları kızarır; can azken hafifçe kırmızı kalır.
func _kenar_kizilligi(b: Vector2, o: Savasci) -> void:
	var dusuk := 0.0
	if o.canli():
		dusuk = clampf(1.0 - o.can / o.azami_can / 0.35, 0.0, 1.0) * (0.25 + 0.1 * sin(Time.get_ticks_msec() / 1000.0 * 4.0))
	var a := maxf(_kirmizi * 0.7, dusuk)
	if a <= 0.01:
		return
	var k := minf(b.x, b.y) * 0.22
	var dis := Color(0.6, 0.0, 0.0, a)
	var ic := Color(0.6, 0.0, 0.0, 0.0)
	var kenarlar := [
		[Vector2(0, 0), Vector2(b.x, 0), Vector2(b.x - k, k), Vector2(k, k)],
		[Vector2(0, b.y), Vector2(b.x, b.y), Vector2(b.x - k, b.y - k), Vector2(k, b.y - k)],
		[Vector2(0, 0), Vector2(0, b.y), Vector2(k, b.y - k), Vector2(k, k)],
		[Vector2(b.x, 0), Vector2(b.x, b.y), Vector2(b.x - k, b.y - k), Vector2(b.x - k, k)],
	]
	for kenar in kenarlar:
		draw_polygon(PackedVector2Array(kenar), PackedColorArray([dis, dis, ic, ic]))

func _emirler(g: Dokunmatik, u: float, s: Savas) -> void:
	var adlar := ["Tut", "İlerle", "Saldır", "Takip"]
	var kisa := ["Tut", "İlerle", "Saldır", "Takip"]
	for i in 4:
		var r := g.grup_alani(i)
		var secili := s.secili_grup == i
		var var_mi := s.grup_emri(i) >= 0
		_kutu(r, "secili" if secili else ("normal" if var_mi else "soluk"), u)
		var etiket: String = Savas.GRUP_ADLARI[i] if g.dokunmatik_mi() else "%d %s" % [i + 5, Savas.GRUP_ADLARI[i]]
		_yazi(etiket, r.position + Vector2(0, r.size.y * 0.45), int(u * 0.16), Color(1, 1, 1, 1.0 if var_mi else 0.4), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		if i > 0 and var_mi:
			_yazi(kisa[s.grup_emri(i)], r.position + Vector2(0, r.size.y * 0.88), int(u * 0.12), Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var dz := g.duzen_alani()
	var gd := s.grup_duzeni(s.secili_grup)
	_kutu(dz, "normal", u)
	_yazi(Birlik.duzen_adi(gd) if gd >= 0 else "Düzen —", dz.position + Vector2(0, dz.size.y * 0.66), int(u * 0.15), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, dz.size.x)
	var nr := g.nara_alani()
	var hazir := s.nara_bekleme <= 0.0
	_kutu(nr, "secili" if hazir else "soluk", u)
	if not hazir:
		draw_rect(Rect2(nr.position, Vector2(nr.size.x * (1.0 - s.nara_bekleme / Savas.NARA_BEKLEME), nr.size.y)), Color(0.8, 0.3, 0.15, 0.25))
	var ne := "Nara!" if g.dokunmatik_mi() else "R Nara!"
	_yazi(ne if hazir else "%d sn" % ceili(s.nara_bekleme), nr.position + Vector2(0, nr.size.y * 0.66), int(u * 0.17), Color(1, 1, 1, 1.0 if hazir else 0.6), HORIZONTAL_ALIGNMENT_CENTER, nr.size.x)
	for i in 4:
		var r := g.emir_alani(i)
		var secili := s.grup_emri(s.secili_grup) == i
		_kutu(r, "secili" if secili else "normal", u)
		var etiket: String = adlar[i] if g.dokunmatik_mi() else "%d %s" % [i + 1, adlar[i]]
		_yazi(etiket, r.position + Vector2(0, r.size.y * 0.66), int(u * 0.19), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

## Ayarlar düğmesindeki dişli simgesi.
func _disli(c: Vector2, r: float) -> void:
	var renk := Color(Tema.ALTIN_ACIK, 0.9)
	for i in 8:
		var a := i * TAU / 8.0
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * r * 0.6, c + d * r * 1.15, renk, r * 0.38)
	draw_circle(c, r * 0.8, renk)
	draw_circle(c, r * 0.35, Color(0.2, 0.2, 0.2, 0.9))
