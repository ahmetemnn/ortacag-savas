extends RefCounted
## 0.69 iç savaş: lord hizipleri, ültimatom, ayrılan taraf (ASI), kopuş, taht iddiası, sürgün, yeniden birleşme.
## Durum Kampanya.icsavas sözlüğünde. Aynı anda tek ayrılık yaşanır; asi taraf ASI numaralı krallıktır.
## taraf: {"hal": "savas"|"kopuk"|"karar", "ana", "lider", "gun", "yardim", "teklif", "yardim_gun"}

const ASI := 9
const HIZIP_BAG := 36.0      # bu bağlılığın altındaki lord hizbe girer
const HIZIP_CIK := 52.0      # gönlü alınan lord hizipten ayrılır
const HIZIP_SURE := 12
const AF_BEKLEME := 25     # sürgün bu kadar gün dolmadan affedilmez
const BEYLIK_SURE := 60    # tanınan beylik bundan sonra komşusuna bağlanabilir
const CEVAP_SURE := 6
const AYART_ARA := 4
const YARDIM_BEDEL := 250
const YARDIM_ARA := 10
const TEKLIF_GUN := 30
const SURGUN_AZAMI := 10
const SARAY_BEDEL := 100
const KISKIRT_BEDEL := 400
const ISTEKLER := {
	"vergi": ["Krallık vergisi bir kademe insin", "Lordlardan aldığın pay azalır"],
	"toprak": ["Önderlerine tımar verilsin", "Tahtın dışındaki en küçük toprağın ona geçer"],
	"altin": ["Her birine yüz yirmi altın ödensin", "Hazinenden bir kez çıkar"],
}

static func varsayilan() -> Dictionary:
	return {"hizip": {}, "taraf": {}, "surgun": [], "hukumdar": {}, "gun": 45, "hizip_gun": 0, "ayart": 0}

static func durum() -> Dictionary:
	if Kampanya.icsavas.is_empty():
		Kampanya.icsavas = varsayilan()
		Kampanya.icsavas["gun"] = maxi(45, Kampanya.gun() + 10)
	return Kampanya.icsavas

static func _i(v, az: int, cok: int, yoksa: int) -> int:
	return int(clampf(float(v), az, cok)) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var d := varsayilan()
	var g: int = Kampanya.gun()
	d["gun"] = _i(v.get("gun"), 0, g + 200, g + 20)
	d["hizip_gun"] = _i(v.get("hizip_gun"), 0, g + 200, 0)
	d["ayart"] = _i(v.get("ayart"), 0, g, 0)
	var h = v.get("hizip")
	if h is Dictionary and h.get("uyeler") is Array and h.get("lider") is String and ISTEKLER.has(h.get("istek")):
		var u: Array = h["uyeler"].filter(func(x): return x is String).slice(0, 40)
		if u.has(h["lider"]):
			d["hizip"] = {"lider": h["lider"], "uyeler": u, "istek": h["istek"], "gun": _i(h.get("gun"), 0, g, g), "son": _i(h.get("son"), 0, g + 60, 0)}
	var t = v.get("taraf")
	if t is Dictionary and t.get("hal") in ["savas", "kopuk", "karar"] and t.get("lider") is String and _i(t.get("ana"), -1, 99, -1) in range(0, 9):
		var y = t.get("yardim")
		d["taraf"] = {"hal": t["hal"], "ana": int(t["ana"]), "lider": t["lider"], "gun": _i(t.get("gun"), 0, g, g), "teklif": _i(t.get("teklif"), 0, g + 200, 0), "yardim_gun": _i(t.get("yardim_gun"), 0, g, 0), "saf": (t.get("saf") is bool and t["saf"]), "prens": (t.get("prens") is bool and t["prens"]), "uyari": (t.get("uyari") is bool and t["uyari"]),
			"yardim": {"asi": _i(y.get("asi"), 0, 3, 0), "tac": _i(y.get("tac"), 0, 3, 0)} if y is Dictionary else {"asi": 0, "tac": 0}}
	if v.get("surgun") is Array:
		for s in v["surgun"].slice(0, SURGUN_AZAMI):
			if s is Dictionary and s.get("ad") is String and _i(s.get("k"), -1, 99, -1) in range(0, 9):
				d["surgun"].append({"ad": s["ad"], "k": int(s["k"]), "gun": _i(s.get("gun"), 0, g, g), "lord_no": _i(s.get("lord_no"), -1, 40, -1), "sarayda": (s.get("sarayda") is bool and s["sarayda"])})
	if v.get("hukumdar") is Dictionary:
		for k in v["hukumdar"]:
			if _i(k, -1, 99, -1) in range(0, 8) and v["hukumdar"][k] is String:
				d["hukumdar"][int(k)] = v["hukumdar"][k]
	return d

## Yüklemeden sonra: sahipsiz kalmış asi numaralarını köklerine döndürür.
static func onar() -> void:
	var K := Kampanya
	while K.iliski.size() < ASI + 1:
		K.iliski.append(0)
	if K.icsavas.has("surgun"):  # aynı kişi hem yoldaş hem sürgün olmasın
		K.icsavas["surgun"] = K.icsavas["surgun"].filter(func(s): return K.Yoldas.bul(s["ad"]).is_empty() and _lord(s["ad"]).is_empty())
	if not taraf().is_empty():
		return
	for y in K.yerlesimler:
		if int(y["krallik"]) == ASI:
			y["krallik"] = K.bolge(y["konum"].x, y["konum"].y)
	for o in K.ordular:
		if int(o["krallik"]) == ASI:
			var a: Dictionary = K.Aileler.bul(o["ad"])
			o["krallik"] = a["krallik"] if not a.is_empty() else 0
	K.savaslar = K.savaslar.filter(func(s): return int(s[0]) != ASI and int(s[1]) != ASI)
	if K.oyuncu_krallik == ASI:
		K.oyuncu_krallik = -1
		K.statu = "bagimsiz"

# ---------------------------------------------------------------- sorgular

static func taraf() -> Dictionary:
	return Kampanya.icsavas.get("taraf", {})

static func var_mi() -> bool:
	return not taraf().is_empty()

static func ana() -> int:
	return int(taraf().get("ana", -1))

## Asi numarası yerine kök krallık (kültür ve kıyafet için)
static func kok(k: int) -> int:
	return ana() if k == ASI else k

