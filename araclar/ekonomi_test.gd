extends Node
## godot --headless res://araclar/ekonomi_test.tscn
## Kampanya ekonomisi: sınırlı dinamik fiyat, al-sat arbitrajı, şehirler arası akış, v3 kayıt.
## Yalnız test için ayrılmış, boş bir yuva kullanır. Var olan kayda dokunmaz.
const TEST_YUVASI := 902008
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	if K.kayit_var(TEST_YUVASI):
		printerr("Test yuvası dolu, işlem yapılmadı.")
		get_tree().quit(2)
		return
	K.yuva = TEST_YUVASI
	K.yeni_oyun("tuccar", 2)
	seed(8008)
	for y in K.yerlesimler:
		if K.pazar_var(y):
			K.pazar_hazirla(y)
	_iklim_uretimi()
	_sinirlar()
	_arbitraj()
	_akis()
	_savas_yolu()
	_kararlilik()
	_eski_kayit()
	_kayit()
	_kota()
	K.kayit_sil(TEST_YUVASI)
	denetle(not K.kayit_var(), "Test kaydı silindi")
	print("EKONOMİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sehirler() -> Array:
	return K.yerlesimler.filter(func(t): return t.tur == "sehir")

## Fiyat tabanın 0.6..1.8 katında kalır ve stok arttıkça düşer.
func _sinirlar() -> void:
	var y: Dictionary = _sehirler()[0]
	var eski: Dictionary = y.stok.duplicate()
	for m in K.MALLAR:
		var t := float(K.MALLAR[m][1])
		var onceki := INF
		var tekdüze := true
		for s in [0.0, 1.0, 5.0, 24.0, 60.0, 500.0, 100000.0]:
			y.stok[m] = s
			var f: float = K.fiyat(y, m)
			denetle(f >= t * 0.6 - 0.001 and f <= t * 1.8 + 0.001, "Fiyat sınırı %s stok %d" % [m, s])
			if f > onceki + 0.0001:
				tekdüze = false
			onceki = f
		denetle(tekdüze, "Stok arttıkça fiyat düşer: " + m)
	y.stok = eski

## Hiçbir yetenek/perk düzeyinde aynı pazarda al ve geri sat kâr getirmez.
func _arbitraj() -> void:
	var eski_y: Dictionary = K.yetenek.duplicate()
	var eski_p: Dictionary = K.perk_secim.duplicate(true)
	var o: Dictionary = K.oyuncu()
	var eski_katir := int(o.get("katir", 0))
	o["katir"] = 200
	var durumlar := [[10, {}], [150, {}], [300, {}], [1000, {"ticaret": [0, 0, 0, 0]}]]
	for d in durumlar:
		K.yetenek["ticaret"] = d[0]
		K.perk_secim = d[1].duplicate(true)
		denetle(K.satis_carpani() <= K.alis_carpani() * 0.94 + 0.000001, "Satış çarpanı alıştan düşük (ticaret %d)" % d[0])
		for y in _sehirler():
			for m in K.MALLAR:
				var eski_stok: float = y.stok[m]
				y.stok[m] = maxf(eski_stok, 12.0)
				denetle(K.satis_fiyati(y, m) <= K.alis_fiyati(y, m), "Anlık satış ≤ alış %s/%s" % [y.ad, m])
				K.altin = 100000
				K.yuk(o).erase(m)
				var hata_al: String = K.mal_al(y, m, 5)
				if K.Isler.aranan(y, m):  # 0.81: yerin iş ilanıyla aradığı mal orada satılmaz
					denetle(hata_al != "" and K.altin == 100000, "Aranan mal satılmaz %s/%s" % [y.ad, m])
					y.stok[m] = eski_stok
					continue
				var hata_sat: String = K.mal_sat(y, m, 5)
				denetle(hata_al == "" and hata_sat == "", "Al-sat yapılabildi %s/%s" % [y.ad, m])
				denetle(K.altin < 100000, "Al-geri sat zarar (ticaret %d) %s/%s: %d" % [d[0], y.ad, m, K.altin - 100000])
				denetle(absf(float(y.stok[m]) - maxf(eski_stok, 12.0)) < 0.001, "Al-sat stoku geri getirir")
				y.stok[m] = eski_stok
	K.yetenek = eski_y
	K.perk_secim = eski_p
	o["katir"] = eski_katir
	K.altin = 1000

func _acik_sehir_yolu() -> Array:
	for yol in K.akis_yollari():
		if not yol[2] and K.akis_acik(K.yerlesimler[yol[0]], K.yerlesimler[yol[1]]):
			return yol
	return []

## Komşu şehirler arasında mal ucuzdan pahalıya akar, toplam korunur, fark kapanmaz.
func _akis() -> void:
	var yollar: Array = K.akis_yollari()
	var koy := 0
	var sehir := 0
	for yol in yollar:
		if yol[2]:
			koy += 1
		else:
			sehir += 1
	print("Akış yolları: %d köy→şehir, %d şehir↔şehir" % [koy, sehir])
	denetle(koy > 20 and sehir > 5, "Akış ağı kuruldu")
	denetle(is_same(K.akis_yollari(), yollar), "Akış ağı önbellekte")
	var yol := _acik_sehir_yolu()
	denetle(not yol.is_empty(), "Açık şehir yolu var")
	if yol.is_empty():
		return
	var a: Dictionary = K.yerlesimler[yol[0]]
	var b: Dictionary = K.yerlesimler[yol[1]]
	var ya: Dictionary = a.stok.duplicate()
	var yb: Dictionary = b.stok.duplicate()
	a.stok["tuz"] = 80.0
	b.stok["tuz"] = 0.0
	var toplam_once := _toplam_stok("tuz")
	var fark_once: float = K.fiyat(b, "tuz") - K.fiyat(a, "tuz")
	K.ticaret_akisi()
	denetle(float(a.stok["tuz"]) < 80.0 and float(b.stok["tuz"]) > 0.0, "Ucuzdan pahalıya akış")
	var bi: int = K.yerlesimler.find(b)
	var kapi: int = K.akis_yollari().filter(func(x): return bi in [x[0], x[1]]).size()
	denetle(float(b.stok["tuz"]) <= K.AKIS_AZAMI * kapi + 0.001, "Günlük akış yol başına sınırlı")
	denetle(absf(_toplam_stok("tuz") - toplam_once) < 0.001, "Akışta toplam stok korunur")
	var fark_sonra: float = K.fiyat(b, "tuz") - K.fiyat(a, "tuz")
	denetle(fark_sonra < fark_once and fark_sonra > 0.0, "Fiyat farkı yumuşar ama kapanmaz")
	denetle(K.son_akis.birim > 0.0 and K.son_akis.yol == yollar.size(), "Akış özeti")
	a.stok = ya
	b.stok = yb
	# Köy yalnız kendi ürününü ve yalnız şehre gönderir
	for kyol in yollar:
		if not kyol[2]:
			continue
		var k: Dictionary = K.yerlesimler[kyol[0]]
		var s: Dictionary = K.yerlesimler[kyol[1]]
		denetle(k.tur == "koy" and s.tur == "sehir", "Köy yolu şehre")
		if not K.akis_acik(k, s):
			continue
		var m: String = k.uretim[0]
		var ks: Dictionary = k.stok.duplicate()
		var ss: Dictionary = s.stok.duplicate()
		k.stok[m] = 40.0
		s.stok[m] = 0.0
		var yabanci := ""
		for x in K.MALLAR:
			if not k.uretim.has(x):
				yabanci = x
				break
		k.stok[yabanci] = 50.0
		s.stok[yabanci] = 0.0
		var y_once: float = k.stok[yabanci]
		K.ticaret_akisi()
		denetle(float(k.stok[m]) < 40.0, "Köy ürününü şehre gönderir")
		denetle(is_equal_approx(float(k.stok[yabanci]), y_once), "Köy başka malı göndermez")
		s.stok[m] = 200.0
		var k_once: float = k.stok[m]
		K.ticaret_akisi()
		denetle(float(k.stok[m]) <= k_once + 0.001, "Şehirden köye akış yok")
		k.stok = ks
		s.stok = ss
		break

func _toplam_stok(m: String) -> float:
	var t := 0.0
	for y in K.yerlesimler:
		if y.has("stok"):
			t += float(y.stok.get(m, 0.0))
	return t

## Savaştaki krallıklar arasında yol kapanır.
func _savas_yolu() -> void:
	var yol: Array = []
	for x in K.akis_yollari():
		var a: Dictionary = K.yerlesimler[x[0]]
		var b: Dictionary = K.yerlesimler[x[1]]
		if not x[2] and int(a.krallik) != int(b.krallik) and int(a.krallik) >= 0 and int(b.krallik) >= 0:
			yol = x
			break
	if yol.is_empty():
		print("Farklı krallık şehirleri arasında yol yok, savaş testi atlandı.")
		return
	var a: Dictionary = K.yerlesimler[yol[0]]
	var b: Dictionary = K.yerlesimler[yol[1]]
	var eski_savas: Array = K.savaslar.duplicate(true)
	if not K.savasta(int(a.krallik), int(b.krallik)):
		K.savaslar.append([int(a.krallik), int(b.krallik), 1, 0, 0])
	denetle(not K.akis_acik(a, b), "Savaşta yol kapalı")
	var ya: Dictionary = a.stok.duplicate()
	var yb: Dictionary = b.stok.duplicate()
	a.stok["demir"] = 80.0
	b.stok["demir"] = 0.0
	K.ticaret_akisi()
	denetle(is_equal_approx(float(b.stok["demir"]), 0.0) or _baska_yoldan(b), "Savaşta mal geçmez")
	denetle(K.son_akis.kapali >= 1, "Kapalı yol sayılır")
	a.stok = ya
	b.stok = yb
	K.savaslar = eski_savas
	if not K.savasta(int(a.krallik), int(b.krallik)):
		denetle(K.akis_acik(a, b), "Barışta yol açılır")

## Hedefe başka bir açık yoldan gelen mal savaş testini bozmasın.
func _baska_yoldan(b: Dictionary) -> bool:
	var i: int = K.yerlesimler.find(b)
	for x in K.akis_yollari():
		if (x[0] == i or x[1] == i) and K.akis_acik(K.yerlesimler[x[0]], K.yerlesimler[x[1]]):
			return true
	return false

## Uzun süre stoklar sonlu, eksi olmayan ve fiyatlar sınırda kalır; gün maliyeti düşük.
func _kararlilik() -> void:
	var t0 := Time.get_ticks_usec()
	var gun := 120
	for i in gun:
		K._pazar_gunu()
	var sure := float(Time.get_ticks_usec() - t0) / 1000.0 / gun
	print("Pazar günü ortalama %.2f ms (akış dahil, %d yol)" % [sure, K.akis_yollari().size()])
	denetle(sure < 25.0, "Pazar günü hızlı (%.2f ms)" % sure)
	var saglam := true
	for y in K.yerlesimler:
		if not y.has("stok"):
			continue
		for m in K.MALLAR:
			var s := float(y.stok[m])
			var f: float = K.fiyat(y, m)
			var t := float(K.MALLAR[m][1])
			# Geçici talep primi yalnız o şehirde aranan mala uygulanır.
			var prim: float = K.Ticaret.talep_carpani(y, m)
			if not is_finite(s) or not is_finite(f) or s < 0.0 or s > 10000.0 or f < t * 0.6 - 0.001 or f > t * 1.8 * prim + 0.001:
				saglam = false
	denetle(saglam, "120 gün sonra stok ve fiyatlar sağlam")
	# Akış sürekli fiyat farkı bırakır: şehirler arası ticaret hâlâ anlamlı
	var en_fark := 0.0
	var ss := _sehirler()
	for m in K.MALLAR:
		var lo := INF
		var hi := -INF
		for y in ss:
			var f: float = K.fiyat(y, m) / float(K.MALLAR[m][1])
			lo = minf(lo, f)
			hi = maxf(hi, f)
		en_fark = maxf(en_fark, hi - lo)
	print("Şehirler arası en büyük fiyat oranı farkı: %.2f" % en_fark)
	denetle(en_fark > 0.3, "Şehirler arası ticaret fırsatı sürer")

## Eski v3 kaydı: eksik mal, bozuk değer, üretim listesi yok, oyuncu krallığı şehri.
func _eski_kayit() -> void:
	var y: Dictionary = _sehirler()[1]
	var eski: Dictionary = y.duplicate(true)
	y.stok.erase("ipek")
	y.stok["tuz"] = NAN
	y.erase("uretim")
	K.pazar_hazirla(y)
	denetle(y.get("uretim") is Array and not y.uretim.is_empty(), "Üretim listesi yeniden kuruldu")
	denetle(y.stok.size() == K.MALLAR.size() - 1, "Eski stoklar korunur")
	denetle(K.fiyat(y, "ipek") > 0.0 and K.alis_fiyati(y, "tuz") > 0, "Eksik/bozuk stokta fiyat")
	denetle(not K.alinabilir(y, "ipek"), "Eksik mal alınamaz")
	K.ticaret_akisi()
	denetle(not is_nan(float(y.stok.get("tuz", 0.0))), "Akış bozuk stoğu düzeltir")
	var yeni := {"ad": "Deneme Hisarı", "tur": "sehir", "krallik": 8, "konum": y.konum}
	K.pazar_hazirla(yeni)
	denetle(yeni.has("stok") and yeni.uretim.size() >= 2, "Oyuncu krallığı şehrinde pazar")
	var i: int = K.yerlesimler.find(y)
	K.yerlesimler[i] = eski

func _kayit() -> void:
	var y: Dictionary = _sehirler()[0]
	y.stok["kumas"] = 17.25
	denetle(K.kaydet(), "Kayıt")
	var d: Dictionary = K._oku(K.yuva_yolu(TEST_YUVASI))
	denetle(d.get("surum") == 3, "Kayıt sürümü 3")
	denetle(not d.has("son_akis") and not d.has("_akis_yollari"), "Akış verisi kayda girmez")
	var yol_once: int = K.akis_yollari().size()
	denetle(K.yukle(TEST_YUVASI), "Yükleme")
	var y2: Dictionary = _sehirler()[0]
	denetle(is_equal_approx(float(y2.stok["kumas"]), 17.25), "Stok kayıtta korunur")
	denetle(K.akis_yollari().size() == yol_once, "Yüklemeden sonra akış ağı yeniden kurulur")
	K.ticaret_akisi()
	denetle(K.son_akis.yol == yol_once, "Yüklenen oyunda akış çalışır")

func _kota() -> void:
	var eski: Array = K.yerlesimler
	K.yerlesimler = []
	for i in 4:
		var y := {"ad":"Kent%d" % i, "tur":"sehir", "konum":Vector2(i * 10,0), "krallik":0}
		K.pazar_hazirla(y)
		y.stok["tuz"] = 20.0 if i == 0 else 0.0
		K.yerlesimler.append(y)
	K.ticaret_akisi()
	denetle(is_equal_approx(K.yerlesimler[0].stok.tuz, 18.0), "Üç yol tek günlük kotayı paylaşır")
	denetle(is_equal_approx(_toplam_stok("tuz"), 20.0), "Kotalı taşımada mal korunur")
	K.yerlesimler[1].stok = null
	K._pazar_gunu()
	denetle(K.yerlesimler[1].stok is Dictionary, "Bozuk pazar günlük yenilenir")
	K.yerlesimler = eski

## Üretici pazarın gerçek günlük ikmali, mevsim profiliyle değişir.
func _iklim_uretimi() -> void:
	var onceki := K.yerlesimler
	var saat_once: float = K.saat
	var y: Dictionary = _sehirler()[0].duplicate(true)
	K.yerlesimler = [y]
	var mal: String = y.uretim[0]
	for saat in [45.0 * 24, 105.0 * 24]:
		K.saat = saat
		y.stok[mal] = 0.0
		var p: Vector2 = y.konum
		var hava := K.HavaProfili.durum(saat, K.biyom(p.x, p.y))
		var beklenen: float = K._stok_hedefi(y, mal) * hava.uretim * 0.12
		K._pazar_gunu()
		denetle(is_equal_approx(y.stok[mal], beklenen), "Mevsimlik gerçek pazar ikmali")
	K.saat = saat_once
	K.yerlesimler = onceki
