extends RefCounted
## 0.82: yüzyıllar süren dünyada denge. Kalesiz krallık yıkılır, yıkılan krallık eski yurdunda yeniden
## doğabilir, boşalan lord yerleri dolar. Durum Kampanya.denge: {"kalesiz": {k: gün}, "yikildi": {k: gün}}.
const KALESIZ_SURE := 20
const DOGUS_BEKLEME := 240
const DOGUS_OLASILIK := 0.006   # günde; ortalama yarım yıl
const SURGUN_AFFI := 200
const LORD_ARA := 10
const KRALLIK_LORDU := 13

static func durum() -> Dictionary:
	if Kampanya.denge.is_empty():
		Kampanya.denge = {"kalesiz": {}, "yikildi": {}}
	return Kampanya.denge

static func dogrula(v) -> Dictionary:
	var d := {"kalesiz": {}, "yikildi": {}}
	if v is Dictionary:
		for a in d:
			if v.get(a) is Dictionary:
				for k in v[a]:
					if k is int and k >= 0 and k < Kampanya.KRALLIKLAR.size() and v[a][k] is int:
						d[a][k] = clampi(v[a][k], 0, Kampanya.gun())
		if v.get("toparlan") is int:
			d["toparlan"] = mini(v["toparlan"], Kampanya.gun())
	return d

static func kaleler(k: int) -> Array:
	return Kampanya.yerlesimler.filter(func(y): return y["tur"] != "koy" and Kampanya.yer_krallik(y) == k)

static func gunluk() -> void:
	_kalesizler()
	_dogus()
	if Kampanya.gun() % LORD_ARA == 0:
		_lord_yerleri()

static func _ic_savasta(k: int) -> bool:
	return Kampanya.IcSavas.var_mi() and Kampanya.IcSavas.ana() == k

## Son kalesini yitiren krallık yirmi gün içinde bir sur alamazsa dağılır.
static func _kalesizler() -> void:
	var K := Kampanya
	var d: Dictionary = durum()["kalesiz"]
	var kalesi := {}
	for y in K.yerlesimler:
		if y["tur"] != "koy":
			kalesi[K.yer_krallik(y)] = true
	for k in K.KRALLIKLAR.size():
		if K.yikik.has(k) or kalesi.has(k) or _ic_savasta(k):
			d.erase(k)
		elif not d.has(k):
			d[k] = K.gun()
			K.haber("Gün %d: %s son kalesini de yitirdi. %d gün içinde bir sur alamazsa krallık dağılacak." % [K.gun(), K.kr(k)["ad"], KALESIZ_SURE])
		elif K.gun() - int(d[k]) >= KALESIZ_SURE:
			d.erase(k)
			_vasalin_topragi(k)
			_koyleri_dagit(k)
			K._krallik_yikildi(k)

## Dağılan krallığın vasalı olan oyuncu toprağını yitirmez: kendi sancağını kaldırır.
static func _vasalin_topragi(k: int) -> void:
	var K := Kampanya
	if K.oyuncu_krallik != k or K.statu != "vasal":
		return
	var toprak: Array = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and K.yer_krallik(y) == k)
	if toprak.is_empty():
		return
	var ad: String = toprak[0]["ad"]
	K.krallik_kur("Özgür " + ad)
	for y in toprak:
		K.IcSavas._yer(y, K.OYUNCU_K)
	K.haber("Gün %d: %s dağıldı. %s halkı artık yalnız senin sancağını tanıyor." % [K.gun(), K.kr(k)["ad"], ad])

## Eski kayıtlarda harita sınırının dışında kalmış yer ve ordular yürünebilir en yakın noktaya alınır.
static func sinira_al() -> void:
	var K := Kampanya
	for x in K.yerlesimler + K.ordular:
		var p: Vector2 = x["konum"]
		if absf(p.x) > K.YARI.x - 1.0 or absf(p.y) > K.YARI.y - 1.0:
			K.izgara_hazirla()
			x["konum"] = K.izgara.get_point_position(K._acik_hucre(K.hucre(p)))
			if x.has("yol"):
				x["yol"] = PackedVector2Array()

