extends RefCounted
## 0.85 demircilik: kendi silahını ve zırhını tasarla, döv, adlandır. Özel eşyalar Kampanya.ozel_esya içinde
## "ozel:N" kimliğiyle durur; Esyalar işlevleri onları katalog eşyası gibi okur.
## Kayıt: {"ad", "tur", "kademe", "fiyat", "agirlik", "deger", "simge", "nitelik", "malzeme", "denge", "sus", "zafer", "gun"}
const NITELIK := ["Kaba", "Sıradan", "İyi", "Usta işi", "Seçkin", "Şaheser"]
const NITELIK_RENK := [Color(0.62, 0.58, 0.52), Color(0.75, 0.72, 0.66), Color(0.55, 0.85, 0.5), Color(0.45, 0.7, 1.0), Color(0.85, 0.55, 1.0), Color(1.0, 0.72, 0.3)]
## Hasar çarpanlarında birin üstündeki paya, zırh ve kalkanda bütün değere uygulanır
const HASAR_PAYI := [0.75, 0.9, 1.0, 1.08, 1.16, 1.25]
const ZIRH_PAYI := [0.9, 0.96, 1.0, 1.04, 1.08, 1.13]
const FIYAT_PAYI := [0.6, 0.8, 1.0, 1.15, 1.32, 1.5]
const SURE := 8.0
const AZAMI_OZEL := 40
const AZAMI_AD := 32

## tür -> [ad, eşya türü, simge, [demir, çelik, nadir] değerleri, ağırlık, malzeme payı]
const TURLER := {
	"kilic": ["Kılıç", "tek_el", "e_kilic", [1.12, 1.25, 1.38], 1.3, 1.0],
	"balta": ["Balta", "tek_el", "e_balta", [1.12, 1.25, 1.38], 1.6, 1.0],
	"topuz": ["Topuz", "tek_el", "e_topuz", [1.11, 1.24, 1.37], 1.8, 1.0],
	"iki_elli": ["İki elli kılıç", "iki_el", "ikiel", [1.15, 1.3, 1.44], 2.6, 1.5],
	"mizrak": ["Mızrak", "mizrak", "mizrak", [1.11, 1.24, 1.38], 2.4, 0.8],
	"yay": ["Yay", "yay", "e_yay", [1.13, 1.27, 1.41], 1.1, 0.8],
	"kalkan": ["Kalkan", "kalkan", "e_kalkan", [100.0, 138.0, 174.0], 4.2, 1.2],
	"migfer": ["Miğfer", "bas", "e_migfer", [15.0, 24.0, 34.0], 2.5, 1.0],
	"zirh": ["Gövde zırhı", "govde", "e_zincir", [35.0, 49.0, 64.0], 12.0, 2.4],
}
## Nadir malzeme: [ad, uygun türler, değer çarpanı, ağırlık çarpanı, tarif]
const NADIR := {
	"gok": ["Göktaşı demiri", ["kilic", "balta", "topuz", "iki_elli", "mizrak"], 1.04, 1.1, "Gökten düşmüş, soğuması bir gece sürmüş. Ağırdır, keskinliği uzun sürer."],
	"buz": ["Buz gümüşü", ["kilic", "iki_elli", "mizrak", "migfer"], 1.03, 0.7, "Kuzey madenlerinden, mavi damarlı. Tüy gibi hafif, çekice kolay boyun eğer."],
	"kul": ["Kül çeliği", ["kilic", "balta", "topuz", "kalkan", "migfer", "zirh"], 1.02, 0.95, "Volkan külünde yüzlerce kez katlanmış. Drakmor ustaları sırrını satmaz."],
	"kemik": ["Kemik ağacı", ["yay", "mizrak", "kalkan"], 1.03, 0.85, "Bozkırda tek başına büyüyen beyaz ağacın özü. Eğilir, kırılmaz."],
	"kurt": ["Ak kurt derisi", ["zirh", "migfer", "kalkan"], 1.03, 0.75, "Buzulun beyaz kurdundan. Bıçak üstünden kayar."],
}
const DENGE := {"hafif": ["Hafif", 0.95, 0.75], "dengeli": ["Dengeli", 1.0, 1.0], "agir": ["Ağır", 1.05, 1.35]}
## süs -> [ad, mal, adet, fiyat çarpanı, zanaat puanı]
const SUS := {"sade": ["Sade", "", 0, 1.0, 0.0], "deri": ["Deri sargı", "deri", 1, 1.05, 4.0], "gumus": ["Gümüş kakma", "gumus", 1, 1.15, 0.0]}
const MALZEME := {"demir": "Demir", "celik": "Çelik"}

