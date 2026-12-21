extends Node
## MevsimHava başsız testi: godot --headless --path . res://araclar/mevsim_hava_test.tscn

const MH := preload("res://kod/oyun/mevsim_hava.gd")
const ALANLAR := ["tur", "mevsim", "yogunluk", "gorus", "camur", "ruzgar", "uretim", "iz", "simsek"]

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _sinir(d: Dictionary, ad: String) -> void:
	denetle(d.size() == ALANLAR.size(), ad + " alan sayısı")
	for a in ALANLAR:
		denetle(d.has(a), ad + " alan " + a)
	denetle(MH.TURLER.has(d["tur"]) and MH.MEVSIMLER.has(d["mevsim"]), ad + " kimlik")
	for a in ["yogunluk", "camur", "iz", "simsek"]:
		var v: float = d[a]
		denetle(is_finite(v) and v >= 0.0 and v <= 1.0, ad + " " + a)
	denetle(is_finite(d["gorus"]) and d["gorus"] >= 0.35 and d["gorus"] <= 1.0, ad + " görüş")
	denetle(is_finite(d["ruzgar"]) and d["ruzgar"] >= 0.5 and d["ruzgar"] <= 2.0, ad + " rüzgâr")
	denetle(is_finite(d["uretim"]) and d["uretim"] >= 0.75 and d["uretim"] <= 1.25, ad + " üretim")

