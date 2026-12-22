extends RefCounted
## 0.62 kent yaşamı: 20 yapının etkileri, sadakat, güvenlik ve nüfus.
## Bedel, süre ve günlük inşaat insaat.gd'de; burada yapıların ne işe yaradığı ve kentin hali var.
##
## Durum y["kent"] sözlüğünde, yalnız oyuncunun şehirlerinde tutulur; yoksa olağan sayılır:
##  sadakat, guvenlik 0..100 · oran nüfusun olağana oranı · senlik, devriye bittikleri gün
## 55 sadakat ve 50 güvenlik gelirin değişmediği noktadır: eski kayıtların kazancı aynı kalır.

const Insaat := preload("res://kod/kampanya/insaat.gd")
## Seviye başına etki. vergi/nufus/isletme/ogrenme/sur yüzde, refah günlük puan, gerisi doğrudan sayı.
const ETKI := {
	"pazar": {"vergi": 10}, "ambar": {"refah": 0.1}, "kisla": {"garnizon": 4},
	"karakol": {"guvenlik": 7}, "sur": {"sur": 12}, "gozetleme": {"guvenlik": 4, "sur": 4},
	"kuyu": {"nufus": 4, "refah": 0.03}, "hamam": {"sadakat": 4, "nufus": 2}, "ibadethane": {"sadakat": 6},
	"medrese": {"ogrenme": 4}, "sifahane": {"sifa": 1}, "degirmen": {"refah": 0.06},
	"firin": {"nufus": 4, "sadakat": 2}, "han": {"vergi": 4}, "hara": {"suvari": 1},
	"lonca": {"isletme": 10}, "liman": {"vergi": 8, "isletme": 2}, "meydan": {"sadakat": 5},
	"mahkeme": {"guvenlik": 4, "sadakat": 2}, "hazine": {"vergi": 7},
}
const ETKI_METNI := {
	"vergi": "+%%%d vergi geliri", "refah": "+%s puan günlük refah", "garnizon": "+%d garnizon yeri", "guvenlik": "+%d güvenlik",
	"sur": "+%%%d sur savunması", "nufus": "+%%%d nüfus", "sadakat": "+%d sadakat", "ogrenme": "+%%%d yetenek öğrenme hızı",
	"sifa": "Şifahanedeki yaralılar günde %d puan fazla iyileşir", "suvari": "+%d atlı gönüllü", "isletme": "+%%%d işletme kârı",
}
const ACIKLAMA := {
	"pazar": "Tezgâhlar çoğaldıkça bac parası artar.", "ambar": "Kıtlık günlerine tahıl saklar.",
	"kisla": "Surlarda daha çok asker barınır, garnizonun daha çabuk dolar.", "karakol": "Bekçiler sokakları gece gündüz dolaşır.",
	"sur": "Taş üstüne taş: kuşatan daha çok kan döker.", "gozetleme": "Yaklaşan düşman lordunu ve asker sayısını haber verir. Her seviye daha uzağı görür.",
	"kuyu": "Temiz su, kalabalık mahalle demektir.", "hamam": "Halk burada yıkanır, dertleşir, sevinir.",
	"ibadethane": "Her inançtan insanın duası bu çatı altında.", "medrese": "Hocaları sana da öğretir. Yalnız en yüksek medresen sayılır.",
	"sifahane": "Yatak, sargı ve bilgili eller.", "degirmen": "Unu bol şehir çabuk zenginleşir.",
	"firin": "Sıcak ekmek göçeni bile durdurur.", "han": "Yolcu geceler, parasını burada bırakır.",
	"hara": "İyi cins atlar atlı gönüllü çeker.", "lonca": "Ustalar birlik olur; bu şehirdeki işletmen daha çok kazanır.",
	"liman": "Gemiler yük, yük vergi getirir. Yalnız deniz kıyısında.", "meydan": "Bayram, düğün ve pazar burada kurulur.",
	"mahkeme": "Hak yerini bulursa kavga azalır.", "hazine": "Kayıt tutulur, vergi yolda kaybolmaz.",
}
const OLAGAN := {"sadakat": 55.0, "guvenlik": 50.0, "oran": 1.0, "senlik": 0, "devriye": 0}
const KISI := 2.2           # bir refah puanına düşen insan
const DUSUK := 40.0
const YUKSEK := 75.0
const SENLIK_SURE := 8
const SENLIK_ARA := 20
const DEVRIYE_SURE := 10
const KULE_MENZIL := 18.0  # gözetleme kulesinin seviye başına gördüğü uzaklık
static var _uyari := {}     # düşman ordusu -> son haber günü (kayda yazılmaz)