## Sahipsiz kalan köyler en yakın kalenin krallığına bağlanır.
static func _koyleri_dagit(k: int) -> void:
	var K := Kampanya
	var surlar: Array = K.yerlesimler.filter(func(y): return y["tur"] != "koy" and K.yer_krallik(y) >= 0 and K.yer_krallik(y) != k)
	if surlar.is_empty():
		return
	for y in K.yerlesimler:
		if K.yer_krallik(y) != k:
			continue
		var en: Dictionary = surlar[0]
		for s in surlar:
			if (y["konum"] as Vector2).distance_squared_to(s["konum"]) < (y["konum"] as Vector2).distance_squared_to(en["konum"]):
				en = s
		_ver(y, int(en["krallik"]))

static func _ver(y: Dictionary, k: int) -> void:
	var K := Kampanya
	if y["sahip"] != "Sen":
		y["sahip"] = "Sen" if k == K.OYUNCU_K else K.IcSavas.hukumdar(k)
	K.IcSavas._yer(y, k)

## Yıkılan krallığın eski başkenti, uzun süre sonra yabancı sancağı indirebilir. Oyuncunun toprağına dokunmaz.
static func _dogus() -> void:
	var K := Kampanya
	var d: Dictionary = durum()["yikildi"]
	for k in d.keys():
		if not K.yikik.has(k):
			d.erase(k)
		elif K.gun() - int(d[k]) >= DOGUS_BEKLEME and randf() < DOGUS_OLASILIK:
			yeniden_dog(k)

static func yeniden_dog(k: int) -> bool:
	var K := Kampanya
	if K.IcSavas.var_mi():
		return false
	if K.Kusatma.etkin():  # oyuncunun kuşattığı yer elinden kayıp gitmesin; doğuş sonraya kalır
		var ky: Vector2 = K.yerlesim_bul(K.kusatma["yer"])["konum"]
		if K.bolge(ky.x, ky.y) == k:
			return false
	var uygun := func(y) -> bool: return y["sahip"] != "Sen" and int(y["krallik"]) != K.OYUNCU_K and not y.get("bagimsiz", false) \
		and K.Kusatma.kusatan(y).is_empty() and not K.Kusatma.savunmada(y) and K.bolge(y["konum"].x, y["konum"].y) == k
	var yurt: Array = K.yerlesimler.filter(uygun)
	var surlar := yurt.filter(func(y): return y["tur"] != "koy")
	var sehirler := surlar.filter(func(y): return y["tur"] == "sehir")
	if sehirler.is_empty():
		return false
	var merkez: Dictionary = sehirler[0]
	var p: Vector2 = merkez["konum"]
	surlar.sort_custom(func(a, b): return p.distance_squared_to(a["konum"]) < p.distance_squared_to(b["konum"]))
	var eski: int = merkez["krallik"]
	K.yikik.erase(k)
	durum()["yikildi"].erase(k)
	K.icsavas.get("hukumdar", {}).erase(k)
	# Önce eski adlarıyla lordlar döner; başkasına hizmet edenler yurda gelir
	for l in KRALLIK_LORDU:
		_lord_getir(k, l, merkez, true)
	_hukumdar_sec(k, "")
	for y in surlar.slice(0, 5) + yurt.filter(func(z): return z["tur"] == "koy").slice(0, 8):
		K.Kusatma.bitti(y)
		y["sahip"] = K.IcSavas.hukumdar(k)
		y.erase("kent")
		y.erase("timar")
		if y["tur"] != "koy":
			y["garnizon"] = K.krallik_birligi(k, K.GARNIZON[y["tur"]])
			y.erase("garnizon_kadro")
		K.IcSavas._yer(y, k)
	K.iliski[k] = 0
	K.kisisel_dusman.erase(k)
	K.haber("Gün %d: %s yabancı sancağı indirdi! %s krallığı yeniden doğdu." % [K.gun(), merkez["ad"], K.kr(k)["ad"]])
	if eski >= 0 and eski != k and K.yasiyor(eski):
		K.savas_ilan(k, eski)
	return true

