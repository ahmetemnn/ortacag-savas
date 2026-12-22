extends RefCounted
## 0.88 imparatorluk: haritanın sekiz ülkesinden tuttukların eyalet olur; vali, siyaset, istikrar, özerklik ve ferman.
## Durum Kampanya.imparator içinde. Eyalet kurulmadıkça hiçbir sayı değişmez: eski krallık aynı kalır.

const N := 8
const EYALET_YER := 3
const EYALET_BEDEL := 400
const ILAN := {"eyalet": 3, "yer": 14, "mesruiyet": 60, "altin": 4000}
## siyaset -> [ad, vergi payı, istikrar]
const SIYASET := {"yumusak": ["Yumuşak el", -0.1, 12.0], "denge": ["Töre neyse o", 0.0, 0.0], "siki": ["Demir el", 0.15, -14.0]}
const VALI_ISTIKRAR := [-12.0, 6.0, 12.0, 18.0]
const VALI_VERGI := [0.0, 0.02, 0.05, 0.08]
const VALI_ARA := 10
const KUR_ARA := 30       # kaldırılan eyaletin yeniden kurulması
const KALDIR_EN_AZ := 45.0
const ISTIKRAR_VERGI := 0.008
const OZERK_VERGI := 0.7
const EN_AZ_EYALET := 2
const TEHLIKE := 25.0
const SABIR := 8
const TALEP_SURE := 10
const FERMAN_ARA := 45
## ad -> [başlık, anlatım, bedel, süre, Yonetim etkileri, istikrar]
const FERMANLAR := {
	"af": ["Af yılı", "Zindan kapıları açılır, eski borçlar silinir.", 0, 20, {"vergi": -10, "halk": 5}, 14.0],
	"sefer": ["Büyük sefer çağrısı", "Her eyalet sancağını yollar. Köylerde ekin biçecek el azalır.", 0, 25, {"ordu": 18, "moral": 5, "lord_asker": 4}, -8.0],
	"yol": ["İmparator yolları", "Köprüler onarılır, hanların kapısı gece de açık kalır.", 1500, 30, {"imtiyaz": 20, "isletme": 12, "vergi": 4}, 4.0],
}
const UNVAN := {"ordu": 10, "lord_asker": 5, "mesruiyet": 5, "ikna": 8, "vergi": 5}

static func durum() -> Dictionary:
	if Kampanya.imparator.is_empty():
		Kampanya.imparator = {"eyalet": {}, "ilan": 0, "ferman": "", "ferman_gun": -999, "kaldirilan": {}}
	return Kampanya.imparator

static var _bolgeler := {}

## Yerin eski ülkesi. Yalnız konuma bağlıdır; gürültü hesabı pahalı olduğundan saklanır.
static func ulke(y: Dictionary) -> int:
	var p: Vector2 = y["konum"]
	if not _bolgeler.has(p):
		if _bolgeler.size() > 600:
			_bolgeler.clear()
		_bolgeler[p] = Kampanya.bolge(p.x, p.y)
	return _bolgeler[p]

static func yerler(e: int) -> Array:
	return Kampanya.yerlesimler.filter(func(y): return y["krallik"] == Kampanya.OYUNCU_K and not y.get("bagimsiz", false) and ulke(y) == e)

static func eyalet(e: int) -> Dictionary:
	return Kampanya.imparator.get("eyalet", {}).get(e, {})

static func eyaletler() -> Array:
	return Kampanya.imparator.get("eyalet", {}).keys()

static func ad(e: int) -> String:
	return Kampanya.KRALLIKLAR[e]["ad"] + " eyaleti"

## Başkentin durduğu ülke senin yurdundur.
static func yurt() -> int:
	var b: Dictionary = Kampanya.yerlesim_bul(String(Kampanya.taht.get("baskent", "")))
	return ulke(b) if not b.is_empty() else -1

