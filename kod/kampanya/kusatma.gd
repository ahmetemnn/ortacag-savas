extends RefCounted
## 0.75 uzun kuşatma: ambar, kamp işleri, huruç, teslim pazarlığı ve yardım ordusu.
## Oyuncunun kuşatması Kampanya.kusatma'da durur. Kuşatılan her yerin ambarı y["abluka"]'dadır
## (oyuncu da yapay zekâ da aynı kuralı kullanır); kuşatan gidince kaydın süresi kendiliğinden geçer.

const MESAFE := 7.0          # oyuncu bundan uzağa giderse kuşatma kalkar
const HAZIRLIK_SAAT := 24.0  # hücumdan önce kampta geçecek en az süre
const YZ_AZAMI_GUN := 18.0
## Ambarın günlük tüketimi: çembersiz, çemberli, yapay zekâ kuşatması
const TUKETIM := 0.6
const TUKETIM_CEMBER := 1.0
const TUKETIM_YZ := 1.3
const AMBAR := {"sehir": 14.0, "kale": 18.0, "koy": 0.0}
const REFAH_TABAN := {"sehir": 4000.0, "kale": 1400.0, "koy": 380.0}
const CAGRI_ARA := 2
const KOY_ARA := 6
const TESLIM_ESIK := 10.0

const ISLER := {
	"merdiven": ["Merdiven ve koçbaşı", "Hücumda surların üstünlüğünü azaltır. Koçbaşı yüzde 35'te hazır olur."],
	"siper": ["Kazıklı siper", "Huruçta az kayıp verdirir. Yardım ordusu gelince garnizon dışarı çıkamaz, sen de siperden savaşırsın."],
	"cember": ["Kuşatma çemberi", "Kaçak erzakı ve ulakları keser: ambar hızlı boşalır, yardım ordusu geç toplanır."],
}
## 0.76 araçlar: ad, iş, altın, en çok, hücuma katkı, açıklama
const ARACLAR := {
	"balista": ["Balista", 45.0, 110, 2, 0.03, "Uzun demir oklarla sur üstündekileri tek tek düşürür."],
	"mancinik": ["Mancınık", 70.0, 160, 2, 0.04, "Taşı kalabalığın ortasına düşürür, sur balistalarını susturur."],
	"kule": ["Yürüyen kule", 100.0, 210, 2, 0.06, "Üç kişi surun dibine iter. Yanaşınca askerin rahatça sura çıkar."],
	"agir": ["Ağır mancınık", 130.0, 280, 1, 0.08, "Üç isabetle bir sur parçasını yıkar: önce sağ, sonra sol, ardından köşe kuleleri."],
}
const KOSULLAR := {
	"serbest": ["Silahlarıyla çıksınlar", "En kolay kabul edilen koşul. Askerlerin yarısı en yakın lordlarına katılır, sahibi sana saygı duyar.", -18.0],
	"can": ["Canları bağışlansın", "Silahlarını bırakıp dağılırlar.", -6.0],
	"kayitsiz": ["Koşulsuz teslim", "Hepsi esir düşer. En zor kabul edilen koşul.", 8.0],
}

# ---------------------------------------------------------------- ambar (herkes için)

static func ambar_azami(y: Dictionary) -> float:
	return AMBAR[y["tur"]] * clampf(Kampanya.refah(y) / REFAH_TABAN[y["tur"]], 0.7, 1.3) + 3.0 * Kampanya.bina_seviye(y, "ambar")

## Süren kuşatmanın kaydı; kuşatan çekileli bir günü geçtiyse {}.
static func abluka(y: Dictionary) -> Dictionary:
	var a = y.get("abluka")
	return a if a is Dictionary and Kampanya.saat - float(a["son"]) < 25.0 else {}

static func abluka_tut(y: Dictionary) -> Dictionary:
	if abluka(y).is_empty():
		y["abluka"] = {"basla": Kampanya.saat, "son": Kampanya.saat, "erzak": ambar_azami(y), "ac": 0, "gun": Kampanya.gun()}
	y["abluka"]["son"] = Kampanya.saat
	return y["abluka"]

## Bir günlük tüketim. Ambar boşsa garnizon erir; eksilen asker sayısını döndürür.
static func abluka_gunu(y: Dictionary, sikilik: float) -> int:
	var a := abluka_tut(y)
	sikilik *= 0.6 if y.has("tahliye") else 1.0
	if savunmada(y):  # içerideki oyuncu ordusu da ambardan yer
		sikilik *= 1.0 + minf(1.0, Kampanya.toplam(Kampanya.oyuncu()["birlik"]) / 80.0)
	if int(a["gun"]) == Kampanya.gun():
		return 0
	a["gun"] = Kampanya.gun()
	a["erzak"] = maxf(0.0, float(a["erzak"]) - sikilik)
	if a["erzak"] > 0.0:
		return 0
	a["ac"] = int(a["ac"]) + 1
	var g: Dictionary = Kampanya.garnizon_ordusu(y)
	var once: int = Kampanya.toplam(g["birlik"])
	Kampanya._kayip(g, ceili(once * minf(0.04 + 0.02 * int(a["ac"]), 0.14)))
	return once - Kampanya.toplam(g["birlik"])

static func aclik_carpani(y: Dictionary) -> float:
	return clampf(1.0 - 0.06 * int(abluka(y).get("ac", 0)), 0.7, 1.0)

# ---------------------------------------------------------------- sur hasarı ve onarımı

const ONARIM_GUN := 0.07      # ustalar tutulunca günde
const ONARIM_KENDI := 0.03    # başkasının yerinde her gün
const ONARIM_BEDEL := 1100.0

static func sur_hasar(y: Dictionary) -> float:
	return float(y.get("sur_hasar", 0.0))

static func hasar_ver(y: Dictionary, n: float) -> void:
	if n > 0.0:
		y.erase("sur_onarim")  # yeni yıkım yeni pazarlık ister
		y["sur_hasar"] = clampf(maxf(sur_hasar(y), n) + minf(sur_hasar(y), n) * 0.5, 0.0, 0.9)

static func onarim_bedeli(y: Dictionary) -> int:
	return ceili(sur_hasar(y) * ONARIM_BEDEL * (1.0 if y["tur"] == "sehir" else 0.7))

static func onar(y: Dictionary) -> String:
	if sur_hasar(y) <= 0.0:
		return "Surlar sağlam."
	if y.get("sur_onarim", false):
		return "Ustalar zaten çalışıyor."
	if Kampanya.altin < onarim_bedeli(y):
		return "Yeterli altının yok."
	Kampanya.Maliye.kalem = "insaat"
	Kampanya.altin -= onarim_bedeli(y)
	y["sur_onarim"] = true
	return ""

