extends RefCounted
## 0.66 soylular: lordların bağlılığı ve huyu, saray koltukları, istekler, krallık vergisi, tımar ve veraset.
## Durum Kampanya.soylular sözlüğünde, yalnız oyuncu kralken. Koltuklar boş, krallık vergisi yok ve
## bağlılık 50 iken eski krallığın sayıları değişmez.

const HUYLAR := {
	"hirsli": ["Hırslı", "Koltuğu her şeyden çok ister"], "sadik": ["Sadık", "Zor küser"],
	"acgozlu": ["Açgözlü", "Krallık vergisinden iki kat rahatsız olur"], "savasci": ["Savaşçı", "Savaşta coşar, barışta sıkılır"],
	"barisci": ["Barışçı", "Savaş uzadıkça soğur"], "gururlu": ["Gururlu", "Toprağı olmayan sofraya oturmaz"],
}
## Koltuk: ad, etkisi (Yonetim.etki adları), açıklama
const KOLTUKLAR := {
	"komutan": ["Başkomutan", {"ordu": 6, "lord_asker": 3}], "yargic": ["Başyargıç", {"guvenlik": 5, "mesruiyet": 5}],
	"sansolye": ["Şansölye", {"ikna": 8}], "defterdar": ["Başdefterdar", {"vergi": 5}], "kahya": ["Saray kâhyası", {"halk": 4, "moral": 3}],
}
const VERGI := [["Yok", 0.0, 0.0], ["Onda bir", 0.1, -6.0], ["Beşte bir", 0.2, -14.0]]
const VERASET := {
	"buyuk": ["En büyük kan", "Taht sıradaki varise geçer. Tartışma çıkmaz, seçim hakkın da yoktur."],
	"secilen": ["Hükümdarın sözü", "Varisi sen seçersin. Seçilmeyenler küser: devirde meşruiyet 8, lordların bağlılığı 5 azalır."],
	"meclis": ["Meclisin sözü", "Varisi lordların seçer. En az üç lordun varsa devirde halk desteği 10 az kaybedilir, lordlar yeni hükümdarı benimser."],
}
## Varis huyu: ad, devir günü etkisi
const VARIS_HUYU := {
	"savasci": ["Savaşçı", "moral +15", {"moral": 15}], "alim": ["Âlim", "meşruiyet +10", {"mesruiyet": 10}],
	"comert": ["Cömert", "halk desteği +12, 200 altın dağıtır", {"destek": 12, "altin": -200}], "tutumlu": ["Tutumlu", "+300 altın", {"altin": 300}],
	"sevilen": ["Sevilen", "lordların bağlılığı +10", {"bag": 10}],
}
const ISTEK_SURE := 10
const ISTEK_ARA := 14
const KOLTUK_ARA := 10
const TIMAR_ARA := 20       # verilen tımar bu kadar gün geri alınmaz
const VERGI_ARA := 15       # vergi bu kadar gün yeniden artmaz
const HEDIYE := 100
const KUSKUN := 25.0
const KOPUS := 12.0

static func varsayilan() -> Dictionary:
	return {"lord": {}, "koltuk": {}, "koltuk_gun": {}, "vergi": 0, "veraset": "buyuk", "istek": {}, "istek_gun": 0, "vergi_gun": -999}

static func durum() -> Dictionary:
	if Kampanya.soylular.is_empty():
		Kampanya.soylular = varsayilan()
		Kampanya.soylular["istek_gun"] = Kampanya.gun() + ISTEK_ARA
	return Kampanya.soylular