# ---------------------------------------------------------------- durum

static func durum(y: Dictionary) -> Dictionary:
	if not y.get("kent") is Dictionary:
		y["kent"] = OLAGAN.duplicate()
	return y["kent"]

## Okurken kayda dokunmaz.
static func deger(y: Dictionary, ad: String) -> float:
	var k = y.get("kent")
	return float(k.get(ad, OLAGAN[ad])) if k is Dictionary else float(OLAGAN[ad])

static func dogrula(y: Dictionary) -> void:
	if not y.has("kent"):
		return
	if not y["kent"] is Dictionary or y.get("tur") != "sehir":
		y.erase("kent")
		return
	var temiz := OLAGAN.duplicate()
	for ad in OLAGAN:
		var d = y["kent"].get(ad)
		if (d is int or d is float) and is_finite(float(d)):
			temiz[ad] = int(clampf(d, 0, 1e9)) if OLAGAN[ad] is int else clampf(float(d), 0.0, 100.0)
	temiz["oran"] = clampf(temiz["oran"], 0.5, 2.0)
	y["kent"] = temiz

## Kılıçla alınan şehir yeni efendisine ısınana kadar huzursuzdur.
static func fethedildi(y: Dictionary) -> void:
	if y["tur"] == "sehir":
		y["kent"] = {"sadakat": 28.0, "guvenlik": 35.0, "oran": 0.9, "senlik": 0, "devriye": 0}

static func yonetilen(y: Dictionary) -> bool:
	return y.get("tur") == "sehir" and y.get("sahip") == "Sen"

# ---------------------------------------------------------------- yapılar

static func etki(y: Dictionary, ad: String) -> float:
	var b = y.get("binalar")
	if y.get("tur") != "sehir" or not b is Dictionary:
		return 0.0
	var t := 0.0
	for tur in b:
		if ETKI.has(tur) and ETKI[tur].has(ad):
			t += float(ETKI[tur][ad]) * Kampanya.bina_seviye(y, tur)
	return t

static func etki_yazisi(tur: String, seviye := 1) -> String:
	var p: Array[String] = []
	for ad in ETKI[tur]:
		var d: float = ETKI[tur][ad] * seviye
		p.append(ETKI_METNI[ad] % (("%.2f" % d).rstrip("0").trim_suffix(".").replace(".", ",") if ad == "refah" else int(d)))
	return " · ".join(p)

static func toplam_seviye(y: Dictionary) -> int:
	var t := 0
	for tur in Insaat.TURLER:
		t += Kampanya.bina_seviye(y, tur)
	return t

## Nüfus kaç yapı seviyesini kaldırır: her şeyi kuramazsın, şehrine bir yol seçersin.
static func sinir(y: Dictionary) -> int:
	return 8 + nufus(y) / 800

static func engel(y: Dictionary, tur: String) -> String:
	if Kampanya.Halk.isyanda(y):
		return "Şehir ayaklanmışken inşaat yapılmaz."
	if tur == "liman" and kiyi(y["konum"]) == 0:
		return "Liman yalnız deniz kıyısındaki şehirde kurulur."
	if toplam_seviye(y) >= sinir(y):
		return "Nüfus daha fazla yapıyı kaldırmıyor (%d/%d)." % [toplam_seviye(y), sinir(y)]
	return ""

static func yik(y: Dictionary, tur: String) -> String:
	if not Kampanya.sehir_yonetilir(y) or Kampanya.bina_seviye(y, tur) == 0:
		return "Yıkılacak yapı yok."
	if Insaat._proje(y, Insaat._binalar(y)).get("tur", "") == tur:
		return "Bu yapıda inşaat sürüyor."
	y["binalar"][tur] = Kampanya.bina_seviye(y, tur) - 1
	return ""

## Şehrin doğusunda (1) ya da batısında (-1) yakın deniz var mı
static func kiyi(p: Vector2) -> int:
	for d in [6.0, 9.0, 12.0, 15.0]:
		for s in [1, -1]:
			for z in [-3.0, 0.0, 3.0]:
				var q := p + Vector2(s * d, z)
				if Kampanya.yukseklik(q.x, q.y) < 0.0 and not Kampanya.nehirde(q):
					return s
	return 0

# ---------------------------------------------------------------- nüfus, sadakat, güvenlik