static func onarim_gunu() -> void:
	for y in Kampanya.yerlesimler:
		if not y.has("sur_hasar") or not abluka(y).is_empty():
			continue  # kuşatma altında usta çalışmaz
		var benim: bool = y["sahip"] == "Sen"
		y["sur_hasar"] = maxf(0.0, sur_hasar(y) - (ONARIM_KENDI if not benim else (ONARIM_GUN if y.get("sur_onarim", false) else 0.005)))
		if y["sur_hasar"] <= 0.0:
			y.erase("sur_hasar")
			y.erase("sur_onarim")
			if benim:
				Kampanya.haber("Gün %d: %s surları onarıldı." % [Kampanya.gun(), y["ad"]])

# ---------------------------------------------------------------- oyuncunun kuşatması

static func etkin() -> bool:
	return not Kampanya.kusatma.is_empty()

static func yeri() -> Dictionary:
	return Kampanya.yerlesim_bul(Kampanya.kusatma["yer"]) if etkin() else {}

static func burada(y: Dictionary) -> bool:
	return etkin() and Kampanya.kusatma["yer"] == y["ad"]

## Kamp hâlâ surların önünde ve yer hâlâ düşman mı? Zaman dururken de doğru yanıt verir.
static func gecerli(y: Dictionary) -> bool:
	return burada(y) and Kampanya.kusatilabilir(y) and (y["konum"] as Vector2).distance_to(Kampanya.oyuncu()["konum"]) <= MESAFE

static func tuketim() -> float:
	return TUKETIM_CEMBER if ilerleme("cember") >= 100.0 else TUKETIM

static func kur(y: Dictionary) -> String:
	var K := Kampanya
	if burada(y):
		return ""
	if not K.kusatilabilir(y):
		return "Burası kuşatılamaz."
	if (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) > MESAFE:
		return "Surlara daha yakın olmalısın."
	if K.toplam(K.oyuncu()["birlik"]) < 5:
		return "Kuşatma için en az beş asker gerekir."
	kaldir()
	var k: int = K.yer_krallik(y)
	if K.statu == "bagimsiz" and not K.kisisel_dusman.has(k):
		K.savas_ilan_et(k)  # yalnız azılı olduğu için düşman sayılan yer: suç soğuyunca kuşatma boşa düşmesin
	K.Hafiza.saldirdin(y["sahip"])
	abluka_tut(y)
	K.kusatma = {"yer": y["ad"], "basla": K.saat, "is": "merdiven", "isler": {"merdiven": 0.0, "siper": 0.0, "cember": 0.0},
		"cagri": -99, "huruc": K.gun(), "yardim": {}, "kirilan": 0, "bilgi": false, "haber": "", "arac": {}, "yapim": {}}
	K.Kesif.hal_sec("kamp")
	K.haber("Gün %d: %s surlarının önünde kuşatma kampı kurdun." % [K.gun(), y["ad"]])
	return ""

static func kaldir(neden := "") -> void:
	if not etkin():
		return
	_yardim_dagit()
	var y := yeri()
	if not y.is_empty() and not _yz_kusatiyor(y):
		y.erase("abluka")  # yollar açıldı: ambar dolar, takviye girer
	if neden != "":
		Kampanya.haber("Gün %d: %s" % [Kampanya.gun(), neden])
	Kampanya.kusatma = {}

## Yer düştü ya da el değiştirdi.
static func bitti(y: Dictionary) -> void:
	y.erase("abluka")
	y.erase("sur_onarim")
	y.erase("tahliye")
	if burada(y):
		kaldir()

static func gecen_saat() -> float:
	return Kampanya.saat - float(Kampanya.kusatma.get("basla", Kampanya.saat))

static func is_hizi() -> float:
	var K := Kampanya
	return clampf(14.0 + K.toplam(K.oyuncu()["birlik"]) * 0.3, 14.0, 45.0) * (1.0 + K.Yoldas.etki("muhendis") / 100.0) * (1.0 + K.Beceri.deger("kusatma"))

static func ilerleme(ne: String) -> float:
	return float(Kampanya.kusatma["isler"][ne]) if etkin() else 0.0

static func arac_sayisi(t: String) -> int:
	return int(Kampanya.kusatma.get("arac", {}).get(t, 0))

static func yapim_engeli(t: String) -> String:
	var K := Kampanya
	if not etkin():
		return "Önce kuşatma kampı kur."
	if not K.kusatma["yapim"].is_empty():
		return "Ustalar başka bir araçla uğraşıyor."
	if arac_sayisi(t) >= ARACLAR[t][3]:
		return "Bundan daha fazlası kullanılamaz."
	return "" if K.altin >= ARACLAR[t][2] else "%d altın gerekiyor." % ARACLAR[t][2]

static func arac_yap(t: String) -> String:
	var e := yapim_engeli(t)
	if e != "":
		return e
	Kampanya.Maliye.kalem = "ordu"
	Kampanya.altin -= ARACLAR[t][2]
	Kampanya.kusatma["yapim"] = {"tur": t, "is": 0.0}
	return ""

static func koc_hazir() -> bool:
	return ilerleme("merdiven") >= 35.0

static func arac_payi() -> float:
	var p := 0.0
	for t in ARACLAR:
		p += arac_sayisi(t) * float(ARACLAR[t][4])
	return p

## Savaş sahnesine giden araçlar; "sur" garnizonun kendi balistalarıdır.
static func sahne_araclari(y: Dictionary) -> Dictionary:
	var d := {"sur": 2 if y["tur"] == "sehir" else 1, "koc": 1 if koc_hazir() or not burada(y) else 0, "hasar": sur_hasar(y)}
	for t in ARACLAR:
		d[t] = arac_sayisi(t) if burada(y) else 0
	return d

## Haritada zaman aktıkça. false: kuşatma bu adımda kalktı.
static func ilerle(dt: float) -> bool:
	var K := Kampanya
	var y := yeri()
	if y.is_empty() or not K.kusatilabilir(y):
		kaldir("%s kuşatması anlamını yitirdi, kampı topladın." % K.kusatma["yer"])
		return false
	if (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) > MESAFE:
		kaldir("%s kuşatmasını kaldırdın." % y["ad"])
		return false
	abluka_tut(y)
	var i: Dictionary = K.kusatma["isler"]
	var ya: Dictionary = K.kusatma["yapim"]
	if not ya.is_empty():  # araç yapımı bitene kadar ustalar başka işe bakmaz
		ya["is"] = float(ya["is"]) + is_hizi() * dt / 24.0
		if ya["is"] >= ARACLAR[ya["tur"]][1]:
			K.kusatma["arac"][ya["tur"]] = arac_sayisi(ya["tur"]) + 1
			K.haber("Gün %d: Kampta %s hazır." % [K.gun(), ARACLAR[ya["tur"]][0].to_lower()])
			K.kusatma["haber"] += ("\n" if K.kusatma["haber"] != "" else "") + "%s hazır." % ARACLAR[ya["tur"]][0]
			K.kusatma["yapim"] = {}
		return true
	var ne: String = K.kusatma["is"]
	if i[ne] >= 100.0:
		for x in ISLER:  # biten işten sonrakine kendiliğinden geç
			if i[x] < 100.0:
				K.kusatma["is"] = x
				break
	i[K.kusatma["is"]] = minf(100.0, float(i[K.kusatma["is"]]) + is_hizi() * dt / 24.0)
	return true

