extends RefCounted
## Yalnız Üç Kıta'da mevcut kıyı şehirlerinin rıhtımlarını açık denizden bağlar.
## Şehir içindeki liman ve kampanya haritası aynı hatları ve tarifeyi kullanır.
var kiyi_degerleri := PackedFloat32Array()
var deniz: AStarGrid2D
var rihtim := {}
var _yollar := {}
var deniz_haritasi: ImageTexture

func liman_mi(y: Dictionary) -> bool:
	return Kampanya.olcek > 1.0 and y.get("tur") == "sehir" and Kampanya.Yapi.kiyi(y.konum) != 0

func kur() -> void:
	var k := Kampanya
	if deniz != null or k.olcek <= 1.0:
		return
	k.izgara_hazirla()
	deniz = AStarGrid2D.new()
	var boy := k.izgara.region.size
	deniz.region = Rect2i(Vector2i.ZERO, boy)
	deniz.cell_size = k.izgara.cell_size
	deniz.offset = k.izgara.offset
	deniz.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	deniz.update()
	var resim := Image.create(boy.x, boy.y, false, Image.FORMAT_RGB8)
	for j in boy.y:
		for i in boy.x:
			var c := Vector2i(i, j)
			var z := kiyi_degerleri[j * boy.x + i]
			if z > -0.016:
				deniz.set_point_solid(c, true)
			var renk := Color("123448").lerp(Color("3e8591"), smoothstep(-0.32, -0.016, z))
			if z > -0.016:
				renk = Color("e1c58e").lerp(Color("867751"), smoothstep(0.0, 0.35, z))
			resim.set_pixel(i, j, renk)
	deniz_haritasi = ImageTexture.create_from_image(resim)
	for y in k.yerlesimler:
		if not liman_mi(y):
			continue
		var merkez := Vector2i((y.konum + k.YARI) / k.HUCRE)
		var en := INF
		for j in range(-4,5):
			for i in range(-4,5):
				var c := merkez + Vector2i(i, j)
				if not deniz.is_in_boundsv(c) or deniz.is_point_solid(c):
					continue
				var d := deniz.get_point_position(c).distance_to(y.konum)
				if d < en and d <= 33.0 and not deniz.get_id_path(c, Vector2i.ZERO).is_empty():
					rihtim[y.ad] = c
					en = d

func yol(a: Dictionary, b: Dictionary) -> PackedVector2Array:
	kur()
	if a == b or not rihtim.has(a.ad) or not rihtim.has(b.ad):
		return PackedVector2Array()
	var kimlik := Vector4i(rihtim[a.ad].x, rihtim[a.ad].y, rihtim[b.ad].x, rihtim[b.ad].y)
	if not _yollar.has(kimlik):
		_yollar[kimlik] = deniz.get_point_path(rihtim[a.ad], rihtim[b.ad])
	return _yollar[kimlik]

## Sefer ücreti tek yönlüdür. Gemi tüm birliği, binekleri ve yükü taşır.
## Gelişmiş rıhtımın hızlı yüklemesi navlunu düşürür.
func teklif(a: Dictionary, b: Dictionary, eskort: bool) -> Dictionary:
	var k := Kampanya
	var rota := yol(a, b)
	if rota.size() < 2:
		return {}
	var d := k.Sefer.uzunluk(rota[0], rota)
	var kisi := 1 + k.toplam(k.oyuncu().birlik)
	var agirlik := k.yuk_agirligi(k.oyuncu())
	var indirim := 1.0 - 0.05 * k.bina_seviye(a, "liman")
	var fiyat := ceili((26 + kisi * 1.8 + d * 0.14 + agirlik * 0.45) * indirim * (1.55 if eskort else 1.0))
	var saat := ceili(4.0 + d / (14.0 if eskort else 10.0))
	var risk := 0 if eskort else clampi(roundi(9 + d / 65.0 - mini(12, kisi / 5)), 5, 45)
	var azik := floori((fposmod(k.saat, 24.0) + saat + (12 if risk else 0)) / 24.0)
	return {"saat": saat, "bedel": fiyat, "risk": risk, "azik": azik}