static func _s(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	var d := varsayilan()
	if not v is Dictionary:
		return d
	if v.get("lord") is Dictionary:
		for ad in v["lord"]:
			var l = v["lord"][ad]
			if ad is String and l is Dictionary:
				d["lord"][ad] = {"bag": _s(l.get("bag"), 0, 100, 50), "ihsan": _s(l.get("ihsan"), -60, 60, 0)}
	for k in KOLTUKLAR:
		if v.get("koltuk") is Dictionary and v["koltuk"].get(k) is String:
			d["koltuk"][k] = v["koltuk"][k]
		if v.get("koltuk_gun") is Dictionary:
			d["koltuk_gun"][k] = int(_s(v["koltuk_gun"].get(k), -999, Kampanya.gun(), -999))
	d["vergi"] = int(_s(v.get("vergi"), 0, 2, 0))
	d["vergi_gun"] = int(_s(v.get("vergi_gun"), -999, Kampanya.gun(), -999))
	if VERASET.has(v.get("veraset")):
		d["veraset"] = v["veraset"]
	d["istek_gun"] = int(_s(v.get("istek_gun"), 0, Kampanya.gun() + 60, 0))
	var i = v.get("istek")
	if i is Dictionary and i.get("lord") is String and ISTEKLER.has(i.get("tur")) and i.get("yer", "") is String and (i["tur"] != "koltuk" or KOLTUKLAR.has(i.get("yer", ""))):
		d["istek"] = {"lord": i["lord"], "tur": i["tur"], "yer": i.get("yer", ""), "gun": int(_s(i.get("gun"), 0, Kampanya.gun(), 0))}
	return d

# ---------------------------------------------------------------- lordlar

static func lordlar() -> Array:
	return Kampanya.lordlarim().filter(func(o): return not o.get("esir", false))

static func lord(ad: String) -> Dictionary:
	for o in Kampanya.lordlarim():
		if o["ad"] == ad:
			return o
	return {}

static func huy(ad: String) -> String:
	return HUYLAR.keys()[absi(hash("huy:" + ad)) % HUYLAR.size()]

static func kayit(ad: String) -> Dictionary:
	var d := durum()
	if not d["lord"].has(ad):
		d["lord"][ad] = {"bag": 50.0, "ihsan": 0.0}
	return d["lord"][ad]

static func bag(ad: String) -> float:
	return float(Kampanya.soylular.get("lord", {}).get(ad, {}).get("bag", 50.0))

static func toprak(ad: String) -> Array:
	return Kampanya.yerlesimler.filter(func(y): return y["sahip"] == ad)

static func koltugu(ad: String) -> String:
	for k in Kampanya.soylular.get("koltuk", {}):
		if Kampanya.soylular["koltuk"][k] == ad:
			return k
	return ""

static func bag_kalemleri(ad: String) -> Array:
	var K := Kampanya
	var h := huy(ad)
	var n := toprak(ad).size()
	var t := -10.0 if n == 0 else minf(14.0, 2.0 + n * 4.0)
	var savas: bool = K.krallik_savasta(K.OYUNCU_K)
	var k: Array = [["Yemin", 50.0], ["Toprağı yok" if n == 0 else "Toprağı", t * (1.8 if h == "gururlu" else 1.0)],
		["Koltuk", (0.0 if koltugu(ad) == "" else 12.0) * (1.6 if h == "hirsli" else 1.0)], ["Krallık vergisi", float(VERGI[int(durum()["vergi"])][2]) * (2.0 if h == "acgozlu" else 1.0)],
		["Meşruiyetin", (float(K.Yonetim.durum()["mesruiyet"]) - 40.0) * 0.2 if K.Yonetim.durum()["kuruldu"] else 0.0],
		["Yönetim ve kanunlar", K.Yonetim.etki("soylu") * 0.6], ["Akrabaları sarayında", minf(8.0, K.Aileler.akrabalar(ad).filter(func(o): return o["krallik"] == K.OYUNCU_K).size() * 4.0)],
		["Huyu", {"sadik": 10.0, "hirsli": -5.0, "savasci": 8.0 if savas else -4.0, "barisci": -8.0 if savas else 5.0}.get(h, 0.0)], ["Son günlerin hatırı", float(kayit(ad)["ihsan"])]]
	return k.filter(func(x): return absf(x[1]) >= 0.5)

static func bag_hedefi(ad: String) -> float:
	return clampf(bag_kalemleri(ad).reduce(func(t, x): return t + float(x[1]), 0.0), 0.0, 100.0)

static func hatir(ad: String, n: float) -> void:
	var k := kayit(ad)
	k["ihsan"] = clampf(float(k["ihsan"]) + n, -60.0, 60.0)
	k["bag"] = clampf(float(k["bag"]) + n * 0.4, 0.0, 100.0)

static func bag_adi(b: float) -> String:
	if b < KOPUS: return "kopmak üzere"
	if b < KUSKUN: return "küskün"
	if b < 45.0: return "mesafeli"
	return "bağlı" if b < 75.0 else "can yoldaşı"

static func hediye(ad: String) -> String:
	var K := Kampanya
	if lord(ad).is_empty():
		return "Böyle bir lordun yok."
	if float(kayit(ad)["ihsan"]) >= 24.0:
		return "%s armağana doymuş, biraz zaman geçsin." % ad
	if K.altin < HEDIYE:
		return "%d altın gerekli." % HEDIYE
	K.Maliye.isle("sehir", -HEDIYE)
	hatir(ad, 10.0)
	return ""

# ---------------------------------------------------------------- tımar

static func verilebilir() -> Array:
	var K := Kampanya
	return K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["krallik"] == K.OYUNCU_K and not K.Halk.isyanda(y) and not K.Yonetim.baskent_mi(y))

