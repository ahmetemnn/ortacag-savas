extends RefCounted
## 0.64 maliye: haftalık defter, banker kasası, borç, krallık hazinesi ve ticaret zaferi.
## Kese (Kampanya.altin) yanında taşınır; bozgunda dörtte biri gider. Kasa bankerde durur, güvendedir.
## Kesedeki her değişim Kampanya.altin ayarlayıcısından deftere düşer; kalemi `kalem` söyler.

const KALEMLER := {
	"vergi": "Vergi ve haraç", "sozlesme": "Ücret, ödenek ve ödüller", "ticaret": "İmtiyaz ve ambargo", "isletme": "İşletmeler",
	"kervan": "Kervanlar", "pazar": "Pazar alım satımı", "savas": "Ganimet ve fidye", "maas": "Maaşlar",
	"asker": "Asker alma ve terfi", "ordu": "İkmal ve hekim", "sehir": "Şehir ve inşaat", "techizat": "Teçhizat",
	"casus": "Casusluk", "diplomasi": "Haraç ve anlaşmalar", "borc": "Borç ve faiz", "kasa": "Kasa ve hazine aktarımı", "diger": "Öteki",
}
## Ticaret zaferine sayılan kalemler
const TICARI := ["ticaret", "isletme", "kervan", "pazar"]
const HAFTA := 7
const GECMIS := 8
const AZAMI_BORC := 2
const BORC_HAFTA := 8
const BANKER_KESINTI := 0.02
const ODENEK := {
	"lord": ["Lord ödeneği", 25, "Lordlarının orduları daha çabuk toparlanır", "lord başına"],
	"sur": ["Garnizon ödeneği", 35, "Eksik garnizonlarına her gün üç asker daha katılır", "kale ve şehir başına"],
	"halk": ["Aşevi ödeneği", 30, "Şehirlerinde halk 8 puan daha hoşnut olur", "şehir başına"],
}
## Ticaret zaferi: hepsi aynı anda sağlanmalı
const Z_KAZANC := 40000
const Z_ISLETME := 5
const Z_IMTIYAZ := 3
const Z_KERVAN := 3
const Z_VARLIK := 20000

## Sıradaki kese değişiminin kalemi; bir değişimden sonra "diger"e döner.
static var kalem := "diger"

static func varsayilan() -> Dictionary:
	return {"hafta": {}, "gecmis": [], "kasa": 0, "borclar": [], "itibar": 50.0, "hazine": 0, "pay": 0,
		"odenek": {}, "ticari": 0, "zafer": 0, "kasadan": true, "sonraki_no": 1}

static func durum() -> Dictionary:
	if Kampanya.maliye.is_empty():
		Kampanya.maliye = varsayilan()
	return Kampanya.maliye

