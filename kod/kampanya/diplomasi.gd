extends RefCounted
## 0.67 diplomasi: güven, saldırmazlık, haraç, pazarlık masası, savaş nedeni ve krallıkların teklifleri.
## Durum Kampanya.diplomasi sözlüğünde, yalnız oyuncu kralken. Savunma ittifakı eskisi gibi
## Kampanya.muttefik'te durur; burada güven koşulu ve sonuçları eklenir.

const GUVEN_ILK := 50.0
const GUVEN_AZ := 30.0
const PAKT_GUN := 40
const HARAC_HAFTA := 6
const TEKLIF_ARA := 11
const TEKLIF_SURE := 6
const NEDEN_SURE := 60
const HARAC_ARA := 20       # aynı krallıktan yeniden haraç istemek için
const SATIS_SURE := 60      # satılan toprağa bu sürede savaş açmak sözden dönmektir
const UYDURMA_BEDEL := 250
const UYDURMA_GUN := 10
const NEDENLER := {
	"toprak": "Senden aldıkları toprağı tutuyorlar", "soz": "Verdikleri sözü bozdular", "saldiri": "Sana sebepsiz saldırdılar",
	"muttefik": "Müttefikine saldırdılar", "harac": "Haracı kestiler", "uydurma": "Kâtiplerin eski bir senet buldu", "iddia": "Tahtın hak sahibi senin sarayında",
}

static func varsayilan() -> Dictionary:
	return {"guven": {}, "pakt": {}, "harac": [], "neden": {}, "teklif": {}, "teklif_gun": 0, "uydurma": {}, "istek": {}, "satis": {}}

static func durum() -> Dictionary:
	if Kampanya.diplomasi.is_empty():
		Kampanya.diplomasi = varsayilan()
		Kampanya.diplomasi["teklif_gun"] = Kampanya.gun() + TEKLIF_ARA
	return Kampanya.diplomasi