static func toprak_ver(ad: String, y: Dictionary) -> String:
	var K := Kampanya
	if lord(ad).is_empty():
		return "Böyle bir lordun yok."
	if not verilebilir().any(func(z): return is_same(z, y)):
		return "Bu toprak verilemez."
	y["sahip"] = ad
	y.erase("vergi")
	y.erase("insaat")
	y["timar"] = {"lord": ad, "gun": K.gun()}  # kentin hali silinmez: ver-al ile sorun çözülmez
	hatir(ad, {"koy": 10.0, "kale": 18.0, "sehir": 26.0}[y["tur"]])
	K.haber("Gün %d: %s, %s tımarını aldı." % [K.gun(), ad, y["ad"]])
	return ""

## Yalnız senin verdiğin tımar geri alınır; lordun getirdiği toprak onundur.
static func geri_engeli(y: Dictionary) -> String:
	var t = y.get("timar")
	if not t is Dictionary or t.get("lord", "") != y.get("sahip", "?"):
		return "Bu toprak lordun kendi mülkü, geri alınamaz."
	var kalan := int(_s(t.get("gun"), -999, Kampanya.gun(), 0)) + TIMAR_ARA - Kampanya.gun()
	return "Tımar %d gün sonra geri alınabilir." % kalan if kalan > 0 else ""

static func toprak_al(y: Dictionary) -> String:
	var K := Kampanya
	var ad: String = y.get("sahip", "")
	if not K.Yonetim.kral() or y.get("krallik", -1) != K.OYUNCU_K or lord(ad).is_empty():
		return "Bu toprak geri alınamaz."
	if geri_engeli(y) != "":
		return geri_engeli(y)
	y["sahip"] = "Sen"
	y.erase("timar")
	hatir(ad, -40.0)
	for o in lordlar():
		if o["ad"] != ad:
			hatir(o["ad"], -5.0)
	K.haber("Gün %d: %s tımarını %s elinden geri aldın. Öteki lordlar bunu not etti." % [K.gun(), y["ad"], ad])
	return ""

# ---------------------------------------------------------------- saray koltukları

static func sahip_gecerli(ad: String) -> bool:
	return ad != "" and (not lord(ad).is_empty() and not lord(ad).get("esir", false) or not Kampanya.Yoldas.bul(ad).is_empty())

## Yetenek 1..3: kişinin adından; o işin ehli yoldaş hep 3'tür.
static func yetenek(ad: String, koltuk: String) -> int:
	var kisi: Array = Kampanya.Yoldas.KISILER.get(ad, [])
	if not kisi.is_empty() and kisi[1] == {"komutan": "maresal", "sansolye": "elci", "defterdar": "hazinedar", "kahya": "levazim"}.get(koltuk, "?"):
		return 3
	return 1 + absi(hash(koltuk + ":" + ad)) % 3