static func durum() -> Dictionary:
	if Kampanya.demirci.is_empty():
		Kampanya.demirci = {"no": 1, "nadir": {}}
	return Kampanya.demirci

static func ozel_mi(id: String) -> bool:
	return id.begins_with("ozel:") and Kampanya.ozel_esya.has(id)

static func kayit(id: String) -> Dictionary:
	return Kampanya.ozel_esya.get(id, {})

## Esyalar.LISTE satırı biçiminde
static func satir(id: String) -> Array:
	var x := kayit(id)
	return [x["ad"], x["tur"], x["kademe"], x["fiyat"], x["agirlik"], x["deger"], x["simge"]]

# ---------------------------------------------------------------- tasarım

static func malzemeler(tur: String) -> Array:
	return ["demir", "celik"] + NADIR.keys().filter(func(n): return tur in NADIR[n][1] and int(durum()["nadir"].get(n, 0)) > 0)

static func malzeme_adi(m: String) -> String:
	return MALZEME[m] if MALZEME.has(m) else NADIR[m][0]

static func _basamak(m: String) -> int:
	return {"demir": 0, "celik": 1}.get(m, 2)

## Gereken mallar ve işçilik. t: {"tur", "malzeme", "denge", "sus"}
static func maliyet(t: Dictionary) -> Dictionary:
	var pay: float = TURLER[t["tur"]][5] * float({"agir": 1.25, "hafif": 0.8}.get(t["denge"], 1.0))
	var b := _basamak(t["malzeme"])
	var mal := {}
	if t["tur"] == "yay":
		mal["kereste"] = maxi(1, ceili(pay * (2 + b)))
		mal["deri"] = 1 + b
	else:
		mal["demir"] = maxi(1, ceili(pay * [2.0, 3.5, 2.5][b]))
		mal["komur"] = maxi(1, ceili(pay * [1.0, 2.5, 3.0][b]))
		if t["tur"] in ["kalkan", "mizrak"]:
			mal["kereste"] = 2
		elif t["tur"] == "zirh":
			mal["deri"] = 2
	var s: Array = SUS[t["sus"]]
	if s[1] != "":
		mal[s[1]] = int(mal.get(s[1], 0)) + int(s[2])
	return {"mal": mal, "nadir": t["malzeme"] if b == 2 else "", "altin": roundi(pay * [110.0, 260.0, 600.0][b])}

## Malzemenin taban değeri ve işçilik: satış fiyatı bundan türer, dövüp satmak hazine basmaz.
static func _masraf(t: Dictionary) -> int:
	var m := maliyet(t)
	var n := int(m["altin"])
	for x in m["mal"]:
		n += int(Kampanya.MALLAR[x][1]) * int(m["mal"][x])
	return n + (700 if m["nadir"] != "" else 0)

## Oyuncunun elindeki özel eşyalar; satılıp dükkânda bekleyenler sayılmaz.
static func eldekiler() -> Array:
	return (Kampanya.envanter.keys() + Kampanya.kusanilan.values()).filter(ozel_mi)

static func engel(t: Dictionary) -> String:
	var K := Kampanya
	if not TURLER.has(t.get("tur")) or not DENGE.has(t.get("denge")) or not SUS.has(t.get("sus")) or not t.get("malzeme") in malzemeler(t["tur"]):
		return "Bu tasarım yapılamaz."
	var m := maliyet(t)
	var eksik: Array[String] = []
	for x in m["mal"]:
		var var_olan: int = K.Ikmal.serbest(K.oyuncu(), x)
		if var_olan < int(m["mal"][x]):
			eksik.append("%d %s" % [int(m["mal"][x]) - var_olan, String(K.MALLAR[x][0]).to_lower()])
	if not eksik.is_empty():
		return "Eksik: %s." % ", ".join(eksik)
	if K.altin < int(m["altin"]):
		return "İşçilik için %d altın gerekli." % int(m["altin"])
	if eldekiler().size() >= AZAMI_OZEL:
		return "Çok fazla özel eşyan var. Birini erit ya da sat."
	return ""

