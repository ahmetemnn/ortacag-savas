extends Node
## 0.82: oyuncusuz dünya simülasyonu. Kullanım: dunya_sim.tscn -- gun=1000 t=1 [adim=0.5]
## Oyuncu haritada durur, kimse ona dokunmaz. Kontrol günlerinde dünya özeti ve tutarlılık yazılır.
const YUVA := 902082
const KONTROL := [30, 100, 365, 1000, 2000, 3650, 5000, 7500, 10000]
var K := Kampanya
var h
var hatalar := {}
var ilk := {}
var son := {}
var fetih := 0
var en_uzun := 0.0

func _hata(ad: String) -> void:
	hatalar[ad] = int(hatalar.get(ad, 0)) + 1

func _ready() -> void:
	if not has_meta("sinama"):  # dunya_sim_test kendi yürütür
		await _kos()

func _kos() -> void:
	var a := {"gun": 100, "t": 1, "adim": 0.5, "yuva": YUVA}
	for x in OS.get_cmdline_user_args():
		if x.contains("="):
			a[x.get_slice("=", 0)] = float(x.get_slice("=", 1))
	K.yuva = int(a["yuva"])
	await kur(int(a["t"]))
	await ilerlet(int(a["gun"]), a["adim"])
	K.kayit_sil(K.yuva)
	get_tree().quit(1 if not hatalar.is_empty() else 0)

func kur(tohum: int) -> void:
	K.yeni_oyun("tuccar", -1, false)
	seed(tohum)
	h = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	await get_tree().process_frame
	for y in K.yerlesimler:
		ilk[y["ad"]] = K.yer_krallik(y)
	son = ilk.duplicate()

func ilerlet(gunler: int, adim: float) -> void:
	var sayi := roundi(24.0 / adim)
	var s := 0.0
	var bas := Time.get_ticks_msec()
	for g in gunler:
		var o: Dictionary = K.oyuncu()
		o["kacis"] = 1e12
		K.yiyecek = 1e5
		K.altin = 50000
		K.can_yuzde = 100.0
		K.moral = 80.0
		for i in sayi:
			var t0 := Time.get_ticks_usec()
			s += adim
			K.saat_ekle(adim)
			var karar := s >= 1.0
			if karar:
				s = 0.0
			for d in K.ordular.duplicate():
				if d["tur"] != "oyuncu":
					h._yz(d, adim, karar)
			h._carpismalar()
			en_uzun = maxf(en_uzun, (Time.get_ticks_usec() - t0) / 1000.0)
		# Oyunda çeteler kare başına şansla çıkar; seyrek adımlı simülasyonda günde bir tamamlanır
		var cete: int = K.ordular.filter(func(x): return x["tur"] == "haydut" and not x.has("gizli_kamp") and not x.has("ayaklanma")).size()
		for i in mini(4, K.Kesif.cete_hedefi() - cete):
			K._haydut_cikar()
		for y in K.yerlesimler:
			var k: int = K.yer_krallik(y)
			if k != son[y["ad"]]:
				fetih += 1
				son[y["ad"]] = k
		_denetle()
		if (g + 1) in KONTROL or g + 1 == gunler:
			_ozet(g + 1, bas)
		if g % 50 == 0:
			await get_tree().process_frame

func _denetle() -> void:
	var idler := {}
	for o in K.ordular:
		if idler.has(o["id"]):
			_hata("yinelenen ordu kimliği")
		idler[o["id"]] = true
		var p: Vector2 = o["konum"]
		if not p.is_finite() or absf(p.x) > K.YARI.x or absf(p.y) > K.YARI.y:
			_hata("ordu harita dışında")
		for t in o["birlik"]:
			if int(o["birlik"][t]) < 0:
				_hata("eksi asker")
	for y in K.yerlesimler:
		var r: float = K.refah(y)
		if not is_finite(r) or r <= 0.0:
			_hata("bozuk refah")
		if K.yer_krallik(y) >= 0 and not K.yasiyor(K.yer_krallik(y)):
			_hata("yıkık krallığın toprağı")
		for t in y.get("garnizon", {}):
			if int(y["garnizon"][t]) < 0:
				_hata("eksi garnizon")
		for m in y.get("stok", {}):
			if not is_finite(float(y["stok"][m])) or float(y["stok"][m]) < 0.0 or float(y["stok"][m]) > 5000.0:
				_hata("bozuk stok")
	var adlar := {}
	for o in K.ordular:
		if o["tur"] == "lord":
			if adlar.has(o["ad"]):
				_hata("aynı lord iki kez")
			adlar[o["ad"]] = true
			if int(o["krallik"]) < 0 or not K.yasiyor(int(o["krallik"])):
				_hata("sahipsiz lord")
	for s in K.savaslar:
		if s[0] == s[1] or (s[0] < 8 and K.yikik.has(s[0])) or (s[1] < 8 and K.yikik.has(s[1])):
			_hata("geçersiz savaş kaydı")

func _ozet(g: int, bas: int) -> void:
	var pay := {}
	var refah := {"sehir": [], "kale": [], "koy": []}
	var gar := 0
	var degisen := 0
	for y in K.yerlesimler:
		var k: int = K.yer_krallik(y)
		if y["tur"] != "koy" and k >= 0:
			pay[k] = int(pay.get(k, 0)) + 1
			gar += K.toplam(K.garnizon(y))
			degisen += 1 if k != ilk[y["ad"]] else 0
		refah[y["tur"]].append(K.refah(y))
	var tur := {}
	var asker := 0
	for o in K.ordular:
		var ad: String = o["tur"] + ("-yenik" if o.get("durum", "") == "yenik" else "")
		tur[ad] = int(tur.get(ad, 0)) + 1
		if o["tur"] == "lord":
			asker += K.toplam(o["birlik"])
	var fiyat := []
	for y in K.yerlesimler.filter(func(z): return z["tur"] == "sehir"):
		var c := 0.0
		for m in K.MALLAR:
			c += float(K.alis_fiyati(y, m)) / K.MALLAR[m][1]
		fiyat.append(c / K.MALLAR.size())
	var ort := func(l: Array) -> float: return l.reduce(func(x, z): return x + z, 0.0) / maxi(1, l.size())
	print("SIM g=%d pay=%s yikik=%s kalesiz=%s fetih=%d degisen=%d/80 savas=%d ordu=%s lordAsker=%d garnizon=%d refah=%d/%d/%d fiyat=%.2f(%.2f-%.2f) kayit=%dKB gunluk=%d uzun=%.0fms sure=%.0fs hata=%s" % [g, pay, K.yikik, K.denge.get("kalesiz", {}), fetih, degisen, K.savaslar.size(), tur, asker, gar,
		ort.call(refah["sehir"]), ort.call(refah["kale"]), ort.call(refah["koy"]), ort.call(fiyat), fiyat.min(), fiyat.max(), var_to_bytes(K._kayit_verisi()).size() / 1024, K.gunluk.size(), en_uzun, (Time.get_ticks_msec() - bas) / 1000.0, hatalar])
	en_uzun = 0.0