static func koltuk_adaylari(koltuk: String) -> Array:
	var l: Array = lordlar().map(func(o): return o["ad"]) + Kampanya.yoldaslar.map(func(x): return x["ad"])
	l = l.filter(func(a): return koltugu(a) == "" or koltugu(a) == koltuk)
	l.sort_custom(func(a, b): return yetenek(a, koltuk) > yetenek(b, koltuk))
	return l

static func koltuk_ver(koltuk: String, ad: String) -> String:
	var K := Kampanya
	var d := durum()
	if not K.Yonetim.kral() or not KOLTUKLAR.has(koltuk):
		return "Koltuğu yalnız hükümdar dağıtır."
	var eski: String = d["koltuk"].get(koltuk, "")
	if ad == eski:
		return "Koltuk zaten onda."
	var kalan := int(d["koltuk_gun"].get(koltuk, -999)) + KOLTUK_ARA - K.gun()
	if eski != "" and kalan > 0:
		return "Bu koltuk %d gün daha değişemez." % kalan
	if ad != "" and (not sahip_gecerli(ad) or koltugu(ad) != ""):
		return "%s bu koltuğa oturamaz." % ad
	if eski != "" and not lord(eski).is_empty():
		hatir(eski, -20.0)
	d["koltuk_gun"][koltuk] = K.gun()
	if ad == "":
		d["koltuk"].erase(koltuk)
		return ""
	d["koltuk"][koltuk] = ad
	if not lord(ad).is_empty():
		hatir(ad, 8.0)
	K.haber("Gün %d: %s artık %s." % [K.gun(), ad, KOLTUKLAR[koltuk][0].to_lower()])
	return ""

static func koltuk_etkisi(koltuk: String, ad: String) -> Dictionary:
	var c: float = [0.6, 1.0, 1.4][yetenek(ad, koltuk) - 1]
	var e := {}
	for k in KOLTUKLAR[koltuk][1]:
		e[k] = roundf(float(KOLTUKLAR[koltuk][1][k]) * c)
	return e

## Yonetim.etki'ye eklenir.
static func etki(ad: String) -> float:
	var t := 0.0
	for k in Kampanya.soylular.get("koltuk", {}):
		if KOLTUKLAR[k][1].has(ad):
			t += float(koltuk_etkisi(k, Kampanya.soylular["koltuk"][k]).get(ad, 0.0))
	return t

# ---------------------------------------------------------------- krallık vergisi

static func krallik_vergisi() -> int:
	var K := Kampanya
	if K.soylular.is_empty() or not K.Yonetim.kral():
		return 0
	var oran: float = VERGI[int(durum()["vergi"])][1]
	if oran <= 0.0:
		return 0
	var adlar: Array = lordlar().map(func(o): return o["ad"])
	var t := 0.0
	for y in K.yerlesimler:
		if y["krallik"] == K.OYUNCU_K and adlar.has(y["sahip"]):
			t += K.vergi_geliri(y) * oran
	return roundi(t)

static func vergi_sec(i: int) -> String:
	if not Kampanya.Yonetim.kral() or i < 0 or i > 2:
		return "Krallık vergisini yalnız hükümdar koyar."
	var d := durum()
	var kalan := int(d["vergi_gun"]) + VERGI_ARA - Kampanya.gun()
	if i > int(d["vergi"]) and kalan > 0:
		return "Vergiyi %d gün sonra artırabilirsin." % kalan
	if i != int(d["vergi"]):
		d["vergi_gun"] = Kampanya.gun()
	d["vergi"] = i
	return ""

# ---------------------------------------------------------------- istekler