static func kur_engeli(e: int) -> String:
	var K := Kampanya
	if not K.Yonetim.kral() or not K.Yonetim.durum()["kuruldu"]:
		return "Önce tahtını kur."
	if not eyalet(e).is_empty():
		return "Bu eyalet zaten kurulu."
	var kalan := int(K.imparator.get("kaldirilan", {}).get(e, -999)) + KUR_ARA - K.gun()
	if kalan > 0:
		return "Kaldırdığın eyalet %d gün sonra yeniden kurulabilir." % kalan
	var l := yerler(e)
	if l.size() < EYALET_YER:
		return "Bu ülkede en az %d yer tutmalısın (%d)." % [EYALET_YER, l.size()]
	if not l.any(func(y): return y["tur"] != "koy"):
		return "Eyaletin merkezi olacak bir şehir ya da kale gerekir."
	if K.altin < EYALET_BEDEL:
		return "Yeterli altının yok (%d)." % EYALET_BEDEL
	return ""

static func kur(e: int) -> String:
	var h := kur_engeli(e)
	if h != "":
		return h
	Kampanya.Maliye.kalem = "sehir"
	Kampanya.altin -= EYALET_BEDEL
	durum()["eyalet"][e] = {"vali": "", "vali_gun": -99, "siyaset": "denge", "istikrar": 50.0, "ofke": 0, "talep": 0, "ozerk": false, "gun": Kampanya.gun(), "ihsan": 0, "soruldu": false}
	Kampanya.haber("Gün %d: %s kuruldu. Mührü bir valiyi bekliyor." % [Kampanya.gun(), ad(e)])
	return ""

static func dagit(e: int) -> String:
	if eyalet(e).is_empty():
		return "Böyle bir eyalet yok."
	if int(eyalet(e)["talep"]) > 0:
		return "Önce eyaletin isteğini yanıtla."
	if eyalet(e)["ozerk"]:
		return "Önce özerkliğini kaldırmalısın."
	if float(eyalet(e)["istikrar"]) < KALDIR_EN_AZ:
		return "İstikrar %d'in altındayken eyalet kaldırılmaz." % int(KALDIR_EN_AZ)
	if not Kampanya.Soylular.lord(eyalet(e)["vali"]).is_empty():
		Kampanya.Soylular.hatir(eyalet(e)["vali"], -15.0)
	durum()["eyalet"].erase(e)
	durum()["kaldirilan"][e] = Kampanya.gun()
	Kampanya.haber("Gün %d: %s kaldırıldı, toprakları doğrudan saraya bağlandı." % [Kampanya.gun(), ad(e)])
	return ""

# ---------------------------------------------------------------- vali

static func yetenek(kisi: String) -> int:
	return 0 if kisi == "" else 1 + absi(hash("vali:" + kisi)) % 3

static func valilik(kisi: String) -> int:
	for e in eyaletler():
		if eyalet(e)["vali"] == kisi:
			return e
	return -1

static func _uygun(kisi: String) -> bool:
	var S := Kampanya.Soylular
	return S.sahip_gecerli(kisi) and S.koltugu(kisi) == "" and String(Kampanya.Yoldas.bul(kisi).get("gorev", "")) == ""

static func adaylar() -> Array:
	var K := Kampanya
	var l: Array = K.Soylular.lordlar().map(func(o): return o["ad"]) + K.yoldaslar.map(func(x): return x["ad"])
	l = l.filter(func(a): return _uygun(a) and valilik(a) < 0)
	l.sort_custom(func(a, b): return yetenek(a) > yetenek(b))
	return l

static func vali_ata(e: int, kisi: String) -> String:
	var K := Kampanya
	var x := eyalet(e)
	if x.is_empty():
		return "Böyle bir eyalet yok."
	if kisi == x["vali"]:
		return "Vali zaten o."
	var kalan := int(x["vali_gun"]) + VALI_ARA - K.gun()
	if x["vali"] != "" and kalan > 0:
		return "Vali %d gün daha değişemez." % kalan
	if kisi != "" and (not _uygun(kisi) or valilik(kisi) >= 0):
		return "%s vali olamaz." % kisi
	if x["vali"] != "" and not K.Soylular.lord(x["vali"]).is_empty():
		K.Soylular.hatir(x["vali"], -15.0)
	x["vali"] = kisi
	x["vali_gun"] = K.gun()
	if kisi != "":
		if not K.Soylular.lord(kisi).is_empty():
			K.Soylular.hatir(kisi, 8.0)
		K.haber("Gün %d: %s, %s valisi oldu." % [K.gun(), kisi, ad(e)])
	return ""