static func _yz_kusatiyor(y: Dictionary) -> bool:
	return Kampanya.ordular.any(func(o): return o["tur"] == "lord" and o.get("durum", "") == "kusat" and o.get("hedef_yer", "") == y["ad"] and (y["konum"] as Vector2).distance_to(o["konum"]) < 6.0)

static func gunluk() -> void:
	var K := Kampanya
	onarim_gunu()
	savunma_denetle()
	for y in K.yerlesimler:
		if y.has("tahliye") and abluka(y).is_empty():
			_halk_don(y)
	# Oyuncu beklerken harita akmaz: yapay zekâ kuşatmaları da gün sayar
	for o in K.ordular:
		if o["tur"] == "lord" and o.get("durum", "") == "kusat":
			var h: Dictionary = K.yerlesim_bul(o.get("hedef_yer", ""))
			if not h.is_empty() and h["tur"] != "koy" and h.has("abluka") and K.savasta(o["krallik"], K.yer_krallik(h)) and (h["konum"] as Vector2).distance_to(o["konum"]) < 6.0:
				abluka_gunu(h, TUKETIM_YZ)
	if not etkin():
		return
	var y := yeri()
	if y.is_empty() or not K.kusatilabilir(y) or (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) > MESAFE:
		return  # ilerle() kaldırır
	var o: Dictionary = K.oyuncu()
	var notlar: Array[String] = []
	var olen := abluka_gunu(y, tuketim())
	if olen > 0:
		notlar.append("%s içinde açlık var, garnizon %d kişi eksildi." % [y["ad"], olen])
	K.yetenek_kazan("kusatma", 4.0)
	var gunu := int(gecen_saat() / 24.0)
	var g: Dictionary = K.garnizon_ordusu(y)
	if K.gun() - int(K.kusatma["huruc"]) >= 3 and K.guc(g) > K.guc(o) * 0.25 and randf() < 0.22:
		notlar.append(huruc(y))
	elif gunu >= 8 and K.toplam(o["birlik"]) > 10 and randf() < (0.12 if K.Sifa.hekim_var() else 0.25):
		var n := ceili(K.toplam(o["birlik"]) * randf_range(0.01, 0.03))
		_kaybet(o, n)
		notlar.append("Kampta humma yayıldı, %d asker yatağa düştü ya da öldü." % n)
	elif not K.kusatma["bilgi"] and irade(y) < 35.0 and randf() < 0.3:
		K.kusatma["bilgi"] = true
		K._kayip(g, 1)
		notlar.append("Surdan iple inen bir kaçak ambarın halini anlattı: %s." % erzak_metni(y))
	_yardim_gunu(y, gunu, notlar)
	for n in notlar:
		K.haber("Gün %d: %s" % [K.gun(), n])
	K.kusatma["haber"] = "\n".join(notlar)

static func _kaybet(o: Dictionary, n: int) -> void:
	var K := Kampanya
	var once: Dictionary = K.Sifa.cek(o)
	K._kayip(o, n)
	K.kademe_esitle(o)
	K.Sifa.yarali_ayir(o, once, true)

## Garnizon gece kampa saldırır: siper kaybı azaltır, yoksa merdivenler de yanar.
static func huruc(y: Dictionary) -> String:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var g: Dictionary = K.garnizon_ordusu(y)
	var s := ilerleme("siper") / 100.0
	var biz := mini(K.toplam(o["birlik"]) - 1, ceili(K.toplam(g["birlik"]) * lerpf(0.28, 0.08, s)))
	var onlar := ceili(K.toplam(g["birlik"]) * lerpf(0.06, 0.16, s))
	_kaybet(o, maxi(0, biz))
	K._kayip(g, onlar)
	K.kusatma["huruc"] = K.gun()
	var i: Dictionary = K.kusatma["isler"]
	i["merdiven"] = maxf(0.0, float(i["merdiven"]) - 40.0 * (1.0 - s))
	var yanan := ""
	if s < 1.0 and randf() < 0.35:
		for t in ["agir", "kule", "mancinik", "balista"]:
			if arac_sayisi(t) > 0:
				K.kusatma["arac"][t] -= 1
				yanan = " Bir %s kül oldu." % ARACLAR[t][0].to_lower()
				break
	return "Garnizon gece kampa saldırdı. %d askerin vuruldu, onlardan %d kişi düştü.%s%s" % [biz, onlar, "" if s >= 1.0 else " Merdivenlerin bir kısmı yandı.", yanan]

# ---------------------------------------------------------------- hücum ve savaş etkisi

static func hucum_engeli(y: Dictionary) -> String:
	if not gecerli(y):
		return "Önce kuşatma kampı kur."
	var kalan := HAZIRLIK_SAAT - gecen_saat()
	return "" if kalan <= 0.0 else "Merdivenler %d saat sonra hazır." % ceili(kalan)

## Surların payı: hazırlık ve açlık düşürür.
## Sahnede araçlar kendileri savaşır (aracli = false).
static func hucum_carpani(y: Dictionary, aracli := true) -> float:
	if y.is_empty() or not burada(y):
		return 1.0
	return (0.85 if dost_halk(y) > 0 else 1.0) * lerpf(1.15, 0.85, ilerleme("merdiven") / 100.0) * aclik_carpani(y) * (1.0 - (arac_payi() if aracli else 0.0))

## Karşıdaki ordunun payı: siperden savaşırız; surları kuşatan düşman iki ateş arasında kalır.
static func savas_carpani(d: Dictionary) -> float:
	var K := Kampanya
	if etkin() and ilerleme("siper") >= 100.0:
		return 0.85
	if d.get("durum", "") == "kusat":
		var y: Dictionary = K.yerlesim_bul(d.get("hedef_yer", ""))
		if not y.is_empty() and not abluka(y).is_empty() and not K.kusatilabilir(y) and (y["konum"] as Vector2).distance_to(d["konum"]) < 9.0:
			return 0.85
	return 1.0

static func savas_notu(d: Dictionary) -> String:
	var yr: Dictionary = Kampanya.kusatma.get("yardim", {})
	if not yr.is_empty() and int(yr["lider"]) == int(d["id"]) and ilerleme("siper") < 100.0:
		return "\n\nSiperin yok: savaş başlayınca garnizonun dörtte biri de surlardan çıkıp onlara katılacak."
	if savas_carpani(d) >= 1.0:
		return ""
	return "\n\nSiperlerinin arkasından savaşıyorsun." if etkin() else "\n\n%s garnizonu da surlardan çıkıp düşmanın arkasına vuruyor." % d.get("hedef_yer", "")

# ---------------------------------------------------------------- teslim

static func erzak_metni(y: Dictionary) -> String:
	var a := abluka(y)
	var e := float(a.get("erzak", ambar_azami(y)))
	if e <= 0.0:
		return "ambar boş"
	e /= tuketim()
	if Kampanya.kusatma.get("bilgi", false) or Kampanya.Casusluk.plan_carpani(y) < 1.0:
		return "%d günlük erzak" % ceili(e)
	return "tahminen %d–%d günlük erzak" % [maxi(1, int(e * 0.75)), ceili(e * 1.3)]