const ISTEKLER := {
	"altin": "\"Askerimin çizmesi delik, haşmetlim. Yüz elli altın bu kışı çıkarır.\"",
	"toprak": "\"Sofranda yerim var, haritada yok. Bana %s yeter.\"",
	"koltuk": "\"Sarayında boş bir koltuk duruyor: %s. Boş koltuk toz tutar, ben tutmam.\"",
	"vergi": "\"Krallık vergisi tımarımı kuruttu. Bir kademe insin, dua edelim.\"",
	"esir": "\"Zindanındaki %s akrabam olur. Onu bırak, sana borçlu kalayım.\"",
}
const ISTEK_ALTIN := 150

static func _istek_uygun(ad: String) -> Array:
	var K := Kampanya
	var l: Array = [["altin", ""]]
	if toprak(ad).is_empty() and verilebilir().size() >= 2:
		var v := verilebilir().filter(func(y): return y["tur"] != "sehir")
		if not v.is_empty():
			l.append(["toprak", v[absi(hash(ad + str(K.gun()))) % v.size()]["ad"]])
	if koltugu(ad) == "":
		for k in KOLTUKLAR:
			if not durum()["koltuk"].has(k):
				l.append(["koltuk", k])
				break
	if int(durum()["vergi"]) > 0 and not toprak(ad).is_empty():
		l.append(["vergi", ""])
	for e in K.esirler():
		if K.Aileler.akrabalar(ad).any(func(o): return o["ad"] == e["ad"]):
			l.append(["esir", e["ad"]])
	return l

## "acik", "tamam" (başka yoldan karşılandı) ya da "gecersiz"
static func istek_durumu(i: Dictionary) -> String:
	var K := Kampanya
	var ad: String = i["lord"]
	if lord(ad).is_empty():
		return "gecersiz"
	match i["tur"]:
		"koltuk":
			if koltugu(ad) == i["yer"]: return "tamam"
			return "gecersiz" if koltugu(ad) != "" or durum()["koltuk"].has(i["yer"]) else "acik"
		"toprak":
			if K.yerlesim_bul(i["yer"]).get("sahip", "") == ad: return "tamam"
			return "acik" if verilebilir().any(func(y): return y["ad"] == i["yer"]) else "gecersiz"
		"vergi": return "acik" if int(durum()["vergi"]) > 0 else "tamam"
		"esir": return "acik" if K.esirler().any(func(o): return o["ad"] == i["yer"]) else "gecersiz"
	return "acik"

## Başka yoldan karşılanan ya da artık konusu kalmayan istek cezasız kapanır.
static func istek_tazele() -> void:
	var d := durum()
	if d["istek"].is_empty():
		return
	var h := istek_durumu(d["istek"])
	if h == "acik":
		return
	if h == "tamam":
		hatir(d["istek"]["lord"], 6.0)
	d["istek"] = {}
	d["istek_gun"] = Kampanya.gun() + ISTEK_ARA

static func _istek_gunu() -> void:
	var K := Kampanya
	var d := durum()
	istek_tazele()
	var i: Dictionary = d["istek"]
	if not i.is_empty():
		if K.gun() - int(i["gun"]) >= ISTEK_SURE:
			hatir(i["lord"], -12.0)
			K.haber("Gün %d: %s isteğine yanıt alamadı, gönlü kırıldı." % [K.gun(), i["lord"]])
			d["istek"] = {}
			d["istek_gun"] = K.gun() + ISTEK_ARA
		return
	var l := lordlar()
	if l.is_empty() or K.gun() < int(d["istek_gun"]):
		return
	var ad: String = l[randi() % l.size()]["ad"]
	var u := _istek_uygun(ad)
	var s: Array = u[randi() % u.size()]
	d["istek"] = {"lord": ad, "tur": s[0], "yer": s[1], "gun": K.gun()}
	K.haber("Gün %d: %s senden bir şey istiyor. Taht ekranındaki Soylular sayfasında %d gün içinde yanıtla." % [K.gun(), ad, ISTEK_SURE])

static func istek_metni(i: Dictionary) -> String:
	var m: String = ISTEKLER[i["tur"]]
	return m % (KOLTUKLAR[i["yer"]][0].to_lower() if i["tur"] == "koltuk" else i["yer"]) if "%s" in m else m