static func siyaset_sec(e: int, s: String) -> String:
	if eyalet(e).is_empty() or not SIYASET.has(s):
		return "Olmaz."
	eyalet(e)["siyaset"] = s
	return ""

# ---------------------------------------------------------------- istikrar

static func ferman() -> Array:
	var d := Kampanya.imparator
	var f := String(d.get("ferman", ""))
	return FERMANLAR[f] if f != "" and Kampanya.gun() < int(d["ferman_gun"]) + int(FERMANLAR[f][3]) else []

static func kalemler(e: int) -> Array:
	var K := Kampanya
	var x := eyalet(e)
	var l := yerler(e)
	var doluluk := 0.0
	var surlu := 0
	var isyan := 0
	for y in l:
		if y["tur"] != "koy":
			surlu += 1
			doluluk += clampf(float(K.toplam(K.garnizon(y))) / maxf(1.0, K.garnizon_siniri(y)), 0.0, 1.0)
			isyan += 1 if K.Halk.isyanda(y) else 0
	var b: Dictionary = K.yerlesim_bul(String(K.Yonetim.durum()["baskent"]))
	var uzak := 0.0
	if not b.is_empty() and not l.is_empty():
		var orta := Vector2.ZERO
		for y in l:
			orta += y["konum"]
		uzak = (orta / l.size()).distance_to(b["konum"])
	var f := ferman()
	var k := [["Taban", 48.0], ["Vali" if x["vali"] != "" else "Vali yok", VALI_ISTIKRAR[yetenek(x["vali"])]], [SIYASET[x["siyaset"]][0], SIYASET[x["siyaset"]][2]],
		["Garnizonlar", (doluluk / surlu * 16.0 - 6.0) if surlu > 0 else -6.0], ["Başka halk", 0.0 if yurt() == e else -10.0], ["Uzaklık", -minf(12.0, uzak / 14.0)],
		["Meşruiyetin", (float(K.Yonetim.durum()["mesruiyet"]) - 40.0) * 0.2], ["Savaş", -6.0 if K.krallik_savasta(K.OYUNCU_K) else 0.0], ["Ayaklanan şehir", -10.0 * isyan],
		["Özerklik", 22.0 if x["ozerk"] else 0.0], ["Ferman", float(f[5]) if not f.is_empty() else 0.0]]
	return k.filter(func(t): return absf(t[1]) >= 0.5)

static func hedef(e: int) -> float:
	return clampf(kalemler(e).reduce(func(t, x): return t + float(x[1]), 0.0), 0.0, 100.0)

static func hal(i: float) -> String:
	if i < TEHLIKE: return "kaynıyor"
	if i < 45.0: return "huzursuz"
	return "sakin" if i < 70.0 else "sadık"

## Eyaletteki yerin vergisine çarpan; kampanya.gd vergi_geliri içinden okunur.
static func vergi_carpani(y: Dictionary) -> float:
	if Kampanya.imparator.is_empty() or y["krallik"] != Kampanya.OYUNCU_K or Kampanya.imparator["eyalet"].is_empty():
		return 1.0
	var x := eyalet(ulke(y))
	if x.is_empty():
		return 1.0
	if int(x["talep"]) > 0:
		return 0.5
	return maxf(0.3, 1.05 + SIYASET[x["siyaset"]][1] + VALI_VERGI[yetenek(x["vali"])] + (float(x["istikrar"]) - 50.0) * ISTIKRAR_VERGI) * (OZERK_VERGI if x["ozerk"] else 1.0)

## Yonetim.etki'ye eklenir.
static func etki(a: String) -> float:
	if Kampanya.imparator.is_empty():
		return 0.0
	var t := float(UNVAN.get(a, 0)) if imparator() else 0.0
	var f := ferman()
	return t + (float(f[4].get(a, 0)) if not f.is_empty() else 0.0)

# ---------------------------------------------------------------- talep ve isyan

static func isyancilar(e: int) -> Dictionary:
	for o in Kampanya.ordular:
		if int(o.get("eyalet_isyani", -1)) == e:
			return o
	return {}