## Garnizonun direnme iradesi: düşükse kapıyı açar.
static func irade(y: Dictionary) -> float:
	var K := Kampanya
	var a := abluka(y)
	var r: float = K.guc(K.oyuncu()) / maxf(1.0, K.guc(K.garnizon_ordusu(y)) * K.sur_carpani(y))
	var i := 62.0 - clampf((r - 0.6) * 22.0, -15.0, 52.0)
	if burada(y):  # ilk günlerde surlara güvenirler
		i += maxf(0.0, 12.0 - gecen_saat() / 12.0)
	var ac := int(a.get("ac", 0))
	i -= minf(45.0, ac * 9.0) if ac > 0 else (8.0 if float(a.get("erzak", 99.0)) < 4.0 else 0.0)
	if burada(y):
		i += 14.0 if not K.kusatma["yardim"].is_empty() else 0.0
		i -= minf(36.0, 18.0 * int(K.kusatma["kirilan"]))
	var x: Dictionary = K.Hafiza.bak(y["sahip"])
	i -= 14.0 if dost_halk(y) > 0 else 0.0
	return i - float(x["korku"]) * 0.15 - float(x["saygi"]) * 0.08

static func irade_metni(y: Dictionary) -> String:
	var i := irade(y)
	if i > 50.0: return "Kararlı görünüyorlar"
	if i > 32.0: return "Aralarında tartışıyorlar"
	if i > 16.0: return "Umutları azalıyor"
	return "Kapıyı açmaya hazırlar"

static func cagri_engeli() -> String:
	if not gecerli(yeri()):
		return "Önce kuşatma kampı kur."
	if gecen_saat() < HAZIRLIK_SAAT:
		return "Kampın kurulmadan kimse seni dinlemez."
	var k := CAGRI_ARA - (Kampanya.gun() - int(Kampanya.kusatma["cagri"]))
	return "" if k <= 0 else "Elçin %d gün sonra yeniden gidebilir." % k

## [kabul mü, metin]
static func teslim_iste(y: Dictionary, kosul: String) -> Array:
	var K := Kampanya
	if not gecerli(y) or not KOSULLAR.has(kosul):
		return [false, "Önce kuşatma kampı kur."]
	var e := cagri_engeli()
	if e != "":
		return [false, e]
	K.kusatma["cagri"] = K.gun()
	if irade(y) + KOSULLAR[kosul][2] + randf_range(-5.0, 5.0) > TESLIM_ESIK:
		return [false, "Teslim olmayı konuşuyorlar ama bu koşulu kabul etmediler. Daha hafif bir koşul öner." if irade(y) <= 16.0 and kosul != "serbest" else "Elçin eli boş döndü. Kapı kapalı kalıyor."]
	var sahip: String = y["sahip"]
	var k: int = K.yer_krallik(y)
	var g: Dictionary = K.garnizon(y).duplicate()
	var r0: float = K.refah(y)
	var metin: String = K.kusatma_kazanildi(y, true)
	y["refah"] = r0  # yağma olmadı
	match kosul:
		"serbest":
			K.Hafiza._etki(sahip, 6.0, 0.0, 5.0)
			var l := _en_yakin_lord(k, y["konum"])
			if not l.is_empty():
				for t in g:
					l["birlik"][t] = int(l["birlik"].get(t, 0)) + int(g[t]) / 2
				metin += "\nGarnizon sancağıyla çıktı, %s ordusuna katılmaya gidiyor." % l["ad"]
		"can":
			metin += "\nGarnizon silahlarını kapıya yığıp dağıldı."
		"kayitsiz":
			K.Hafiza._etki(sahip, -4.0, 6.0, 0.0)
			metin += K.Sifa.saha(k, g)
	return [true, metin]

static func _en_yakin_lord(k: int, p: Vector2) -> Dictionary:
	var en := {}
	for o in Kampanya.ordular:
		if _uygun_lord(o, k) and (en.is_empty() or p.distance_squared_to(o["konum"]) < p.distance_squared_to(en["konum"])):
			en = o
	return en

static func _uygun_lord(o: Dictionary, k: int) -> bool:
	return o["tur"] == "lord" and int(o.get("krallik", -1)) == k and o.get("durum", "") != "yenik" and not o.get("esir", false) and not o.get("taht", false)

# ---------------------------------------------------------------- azık toplama

static func azik_koyleri() -> Array:
	var K := Kampanya
	var p: Vector2 = K.oyuncu()["konum"]
	var menzil := 145.0 if K.olcek > 1.0 else 35.0
	var mesafeler := {}
	var l := []
	for y in K.yerlesimler:
		if y.tur != "koy" or p.distance_to(y.konum) >= menzil or not K.oyuncuya_dusman(K.yer_krallik(y)) or K.gun() - int(y.get("azik_gun", -99)) < KOY_ARA:
			continue
		var m := K.sefer.mesafe(p, y.konum)
		if m < menzil:
			l.append(y)
			mesafeler[y.ad] = m
	l.sort_custom(func(a, b): return mesafeler[a.ad] < mesafeler[b.ad])
	return l

static func azik_alindi() -> bool:
	return Kampanya.yerlesimler.any(func(y): return int(y.get("azik_gun", -99)) == Kampanya.gun())

static func azik_topla() -> String:
	var K := Kampanya
	if not gecerli(yeri()):
		return "Önce kuşatma kampı kur."
	if azik_alindi():
		return "Azıkçılar bugün yola çıktı bile."
	var l := azik_koyleri()
	if l.is_empty():
		return "Yakında azık alınacak köy kalmadı."
	var y: Dictionary = l[0]
	var n := int(K.refah(y) * 0.15)
	K.yiyecek += n
	y["refah"] = K.refah(y) * 0.93
	K.KoyYasami.guven_ekle(y, -8.0)
	y["azik_gun"] = K.gun()  # köyde durur: kampı kaldırıp kurmak süreyi sıfırlamaz
	return "%s ambarından %d azık alındı. Köylüler bunu unutmaz." % [y["ad"], n]

# ---------------------------------------------------------------- yardım ordusu

## Kuşatma bitince toplanan askerler evlerine döner (kayıplar paylaşılır).
static func _yardim_dagit() -> void:
	var yr: Dictionary = Kampanya.kusatma.get("yardim", {})
	var l: Dictionary = Kampanya.ordu_bul(int(yr["lider"])) if not yr.is_empty() else {}
	if not l.is_empty() and l.get("durum", "") != "yenik":
		var alinan: int = 0
		for id in yr["verilen"]:
			alinan += Kampanya.toplam(yr["verilen"][id])
		var oran := minf(1.0, float(Kampanya.toplam(l["birlik"])) / maxf(1.0, float(yr["oz"]) + alinan))
		for id in yr["verilen"]:
			var alan: Dictionary = Kampanya.garnizon(yeri()) if int(id) < 0 and not yeri().is_empty() else Kampanya.ordu_bul(int(id)).get("birlik", {})
			for t in yr["verilen"][id]:
				var n := mini(int(int(yr["verilen"][id][t]) * oran), int(l["birlik"].get(t, 0)))
				l["birlik"][t] = int(l["birlik"].get(t, 0)) - n
				if alan.has(t):
					alan[t] = int(alan[t]) + n
	for o in Kampanya.ordular:
		if o.get("durum", "") == "yardim":
			o["durum"] = "bekle"
			o["yol"] = PackedVector2Array()
			o["bekle"] = 1.0
	if etkin():
		Kampanya.kusatma["yardim"] = {}

