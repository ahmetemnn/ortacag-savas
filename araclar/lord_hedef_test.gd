extends Node
## godot --headless res://araclar/lord_hedef_test.tscn
## OC-0014 · Serbest lord kuşatma hedefi: güvenlik, emirler, güç, mesafe, ortak kuşatma,
## savunucular, hedef değeri, savaş yorgunluğu, tutarlılık ve saflık.
## Gerçek kampanya kurulur, kayıt yazılmaz (hemen_kaydet = false, ayrı yuva).
const LordHedef := preload("res://kod/kampanya/lord_hedef.gd")
const YUVA := 902026
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", -1, false)
	_eski_kosullar()
	_saflik_ve_tutarlilik()
	_emirler()
	var yedek := [K.yerlesimler, K.ordular, K.savaslar]
	K._atlas_sec(false)  # aşağıdaki yapay dünyada eski 55 birim kuralı
	_guc_ve_mesafe()
	_ortak_kusatma()
	_savunucular()
	_hedef_degeri()
	_savas_durumu()
	K.yerlesimler = yedek[0]
	K.ordular = yedek[1]
	K.savaslar = yedek[2]
	K._atlas_sec(true)
	K.izgara_hazirla()
	_performans()
	K.aktif = false
	denetle(not K.kayit_var(YUVA), "Kayıt yazılmadı")
	print("LORD HEDEF · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

## Eski harita._kusatma_hedefi (karşılaştırma için birebir kopya).
func _eski(d: Dictionary) -> Dictionary:
	if d["tur"] != "lord" or Kampanya.toplam(d["birlik"]) < 30:
		return {}
	var g: float = K.guc(d)
	for y in K.yerlesimler:
		if y["tur"] == "koy" or not K.savasta(d["krallik"], y["krallik"]):
			continue
		if (y["konum"] as Vector2).distance_to(d["konum"]) > 300.0 or K.sefer.mesafe(d.konum, y.konum, false) > 300.0:
			continue
		if K.guc(K.garnizon_ordusu(y)) * K.SUR_CARPANI * 1.3 < g:
			return y
	return {}

func _lordlar() -> Array:
	return K.ordular.filter(func(o): return o["tur"] == "lord")

## Gerçek kampanyada her lord, farklı güçlerle: sonuç eski güvenlik koşullarını sağlar.
func _eski_kosullar() -> void:
	var lordlar := _lordlar()
	denetle(lordlar.size() == K.KRALLIKLAR.size() * DunyaKatalogu.LORD_HEDEF, "Kampanyada lordlar kuruldu")
	var bulunan := 0
	for carpan in [1, 3, 8]:
		for d in lordlar:
			var eski_birlik: Dictionary = d["birlik"].duplicate()
			for t in d["birlik"]:
				d["birlik"][t] = int(d["birlik"][t]) * carpan
			var y := LordHedef.sec(d)
			var e := _eski(d)
			if y.is_empty():
				d["birlik"] = eski_birlik
				continue
			bulunan += 1
			denetle(K.yerlesimler.has(y), "Sonuç gerçek yerleşim (%s)" % d["ad"])
			denetle(y["tur"] != "koy", "Köy kuşatılmaz (%s)" % d["ad"])
			denetle(K.savasta(d["krallik"], y["krallik"]), "Yalnız savaştaki krallık (%s)" % d["ad"])
			denetle(K.Sefer.uzunluk(d.konum, K.yol_bul(d.konum, y.konum)) <= 300.0, "Menzil (%s)" % d["ad"])
			denetle(K.guc(K.garnizon_ordusu(y)) * K.SUR_CARPANI * 1.3 < K.guc(d), "Güç güvenliği (%s)" % d["ad"])
			denetle(not e.is_empty(), "Eski seçimde de aday var (%s)" % d["ad"])
			d["birlik"] = eski_birlik
	denetle(bulunan > 0, "Güçlenen lordlar hedef buldu (%d)" % bulunan)
	# Eski seçim bulup yenisinin bulmaması yalnız savunucu/ortak kuşatma ile olabilir
	for d in lordlar:
		var y := LordHedef.sec(d)
		var e := _eski(d)
		if y.is_empty() and not e.is_empty():
			var savunucu := K.ordular.any(func(o): return o["tur"] == "lord" and o["krallik"] == e["krallik"] \
				and (o["konum"] as Vector2).distance_to(e["konum"]) <= LordHedef.YARDIM_MESAFE)
			denetle(savunucu or K.ordular.any(func(o): return o.get("durum", "") == "kusat"), "Fark yalnız savunucudan (%s)" % d["ad"])
		if e.is_empty():
			denetle(y.is_empty(), "Eski koşullar sağlanmazsa hedef yok (%s)" % d["ad"])

func _anlik() -> String:
	return var_to_str([K.yerlesimler, K.ordular, K.savaslar, K.saat, K.sonraki_id])

func _saflik_ve_tutarlilik() -> void:
	# Garnizon ve refah alanları eksik yerleşimlerde de veri değişmemeli
	for y in K.yerlesimler:
		y.erase("garnizon")
		y.erase("refah")
	var lordlar := _lordlar()
	for d in lordlar:
		d["birlik"]["piyade"] += 150
	var once := _anlik()
	var sonuclar := []
	for d in lordlar:
		sonuclar.append(LordHedef.sec(d))
	denetle(_anlik() == once, "Kampanya verisi değişmedi")
	denetle(not K.yerlesimler.any(func(y): return y.has("garnizon") or y.has("refah")), "Eksik alanlar eklenmedi")
	for i in lordlar.size():
		denetle(LordHedef.sec(lordlar[i]) == sonuclar[i], "Tekrar aynı sonuç (%s)" % lordlar[i]["ad"])
	# Ordu ve yerleşim sırası sonucu değiştirmez
	var ordu_sira: Array = K.ordular.duplicate()
	var yer_sira: Array = K.yerlesimler.duplicate()
	K.ordular.reverse()
	K.yerlesimler.reverse()
	for i in lordlar.size():
		denetle(LordHedef.sec(lordlar[i]) == sonuclar[i], "Sıradan bağımsız (%s)" % lordlar[i]["ad"])
	K.ordular = ordu_sira
	K.yerlesimler = yer_sira
	# Rastgele tohum sonucu etkilemez
	seed(1)
	var a := LordHedef.sec(lordlar[0])
	seed(99)
	denetle(LordHedef.sec(lordlar[0]) == a, "Rastgelelik yok")
	# Kademe alanlı ordu kopyada eşitlenir
	var kd: Dictionary = lordlar[0].duplicate(true)
	kd["kademe"] = {"piyade": [0, 0, 0]}
	var kd_once := var_to_str(kd)
	LordHedef.sec(kd)
	denetle(var_to_str(kd) == kd_once, "Kademe alanlı lord değişmedi")
	for d in lordlar:
		d["birlik"]["piyade"] -= 150

func _emirler() -> void:
	var d := {}
	for l in _lordlar():
		var g: Dictionary = l.duplicate(true)
		g["birlik"]["piyade"] += 400
		if not _eski(g).is_empty():
			d = g
			break
	denetle(not d.is_empty(), "Güçlenince hedefi olan lord var")
	d["emir"] = "serbest"
	var harita := HaritaSahne.new()
	harita.K = K
	var serbest := harita._kusatma_hedefi(d)
	d.esir = true
	denetle(harita._kusatma_hedefi(d).is_empty(), "Esir lord hedef seçmez")
	d.erase("esir")
	denetle(not serbest.is_empty(), "Güçlü serbest lord hedef bulur")
	for emir in ["takip", "koru:" + String(K.yerlesimler[0]["ad"]), "kusat:" + String(serbest.get("ad", "x")), "bilinmeyen"]:
		d["emir"] = emir
		denetle(harita._kusatma_hedefi(d).is_empty(), "Oyuncu emri korunur: %s" % emir)
	harita.free()
	d.erase("emir")
	denetle(LordHedef.sec(d) == serbest, "Emir alanı yoksa serbest")
	d["durum"] = "yenik"
	denetle(LordHedef.sec(d).is_empty(), "Yenik lord seçmez")
	d["durum"] = "bekle"
	for tur in ["haydut", "kervan", "oyuncu"]:
		var o := d.duplicate(true)
		o["tur"] = tur
		denetle(LordHedef.sec(o).is_empty(), "Lord olmayan seçmez: %s" % tur)
	var zayif := d.duplicate(true)
	zayif["birlik"] = {"piyade": 29, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	denetle(LordHedef.sec(zayif).is_empty(), "30 askerden az")
	denetle(LordHedef.sec({}).is_empty(), "Boş sözlük çökmez")

# ---------------------------------------------------------------- denetimli dünya

func _yer(ad: String, tur: String, k: int, p: Vector2, gz := 5) -> Dictionary:
	var taban: float = LordHedef.REFAH_TABAN.get(tur, 380.0)
	return {"ad": ad, "tur": tur, "krallik": k, "konum": p, "sahip": "x", "refah": taban,
		"garnizon": {"piyade": gz, "okcu": 0, "suvari": 0, "atli_okcu": 0}}

func _lord(id: int, k: int, p: Vector2, piyade: int, durum := "bekle", hedef := "") -> Dictionary:
	return {"id": id, "ad": "Lord%d" % id, "tur": "lord", "krallik": k, "konum": p, "hedef": p,
		"yol": PackedVector2Array(), "birlik": {"piyade": piyade, "okcu": 0, "suvari": 0, "atli_okcu": 0},
		"durum": durum, "bekle": 0.0, "takip": -1, "kacis": 0.0, "dirilis": 0.0, "lord_no": 0, "hedef_yer": hedef}

func _dunya(yerler: Array, ordular: Array, savaslar: Array) -> void:
	K.yerlesimler = yerler
	K.ordular = ordular
	K.savaslar = savaslar

func _guc_ve_mesafe() -> void:
	var d := _lord(1, 0, Vector2.ZERO, 30)
	var yakin := _yer("Yakın", "kale", 7, Vector2(10, 0), 500)
	var uzak := _yer("Uzak", "kale", 7, Vector2(40, 0), 500)
	var koy := _yer("Köy", "koy", 7, Vector2(3, 0), 0)
	var dost := _yer("Barışçı", "sehir", 3, Vector2(5, 0), 1)
	var ote := _yer("Öte", "sehir", 7, Vector2(0, 56), 1)
	_dunya([uzak, yakin, koy, dost, ote], [d], [[0, 7, 1, 0, 0]])
	denetle(LordHedef.sec(d).is_empty(), "Güçlü garnizonlar, köy, barıştaki şehir ve menzil dışı → hedef yok")
	yakin["garnizon"]["piyade"] = 18
	uzak["garnizon"]["piyade"] = 18
	var esik: float = K.guc(K.garnizon_ordusu(yakin)) * K.SUR_CARPANI * LordHedef.GUVENLIK
	denetle(K.guc(d) <= esik and LordHedef.sec(d).is_empty(), "Yetersiz güç → hedef yok")
	d["birlik"]["piyade"] = 200
	denetle(LordHedef.sec(d) == yakin, "Eş değerde yakın olan seçilir")
	d["konum"] = Vector2(0, 50)
	denetle(LordHedef.sec(d) == ote, "Konum değişince yeni en iyi hedef")
	d["konum"] = Vector2(-100, 0)
	denetle(LordHedef.sec(d).is_empty(), "Menzil dışında hedef yok")
	d["konum"] = Vector2(25, 0)
	denetle(LordHedef.sec(d) == uzak, "Eşitlikte ad sırası (Uzak < Yakın)")
	K.yerlesimler.reverse()
	denetle(LordHedef.sec(d) == uzak, "Eşitlik sıradan bağımsız")
	uzak["garnizon"]["piyade"] = 500
	denetle(LordHedef.sec(d) == yakin, "Güçlü garnizon atlanır")

func _ortak_kusatma() -> void:
	var d := _lord(1, 0, Vector2.ZERO, 200)
	var a := _yer("Aday", "sehir", 7, Vector2(10, 0), 10)
	var b := _yer("Bakir", "sehir", 7, Vector2(-14, 0), 10)
	_dunya([a, b], [d], [[0, 7, 1, 0, 0]])
	denetle(LordHedef.sec(d) == a, "Ortak kuşatma yokken yakın şehir")
	var es := _lord(2, 0, Vector2(9, 5), 15, "kusat", "Aday")  # zayıf müttefik: ceza
	K.ordular.append(es)
	denetle(LordHedef.sec(d) == b, "Müttefik kuşatan hedef cezalanır")
	es["birlik"]["piyade"] = 300  # tek başına alabilir: atlanır
	K.yerlesimler.erase(b)
	denetle(LordHedef.sec(d).is_empty(), "Yeterli müttefik varken tekrar kuşatmaz")
	es["durum"] = "yenik"
	denetle(LordHedef.sec(d) == a, "Yenik müttefik sayılmaz")
	es["durum"] = "kusat"
	es["krallik"] = 3
	denetle(LordHedef.sec(d) == a, "Başka krallığın kuşatması ortak sayılmaz")
	# Kendi kaydı (aynı id) ortak sayılmaz
	var kendi := d.duplicate(true)
	kendi["durum"] = "kusat"
	kendi["hedef_yer"] = "Aday"
	K.ordular = [kendi]
	denetle(LordHedef.sec(kendi) == a, "Lordun kendi kuşatması ceza değil")

func _savunucular() -> void:
	var d := _lord(1, 0, Vector2.ZERO, 120)
	var a := _yer("Korunan", "sehir", 7, Vector2(10, 0), 10)
	var b := _yer("Açık", "sehir", 7, Vector2(-16, 0), 10)
	var savunan := _lord(5, 7, Vector2(12, 2), 150)
	_dunya([a, b], [d, savunan], [[0, 7, 1, 0, 0]])
	denetle(LordHedef.sec(d) == b, "Savunucu lordlu hedef atlanır")
	savunan["konum"] = Vector2(12 + LordHedef.YARDIM_MESAFE + 5, 2)
	denetle(LordHedef.sec(d) == a, "Uzaktaki savunucu sayılmaz")
	savunan["konum"] = Vector2(12, 2)
	savunan["durum"] = "yenik"
	denetle(LordHedef.sec(d) == a, "Yenik savunucu sayılmaz")
	savunan["durum"] = "bekle"
	savunan["krallik"] = 4  # 0 ile barışta
	denetle(LordHedef.sec(d) == a, "Barıştaki krallığın lordu savunucu değil")

func _hedef_degeri() -> void:
	var d := _lord(1, 0, Vector2.ZERO, 300)
	var kale := _yer("Kale", "kale", 7, Vector2(10, 0), 10)
	var sehir := _yer("Şehir", "sehir", 7, Vector2(-10, 0), 10)
	_dunya([kale, sehir], [d], [[0, 7, 1, 0, 0]])
	denetle(LordHedef.sec(d) == sehir, "Aynı uzaklıkta şehir kaleden değerli")
	sehir["refah"] = LordHedef.REFAH_TABAN["sehir"] * 0.3
	denetle(LordHedef.sec(d) == kale, "Yoksullaşan şehir kaleye yenilir")
	sehir["refah"] = LordHedef.REFAH_TABAN["sehir"]
	sehir["konum"] = Vector2(-40, 0)
	denetle(LordHedef.sec(d) == kale, "Uzak şehir yerine yakın kale")

func _savas_durumu() -> void:
	var d := _lord(1, 0, Vector2.ZERO, 300)
	var a := _yer("Batı", "kale", 7, Vector2(10, 0), 10)
	var b := _yer("Doğu", "kale", 3, Vector2(-10, 0), 10)
	var s7 := [0, 7, 1, 0, 0]
	var s3 := [3, 0, 1, 0, 0]  # 0 ikinci sırada: yorgunluk 4. alanda
	_dunya([a, b], [d], [s7, s3])
	var ilk := LordHedef.sec(d)
	denetle(ilk == a, "Eşitlikte ad sırası (Batı < Doğu)")
	s7[3] = 20
	denetle(LordHedef.sec(d) == b, "Kendi yorgunluğu yüksek cephe geri planda")
	s7[3] = 0
	s3[4] = 20
	denetle(LordHedef.sec(d) == a, "İkinci sıradaki krallığın yorgunluğu da okunur")
	s3[4] = 0
	s3[3] = 15  # düşman yorgun
	denetle(LordHedef.sec(d) == b, "Yorgun düşman cazip")
	K.savaslar = [s3]
	denetle(LordHedef.sec(d) == b, "Barış yapılan cephe kuşatılmaz")
	K.savaslar = []
	denetle(LordHedef.sec(d).is_empty(), "Savaş yoksa hedef yok")

func _performans() -> void:
	var lordlar := _lordlar()
	for d in lordlar:
		d["birlik"]["piyade"] += 150
	var t := Time.get_ticks_usec()
	var n := 0
	for i in 20:
		for d in lordlar:
			LordHedef.sec(d)
			n += 1
	var ms := float(Time.get_ticks_usec() - t) / 1000.0
	print("LORD HEDEF · %d seçim · %.2f ms (seçim başına %.3f ms)" % [n, ms, ms / n])
	denetle(ms / n < 5.0, "Seçim başına 5 ms altında")
	for d in lordlar:
		d["birlik"]["piyade"] -= 150