## Bu savaş kaydı iç savaş mı (kendiliğinden barış olmaz)
static func ic(s: Array) -> bool:
	return int(s[0]) == ASI or int(s[1]) == ASI

## Asi tarafın krallık kaydı: kök krallığın renkleri ters çevrilmiş hali.
static func krallik() -> Dictionary:
	var a := ana()
	var d: Dictionary = Kampanya.kr(a if a >= 0 else 0).duplicate()
	var r: Color = d["renk"]
	d["renk"] = (d["renk2"] as Color).lerp(Color(0.16, 0.13, 0.12), 0.35)
	d["renk2"] = r.lightened(0.25)
	d["renk3"] = d["renk"].darkened(0.3)
	if not d.has("desen"):
		d["desen"] = maxi(a, 0)
	var l: String = taraf().get("lider", "")
	d["ad"] = ("%s Beyliği" % l) if taraf().get("hal", "") == "kopuk" else "Asi %s" % d["ad"]
	d["tarif"] = "%s önderliğinde ayrılan lordlar" % l
	return d

static func hukumdar(k: int) -> String:
	if k == ASI:
		return taraf().get("lider", "")
	var h: String = Kampanya.icsavas.get("hukumdar", {}).get(k, "")
	if h != "":
		return h
	return Kampanya.LORDLAR[k][0] if k >= 0 and k < Kampanya.LORDLAR.size() else ""

## Cümle içinde ülke adı: "Velmira krallığı", "Livia Beyliği"
static func ulke(k: int) -> String:
	return Kampanya.kr(k)["ad"] + ("" if k == ASI and taraf().get("hal", "") == "kopuk" else " krallığı")

static func lordlar(k: int) -> Array:
	return Kampanya.ordular.filter(func(o): return o["tur"] == "lord" and int(o["krallik"]) == k)

## Şehir ve kaleler (köysüz)
static func kaleler(k: int) -> Array:
	return Kampanya.yerlesimler.filter(func(y): return Kampanya.yer_krallik(y) == k and y["tur"] != "koy")

static func _lord(ad: String) -> Dictionary:
	for o in Kampanya.ordular:
		if o["tur"] == "lord" and o["ad"] == ad:
			return o
	return {}

static func hizip_uyesi(ad: String) -> bool:
	return Kampanya.icsavas.get("hizip", {}).get("uyeler", []).has(ad)

static func _yer(y: Dictionary, k: int) -> void:
	y["krallik"] = k
	if is_instance_valid(HaritaSahne.ornek):
		HaritaSahne.ornek._yerlesim_yenile(y)

static func _lord_tasi(o: Dictionary, k: int) -> void:
	var K := Kampanya
	o["krallik"] = k
	if k == K.OYUNCU_K:
		o["oyuncu_lordu"] = true
		K.Hafiza.katildi(o["ad"])
	else:
		o.erase("oyuncu_lordu")
	o["emir"] = "serbest"
	if o.get("durum", "") != "yenik":
		o["durum"] = "bekle"
	o["yol"] = PackedVector2Array()

static func _mesruiyet(n: float) -> void:
	if Kampanya.taht.get("kuruldu", false):
		Kampanya.taht["mesruiyet"] = clampf(float(Kampanya.taht["mesruiyet"]) + n, 0.0, 100.0)

# ---------------------------------------------------------------- hizip (oyuncunun krallığı)

static func hizip_gucu() -> float:
	var g := 0.0
	for ad in durum()["hizip"].get("uyeler", []):
		var o := _lord(ad)
		if not o.is_empty() and o.get("durum", "") != "yenik":
			g += Kampanya.guc(o)
	return g

static func _hizip_topragi(h: Dictionary) -> Array:
	return Kampanya.yerlesimler.filter(func(y): return int(y["krallik"]) == Kampanya.OYUNCU_K and y["tur"] != "koy" and h["uyeler"].has(y["sahip"]))

## Verilecek tımar: başkent ve isyandaki yerler dışında en küçük toprak
static func _istenen_toprak() -> Dictionary:
	var l: Array = Kampanya.Soylular.verilebilir()
	l.sort_custom(func(a, b): return Kampanya.Yapi.nufus(a) < Kampanya.Yapi.nufus(b))
	return l[0] if not l.is_empty() else {}

static func _istek_sec(lider: String) -> String:
	var K := Kampanya
	if int(K.Soylular.durum().get("vergi", 0)) > 0:
		return "vergi"
	if K.Soylular.toprak(lider).is_empty() and not _istenen_toprak().is_empty():
		return "toprak"
	return "altin"

static func _lider_sec(uyeler: Array) -> String:
	var s := uyeler.duplicate()
	s.sort_custom(func(a, b):
		var ta: int = Kampanya.Soylular.toprak(a).size()
		var tb: int = Kampanya.Soylular.toprak(b).size()
		return ta > tb if ta != tb else a < b)
	return s[0]

static func _hizip_gunu() -> void:
	var K := Kampanya
	var d := durum()
	if not K.Yonetim.kral() or not K.taht.get("kuruldu", false) or (var_mi() and ana() == K.OYUNCU_K and taraf()["hal"] != "kopuk"):
		d["hizip"] = {}
		return
	var h: Dictionary = d["hizip"]
	var l: Array = K.Soylular.lordlar().filter(func(o): return not o.get("esir", false)).map(func(o): return o["ad"])
	if h.is_empty():
		var kus := l.filter(func(ad): return K.Soylular.bag(ad) < HIZIP_BAG)
		if kus.size() >= 2 and K.gun() >= int(d["hizip_gun"]) and randf() < 0.08:
			var lider := _lider_sec(kus)
			d["hizip"] = {"lider": lider, "uyeler": kus, "istek": _istek_sec(lider), "gun": K.gun(), "son": 0}
			K.haber("Gün %d: %s ve %d lord geceleri aynı sofrada toplanıyor. Bir hizip kurdular. Krallık sayfasından izle." % [K.gun(), lider, kus.size() - 1])
		return
	h["uyeler"] = h["uyeler"].filter(func(ad): return l.has(ad) and K.Soylular.bag(ad) < HIZIP_CIK)
	for ad in l:
		if not h["uyeler"].has(ad) and K.Soylular.bag(ad) < HIZIP_BAG - 8.0:
			h["uyeler"].append(ad)
	if h["uyeler"].size() < 2:
		d["hizip"] = {}
		d["hizip_gun"] = K.gun() + 25
		K.haber("Gün %d: Lordların hizbi dağıldı. Sofraya kimse gelmez oldu." % K.gun())
		return
	if not h["uyeler"].has(h["lider"]):
		h["lider"] = _lider_sec(h["uyeler"])
		K.haber("Gün %d: Hizbin başına %s geçti." % [K.gun(), h["lider"]])
	if int(h["son"]) == 0:
		if K.gun() - int(h["gun"]) >= HIZIP_SURE:
			h["istek"] = _istek_sec(h["lider"])
			h["son"] = K.gun() + CEVAP_SURE
			K.haber("Gün %d: Hizip isteğini yazdı: \"%s.\" %d gün içinde cevap bekliyorlar." % [K.gun(), ISTEKLER[h["istek"]][0], CEVAP_SURE])
	elif K.gun() >= int(h["son"]):
		if ret_engeli() != "":
			h["son"] = K.gun() + 1  # öteki iç savaş bitene kadar beklerler
		else:
			cevapla(false)