static func _yardim_gunu(y: Dictionary, gunu: int, notlar: Array[String]) -> void:
	var K := Kampanya
	var yr: Dictionary = K.kusatma["yardim"]
	if not yr.is_empty():
		var l: Dictionary = K.ordu_bul(int(yr["lider"]))
		if l.is_empty() or l.get("durum", "") != "yardim":
			if not l.is_empty() and l.get("durum", "") == "yenik":
				K.kusatma["kirilan"] = int(K.kusatma["kirilan"]) + 1
				notlar.append("Yardım ordusu dağıldı. Surlardakiler bunu gördü.")
			_yardim_dagit()
		elif not yr["yola"] and (yr["destek"].is_empty() or K.gun() - int(yr["gun"]) >= 2):
			if K.guc(l) < K.guc(K.oyuncu()) * 0.6:
				notlar.append("%s yeterli asker toplayamadı, yardımdan vazgeçti." % l["ad"])
				_yardim_dagit()
			else:
				yr["yola"] = true
				notlar.append("%s, %d askerle %s yardımına yürüyor." % [l["ad"], K.toplam(l["birlik"]), y["ad"]])
		return
	var cember := ilerleme("cember") >= 100.0
	if gunu < (6 if cember else 4) or randf() > (0.1 if cember else 0.22) / (1.0 + int(K.kusatma["kirilan"])):
		return
	var k: int = K.yer_krallik(y)
	var adaylar: Array = K.ordular.filter(func(o): return _uygun_lord(o, k) and o.get("durum", "") != "kusat" and K.toplam(o["birlik"]) >= 8 and _yardim_menzilinde(o, y, 100.0))
	adaylar.sort_custom(func(a, b): return K.toplam(a["birlik"]) > K.toplam(b["birlik"]))
	# Kuşatanla boy ölçüşecek kadar lord toplanır, bütün krallık değil
	var bizim: float = K.guc(K.oyuncu())
	var secilen: Array = []
	var guc := 0.0
	for o in adaylar:
		var go: float = K.guc(o)
		if secilen.size() < 4 and guc + go <= bizim * 1.2:
			secilen.append(o)
			guc += go
	if secilen.is_empty() and not adaylar.is_empty():
		secilen = [adaylar.back()]
		guc = K.guc(adaylar.back())
	if guc < bizim * 0.65:
		return
	adaylar = secilen
	for o in adaylar:
		o["durum"] = "yardim"
		o["yol"] = PackedVector2Array()
	K.kusatma["yardim"] = {"lider": adaylar[0]["id"], "destek": adaylar.slice(1).map(func(o): return o["id"]), "gun": K.gun(), "yola": false, "surdan": false, "oz": K.toplam(adaylar[0]["birlik"]), "verilen": {}}
	notlar.append("%s, %s için yardım ordusu topluyor." % [adaylar[0]["ad"], y["ad"]])

## Yardıma giden lordun yürüyeceği yer; Vector2.INF: işi bitti.
static func yardim_hedefi(d: Dictionary) -> Vector2:
	var yr: Dictionary = Kampanya.kusatma.get("yardim", {})
	if yr.is_empty():
		return Vector2.INF
	if int(yr["lider"]) == int(d["id"]):
		return Kampanya.oyuncu()["konum"] if yr["yola"] else d["konum"]
	var l: Dictionary = Kampanya.ordu_bul(int(yr["lider"]))
	if yr["yola"] or not yr["destek"].has(d["id"]) or l.is_empty() or l.get("durum", "") != "yardim":
		return Vector2.INF
	if (l["konum"] as Vector2).distance_to(d["konum"]) > 5.0:
		return l["konum"]
	# Askerlerini öndere verir, küçük bir maiyetle evine döner
	var ver: int = Kampanya.toplam(d["birlik"]) - 5
	yr["verilen"][d["id"]] = {}
	for t in d["birlik"]:
		var n := clampi(int(d["birlik"][t]), 0, maxi(0, ver))
		d["birlik"][t] = int(d["birlik"][t]) - n
		l["birlik"][t] = int(l["birlik"].get(t, 0)) + n
		yr["verilen"][d["id"]][t] = n
		ver -= n
	yr["destek"].erase(d["id"])
	return Vector2.INF

## Yardım ordusuyla savaş başlıyor: siper bitmediyse garnizonun dörtte biri de dışarı çıkar.
static func yardim_vardi(d: Dictionary) -> void:
	var yr: Dictionary = Kampanya.kusatma.get("yardim", {})
	if yr.is_empty() or int(yr["lider"]) != int(d["id"]) or yr["surdan"] or ilerleme("siper") >= 100.0:
		return
	yr["surdan"] = true
	yr["verilen"][-2] = {}
	var g: Dictionary = Kampanya.garnizon(yeri())
	for t in g:
		var n := int(g[t]) / 4
		g[t] = int(g[t]) - n
		d["birlik"][t] = int(d["birlik"].get(t, 0)) + n
		yr["verilen"][-2][t] = n

# ---------------------------------------------------------------- yapay zekâ kuşatması

## Surları hemen alamayacak ama garnizondan güçlü lordun aç bırakacağı yer.
static func _yardim_menzilinde(o: Dictionary, y: Dictionary, eski: float) -> bool:
	var a: Vector2 = o.konum
	var b: Vector2 = y.konum
	var sinir := eski * (2.0 if Kampanya.olcek > 1.0 else 1.0)
	return a.distance_to(b) < sinir and Kampanya.sefer.mesafe(a, b, false) < sinir

static func abluka_hedefi(d: Dictionary) -> Dictionary:
	var K := Kampanya
	if d["tur"] != "lord" or d.get("emir", "serbest") != "serbest" or K.toplam(d["birlik"]) < 30:
		return {}
	var g: float = K.guc(d)
	var en := {}
	var en_p := 0.0
	for y in K.yerlesimler:
		if y["tur"] == "koy" or not K.savasta(d["krallik"], K.yer_krallik(y)) or not abluka(y).is_empty():
			continue
		var m: float = (y["konum"] as Vector2).distance_to(d["konum"])
		var menzil := 245.0 if K.olcek > 1.0 else 45.0
		if m > menzil or K.guc(K.garnizon_ordusu(y)) * 1.25 > g:
			continue
		if K.olcek > 1.0:
			m = K.sefer.mesafe(d.konum, y.konum, false)
			if m > menzil:
				continue
			m *= 45.0 / menzil
		var p: float = (2.0 if y["tur"] == "sehir" else 1.0) / (1.0 + m / 20.0)
		if p > en_p:
			en_p = p
			en = y
	return en

