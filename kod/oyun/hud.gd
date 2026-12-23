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
var _skor_acik := false
var _skor_alani := Rect2()
static var MUTTEFIK_RENK: Color:
	get: return Tema.taraf_rengi(true)
static var DUSMAN_RENK: Color:
	get: return Tema.taraf_rengi(false)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_skor_acik = OS.get_cmdline_user_args().has("--skor")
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
				k.zemin = Color(0.5, 0.35, 0.15, 0.94)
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
	draw_arc(m, r - 1.5, 0, TAU, 48, Color(SusluKutu.DEMIR, 0.95), maxf(4.0, r * 0.07), true)
	draw_arc(m, r - 3.5, 0, TAU, 48, Color(Tema.ALTIN, 0.85), 2.0, true)
	draw_arc(m, r * 0.86, 0, TAU, 48, Color(Tema.ALTIN, 0.3), 1.0, true)

func _baslik_yazi(metin: String, konum: Vector2, boyut: int, renk: Color, genislik: float) -> void:
	metin = Ceviri.y(metin)
	var f := Tema.baslik_fontu()
	if Ceviri.ingilizce() and genislik > 0.0:
		var en := f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut).x
		boyut = mini(boyut, maxi(8, int(boyut * genislik / maxf(1.0, en))))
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
	if s == null:
		return
	var p := Vector2(-1, -1)
	if s.mevzi != null or (is_instance_valid(Dokunmatik.ornek) and Dokunmatik.ornek.taktik_harita != null):
		return
	if e is InputEventScreenTouch and e.pressed:
		p = e.position
	elif e is InputEventMouseButton and e.pressed:
		p = e.position
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_TAB:
		_skor_acik = not _skor_acik
		get_viewport().set_input_as_handled()
		return
	if not s.bitti():
		if _skor_alani.has_point(p):
			_skor_acik = not _skor_acik
			get_viewport().set_input_as_handled()
		return
	if _yeniden_alani.has_point(p):
		get_viewport().set_input_as_handled()
		_yeniden_alani = Rect2()
		_skor_acik = false
		if s.kurulum.get("turnuva", false):
			# Sonuç Savas._turnuva_isle içinde işlendi ve kaydedildi.
			get_tree().change_scene_to_file("res://sahneler/%s.tscn" % ("harita" if Kampanya.bekleyen_savas.is_empty() else "ana"))
		elif not s.kurulum.is_empty() and not s.kurulum.get("ozel", false):
			# Sonuç Savas._kampanya_isle içinde işlendi ve kaydedildi.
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

## Birleşik gösterge: dış halka can, ortası güç, içi kalkan/ok (uc_oran < 0 ise yok);
## ortada can, altında küçük güç değeri.
func _cift_halka(m: Vector2, r: float, can_oran: float, can_renk: Color, guc_oran: float, guc_renk: Color,
		uc_oran: float, uc_renk: Color, deger: String, etiket: String, etiket_renk: Color, u: float,
		at_oran := -1.0, at_renk := Color.WHITE) -> void:
	draw_circle(m, r, Color(0.08, 0.06, 0.04, 0.72))
	draw_arc(m, r * 1.035, 0, TAU, 56, Color(SusluKutu.DEMIR, 0.95), r * 0.09, true)
	draw_arc(m, r, 0, TAU, 56, Color(Tema.ALTIN, 0.9), maxf(2.0, r * 0.05), true)
	var halkalar := [[can_oran, can_renk, 0.18], [guc_oran, guc_renk, 0.11]]
	if uc_oran >= 0.0:
		halkalar.append([uc_oran, uc_renk, 0.1 if at_oran >= 0.0 else 0.11])
	if at_oran >= 0.0:
		halkalar.append([at_oran, at_renk, 0.1])
	var ic := r - r * 0.03
	for h in halkalar:
		var k: float = r * float(h[2])
		var ry := ic - k * 0.5
		draw_arc(m, ry, 0, TAU, 48, Color(1, 1, 1, 0.1), k, true)
		if float(h[0]) > 0.001:
			draw_arc(m, ry, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(h[0]), 0.0, 1.0), 48, h[1], k, true)
		ic = ry - k * 0.5 - r * 0.035
	_yazi(deger, m + Vector2(-r, u * 0.04), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
	_yazi("%d" % roundi(guc_oran * 100.0), m + Vector2(-r, u * 0.19), int(u * 0.12), guc_renk, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
	_yazi(etiket, m + Vector2(-r * 1.6, r + u * 0.17), int(u * 0.14), etiket_renk, HORIZONTAL_ALIGNMENT_CENTER, r * 3.2)

func _yazi(metin: String, konum: Vector2, boyut: int, renk := Color.WHITE, hiza := HORIZONTAL_ALIGNMENT_LEFT, genislik := -1.0) -> void:
	metin = Ceviri.y(metin)
	var f := get_theme_default_font()
	if Ceviri.ingilizce() and genislik > 0.0:  # İngilizcesi uzunsa kutusuna sığdır
		var en := f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut).x
		boyut = mini(boyut, maxi(8, int(boyut * genislik / maxf(1.0, en))))
	if Ayarlar.yazi_boyu > 1.0:  # büyük yazı: verilen genişliğe sığdığı kadar büyür
		var buyuk := Tema.boy(boyut)
		if genislik > 0.0:
			var en := f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, buyuk).x
			if en > genislik:
				buyuk = int(buyuk * genislik / en)
		boyut = maxi(boyut, buyuk)
	draw_string_outline(f, konum, metin, hiza, genislik, boyut, maxi(2, boyut / 7), Color(0, 0, 0, 0.6))
	draw_string(f, konum, metin, hiza, genislik, boyut, renk)

static func yon_kaymasi(y: int) -> Vector2:
	match y:
		Savasci.Yon.TEPE: return Vector2(0, -1)
		Savasci.Yon.SOL: return Vector2(-1, 0)
		Savasci.Yon.SAG: return Vector2(1, 0)
	return Vector2(0, 1)

static func darbe_yonu(kaynak: Vector3, bakis: Basis) -> Vector2:
	var sag := Vector2(bakis.x.x, bakis.x.z).normalized()
	var yon := Vector2(kaynak.x, kaynak.z)
	return Vector2(yon.dot(sag), yon.dot(Vector2(-sag.y, sag.x))).normalized()