static func nufus(y: Dictionary) -> int:
	return int(Kampanya.refah(y) * KISI * deger(y, "oran"))

## Hedefi oluşturan kalemler: [[neden, puan]...] — pencerede de gösterilir.
static func sadakat_kalemleri(y: Dictionary) -> Array:
	var K := Kampanya
	var k: Array = [["Halkın alışkanlığı", 55.0], ["Vergi", [12.0, 0.0, -14.0][K.vergi_kademesi(y)]], ["Yapılar", etki(y, "sadakat")]]
	k.append(["Asayiş", clampf((deger(y, "guvenlik") - 50.0) * 0.2, -10.0, 8.0)])
	k.append(["Başkent gururu", float(K.Yonetim.BASKENT["sadakat"]) if K.Yonetim.baskent_mi(y) else 0.0])
	k.append(["Zümreler", K.Halk.sadakat_payi(y)])
	if K.krallik_savasta(y["krallik"]):
		k.append(["Savaş", -5.0])
	if y.get("kamp_var", false) and deger(y, "devriye") <= K.gun():
		k.append(["Yakında haydut kampı", -6.0])
	if K.statu == "kral" and K.yasa in ["halk", "hazine"]:
		k.append(["Yasan", 6.0 if K.yasa == "halk" else -6.0])
	if deger(y, "senlik") > K.gun():
		k.append(["Şenlik", 15.0])
	return k.filter(func(x): return x[1] != 0.0)

static func guvenlik_kalemleri(y: Dictionary) -> Array:
	var K := Kampanya
	var asker := float(K.toplam(K.garnizon(y))) / maxf(1.0, float(K.GARNIZON["sehir"]))
	var k: Array = [["Bekçiler", 30.0], ["Garnizon", minf(1.25, asker) * 20.0], ["Yapılar", etki(y, "guvenlik")], ["Adalet kanunu", K.Yonetim.etki("guvenlik")]]
	if deger(y, "sadakat") < DUSUK:
		k.append(["Küskün halk", -8.0])
	if K.krallik_savasta(y["krallik"]):
		k.append(["Savaş", -4.0])
	if y.get("kamp_var", false) and deger(y, "devriye") <= K.gun():
		k.append(["Yakında haydut kampı", -14.0])
	if deger(y, "devriye") > K.gun():
		k.append(["Ek devriye", 18.0])
	return k.filter(func(x): return x[1] != 0.0)

static func _topla(k: Array) -> float:
	return clampf(k.reduce(func(t, x): return t + float(x[1]), 0.0), 0.0, 100.0)

static func hedef(y: Dictionary, ad: String) -> float:
	match ad:
		"sadakat": return _topla(sadakat_kalemleri(y))
		"guvenlik": return _topla(guvenlik_kalemleri(y))
	var o: float = 1.0 + etki(y, "nufus") / 100.0 + float(Kampanya.Halk.deger(y, "goc"))
	for d in ["sadakat", "guvenlik"]:
		o -= maxf(0.0, DUSUK - deger(y, d)) * 0.005
	return clampf(o + maxf(0.0, deger(y, "sadakat") - YUKSEK) * 0.004, 0.5, 2.0)

## Vergiye çarpan: hoşnut ve güvenli şehir biraz fazla öder; küskün halk ödemez, hırsız kasaya
## ortak olur; kalabalık şehir çok öder.
static func vergi_carpani(y: Dictionary) -> float:
	if not yonetilen(y):
		return 1.0
	if Kampanya.Halk.isyanda(y):
		return 0.0
	if not y.get("kent") is Dictionary:
		return Kampanya.Halk.gelir_carpani(y)
	var s := deger(y, "sadakat")
	var c := 1.0 - maxf(0.0, DUSUK - s) * 0.01 + maxf(0.0, s - OLAGAN["sadakat"]) * 0.003
	var g := deger(y, "guvenlik")
	c *= 1.0 - maxf(0.0, DUSUK - g) * 0.005 + maxf(0.0, g - OLAGAN["guvenlik"]) * 0.002
	return c * clampf(deger(y, "oran"), 0.75, 1.4) * Kampanya.Halk.gelir_carpani(y)

## Surun gücü: yapılar güçlendirir; seven halk savunur, küskün halk kapıyı aralar.
static func sur_carpani(y: Dictionary) -> float:
	var c: float = Kampanya.SUR_CARPANI * (1.0 + etki(y, "sur") / 100.0)
	c = 1.0 + (c - 1.0) * (1.0 - Kampanya.Kusatma.sur_hasar(y) * 0.8)
	if yonetilen(y):
		var s := deger(y, "sadakat")
		c += 0.15 if s > YUKSEK else (-0.2 if s < 25.0 else 0.0)
	return c