static func _s(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func _k(v) -> int:
	return int(v) if (v is int or v is float) and is_finite(float(v)) and int(v) >= 0 and int(v) < Kampanya.KRALLIKLAR.size() else -1

static func dogrula(v) -> Dictionary:
	var d := varsayilan()
	if not v is Dictionary:
		return d
	var g: int = Kampanya.gun()
	if v.get("satis") is Dictionary:
		for y in v["satis"]:
			var x = v["satis"][y]
			if y is String and x is Array and x.size() == 2 and _k(x[0]) >= 0:
				d["satis"][y] = [_k(x[0]), int(_s(x[1], 0, g, 0))]
	for ad in ["guven", "pakt", "uydurma", "istek"]:
		if v.get(ad) is Dictionary:
			for k in v[ad]:
				if _k(k) >= 0:
					d[ad][_k(k)] = _s(v[ad][k], 0, 100, GUVEN_ILK) if ad == "guven" else int(_s(v[ad][k], 0, g + 120, 0))
	if v.get("neden") is Dictionary:
		for k in v["neden"]:
			if _k(k) >= 0 and v["neden"][k] is Dictionary:
				var n := {}
				for ad in v["neden"][k]:
					if NEDENLER.has(ad):
						n[ad] = int(_s(v["neden"][k][ad], 0, g, 0))
				d["neden"][_k(k)] = n
	if v.get("harac") is Array:
		for h in v["harac"].slice(0, 16):
			if h is Dictionary and _k(h.get("k")) >= 0 and int(_s(h.get("hafta"), 0, 60, 0)) > 0:
				d["harac"].append({"k": _k(h["k"]), "tutar": int(_s(h.get("tutar"), -5000, 5000, 0)), "hafta": int(h["hafta"])})
	d["teklif_gun"] = int(_s(v.get("teklif_gun"), 0, g + 60, 0))
	var t = v.get("teklif")
	if t is Dictionary and _k(t.get("k")) >= 0 and t.get("tur") in ["pakt", "tehdit", "esir", "ittifak"]:
		d["teklif"] = {"k": _k(t["k"]), "tur": t["tur"], "gun": int(_s(t.get("gun"), 0, g, 0)), "tutar": int(_s(t.get("tutar"), 0, 20000, 0)), "ad": t.get("ad") if t.get("ad") is String else ""}
	return d

# ---------------------------------------------------------------- güven

static func guven(k: int) -> float:
	return float(Kampanya.diplomasi.get("guven", {}).get(k, GUVEN_ILK))

static func guven_ekle(k: int, n: float) -> void:
	if _k(k) >= 0:
		durum()["guven"][k] = clampf(guven(k) + n, 0.0, 100.0)

static func guven_adi(g: float) -> String:
	if g < 15.0: return "sana inanmıyorlar"
	if g < GUVEN_AZ: return "kuşkulular"
	if g < 60.0: return "temkinliler"
	return "sözüne güveniyorlar" if g < 85.0 else "sözün senet"

## Sözünü bozan bütün saraylarda konuşulur.
static func soz_bozdu(k: int, n := 25.0) -> void:
	for i in Kampanya.KRALLIKLAR.size():
		if Kampanya.yasiyor(i):
			guven_ekle(i, -n if i == k else -8.0)

static func guc_orani(k: int) -> float:
	return Kampanya.krallik_gucu(k) / maxf(1.0, Kampanya.krallik_gucu(Kampanya.OYUNCU_K))

static func engel(k: int) -> String:
	var K := Kampanya
	if not K.Yonetim.kral():
		return "Anlaşmaları hükümdarlar yapar."
	if _k(k) < 0 or not K.yasiyor(k):
		return "Bu krallıkla görüşülemez."
	return ""

# ---------------------------------------------------------------- saldırmazlık

static func pakt_kalan(k: int) -> int:
	return maxi(0, int(Kampanya.diplomasi.get("pakt", {}).get(k, 0)) - Kampanya.gun()) if Kampanya.Yonetim.kral() else 0

## Yapay zekâ bu iki krallık arasında savaş açabilir mi (oyuncu krallığı için pakt ve hısımlık)
static func saldirmaz(a: int, b: int) -> bool:
	var K := Kampanya
	if a != K.OYUNCU_K and b != K.OYUNCU_K:
		return false
	return pakt_kalan(b if a == K.OYUNCU_K else a) > 0

## Eşinin krallığı sana saldırmadan önce iki kez düşünür.
static func hisim(k: int) -> bool:
	return Kampanya.es.get("krallik", -1) == k

static func pakt_sayisi() -> int:
	return Kampanya.diplomasi.get("pakt", {}).keys().filter(func(k): return pakt_kalan(k) > 0).size()

static func pakt_yap(k: int, gun := PAKT_GUN) -> void:
	durum()["pakt"][k] = Kampanya.gun() + gun
	Kampanya.haber("Gün %d: %s ile %d günlük saldırmazlık anlaşması yapıldı." % [Kampanya.gun(), Kampanya.kr(k)["ad"], gun])

# ---------------------------------------------------------------- savaş nedeni

static func neden_ekle(k: int, ad: String) -> void:
	if _k(k) < 0 or not Kampanya.Yonetim.kral():
		return
	if not durum()["neden"].has(k):
		durum()["neden"][k] = {}
	durum()["neden"][k][ad] = Kampanya.gun()

static func nedenler(k: int) -> Array:
	var n: Dictionary = Kampanya.diplomasi.get("neden", {}).get(k, {})
	return n.keys().filter(func(ad): return Kampanya.gun() - int(n[ad]) <= NEDEN_SURE)

static func savas_bedeli(k: int) -> String:
	var p: Array[String] = []
	if _bozulan_soz(k) != "":
		p.append("%s bozarsın: bütün saraylarda güvenin sarsılır" % _bozulan_soz(k))
	if nedenler(k).is_empty():
		p.append("haklı nedenin yok: halk desteği 8, meşruiyet 8 azalır")
	return "" if p.is_empty() else "Savaş açarsan " + "; ".join(p) + "."

## Savaşla çiğnenecek söz ("" yok)
static func _bozulan_soz(k: int) -> String:
	if pakt_kalan(k) > 0:
		return "saldırmazlık sözünü"
	if Kampanya.diplomasi.get("harac", []).any(func(h): return h["k"] == k and h["tutar"] < 0):
		return "haraç sözünü"
	for y in Kampanya.diplomasi.get("satis", {}):
		var x: Array = Kampanya.diplomasi["satis"][y]
		if x[0] == k and Kampanya.gun() - int(x[1]) < SATIS_SURE:
			return "%s satışındaki sözünü" % y
	return ""

## Savaş başlayınca o krallıkla konuşulan her şey düşer.
static func savas_basladi(k: int) -> void:
	if engel(k) != "":
		return
	var d := durum()
	d["harac"] = d["harac"].filter(func(h): return h["k"] != k)
	d["pakt"].erase(k)
	if not d["teklif"].is_empty() and d["teklif"]["k"] == k and d["teklif"]["tur"] != "esir":
		d["teklif"] = {}

## Kampanya.savas_ilan_et içinden, savaş başlamadan önce.
static func savas_aciliyor(k: int) -> void:
	var K := Kampanya
	if engel(k) != "":
		return
	var soz := _bozulan_soz(k)
	if soz != "":
		soz_bozdu(k)
		K.haber("Gün %d: %s bozdun. Öteki saraylar bunu yazdı." % [K.gun(), Turkce.buyuk(soz.left(1)) + soz.substr(1)])
	if nedenler(k).is_empty():
		K.destek = maxi(0, K.destek - 8)
		if K.taht.get("kuruldu", false):
			K.taht["mesruiyet"] = maxf(0.0, float(K.taht["mesruiyet"]) - 8.0)
	savas_basladi(k)

## Bir krallık sana savaş açtı (Kampanya.savas_ilan içinden).
static func saldiriya_ugradi(k: int) -> void:
	if engel(k) != "":
		return
	neden_ekle(k, "saldiri")
	if pakt_kalan(k) > 0:
		neden_ekle(k, "soz")
	savas_basladi(k)

static func uydur(k: int) -> String:
	var K := Kampanya
	var d := durum()
	if engel(k) != "":
		return engel(k)
	if not nedenler(k).is_empty():
		return "Zaten haklı bir nedenin var."
	if d["uydurma"].has(k):
		return "Kâtiplerin çalışıyor, %d gün sonra hazır." % maxi(1, int(d["uydurma"][k]) - K.gun())
	if K.altin < UYDURMA_BEDEL:
		return "%d altın gerekli." % UYDURMA_BEDEL
	K.Maliye.isle("diplomasi", -UYDURMA_BEDEL)
	d["uydurma"][k] = K.gun() + UYDURMA_GUN
	return ""

# ---------------------------------------------------------------- haraç

static func harac_ekle(k: int, tutar: int, hafta := HARAC_HAFTA) -> void:
	durum()["harac"].append({"k": k, "tutar": tutar, "hafta": hafta})

static func haftalik_net() -> int:
	var t := 0
	if Kampanya.Yonetim.kral():
		for h in Kampanya.diplomasi.get("harac", []):
			t += int(h["tutar"])
	return t

static func harac_istenebilir(k: int) -> String:
	var K := Kampanya
	if engel(k) != "":
		return engel(k)
	if K.savasta(K.OYUNCU_K, k):
		return "Savaşırken haraç barış masasında konuşulur."
	if durum()["harac"].any(func(h): return h["k"] == k):
		return "Aranızda zaten bir haraç anlaşması var."
	if pakt_kalan(k) > 0 or K._ortak(K.OYUNCU_K, k):
		return "Anlaşmalı olduğun krallıktan haraç istenmez."
	var kalan := int(durum()["istek"].get(k, -999)) + HARAC_ARA - K.gun()
	if kalan > 0:
		return "Daha yeni istedin. %d gün sonra yeniden sorabilirsin." % kalan
	if guc_orani(k) > 0.8:
		return "Haraç vermeleri için senden belirgin biçimde zayıf olmalılar."
	return ""

static func harac_tutari(k: int) -> int:
	return clampi(int((1.2 - guc_orani(k)) * 90.0 / 5.0) * 5, 30, 110)

static func harac_sansi(k: int) -> float:
	return clampf(0.85 - guc_orani(k) * 0.8 + minf(0.0, float(Kampanya.iliski[k])) * 0.003 + Kampanya.savas_sayisi(k) * 0.12, 0.05, 0.9)

static func harac_iste(k: int) -> String:
	var K := Kampanya
	var h := harac_istenebilir(k)
	if h != "":
		return h
	durum()["istek"][k] = K.gun()
	var sans := harac_sansi(k)
	K.iliski_degistir(k, -15)
	guven_ekle(k, -5.0)
	if randf() < sans:
		harac_ekle(k, harac_tutari(k))
		K.haber("Gün %d: %s haraç vermeyi kabul etti: %d hafta boyunca haftada %d altın." % [K.gun(), K.kr(k)["ad"], HARAC_HAFTA, harac_tutari(k)])
		return ""
	if randf() < 0.35 and guc_orani(k) > 0.4:
		K.savas_ilan(k, K.OYUNCU_K)
		return "Elçini kapıdan kovdular ve kılıç çektiler!"
	return "Elçine güldüler. İlişkiniz bozuldu."

static func _harac_gunu() -> void:
	var K := Kampanya
	var d := durum()
	for h in d["harac"].duplicate():
		var k: int = h["k"]
		var t: int = h["tutar"]
		if not K.yasiyor(k) or K.savasta(K.OYUNCU_K, k):
			d["harac"].erase(h)
			continue
		if t > 0:
			if guc_orani(k) > 1.3 and randf() < 0.4:
				d["harac"].erase(h)
				neden_ekle(k, "harac")
				K.haber("Gün %d: %s artık haraç ödemiyor. Güçlendiklerini sanıyorlar." % [K.gun(), K.kr(k)["ad"]])
				continue
			K.Maliye.isle("diplomasi", t)
		elif K.altin + int(K.Maliye.durum()["kasa"]) >= -t:
			K.Maliye.maasi_tamamla(-t)
			if K.altin < -t:  # kasa tercihi kapalı
				_harac_kesildi(h)
				continue
			K.Maliye.isle("diplomasi", t)
			guven_ekle(k, 2.0)
		else:
			_harac_kesildi(h)
			continue
		h["hafta"] = int(h["hafta"]) - 1
		if int(h["hafta"]) <= 0:
			d["harac"].erase(h)
			if t < 0:
				guven_ekle(k, 6.0)
			K.haber("Gün %d: %s ile haraç anlaşması tamamlandı." % [K.gun(), K.kr(k)["ad"]])

static func _harac_kesildi(h: Dictionary) -> void:
	var K := Kampanya
	durum()["harac"].erase(h)
	soz_bozdu(h["k"], 18.0)
	durum()["pakt"].erase(h["k"])
	if K.muttefik == h["k"]:
		K._ittifak_sil()
	K.iliski_degistir(h["k"], -15)
	K.haber("Gün %d: %s krallığına söz verdiğin haracı ödeyemedin. Anlaşmalar bozuldu." % [K.gun(), K.kr(h["k"])["ad"]])

# ---------------------------------------------------------------- pazarlık masası

## Masa: {"ver": {"altin": n, "hafta": n, "esir": [ad], "yer": [ad]}, "al": {"altin": n, "yer": [ad], "baris"/"pakt"/"ittifak": true, "savas": k}}
static func bos_masa() -> Dictionary:
	return {"ver": {"altin": 0, "hafta": 0, "esir": [], "yer": []}, "al": {"altin": 0, "yer": [], "baris": false, "pakt": false, "ittifak": false, "savas": -1}}

static func yer_degeri(y: Dictionary) -> int:
	return int({"koy": 900.0, "kale": 2200.0, "sehir": 5200.0}[y["tur"]] * clampf(Kampanya.refah(y) / {"koy": 380.0, "kale": 1400.0, "sehir": 4000.0}[y["tur"]], 0.6, 1.5))

## Bize satabilecekleri yerler: sınırımıza yakın köy ve kaleler; son dört yeri satmazlar.
static func satilik(k: int) -> Array:
	var K := Kampanya
	var onlarin: Array = K.yerlesimler.filter(func(y): return K.yer_krallik(y) == k)
	if onlarin.size() <= 4:
		return []
	var bizim: Array = K.yerlesimler.filter(func(y): return y["krallik"] == K.OYUNCU_K)
	var l := onlarin.filter(func(y): return y["tur"] != "sehir" and bizim.any(func(b): return (b["konum"] as Vector2).distance_to(y["konum"]) < 45.0))
	return l.slice(0, mini(4, onlarin.size() - 4))

static func esirleri(k: int) -> Array:
	return Kampanya.esirler().filter(func(o): return o["krallik"] == k)

## Neden konuşulamaz ("" konuşulur)
static func al_engeli(k: int, ad: String, hedef := -1) -> String:
	var K := Kampanya
	var savas: bool = K.savasta(K.OYUNCU_K, k)
	match ad:
		"baris": return "" if savas else "Savaşta değilsiniz."
		"pakt":
			if guven(k) < GUVEN_AZ: return "Sözüne güvenmiyorlar."
			if savas: return "Önce barış."
			if pakt_kalan(k) > 8: return "Anlaşma zaten sürüyor (%d gün)." % pakt_kalan(k)
			return ""
		"ittifak":
			if savas: return "Önce barış."
			if K.ittifak_kalan() > 0: return "Zaten bir savunma ittifakın var."
			if int(K.iliski[k]) < K.ITTIFAK_ILISKI: return "İlişki en az %d olmalı." % K.ITTIFAK_ILISKI
			return "Sözüne güvenmiyorlar." if guven(k) < GUVEN_AZ + 10.0 else ""
		"savas":
			if savas: return "Önce barış."
			if _k(hedef) < 0 or hedef == k or not K.yasiyor(hedef) or not K.savasta(K.OYUNCU_K, hedef): return "Yalnız savaştığın bir krallığa karşı."
			if K.savasta(k, hedef): return "Zaten onlarla savaşıyorlar."
			return "İki savaşları var, üçüncüyü istemiyorlar." if K.savas_sayisi(k) >= 2 else ""
	return ""

static func verilen_deger(k: int, m: Dictionary) -> float:
	var K := Kampanya
	var v: Dictionary = m["ver"]
	var t := float(v["altin"]) + float(v["hafta"]) * HARAC_HAFTA * guven(k) / 100.0  # söz, güven kadar değerli
	for ad in v["esir"]:
		for o in esirleri(k):
			if o["ad"] == ad:
				t += K.fidye_degeri(o) * 1.3
	for ad in v["yer"]:
		t += yer_degeri(K.yerlesim_bul(ad))
	return t

static func istenen_deger(k: int, m: Dictionary) -> float:
	var K := Kampanya
	var a: Dictionary = m["al"]
	var il := float(K.iliski[k])
	var g := minf(guc_orani(k), 3.0)  # yeni krallık da masaya oturabilsin
	var t := float(a["altin"]) * 1.15
	for ad in a["yer"]:
		t += yer_degeri(K.yerlesim_bul(ad)) * 1.6
	if a["baris"]:
		t += K.baris_harac(k)
	if a["pakt"]:
		# Her yandan söz toplayan hükümdardan daha çok istenir
		t += maxf(120.0, 220.0 + (g - 1.0) * 220.0 - il * 3.0) * (1.0 + 0.5 * pakt_sayisi())
	# İttifak eskisi gibi ilişki ve güven ister, altın istemez
	if int(a["savas"]) >= 0:
		t += maxf(300.0, 900.0 + (K.krallik_gucu(a["savas"]) / maxf(1.0, K.krallik_gucu(k)) - 1.0) * 500.0 - il * 4.0)
	return t

## 1 ve üstü: kabul ederler
static func masa_orani(k: int, m: Dictionary) -> float:
	var i := istenen_deger(k, m)
	if i <= 0.0:
		return 1.0
	var c := 0.8 + guven(k) / 300.0 + float(Kampanya.iliski[k]) / 500.0
	var pesin := float(m["ver"]["altin"])  # sayılmış altın kuşku kaldırmaz
	return (pesin * maxf(1.0, c) + (verilen_deger(k, m) - pesin) * c) / i

static func masa_engeli(k: int, m: Dictionary) -> String:
	var K := Kampanya
	if engel(k) != "":
		return engel(k)
	var a: Dictionary = m["al"]
	var v: Dictionary = m["ver"]
	var istek := false
	for ad in ["baris", "pakt", "ittifak"]:
		if a[ad]:
			istek = true
			# Barış aynı masada yapılırsa pakt da konuşulabilir
			var h := al_engeli(k, ad)
			if h != "" and not (h == "Önce barış." and ad == "pakt" and a["baris"]):
				return h
	if int(a["savas"]) >= 0:
		istek = true
		if al_engeli(k, "savas", a["savas"]) != "":
			return al_engeli(k, "savas", a["savas"])
	if K.savasta(K.OYUNCU_K, k) and not a["baris"]:
		return "Savaştayken önce barış konuşulur."
	if a["altin"] > 0 and v["altin"] > 0:
		return "Altın yalnız bir yana konur."
	if v["hafta"] > 0 and guven(k) < GUVEN_AZ:
		return "Haraç sözüne güvenmiyorlar."
	if v["hafta"] > 0 and a["altin"] > 0:
		return "Haraç sözüne karşılık peşin altın vermezler."
	if K.altin < int(v["altin"]):
		return "Kesende bu kadar altın yok."
	if a["yer"].any(func(x): return not satilik(k).any(func(y): return y["ad"] == x)):
		return "Bu toprağı satmazlar."
	if v["yer"].any(func(x): return not K.Soylular.verilebilir().any(func(y): return y["ad"] == x)):
		return "Bu toprağı veremezsin."
	for ad in v["yer"]:
		if durum()["satis"].has(ad) and K.gun() - int(durum()["satis"][ad][1]) < SATIS_SURE:
			return "%s daha yeni satılmıştı, kimse yeniden almaz." % ad
		if not (K.yerlesim_bul(ad).get("garnizon_kadro", {}) as Dictionary).is_empty():
			return "Önce %s garnizonundaki kendi askerlerini çek." % ad
	if v["esir"].any(func(x): return not esirleri(k).any(func(o): return o["ad"] == x)):
		return "Bu esir artık elinde değil."
	if not istek and a["altin"] == 0 and a["yer"].is_empty() and verilen_deger(k, m) <= 0.0:
		return "Masa boş."
	if v["hafta"] > 0 and durum()["harac"].any(func(h): return h["k"] == k):
		return "Aranızda zaten bir haraç anlaşması var."
	return ""

static func masa_kabul(k: int, m: Dictionary) -> String:
	var K := Kampanya
	var h := masa_engeli(k, m)
	if h != "":
		return h
	if masa_orani(k, m) < 1.0:
		return "Teklifini yeterli bulmadılar."
	var a: Dictionary = m["al"]
	var v: Dictionary = m["ver"]
	var karsiliksiz := istenen_deger(k, m) <= 0.0
	K.yetenek_kazan("soz", 0.0 if karsiliksiz else 8.0)
	var deger := verilen_deger(k, m)
	if v["altin"] > 0:
		K.Maliye.isle("diplomasi", -int(v["altin"]))
	if a["altin"] > 0:
		K.Maliye.isle("diplomasi", int(a["altin"]))
	for ad in v["esir"]:
		for o in esirleri(k):
			if o["ad"] == ad:
				K.esir_birak(o, karsiliksiz)
	for ad in v["yer"]:
		durum()["satis"][ad] = [k, K.gun()]
		_devret(K.yerlesim_bul(ad), k)
	for ad in a["yer"]:
		_devret(K.yerlesim_bul(ad), K.OYUNCU_K)
	if a["baris"]:
		K.baris_yap(K.OYUNCU_K, k)
	if a["pakt"]:
		pakt_yap(k)
	if a["ittifak"]:
		K.ittifak_kur(k)
	if int(a["savas"]) >= 0:
		K.savas_ilan(k, a["savas"])
	if v["hafta"] > 0:
		harac_ekle(k, -int(v["hafta"]))
	if karsiliksiz and deger > 0.0:  # armağan
		var n := clampi(int(deger / 60.0), 1, 15)
		K.iliski_degistir(k, n)
		guven_ekle(k, n * 0.5)
	else:
		guven_ekle(k, 2.0)
	return ""

## Anlaşmayla el değiştiren yer
static func _devret(y: Dictionary, k: int) -> void:
	var K := Kampanya
	if y.is_empty():
		return
	y["krallik"] = k
	y["sahip"] = "Sen" if k == K.OYUNCU_K else _lord_sec(k, y["konum"])
	for ad in ["vergi", "insaat", "kent", "garnizon_kadro", "garnizon_sayi"]:
		y.erase(ad)
	K.Halk.temizle(y)
	for o in K.esirler():  # zindandaki esirler ordunla yürür
		if o.get("zindan", "") == y["ad"]:
			o.erase("zindan")
	y["garnizon"] = K.krallik_birligi(k, 10 if k == K.OYUNCU_K else int(K.GARNIZON[y["tur"]])) if y["tur"] != "koy" else {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.haber("Gün %d: %s anlaşmayla %s krallığına geçti." % [K.gun(), y["ad"], K.kr(k)["ad"]])

static func _lord_sec(k: int, konum: Vector2) -> String:
	var en := ""
	var uz := INF
	for o in Kampanya.ordular:
		if o["tur"] == "lord" and o["krallik"] == k and not o.get("esir", false) and (o["konum"] as Vector2).distance_to(konum) < uz:
			uz = (o["konum"] as Vector2).distance_to(konum)
			en = o["ad"]
	return en if en != "" else Kampanya.kr(k)["ad"]

# ---------------------------------------------------------------- krallıkların teklifleri

static func teklif_metni(t: Dictionary) -> String:
	var K := Kampanya
	var ad: String = K.kr(t["k"])["ad"]
	match t["tur"]:
		"pakt": return "%s elçisi: \"Sınırımızda ikimizin de işi çok. %d gün birbirimize kılıç çekmeyelim.\"" % [ad, PAKT_GUN]
		"tehdit": return "%s elçisi: \"Hükümdarım haftada %d altın ister, %d hafta. Karşılığında sınırınız sessiz kalır.\"" % [ad, t["tutar"], HARAC_HAFTA]
		"esir": return "%s elçisi: \"%s sizde esir. Onun için %d altın veririz.\"" % [ad, t["ad"], t["tutar"]]
	return "%s elçisi: \"Düşmanımız çok, dostumuz az. Savunma ittifakına ne dersiniz?\"" % ad

static func _teklif_uret() -> void:
	var K := Kampanya
	var d := durum()
	var adaylar := []
	for k in K.KRALLIKLAR.size():
		if not K.yasiyor(k):
			continue
		for o in esirleri(k):
			adaylar.append({"k": k, "tur": "esir", "ad": o["ad"], "tutar": int(K.fidye_degeri(o) * 1.25)})
			break
		if K.savasta(K.OYUNCU_K, k):
			continue
		if pakt_kalan(k) == 0 and not K._ortak(K.OYUNCU_K, k):
			if pakt_sayisi() < 3 and guven(k) >= GUVEN_AZ and int(K.iliski[k]) >= 0 and K.savas_sayisi(k) >= 1:
				adaylar.append({"k": k, "tur": "pakt", "ad": "", "tutar": 0})
			if guc_orani(k) > 1.6 and int(K.iliski[k]) < 15 and not hisim(k) and not d["harac"].any(func(h): return h["k"] == k):
				adaylar.append({"k": k, "tur": "tehdit", "ad": "", "tutar": clampi(int(guc_orani(k) * 5.0) * 5, 30, 90)})
		if al_engeli(k, "ittifak") == "" and K.savas_sayisi(k) >= 1:
			adaylar.append({"k": k, "tur": "ittifak", "ad": "", "tutar": 0})
	d["teklif_gun"] = K.gun() + TEKLIF_ARA + randi() % 5
	if adaylar.is_empty():
		return
	d["teklif"] = adaylar[randi() % adaylar.size()]
	d["teklif"]["gun"] = K.gun()
	K.haber("Gün %d: %s elçi yolladı. Klan ekranının Krallık sayfasında %d gün içinde yanıtla." % [K.gun(), K.kr(d["teklif"]["k"])["ad"], TEKLIF_SURE])

static func teklif_yanitla(kabul: bool) -> String:
	var K := Kampanya
	var d := durum()
	var t: Dictionary = d["teklif"]
	if t.is_empty() or engel(t["k"]) != "":
		d["teklif"] = {}
		return "Bekleyen elçi yok."
	var k: int = t["k"]
	if kabul:
		match t["tur"]:
			"pakt":
				if al_engeli(k, "pakt") != "":
					return al_engeli(k, "pakt")
				pakt_yap(k)
				guven_ekle(k, 4.0)
			"ittifak":
				var h: String = K.ittifak_kur(k)
				if h != "":
					return h
				guven_ekle(k, 4.0)
			"tehdit":
				if K.savasta(K.OYUNCU_K, k) or d["harac"].any(func(h): return h["k"] == k):
					d["teklif"] = {}
					return "Bu teklifin hükmü kalmadı."
				harac_ekle(k, -int(t["tutar"]))
				pakt_yap(k, HARAC_HAFTA * 7 + 3)
			"esir":
				var e := esirleri(k).filter(func(o): return o["ad"] == t["ad"])
				if e.is_empty():
					d["teklif"] = {}
					return "Bu esir artık elinde değil."
				K.esir_fidye(e[0], t["tutar"])
	elif t["tur"] == "tehdit":
		K.iliski_degistir(k, -8)
		if randf() < 0.45 and not saldirmaz(k, K.OYUNCU_K) and K.savas_sayisi(K.OYUNCU_K) < 2:
			d["teklif"] = {}
			K.savas_ilan(k, K.OYUNCU_K)
			return ""
	else:
		K.iliski_degistir(k, -2)
	d["teklif"] = {}
	return ""

# ---------------------------------------------------------------- gün

static func gunluk() -> void:
	var K := Kampanya
	if not K.Yonetim.kral():
		if not K.diplomasi.is_empty():
			K.diplomasi = {}
		return
	var d := durum()
	for k in d["pakt"].keys():
		if not K.yasiyor(k):
			d["pakt"].erase(k)
		elif pakt_kalan(k) == 0:
			d["pakt"].erase(k)
			guven_ekle(k, 10.0)  # tutulan söz
			K.haber("Gün %d: %s ile saldırmazlık süresi doldu. İki taraf da sözünü tuttu." % [K.gun(), K.kr(k)["ad"]])
	for k in d["guven"].keys():
		d["guven"][k] = move_toward(float(d["guven"][k]), GUVEN_ILK, 0.15)
	for k in d["uydurma"].keys():
		if K.gun() >= int(d["uydurma"][k]):
			d["uydurma"].erase(k)
			neden_ekle(k, "uydurma")
			if randf() < 0.3:
				guven_ekle(k, -12.0)
				K.iliski_degistir(k, -10)
				K.haber("Gün %d: Senet hazır, ama %s casusları sahte olduğunu fısıldıyor." % [K.gun(), K.kr(k)["ad"]])
			else:
				K.haber("Gün %d: Kâtiplerin %s üstünde eski bir hak senedi buldu. Artık savaş için haklı nedenin var." % [K.gun(), K.kr(k)["ad"]])
	if K.gun() % 7 == 0:
		_harac_gunu()
	if not d["teklif"].is_empty():
		if not K.yasiyor(d["teklif"]["k"]) or K.gun() - int(d["teklif"]["gun"]) >= TEKLIF_SURE:
			K.haber("Gün %d: %s elçisi yanıt alamadan döndü." % [K.gun(), K.kr(d["teklif"]["k"])["ad"]])
			teklif_yanitla(false)
	elif K.gun() >= int(d["teklif_gun"]):
		_teklif_uret()