func engel(a: Dictionary, b: Dictionary, eskort: bool) -> String:
	var k := Kampanya
	if k.olcek <= 1.0 or a.is_empty() or b.is_empty() or not is_same(k.yerlesim_bul(a.ad), a) or not is_same(k.yerlesim_bul(b.ad), b):
		return "Bu haritada böyle bir liman yok."
	var o := k.oyuncu()
	if o.konum.distance_to(a.konum) > 7.0 or not o.yol.is_empty():
		return "Önce kalkış limanına ulaş."
	if not k.bekleyen_savas.is_empty() or k.Kusatma.etkin() or not k.savunma.is_empty() or o.kacis > k.saat:
		return "Çatışma ya da kuşatma sürerken gemiye binemezsin."
	for y in [a,b]:
		if k.oyuncuya_dusman(k.yer_krallik(y)) or not k.Kusatma.abluka(y).is_empty():
			return "%s limanı savaş nedeniyle kapalı." % y.ad
		var hata := k.Ticaret.pazar_engeli(y)
		if hata != "":
			return hata
	if not k.akis_acik(a, b):
		return "Krallıklar arasındaki hat kapalı."
	var t := teklif(a, b, eskort)
	if t.is_empty():
		return "Bu iki rıhtım arasında açık deniz yolu yok."
	if t.bedel > k.altin:
		return "%d altın daha gerekiyor." % (t.bedel - k.altin)
	if t.azik > k.Ikmal.toplam_gun(o):
		return "Yol için %d günlük erzak gerekiyor." % t.azik
	return ""

## Aynı gün aynı rota için kaydı tekrar açmak korsan sonucunu değiştirmez.
static func takip(a: String, b: String, gun: int, risk: int) -> bool:
	return risk > 0 and posmod(hash("deniz/%s/%s/%d" % [a,b,gun]), 100) < risk

## Kısa zaman atlaması sırasında gün değişimleri, tüketim ve görev takvimi işler.
## Yolculuk tek işlemdir, ara deniz konumları kayıt dosyasına yazılmaz.
func yelken_ac(a: Dictionary, b: Dictionary, eskort: bool) -> Dictionary:
	var hata := engel(a, b, eskort)
	if hata != "":
		return {"hata": hata}
	var k := Kampanya
	var o := k.oyuncu()
	var t := teklif(a, b, eskort)
	var rota := yol(a, b)
	var korsan := takip(a.ad, b.ad, k.gun(), t.risk)
	var sure := int(t.saat) + (12 if korsan else 0)
	k.Maliye.kalem = "ordu"
	k.altin -= t.bedel
	k.Kesif.hal_sec("")
	for i in sure:
		o.konum = rota[mini(rota.size() - 1, floori((i + 0.5) * rota.size() / sure))]
		k.saat_ekle(1.0)
	for durak in rota:
		k.Kesif._ac(durak, 12.0)
	o.konum = k.kapi_onu(b)
	k.Ikmal.dinlen(sure, 0.5)
	var sonuc := "%s limanına %d saatte vardın. Navlun %d altın." % [b.ad, sure, t.bedel]
	if korsan:
		k.moral = maxf(0.0, k.moral - 5.0)
		sonuc += " Korsanlardan kaçış 12 saat sürdü, moral 5 düştü."
	k.haber("Gün %d · " % k.gun() + sonuc)
	return {"hata": "", "metin": sonuc, "saat": sure, "korsan": korsan, "bedel": t.bedel}