static func ihsan_bedeli(e: int) -> int:
	# Her ihsan bir sonrakini pahalılaştırır: para yerine düzen gerekir
	return int((200 + yerler(e).size() * 60) * (1.0 + 0.5 * int(eyalet(e).get("ihsan", 0))))

static func ozerklik_ver(e: int) -> String:
	var x := eyalet(e)
	if x["ozerk"]:
		return "Bu eyalet zaten özerk."
	if int(x["talep"]) == 0:
		return "Özerklik isteyen yok."
	x["ozerk"] = true
	_yatisti(e, 45.0)
	Kampanya.haber("Gün %d: %s özerk oldu. Kendi yargıcı, kendi türküsü; hazineye vergisinin onda yedisi gelir." % [Kampanya.gun(), ad(e)])
	return ""

static func ozerklik_kaldir(e: int) -> String:
	var x := eyalet(e)
	if not x["ozerk"]:
		return "Bu eyalet özerk değil."
	if float(x["istikrar"]) < 55.0:
		return "İstikrar 55'in altındayken özerklik geri alınmaz."
	x["ozerk"] = false
	x["istikrar"] = float(x["istikrar"]) - 20.0
	Kampanya.haber("Gün %d: %s artık özerk değil." % [Kampanya.gun(), ad(e)])
	return ""

static func ihsan_dagit(e: int) -> String:
	var K := Kampanya
	if K.altin < ihsan_bedeli(e):
		return "Yeterli altının yok (%d)." % ihsan_bedeli(e)
	K.Maliye.kalem = "sehir"
	K.altin -= ihsan_bedeli(e)
	eyalet(e)["ihsan"] = int(eyalet(e).get("ihsan", 0)) + 1
	_yatisti(e, 40.0)
	K.haber("Gün %d: %s yatıştı. Ambarlar senin altınınla doldu, kalabalık dağıldı." % [K.gun(), ad(e)])
	return ""

## Bastırma: isyancılar eyalet merkezinin dışında toplanır. Döner: ordu
static func bastir(e: int) -> Dictionary:
	var K := Kampanya
	var o := isyancilar(e)
	if not o.is_empty():
		return o
	var l := yerler(e)
	if l.is_empty():
		return {}
	l.sort_custom(func(a, b): return K.refah(a) > K.refah(b))
	var n := clampi(14 + l.size() * 4, 20, 70)
	o = K._ordu("haydut", ad(e) + " isyancıları", -1, K._bos_kara(l[0]["konum"], 8.0), {"piyade": int(n * 0.6), "okcu": n - int(n * 0.6) - int(n * 0.12), "suvari": int(n * 0.12), "atli_okcu": 0})
	o["sabit"] = true
	o["eyalet_isyani"] = e
	eyalet(e)["talep"] = K.gun()  # sefere çıkana bir kez yol süresi tanınır
	K.ordular.append(o)
	return o

static func _yatisti(e: int, en_az: float) -> void:
	var x := eyalet(e)
	x["talep"] = 0
	x["soruldu"] = false
	x["ofke"] = 0
	x["istikrar"] = maxf(en_az, float(x["istikrar"]))
	var o := isyancilar(e)
	if not o.is_empty():
		Kampanya.ordular.erase(o)

## Oyuncunun zaferinde: eyalet isyancıları yenildiyse true.
static func yendin(d: Dictionary) -> bool:
	if not d.has("eyalet_isyani"):
		return false
	var e := int(d["eyalet_isyani"])
	if not eyalet(e).is_empty():
		_yatisti(e, 38.0)
		Kampanya.destek = maxi(0, Kampanya.destek - 4)
		Kampanya.haber("Gün %d: %s isyanı bastırıldı. Halk desteğin 4 azaldı." % [Kampanya.gun(), ad(e)])
	return true