## Dünyada başka bir iç savaş sürerken kalesi olan hizip ayaklanmayı bekletir.
static func ret_engeli() -> String:
	var h: Dictionary = durum()["hizip"]
	return "Hizip, öteki ayrılık sona erene dek bekliyor. Şimdi reddedemezsin." if var_mi() and not h.is_empty() and not _hizip_topragi(h).is_empty() else ""

static func istek_bedeli() -> int:
	return 120 * durum()["hizip"].get("uyeler", []).size()

static func kabul_engeli() -> String:
	var h: Dictionary = durum()["hizip"]
	if h.is_empty() or int(h["son"]) == 0:
		return "Bekleyen bir istek yok."
	if h["istek"] == "altin" and Kampanya.altin < istek_bedeli():
		return "%d altın gerekli." % istek_bedeli()
	return ""

static func cevapla(kabul: bool) -> String:
	var K := Kampanya
	var d := durum()
	var h: Dictionary = d["hizip"]
	if h.is_empty() or int(h["son"]) == 0:
		return "Bekleyen bir istek yok."
	if kabul:
		if kabul_engeli() != "":
			return kabul_engeli()
		match h["istek"]:
			"altin": K.Maliye.isle("diplomasi", -istek_bedeli())
			"vergi": K.Soylular.durum()["vergi"] = maxi(0, int(K.Soylular.durum().get("vergi", 0)) - 1)
			"toprak":
				var y := _istenen_toprak()
				if y.is_empty():
					return "Verecek toprağın kalmadı."
				var s: String = K.Soylular.toprak_ver(h["lider"], y)
				if s != "":
					return s
		for ad in h["uyeler"]:
			K.Soylular.hatir(ad, 30.0)
		_mesruiyet(-6.0)
		d["hizip"] = {}
		d["hizip_gun"] = K.gun() + 40
		K.haber("Gün %d: Hizbin isteğini kabul ettin. Lordlar dağıldı, ama nasıl kazandıklarını unutmazlar." % K.gun())
		return ""
	if ret_engeli() != "":
		return ret_engeli()
	d["hizip"] = {}
	d["hizip_gun"] = K.gun() + 60
	if _hizip_topragi(h).is_empty():
		# Kalesi olmayan hizip kılıç çekemez: önderi sürgüne gider
		var o := _lord(h["lider"])
		if not o.is_empty():
			_surgune(o, K.OYUNCU_K)
		for ad in h["uyeler"]:
			if ad != h["lider"] and not K.Soylular.lord(ad).is_empty():
				K.Soylular.hatir(ad, -8.0)
		_mesruiyet(-4.0)
		K.haber("Gün %d: Hizbin arkasına çekileceği bir kalesi yoktu. %s gece yarısı sürgüne gitti." % [K.gun(), h["lider"]])
		return ""
	basla(K.OYUNCU_K, h["lider"], h["uyeler"])
	return ""

static func ayart_bedeli(ad: String) -> int:
	return 100 + 40 * Kampanya.Soylular.toprak(ad).size() + int((HIZIP_CIK - Kampanya.Soylular.bag(ad)) * 4.0)

## Bir üyeyi hizipten kopar
static func ayart(ad: String) -> String:
	var K := Kampanya
	var d := durum()
	if not hizip_uyesi(ad):
		return "Hizipte böyle biri yok."
	if K.gun() < int(d["ayart"]) + AYART_ARA and int(d["ayart"]) > 0:
		return "Adamların %d gün sonra yeniden aracılık edebilir." % (int(d["ayart"]) + AYART_ARA - K.gun())
	var b := ayart_bedeli(ad)
	if K.altin < b:
		return "%d altın gerekli." % b
	K.Maliye.isle("diplomasi", -b)
	d["ayart"] = K.gun()
	var k: Dictionary = K.Soylular.kayit(ad)
	k["ihsan"] = clampf(float(k["ihsan"]) + 25.0, -60.0, 60.0)
	k["bag"] = maxf(float(k["bag"]), HIZIP_CIK + 2.0)
	d["hizip"]["uyeler"].erase(ad)
	K.haber("Gün %d: %s hizbin sofrasından kalktı, senin sofrana oturdu." % [K.gun(), ad])
	if d["hizip"]["uyeler"].size() < 2:
		d["hizip"] = {}
		d["hizip_gun"] = K.gun() + 25
		K.haber("Gün %d: Hizip dağıldı." % K.gun())
	elif d["hizip"]["lider"] == ad:
		d["hizip"]["lider"] = _lider_sec(d["hizip"]["uyeler"])
	return ""

# ---------------------------------------------------------------- ayrılık

## Lordları ve topraklarını asi tarafa geçirir, iki taraf savaşa girer.
static func basla(k: int, lider: String, uyeler: Array) -> bool:
	var K := Kampanya
	var d := durum()
	if var_mi() or not K.yasiyor(k):
		return false
	d["taraf"] = {"hal": "savas", "ana": k, "lider": lider, "gun": K.gun(), "yardim": {"asi": 0, "tac": 0}, "teklif": K.gun() + TEKLIF_GUN, "yardim_gun": 0, "saf": false, "prens": false, "uyari": false}
	var u: Array = uyeler.duplicate()
	if not u.has(lider):
		u.append(lider)
	for ad in u:
		var o := _lord(ad)
		if o.is_empty() or int(o["krallik"]) != k:
			continue
		_lord_tasi(o, ASI)
		if k == K.OYUNCU_K:
			K.Soylular.durum()["lord"].erase(ad)
	for y in K.yerlesimler:
		if K.yer_krallik(y) == k and u.has(y["sahip"]):
			_yer(y, ASI)
	K.iliski[ASI] = 0
	K.savaslar.append([k, ASI, K.gun(), 0, 0])
	if k == K.OYUNCU_K:
		_mesruiyet(-10.0)
		K.destek = maxi(0, K.destek - 6)
		K.haber("Gün %d: İÇ SAVAŞ! %s sancağını kaldırdı, %d lord ona katıldı." % [K.gun(), lider, u.size() - 1])
	else:
		K.haber("Gün %d: %s krallığında iç savaş çıktı. %s taht iddiasıyla ayaklandı." % [K.gun(), K.kr(k)["ad"], lider])
	return true

