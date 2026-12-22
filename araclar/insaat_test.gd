extends Node
## godot --headless res://araclar/insaat_test.tscn
## OC-0015 · Şehir inşaatı: teklif bedelleri, gün ilerlemesi, tek proje, en fazla 3 seviye,
## yalnız şehir, girdinin değişmemesi, hatalı/eski kayıtlar ve hız.
## Kampanya kurulmaz, kayıt yazılmaz.
const Insaat := preload("res://kod/kampanya/insaat.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_teklif()
	_ilerleme()
	_tam_dongu()
	_saflik()
	_eski_kayit()
	_bozuk_proje()
	_performans()
	print("İNŞAAT · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sehir(binalar = null, insaat = null) -> Dictionary:
	if binalar == null:
		binalar = {"pazar": 0, "ambar": 0, "kisla": 0}
	if insaat == null:
		insaat = {}
	return {"ad": "Deneme", "tur": "sehir", "krallik": 0, "binalar": binalar, "insaat": insaat}

func _alanlar_tamam(t: Dictionary) -> bool:
	return t.size() == 4 and t.get("ad") is String and t.get("altin") is int \
		and t.get("gun") is int and t.get("hata") is String

func _ilerlet_bicimi(r: Dictionary) -> bool:
	if r.size() != 3 or not r.get("binalar") is Dictionary or not r.get("insaat") is Dictionary \
			or not r.get("tamamlanan") is String:
		return false
	var b: Dictionary = r.binalar
	if b.size() != 3:
		return false
	for t in ["pazar", "ambar", "kisla"]:
		if not b.get(t) is int or b[t] < 0 or b[t] > 3:
			return false
	var p: Dictionary = r.insaat
	return p.is_empty() or (p.size() == 2 and p.get("tur") is String and p.get("kalan") is int and p.kalan >= 1)

func _teklif() -> void:
	for tur in Insaat.TURLER:
		var onceki := 0
		for sv in 3:
			var b := {"pazar": 0, "ambar": 0, "kisla": 0}
			b[tur] = sv
			var t: Dictionary = Insaat.teklif(_sehir(b), tur)
			denetle(_alanlar_tamam(t), "Teklif alanları %s/%d" % [tur, sv])
			denetle(t.hata == "" and t.altin > 0 and t.gun > 0 and t.ad != "", "Geçerli teklif %s/%d" % [tur, sv])
			denetle(t.altin > onceki, "Seviye arttıkça bedel artar %s" % tur)
			onceki = t.altin
		var b3 := {"pazar": 3, "ambar": 3, "kisla": 3, tur: 3}
		var t3: Dictionary = Insaat.teklif(_sehir(b3), tur)
		denetle(_alanlar_tamam(t3) and t3.hata != "" and t3.altin == 0 and t3.gun == 0, "3. seviyeden sonra teklif yok " + tur)
	var bilinmeyen: Dictionary = Insaat.teklif(_sehir(), "kule")
	denetle(_alanlar_tamam(bilinmeyen) and bilinmeyen.hata != "" and bilinmeyen.altin == 0, "Bilinmeyen bina")
	for tur in ["kale", "koy", "", null]:
		var y := _sehir()
		y.tur = tur
		var t: Dictionary = Insaat.teklif(y, "pazar")
		denetle(_alanlar_tamam(t) and t.hata != "" and t.gun == 0, "Şehir dışı teklif yok: %s" % [tur])
	var sure: Dictionary = Insaat.teklif(_sehir({}, {"tur": "ambar", "kalan": 2}), "pazar")
	denetle(sure.hata != "" and sure.altin == 0, "Tek proje: süren inşaatta yeni teklif yok")
	var ayni: Dictionary = Insaat.teklif(_sehir({}, {"tur": "pazar", "kalan": 2}), "pazar")
	denetle(ayni.hata != "", "Aynı binanın ikinci projesi yok")
	denetle(Insaat.teklif({}, "pazar").hata != "", "Boş sözlük")

func _ilerleme() -> void:
	var y := _sehir({"pazar": 1, "ambar": 0, "kisla": 2}, {"tur": "ambar", "kalan": 3})
	var r: Dictionary = Insaat.ilerlet(y)
	denetle(_ilerlet_bicimi(r), "İlerleme biçimi")
	denetle(r.insaat == {"tur": "ambar", "kalan": 2} and r.tamamlanan == "", "Bir gün ilerler")
	denetle(r.binalar == {"pazar": 1, "ambar": 0, "kisla": 2}, "Seviyeler korunur")
	y.insaat = {"tur": "ambar", "kalan": 1}
	r = Insaat.ilerlet(y)
	denetle(r.insaat.is_empty() and r.tamamlanan == "ambar" and r.binalar.ambar == 1, "Son gün bina biter")
	denetle(r.binalar.pazar == 1 and r.binalar.kisla == 2, "Diğer binalar aynı")
	r = Insaat.ilerlet(_sehir())
	denetle(_ilerlet_bicimi(r) and r.insaat.is_empty() and r.tamamlanan == "", "Projesiz gün boş geçer")
	var kale := _sehir({}, {"tur": "pazar", "kalan": 1})
	kale.tur = "kale"
	r = Insaat.ilerlet(kale)
	denetle(_ilerlet_bicimi(r) and r.tamamlanan == "" and r.binalar.pazar == 0, "Kalede inşaat ilerlemez")

## Teklif → proje → günler → seviye; üçüncü seviyeden sonra durur.
func _tam_dongu() -> void:
	var y := _sehir()
	var gun_toplam := 0
	for sv in 4:
		var t: Dictionary = Insaat.teklif(y, "kisla")
		if sv == 3:
			denetle(t.hata != "", "Kışla 3'te durur")
			break
		denetle(t.hata == "", "Kışla teklifi %d" % sv)
		y.insaat = {"tur": "kisla", "kalan": t.gun}
		var gun := 0
		while true:
			var r: Dictionary = Insaat.ilerlet(y)
			gun += 1
			y.binalar = r.binalar
			y.insaat = r.insaat
			if r.tamamlanan != "" or gun > 50:
				break
		denetle(gun == t.gun, "Proje tam %d günde biter (%d)" % [t.gun, gun])
		denetle(y.binalar.kisla == sv + 1, "Kışla seviyesi %d" % (sv + 1))
		gun_toplam += gun
	denetle(gun_toplam == 22, "Kışla toplam süre 22 gün (%d)" % gun_toplam)

## Girdi sözlüğü ve iç sözlükleri değişmez, dönen sözlükler girdiyle paylaşılmaz.
func _saflik() -> void:
	var durumlar := [
		_sehir({"pazar": 2, "ambar": 1, "kisla": 0}, {"tur": "pazar", "kalan": 1}),
		_sehir({"pazar": 2, "ambar": 1, "kisla": 0}, {"tur": "ambar", "kalan": 4}),
		_sehir({"pazar": "x", "fazla": 9}, {"tur": "kule", "kalan": NAN}),
		{"tur": "sehir"},
	]
	for y in durumlar:
		var once := var_to_str(y)
		Insaat.teklif(y, "pazar")
		var r: Dictionary = Insaat.ilerlet(y)
		denetle(var_to_str(y) == once, "Girdi değişmedi: " + once)
		if y.get("binalar") is Dictionary:
			denetle(not is_same(r.binalar, y.binalar), "Binalar yeni sözlük")
			r.binalar["pazar"] = 99
			denetle(var_to_str(y) == once, "Dönen sözlük girdiyi bozmaz")
		if y.get("insaat") is Dictionary:
			denetle(not is_same(r.insaat, y.insaat), "İnşaat yeni sözlük")
		var r2: Dictionary = Insaat.ilerlet(y)
		var r3: Dictionary = Insaat.ilerlet(y)
		denetle(var_to_str(r2) == var_to_str(r3), "Deterministik")

## Eski/hatalı kayıtlar: alan yok, yanlış tip, NaN, aralık dışı, float sayı.
func _eski_kayit() -> void:
	var eski := {"ad": "Eski", "tur": "sehir", "krallik": 1}
	var r: Dictionary = Insaat.ilerlet(eski)
	denetle(_ilerlet_bicimi(r) and r.binalar == {"pazar": 0, "ambar": 0, "kisla": 0}, "binalar/insaat alanı yok → 0, boş")
	denetle(Insaat.teklif(eski, "ambar").altin == Insaat.BINALAR.ambar[1][0], "Eski kayıtta ilk seviye teklifi")
	var kayitlar := [
		[{"pazar": 1}, {"pazar": 1, "ambar": 0, "kisla": 0}],
		[{"pazar": 2.0, "ambar": 1.7, "kisla": 0}, {"pazar": 2, "ambar": 1, "kisla": 0}],
		[{"pazar": -4, "ambar": 9, "kisla": NAN}, {"pazar": 0, "ambar": 3, "kisla": 0}],
		[{"pazar": "2", "ambar": null, "kisla": [1]}, {"pazar": 0, "ambar": 0, "kisla": 0}],
		[{"pazar": INF, "ambar": -INF, "kisla": 1e30}, {"pazar": 0, "ambar": 0, "kisla": 3}],
		[{"kule": 2, "pazar": 1}, {"pazar": 1, "ambar": 0, "kisla": 0}],
		[[1, 2, 3], {"pazar": 0, "ambar": 0, "kisla": 0}],
		[null, {"pazar": 0, "ambar": 0, "kisla": 0}],
		["bozuk", {"pazar": 0, "ambar": 0, "kisla": 0}],
	]
	for k in kayitlar:
		var y := _sehir(k[0])
		r = Insaat.ilerlet(y)
		denetle(_ilerlet_bicimi(r) and r.binalar == k[1], "Bozuk binalar %s → %s (%s)" % [var_to_str(k[0]), k[1], r.binalar])
	var aralik: Dictionary = Insaat.teklif(_sehir({"pazar": 7}), "pazar")
	denetle(aralik.hata != "", "Aralık dışı seviye 3 sayılır")
	var eksi: Dictionary = Insaat.teklif(_sehir({"ambar": -2}), "ambar")
	denetle(eksi.hata == "" and eksi.altin == Insaat.BINALAR.ambar[1][0], "Eksi seviye 0 sayılır")

func _bozuk_proje() -> void:
	var bos := {"pazar": 0, "ambar": 0, "kisla": 0}
	# Proje düşer: tür yok/bilinmiyor/yanlış tip, sözlük değil
	for p in [{"kalan": 2}, {"tur": "kule", "kalan": 2}, {"tur": 5, "kalan": 2}, [1], "pazar", null, {"tur": null}]:
		var y := _sehir(bos.duplicate(), p)
		var r: Dictionary = Insaat.ilerlet(y)
		denetle(_ilerlet_bicimi(r) and r.insaat.is_empty() and r.tamamlanan == "", "Bozuk proje düşer: %s" % var_to_str(p))
		denetle(Insaat.teklif(y, "pazar").hata == "", "Bozuk proje yeni inşaatı engellemez: %s" % var_to_str(p))
	# En üst seviyedeki binanın projesi düşer, seviye 4 olmaz
	var r3: Dictionary = Insaat.ilerlet(_sehir({"pazar": 3}, {"tur": "pazar", "kalan": 1}))
	denetle(r3.binalar.pazar == 3 and r3.tamamlanan == "" and r3.insaat.is_empty(), "Seviye 3'ü aşmaz")
	# kalan bozuksa süre baştan, çok büyükse süreye, 0/eksi ise ertesi gün biter
	var sure: int = Insaat.BINALAR.pazar[2][0]
	var durumlar := [
		[NAN, sure - 1], ["3", sure - 1], [null, sure - 1], [1e30, sure - 1], [9999, sure - 1],
		[2.9, 1], [0, 0], [-5, 0], [-INF, sure - 1],
	]
	for d in durumlar:
		var p := {"tur": "pazar"}
		if typeof(d[0]) != TYPE_NIL:
			p["kalan"] = d[0]
		var r: Dictionary = Insaat.ilerlet(_sehir(bos.duplicate(), p))
		denetle(_ilerlet_bicimi(r), "Bozuk kalan biçim %s" % var_to_str(d[0]))
		if d[1] == 0:
			denetle(r.tamamlanan == "pazar" and r.binalar.pazar == 1, "kalan %s → hemen biter" % var_to_str(d[0]))
		else:
			denetle(r.insaat.get("kalan") == d[1], "kalan %s → %d (%s)" % [var_to_str(d[0]), d[1], r.insaat])
	# Bozuk proje varken süren inşaat sayılır mı: geçerli tür + bozuk kalan → sayılır
	denetle(Insaat.teklif(_sehir(bos.duplicate(), {"tur": "ambar", "kalan": NAN}), "pazar").hata != "", "Geçerli türlü proje sürer")

## 300 şehir × 365 gün mobilde hafif kalmalı.
func _performans() -> void:
	var sehirler: Array = []
	for i in 300:
		sehirler.append(_sehir({"pazar": i % 3, "ambar": 0, "kisla": 1}, {"tur": "ambar", "kalan": 5}))
	var t0 := Time.get_ticks_usec()
	for g in 365:
		for y in sehirler:
			var r: Dictionary = Insaat.ilerlet(y)
			y.binalar = r.binalar
			y.insaat = r.insaat
			if r.insaat.is_empty():
				var t: Dictionary = Insaat.teklif(y, Insaat.TEMEL[g % 3])
				if t.hata == "":
					y.insaat = {"tur": Insaat.TEMEL[g % 3], "kalan": t.gun}
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 365.0
	print("İnşaat günü (300 şehir) ortalama %.3f ms" % ms)
	denetle(ms < 5.0, "İnşaat günü hızlı (%.3f ms)" % ms)
	var hepsi_uc := true
	for y in sehirler:
		for t in Insaat.TEMEL:
			hepsi_uc = hepsi_uc and y.binalar[t] == 3
	denetle(hepsi_uc, "Bir yılda tüm binalar 3. seviyeye ulaşır ve durur")