func pencere(ui: HaritaArayuz, a: Dictionary, secili := {}) -> void:
	kur()
	if not rihtim.has(a.ad):
		ui.kisa_mesaj("Bu kıyıdan açık denize çıkılamıyor.")
		return
	var k := Kampanya
	var v := ui._pencere_ac("%s · Deniz seferleri" % a.ad, "", [], 12.0, true)
	var satir := HBoxContainer.new()
	satir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(satir)
	var cizim := Seyir.new()
	cizim.boy = k.YARI
	cizim.zemin = deniz_haritasi
	for ad in rihtim:
		cizim.iskeleler.append(deniz.get_point_position(rihtim[ad]))
	cizim.bas = deniz.get_point_position(rihtim[a.ad])
	cizim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cizim.size_flags_stretch_ratio = 0.95
	cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.add_child(cizim)
	var liste := ui._sutun(satir, "Varış limanı" if secili.is_empty() else secili.ad)
	if secili.is_empty():
		var secenek := []
		for ad in rihtim:
			if ad != a.ad:
				var b := k.yerlesim_bul(ad)
				var t := teklif(a, b, false)
				if not t.is_empty():
					secenek.append([b, t.saat, t.bedel])
		secenek.sort_custom(func(x, y): return x[1] < y[1])
		for s in secenek:
			ui._dugme(liste, "%s · %d sa · %d altın" % [s[0].ad, s[1], s[2]], pencere.bind(ui, a, s[0]))
		ui._dugme(v, "Limana dön", ui.yerlesim_ac.bind(a))
		return
	cizim.rota = yol(a, secili)
	ui._bos_satir(liste, "%d altın · %d günlük erzak" % [k.altin, k.Ikmal.toplam_gun(k.oyuncu())])
	for eskort in [false, true]:
		var t := teklif(a, secili, eskort)
		var ad := "Refakatli kadırga" if eskort else "Yük yelkenlisi"
		var not_ := "Korsan takibine karşı korumalı." if eskort else "%%%d korsan riski. Kaçış 12 saat ve 5 moral kaybettirir." % t.risk
		ui._bos_satir(liste, "%s · %d sa · %d günlük erzak\n%s" % [ad, t.saat, t.azik, not_])
		var neden := engel(a, secili, eskort)
		var dugme := ui._dugme(liste, "Yelken aç · %d altın" % t.bedel, _git.bind(ui, a, secili, eskort))
		dugme.disabled = neden != ""
		if neden != "":
			ui._bos_satir(liste, neden)
	ui._dugme(v, "Diğer limanlar", pencere.bind(ui, a))

func _git(ui: HaritaArayuz, a: Dictionary, b: Dictionary, eskort: bool) -> void:
	var sonuc := yelken_ac(a, b, eskort)
	if sonuc.hata != "":
		ui.kisa_mesaj(sonuc.hata)
		return
	ui._pencere_kapat()
	if ui is SehirArayuz:
		Kampanya.set_meta("limana_varis", b.ad)
		ui.sahne.cik()
	else:
		var h := HaritaSahne.ornek
		h.emri_iptal()
		h.zaman_hizi = 0
		h.takip_et = true
		h.odak = h._v3(Kampanya.oyuncu().konum)
		h._kamera_guncelle()
		h._gorus_sayac = 0.0
		Kampanya.Kesif.guncelle()
		h._sis_guncelle()
		ui.yerlesim_ac(b)
		ui.kisa_mesaj(sonuc.metin, 5.0)
		Kampanya.kaydet()

## Koordinatlar dünya haritasıyla aynı. Rota onaylanana kadar saat ilerlemez.
class Seyir extends Control:
	var zemin: Texture2D
	var boy: Vector2
	var bas: Vector2
	var iskeleler := PackedVector2Array()
	var rota := PackedVector2Array()
	var _yuzde := 0.0

	func _process(dt: float) -> void:
		if not rota.is_empty():
			_yuzde = fposmod(_yuzde + dt * 0.14, 1.0)
			queue_redraw()

	func _draw() -> void:
		var oran := minf(size.x / boy.x, size.y / boy.y) * 0.48
		var orta := size * 0.5
		draw_texture_rect(zemin, Rect2(orta - boy * oran, 2.0 * boy * oran), false)
		for p in iskeleler:
			draw_circle(orta + p * oran, 4.5, Color("17232c"))
			draw_circle(orta + p * oran, 3.0, Color("f6d78c"))
		draw_circle(orta + bas * oran, 5.0, Color("76edb8"))
		if rota.size() < 2:
			return
		var noktalar := PackedVector2Array()
		for p in rota:
			noktalar.append(orta + p * oran)
		draw_polyline(noktalar, Color("f8d784"), 2.3, true)
		draw_circle(noktalar[-1], 5.0, Color("ff9966"))
		var t := (noktalar.size() - 1) * _yuzde
		var i := mini(noktalar.size() - 2, floori(t))
		var m := noktalar[i].lerp(noktalar[i + 1], t - i)
		draw_colored_polygon(PackedVector2Array([m+Vector2(-9,0), m+Vector2(9,0), m+Vector2(6,5), m+Vector2(-5,5)]), Color("542918"))
		draw_line(m, m + Vector2(0,-16), Color("281812"), 2.0)
		draw_colored_polygon(PackedVector2Array([m+Vector2(1,-15), m+Vector2(1,-2), m+Vector2(9,-2)]), Color("fff1c9"))