static func _ayrilabilir(k: int) -> bool:
	return Kampanya.yasiyor(k) and kaleler(k).size() >= 4 and lordlar(k).size() >= 5

## Yapay zekâ krallığında ayaklanma: önder ve ona en yakın kaleler, üçte birden azı
static func yz_ayaklan(k: int, iddiaci := "") -> bool:
	var K := Kampanya
	if var_mi() or not _ayrilabilir(k):
		return false
	var kral := hukumdar(k)
	var yerler: Array = kaleler(k).filter(func(y): return y["sahip"] != "Sen" and y["sahip"] != kral)
	if yerler.size() < 2:
		return false
	var bas: Dictionary = yerler[randi() % yerler.size()]
	var lider := iddiaci
	if lider == "":
		var o := _lord(bas["sahip"])
		if o.is_empty() or int(o["krallik"]) != k or o.get("esir", false):
			var a: Array = lordlar(k).filter(func(x): return x["ad"] != kral and not x.get("esir", false))
			if a.is_empty():
				return false
			o = a[randi() % a.size()]
			bas["sahip"] = o["ad"]
		lider = o["ad"]
	else:
		bas["sahip"] = lider
	yerler.sort_custom(func(a, b): return (a["konum"] as Vector2).distance_to(bas["konum"]) < (b["konum"] as Vector2).distance_to(bas["konum"]))
	var u: Array = [lider]
	for y in yerler.slice(0, clampi(int(kaleler(k).size() * 0.4), 2, 5)):
		var s := _lord(y["sahip"])
		if s.is_empty() or int(s["krallik"]) != k:
			y["sahip"] = lider
		elif not u.has(y["sahip"]):
			u.append(y["sahip"])
	for o in lordlar(k):  # topraksız lordlardan da katılan olur
		if u.size() < 5 and not u.has(o["ad"]) and o["ad"] != kral and not o.get("esir", false) and K.Soylular.toprak(o["ad"]).is_empty() and randf() < 0.4:
			u.append(o["ad"])
	return basla(k, lider, u)

static func _yz_gunu() -> void:
	var K := Kampanya
	var d := durum()
	if var_mi() or K.gun() < int(d["gun"]):
		return
	# Sürgündeki iddiacı bir gün kapıya dayanabilir
	for s in d["surgun"]:
		if int(s["k"]) < 8 and not s["sarayda"] and K.gun() - int(s["gun"]) > 30 and _ayrilabilir(int(s["k"])) and randf() < 0.01:
			iddiaci_don(s)
			return
	if randf() > 0.015:
		return
	var ks: Array = range(K.KRALLIKLAR.size()).filter(_ayrilabilir)
	if ks.is_empty():
		return
	var en := -1
	var puan := -INF
	for k in ks:
		var p := randf() * 12.0
		for s in K.savaslar:
			if s[0] == k: p += float(s[3])
			elif s[1] == k: p += float(s[4])
		if p > puan:
			puan = p
			en = k
	yz_ayaklan(en)

static func iddiaci_don(s: Dictionary) -> bool:
	var K := Kampanya
	var k: int = s["k"]
	var y: Array = kaleler(k)
	if var_mi() or y.is_empty():
		return false
	if not _lord(s["ad"]).is_empty() or not K.Yoldas.bul(s["ad"]).is_empty():
		return false
	var o := _lord_kur(s, k, y[0]["konum"])
	if not yz_ayaklan(k, s["ad"]):
		K.ordular.erase(o)
		return false
	durum()["surgun"].erase(s)
	return true

static func _lord_kur(s: Dictionary, k: int, konum: Vector2) -> Dictionary:
	var K := Kampanya
	var o: Dictionary = K._ordu("lord", s["ad"], k, konum + Vector2(3, 2), K.krallik_birligi(k, 20))
	o["lord_no"] = maxi(1, int(s["lord_no"]))
	o["emir"] = "serbest"
	if k == K.OYUNCU_K:
		o["oyuncu_lordu"] = true
	K.ordular.append(o)
	return o

static func _surgune(o: Dictionary, k: int) -> void:
	var K := Kampanya
	var d := durum()
	for y in K.yerlesimler:
		if y["sahip"] == o["ad"]:
			y["sahip"] = "Sen" if k == K.OYUNCU_K else hukumdar(k)
			y.erase("timar")
	if k == K.OYUNCU_K:
		K.Soylular.durum()["lord"].erase(o["ad"])
	K.ordular.erase(o)
	if K.Yoldas.adlar().has(o["ad"]):
		K.Yoldas._ayrilanlar()[o["ad"]] = [K.gun(), 0, 0.6]
	d["surgun"].append({"ad": o["ad"], "k": k, "gun": K.gun(), "lord_no": int(o.get("lord_no", -1)), "sarayda": false})
	while d["surgun"].size() > SURGUN_AZAMI:
		d["surgun"].pop_front()

## Ayrılığın kapanışı: asi numaralı her şey k'ya geçer.
static func _kapat(k: int) -> void:
	var K := Kampanya
	var d := durum()
	for o in K.ordular:
		if o["tur"] == "lord" and int(o["krallik"]) == ASI:
			_lord_tasi(o, k)
			if o.get("esir", false) and k == K.OYUNCU_K:
				K._serbest(o, 24.0)
	for y in K.yerlesimler:
		if int(y["krallik"]) == ASI:
			_yer(y, k)
	K.savaslar = K.savaslar.filter(func(s): return not ic(s))
	K.kisisel_dusman.erase(ASI)
	if K.oyuncu_krallik == ASI:
		K.oyuncu_krallik = k
	K.iliski[ASI] = 0
	d["taraf"] = {}
	d["gun"] = K.gun() + 50