## Ustalık: 0-100. Zanaat becerisi, zekâ ve deri sargının verdiği kavrayış.
static func ustalik(t: Dictionary) -> float:
	var K := Kampanya
	return clampf(12.0 + K.yetenek_al("zanaat") * 0.5 + K.ozellik_al("zeka") * 1.5 + float(SUS[t["sus"]][4]) + float({"agir": -6.0, "hafif": 6.0}.get(t["denge"], 0.0)) + (8.0 if t["malzeme"] == "buz" else 0.0) - 8.0 * _basamak(t["malzeme"]), 0.0, 100.0)

## Her niteliğin olasılığı (toplam 1)
static func sanslar(t: Dictionary) -> Array[float]:
	var orta := 0.8 + ustalik(t) / 100.0 * 3.6
	var l: Array[float] = []
	var toplam := 0.0
	for i in 6:
		var p := exp(-pow(i - orta, 2.0) / 1.1)
		l.append(p)
		toplam += p
	for i in 6:
		l[i] /= toplam
	return l

static func _deger(t: Dictionary, nit: int) -> float:
	var b := _basamak(t["malzeme"])
	var d: float = TURLER[t["tur"]][3][b]
	var c: float = DENGE[t["denge"]][1] * (NADIR[t["malzeme"]][2] if b == 2 else 1.0)
	if d < 2.0:  # hasar çarpanı: 1'in üstündeki pay ölçeklenir
		return snappedf(1.0 + (d - 1.0) * HASAR_PAYI[nit] * (1.0 + (c - 1.0) * 2.0), 0.01)
	return snappedf(d * ZIRH_PAYI[nit] * c, 0.1)

static func _agirlik(t: Dictionary) -> float:
	return snappedf(float(TURLER[t["tur"]][4]) * DENGE[t["denge"]][2] * (NADIR[t["malzeme"]][3] if _basamak(t["malzeme"]) == 2 else 1.0), 0.1)

## Tasarımın iyi nitelikteki sonucu: pencerede gösterilir.
static func onizleme(t: Dictionary) -> Dictionary:
	return {"en_az": _deger(t, 0), "iyi": _deger(t, 2), "en_cok": _deger(t, 5), "agirlik": _agirlik(t)}

# ---------------------------------------------------------------- dövme

## Döner: [hata, yeni eşyanın kimliği]
static func dov(t: Dictionary) -> Array:
	var h := engel(t)
	if h != "":
		return [h, ""]
	var K := Kampanya
	onar()  # dükkândan kalkmış eşyaların kaydı birikmesin
	var m := maliyet(t)
	var yk: Dictionary = K.yuk(K.oyuncu())
	for x in m["mal"]:
		yk[x] = int(yk[x]) - int(m["mal"][x])
		if int(yk[x]) <= 0:
			yk.erase(x)
	if m["nadir"] != "":
		nadir_ekle(m["nadir"], -1)
	K.Maliye.kalem = "techizat"
	K.altin -= int(m["altin"])
	var r := randf()
	var nit := 5
	var l := sanslar(t)
	for i in 6:
		r -= l[i]
		if r <= 0.0:
			nit = i
			break
	var tr: Array = TURLER[t["tur"]]
	var b := _basamak(t["malzeme"])
	var id := "ozel:%d" % int(durum()["no"])
	durum()["no"] = int(durum()["no"]) + 1
	K.ozel_esya[id] = {"ad": "%s %s" % [malzeme_adi(t["malzeme"]), String(tr[0]).to_lower()], "tur": tr[1], "kademe": clampi(2 + b + (1 if nit == 5 else 0) - (1 if nit == 0 else 0), 1, 4),
		"fiyat": roundi(_masraf(t) * 1.9 * FIYAT_PAYI[nit] * float(SUS[t["sus"]][3])), "agirlik": _agirlik(t), "deger": _deger(t, nit), "simge": tr[2],
		"nitelik": nit, "malzeme": t["malzeme"], "denge": t["denge"], "sus": t["sus"], "bicim": t["tur"], "zafer": 0, "gun": K.gun()}
	K.esya_ekle(id)
	K.yetenek_kazan("zanaat", 10.0 + 6.0 * b)
	if nit == 5:
		K.un += 5
		K.haber("Gün %d: Ocaktan bir şaheser çıktı: %s. Çarşıda herkes ondan söz ediyor." % [K.gun(), K.ozel_esya[id]["ad"]])
	K.saat_ekle(SURE)
	return ["", id]