static func istek_yanitla(kabul: bool) -> String:
	var K := Kampanya
	var d := durum()
	istek_tazele()
	var i: Dictionary = d["istek"]
	if i.is_empty() or lord(i["lord"]).is_empty():
		d["istek"] = {}
		return "Bekleyen istek yok."
	var ad: String = i["lord"]
	if kabul:
		var h := ""
		match i["tur"]:
			"altin":
				if K.altin < ISTEK_ALTIN:
					h = "%d altın gerekli." % ISTEK_ALTIN
				else:
					K.Maliye.isle("sehir", -ISTEK_ALTIN)
			"toprak": h = toprak_ver(ad, K.yerlesim_bul(i["yer"]))
			"koltuk": h = koltuk_ver(i["yer"], ad)
			"vergi": h = vergi_sec(maxi(0, int(d["vergi"]) - 1))
			"esir":
				var e: Array = K.esirler().filter(func(o): return o["ad"] == i["yer"])
				if e.is_empty():
					h = "Bu esir artık elinde değil."
				else:
					K.esir_birak(e[0])
		if h != "":
			return h
		hatir(ad, 14.0)
	else:
		hatir(ad, -8.0)
	d["istek"] = {}
	d["istek_gun"] = K.gun() + ISTEK_ARA
	return ""

# ---------------------------------------------------------------- meclis oyu

## Kanun oylaması. En az üç lord varsa onlar da oy verir. Döner: [[ad, evet, ikna edilebilir]]
static func oylar(uclu: Array, fark: Dictionary) -> Array:
	var l: Array = [["Halk temsilcisi", uclu[0], false], ["Ordu sözcüsü", uclu[1], false], ["Loncalar", uclu[2], false]]
	var ls := lordlar()
	if ls.size() < 3:
		return l
	var kulis: Array = Kampanya.taht.get("kulis", [])
	for o in ls:
		var evet: bool = _lord_oyu(o["ad"], fark) >= 0.0 or kulis.has(o["ad"])
		l.append([o["ad"], evet, not evet])
	return l

static func _lord_oyu(ad: String, fark: Dictionary) -> float:
	var h := huy(ad)
	var p := (bag(ad) - 45.0) * 0.2 + float(fark.get("soylu", 0.0)) * 1.2 + float(fark.get("lord_asker", 0.0)) * 0.8
	p += float(fark.get("ordu", 0.0)) * (0.5 if h == "savasci" else (-0.4 if h == "barisci" else 0.1))
	p += float(fark.get("halk", 0.0)) * (0.4 if h in ["barisci", "sadik"] else 0.0)
	p += float(fark.get("vergi", 0.0)) * (-0.8 if h == "acgozlu" else 0.2)
	return p + float(fark.get("mesruiyet", 0.0)) * 0.2

static func kulis(ad: String) -> String:
	var K := Kampanya
	if K.altin < 60:
		return "60 altın gerekli."
	if lord(ad).is_empty():
		return "Böyle bir lordun yok."
	if bag(ad) < KUSKUN:
		return "%s seninle konuşmak bile istemiyor." % ad
	if not K.taht.has("kulis"):
		K.taht["kulis"] = []
	if K.taht["kulis"].has(ad):
		return "Sözünü zaten verdi."
	K.Maliye.isle("sehir", -60)
	K.taht["kulis"].append(ad)
	return ""

# ---------------------------------------------------------------- gün