static func _yardim_karsiligi(kazanan: String) -> void:
	var K := Kampanya
	var t := taraf()
	var n: int = int(t["yardim"][kazanan]) - int(t["yardim"]["tac" if kazanan == "asi" else "asi"])
	if n != 0 and int(t["ana"]) < 8:
		K.iliski_degistir(int(t["ana"]), n * 12)
		K.Diplomasi.guven_ekle(int(t["ana"]), n * 5.0)

## Asiler tahtı aldı: önderleri hükümdar olur, eski hükümdar sürgüne gider.
static func _taht_degisti() -> void:
	var K := Kampanya
	var t := taraf()
	var k: int = t["ana"]
	var eski := _lord(hukumdar(k))
	var yeni := _onder()
	_yardim_karsiligi("asi")
	var yanda: bool = K.oyuncu_krallik == ASI
	if yanda and t.get("prens", false):
		_prens_kazandi(true)
		return
	if K.yikik.has(k):
		K.yikik.erase(k)
	_kapat(k)
	if not yeni.is_empty():
		if not eski.is_empty() and not is_same(eski, yeni):
			yeni["lord_no"] = 0
			eski["lord_no"] = 3
		durum()["hukumdar"][k] = yeni["ad"]
	if not eski.is_empty() and not is_same(eski, yeni) and int(eski["krallik"]) == k and not eski.get("esir", false):
		_surgune(eski, k)
	if not yeni.is_empty() and yeni.get("esir", false):  # zindandaki önder tahta oturunca bırakılır
		K._serbest(yeni, 24.0)
	K.haber("Gün %d: %s tahtı aldı. %s krallığının yeni hükümdarı o." % [K.gun(), t["lider"], K.kr(k)["ad"]])
	if yanda:
		K.un += 20
		K.iliski_degistir(k, 25)
		K.haber("Gün %d: Yeni hükümdar yanında durduğunu unutmadı." % K.gun())

static func _bastirildi() -> void:
	var K := Kampanya
	var t := taraf()
	var k: int = t["ana"]
	_yardim_karsiligi("tac")
	var yanda: bool = K.oyuncu_krallik == ASI
	var o := _onder()
	var prens: bool = yanda and t.get("prens", false)
	if prens:  # yenilen prens toprağını bırakıp yeniden yola düşer
		for y in K.yerlesimler:
			if y["sahip"] == "Sen":
				y["sahip"] = hukumdar(k)
				for alan in ["vergi", "insaat", "kent", "timar"]:
					y.erase(alan)
				K.Halk.temizle(y)
		K.oyuncu_krallik = -1
		K.statu = "bagimsiz"
		K.haber("Gün %d: Tahtın için kalkan sancaklar düştü. Sağ kalanlarınla yeniden yoldasın." % K.gun())
	_kapat(k)
	var gitti: bool = not o.is_empty() and not o.get("esir", false)
	if gitti:
		_surgune(o, k)
	K.haber("Gün %d: %s krallığındaki ayaklanma bastırıldı. %sÖteki lordlar yeniden yemin etti." % [K.gun(), K.kr(k)["ad"], "%s sürgüne gitti. " % t["lider"] if gitti else ""])
	if yanda:
		K.iliski_degistir(k, -30)

static func _kopus() -> void:
	var K := Kampanya
	var t := taraf()
	if t.get("prens", false) and K.oyuncu_krallik == ASI:
		_prens_kazandi(false)
		return
	K.savaslar = K.savaslar.filter(func(s): return not (ic(s) and (int(s[0]) == int(t["ana"]) or int(s[1]) == int(t["ana"]))))
	t["hal"] = "kopuk"
	t["gun"] = K.gun()
	for o in K.ordular:
		if o["tur"] == "lord" and int(o["krallik"]) in [ASI, int(t["ana"])] and o["durum"] in ["kusat", "kovala"]:
			o["durum"] = "bekle"
			o["yol"] = PackedVector2Array()
			o["kusat_sure"] = 0.0
	K.haber("Gün %d: %s kendi beyliğini ilan etti, %s bunu tanıdı. Haritada yeni bir sınır var." % [K.gun(), t["lider"], K.kr(int(t["ana"]))["ad"]])

static func prens_savasi() -> bool:
	return taraf().get("prens", false) and Kampanya.oyuncu_krallik == ASI

## Prens tahtı ancak kendi aldığı bir kaleyle isteyebilir.
static func prens_kalesi() -> bool:
	return kaleler(ASI).any(func(y): return y["sahip"] == "Sen")

static func asi_orani() -> float:
	var a := Kampanya.krallik_gucu(ASI)
	if prens_savasi() and Kampanya.oyuncu().get("durum", "") != "yenik":  # prensin kendi ordusu da tahtın payıdır
		a += Kampanya.guc(Kampanya.oyuncu())
	return a / maxf(1.0, a + Kampanya.krallik_gucu(ana()))

## Asilerin önderi; saf değiştirmişse boş
static func _onder() -> Dictionary:
	var o := _lord(taraf().get("lider", ""))
	return o if not o.is_empty() and int(o["krallik"]) == ASI else {}

static func _coktu() -> void:
	taraf()["hal"] = "karar"
	taraf()["gun"] = Kampanya.gun()
	Kampanya.haber("Gün %d: Ayaklanma çöktü. Lordlar kaderini bekliyor. Krallık sayfasından kararını ver." % Kampanya.gun())

## Kampanya.esir_al içinden: önder yakalandığı an ayaklanma çöker
static func esir_dustu(d: Dictionary) -> void:
	if taraf().get("hal", "") == "savas" and ana() == Kampanya.OYUNCU_K and is_same(d, _onder()):
		_coktu()

## Sahipsiz kalan beylik en yakın krallığa bağlanır.
static func _komsuya_baglan() -> void:
	var K := Kampanya
	var ks: Array = range(8).filter(func(i): return K.yasiyor(i))
	if ks.is_empty():
		return
	var l: Array = lordlar(ASI)
	var p: Vector2 = l[0]["konum"] if not l.is_empty() else Vector2.ZERO
	ks.sort_custom(func(a, b): return (K.kr(a)["merkez"] as Vector2).distance_to(p) < (K.kr(b)["merkez"] as Vector2).distance_to(p))
	K.haber("Gün %d: %s, %s krallığına bağlandı." % [K.gun(), taraf()["lider"], K.kr(ks[0])["ad"]])
	_kapat(ks[0])

