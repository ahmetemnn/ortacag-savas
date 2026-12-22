extends RefCounted
## 0.56 ikmal: sofra çeşidi, bozulma, ok demeti, araba, yedek at, ikmal üssü, yorgunluk ve maaş düzeyi.
## Durum Kampanya.ikmal sözlüğünde durur; eski kayıtta ilk okumada kurulur. Yalnız oyuncu ordusunu etkiler.

## Yenebilen mallar: bir yükün kaç birim yiyecek ettiği ve kaç günde bir yükün bozulduğu (0 = bozulmaz)
const GIDA := {
	"tahil": [5.0, 0], "balik": [4.0, 0], "peynir": [4.0, 14], "bal": [3.0, 0], "uzum": [2.5, 5], "sarap": [2.0, 0], "bira": [2.0, 9],
}
## Kültürün memleket yemeği (Kampanya.KRALLIKLAR sırası)
const MEMLEKET := ["sarap", "bira", "uzum", "peynir", "bal", "balik", "bira", "tahil"]
const CESIT_MORAL := [0.0, 0.0, 1.0, 2.0, 3.0]
const AZIK_TAZE_GUN := 10  # bu kadar günlük azık bozulmadan taşınır
const AZIK_KAYIP := 0.06

const ARABA_FIYATI := 140
const ARABA_YUK := 30
const YEDEK_AT_FIYATI := 75
const DEMET_FIYATI := 6
const DEMET_KERESTE := 6  # bir yük kereste kaç demet ok eder

const YORGUN_YURU := 1.3  # saatte
const YORGUN_ESIK := 50.0
const US_MENZIL := 70.0
const US_PAY := 1.25

const MAAS_AD := ["Yarım", "Tam", "Cömert"]
const MAAS_CARPAN := [0.5, 1.0, 1.3]
const MAAS_MORAL := [-9.0, 0.0, 2.0]

static func durum() -> Dictionary:
	var K := Kampanya
	if K.ikmal.is_empty():
		K.ikmal = {"yorgun": 0.0, "ok": 0, "araba": 0, "yedek_at": 0, "bozulma": false, "us": "", "maas": 1, "sofra": false, "sayac": {}}
		K.ikmal["ok"] = ok_ihtiyaci(K.oyuncu()) * 2  # eski kayıt sadaksız kalmasın
	return K.ikmal

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var sayi := func(a: String, en_az: float, en_cok: float) -> float:
		var x = v.get(a, 0)
		return clampf(float(x), en_az, en_cok) if (x is int or x is float) and is_finite(float(x)) else en_az
	return {"yorgun": sayi.call("yorgun", 0.0, 100.0), "ok": int(sayi.call("ok", 0.0, 9999.0)), "araba": int(sayi.call("araba", 0.0, AZAMI_ARABA)),
		"yedek_at": int(sayi.call("yedek_at", 0.0, 500.0)), "bozulma": (v.get("bozulma") is bool and v["bozulma"]), "sofra": (v.get("sofra") is bool and v["sofra"]), "us": v["us"] if v.get("us") is String else "",
		"maas": int(sayi.call("maas", 0.0, 2.0)) if v.has("maas") else 1, "sayac": v["sayac"] if v.get("sayac") is Dictionary else {}}
const AZAMI_ARABA := 6

# ---------------------------------------------------------------- sofra

## Yükteki yenebilir çeşitler
static func sofra(o: Dictionary) -> Array:
	return GIDA.keys().filter(func(m): return serbest(o, m) > 0)

## Nakliye görevinin emaneti yenmez ve bozulmaz; kalanı serbesttir.
static func serbest(o: Dictionary, m: String) -> int:
	var n := int(Kampanya.yuk(o).get(m, 0))
	var g: Dictionary = Kampanya.gorev("nakliye")
	if not g.is_empty() and g.get("mal", "") == m:
		n -= Kampanya.KoyYasami.NAKLIYE_ADET
	return maxi(0, n)

## Ordudaki en kalabalık kültürün memleket yemeği sofrada mı
static func memleket_yemegi(o: Dictionary) -> String:
	var B := Kampanya.Birlikler
	var say := {}
	for id in B.kadro(o):
		say[B.kultur(id)] = int(say.get(B.kultur(id), 0)) + B.adet(o, id)
	var en := -1
	for k in say:
		if en < 0 or int(say[k]) > int(say[en]):
			en = k
	return MEMLEKET[en] if en >= 0 and int(say[en]) * 3 >= Kampanya.toplam(o["birlik"]) else ""