static func gunluk() -> void:
	var K := Kampanya
	if not K.Yonetim.kral():
		if not K.soylular.is_empty():
			K.soylular = {}
		return
	var d := durum()
	for k in d["koltuk"].keys():
		if not sahip_gecerli(d["koltuk"][k]):
			K.haber("Gün %d: %s koltuğu boş kaldı." % [K.gun(), KOLTUKLAR[k][0]])
			d["koltuk"].erase(k)
	var adlar := {}
	for o in lordlar():
		var ad: String = o["ad"]
		adlar[ad] = true
		var k := kayit(ad)
		k["ihsan"] = move_toward(float(k["ihsan"]), 0.0, 0.5)
		var once: float = k["bag"]
		k["bag"] = move_toward(once, bag_hedefi(ad), 1.0)
		if once >= KUSKUN and k["bag"] < KUSKUN:
			K.haber("Gün %d: %s sana küstü. Gönlünü almazsan yeminini bozabilir." % [K.gun(), ad])
		if k["bag"] < KOPUS and not K.IcSavas.hizip_uyesi(ad) and K.taht.get("kuruldu", false) and randf() < 0.04:
			_kop(o)
	for ad in d["lord"].keys():  # ölen, ayrılan
		if not adlar.has(ad) and lord(ad).is_empty():
			d["lord"].erase(ad)
	varis_tazele()
	if K.taht.get("kuruldu", false):  # sayfası taht kurulunca açılır
		_istek_gunu()

## Bağı kopan lord toprağıyla eski krallığına, o yıkıldıysa en yakın yaşayan krallığa geçer.
static func _kop(o: Dictionary) -> void:
	var K := Kampanya
	var a: Dictionary = K.Aileler.bul(o["ad"])
	var hedef: int = a["krallik"] if not a.is_empty() and K.yasiyor(a["krallik"]) else -1
	if hedef < 0:
		var en := INF
		for y in K.yerlesimler:
			var k: int = K.yer_krallik(y)
			if k >= 0 and k != K.OYUNCU_K and (y["konum"] as Vector2).distance_to(o["konum"]) < en:
				en = (y["konum"] as Vector2).distance_to(o["konum"])
				hedef = k
	if hedef < 0:
		return
	var n := 0
	for y in toprak(o["ad"]):
		y["krallik"] = hedef
		n += 1
		if is_instance_valid(HaritaSahne.ornek):
			HaritaSahne.ornek._yerlesim_yenile(y)
	o["krallik"] = hedef
	o.erase("oyuncu_lordu")
	o["emir"] = "serbest"
	if o.get("durum", "") != "yenik":  # yenik lord toparlanmasını yeni krallığında bitirir
		o["durum"] = "bekle"
	o["yol"] = PackedVector2Array()
	durum()["lord"].erase(o["ad"])
	if K.taht.get("kuruldu", false):
		K.taht["mesruiyet"] = maxf(0.0, float(K.taht["mesruiyet"]) - 8.0)
	K.haber("Gün %d: %s yeminini bozdu ve %s krallığına geçti%s." % [K.gun(), o["ad"], K.kr(hedef)["ad"], ", %d toprağını da götürdü" % n if n > 0 else ""])

## Küskün lord emir dinlemez.
static func emir_engeli(ad: String) -> String:
	return "%s sana küskün, emrini duymazdan geliyor. Önce gönlünü al." % ad if bag(ad) < KUSKUN else ""

# ---------------------------------------------------------------- veraset

## Evlilikten doğan üç aday: [ad, huy]. İlki en büyük kandır (es.varis).
static func varisler() -> Array:
	var K := Kampanya
	if K.es.is_empty():
		return []
	var ilk: String = K.es.get("ilk_varis", K.es["varis"])
	var r := RandomNumberGenerator.new()
	r.seed = hash([K.es.get("ad", ""), K.es.get("gun", 0), ilk])
	var adlar := ["Aslı", "Tuna", "Ilgın", "Mert", "Sera", "Alaz", "Nil", "Doğan"]
	var huylar: Array = VARIS_HUYU.keys()
	var l := [[ilk, huylar[r.randi() % huylar.size()]]]
	var i := r.randi() % adlar.size()
	for n in 2:
		var sira := ilk.get_slice(" ", ilk.get_slice_count(" ") - 1)
		l.append(["%s %s" % [adlar[(i + n * 3) % adlar.size()], sira] if sira.is_valid_int() else adlar[(i + n * 3) % adlar.size()], huylar[r.randi() % huylar.size()]])
	# Yetişkin çocukların kuzenlerden önce gelir, en büyüğü başta
	var c: Array = K.Aile.yetiskinler().map(func(x): return [x["ad"], K.Aile.huy(x["ad"])])
	return c + l