## Yanıtsız kalan eyaletten surlu bir yer kopar; başkent kopmaz.
static func _kop(e: int) -> void:
	var K := Kampanya
	var l := yerler(e).filter(func(y): return y["tur"] != "koy" and not K.Yonetim.baskent_mi(y) and K.Kusatma.abluka(y).is_empty())
	_yatisti(e, 34.0)
	if l.is_empty():
		for y in yerler(e):
			y["refah"] = K.refah(y) * 0.8
		K.haber("Gün %d: %s günlerce karıştı. Ambarlar boş, tarlalar ekilmedi." % [K.gun(), ad(e)])
		return
	l.sort_custom(func(a, b): return K.toplam(K.garnizon(a)) < K.toplam(K.garnizon(b)))
	var lord: Dictionary = K.Halk._yeni_efendi(l[0])
	if lord.is_empty():
		return
	K.haber("Gün %d: Yatıştırılamayan %s ayaklandı; %s kapısını %s için açtı." % [K.gun(), ad(e), l[0]["ad"], lord["ad"]])
	K.yz_ele_gecir(lord, l[0])
	if is_instance_valid(HaritaSahne.ornek):
		HaritaSahne.ornek._yerlesim_yenile(l[0])

## Haritada bir kez açılacak talep penceresinin eyaleti; yoksa -1.
static func sorulacak() -> int:
	for e in eyaletler():
		if int(eyalet(e)["talep"]) > 0 and not eyalet(e).get("soruldu", false):
			return e
	return -1

## Eyaletten doğrudan keseye gelen günlük vergi: [senin yerlerin, lordlardaki yer sayısı]
static func gelir(e: int) -> Array:
	var t := 0
	var lordda := 0
	for y in yerler(e):
		if y["sahip"] == "Sen":
			t += Kampanya.vergi_geliri(y)
		else:
			lordda += 1
	return [t, lordda]

# ---------------------------------------------------------------- imparatorluk

static func imparator() -> bool:
	return int(Kampanya.imparator.get("ilan", 0)) > 0 and Kampanya.Yonetim.kral()

static func ilan_sartlari() -> Array:
	var K := Kampanya
	return [["Kurulu eyalet", eyaletler().size(), ILAN["eyalet"]], ["Tuttuğun yer", K.yerlesimler.filter(func(y): return y["krallik"] == K.OYUNCU_K).size(), ILAN["yer"]],
		["Meşruiyet", int(K.Yonetim.durum()["mesruiyet"]), ILAN["mesruiyet"]], ["Altın", K.altin, ILAN["altin"]]]

static func ilan_engeli() -> String:
	var K := Kampanya
	if imparator():
		return "Zaten imparatorsun."
	if not K.Yonetim.kral() or int(K.Yonetim.durum()["tac"]) == 0:
		return "Önce mührü kuşanmalısın." if K.taht.get("bicim", "") == "cumhuriyet" else "Önce taç giymelisin."
	for s in ilan_sartlari():
		if s[1] < s[2]:
			return "%s yetersiz: %d / %d." % s
	return ""

static func ilan_et() -> String:
	var K := Kampanya
	var h := ilan_engeli()
	if h != "":
		return h
	K.Maliye.kalem = "sehir"
	K.altin -= ILAN["altin"]
	durum()["ilan"] = K.gun()
	K.un += 60
	for k in N:
		if K.yasiyor(k):
			K.iliski_degistir(k, -12)
	K.haber("Gün %d: %s artık bir imparatorluk. Komşu saraylarda haritalar yeniden açıldı." % [K.gun(), K.oyuncu_krallik_adi])
	return ""

static func ferman_engeli(f: String) -> String:
	var K := Kampanya
	if not imparator():
		return "Ferman yazmak imparatorun hakkıdır."
	if not FERMANLAR.has(f):
		return "Böyle bir ferman yok."
	var kalan := int(durum()["ferman_gun"]) + FERMAN_ARA - K.gun()
	if kalan > 0:
		return "Yeni ferman için %d gün bekle." % kalan
	return "Yeterli altının yok (%d)." % int(FERMANLAR[f][2]) if K.altin < int(FERMANLAR[f][2]) else ""

static func ferman_yaz(f: String) -> String:
	var h := ferman_engeli(f)
	if h != "":
		return h
	Kampanya.Maliye.kalem = "sehir"
	Kampanya.altin -= int(FERMANLAR[f][2])
	durum()["ferman"] = f
	durum()["ferman_gun"] = Kampanya.gun()
	Kampanya.haber("Gün %d: Ferman okundu: %s." % [Kampanya.gun(), FERMANLAR[f][0]])
	return ""