static func sofra_morali(o: Dictionary) -> float:
	if not durum()["sofra"]:
		return 0.0  # yük mühürlü: mallar satılık
	var s := sofra(o)
	var m: float = CESIT_MORAL[mini(4, s.size())]
	var y := memleket_yemegi(o)
	return m + (1.0 if y != "" and y in s else 0.0)

static func _ye(o: Dictionary, m: String) -> void:
	var yk: Dictionary = Kampanya.yuk(o)
	yk[m] = int(yk[m]) - 1
	if int(yk[m]) <= 0:
		yk.erase(m)

## Günlük öğün. Azık yetmezse yükteki yiyecek açılır. Döner: [doydu mu, moral]
static func ogun(o: Dictionary, yemek: float) -> Array:
	var K := Kampanya
	var d := durum()
	var moral_ := sofra_morali(o)
	# Çeşitli sofra malı yavaşça tüketir: her çeşitten yaklaşık 40 öğünde bir yük
	var sayac: Dictionary = d["sayac"]
	for m in (sofra(o) if d["sofra"] else []):
		sayac[m] = float(sayac.get(m, 0.0)) + yemek * 0.12
		while float(sayac[m]) >= float(GIDA[m][0]) and serbest(o, m) > 0:
			sayac[m] = float(sayac[m]) - float(GIDA[m][0])
			_ye(o, m)
			K.yiyecek += float(GIDA[m][0])  # sofraya çıkan yük azığa sayılır
	while K.yiyecek < yemek:
		var s := sofra(o)
		if s.is_empty():
			break
		s.sort_custom(func(a, b): return K.MALLAR[a][1] / GIDA[a][0] < K.MALLAR[b][1] / GIDA[b][0])
		_ye(o, s[0])
		K.yiyecek += float(GIDA[s[0]][0])
	if K.yiyecek >= yemek:
		K.yiyecek -= yemek
		return [true, 1.0 + moral_]
	K.yiyecek = 0.0
	return [false, -15.0]

## Bozulma: açıksa fazla azık ve taze mallar eksilir; tuz ve üstü örtülü araba yavaşlatır.
static func boz(o: Dictionary) -> String:
	var K := Kampanya
	var d := durum()
	if not d["bozulma"]:
		return ""
	var yk: Dictionary = K.yuk(o)
	var yavas := (0.5 if int(yk.get("tuz", 0)) > 0 else 1.0) * (0.7 if int(d["araba"]) > 0 else 1.0)
	var fazla: float = K.yiyecek - K.gunluk_yemek() * AZIK_TAZE_GUN
	if fazla > 0.0:
		K.yiyecek -= fazla * AZIK_KAYIP * yavas
	var giden: Array[String] = []
	var sayac: Dictionary = d["sayac"]
	for m in GIDA:
		if int(GIDA[m][1]) == 0 or serbest(o, m) <= 0:
			continue
		var a: String = "boz_" + m
		sayac[a] = float(sayac.get(a, 0.0)) + yavas * maxf(1.0, serbest(o, m) / 6.0) / float(GIDA[m][1])
		while float(sayac[a]) >= 1.0 and serbest(o, m) > 0:
			sayac[a] = float(sayac[a]) - 1.0
			_ye(o, m)
			if not K.MALLAR[m][0].to_lower() in giden:
				giden.append(K.MALLAR[m][0].to_lower())
	return "" if giden.is_empty() else "Yükte bozulan oldu: %s." % ", ".join(giden)

# ---------------------------------------------------------------- cephane

## Kötü moral kolay toparlanır, iyi moral zor yükselir: artışlar 60'tan sonra küçülür.
## Böylece çeşitli sofra ve cömert maaş 100'e yapışmış moralde de fark yaratır.
static func moral_payi(artis: float, moral: float) -> float:
	return artis * clampf((100.0 - moral) / 40.0, 0.0, 1.0) if artis > 0.0 else artis

## Savaş penceresindeki uyarı satırı
static func uyari(o: Dictionary, yorgun_da := true) -> String:
	var s := ""
	if ok_orani(o) < 1.0:
		s += "\nOkun az: %d okçuya %d demet. Seyrek atarlar." % [ok_ihtiyaci(o), int(durum()["ok"])]
	if yorgun_da and yorgunluk_etkisi() > 0.0:
		s += "\nOrdun %s: gücü ve morali düşük." % yorgunluk_adi().to_lower()
	return s

## Bir savaşlık ok: her okçuya bir demet
static func ok_ihtiyaci(o: Dictionary) -> int:
	return int(o["birlik"]["okcu"]) + int(o["birlik"]["atli_okcu"])