func _ready() -> void:
	# Mevsim: 30 günlük bloklar, 120 günlük tekrar.
	denetle(MH.mevsim(0.0) == "ilkbahar" and MH.mevsim(30 * 24.0 - 0.01) == "ilkbahar", "İlkbahar sınırı")
	denetle(MH.mevsim(30 * 24.0) == "yaz" and MH.mevsim(60 * 24.0) == "sonbahar" and MH.mevsim(90 * 24.0) == "kis", "Mevsim sırası")
	denetle(MH.mevsim(120 * 24.0 - 0.01) == "kis" and MH.mevsim(120 * 24.0) == "ilkbahar", "Yıl tekrarı")
	for g in range(0, 600):
		denetle(MH.mevsim(g * 24.0 + 5.0) == MH.MEVSIMLER[(g % 120) / 30], "120 gün döngü")
	for kotu in [NAN, INF, -INF, -1.0, -0.001, 9.0e15, 1.0e300]:
		denetle(MH.mevsim(kotu) == "ilkbahar", "Geçersiz saat mevsim")
		for biyom in MH.BIYOMLAR:
			var d := MH.durum(kotu, biyom)
			_sinir(d, "Geçersiz saat")
			denetle(d["tur"] == "acik" and d["yogunluk"] == 0.0 and d["gorus"] == 1.0 and d["mevsim"] == "ilkbahar", "Geçersiz saat varsayılan")
	for kotu in ["", "yok", "OVA", "ova "]:
		var d := MH.durum(100.0, kotu)
		_sinir(d, "Geçersiz biyom")
		denetle(d["tur"] == "acik" and d["mevsim"] == "ilkbahar" and d["gorus"] == 1.0, "Geçersiz biyom varsayılan")
	denetle(MH.durum(40 * 24.0, "yok")["mevsim"] == "yaz", "Geçersiz biyom mevsimi korur")

	# Ağırlık tablosu: 8 biyom x 4 mevsim x 10 tür, toplam 100.
	denetle(MH.AGIRLIK.size() == 8 and MH.TURLER.size() == 10, "Tablo boyutu")
	for biyom in MH.BIYOMLAR:
		denetle(MH.AGIRLIK[biyom].size() == 4, "4 mevsim " + biyom)
		for m in 4:
			var t := 0
			for v in MH.AGIRLIK[biyom][m]:
				t += int(v)
			denetle(MH.AGIRLIK[biyom][m].size() == 10 and t == 100, "Ağırlık toplamı")

	# Tarama: her biyom için iki yıl, 6 saatlik dilimler.
	var goruldu := {}
	for biyom in MH.BIYOMLAR:
		for dilim in range(0, 2880 * 2 / 6):
			var saat := dilim * 6.0 + 1.5
			var d := MH.durum(saat, biyom)
			_sinir(d, biyom)
			var tur: String = d["tur"]
			goruldu[tur] = true
			denetle(d["mevsim"] == MH.mevsim(saat), "Mevsim tutarlı")
			denetle(tur == "acik" or d["yogunluk"] > 0.0, "Yoğunluk türle uyumlu")
			if tur == "acik":
				denetle(d["yogunluk"] == 0.0 and d["gorus"] == 1.0 and d["camur"] == 0.0 and d["iz"] == 0.0 and d["simsek"] == 0.0, "Açık sakin")
			if tur == "yagmur" or tur == "saganak":
				denetle(d["camur"] > 0.0 and d["iz"] > 0.0, "Yağmur çamur ve iz")
			if tur == "kar" or tur == "tipi":
				denetle(d["iz"] > 0.0 and d["mevsim"] != "yaz", "Kar izi, yazın kar yok")
			if tur == "sis" or tur == "toz":
				denetle(d["gorus"] < 1.0, "Sis/toz görüşü")
			denetle((tur == "firtina") == (d["simsek"] > 0.0), "Şimşek yalnız fırtınada")
			if biyom == "col" or biyom == "volkan":
				denetle(not ["kar", "tipi", "yagmur", "saganak", "firtina"].has(tur), "Çöl/volkan yağışsız")
			if biyom == "kar" and d["mevsim"] != "yaz":
				denetle(tur != "yagmur" and tur != "saganak", "Kar biyomu soğukta yağmursuz")
			# 6 saatlik dilim kararlılığı
			var a := MH.durum(dilim * 6.0, biyom)
			var z := MH.durum(dilim * 6.0 + 5.99, biyom)
			denetle(a["tur"] == z["tur"] and a["yogunluk"] == z["yogunluk"] and a["mevsim"] == z["mevsim"], "6 saat kararlı")
			# Deterministik
			denetle(d == MH.durum(saat, biyom), "Deterministik")
	for tur in MH.TURLER:
		denetle(goruldu.has(tur), "Erişilebilir tür " + tur)

	# Kış: soğuk biyomlarda kar/tipi, yağmur yok; yaz yağış dengeli, karsız.
	for biyom in ["ova", "orman", "dag", "bozkir", "kar"]:
		denetle(MH.AGIRLIK[biyom][3][4] == 0 and MH.AGIRLIK[biyom][3][5] == 0, "Kışın yağmur yok " + biyom)
		denetle(MH.AGIRLIK[biyom][3][6] + MH.AGIRLIK[biyom][3][7] >= 25, "Kışın kar/tipi " + biyom)
	for biyom in ["ova", "orman", "kiyi", "kar", "dag", "bozkir"]:
		var y: Array = MH.AGIRLIK[biyom][1]
		denetle(y[6] == 0 and y[7] == 0, "Yazın kar yok " + biyom)
		if biyom != "kar":
			denetle(absi(y[4] - y[5]) <= 1, "Yaz yağış dengeli " + biyom)
	# Üretim: açıkta mevsim tabanı.
	for m in 4:
		for biyom in MH.BIYOMLAR:
			for dilim in range(m * 120, m * 120 + 120):
				var d := MH.durum(dilim * 6.0, biyom)
				if d["tur"] == "acik":
					denetle(is_equal_approx(d["uretim"], MH.URETIM_MEVSIM[m]), "Açık üretim tabanı")
					break
	# Global RNG'ye dokunmaz.
	seed(12345)
	var onceki := randi()
	seed(12345)
	for i in 200:
		MH.durum(i * 7.3, MH.BIYOMLAR[i % 8])
	denetle(randi() == onceki, "Global RNG korunur")
	# Saf sözlük: dönen sözlüğü değiştirmek sonrakini etkilemez.
	var s1 := MH.durum(500.0, "ova")
	s1["tur"] = "bozuk"
	denetle(MH.durum(500.0, "ova")["tur"] != "bozuk", "Yeni sözlük")
	print("MEVSİM HAVA · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