static func _taraf_gunu() -> void:
	var K := Kampanya
	var t := taraf()
	if t.is_empty():
		return
	var k: int = t["ana"]
	var benim: bool = k == K.OYUNCU_K and K.Yonetim.kral()
	if k == K.OYUNCU_K and not benim:
		_komsuya_baglan()
		return
	var asi := kaleler(ASI).size()
	var lider := _onder()
	var prens: bool = prens_savasi() and t["hal"] == "savas"
	if (lider.is_empty() or (prens and lider.get("esir", false))) and t["hal"] != "karar" and asi > 0:  # önder saf değiştirdi ya da öldü
		var l: Array = lordlar(ASI).filter(func(o): return not o.get("esir", false))
		if not l.is_empty():
			l.sort_custom(func(a, b): return Kampanya.guc(a) > Kampanya.guc(b))
			lider = l[0]
			t["lider"] = lider["ad"]
			K.haber("Gün %d: Asilerin başına %s geçti." % [K.gun(), t["lider"]])
	var sure: int = K.gun() - int(t["gun"])
	if t["hal"] == "karar":
		if sure >= 10:
			karar("affet")
		return
	if prens and asi in [1, 2] and not t.get("uyari", false):
		t["uyari"] = true
		K.haber("Gün %d: Elinizde yalnız %d kale kaldı. Onlar da düşerse taht savaşın biter." % [K.gun(), asi])
	if (lider.is_empty() and not prens) or asi == 0 or (not prens and t["hal"] == "savas" and lider.get("esir", false)):
		if benim:
			_coktu()
		else:
			_bastirildi()
		return
	if t["hal"] == "kopuk":
		if benim:
			if sure >= BEYLIK_SURE and not K.savasta(k, ASI) and randf() < 0.02:
				_komsuya_baglan()
			return
		if sure < 40:
			return
		if K.yikik.has(k) or kaleler(k).is_empty():
			_taht_degisti()
		elif randf() < 0.02:
			K.haber("Gün %d: %s ve %s sancaklarını yeniden birleştirdi." % [K.gun(), t["lider"], K.kr(k)["ad"]])
			_kapat(k)
		return
	if benim:
		var b: String = K.Yonetim.durum()["baskent"]
		if b != "" and int(K.yerlesim_bul(b).get("krallik", -1)) == ASI:
			_mesruiyet(-20.0)
			_kopus()
		return
	if kaleler(k).is_empty():
		_taht_degisti()
		return
	if t.get("prens", false) and K.oyuncu_krallik == ASI:
		# Prensin savaşını zar değil güç bitirir
		if sure >= 20 and asi_orani() >= 0.55 and prens_kalesi():
			_taht_degisti()
		elif sure >= 60:
			if asi_orani() >= 0.3 and prens_kalesi():
				_kopus()
			else:
				_bastirildi()
		return
	if sure >= 25 and randf() < 0.06:
		var p := clampf(asi_orani() + 0.06 * (int(t["yardim"]["asi"]) - int(t["yardim"]["tac"])), 0.05, 0.95)
		var z := randf()
		if z < p * 0.7:
			_taht_degisti()
		elif z < p * 0.7 + 0.2:
			_kopus()
		else:
			_bastirildi()

# ---------------------------------------------------------------- sürgün prens (0.70)

## Tahtını hâlâ isteyebilir mi (oyun onu kendiliğinden başka bir krallığa kral yapmasın)
static func taht_umudu() -> bool:
	return Kampanya.Gecmis.etki("taht") > 0.0 and _ayrilabilir(clampi(Kampanya.oyuncu_koken, 0, 7))

static func taht_engeli() -> String:
	var K := Kampanya
	var G := K.Gecmis
	var k: int = clampi(K.oyuncu_koken, 0, 7)
	if G.etki("taht") <= 0.0:
		return "Bir taht iddian yok."
	if K.statu != "bagimsiz":
		return "Tahtını istemek için kimseye bağlı olmamalısın."
	if not _ayrilabilir(k):
		return "%s tahtı artık istenecek halde değil." % K.kr(k)["ad"]
	if var_mi():
		return "Dünyada başka bir ayrılık sürüyor, sıranı bekle."
	if K.gun() < int(durum()["gun"]):
		return "Eski dostların %d gün daha hazırlanmak istiyor." % (int(durum()["gun"]) - K.gun())
	if K.un < G.TAHT_UN:
		return "En az %d ün gerekli (şu an %d)." % [G.TAHT_UN, K.un]
	if K.altin < G.TAHT_BEDEL:
		return "%d altın gerekli." % G.TAHT_BEDEL
	return ""

## Prens sancağını kaldırır: kökenindeki krallık bölünür, oyuncu asilerin yanında savaşır.
static func taht_iste() -> String:
	var K := Kampanya
	if taht_engeli() != "":
		return taht_engeli()
	var k: int = clampi(K.oyuncu_koken, 0, 7)
	if not yz_ayaklan(k):
		return "Kimse sancağının altına gelmedi."
	K.Maliye.isle("diplomasi", -K.Gecmis.TAHT_BEDEL)
	taraf()["prens"] = true
	taraf()["saf"] = true
	for o in lordlar(ASI):  # dostların hazırlıklı gelir
		var ek: Dictionary = K.krallik_birligi(ASI, 10)
		for b in ek:
			o["birlik"][b] = int(o["birlik"].get(b, 0)) + ek[b]
	K.statu = "vasal"
	K.oyuncu_krallik = ASI
	K.kisisel_dusman.clear()
	K.iliski_degistir(k, -40)
	K.haber("Gün %d: Tahtını geri istedin! %s ve eski dostların sancağının altında toplandı." % [K.gun(), taraf()["lider"]])
	return ""