static func ok_orani(o: Dictionary) -> float:
	var n := ok_ihtiyaci(o)
	return 1.0 if n <= 0 else clampf(float(durum()["ok"]) / n, 0.0, 1.0)

## Okçuların gücü sadağa göre: boş sadakta %55
static func ok_gucu(o: Dictionary) -> float:
	return lerpf(0.55, 1.0, ok_orani(o))

## Savaştan sonra: harcananın üçte biri kazanılan sahadan toplanır.
## Küçük çeteye karşı az ok gider.
static func ok_harca(okcu: int, dusman: int, kazandi: bool) -> void:
	var d := durum()
	var n := mini(int(d["ok"]), mini(okcu, ceili(dusman * 0.75)))
	d["ok"] = int(d["ok"]) - n + (n / 3 if kazandi else 0)

static func ok_al(n: int) -> String:
	var K := Kampanya
	if K.altin < n * DEMET_FIYATI:
		return "%d altın gerekli." % (n * DEMET_FIYATI)
	K.Maliye.kalem = "ordu"
	K.altin -= n * DEMET_FIYATI
	durum()["ok"] = int(durum()["ok"]) + n
	return ""

static func ok_yont() -> String:
	var K := Kampanya
	var yk: Dictionary = K.yuk(K.oyuncu())
	if int(yk.get("kereste", 0)) <= 0:
		return "Yükünde kereste yok."
	_ye(K.oyuncu(), "kereste")
	durum()["ok"] = int(durum()["ok"]) + DEMET_KERESTE
	return ""

# ---------------------------------------------------------------- araba ve binek

static func ek_kapasite() -> int:
	return int(durum()["araba"]) * ARABA_YUK

static func araba_al() -> String:
	var K := Kampanya
	if int(durum()["araba"]) >= AZAMI_ARABA:
		return "En çok %d araban olabilir." % AZAMI_ARABA
	if K.altin < ARABA_FIYATI:
		return "%d altın gerekli." % ARABA_FIYATI
	K.Maliye.kalem = "ordu"
	K.altin -= ARABA_FIYATI
	durum()["araba"] = int(durum()["araba"]) + 1
	return ""

static func at_al() -> String:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	if int(durum()["yedek_at"]) >= int(o["birlik"]["piyade"]) + int(o["birlik"]["okcu"]):
		return "Yayalarının hepsine at var."
	if K.altin < YEDEK_AT_FIYATI:
		return "%d altın gerekli." % YEDEK_AT_FIYATI
	K.Maliye.kalem = "ordu"
	K.altin -= YEDEK_AT_FIYATI
	durum()["yedek_at"] = int(durum()["yedek_at"]) + 1
	return ""

## Yürüyüş hızı çarpanı: yorgunluk, engebede araba. Yedek at atlı oranına sayılır (Kampanya.hiz).
## Büyük zaman atlamalarında (han, bekleme, kuşatma hazırlığı) dinlenme
static func dinlen(saat: float, saatte: float) -> void:
	durum()["yorgun"] = clampf(float(durum()["yorgun"]) - saat * saatte, 0.0, 100.0)

static func hiz_carpani(b: String) -> float:
	var d := durum()
	var c := 1.0 - 0.25 * yorgunluk_etkisi()
	if int(d["araba"]) > 0:
		c *= 0.88 if b in ["orman", "dag", "kar", "volkan"] else 0.97
	return c

static func binekli(o: Dictionary) -> int:
	return mini(int(durum()["yedek_at"]), int(o["birlik"]["piyade"]) + int(o["birlik"]["okcu"]))

# ---------------------------------------------------------------- yorgunluk

## 0 (dinç) .. 1 (bitkin); eşiğin altında etkisi yok
static func yorgunluk_etkisi() -> float:
	return clampf((float(durum()["yorgun"]) - YORGUN_ESIK) / (100.0 - YORGUN_ESIK), 0.0, 1.0)

static func yorgunluk_adi() -> String:
	var y := float(durum()["yorgun"])
	return "Dinç" if y < 25.0 else ("Yürüyüşte" if y < YORGUN_ESIK else ("Yorgun" if y < 75.0 else "Bitkin"))

static var _yol := 0.0