static func _s(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func _temiz_kalemler(v) -> Dictionary:
	var t := {}
	if v is Dictionary:
		for a in v:
			if KALEMLER.has(a) and v[a] is Array and v[a].size() == 2:
				t[a] = [int(_s(v[a][0], 0, 1e9, 0)), int(_s(v[a][1], 0, 1e9, 0))]
	return t

static func dogrula(v) -> Dictionary:
	var d := varsayilan()
	if not v is Dictionary:
		return d
	d["hafta"] = _temiz_kalemler(v.get("hafta"))
	if v.get("gecmis") is Array:
		for g in v["gecmis"].slice(-GECMIS):
			if g is Dictionary:
				d["gecmis"].append({"gun": int(_s(g.get("gun"), 0, 1e9, 0)), "kalem": _temiz_kalemler(g.get("kalem"))})
	for ad in ["kasa", "hazine", "ticari", "zafer"]:
		d[ad] = int(_s(v.get(ad), -1e9 if ad == "ticari" else 0.0, 1e9, 0))
	d["itibar"] = _s(v.get("itibar"), 0, 100, 50.0)
	d["pay"] = int(_s(v.get("pay"), 0, 2, 0))
	d["sonraki_no"] = int(_s(v.get("sonraki_no"), 1, 1e9, 1))
	d["kasadan"] = v.get("kasadan") if v.get("kasadan") is bool else true
	if v.get("odenek") is Dictionary:
		for o in ODENEK:
			if v["odenek"].get(o) is bool and v["odenek"][o]:
				d["odenek"][o] = true
	if v.get("borclar") is Array:
		for b in v["borclar"].slice(0, AZAMI_BORC):
			if b is Dictionary and _s(b.get("kalan"), 0, 1e7, 0) >= 1.0:
				d["borclar"].append({"no": int(_s(b.get("no"), 0, 1e9, 0)), "anapara": int(_s(b.get("anapara"), 1, 1e7, 100)), "kalan": int(b["kalan"]),
					"faiz": _s(b.get("faiz"), 0, 20, 6.0), "gun": int(_s(b.get("gun"), 0, 1e9, 0)), "aksama": int(_s(b.get("aksama"), 0, 99, 0)),
					"faiz_gun": int(_s(b.get("faiz_gun"), 0, Kampanya.gun(), Kampanya.gun())), "odenen": int(_s(b.get("odenen"), 0, 999, 0))})
	return d

# ---------------------------------------------------------------- defter

## Kampanya.altin her değiştiğinde çağrılır.
static func yaz(fark: int) -> void:
	var k := kalem
	kalem = "diger"
	if fark == 0:
		return
	var d := durum()
	if not d["hafta"].has(k):
		d["hafta"][k] = [0, 0]
	d["hafta"][k][0 if fark > 0 else 1] += absi(fark)
	if k in TICARI:
		d["ticari"] = int(d["ticari"]) + fark

## Keseyi verilen kalemle değiştirir.
static func isle(ad: String, n: int) -> void:
	kalem = ad
	Kampanya.altin += n
	kalem = "diger"

static func net(h: Dictionary) -> int:
	var t := 0
	for a in h:
		if a != "kasa":  # cebinden cebine geçen para kazanç değildir
			t += int(h[a][0]) - int(h[a][1])
	return t

static func gelir(h: Dictionary) -> int:
	var t := 0
	for a in h:
		if a != "kasa":
			t += int(h[a][0])
	return t

## Önümüzdeki hafta: düzenli gelir ve giderler, borç taksitleri, ödenekler
static func tahmin() -> Dictionary:
	var K := Kampanya
	var isletme := 0
	for y in K.yerlesimler:
		if y.has("atolye") and not K.atolye_kapali(y):
			isletme += int(y.get("atolye_giren", y.get("atolye_son", 0)))
	var g: int = K.gunluk_gelir() + isletme - hazine_payi(K.gunluk_gelir() - K.Ticaret.gunluk_gelir())
	var taksitler := 0
	for b in durum()["borclar"]:
		taksitler += taksit(b)
	var harac: int = K.Diplomasi.haftalik_net() - K.Casusluk.haftalik()
	return {"gelir": g * HAFTA + maxi(0, harac), "maas": K.gunluk_maas() * HAFTA, "taksit": taksitler - mini(0, harac), "net": (g - K.gunluk_maas()) * HAFTA - taksitler + harac}

static func gunluk() -> void:
	var K := Kampanya
	var d := durum()
	if int(d["hazine"]) > 0 and K.statu != "kral":
		d["kasa"] = int(d["kasa"]) + int(d["hazine"])
		K.haber("Gün %d: Tacın düştü. Hazinedeki %d altın banker kasana taşındı." % [K.gun(), d["hazine"]])
		d["hazine"] = 0
	if K.statu == "kral" and d["odenek"].get("sur", false):
		for y in K.yerlesimler:
			if y["sahip"] == "Sen" and y["tur"] != "koy" and K.toplam(K.garnizon(y)) < K.garnizon_siniri(y) and K.Kusatma.abluka(y).is_empty():
				y["garnizon"]["piyade"] = int(y["garnizon"].get("piyade", 0)) + mini(3, K.garnizon_siniri(y) - K.toplam(y["garnizon"]))
	if K.gun() % HAFTA == 0:
		_hafta_sonu()
	_zafer_denetle()

static func _hafta_sonu() -> void:
	var K := Kampanya
	var d := durum()
	for b in d["borclar"].duplicate():
		_taksit_gunu(b)
	_odenek_gunu()
	var h: Dictionary = d["hafta"]
	if not h.is_empty():
		K.haber("Gün %d: Haftalık defter: %d gelir, %d gider, net %+d altın." % [K.gun(), gelir(h), gelir(h) - net(h), net(h)])
		d["gecmis"].append({"gun": K.gun(), "kalem": h.duplicate(true)})
		while d["gecmis"].size() > GECMIS:
			d["gecmis"].pop_front()
	d["hafta"] = {}

## Kervanın son altı seferi: nerede, ne kadar kazandırdı (eksi: sermayesi eridi)
static func sefer_yaz(k: Dictionary, yer: String, kar: int) -> void:
	if not k.get("seferler") is Array:
		k["seferler"] = []
	k["seferler"].append([Kampanya.gun(), yer, kar])
	while k["seferler"].size() > 6:
		k["seferler"].pop_front()

## Kervanın muhasebesi: [günlük ortalama kâr, kuruluş masrafından kalan]
static func kervan_hesabi(k: Dictionary) -> Array:
	var gun: int = maxi(1, Kampanya.gun() - int(k.get("kurulus", Kampanya.gun())))
	var kar := int(k.get("kar", 0))
	return [float(kar) / gun if k.has("kurulus") else -1.0, maxi(0, Kampanya.KERVAN_FIYATI - kar)]

# ---------------------------------------------------------------- banker: kasa

## Oyuncunun yanındaki, bankeri olan şehir (yoksa boş)
static func banker_sehri() -> Dictionary:
	var K := Kampanya
	if K.ordular.is_empty():
		return {}
	for y in K.yerlesimler:
		if y["tur"] == "sehir" and (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) < 6.0 and banker_engeli(y) == "":
			return y
	return {}

static func banker_engeli(y: Dictionary) -> String:
	var K := Kampanya
	if y.get("tur") != "sehir":
		return "Banker yalnız şehirde bulunur."
	if K.statu == "haydut":
		return "Hiçbir banker bir haydut reisiyle defter açmaz."
	if K.oyuncuya_dusman(K.yer_krallik(y)):
		return "Düşman şehrinde banker sana kapısını açmaz."
	return ""

static func kesinti(y: Dictionary, n: int) -> int:
	return 0 if y.get("sahip") == "Sen" else ceili(n * BANKER_KESINTI)

static func yatir(y: Dictionary, n: int) -> String:
	var K := Kampanya
	if banker_engeli(y) != "":
		return banker_engeli(y)
	n = mini(n, K.altin)
	if n <= 0:
		return "Yatıracak altının yok."
	isle("kasa", -n)
	durum()["kasa"] = int(durum()["kasa"]) + n - kesinti(y, n)
	return ""

static func cek(y: Dictionary, n: int) -> String:
	if banker_engeli(y) != "":
		return banker_engeli(y)
	n = mini(n, int(durum()["kasa"]))
	if n <= 0:
		return "Kasan boş."
	durum()["kasa"] = int(durum()["kasa"]) - n
	isle("kasa", n)
	return ""

## Maaş günü kese yetmezse aradaki farkı kasadan tamamlar.
static func maasi_tamamla(gereken: int) -> void:
	var d := durum()
	var acik: int = gereken - Kampanya.altin
	if acik <= 0 or not d["kasadan"] or int(d["kasa"]) < acik:
		return
	d["kasa"] = int(d["kasa"]) - acik
	isle("kasa", acik)
	if Kampanya.gun() % 3 == 0:
		Kampanya.haber("Gün %d: Kesen yetmedi, maaşın %d altını kasandan ödendi." % [Kampanya.gun(), acik])

# ---------------------------------------------------------------- borç

static func toplam_borc() -> int:
	var t := 0
	for b in durum()["borclar"]:
		t += int(b["kalan"])
	return t

static func borc_siniri() -> int:
	var i: float = durum()["itibar"]
	return int((300.0 + i * 16.0 + maxf(0.0, Kampanya.gunluk_gelir()) * 15.0) * (0.5 + i / 100.0) / 100.0) * 100

## Haftalık faiz (yüzde): itibar arttıkça düşer
static func faiz() -> float:
	return snappedf(8.0 - float(durum()["itibar"]) * 0.05, 0.5)

static func borc_secenekleri() -> Array:
	var bos := borc_siniri() - toplam_borc()
	var l := []
	for o in [0.25, 0.5, 1.0]:
		var n := int(bos * o / 100.0) * 100
		if n >= 100 and not l.has(n):
			l.append(n)
	return l

static func borc_al(y: Dictionary, n: int) -> String:
	var K := Kampanya
	var d := durum()
	if banker_engeli(y) != "":
		return banker_engeli(y)
	if d["borclar"].size() >= AZAMI_BORC:
		return "İki defterin birden açık. Önce birini kapat."
	if n <= 0 or n > borc_siniri() - toplam_borc():
		return "Banker bu kadarını vermiyor."
	d["borclar"].append({"no": d["sonraki_no"], "anapara": n, "kalan": n, "faiz": faiz(), "gun": K.gun(), "faiz_gun": K.gun(), "odenen": 0, "aksama": 0})
	d["sonraki_no"] = int(d["sonraki_no"]) + 1
	isle("borc", n)
	K.haber("Gün %d: Bankerden %d altın borç aldın. Haftalık taksit %d altın." % [K.gun(), n, taksit(d["borclar"][-1])])
	return ""

## Son işlemden beri biriken faiz
static func biriken_faiz(b: Dictionary) -> int:
	return ceili(float(b["kalan"]) * b["faiz"] / 100.0 * maxi(0, Kampanya.gun() - int(b["faiz_gun"])) / HAFTA)

## Bugün kapatmak için gereken: anapara ve işlemiş faiz
static func kapama_tutari(b: Dictionary) -> int:
	return int(b["kalan"]) + biriken_faiz(b)

## Tam bir haftanın taksiti
static func taksit(b: Dictionary) -> int:
	var f := ceili(float(b["kalan"]) * b["faiz"] / 100.0)
	return mini(int(b["kalan"]) + f, ceili(float(b["anapara"]) / BORC_HAFTA) + f)

static func borc_kapat(b: Dictionary) -> String:
	var K := Kampanya
	var d := durum()
	if not d["borclar"].has(b):
		return "Böyle bir borç yok."
	var t := kapama_tutari(b)
	if K.altin < t:
		return "%d altın gerekli." % t
	isle("borc", -t)
	d["borclar"].erase(b)
	if int(b["odenen"]) > 0:  # al-ver ile itibar kasılmaz
		d["itibar"] = minf(100.0, float(d["itibar"]) + 6.0)
	return ""

## Önce keseden, sonra kasadan en çok n altın alır; alınanı döndürür.
static func _tahsil(n: int) -> int:
	var d := durum()
	var kasadan := clampi(n - maxi(0, Kampanya.altin), 0, int(d["kasa"]))
	if kasadan > 0:
		d["kasa"] = int(d["kasa"]) - kasadan
		isle("kasa", kasadan)
	var alinan := clampi(n, 0, maxi(0, Kampanya.altin))
	if alinan > 0:
		isle("borc", -alinan)
	return alinan

static func _taksit_gunu(b: Dictionary) -> void:
	var K := Kampanya
	var d := durum()
	if K.gun() - int(b["gun"]) < 3:
		return  # yeni açılan defterin ilk taksiti gelecek haftaya; faizi işler
	var f := biriken_faiz(b)
	var t := mini(int(b["kalan"]) + f, ceili(float(b["anapara"]) / BORC_HAFTA) + f)
	var p := _tahsil(t)
	b["faiz_gun"] = K.gun()
	b["kalan"] = int(b["kalan"]) + f - p
	if p >= t:
		b["aksama"] = 0
		b["odenen"] = int(b["odenen"]) + 1
		d["itibar"] = minf(100.0, float(d["itibar"]) + 2.0)
		if int(b["kalan"]) <= 0:
			d["borclar"].erase(b)
			d["itibar"] = minf(100.0, float(d["itibar"]) + 4.0)
			K.haber("Gün %d: Borcun bitti. Banker senin için artık daha cömert." % K.gun())
		return
	# Eldeki para borca sayılır; ceza faizi yalnız ödenmeyen kısma
	b["kalan"] = int(b["kalan"]) + ceili(maxf(f, float(b["kalan"]) * b["faiz"] / 100.0) * float(t - p) / t)
	b["aksama"] = int(b["aksama"]) + 1
	d["itibar"] = maxf(0.0, float(d["itibar"]) - 15.0)
	if int(b["aksama"]) == 1:
		K.haber("Gün %d: %d altınlık taksitin %d altını ödenemedi. Ceza faizi işledi, itibarın düştü." % [K.gun(), t, t - p])
		return
	_haciz(b)

## İkinci aksamadan sonra banker kapıya dayanır: kese, kasa, kralsan hazine, sonra bir işletme.
static func _haciz(b: Dictionary) -> void:
	var K := Kampanya
	var d := durum()
	var kalemler: Array[String] = []
	var alinan := _tahsil(int(b["kalan"]))
	b["kalan"] = int(b["kalan"]) - alinan
	if K.statu == "kral" and int(b["kalan"]) > 0 and int(d["hazine"]) > 0:
		var h := mini(int(d["hazine"]), int(b["kalan"]))
		d["hazine"] = int(d["hazine"]) - h
		b["kalan"] = int(b["kalan"]) - h
		alinan += h
	if alinan > 0:
		kalemler.append("%d altın" % alinan)
	if int(b["kalan"]) > 0:
		var y := _haczedilecek(int(b["kalan"]))
		if not y.is_empty():
			var ad: String = K.ATOLYELER[y["atolye"]][0]
			var once: int = K.altin
			K.atolye_sat(y)
			var odenen := mini(K.altin - once, int(b["kalan"]))
			isle("borc", -odenen)
			b["kalan"] = int(b["kalan"]) - odenen
			kalemler.append("%s şehrindeki işletme (%s)" % [y["ad"], ad] + (", artan %d altın sana kaldı" % (K.altin - once) if K.altin > once else ""))
	var metin := "Gün %d: Banker haciz getirdi. Alınanlar: %s." % [K.gun(), "; ".join(kalemler)] if not kalemler.is_empty() else "Gün %d: Banker haciz getirdi, alacak bir şey bulamadı." % K.gun()
	if int(b["kalan"]) > 0:
		K.un = maxi(0, K.un - 10)
		K.moral = maxf(0.0, K.moral - 10.0)
		metin += " Borç kapanmadı, alacaklılar ordugâhta seni rezil etti: 10 ün kaybettin."
	else:
		d["borclar"].erase(b)
	K.haber(metin)

## Borcu karşılayan en ucuz işletme; yoksa en değerlisi
static func _haczedilecek(borc: int) -> Dictionary:
	var K := Kampanya
	var l: Array = K.yerlesimler.filter(func(y): return y.has("atolye"))
	if l.is_empty():
		return {}
	var deger := func(y): return int(K.ATOLYELER[y["atolye"]][3] * 0.6) + K.Isletme.ambar_degeri(y)
	l.sort_custom(func(p, q): return deger.call(p) < deger.call(q))
	for y in l:
		if deger.call(y) >= borc:
			return y
	return l[-1]

# ---------------------------------------------------------------- krallık hazinesi

const PAY := [0.0, 0.2, 0.4]

static func hazine_payi(n: int) -> int:
	return int(n * PAY[int(durum()["pay"])]) if Kampanya.statu == "kral" and n > 0 else 0

## Keseye her gün giren net: hazine payı ve maaş düşülmüş
static func gunluk_net() -> int:
	var K := Kampanya
	var g: int = K.gunluk_gelir()
	return g - hazine_payi(g - K.Ticaret.gunluk_gelir()) - K.gunluk_maas()

static func pay_sec(i: int) -> String:
	if Kampanya.statu != "kral" or i < 0 or i >= PAY.size():
		return "Hazine yalnız kralındır."
	durum()["pay"] = i
	return ""

static func odenek_adedi(ad: String) -> int:
	var K := Kampanya
	match ad:
		"lord": return K.lordlarim().size()
		"sur": return K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["tur"] != "koy").size()
	return K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["tur"] == "sehir").size()