static func secili_varis() -> int:
	var l := varisler()
	for i in l.size():
		if l[i][0] == Kampanya.es.get("varis", ""):
			return i
	return 0

static func veraset_sec(v: String) -> String:
	var K := Kampanya
	if not K.Yonetim.kral() or not VERASET.has(v):
		return "Veraset düzenini yalnız hükümdar belirler."
	durum()["veraset"] = v
	if v == "buyuk" and not K.es.is_empty():
		K.es["varis"] = varisler()[0][0]
	elif v == "meclis" and not K.es.is_empty():
		_meclis_secimi()
	return ""

static func varis_sec(i: int) -> String:
	var K := Kampanya
	var l := varisler()
	if not K.Yonetim.kral() or durum()["veraset"] != "secilen" or i < 0 or i >= l.size():
		return "Varisi seçme hakkın yok."
	if not K.es.has("ilk_varis"):
		K.es["ilk_varis"] = K.es["varis"]
	K.es["varis"] = l[i][0]
	K.es["elle"] = true
	return ""

## Meclis düzeninde gösterilen varis, bugün seçilecek kişi olsun.
static func varis_tazele() -> void:
	if Kampanya.Yonetim.kral() and durum()["veraset"] == "meclis" and not Kampanya.es.is_empty():
		_meclis_secimi()

## Lordların huyuna göre oyu; lord yoksa en büyük kan.
static func _meclis_secimi() -> void:
	var K := Kampanya
	var l := varisler()
	if not K.es.has("ilk_varis"):
		K.es["ilk_varis"] = K.es["varis"]
	var oy := []
	oy.resize(l.size())
	oy.fill(0.0)
	oy[0] = 0.5
	for o in lordlar():
		var sevilen: String = {"savasci": "savasci", "acgozlu": "comert", "barisci": "alim", "hirsli": "sevilen", "gururlu": "sevilen", "sadik": "alim"}[huy(o["ad"])]
		var i: int = l.find_custom(func(x): return x[1] == sevilen)
		oy[i if i >= 0 else absi(hash(o["ad"])) % l.size()] += 1.0
	K.es["varis"] = l[oy.find(oy.max())][0]

## miras_devret içinden, es silinmeden önce. Döner: haber eki.
static func devral() -> String:
	var K := Kampanya
	if not K.Yonetim.kral() or not K.Yonetim.durum()["kuruldu"] or K.es.is_empty():
		return ""
	var v: String = durum()["veraset"]
	if v == "meclis":
		_meclis_secimi()
	var kisi: Array = varisler()[secili_varis()]
	match v:
		"secilen":
			K.taht["mesruiyet"] = maxf(0.0, float(K.taht["mesruiyet"]) - 8.0)
			for o in lordlar():
				hatir(o["ad"], -5.0)
		"meclis":
			if lordlar().size() >= 3:  # üç lorddan azı meclis sayılmaz
				K.destek = mini(100, K.destek + 10)
			for o in lordlar():
				hatir(o["ad"], 6.0)
	var e: Dictionary = VARIS_HUYU[kisi[1]][2]
	for k in e:
		match k:
			"moral": K.moral = minf(100.0, K.moral + e[k])
			"mesruiyet": K.taht["mesruiyet"] = minf(100.0, float(K.taht["mesruiyet"]) + e[k])
			"destek": K.destek = mini(100, K.destek + e[k])
			"altin": K.Maliye.isle("sehir", maxi(-K.altin, e[k]))
			"bag":
				for o in lordlar():
					hatir(o["ad"], e[k])
	return " %s bir hükümdar: %s." % [VARIS_HUYU[kisi[1]][0], VARIS_HUYU[kisi[1]][1]]