static func temiz_ad(s: String) -> String:
	var t := s.strip_edges().replace("\n", " ").replace("%", "").replace(":", "")
	return t.substr(0, AZAMI_AD).strip_edges()

static func adlandir(id: String, ad: String) -> String:
	var t := temiz_ad(ad)
	if t.length() < 2:
		return "Ad en az iki harf olmalı."
	if not ozel_mi(id):
		return "Böyle bir eşya yok."
	kayit(id)["ad"] = t
	return ""

const ON_AD := ["Kış", "Kızıl", "Sessiz", "Son", "Kara", "Yetim", "Ay", "Kül", "Gece", "Şafak", "Kurt", "Demir", "Yemin", "Uzun", "Dul"]
const SON_AD := {"tek_el": ["dişi", "yeli", "sözü", "kesiği", "yargısı"], "iki_el": ["fermanı", "fırtınası", "ağıtı", "hükmü"], "mizrak": ["iğnesi", "ufku", "dikeni"],
	"yay": ["fısıltısı", "teli", "kanadı"], "kalkan": ["duvarı", "kapısı", "sırtı"], "bas": ["tacı", "kubbesi", "alnı"], "govde": ["kabuğu", "bağrı", "gölgesi"]}

static func ad_oner(id: String) -> String:
	return "%s %s" % [ON_AD[randi() % ON_AD.size()], SON_AD[kayit(id)["tur"]][randi() % SON_AD[kayit(id)["tur"]].size()]]

# ---------------------------------------------------------------- eritme, nadir malzeme, nam

## Metal eşyadan geri dönen demir: ağırlığın yarısı kadar yük.
static func erit_kazanci(id: String) -> int:
	if Esyalar.tur(id) in ["pelerin", "ok", "yay", "at", "eyer", "yadigar"] or Esyalar.simge(id) in ["e_deri", "e_basl", "e_cizme"] or Esyalar.kok(id) == "deri_eldiven" or (not ozel_mi(id) and Esyalar.tur(id) == "kalkan" and Esyalar.kademe(id) == 1):
		return 0
	var n := int(Esyalar.agirlik(id) * 0.5) if Esyalar.agirlik(id) >= 2.0 else (1 if Esyalar.fiyat(id) >= 300 else 0)
	return n if ozel_mi(id) else mini(n, int(Esyalar.fiyat(id) * 0.4 / 60.0))  # bütün indirimlerle alınan hurdadan da kâr çıkmaz

static func erit(id: String) -> String:
	var K := Kampanya
	var n := erit_kazanci(id)
	if n <= 0:
		return "Bundan demir çıkmaz."
	if K.yuk_agirligi(K.oyuncu()) + n * int(K.MALLAR["demir"][2]) > K.kapasite(K.oyuncu()):
		return "Yükünde yer yok."
	if not K.esya_eksilt(id):
		return "Envanterde yok."
	var yk: Dictionary = K.yuk(K.oyuncu())
	yk["demir"] = int(yk.get("demir", 0)) + n
	K.ozel_esya.erase(id)
	return ""

static func nadir_ekle(n: String, adet := 1) -> void:
	var d: Dictionary = durum()["nadir"]
	d[n] = int(d.get(n, 0)) + adet
	if int(d[n]) <= 0:
		d.erase(n)

## Keşif ve zafer ödülü. Döner: haber satırı ya da "".
static func bul(sans: float) -> String:
	if randf() >= sans:
		return ""
	var n: String = NADIR.keys()[randi() % NADIR.size()]
	nadir_ekle(n)
	return "Nadir malzeme: %s. Bir şehrin demircisinde kullanabilirsin." % NADIR[n][0]

const NAM := [[10, "Tanınan"], [30, "Namlı"], [75, "Efsane"]]

static func nam(id: String) -> String:
	var s := ""
	for x in NAM:
		if int(kayit(id).get("zafer", 0)) >= x[0]:
			s = x[1]
	return s