static func gunluk() -> void:
	var K := Kampanya
	if K.imparator.is_empty():
		return
	if not K.Yonetim.kral():
		K.imparator = {}  # taç düştü: yeni krallık eyaletsiz başlar
		K.ordular = K.ordular.filter(func(o): return not o.has("eyalet_isyani"))
		return
	var d := durum()
	for e in eyaletler():
		var x := eyalet(e)
		if yerler(e).is_empty():
			_yatisti(e, 0.0)
			d["eyalet"].erase(e)
			K.haber("Gün %d: %s elinden çıktı." % [K.gun(), ad(e)])
			continue
		if x["vali"] != "" and not _uygun(x["vali"]):
			K.haber("Gün %d: %s valisiz kaldı." % [K.gun(), ad(e)])
			x["vali"] = ""
		x["istikrar"] = move_toward(float(x["istikrar"]), hedef(e), 1.5)
		if int(x["talep"]) > 0:
			var kalan: int = int(x["talep"]) + TALEP_SURE - K.gun()
			if kalan in [5, 2]:
				K.haber("Gün %d: %s hâlâ yanıt bekliyor, %d gün kaldı. Klan ekranının Krallık sayfasından yanıtla." % [K.gun(), ad(e), kalan])
			if kalan <= 0 and K.bekleyen_savas.is_empty():
				_kop(e)
			continue
		x["ofke"] = int(x["ofke"]) + 1 if float(x["istikrar"]) < TEHLIKE else 0
		if float(x["istikrar"]) >= 60.0:
			x["ihsan"] = 0
		if int(x["ofke"]) >= SABIR:
			x["talep"] = K.gun()
			K.haber("Gün %d: %s kapına elçi yolladı: istekleri karşılanmazsa isyan edecekler. %d gün içinde Klan ekranının Krallık sayfasından yanıtla." % [K.gun(), ad(e), TALEP_SURE])
	if int(d["ilan"]) > 0 and eyaletler().size() < EN_AZ_EYALET:
		d["ilan"] = 0
		d["ferman"] = ""
		K.Yonetim.durum()["mesruiyet"] = maxf(0.0, float(K.Yonetim.durum()["mesruiyet"]) - 15.0)
		K.haber("Gün %d: Eyaletleri dağılan imparatorluğun adı haritalardan silindi. Meşruiyetin 15 azaldı." % K.gun())

# ---------------------------------------------------------------- kayıt

static func _t(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or not v.get("eyalet") is Dictionary:
		return {}
	var g: int = Kampanya.gun()
	var d := {"eyalet": {}, "ilan": int(_t(v.get("ilan"), 0, g, 0)), "ferman": v["ferman"] if v.get("ferman") is String and FERMANLAR.has(v["ferman"]) else "", "ferman_gun": int(_t(v.get("ferman_gun"), -999, g, -999)), "kaldirilan": {}}
	if v.get("kaldirilan") is Dictionary:
		for e in v["kaldirilan"]:
			if e is int and e >= 0 and e < N:
				d["kaldirilan"][e] = int(_t(v["kaldirilan"][e], -999, g, -999))
	for e in v["eyalet"]:
		var x = v["eyalet"][e]
		if not e is int or e < 0 or e >= N or not x is Dictionary:
			continue
		d["eyalet"][e] = {"vali": x["vali"] if x.get("vali") is String else "", "vali_gun": int(_t(x.get("vali_gun"), -99, g, -99)), "siyaset": x["siyaset"] if x.get("siyaset") is String and SIYASET.has(x["siyaset"]) else "denge",
			"istikrar": _t(x.get("istikrar"), 0, 100, 50), "ofke": int(_t(x.get("ofke"), 0, SABIR, 0)), "talep": int(_t(x.get("talep"), 0, g, 0)), "ozerk": x.get("ozerk") is bool and x["ozerk"], "gun": int(_t(x.get("gun"), 0, g, g)), "ihsan": int(_t(x.get("ihsan"), 0, 20, 0)), "soruldu": x.get("soruldu") is bool and x["soruldu"]}
	return d