## Kuşatan lordun günlük kararı: saldir | teslim | kalk | bekle
static func yz_gunu(d: Dictionary, y: Dictionary) -> String:
	var K := Kampanya
	abluka_gunu(y, TUKETIM_YZ)
	var a := abluka(y)
	var g: float = K.guc(d)
	var s: float = K.guc(K.garnizon_ordusu(y))
	var icerde := savunmada(y)
	if icerde:
		s += K.guc(K.oyuncu())
	if y["sahip"] == "Sen" and K.saat - float(a["basla"]) < 47.0:
		return "bekle"  # oyuncuya yetişecek zaman: merdivenler iki günde hazır olur
	if g >= s * K.Yapi.sur_carpani(y) * aclik_carpani(y) * 1.1:
		return "saldir"
	if int(a["ac"]) >= 3 and randf() < 0.35:
		return "teslim" if not icerde else "saldir"  # sen içerideyken kapı açılmaz, düşman zayıflığı koklar
	if icerde and g > s * 0.8 and K.saat - float(a["basla"]) > 5.0 * 24.0 and randf() < 0.4:
		return "saldir"
	if g < s * 0.9 or (int(a["ac"]) == 0 and K.saat - float(a["basla"]) > YZ_AZAMI_GUN * 24.0):
		return "kalk"
	return "bekle"

# ---------------------------------------------------------------- savunma (0.78)

const SEKTORLER := {"sol": "Sol sur", "sag": "Sağ sur", "kapi": "Kapı", "yedek": "Yedek"}
const SEKTOR_ILK := {"sol": 0.2, "sag": 0.2, "kapi": 0.3, "yedek": 0.3}
const DOST_HALK_GUN := 20
const CAGRI_YARDIM_ARA := 4

## Yeri kuşatan lord; yoksa {}.
static func kusatan(y: Dictionary) -> Dictionary:
	if y.is_empty():
		return {}  # hedefi olmayan orduyla karşılaşma
	for o in Kampanya.ordular:
		if o["tur"] == "lord" and o.get("durum", "") == "kusat" and o.get("hedef_yer", "") == y["ad"] and (y["konum"] as Vector2).distance_to(o["konum"]) < 6.0:
			return o
	return {}

static func savunulabilir(y: Dictionary) -> bool:
	var K := Kampanya
	return y["tur"] != "koy" and not abluka(y).is_empty() and not K.kusatilabilir(y) and (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) < 4.5 and not kusatan(y).is_empty() and K.dusman_mi(K.oyuncu(), kusatan(y))

static func savunmada(y: Dictionary) -> bool:
	return Kampanya.savunma.get("yer", "") == y["ad"] and savunulabilir(y)

static func savunmaya_katil(y: Dictionary) -> String:
	if not savunulabilir(y):
		return "Burası kuşatma altında değil."
	if savunmada(y):
		return ""
	Kampanya.savunma = {"yer": y["ad"], "sektor": SEKTOR_ILK.duplicate(), "cagri": -99, "hucum": false}
	Kampanya.haber("Gün %d: %s surlarının içindesin, savunmayı sen yönetiyorsun." % [Kampanya.gun(), y["ad"]])
	return ""

## Bir sektöre yüzde on ekler (yedekten) ya da oradan yedeğe alır.
static func sektor_kaydir(ne: String, artir: bool) -> bool:
	var s: Dictionary = Kampanya.savunma.get("sektor", {})
	if not s.has(ne) or ne == "yedek":
		return false
	var veren := "yedek" if artir else ne
	var alan := ne if artir else "yedek"
	if float(s[veren]) < 0.09:
		return false
	s[veren] = snappedf(float(s[veren]) - 0.1, 0.01)
	s[alan] = snappedf(float(s[alan]) + 0.1, 0.01)
	return true

static func tahliye_bedeli(y: Dictionary) -> int:
	return 120 if y["tur"] == "sehir" else 60

## Halk gizli geçitten çıkar: ambar yavaş boşalır, kent düşerse yağma halka dokunmaz.
static func tahliye(y: Dictionary) -> String:
	var K := Kampanya
	if y.has("tahliye"):
		return "Halk zaten güvende."
	if K.altin < tahliye_bedeli(y):
		return "Yeterli altının yok."
	K.Maliye.kalem = "savas"
	K.altin -= tahliye_bedeli(y)
	y["tahliye"] = K.refah(y) * 0.2
	y["refah"] = K.refah(y) * 0.8
	K.Hafiza._etki(y["sahip"], 4.0, 0.0, 6.0)
	K.haber("Gün %d: %s halkı gece gizli geçitten çıkarıldı." % [K.gun(), y["ad"]])
	return ""

## Kuşatma bitince tahliye edilen halk evine döner.
static func _halk_don(y: Dictionary) -> void:
	if y.has("tahliye"):
		y["refah"] = Kampanya.refah(y) + float(y["tahliye"])
		y.erase("tahliye")

static func cagri_engeli_dost(y: Dictionary) -> String:
	if not savunmada(y):
		return "Önce savunmaya katıl."
	var k := CAGRI_YARDIM_ARA - (Kampanya.gun() - int(Kampanya.savunma["cagri"]))
	return "" if k <= 0 else "Yeni ulak %d gün sonra çıkabilir." % k

## Yakındaki dost lordlara ulak: gelenler kampın uzağında toplanır, birlikte vurur.
static func yardim_cagir(y: Dictionary) -> String:
	var K := Kampanya
	var e := cagri_engeli_dost(y)
	if e != "":
		return e
	K.savunma["cagri"] = K.gun()
	var d := kusatan(y)
	var k: int = K.yer_krallik(y)
	var gelen: Array = K.ordular.filter(func(o): return _uygun_lord(o, k) and o.get("durum", "") != "kusat" and K.toplam(o["birlik"]) >= 10 and _yardim_menzilinde(o, y, 80.0) and randf() < (0.9 if k == K.OYUNCU_K else 0.65))
	gelen.sort_custom(func(a, b): return (a["konum"] as Vector2).distance_squared_to(y["konum"]) < (b["konum"] as Vector2).distance_squared_to(y["konum"]))
	gelen = gelen.slice(0, 4)
	if not gelen.is_empty() and gelen.reduce(func(t, o): return t + K.guc(o), 0.0) < K.guc(d) * 0.85:
		return "Ulak döndü: %s gelmek istiyor ama güçleri yetmiyor. Biraz daha dayan." % gelen[0]["ad"]
	for o in gelen:
		o["durum"] = "kurtar"
		o["hedef_yer"] = y["ad"]
		o["yol"] = PackedVector2Array()
	if gelen.is_empty():
		return "Ulak döndü: yakında yardıma gelebilecek lord yok."
	return "%s yardıma geliyor." % ", ".join(gelen.map(func(o): return o["ad"]))