## Krallığındaki en yüksek medrese, senin öğrenme hızına yüzde olarak eklenir.
static func ogrenme() -> float:
	var en := 0.0
	for y in Kampanya.yerlesimler:
		if y["sahip"] == "Sen":
			en = maxf(en, etki(y, "ogrenme"))
	return en

static func hal(d: float) -> String:
	if d < 25.0: return "çok düşük"
	if d < DUSUK: return "düşük"
	return "olağan" if d <= YUKSEK else "yüksek"

static func gunluk() -> void:
	var K := Kampanya
	for y in K.yerlesimler:
		if not yonetilen(y):
			continue
		var k := durum(y)
		for ad in ["guvenlik", "sadakat"]:
			var once: float = k[ad]
			k[ad] = move_toward(once, hedef(y, ad), 2.0)
			if once >= DUSUK and k[ad] < DUSUK:
				K.haber("Gün %d: %s" % [K.gun(), ("%s halkı senden soğudu, vergiyi eksik ödüyor." if ad == "sadakat" else "%s sokaklarında hırsızlık arttı, kasaya giren azaldı.") % y["ad"]])
			elif once <= YUKSEK and k[ad] > YUKSEK and ad == "sadakat":
				K.haber("Gün %d: %s halkı seni bağrına bastı." % [K.gun(), y["ad"]])
		_kule_uyarisi(y)
		k["oran"] = move_toward(float(k["oran"]), hedef(y, "oran"), 0.01)

## Gözetleme kulesi yaklaşan düşman lordunu haber verir; aynı ordu için dört günde bir.
static func _kule_uyarisi(y: Dictionary) -> void:
	var K := Kampanya
	var menzil := KULE_MENZIL * K.bina_seviye(y, "gozetleme")
	if menzil <= 0.0:
		return
	for o in K.ordular:
		if o["tur"] != "lord" or not K.oyuncuya_dusman(o["krallik"]) or o.get("durum", "") == "yenik" or (o["konum"] as Vector2).distance_to(y["konum"]) > menzil:
			continue
		if K.gun() - int(_uyari.get(o["id"], -9)) in range(0, 4):
			continue
		_uyari[o["id"]] = K.gun()
		K.haber("Gün %d: %s kulesi düşmanı gördü: %s, %d asker." % [K.gun(), y["ad"], o["ad"], K.toplam(o["birlik"])])

# ---------------------------------------------------------------- buyruklar

static func senlik_bedeli(y: Dictionary) -> int:
	return 40 + nufus(y) / 200

static func devriye_bedeli(y: Dictionary) -> int:
	return 30 + nufus(y) / 300

static func senlik(y: Dictionary) -> String:
	var K := Kampanya
	if not K.sehir_yonetilir(y):
		return "Bu şehir sana ait değil."
	var bekle := int(deger(y, "senlik")) + SENLIK_ARA - SENLIK_SURE - K.gun()
	if deger(y, "senlik") > 0.0 and bekle > 0:
		return "Halk daha yeni eğlendi. %d gün sonra yeniden kurulur." % bekle
	if K.altin < senlik_bedeli(y):
		return "%d altın gerekli." % senlik_bedeli(y)
	K.Maliye.kalem = "sehir"
	K.altin -= senlik_bedeli(y)
	var k := durum(y)
	k["senlik"] = K.gun() + SENLIK_SURE
	k["sadakat"] = minf(100.0, float(k["sadakat"]) + 8.0)
	K.un += 1
	if y.has("gonullu"):  # davulu duyan gençler yazılır
		y["gonullu"]["piyade"] = int(y["gonullu"].get("piyade", 0)) + 3
	return ""

static func devriye(y: Dictionary) -> String:
	var K := Kampanya
	if not K.sehir_yonetilir(y):
		return "Bu şehir sana ait değil."
	if deger(y, "devriye") > K.gun():
		return "Devriyeler zaten sokakta."
	if K.altin < devriye_bedeli(y):
		return "%d altın gerekli." % devriye_bedeli(y)
	K.Maliye.kalem = "sehir"
	K.altin -= devriye_bedeli(y)
	durum(y)["devriye"] = K.gun() + DEVRIYE_SURE
	return ""