## tam: bütün krallık senin; değilse yalnız elindeki yarı.
static func _prens_kazandi(tam: bool) -> void:
	var K := Kampanya
	var k := ana()
	var eski := _lord(hukumdar(k)) if tam else {}
	var ad: String = K.kr(k)["ad"]
	K.krallik_kur(ad if tam else "Yeni " + ad)
	if tam:
		var kral := hukumdar(k)
		for y in K.yerlesimler:
			if K.yer_krallik(y) == k:
				if y["sahip"] == kral:
					y["sahip"] = "Sen"
				_yer(y, K.OYUNCU_K)
		if not eski.is_empty() and int(eski["krallik"]) == k:
			K.ordular.erase(eski)
		for o in lordlar(k):
			_lord_tasi(o, K.OYUNCU_K)
			if o.get("esir", false):
				K._serbest(o, 24.0)
			K.Soylular.kayit(o["ad"])["bag"] = 45.0
		K.savaslar = K.savaslar.filter(func(s): return int(s[0]) != k and int(s[1]) != k)
		if not K.yikik.has(k):
			K.yikik.append(k)
	for o in lordlar(ASI):
		K.Soylular.kayit(o["ad"])["bag"] = 65.0
	_kapat(K.OYUNCU_K)
	if not K.yerlesimler.any(func(y): return int(y["krallik"]) == K.OYUNCU_K and y["sahip"] == "Sen"):
		var l := kaleler(K.OYUNCU_K)
		if not l.is_empty():
			l[0]["sahip"] = "Sen"
	K.un += 30
	K.haber("Gün %d: %s" % [K.gun(), "Babanın tahtına oturdun. %s artık senin!" % ad if tam else "%s ikiye bölündü. Senin yarında senin sancağın dalgalanıyor." % ad])

# ---------------------------------------------------------------- oyuncunun kararları

## Ayaklanma çöktükten sonra: "affet", "surgun", "musadere"
static func karar(ne: String) -> String:
	var K := Kampanya
	var t := taraf()
	if t.get("hal", "") != "karar" or not ne in ["affet", "surgun", "musadere"]:
		return "Karar bekleyen kimse yok."
	var adlar: Array = lordlar(ASI).map(func(o): return o["ad"])
	var lider := _onder()
	_kapat(K.OYUNCU_K)
	if ne != "affet" and not lider.is_empty():
		_surgune(lider, K.OYUNCU_K)
		adlar.erase(t["lider"])
	for ad in adlar:
		if K.Soylular.lord(ad).is_empty():
			continue
		var kay: Dictionary = K.Soylular.kayit(ad)
		kay["bag"] = {"affet": 56.0, "surgun": 46.0, "musadere": 34.0}[ne]
		kay["ihsan"] = {"affet": 15.0, "surgun": 5.0, "musadere": -20.0}[ne]
		if ne == "musadere":
			for y in K.Soylular.toprak(ad):
				y["sahip"] = "Sen"
				y.erase("timar")
	_mesruiyet({"affet": 2.0, "surgun": 6.0, "musadere": 8.0}[ne])
	if ne == "musadere":
		K.destek = maxi(0, K.destek - 6)
	K.haber("Gün %d: %s" % [K.gun(), {"affet": "Asileri affettin. Krallık yeniden tek sancak altında.", "surgun": "%s sürgüne gönderildi, ötekiler yeniden yemin etti." % t["lider"], "musadere": "Asilerin toprağına el koydun. %s sürgünde." % t["lider"]}[ne]])
	return ""

## Oyuncunun krallığından kopanı tanımak: savaş biter, toprak onlarda kalır.
static func tani() -> String:
	var t := taraf()
	if t.get("hal", "") != "savas" or int(t["ana"]) != Kampanya.OYUNCU_K:
		return "Tanınacak bir kopuş yok."
	if Kampanya.gun() < int(t["teklif"]):
		return "Asiler %d gün sonra masaya oturur." % (int(t["teklif"]) - Kampanya.gun())
	_mesruiyet(-12.0)
	_kopus()
	return ""

static func birlesme_bedeli() -> int:
	return 300 + 200 * kaleler(ASI).size()

static func birlesme_sansi() -> float:
	var m := float(Kampanya.taht.get("mesruiyet", 0.0))
	return clampf(0.1 + m / 160.0 + (0.5 - asi_orani()) * 0.6, 0.05, 0.9)

## Kopan beyliği sözle geri almak
static func birles() -> String:
	var K := Kampanya
	var t := taraf()
	if t.get("hal", "") != "kopuk" or int(t["ana"]) != K.OYUNCU_K:
		return "Birleşecek bir beylik yok."
	if K.savasta(K.OYUNCU_K, ASI):
		return "Önce savaş bitmeli."
	if K.gun() < int(t["teklif"]):
		return "%d gün sonra yeniden sorabilirsin." % (int(t["teklif"]) - K.gun())
	if K.altin < birlesme_bedeli():
		return "%d altın gerekli." % birlesme_bedeli()
	t["teklif"] = K.gun() + 15
	if randf() >= birlesme_sansi():
		return "%s teklifini geri çevirdi. Altının sende kaldı." % t["lider"]
	K.Maliye.isle("diplomasi", -birlesme_bedeli())
	_kapat(K.OYUNCU_K)
	_mesruiyet(12.0)
	K.haber("Gün %d: %s yeniden sana yemin etti. Krallık birleşti." % [K.gun(), t["lider"]])
	return ""

## Kopan beyliğe savaş açmak
static func geri_al() -> String:
	var K := Kampanya
	var t := taraf()
	if t.get("hal", "") != "kopuk" or int(t["ana"]) != K.OYUNCU_K or K.savasta(K.OYUNCU_K, ASI):
		return "Savaş açılamaz."
	t["hal"] = "savas"
	t["gun"] = K.gun()
	t["teklif"] = K.gun() + TEKLIF_GUN
	K.savaslar.append([K.OYUNCU_K, ASI, K.gun(), 0, 0])
	K.haber("Gün %d: %s üstüne yürüyorsun. Kendi toprağın olduğu için kimse yadırgamadı." % [K.gun(), t["lider"]])
	return ""