## Kuşanılan özel eşya her zaferi hatırlar; eşiklerde adı duyulur ve biraz güçlenir.
static func yendin(d: Dictionary) -> void:
	var K := Kampanya
	for yv in K.kusanilan:
		var id: String = K.kusanilan[yv]
		if not ozel_mi(id):
			continue
		var x := kayit(id)
		x["zafer"] = int(x["zafer"]) + 1
		for n in NAM:
			if int(x["zafer"]) == n[0]:
				x["deger"] = float(x["deger"]) + (0.02 if float(x["deger"]) < 2.0 else float(x["deger"]) * 0.02)
				K.un += 3
				K.haber("Gün %d: %s artık dillerde. %d zafer gördü." % [K.gun(), x["ad"], n[0]])
	if d.get("tur", "") == "lord":
		var m := bul(0.12)
		if m != "":
			K.haber("Gün %d: %s" % [K.gun(), m])

static func aciklama(id: String) -> String:
	var x := kayit(id)
	return "%s · %s, %s%s" % [NITELIK[x["nitelik"]], malzeme_adi(x["malzeme"]).to_lower(), String(DENGE[x["denge"]][0]).to_lower(), " · %s, %d zafer" % [nam(id), x["zafer"]] if nam(id) != "" else ""]

# ---------------------------------------------------------------- kayıt

static func dogrula(v) -> Dictionary:
	var d := {"no": 1, "nadir": {}}
	if v is Dictionary:
		if v.get("no") is int:
			d["no"] = clampi(v["no"], 1, 1000000)
		if v.get("nadir") is Dictionary:
			for n in v["nadir"]:
				if NADIR.has(n) and v["nadir"][n] is int and v["nadir"][n] > 0:
					d["nadir"][n] = mini(v["nadir"][n], 99)
	return d

static func esya_dogrula(v) -> Dictionary:
	var d := {}
	if not v is Dictionary:
		return d
	for id in v:
		var x = v[id]
		if not id is String or not id.begins_with("ozel:") or not x is Dictionary or not TURLER.has(x.get("bicim")) or not x.get("ad") is String:
			continue
		if not DENGE.has(x.get("denge")) or not SUS.has(x.get("sus")) or not (MALZEME.has(x.get("malzeme")) or NADIR.has(x.get("malzeme"))):
			continue
		var tamam := true
		for a in ["fiyat", "agirlik", "deger", "nitelik", "kademe", "zafer", "gun"]:
			tamam = tamam and (x.get(a) is int or x.get(a) is float) and is_finite(float(x[a]))
		if not tamam:
			continue
		var tr: Array = TURLER[x["bicim"]]
		var en: float = float(tr[3][2]) * (1.35 if float(tr[3][2]) < 2.0 else 1.4)
		d[id] = {"ad": temiz_ad(x["ad"]), "tur": tr[1], "simge": tr[2], "kademe": clampi(int(x["kademe"]), 1, 4), "fiyat": clampi(int(x["fiyat"]), 1, 40000),
			"agirlik": clampf(float(x["agirlik"]), 0.1, 40.0), "deger": clampf(float(x["deger"]), 0.5, en), "nitelik": clampi(int(x["nitelik"]), 0, 5),
			"malzeme": x["malzeme"], "denge": x["denge"], "sus": x["sus"], "bicim": x["bicim"], "zafer": clampi(int(x["zafer"]), 0, 99999), "gun": int(x["gun"])}
	return d

## Yüklemede: hiçbir yerde bulunmayan (satılıp dükkândan kalkan) özel eşya kaydı silinir.
static func onar() -> void:
	var K := Kampanya
	var var_olan := {}
	for id in K.envanter:
		var_olan[id] = true
	for yv in K.kusanilan:
		var_olan[K.kusanilan[yv]] = true
	for y in K.yerlesimler:
		for id in y.get("dukkan", {}):
			var_olan[id] = true
	for id in K.envanter.keys():
		if String(id).begins_with("ozel:") and not ozel_mi(id):
			K.envanter.erase(id)
	for yv in K.kusanilan.keys():
		if String(K.kusanilan[yv]).begins_with("ozel:") and not ozel_mi(K.kusanilan[yv]):
			K.kusanilan.erase(yv)
	for id in K.ozel_esya.keys():
		if not var_olan.has(id):
			K.ozel_esya.erase(id)
		else:
			durum()["no"] = maxi(int(durum()["no"]), int(id.get_slice(":", 1)) + 1)