## Hükümdar krallığında değilse (esir, sürgün, başka safta) yerine yaşayan bir lord geçer. Döner: hükümdarı olan krallık mı.
static func _hukumdar_sec(k: int, giden: String) -> bool:
	var K := Kampanya
	var l: Array = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == k and not o.get("esir", false) and o["ad"] != giden)
	var simdiki: String = K.IcSavas.hukumdar(k)
	if l.any(func(o): return o["ad"] == simdiki):
		return true
	if l.is_empty():
		return false
	l.sort_custom(func(a, b): return int(a["lord_no"]) < int(b["lord_no"]))
	K.IcSavas.durum()["hukumdar"][k] = l[0]["ad"]
	l[0]["lord_no"] = 0
	for y in K.yerlesimler:
		if K.yer_krallik(y) == k and y["sahip"] == simdiki:
			y["sahip"] = l[0]["ad"]
	return true

## Hükümdar numarası (0) yalnız gerçekten tahtta oturanındır.
static func _numara(ad: String, k: int, l: int) -> int:
	return 0 if Kampanya.IcSavas.hukumdar(k) == ad else (l if l > 0 else 3)

static func _lord_getir(k: int, l: int, y: Dictionary, donus: bool) -> bool:
	var K := Kampanya
	var ad: String = K.lord_adi(k, l)
	if not K.Yoldas.bul(ad).is_empty():
		return false
	for o in K.ordular:
		if o["tur"] == "lord" and o["ad"] == ad:
			if not donus or o.get("esir", false) or o["krallik"] == K.OYUNCU_K or o["krallik"] == k:
				return false
			var e := int(o["krallik"])
			if K.yasiyor(e) and K.IcSavas.hukumdar(e) == ad and not _hukumdar_sec(e, ad):
				return false
			for z in K.yerlesimler:
				if z["sahip"] == ad and int(z["krallik"]) != k:
					z["sahip"] = K.IcSavas.hukumdar(int(z["krallik"]))
			K.IcSavas._lord_tasi(o, k)
			o["lord_no"] = _numara(ad, k, l)
			o["konum"] = y["konum"] + Vector2(3, 2)
			o["durum"] = "bekle"
			o["yol"] = PackedVector2Array()
			o["birlik"] = K.krallik_birligi(k, K.lord_asker_siniri(o))
			return true
	if K.icsavas.get("surgun") is Array:
		for s in K.icsavas["surgun"]:
			if s["ad"] == ad:
				if not donus and (s.get("sarayda", false) or K.gun() - int(s["gun"]) < SURGUN_AFFI):
					return false
				K.icsavas["surgun"].erase(s)
				break
	var o: Dictionary = K._ordu("lord", ad, k, y["konum"] + Vector2(3, 2), K.krallik_birligi(k, 12))
	o["lord_no"] = _numara(ad, k, l)
	K.ordular.append(o)
	return true

## Sürgün, idam ya da ihanetle boşalan yerler yavaş yavaş dolar: on günde krallık başına bir lord.
static func _lord_yerleri() -> void:
	var K := Kampanya
	var sayi := {}
	var toplam := 0
	for o in K.ordular:
		if o["tur"] == "lord":
			sayi[o["krallik"]] = int(sayi.get(o["krallik"], 0)) + 1
			toplam += 1
	for k in K.KRALLIKLAR.size():
		if toplam >= K.KRALLIKLAR.size() * KRALLIK_LORDU or K.yikik.has(k) or _ic_savasta(k) or int(sayi.get(k, 0)) >= KRALLIK_LORDU:
			continue
		var y := kaleler(k)
		if y.is_empty():
			continue
		for l in KRALLIK_LORDU:
			if _lord_getir(k, l, y[0], false):
				toplam += 1
				K.haber("Gün %d: %s yeniden %s hizmetinde." % [K.gun(), K.lord_adi(k, l), K.kr(k)["ad"]])
				break