## Kurtarmaya giden lordun hedefi; Vector2.INF: kuşatma bitti.
static func kurtar_hedefi(d: Dictionary) -> Vector2:
	var y: Dictionary = Kampanya.yerlesim_bul(d.get("hedef_yer", ""))
	var k := kusatan(y) if not y.is_empty() else {}
	return toplanma_yeri(y) if not k.is_empty() and Kampanya.dusman_mi(d, k) else Vector2.INF

static func toplanma_yeri(y: Dictionary) -> Vector2:
	var p: Vector2 = y["konum"]
	for i in 8:
		var q := p + Vector2(0, -13).rotated(i * TAU / 8.0)
		if Kampanya.gecilir_mi(q) and not Kampanya.yol_bul(p, q).is_empty():
			return q
	return p + Vector2(0, -13)

## Kurtarma ordusu toplandıysa kuşatana tek ordu olarak vurur. Dönen metin boşsa savaş olmadı.
static func kurtarma(y: Dictionary) -> String:
	var K := Kampanya
	var gelen: Array = K.ordular.filter(func(o): return o.get("durum", "") == "kurtar" and o.get("hedef_yer", "") == y["ad"])
	if gelen.is_empty():
		return ""
	var yer := toplanma_yeri(y)
	var hazir := gelen.filter(func(o): return (o["konum"] as Vector2).distance_to(yer) < 4.0)
	var d := kusatan(y)
	if d.is_empty() or hazir.size() < gelen.size():
		return ""
	var tek := {"tur": "lord", "ad": hazir[0]["ad"], "krallik": hazir[0]["krallik"], "konum": yer, "birlik": {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}}
	for o in hazir:
		for t in tek["birlik"]:
			tek["birlik"][t] += int(o["birlik"].get(t, 0))
	var once: int = K.toplam(tek["birlik"])
	var kazandi: bool = K.otomatik_coz(tek, d, 0.85)  # garnizon arkadan vurur
	var oran := 1.0 - float(K.toplam(tek["birlik"])) / maxf(1.0, once)
	for o in hazir:
		K.oranla_kayip(o, oran)
		o["durum"] = "bekle"
		o["yol"] = PackedVector2Array()
		o["bekle"] = 2.0
		o["kacis"] = K.saat + 6.0
	var m := "%s önderliğindeki yardım ordusu %s kuşatmasını kırdı!" if kazandi else "%s önderliğindeki yardım ordusu %s önünde geri püskürtüldü."
	m = m % [hazir[0]["ad"], y["ad"]]
	K.haber("Gün %d: %s" % [K.gun(), m])
	if kazandi:
		K.yenildi(d)
		if kusatan(y).is_empty():
			y.erase("abluka")
			_halk_don(y)
	return m

static func _yaya(b: Dictionary) -> Dictionary:
	return {"piyade": int(b["piyade"]) + int(b["suvari"]), "okcu": int(b["okcu"]) + int(b["atli_okcu"]), "suvari": 0, "atli_okcu": 0}

static func savunma_kurulumu(d: Dictionary, y: Dictionary) -> Dictionary:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var g := _yaya(K.garnizon(y))
	var m := _yaya(o["birlik"])
	var kadro: Dictionary = K.Birlikler.savas_sirasi(o)
	for cift in [["piyade", "suvari"], ["okcu", "atli_okcu"]]:
		kadro[cift[0]] += kadro[cift[1]]
		kadro[cift[1]] = []
		for i in int(g[cift[0]]):
			kadro[cift[0]].append(["", false])
		kadro[cift[0]].shuffle()
	for t in m:
		m[t] += int(g[t])
	var gunu := (K.saat - float(abluka(y).get("basla", K.saat))) / 24.0
	return {"savunma": true, "kusatma": true, "sur_turu": y["tur"], "muttefik": m, "dusman": _yaya(d["birlik"]), "sektor": (K.savunma.get("sektor", SEKTOR_ILK) as Dictionary).duplicate(),
		"araclar": {"koc": 1, "sur": 2 if y["tur"] == "sehir" else 1, "hasar": sur_hasar(y), "mancinik": 1 if gunu >= 3.0 else 0, "kule": 1 if gunu >= 4.0 else 0, "agir": 1 if gunu >= 6.0 else 0},
		"m_ok": maxf(0.6, K.Ikmal.ok_orani(o)), "m_yorgun": K.Ikmal.yorgunluk_etkisi(), "m_dal": K.Yoldas.savas_dallari(), "m_kadro": kadro, "m_komutan": K.Birlikler.etkin_komutan(o),
		"m_renk": K.renk(o), "d_renk": K.renk(d), "m_renk2": K.renk2(o), "d_renk2": K.renk2(d), "m_model": K.model(o), "d_model": K.model(d), "m_boluk": K._boluk(o), "d_boluk": K._boluk(d),
		"m_kultur": K.kultur(o), "d_kultur": K.kultur(d), "m_kademe": K.ortalama_kademe(o), "d_kademe": K.ortalama_kademe(d),
		"m_beceri": 0.36 + K.ortalama_kademe(o) * 0.17, "d_beceri": float(K.kr(d["krallik"])["beceri"]) if d["krallik"] >= 0 else 0.5,
		"m_moral": K.Kamp.savas_morali() - minf(20.0, 4.0 * int(abluka(y).get("ac", 0))), "m_can": K.can_yuzde, "biyom": K.biyom(y["konum"].x, y["konum"].y), "dusman_adi": d["ad"], "oyuncu": K.oyuncu_gelisimi()}

## Savunma savaşı bitti: kayıplar oyuncu ile garnizon arasında oranla paylaşılır.
static func savunma_sonucu(d: Dictionary, y: Dictionary, kazandi: bool, m_oran: float, d_oran: float) -> String:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var once_s: Dictionary = K.Sifa.cek(o)
	var once: int = K.toplam(o["birlik"])
	K.oranla_kayip(o, m_oran * K.hekim_carpani())
	var g: Dictionary = K.garnizon_ordusu(y)
	K.oranla_kayip(g, m_oran)
	K.savunma = {}
	K._savas_once = {} if kazandi else once_s
	if kazandi:
		var kayip: int = once - K.toplam(o["birlik"])
		var yarali: int = K.Sifa.yarali_ayir(o, once_s, true)
		var dusen: Dictionary = d["birlik"].duplicate()
		K.tecrube_ver(o, K.guc(d))
		K.yetenek_kazan("liderlik", K.toplam(d["birlik"]) * 0.8)
		var pay: int = K.Sifa.paylas(int((60 + K.toplam(d["birlik"]) * 5) * K.ganimet_carpani()))
		K.Maliye.kalem = "savas"
		K.altin += pay
		K.un += 10
		K.moral = minf(100.0, K.moral + 10.0)
		var sahip: String = y["sahip"]
		if sahip != "Sen":
			K.Hafiza._etki(sahip, 10.0, 0.0, 12.0)
		K.oyuncu_yendi(d)
		K.yenildi(d)
		K.esir_al(d)
		if kusatan(y).is_empty():
			y.erase("abluka")
			_halk_don(y)
		K.haber("Gün %d: %s surlarında %s ordusunu püskürttün!" % [K.gun(), y["ad"], d["ad"]])
		return "ZAFER! %s düşmedi.\nKaybın: %d ölü, %d yaralı · Garnizonda %d asker kaldı.\nGanimet: %d altın · +10 ün%s" % [y["ad"], kayip - yarali, yarali, K.toplam(K.garnizon(y)), pay, K.Sifa.saha(d["krallik"], dusen)]
	K.oranla_kayip(d, d_oran)
	K.yz_ele_gecir(d, y)
	return "%s düştü.\n%s" % [y["ad"], K.yenilgi_uygula(d)]