func _darbe_yayi(oyuncu: Oyuncu, merkez: Vector2, u: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var yon := darbe_yonu(oyuncu.hasar_kaynagi, kam.global_transform.basis)
	if yon.is_zero_approx():
		return
	var oran := oyuncu.hasar_suresi / Oyuncu.HASAR_SURESI
	var aci := yon.angle()
	var r := u * (1.85 + oran * 0.15)
	var renk := Color(1.0, 0.28, 0.12, minf(1.0, oran * 2.0))
	draw_arc(merkez, r, aci - 0.34, aci + 0.34, 18, Color(0.12, 0.03, 0.01, oran), u * 0.13, true)
	draw_arc(merkez, r, aci - 0.32, aci + 0.32, 18, renk, u * 0.07, true)
	var dip := merkez + yon * r
	var yan := yon.orthogonal() * u * 0.13
	draw_colored_polygon(PackedVector2Array([dip - yan, dip + yon * u * 0.19, dip + yan]), renk)

func _draw() -> void:
	var s := Savas.ornek
	var g := Dokunmatik.ornek
	if s == null or g == null or s.oyuncu == null:
		return
	var b := get_viewport_rect().size
	var u := g.birim()
	var o := s.oyuncu.savasci

	if s.mevzi != null:
		s.mevzi.ciz(self, s)
		return
	if g.taktik_harita != null:
		g.taktik_harita.ciz(self, s)
		return
	_kenar_kizilligi(b, o)

	# Can, güç ve kalkan tek yuvarlakta: dış halka can, ortası güç, içi kalkan (yay elde iken ok)
	var r := u * 0.36
	var binik: bool = s.oyuncu.atta and is_instance_valid(s.oyuncu.at)
	var R := u * (0.62 if binik else 0.56)
	var cm := DugmeDuzeni.alan("can", b).get_center()
	var oran := o.can / o.azami_can
	var can_renk := Tema.can_rengi(oran)
	var dor := o.dayaniklilik / Savasci.AZAMI_DAYANIKLILIK
	var dr_renk := Color(0.85, 0.72, 0.38) if not o.yorgun() else Color(1.0, 0.4, 0.2, 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 10.0))
	var uc_oran := -1.0
	var uc_renk := Color.WHITE
	var hl_etiket := "Can · Güç"
	var hl_renk := Color(1, 1, 1, 0.85)
	if s.oyuncu.yay_elde:
		uc_oran = float(s.oyuncu.ok_sayisi) / float(maxi(1, s.oyuncu.ok_azami))
		uc_renk = Color(0.72, 0.56, 0.36) if s.oyuncu.ok_sayisi > 5 else Color(1, 0.45, 0.35)
		hl_etiket = "%s · %d" % [s.oyuncu.menzil_profili.ad, s.oyuncu.ok_sayisi]
	elif o.kalkan_azami > 0.0 and (o.kalkan or o.kalkan_can <= 0.0):
		uc_oran = o.kalkan_can / o.kalkan_azami
		uc_renk = Color(0.58, 0.66, 0.78) if uc_oran > 0.25 else Color(1.0, 0.45, 0.3)
		hl_etiket = "Can · Güç · Kalkan"
		if uc_oran <= 0.0:
			hl_etiket = "Kalkan kırık"
			hl_renk = Color(1.0, 0.5, 0.4)
	# Atta iken en içte at halkası
	var at_oran := -1.0
	var at_renk := Color.WHITE
	if binik:
		var at: AtModeli = s.oyuncu.at
		at_oran = at.can / maxf(1.0, at.azami_can)
		at_renk = Color(0.8, 0.6, 0.34) if at_oran > 0.3 else Color(1.0, 0.4, 0.3)
		hl_etiket += " · At güç %d%%" % roundi(at.dayaniklilik_orani() * 100.0)
		if at_oran <= 0.3:
			hl_renk = Color(1.0, 0.55, 0.4)
	if o.savusturabilir():
		hl_etiket = "Savuştur · " + Savasci.yon_adi(o.yon)
		hl_renk = Color("8fddff")
	elif o.durum == Savasci.Durum.KALDIR and not o.tekmeliyor:
		hl_etiket = "%s · Güç %d" % [Savasci.yon_adi(o.yon), int(o.dayaniklilik)]
	_cift_halka(cm, R, oran, can_renk, dor, dr_renk, uc_oran, uc_renk, "%d" % ceili(o.can * 100.0 / o.azami_can), hl_etiket, hl_renk, u, at_oran, at_renk)

	# Dünyadaki işaretler: birlik sancakları ve yaralı müttefiklerin can çubukları
	if not s.bitti():
		_sancaklar(s, u)
		_can_cubuklari(s, u)
		if Ayarlar.takim_isareti and not s.kurulum.has("t_takimlar"):
			_takim_isaretleri(s, u)
	if not s.kurulum.get("turnuva", false) and not g.komut_acik and Ayarlar.mini_harita > 0:
		_mini_harita(s, u, DugmeDuzeni.alan("mini", b))

	# Ordu gücü çubuğu (üst orta): mavi müttefik, kırmızı düşman
	if not s.kurulum.get("turnuva", false):
		_emirler(g, u, s)
	var cw := u * 4.6
	var cr := Rect2(b.x * 0.5 - cw * 0.5, DugmeDuzeni.ust(b) + u * 0.22, cw, u * 0.5)
	_kutu(cr.grow(u * 0.08), "normal", u)
	if s.kurulum.get("t_cesit", "") == "okculuk":
		_yazi("%d puan  ·  %d ok  ·  %d sn" % [s.ok_puani, s.oyuncu.ok_sayisi, maxi(0, int(Kampanya.Turnuva.OK_SURE - s.evre_suresi)) if not s.geri_sayimda() else int(Kampanya.Turnuva.OK_SURE)], cr.position + Vector2(0, cr.size.y * 0.68), int(u * 0.24), Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	elif not s.kurulum.has("t_takimlar"):
		var toplam := maxf(1.0, float(s.muttefik_canli + s.dusman_canli))
		var mo := s.muttefik_canli / toplam
		var cic := cr.grow(-u * 0.06)
		draw_rect(Rect2(cic.position, Vector2(cic.size.x * mo, cic.size.y)), Color(MUTTEFIK_RENK, 0.95))
		draw_rect(Rect2(cic.position + Vector2(cic.size.x * mo, 0), Vector2(cic.size.x * (1.0 - mo), cic.size.y)), Color(DUSMAN_RENK, 0.95))
		draw_line(cic.position + Vector2(cic.size.x * mo, -u * 0.04), cic.position + Vector2(cic.size.x * mo, cic.size.y + u * 0.04), Tema.ALTIN_ACIK, maxf(2.0, u * 0.04))
		var ym := s.havuz_toplam(0)
		var yd := s.havuz_toplam(1)
		_yazi("%d%s" % [s.muttefik_canli, " +%d" % ym if ym > 0 else ""], cic.position + Vector2(u * 0.12, cic.size.y * 0.78), int(u * 0.26), Color.WHITE)
		_yazi("%d%s" % [s.dusman_canli, " +%d" % yd if yd > 0 else ""], cic.position + Vector2(cic.size.x - u * 1.12, cic.size.y * 0.78), int(u * 0.26), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, u * 1.0)
	else:
		_turnuva_seridi(s, cr, u)
	_skor_alani = cr.grow(u * 0.15)
	if s.kurulum.get("turnuva", false) and not s.bitti():  # seyirci ilgisi
		var si := Rect2(cr.position.x, cr.end.y + u * 0.44, cw, u * 0.26)
		draw_rect(si, Color(0.04, 0.03, 0.02, 0.8))
		draw_rect(Rect2(si.position, Vector2(si.size.x * s.seyirci / 100.0, si.size.y)), Color(Tema.ALTIN, 0.75))
		_yazi("Seyirci %%%d" % int(s.seyirci), si.position + Vector2(0, si.size.y * 0.76), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, si.size.x)
	if not s.bitti() and not KusatmaAraci.hepsi.is_empty():
		_yazi(KusatmaAraci.ozet(), Vector2(0, cr.end.y + u * (0.68 if is_instance_valid(Dunya.koc) or (Dunya.ic_duzen and not Dunya.savunma and s.sur_gecildi_onbellek()) else 0.5)), int(u * 0.15), Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, b.x)
		var ar: KusatmaAraci = s.oyuncu.arac
		if ar != null:
			var gr := Rect2(b.x * 0.5 - u * 1.3, b.y * 0.62, u * 2.6, u * 0.2)
			draw_rect(gr, Color(0.04, 0.03, 0.02, 0.8))
			draw_rect(Rect2(gr.position, Vector2(gr.size.x * ar.guc, gr.size.y)), Color(Tema.ALTIN, 0.85))
			_yazi("%s · %s" % [ar.ad(), "Saldırıyı basılı tut, bırakınca atar" if ar.sayac <= 0.0 else ar.durum()], Vector2(0, gr.end.y + u * 0.26), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.x)
	if not s.bitti() and Dunya.ic_duzen and not Dunya.savunma and s.sur_gecildi_onbellek():
		var ia := Rect2(cr.position.x, cr.end.y + u * 0.1, cw, u * 0.32)
		draw_rect(ia, Color(0.04, 0.03, 0.02, 0.86))
		draw_rect(Rect2(ia.position, Vector2(cw * Dunya.ic_kapi_can / Dunya.IC_KAPI_AZAMI, ia.size.y)), Color(0.56, 0.29, 0.09, 0.75))
		_yazi("İç kapı açık: avluya gir" if Dunya.ic_kapi_kirik else "İç kapı %%%d · yanına gidip kırın" % ceili(100.0 * Dunya.ic_kapi_can / Dunya.IC_KAPI_AZAMI), ia.position + Vector2(0, u * 0.23), int(u * 0.15), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, cw)
	elif not s.bitti() and s.kurulum.get("kusatma", false) and is_instance_valid(Dunya.koc):
		var alan := Rect2(cr.position.x, cr.end.y + u * 0.1, cw, u * 0.32)
		draw_rect(alan, Color(0.04, 0.03, 0.02, 0.86))
		draw_rect(Rect2(alan.position, Vector2(cw * Dunya.kapi_can / Dunya.KAPI_AZAMI, alan.size.y)), Color(0.56, 0.29, 0.09, 0.75))
		var durum := Dunya.koc_durumu()
		if Dunya.araclar.is_empty() and is_instance_valid(Dunya.batarya):
			durum += " · Gedik açık" if Dunya.gedik else " · Sur %d/3" % Dunya.batarya.kalan
		_yazi(durum, alan.position + Vector2(0, u * 0.23), int(u * 0.15), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, cw)
	elif not s.bitti():
		_yazi("Skor için dokun" if g.dokunmatik_mi() else "Skor: Tab", Vector2(cr.position.x, cr.end.y + u * 0.27), int(u * 0.14), Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	var sayac := "" if s.kurulum.get("t_cesit", "") == "okculuk" else ("Eleme %d" if s.kurulum.has("t_takimlar") else "Etkisiz %d") % s.oldurulen
	if Ayarlar.fps_goster:
		sayac += "   %d fps" % roundi(_fps)
	_yazi(sayac, Vector2(b.x - u * 2.3 - DugmeDuzeni.yan(b, 0.3), DugmeDuzeni.ust(b) + u * 0.55), int(u * 0.17))

	# Öldürme listesi (sağ üst, ayarlar düğmesinin solunda): öldüren ⚔ ölen
	var ky := u * (1.65 if s.kurulum.get("turnuva", false) else 1.2)  # turnuvada seyirci çubuğunun altı
	var fs := int(u * 0.15)
	var font := ThemeDB.fallback_font
	var olum_x := b.x - DugmeDuzeni.yan(b, 0.3) - u * 1.75
	if Ayarlar.solak:  # sağda komutlar ve mini harita var: liste onların solunda, üst şeritlerin altında başlar
		ky = u * 1.95
		olum_x = b.x - DugmeDuzeni.yan(b, 0.3) - u * (4.75 if g.komut_acik else (DugmeDuzeni.MINI_BOY[Ayarlar.mini_harita] + 0.2))
	ky += DugmeDuzeni.ust(b)
	for k in s.olumler:
		var a := clampf(k[4], 0.0, 1.0)
		var renkler := [Color(0.66, 0.74, 0.88, a), Color(0.9, 0.62, 0.56, a), Color(0.82, 0.8, 0.76, a)]
		var x := olum_x
		var trk := func(t: int) -> Color:
			if t < 0:
				return renkler[2]
			if s.kurulum.has("t_takimlar") and t < Kampanya.TURNUVA_RENKLERI.size():
				return Color(Kampanya.TURNUVA_RENKLERI[t].lightened(0.4), a)  # turnuvada takım rengi
			return renkler[mini(t, 1)]
		var parcalar := [[k[2], trk.call(k[3])], [" › ", Color(1, 1, 1, a)], [k[0], trk.call(k[1])]]
		for p in parcalar:
			p[0] = Ceviri.y(p[0])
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

	# Silah düğmesi (eğitimde yok: dersler kılıçla)
	if not s.kurulum.get("turnuva", false) and not s.kurulum.get("egitim", false):
		var sl := g.silah_alani()
		_kutu(sl, "secili" if s.oyuncu.yay_elde else "normal", u)
		_yazi("Kılıç" if s.oyuncu.yay_elde else "Menzil", sl.position + Vector2(0, sl.size.y * 0.45), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sl.size.x)
		_yazi("%d/%d" % [s.oyuncu.ok_sayisi, s.oyuncu.ok_azami], sl.position + Vector2(0, sl.size.y * 0.85), int(u * 0.13), Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, sl.size.x)

	# At düğmesi
	if g.binek_gorunur:
		var bl := g.binek_alani()
		var atta: bool = s.oyuncu.atta
		var hizli: bool = atta and absf(s.oyuncu.at_hiz) >= 2.5
		_kutu(bl, "soluk" if hizli else ("secili" if not atta else "normal"), u)
		_yazi("Araçtan ayrıl" if s.oyuncu.arac != null else ("Attan in" if atta else ("Ata bin" if s.oyuncu.ata_yakin() else "Başına geç")), bl.position + Vector2(0, bl.size.y * 0.62), int(u * 0.16),
			Color(1, 1, 1, 0.45 if hizli else 1.0), HORIZONTAL_ALIGNMENT_CENTER, bl.size.x)
		if atta:
			_yazi("%d km/sa" % roundi(absf(s.oyuncu.at_hiz) * 3.6), Vector2(DugmeDuzeni.alan("binek", b).position.x - u, DugmeDuzeni.alan("binek", b).end.y + u * 0.22), int(u * 0.18), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, bl.size.x + u * 2.0)

	# Nişangâh
	var c := b * 0.5
	if Ayarlar.hasar_yonu and o.canli() and s.oyuncu.hasar_suresi > 0.0:
		_darbe_yayi(s.oyuncu, c, u)
	if s.oyuncu.yay_elde:
		var gr := s.oyuncu.gerginlik()
		if not s.ok_ruzgari.is_zero_approx():
			var yan_itki := float(s.oyuncu.menzil_profili.ruzgar) * s.ok_ruzgari.dot(s.oyuncu.kamera.global_transform.basis.x)
			var isaret := "←" if yan_itki < -0.05 else ("→" if yan_itki > 0.05 else "·")
			_yazi("Yan rüzgâr %s %.1f m/sn²" % [isaret, absf(yan_itki)], c + Vector2(-u * 1.7, u * 0.84), int(u * 0.2), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 3.4)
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
			draw_rect(Rect2(c + k2 - Vector2(u, u) * 0.12, Vector2(u, u) * 0.24), Color(0.6, 0.72, 0.85, 0.85))

	_kontroller(g, u, o)

	var oy := s.oyuncu
	if oy.bildirim_suresi > 0.0:
		var ba := clampf(oy.bildirim_suresi * 2.5, 0.0, 1.0)
		_yazi(oy.bildirim, Vector2(0, b.y * 0.36), int(u * 0.26), Color(oy.bildirim_rengi, ba), HORIZONTAL_ALIGNMENT_CENTER, b.x)
	if o.karsi_firsat > 0.0:
		# Karşı saldırı penceresi: nişangâhın etrafında daralan altın halka
		draw_arc(c, u * (0.2 + 0.25 * o.karsi_firsat), 0.0, TAU, 32, Color(1, 0.85, 0.3, 0.9), maxf(2.0, u * 0.04))

	if s.savasiyor() and s.kurulum.get("egitim", false):
		var bolge := Rect2(b.x * 0.18, b.y * 0.21, b.x * 0.64, u * 0.56)
		_talim_isareti(g, u, Talim.dugme(s.ders))
		draw_rect(bolge, Color(0.05, 0.04, 0.03, 0.85))
		_yazi(s.ders_metni(), bolge.position + Vector2(0, u * 0.38), int(u * 0.26), Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, bolge.size.x)
	elif s.duyuru_suresi > 0.0 and not (Dokunmatik.ornek.kisayol_acik and not Dokunmatik.ornek.dokunmatik_mi()) and s.duyuru != "":
		var a := clampf(s.duyuru_suresi * 2.0, 0.0, 1.0)
		_baslik_yazi(s.duyuru, Vector2(0, b.y * 0.27), int(u * 0.3), Color(Tema.ALTIN_ACIK, a), b.x)

	if s.kurulum.has("t_takimlar") and not o.canli() and s.savasiyor() and not _skor_acik:
		_yazi("Takımını izliyorsun  ·  Mavi tur atlarsa sen de geçersin", Vector2(0, b.y * 0.84), int(u * 0.2), Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, b.x)
	if s.devir_adayi != null and not s.bitti():
		var da := g.devral_alani()
		_yazi("Öldün", Vector2(0, da.position.y - u * 0.5), int(u * 0.4), Color(1, 0.8, 0.75), HORIZONTAL_ALIGNMENT_CENTER, b.x)
		_kutu(da, "secili", u)
		var etiket := "Bir askerinin yerine geç" if g.dokunmatik_mi() else "Bir askerinin yerine geç (Boşluk)"
		_yazi(etiket, da.position + Vector2(0, da.size.y * 0.62), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, da.size.x)

	if _skor_acik and not s.bitti():
		var sr := Rect2(b.x * 0.5 - u * 4.2, u * 1.0, u * 8.4, u * 3.6)
		_kutu(sr, "panel", u)
		_skor_tablosu(s, sr.grow(-u * 0.3), u)

	if s.geri_sayimda():
		var n := ceili(3.0 - s.evre_suresi)
		_baslik_yazi(str(n) if n > 0 else "Savaş!", Vector2(0, b.y * 0.4), int(u * 0.75), Tema.ALTIN_ACIK, b.x)
		var ipucu := "Darbe gelmeden hemen önce blok yap. Kusursuz blok, hızlı karşı saldırı fırsatı verir."
		if s.kurulum.get("egitim", false):
			ipucu = "Ekrandaki parlak halkayı izle. Rakibin son derse kadar bekler."
		elif s.kurulum.has("t_takimlar"):
			if s.kurulum.get("t_cesit", "meydan") == "meydan":
				ipucu = "Mavi takımdasın. " + ("Son iki takım tur atlar." if s.kurulum.t_gecen == 2 else "Finalde son ayakta kalan kazanır.")
			elif s.kurulum.get("t_son", false):
				ipucu = "Final. Rakibini deviren şampiyon olur."
			else:
				ipucu = "Bire bir. Kazanan tur atlar."
		elif s.kurulum.get("t_cesit", "") == "okculuk":
			ipucu = "%s, nişan al ve bırak. Çizgiyi geçemezsin. %d ok, %d saniye." % ["ÇEK / AT'a basılı tut" if Dokunmatik.ornek != null and Dokunmatik.ornek.dokunmatik_mi() else "Sol tuşu basılı tut", Kampanya.Turnuva.OK_HAKKI, int(Kampanya.Turnuva.OK_SURE)]
		_yazi(ipucu,
			Vector2(0, b.y * 0.4 + u * 0.6), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.x)

	if s.bitti():
		draw_rect(Rect2(Vector2.ZERO, b), Color(0, 0, 0, 0.55))
		var pr := Rect2(b.x * 0.5 - u * 4.6, u * 0.3, u * 9.2, b.y - u * 0.6)
		_kutu(pr, "panel", u)
		var son_tur: bool = s.kurulum.get("t_son", s.kurulum.get("t_gecen", 1) == 1)
		var okculuk: bool = s.kurulum.get("t_cesit", "") == "okculuk"
		var baslik := "Zafer" if s.kazandi else "Yenilgi"
		if s.kurulum.has("t_takimlar"):
			baslik = ("Şampiyonsun" if son_tur else "Tur atladın") if s.kazandi else "Elendin"
		elif okculuk:
			baslik = "Şampiyonsun" if s.kazandi else "%d. oldun" % (s.ok_sirasi() + 1)
		_baslik_yazi(baslik, Vector2(0, pr.position.y + u * 0.95), int(u * 0.7), Tema.ALTIN_ACIK if s.kazandi or s.ok_sirasi() in [0, 1, 2] else Color(0.95, 0.45, 0.38), b.x)
		var alt_m := "Öldürdüğün düşman: %d" % s.oldurulen
		if s.kurulum.get("egitim", false):
			alt_m = "Tamamlanan adım %d/%d · Kampanya kaydı değişmedi" % [s.ders, Talim.SON]
		if s.kurulum.has("t_takimlar"):
			alt_m = "%s  ·  %s  ·  %d rakip eledin" % [s.kurulum.tur_adi, s.kurulum.t_set_adi, s.oldurulen]
			if s.kazandi:
				alt_m += "  ·  +%d ün" % ((40 if s.kurulum.get("t_buyuk", false) else 15) if son_tur else 2)
		if okculuk:
			alt_m = "%d puan" % s.ok_puani
			if s.kazandi:
				alt_m += "  ·  +%d ün" % (40 if s.kurulum.get("t_buyuk", false) else 15)
		if s.kurulum.get("turnuva", false) and s.turnuva_kazanci > 0:
			alt_m += "  ·  Ödül %d altın" % s.turnuva_kazanci
		if s.kazandi and s.dusman_kacan > 0:
			alt_m += "  ·  Düşman bozguna uğradı, %d asker kaçtı" % s.dusman_kacan
		_yazi(alt_m, Vector2(0, pr.position.y + u * 1.4), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.x)
		var son := _skor_tablosu(s, Rect2(pr.position.x + u * 0.45, pr.position.y + u * 1.75, pr.size.x - u * 0.9, pr.size.y - u * 3.1), u)
		_yeniden_alani = Rect2(b.x * 0.5 - u * 1.5, minf(son + u * 0.15, pr.end.y - u * 0.9), u * 3.0, u * 0.7)
		_kutu(_yeniden_alani, "normal", u)
		var dugme_yazi := "Haritaya dön" if not s.kurulum.is_empty() and not s.kurulum.get("ozel", false) else ("Tekrar çalış" if s.kurulum.get("egitim", false) else "Yeniden Savaş")
		if s.kurulum.get("turnuva", false):
			dugme_yazi = "Sonraki tur" if s.kazandi and not s.kurulum.get("t_son", s.kurulum.get("tur_adi", "") == "Final") else "Haritaya dön"
		_baslik_yazi(dugme_yazi, _yeniden_alani.position + Vector2(0, _yeniden_alani.size.y * 0.64), int(u * 0.26), Tema.ALTIN_ACIK, _yeniden_alani.size.x)

func _kontroller(g: Dokunmatik, u: float, o: Savasci) -> void:
	if not g.dokunmatik_mi():
		var b := get_viewport_rect().size
		_yazi("WASD yürü · sol tık saldırı · sağ tık blok · F1-F4 emir · 1-2 silah · 3 at · H kısayollar · Esc ayarlar", Vector2(u * 0.3, b.y - u * 0.3), int(u * 0.16))
		if o.karsi_firsat > 0.0:
			_yazi("KARŞI VUR", Vector2(0, b.y * 0.6), int(u * 0.3), Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_CENTER, b.x)
		if g.kisayol_acik:
			_kisayollar(u, b)
		elif g.fare_serbest() and Savas.ornek.savasiyor():
			_yazi("Fareyi kilitlemek için tıkla", Vector2(0, b.y * 0.72), int(u * 0.24), Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, b.x)
		return
	if g.joy_aktif:
		draw_circle(g.joy_merkez, g.joy_yaricap(), Color(1, 1, 1, 0.13))
		draw_circle(g.joy_topuz, u * 0.36, Color(1, 1, 1, 0.42))
	else:
		draw_circle(Vector2(get_viewport_rect().size.x - u * 1.7 if Ayarlar.solak else u * 1.7, get_viewport_rect().size.y - u * 1.7), g.joy_yaricap(), Color(1, 1, 1, 0.07))

	var sa := g.saldiri_alani()
	var aktif := o.durum == Savasci.Durum.KALDIR
	var karsi := o.karsi_firsat > 0.0 and not Savas.ornek.oyuncu.yay_elde
	if karsi:  # kusursuz bloktan sonra düğme parlar
		var nabiz := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
		draw_circle(sa.get_center(), sa.size.x * (0.54 + 0.05 * nabiz), Color(1.0, 0.8, 0.25, 0.6 + 0.4 * nabiz))
	_yuvarlak(sa.get_center(), sa.size.x * 0.5, aktif, Color(1, 0.75, 0.3))
	_yazi("ÇEK / AT" if Savas.ornek.oyuncu.yay_elde else ("KARŞI VUR" if karsi else "SALDIR"), sa.get_center() + Vector2(-u, u * 0.08), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)
	_isaretler(sa.get_center(), sa.size.x * 0.42, u)

	var ba := g.blok_alani()
	var okcu := Savas.ornek.oyuncu
	var bl := okcu.nefes_tutuyor if okcu.yay_elde else o.durum == Savasci.Durum.BLOK
	_yuvarlak(ba.get_center(), ba.size.x * 0.5, bl, Color(0.55, 0.66, 0.8))
	_yazi("NEFES" if okcu.yay_elde else "BLOK", ba.get_center() + Vector2(-u, u * 0.08), int(u * 0.22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)
	if not okcu.yay_elde:
		_isaretler(ba.get_center(), ba.size.x * 0.42, u)
	elif okcu.evre == Okcu.Evre.NISAN and not o.yorgun():
		var kalan := 1.0 - okcu.nefes_suresi / Oyuncu.NEFES_SINIRI
		if kalan > 0.0:
			draw_arc(ba.get_center(), ba.size.x * 0.43, -PI / 2, TAU * kalan - PI / 2, 36, Color(0.55, 0.95, 1.0), u * 0.04, true)

	if not Savas.ornek.oyuncu.atta and not Savas.ornek.oyuncu.yay_elde:
		var te := g.tekme_alani()
		var tk := o.tekmeliyor and o.durum != Savasci.Durum.BOSTA
		_yuvarlak(te.get_center(), te.size.x * 0.5, tk, Color(1, 0.75, 0.3))
		_yazi("TEKME", te.get_center() + Vector2(-u, u * 0.06), int(u * 0.15), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, u * 2.0)

const KISAYOLLAR := [["W A S D", "Yürü, atı sür"], ["Fare", "Etrafa bak, vuruş ve blok yönü"], ["Sol tık", "Saldır (basılı tut, bırak)"], ["Sağ tık", "Blok"],
	["Sol + sağ tık", "Sahte hamle"], ["E", "Tekme"], ["1 / 2", "Yakın silah / yay"], ["Q", "Silah değiştir"], ["3 / F", "Ata bin, in"], ["V", "Kamera"],
	["F1 F2 F3 F4", "Tut, ilerle, saldır, takip"], ["5 6 7 8", "Hepsi, piyade, okçu, süvari"], ["9", "Saf düzeni"], ["C", "Komut penceresi (açıkken 1-4 emir)"],
	["Z / X / B", "Sol kanat, sağ kanat, okçu koru"], ["R", "Nara"], ["M", "Taktik harita"], ["Tab", "Skor"], ["Esc", "Ayarlar, fareyi bırak"], ["H", "Bu liste"]]

func _kisayollar(u: float, b: Vector2) -> void:
	var yari := ceili(KISAYOLLAR.size() / 2.0)
	var r := Rect2(b * 0.5 - Vector2(u * 5.2, u * 2.6), Vector2(u * 10.4, u * 5.2))
	_kutu(r, "normal", u)
	draw_rect(r.grow(-u * 0.05), Color(0, 0, 0, 0.6))
	_yazi("Klavye kısayolları", r.position + Vector2(0, u * 0.5), int(u * 0.28), Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	for i in KISAYOLLAR.size():
		var p := r.position + Vector2(u * 0.35 + (u * 5.1 if i >= yari else 0.0), u * (1.0 + (i % yari) * 0.41))
		_yazi(KISAYOLLAR[i][0], p, int(u * 0.18), Tema.ALTIN_ACIK)
		_yazi(KISAYOLLAR[i][1], p + Vector2(u * 1.45, 0), int(u * 0.18), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, u * 3.4)

func _isaretler(m: Vector2, r: float, u: float) -> void:
	for i in 4:
		draw_circle(m + yon_kaymasi(i) * r, u * 0.045, Color(1, 1, 1, 0.5))

## Hasar alınca ekran kenarları kızarır; can azken hafifçe kırmızı kalır.
func _kenar_kizilligi(b: Vector2, o: Savasci) -> void:
	var dusuk := 0.0
	if o.canli():
		dusuk = clampf(1.0 - o.can / o.azami_can / 0.35, 0.0, 1.0) * (0.25 + (0.1 * sin(Time.get_ticks_msec() / 1000.0 * 4.0) if Ayarlar.parlama else 0.0))
	var a := maxf(_kirmizi * 0.7 if Ayarlar.parlama else 0.0, dusuk)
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
	var adlar := Savas.EMIR_ADLARI
	# Tek düğme: Komutlar (altında seçili grup ve emri)
	var kr := g.komut_alani()
	_kutu(kr, "secili" if g.komut_acik else "normal", u)
	_yazi("Kapat" if g.komut_acik else "Komutlar", kr.position + Vector2(0, kr.size.y * 0.5), int(u * 0.19), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x)
	var gorev := s.grup_gorevi(s.secili_grup)
	var alt: String = Savas.GRUP_ADLARI[s.secili_grup] + (": " + gorev if not gorev.is_empty() else "")
	_yazi(alt, kr.position + Vector2(0, kr.size.y * 0.86), int(u * 0.12), Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, kr.size.x)
	if s.nara_bekleme <= 0.0 and not g.komut_acik:
		draw_circle(kr.position + Vector2(kr.size.x - u * 0.1, u * 0.1), u * 0.07, Color(1.0, 0.55, 0.2))
	if s.savasiyor() and s.oyuncu.savasci.canli():
		var hr := g.harita_alani()
		_kutu(hr, "normal", u)
		_yazi("Harita" if g.dokunmatik_mi() else "M Harita", hr.position + Vector2(0, hr.size.y * 0.65), int(u * 0.17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, hr.size.x)
	if not g.komut_acik:
		return
	var pr := g.komut_paneli()
	_kutu(pr, "normal", u)
	draw_rect(pr.grow(-u * 0.04), Color(0, 0, 0, 0.35))
	for i in 4:
		var r := g.grup_alani(i)
		var secili := s.secili_grup == i
		var var_mi := s.grup_emri(i) >= 0
		_kutu(r, "secili" if secili else ("normal" if var_mi else "soluk"), u)
		var etiket: String = Savas.GRUP_ADLARI[i] if g.dokunmatik_mi() else "%d %s" % [i + 5, Savas.GRUP_ADLARI[i]]
		var sy := _grup_sayisi(s, i)
		if sy[1] > 0:
			etiket += " %d" % sy[0]
			var cb := Rect2(r.position.x + r.size.x * 0.1, r.end.y - u * 0.08, r.size.x * 0.8, u * 0.045)
			draw_rect(cb, Color(0, 0, 0, 0.6))
			draw_rect(Rect2(cb.position, Vector2(cb.size.x * float(sy[0]) / sy[1], cb.size.y)), MUTTEFIK_RENK.lightened(0.2))
		_yazi(etiket, r.position + Vector2(0, r.size.y * 0.45), int(u * 0.16), Color(1, 1, 1, 1.0 if var_mi else 0.4), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		if i > 0 and var_mi:
			_yazi(s.grup_gorevi(i), r.position + Vector2(0, r.size.y * 0.88), int(u * 0.12), Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	for i in 3:
		var alan := g.taktik_alani(i)
		var ad: String = ["Sol kanat", "Sağ kanat", "Okçu koru"][i]
		if not g.dokunmatik_mi():
			ad = ["Z ", "X ", "B "][i] + ad
		var etkin := false
		for birlik in s.muttefik_birlikleri:
			if (i == 2 and birlik.korunan != null) or (i < 2 and birlik.kanat and birlik.get_meta("yon_emri", -1) == i):
				etkin = true
		_kutu(alan, "secili" if etkin else "normal", u)
		_yazi(ad, alan.position + Vector2(0, alan.size.y * 0.65), int(u * 0.17), Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, alan.size.x)
	var dz := g.duzen_alani()
	var gd := s.grup_duzeni(s.secili_grup)
	_kutu(dz, "soluk" if gd < 0 else "normal", u)
	_yazi(Birlik.duzen_adi(gd) if gd >= 0 else "Düzen —", dz.position + Vector2(0, dz.size.y * 0.66), int(u * 0.15), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, dz.size.x)
	var nr := g.nara_alani()
	var hazir := s.nara_bekleme <= 0.0
	_kutu(nr, "secili" if hazir else "soluk", u)
	if not hazir:
		draw_rect(Rect2(nr.position, Vector2(nr.size.x * (1.0 - s.nara_bekleme / Savas.NARA_BEKLEME), nr.size.y)), Color(0.8, 0.3, 0.15, 0.25))
	var ne := "Nara!" if g.dokunmatik_mi() else "R Nara!"
	_yazi(ne if hazir else "%d sn" % ceili(s.nara_bekleme), nr.position + Vector2(0, nr.size.y * 0.66), int(u * 0.17), Color(1, 1, 1, 1.0 if hazir else 0.6), HORIZONTAL_ALIGNMENT_CENTER, nr.size.x)
	var sp := g.emir_sayfa_alani()
	_kutu(sp, "normal", u)
	_yazi("%d/%d ▶" % [g.emir_sayfasi + 1, g.emir_sayfa_sayisi()], sp.position + Vector2(0, sp.size.y * 0.66), int(u * 0.16), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sp.size.x)
	for i in 4:
		var r := g.emir_alani(i)
		var j := i + g.emir_sayfasi * 4
		if j >= adlar.size():
			continue
		var ek := s.grup_ek_emri(s.secili_grup)
		var secili := s.grup_manevrasi(s.secili_grup) < 0 and (ek == j if ek >= 0 else s.grup_emri(s.secili_grup) == j)
		_kutu(r, "secili" if secili else "normal", u)
		var etiket: String = adlar[j] if g.dokunmatik_mi() else "%d %s" % [i + 1, adlar[j]]
		_yazi(etiket, r.position + Vector2(0, r.size.y * 0.66), int(u * (0.14 if j >= 4 else 0.19)), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

## Ayarlar düğmesindeki dişli simgesi.
func _disli(c: Vector2, r: float) -> void:
	var renk := Color(Tema.ALTIN_ACIK, 0.9)
	for i in 8:
		var a := i * TAU / 8.0
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * r * 0.6, c + d * r * 1.15, renk, r * 0.38)
	draw_circle(c, r * 0.8, renk)
	draw_circle(c, r * 0.35, Color(0.2, 0.2, 0.2, 0.9))

# ---------------------------------------------------------------- savaş bilgileri

## [ayakta, başta] — grup 0 = hepsi
func _grup_sayisi(s: Savas, gi: int) -> Array:
	var a := 0
	var t := 0
	for bl in s.muttefik_birlikleri:
		if gi != 0 and bl.tur != Savas.GRUPLAR[gi]:
			continue
		t += bl.giden_olu + bl.giden_kacan
		for m in bl.uyeler:
			t += 1
			if is_instance_valid(m) and m.savasci.canli() and not m.savasci.kaciyor:
				a += 1
	return [a, t]

## Bir taraf için tür tür: [ad, başta, ayakta, ölü, kaçan]
func _tablo(liste: Array) -> Array:
	var turler := {"piyade": ["Piyade", 0, 0, 0, 0], "okcu": ["Okçu", 0, 0, 0, 0], "suvari": ["Atlı", 0, 0, 0, 0]}
	for bl in liste:
		var sat: Array = turler.get(bl.tur, turler["piyade"])
		sat[1] += bl.giden_olu + bl.giden_kacan
		sat[3] += bl.giden_olu
		sat[4] += bl.giden_kacan
		for m in bl.uyeler:
			sat[1] += 1
			if not is_instance_valid(m) or not m.savasci.canli():
				sat[3] += 1
			elif m.savasci.kaciyor:
				sat[4] += 1
			else:
				sat[2] += 1
	return turler.values().filter(func(x): return x[1] > 0)

func _skor_tablosu(s: Savas, r: Rect2, u: float) -> float:
	if s.kurulum.has("t_takimlar"):
		return _turnuva_tablosu(s, r, u)
	if s.kurulum.get("t_cesit", "") == "okculuk":
		var sy := r.position.y + u * 0.3
		var sl: Array = s.ok_sonucu if not s.ok_sonucu.is_empty() else [["Sen", s.ok_puani]]
		for i in sl.size():
			_yazi("%d. %s" % [i + 1, sl[i][0]], Vector2(r.position.x + u * 0.2, sy), int(u * 0.2), Tema.ALTIN_ACIK if sl[i][0] == "Sen" else Color.WHITE)
			_yazi("%d puan" % sl[i][1], Vector2(r.position.x, sy), int(u * 0.2), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - u * 0.2)
			sy += u * 0.32
		return sy
	var fs := int(u * 0.18)
	var sutun := [0.0, 0.34, 0.5, 0.66, 0.82]
	var basliklar := ["", "Başta", "Ayakta", "Ölü", "Kaçan"]
	var y := r.position.y + u * 0.25
	var yarim := r.size.x
	for taraf in 2:
		var liste: Array = s.muttefik_birlikleri if taraf == 0 else s.gorunen_dusman()
		var renk: Color = MUTTEFIK_RENK if taraf == 0 else DUSMAN_RENK
		draw_rect(Rect2(r.position.x, y - u * 0.22, yarim, u * 0.3), Color(renk, 0.35))
		_baslik_yazi("Ordun" if taraf == 0 else "Düşman", Vector2(r.position.x + u * 0.1, y), int(u * 0.22), renk.lightened(0.45), u * 2.5)
		for k in range(1, 5):
			_yazi(basliklar[k], Vector2(r.position.x + yarim * sutun[k], y), fs, Tema.SOLUK, HORIZONTAL_ALIGNMENT_CENTER, yarim * 0.16)
		y += u * 0.27
		var tp := [0, 0, 0, 0]
		for sat in _tablo(liste):
			_yazi(sat[0], Vector2(r.position.x + u * 0.2, y), fs, Color.WHITE)
			for k in range(1, 5):
				var rk := Color.WHITE
				if k == 3 and int(sat[k]) > 0: rk = Color(1, 0.55, 0.45)
				if k == 4 and int(sat[k]) > 0: rk = Color(1, 0.85, 0.45)
				_yazi(str(sat[k]), Vector2(r.position.x + yarim * sutun[k], y), fs, rk, HORIZONTAL_ALIGNMENT_CENTER, yarim * 0.16)
				tp[k - 1] += int(sat[k])
			y += u * 0.235
		if taraf == 0:
			var sv := s.oyuncu.savasci
			_yazi("Sen", Vector2(r.position.x + u * 0.2, y), fs, Tema.ALTIN_ACIK)
			_yazi("1", Vector2(r.position.x + yarim * sutun[1], y), fs, Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, yarim * 0.16)
			_yazi("1" if sv.canli() else "0", Vector2(r.position.x + yarim * sutun[2], y), fs, Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, yarim * 0.16)
			_yazi("0" if sv.canli() else "1", Vector2(r.position.x + yarim * sutun[3], y), fs, Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, yarim * 0.16)
			y += u * 0.235
		y += u * 0.08
	draw_line(Vector2(r.position.x, y - u * 0.12), Vector2(r.end.x, y - u * 0.12), Color(Tema.ALTIN_KOYU, 0.8), 1.0)
	_yazi("Senin öldürmen: %d   ·   İsabet: %d   ·   Mühimmat: %d" % [s.oldurulen, s.oyuncu.isabet_sayisi, s.oyuncu.ok_sayisi],
		Vector2(r.position.x, y + u * 0.15), fs, Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	return y + u * 0.3

## Ok simgesi (yay seçiliyken ok sayısı göstergesinde)
func _ok_simgesi(m: Vector2, r: float, renk: Color) -> void:
	var a := m + Vector2(-r, r * 0.6)
	var b := m + Vector2(r, -r * 0.6)
	draw_line(a, b, renk, maxf(2.0, r * 0.12))
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([b + d * r * 0.25, b - d * r * 0.3 + n * r * 0.22, b - d * r * 0.3 - n * r * 0.22]), renk)
	for k in [0.0, 0.18]:
		var t: Vector2 = a + d * r * k
		draw_line(t, t - d * r * 0.25 + n * r * 0.22, renk, maxf(1.5, r * 0.08))
		draw_line(t, t - d * r * 0.25 - n * r * 0.22, renk, maxf(1.5, r * 0.08))

## Sol kenarda, emirlerin altında mini harita: oyuncu ortada, baktığın yön yukarıda.
func _mini_harita(s: Savas, u: float, r: Rect2) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	_kutu(r, "normal", u)
	var ic := r.grow(-u * 0.1)
	draw_rect(ic, Color(0.05, 0.07, 0.04, 0.6))
	var m := ic.get_center()
	var yaricap := ic.size.x * 0.5
	var menzil := 55.0
	var olcek := yaricap / menzil
	var ileri := -kam.global_transform.basis.z
	ileri.y = 0
	if ileri.length() < 0.01:
		ileri = Vector3.FORWARD
	ileri = ileri.normalized()
	var sag := Vector3(-ileri.z, 0, ileri.x)
	var oyp := s.oyuncu.global_position
	var donustur := func(p: Vector3) -> Vector2:
		var d := p - oyp
		var v := Vector2(d.dot(sag), -d.dot(ileri)) * olcek
		if absf(v.x) > yaricap - 2.0 or absf(v.y) > yaricap - 2.0:
			v = v * ((yaricap - 2.0) / maxf(absf(v.x), absf(v.y)))
		return m + v
	# Görüş konisi
	var kon := u * 0.6
	draw_colored_polygon(PackedVector2Array([m, m + Vector2(-kon * 0.6, -kon), m + Vector2(kon * 0.6, -kon)]), Color(1, 1, 1, 0.08))
	for taraf in 2:
		var liste: Array = s.muttefik_birlikleri if taraf == 0 else s.gorunen_dusman()
		var renk: Color = MUTTEFIK_RENK.lightened(0.25) if taraf == 0 else DUSMAN_RENK.lightened(0.15)
		for bl in liste:
			for uy in bl.uyeler:
				if not is_instance_valid(uy) or not uy.savasci.canli():
					continue
				var nk: Vector2 = donustur.call(uy.savasci.govde.global_position)
				var rr := u * (0.055 if bl.tur == "suvari" else 0.04)
				if taraf == 1 and Ayarlar.takim_isareti:
					_ucgen(nk, rr * 1.5, Color(renk, 0.5) if uy.savasci.kaciyor else renk)
				else:
					draw_circle(nk, rr, Color(renk, 0.5) if uy.savasci.kaciyor else renk)
	# Oyuncu: sarı ok ucu, yukarı bakar
	var ou := u * 0.13
	draw_colored_polygon(PackedVector2Array([m + Vector2(0, -ou), m + Vector2(ou * 0.7, ou * 0.7), m + Vector2(0, ou * 0.3), m + Vector2(-ou * 0.7, ou * 0.7)]), Tema.ALTIN_ACIK)

## Birliklerin üstünde sancak: tür harfi ve ayaktaki asker sayısı.
func _sancaklar(s: Savas, u: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	for taraf in 2:
		var liste: Array = s.muttefik_birlikleri if taraf == 0 else s.gorunen_dusman()
		var renk: Color = MUTTEFIK_RENK if taraf == 0 else DUSMAN_RENK
		for bl in liste:
			if s.kurulum.has("t_takimlar"):
				renk = Kampanya.TURNUVA_RENKLERI[bl.takim]
			var top := Vector3.ZERO
			var n := 0
			for uy in bl.uyeler:
				if is_instance_valid(uy) and uy.savasci.canli() and not uy.savasci.kaciyor:
					top += uy.savasci.govde.global_position
					n += 1
			if n == 0:
				continue
			var p := top / n + Vector3.UP * 3.4
			if kam.is_position_behind(p):
				continue
			var uz := p.distance_to(kam.global_position)
			if uz > 110.0:
				continue
			var e := kam.unproject_position(p)
			var k := clampf(1.4 - uz / 90.0, 0.55, 1.0)
			var w := u * 0.5 * k
			var h := u * 0.36 * k
			# Kamera düzlemine çok yakın, görüş alanının dışındaki noktada unproject_position
			# milyonlarca piksellik koordinat döndürür; float hassasiyeti çokgeni bozar ve
			# "triangulation failed" hatası verir. Ekran dışındaki sancak zaten görünmez: atla.
			if not sancak_ekranda(e, w, h, get_viewport_rect().size):
				continue
			draw_line(e + Vector2(-w * 0.5, 0), e + Vector2(-w * 0.5, h * 1.9), Color(0.15, 0.1, 0.05, 0.9), maxf(1.5, u * 0.03))
			draw_colored_polygon(PackedVector2Array([e + Vector2(-w * 0.5, 0), e + Vector2(w * 0.5, 0), e + Vector2(w * 0.5, h), e + Vector2(0, h * 1.25), e + Vector2(-w * 0.5, h)]), Color(renk, 0.92))
			var harf: String = {"piyade": "P", "okcu": "O", "suvari": "A"}.get(bl.tur, "P")
			if s.kurulum.has("t_takimlar"):
				harf = Kampanya.TURNUVA_RENK_ADLARI[bl.takim].left(1)
			_yazi(harf, e + Vector2(-w * 0.5, h * 0.78), int(u * 0.22 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, w)
			_yazi(str(n), e + Vector2(-w, -u * 0.06), int(u * 0.17 * k), Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, w * 2.0)

## Sancağın (direk ve yazı payıyla) ekran sınırları içinde, sonlu bir konumda olup olmadığı.
static func sancak_ekranda(e: Vector2, w: float, h: float, ekran: Vector2) -> bool:
	if not e.is_finite():
		return false
	return Rect2(Vector2(-w, -h * 2.0), ekran + Vector2(w * 2.0, h * 4.0)).has_point(e)

## Yakındaki yaralı müttefiklerin başında can çubuğu.
func _can_cubuklari(s: Savas, u: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var sayac := 0
	for bl in s.muttefik_birlikleri:
		for uy in bl.uyeler:
			if sayac > 24:
				return
			if not is_instance_valid(uy):
				continue
			var sv: Savasci = uy.savasci
			if not sv.canli() or sv.can >= sv.azami_can:
				continue
			var p: Vector3 = sv.govde.global_position + Vector3.UP * (sv.govde_ust + 0.35)
			if kam.is_position_behind(p) or p.distance_to(kam.global_position) > 22.0:
				continue
			var e := kam.unproject_position(p)
			var w := u * 0.5
			var cr := Rect2(e.x - w * 0.5, e.y, w, u * 0.06)
			draw_rect(cr.grow(1.0), Color(0, 0, 0, 0.7))
			var oran := sv.can / sv.azami_can
			draw_rect(Rect2(cr.position, Vector2(cr.size.x * oran, cr.size.y)), Tema.can_rengi(oran))
			sayac += 1

func _ucgen(m: Vector2, r: float, renk: Color) -> void:
	draw_colored_polygon(PackedVector2Array([m + Vector2(-r, -r), m + Vector2(r, -r), m + Vector2(0, r)]), renk)

## Renge bakmadan taraf ayrımı: dostun üstünde halka, düşmanın üstünde üçgen (yakındaki en çok 40 asker).
func _takim_isaretleri(s: Savas, u: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var ekran := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var sayac := 0
	for taraf in 2:
		for bl in (s.gorunen_dusman() if taraf == 0 else s.muttefik_birlikleri):
			for uy in bl.uyeler:
				if sayac >= 40:
					return
				if not is_instance_valid(uy) or not uy.savasci.canli():
					continue
				var sv: Savasci = uy.savasci
				var p := sv.govde.global_position + Vector3.UP * (sv.govde_ust + 0.55)
				var uz := p.distance_to(kam.global_position)
				if uz > 28.0 or kam.is_position_behind(p):
					continue
				var e := kam.unproject_position(p)
				if not ekran.has_point(e):
					continue
				var r := u * clampf(0.15 - uz * 0.003, 0.06, 0.14)
				if taraf == 0:
					_ucgen(e, r * 1.25, Color.BLACK)
					_ucgen(e, r, Tema.harita_rengi(false))
				else:
					draw_arc(e, r, 0, TAU, 16, Color.BLACK, r * 0.75)
					draw_arc(e, r, 0, TAU, 16, Tema.harita_rengi(true), r * 0.45)
				sayac += 1

## Eğitimde basılacak düğmenin çevresinde büyüyüp küçülen halka.
func _talim_isareti(g: Dokunmatik, u: float, id: String) -> void:
	if id == "" or not g.dokunmatik_mi():
		return
	var b := get_viewport_rect().size
	var zaman := fmod(Time.get_ticks_msec() / 1000.0, 1.6) / 1.6
	var m := Vector2.ZERO
	var r := u
	match id:
		"joystick":
			m = Vector2(b.x - u * 1.7 if Ayarlar.solak else u * 1.7, b.y - u * 1.7)
			if g.joy_aktif:
				return
			_parmak(m + Vector2(0, -u * 0.8 * zaman), u)
		"bakis":
			m = Vector2(b.x * (0.36 if Ayarlar.solak else 0.64), b.y * 0.5)
			_parmak(m + Vector2(lerpf(-u, u, zaman), 0), u)
			return
		_:
			var a := DugmeDuzeni.alan(id, b)
			m = a.get_center()
			r = a.size.x * 0.5
	draw_arc(m, r + u * 0.25 * zaman, 0, TAU, 48, Color(Tema.ALTIN_ACIK, 1.0 - zaman * 0.7), maxf(4.0, u * 0.06))

func _parmak(p: Vector2, u: float) -> void:
	draw_circle(p, u * 0.24, Color(Tema.ALTIN_ACIK, 0.75))
	draw_arc(p, u * 0.32, 0, TAU, 24, Color(1, 1, 1, 0.8), maxf(2.0, u * 0.03))

## Takım numarası tek gerçek kaynak. Bir kişilik turda oyuncuya ait Birlik olmayabilir.
func _arena_sayilari(s: Savas) -> Array[int]:
	var adet: Array[int] = [0, 0, 0, 0]
	for sv in Savasci.hepsi:
		if sv.govde.has_meta("gizli"):
			continue
		if sv.canli() and sv.takim >= 0 and sv.takim < s.kurulum.t_takimlar.size():
			adet[sv.takim] += 1
	return adet

func _turnuva_seridi(s: Savas, r: Rect2, u: float) -> void:
	var adet := _arena_sayilari(s)
	var n: int = s.kurulum.t_takimlar.size()
	var genislik := r.size.x / n
	for i in n:
		var bolme := Rect2(r.position.x + i * genislik, r.position.y, genislik, r.size.y).grow(-u * 0.025)
		var renk: Color = Kampanya.TURNUVA_RENKLERI[i]
		draw_rect(bolme, renk if adet[i] > 0 else renk.darkened(0.72))
		if i == 0:
			draw_rect(bolme, Tema.ALTIN_ACIK, false, maxf(1.0, u * 0.018))
		var metin := "%s  %d" % [Kampanya.TURNUVA_RENK_ADLARI[i], adet[i]]
		_yazi(metin, bolme.position + Vector2(0, bolme.size.y * 0.67), int(u * 0.18), Color.WHITE if adet[i] else Tema.SOLUK, HORIZONTAL_ALIGNMENT_CENTER, bolme.size.x)

func _turnuva_tablosu(s: Savas, r: Rect2, u: float) -> float:
	var adet := _arena_sayilari(s)
	var y := r.position.y + u * 0.27
	var takimlar: Array = s.kurulum.t_takimlar
	var final_turu: bool = s.kurulum.get("t_son", s.kurulum.t_gecen == 1)
	var bilgi := "Final  ·  Tek kazanan" if final_turu else ("Kazanan tur atlar" if s.kurulum.t_gecen == 1 else "Son iki takım tur atlar")
	if s.bitti() and not s.kazandi and s.turnuva_gecen.size() > s.kurulum.t_gecen:
		bilgi = "Takımın elendi. Diğer takımların maçı sürüyor."
	_yazi(bilgi, Vector2(r.position.x, y), int(u * 0.21), Tema.ALTIN_ACIK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	for i in takimlar.size():
		y += u * 0.48
		var renk: Color = Kampanya.TURNUVA_RENKLERI[i]
		var satir := Rect2(r.position.x, y - u * 0.29, r.size.x, u * 0.41)
		draw_rect(satir, Color(renk, 0.4))
		draw_rect(Rect2(satir.position, Vector2(u * 0.07, satir.size.y)), renk.lightened(0.32))
		var ad: String = takimlar[i].ad
		if i == 0:
			ad += "  ·  Sen"
		elif takimlar[i].uyeler.size() == 1:
			ad += "  ·  " + str(takimlar[i].uyeler[0].ad)
		_yazi(ad, Vector2(r.position.x + u * 0.18, y), int(u * 0.2), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.48)
		var ilk: int = takimlar[i].uyeler.size() + int(i == 0)
		_yazi("%d / %d ayakta" % [adet[i], ilk], Vector2(r.position.x + r.size.x * 0.49, y), int(u * 0.18), Color.WHITE)
		var durum := "Elendi" if not adet[i] else "Sürüyor"
		if s.bitti() and s.turnuva_gecen.size() == s.kurulum.t_gecen and i in s.turnuva_gecen:
			durum = "Şampiyon" if final_turu else "Tur atladı"
		_yazi(durum, Vector2(r.position.x, y), int(u * 0.19), Tema.ALTIN_ACIK if adet[i] else Tema.SOLUK, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - u * 0.18)
	return y + u * 0.35