## Yabancı iç savaşta bir tarafa altın ve adam yollamak
static func yardim_et(kime: String) -> String:
	var K := Kampanya
	var t := taraf()
	if t.get("hal", "") != "savas" or int(t["ana"]) == K.OYUNCU_K or not kime in ["asi", "tac"]:
		return "Yardım edilecek bir savaş yok."
	if int(t["yardim_gun"]) > 0 and K.gun() < int(t["yardim_gun"]) + YARDIM_ARA:
		return "%d gün sonra yeniden yardım yollayabilirsin." % (int(t["yardim_gun"]) + YARDIM_ARA - K.gun())
	if int(t["yardim"][kime]) >= 3:
		return "Bu tarafa yeterince yardım ettin."
	if K.altin < YARDIM_BEDEL:
		return "%d altın gerekli." % YARDIM_BEDEL
	K.Maliye.isle("diplomasi", -YARDIM_BEDEL)
	t["yardim_gun"] = K.gun()
	t["yardim"][kime] = int(t["yardim"][kime]) + 1
	var k: int = ASI if kime == "asi" else int(t["ana"])
	var l: Array = lordlar(k).filter(func(o): return o.get("durum", "") != "yenik" and not o.get("esir", false))
	if not l.is_empty():
		var ek: Dictionary = K.krallik_birligi(k, 15)
		for b in ek:
			l[0]["birlik"][b] = int(l[0]["birlik"].get(b, 0)) + ek[b]
	K.iliski_degistir(k, 8)
	K.iliski_degistir(int(t["ana"]) if kime == "asi" else ASI, -12)
	K.haber("Gün %d: %s tarafına altın ve on beş adam yolladın." % [K.gun(), K.kr(k)["ad"]])
	return ""

## Vasal ya da paralı askerken krallığında iç savaş: taraf değiştir
static func saf_degistir() -> String:
	var K := Kampanya
	var t := taraf()
	if t.get("hal", "") != "savas" or K.statu != "vasal" or int(t["ana"]) == K.OYUNCU_K or not K.oyuncu_krallik in [int(t["ana"]), ASI]:
		return "Seçecek bir taraf yok."
	if t.get("saf", false):
		return "İkinci kez saf değiştirene kimse güvenmez."
	t["saf"] = true
	var eski: int = K.oyuncu_krallik
	var yeni: int = ASI if eski != ASI else int(t["ana"])
	K.oyuncu_krallik = yeni
	for y in K.yerlesimler:
		if y["sahip"] == "Sen" and int(y["krallik"]) == eski:
			_yer(y, yeni)
	K.haber("Gün %d: Sancağını %s tarafına diktin." % [K.gun(), K.kr(yeni)["ad"]])
	return ""

# ---------------------------------------------------------------- sürgünler

static func surgun_bul(ad: String) -> Dictionary:
	for s in durum()["surgun"]:
		if s["ad"] == ad:
			return s
	return {}

## Kendi sürgününü affet ya da yabancı iddiacıyı saraya al
static func surgun_al(ad: String) -> String:
	var K := Kampanya
	var s := surgun_bul(ad)
	if s.is_empty() or not K.Yonetim.kral():
		return "Böyle bir sürgün yok."
	if int(s["k"]) == K.OYUNCU_K:
		var y: Array = K.yerlesimler.filter(func(x): return int(x["krallik"]) == K.OYUNCU_K)
		if y.is_empty():
			return "Dönecek toprak yok."
		if af_kalan(s) > 0:
			return "%d gün sonra affedebilirsin." % af_kalan(s)
		if not _lord(ad).is_empty() or not K.Yoldas.bul(ad).is_empty():
			durum()["surgun"].erase(s)
			return "%s zaten geri dönmüş." % ad
		durum()["surgun"].erase(s)
		_lord_kur(s, K.OYUNCU_K, y[0]["konum"])
		K.Soylular.kayit(ad)["bag"] = 42.0
		K.haber("Gün %d: %s sürgünden döndü ve sana yeniden yemin etti." % [K.gun(), ad])
		return ""
	if s["sarayda"]:
		return "Zaten sarayında."
	if not K.yasiyor(int(s["k"])):
		return "Geri isteyeceği bir taht kalmadı."
	if durum()["surgun"].any(func(x): return x["sarayda"]):
		return "Sarayında zaten bir iddiacı var."
	if K.altin < SARAY_BEDEL:
		return "%d altın gerekli." % SARAY_BEDEL
	K.Maliye.isle("diplomasi", -SARAY_BEDEL)
	s["sarayda"] = true
	K.iliski_degistir(int(s["k"]), -10)
	K.Diplomasi.neden_ekle(int(s["k"]), "iddia")
	K.haber("Gün %d: %s tahtını arayan %s sarayına yerleşti." % [K.gun(), K.kr(int(s["k"]))["ad"], ad])
	return ""

static func af_kalan(s: Dictionary) -> int:
	return maxi(0, AF_BEKLEME - (Kampanya.gun() - int(s["gun"])))

## Saraydaki iddiacıya yol vermek
static func yolcu_et(ad: String) -> String:
	var s := surgun_bul(ad)
	if s.is_empty() or not s["sarayda"]:
		return "Sarayında böyle biri yok."
	s["sarayda"] = false
	return ""

static func kiskirt_engeli(s: Dictionary) -> String:
	if s.is_empty() or not s["sarayda"]:
		return "Önce iddiacıyı sarayına al."
	if var_mi():
		return "Dünyada zaten bir iç savaş ya da ayrılık sürüyor."
	if Kampanya.gun() < int(durum()["gun"]):
		return "Lordlar yeni bir ayaklanmaya hazır değil, %d gün bekle." % (int(durum()["gun"]) - Kampanya.gun())
	if not _ayrilabilir(int(s["k"])):
		return "Ona katılacak kadar lord ve kale yok."
	if Kampanya.altin < KISKIRT_BEDEL:
		return "%d altın gerekli." % KISKIRT_BEDEL
	return ""

## İddiacıyı orduyla geri yolla: kendi krallığında iç savaş çıkar
static func kiskirt(ad: String) -> String:
	var K := Kampanya
	var s := surgun_bul(ad)
	if kiskirt_engeli(s) != "":
		return kiskirt_engeli(s)
	var k: int = s["k"]
	if not iddiaci_don(s):
		return "Yanına kimse gelmedi, altının sende kaldı."
	K.Maliye.isle("diplomasi", -KISKIRT_BEDEL)
	taraf()["yardim"]["asi"] = 1
	K.iliski_degistir(k, -25)
	K.Diplomasi.guven_ekle(k, -20.0)
	return ""

# ---------------------------------------------------------------- gün

static func gunluk() -> void:
	_taraf_gunu()
	_hizip_gunu()
	_yz_gunu()
	var sg: Array = Kampanya.icsavas.get("surgun", [])
	for s in sg.duplicate():
		if int(s["k"]) < 8 and not Kampanya.yasiyor(int(s["k"])):
			sg.erase(s)
	for s in sg:  # saraydaki iddiacı savaş nedenini diri tutar
		if s["sarayda"] and Kampanya.yasiyor(int(s["k"])):
			Kampanya.Diplomasi.neden_ekle(int(s["k"]), "iddia")