## Otomatik savunma: oyuncu ile garnizon tek ordu sayılır.
static func savunma_otomatik(d: Dictionary, y: Dictionary) -> String:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var a: Dictionary = {"tur": "lord", "krallik": d["krallik"], "birlik": d["birlik"].duplicate()}
	var hepsi := {}
	var gb: Dictionary = K.garnizon(y)
	for t in o["birlik"]:
		hepsi[t] = int(o["birlik"][t]) + int(gb.get(t, 0))
	var b := {"tur": "garnizon", "krallik": y["krallik"], "birlik": hepsi}
	var n_a: int = K.toplam(a["birlik"])
	var n_b: int = K.toplam(hepsi)
	# Rütbe, birlik ve yetenek gücü sayıya indirgenmesin
	var gercek: float = (K.guc(o) + K.guc(K.garnizon_ordusu(y))) / maxf(1.0, K.guc(b))
	var dustu: bool = K.otomatik_coz(a, b, gercek * K.Yapi.sur_carpani(y) * aclik_carpani(y), true)
	hasar_ver(y, 0.15)
	return savunma_sonucu(d, y, not dustu, 1.0 - float(K.toplam(b["birlik"])) / maxf(1.0, n_b), 1.0 - float(K.toplam(a["birlik"])) / maxf(1.0, n_a))

## Oyuncu surlardan ayrıldıysa savunma kaydı kapanır.
static func savunma_denetle() -> void:
	if Kampanya.savunma.is_empty():
		return
	var y: Dictionary = Kampanya.yerlesim_bul(Kampanya.savunma["yer"])
	if y.is_empty() or not savunmada(y):
		Kampanya.savunma = {}

## Yeni kaybedilen yerin halkı bir süre eski sahibini bekler.
static func dost_halk(y: Dictionary) -> int:
	return maxi(0, DOST_HALK_GUN - (Kampanya.gun() - int(y.get("dost_halk", -99))))

static func savunma_dogrula(v) -> Dictionary:
	if not v is Dictionary or not v.get("yer") is String or not v.get("sektor") is Dictionary or Kampanya.yerlesim_bul(v["yer"]).is_empty():
		return {}
	var s := {}
	var t := 0.0
	for a in SEKTORLER:
		s[a] = _f(v["sektor"].get(a), 0.0, 1.0, 0.0)
		t += s[a]
	if absf(t - 1.0) > 0.02:
		s = SEKTOR_ILK.duplicate()
	return {"yer": v["yer"], "sektor": s, "cagri": int(_f(v.get("cagri"), -99, Kampanya.gun(), -99)), "hucum": v.get("hucum") is bool and v["hucum"]}

# ---------------------------------------------------------------- kayıt

static func _f(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func abluka_dogrula(y: Dictionary) -> void:
	if y.has("sur_hasar"):
		y["sur_hasar"] = _f(y["sur_hasar"], 0.0, 0.9, 0.0)
	if y.has("sur_onarim") and not y["sur_onarim"] is bool:
		y.erase("sur_onarim")
	if y.has("tahliye"):
		y["tahliye"] = _f(y["tahliye"], 0.0, 5000.0, 0.0)
	if y.has("dost_halk") and not y["dost_halk"] is int:
		y.erase("dost_halk")
	if y.has("azik_gun") and not y["azik_gun"] is int:
		y.erase("azik_gun")
	if not y.has("abluka"):
		return
	var a = y["abluka"]
	if not a is Dictionary or y["tur"] == "koy":
		y.erase("abluka")
		return
	var s: float = Kampanya.saat
	y["abluka"] = {"basla": _f(a.get("basla"), 0.0, s, s), "son": _f(a.get("son"), 0.0, s, 0.0), "erzak": _f(a.get("erzak"), 0.0, 60.0, 10.0),
		"ac": int(_f(a.get("ac"), 0, 60, 0)), "gun": int(_f(a.get("gun"), 0, Kampanya.gun(), Kampanya.gun()))}

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or not v.get("yer") is String or Kampanya.yerlesim_bul(v["yer"]).is_empty():
		return {}
	var g: int = Kampanya.gun()
	var s: float = Kampanya.saat
	var d := {"yer": v["yer"], "basla": _f(v.get("basla"), 0.0, s, s), "is": v.get("is") if v.get("is") is String and ISLER.has(v.get("is")) else "merdiven",
		"isler": {}, "cagri": int(_f(v.get("cagri"), -99, g, -99)), "huruc": int(_f(v.get("huruc"), -99, g, g)),
		"yardim": {}, "kirilan": int(_f(v.get("kirilan"), 0, 9, 0)), "bilgi": v.get("bilgi") is bool and v["bilgi"],
		"haber": v.get("haber") if v.get("haber") is String else "", "arac": {}, "yapim": {}}
	for t in ARACLAR:
		if v.get("arac") is Dictionary and v["arac"].has(t):
			d["arac"][t] = int(_f(v["arac"][t], 0, ARACLAR[t][3], 0))
	var ya = v.get("yapim")
	if ya is Dictionary and ya.get("tur") is String and ARACLAR.has(ya["tur"]):
		d["yapim"] = {"tur": ya["tur"], "is": _f(ya.get("is"), 0.0, 200.0, 0.0)}
	for i in ISLER:
		d["isler"][i] = _f(v["isler"].get(i), 0.0, 100.0, 0.0) if v.get("isler") is Dictionary else 0.0
	var yr = v.get("yardim")
	if yr is Dictionary and yr.get("lider") is int and yr.get("destek") is Array:
		d["yardim"] = {"lider": yr["lider"], "destek": yr["destek"].filter(func(x): return x is int), "gun": int(_f(yr.get("gun"), 0, g, g)),
			"yola": yr.get("yola") is bool and yr["yola"], "surdan": yr.get("surdan") is bool and yr["surdan"], "oz": int(_f(yr.get("oz"), 0, 9999, 0)), "verilen": {}}
		if yr.get("verilen") is Dictionary:
			for id in yr["verilen"]:
				if id is int and yr["verilen"][id] is Dictionary:
					d["yardim"]["verilen"][id] = {}
					for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
						if yr["verilen"][id].has(t):
							d["yardim"]["verilen"][id][t] = int(_f(yr["verilen"][id][t], 0, 999, 0))
	return d