static func yuru(dt: float, yuruyor: bool, b: String, konakta: bool, kampta: bool) -> void:
	var d := durum()
	var y := float(d["yorgun"])
	if yuruyor:
		var s := fmod(Kampanya.saat, 24.0)
		var c := 1.5 if s < 5.0 or s > 21.0 else 1.0
		if b in ["orman", "dag", "kar", "col", "volkan"]:
			c *= 1.2
		_yol += dt
		if _yol >= 1.0:  # her karede değil, oyun saatinde bir
			Kampanya.yetenek_kazan("atletizm", _yol * 0.12)
			Kampanya.yetenek_kazan("izcilik", _yol * 0.06)
			_yol = 0.0
		y += YORGUN_YURU * Kampanya.Kamp.carpan("yorgun") * Kampanya.Beceri.yorgunluk() * c * dt * (1.0 - 0.4 * float(binekli(Kampanya.oyuncu())) / maxf(1.0, Kampanya.toplam(Kampanya.oyuncu()["birlik"])))
	else:
		y -= dt * (8.0 if konakta else (6.0 if kampta else 3.0))
	d["yorgun"] = clampf(y, 0.0, 100.0)

## Savaş gücü çarpanı: bitkin ordu %20 zayıf
static func guc_carpani() -> float:
	return 1.0 - 0.2 * yorgunluk_etkisi()

# ---------------------------------------------------------------- ikmal üssü

static func us_yeri() -> Dictionary:
	var ad: String = durum()["us"]
	return Kampanya.yerlesim_bul(ad) if ad != "" else {}

static func us_engeli(y: Dictionary) -> String:
	var K := Kampanya
	if y.is_empty():
		return "Üssün yok."
	if K.oyuncuya_dusman(K.yer_krallik(y)) and not (K.statu == "haydut" and y["tur"] == "koy"):
		return "%s artık düşman toprağı." % y["ad"]
	if (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) > US_MENZIL:
		return "%s çok uzakta, arabalar yetişemiyor." % y["ad"]
	return ""

## Yolu kesen çete: üs ile ordu arasındaki çizgiye 9 birimden yakın düşman
static func us_yol_kesen(y: Dictionary) -> Dictionary:
	var K := Kampanya
	var a: Vector2 = y["konum"]
	var b: Vector2 = K.oyuncu()["konum"]
	if a.distance_to(b) < 14.0:
		return {}
	for x in K.ordular:
		if x["tur"] == "oyuncu" or x.get("durum", "") == "yenik" or not K.dusman_mi(K.oyuncu(), x):
			continue
		if Geometry2D.get_closest_point_to_segment(x["konum"], a, b).distance_to(x["konum"]) < 9.0:
			return x
	return {}

## Her gün: azık 4 günün altına inince üsten bir araba yola çıkar.
static func us_gunu() -> String:
	var K := Kampanya
	var y := us_yeri()
	if y.is_empty() or K.yiyecek_gunu() >= 4:
		return ""
	var h := us_engeli(y)
	if h != "":
		return "İkmal gelmedi: " + h
	var f := ceili(K.yiyecek_fiyati(y, 3) * US_PAY)
	if K.altin < f:
		return "İkmal gelmedi: %d altın gerekiyordu." % f
	K.Maliye.kalem = "ordu"
	K.altin -= f
	var k := us_yol_kesen(y)
	if not k.is_empty():
		return "%s ile aranda ikmal arabanı %s yağmaladı (%d altın)." % [y["ad"], k["ad"], f]
	K.yiyecek += K.gunluk_yemek() * 3
	return "%s üssünden üç günlük azık geldi (%d altın)." % [y["ad"], f]

# ---------------------------------------------------------------- maaş

static func maas_carpani() -> float:
	return MAAS_CARPAN[int(durum()["maas"])]

static func maas_morali() -> float:
	return MAAS_MORAL[int(durum()["maas"])]

## Yenilgide ağırlıkların bir kısmı kalır
static func bozgun() -> void:
	var d := durum()
	d["araba"] = int(d["araba"]) / 2
	d["yedek_at"] = int(int(d["yedek_at"]) * 0.6)
	d["ok"] = int(d["ok"]) / 2

## Savaş bitince, kayıplar düşülmeden çağrılır.
static func savas_bitti(o: Dictionary, dusman: int, kazandi: bool) -> void:
	ok_harca(ok_ihtiyaci(o), dusman, kazandi)
	if ok_orani(o) < 1.0:
		Kampanya.haber("Gün %d: Ok azaldı, %d demet kaldı. Pazardan al ya da keresteden yont." % [Kampanya.gun(), int(durum()["ok"])])
	durum()["yorgun"] = minf(100.0, float(durum()["yorgun"]) + 10.0)

## Yükteki yiyecekle birlikte kaç gün dayanır
static func toplam_gun(o: Dictionary) -> int:
	var t: float = Kampanya.yiyecek
	for m in sofra(o):
		t += float(GIDA[m][0]) * serbest(o, m)
	return int(t / Kampanya.gunluk_yemek())