static func odenek_bedeli(ad: String) -> int:
	return int(ODENEK[ad][1]) * odenek_adedi(ad)

## Hafta ortasında başlayan ödenek yalnız kalan günleri öder
static func ilk_odenek(ad: String) -> int:
	return ceili(float(odenek_bedeli(ad)) * (HAFTA - Kampanya.gun() % HAFTA) / HAFTA)

static func odenek_var(ad: String) -> bool:
	return Kampanya.statu == "kral" and durum()["odenek"].get(ad, false)

static func odenek_degistir(ad: String) -> String:
	var d := durum()
	if Kampanya.statu != "kral" or not ODENEK.has(ad):
		return "Hazine yalnız kralındır."
	if d["odenek"].get(ad, false):
		d["odenek"].erase(ad)
		return ""
	if odenek_bedeli(ad) == 0:
		return "Bu ödeneği verecek kimsen yok."
	if int(d["hazine"]) < ilk_odenek(ad):
		return "Hazinede bu ödenek için %d altın yok." % ilk_odenek(ad)
	d["hazine"] = int(d["hazine"]) - ilk_odenek(ad)
	d["odenek"][ad] = true
	return ""

static func _odenek_gunu() -> void:
	var K := Kampanya
	var d := durum()
	if K.statu != "kral":
		d["odenek"] = {}
		return
	for ad in d["odenek"].keys():
		var b := odenek_bedeli(ad)
		if int(d["hazine"]) < b:
			d["odenek"].erase(ad)
			K.haber("Gün %d: Hazine yetmedi, %s kesildi." % [K.gun(), ODENEK[ad][0].to_lower()])
			continue
		d["hazine"] = int(d["hazine"]) - b

## Keseden hazineye serbest; hazineden keseye almak halkın gözünden kaçmaz.
static func hazineye_koy(n: int) -> String:
	n = mini(n, Kampanya.altin)
	if Kampanya.statu != "kral" or n <= 0:
		return "Hazineye konacak altının yok."
	isle("kasa", -n)
	durum()["hazine"] = int(durum()["hazine"]) + n
	return ""

static func hazineden_al(n: int) -> String:
	var K := Kampanya
	n = mini(n, int(durum()["hazine"]))
	if K.statu != "kral" or n <= 0:
		return "Hazine boş."
	durum()["hazine"] = int(durum()["hazine"]) - n
	isle("kasa", n)
	K.destek = maxi(0, K.destek - 6)
	K.haber("Gün %d: Hazineden kesene %d altın aktardın. Çarşıda dedikodu başladı." % [K.gun(), n])
	return ""

# ---------------------------------------------------------------- ticaret zaferi

## [ad, şimdi, hedef]
static func zafer_sartlari() -> Array:
	var K := Kampanya
	return [["Toplam ticaret kazancı", maxi(0, int(durum()["ticari"])), Z_KAZANC],
		["İşletme", K.yerlesimler.filter(func(y): return y.has("atolye")).size(), Z_ISLETME],
		["Ticaret imtiyazı", K.Ticaret.durum()["imtiyaz"].size(), Z_IMTIYAZ],
		["Yoldaki kervan", K.kervanlar().size(), Z_KERVAN],
		["Borçsuz varlık (kese ve kasa)", maxi(0, K.altin + int(durum()["kasa"]) - toplam_borc()), Z_VARLIK]]

static func _zafer_denetle() -> void:
	var K := Kampanya
	var d := durum()
	if int(d["zafer"]) > 0 or not zafer_sartlari().all(func(s): return s[1] >= s[2]):
		return
	d["zafer"] = K.gun()
	K.un += 60
	K.haber("Gün %d: TİCARET ZAFERİ! Bütün yollar senin kapına çıkıyor. Sana artık Altın Yolun Efendisi diyorlar. Günlük imtiyaz gelirin yarı yarıya arttı." % K.gun())
