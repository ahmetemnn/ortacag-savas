extends RefCounted
## 0.65 taht: krallığın adı ve başkenti, yönetim biçimi, taç giyme, meşruiyet, kanunlar ve seçim.
## Durum Kampanya.taht sözlüğünde; yalnız oyuncu kralken anlamlıdır. Biçim "" (seçilmemiş) iken ve
## bütün kanunlar orta kademedeyken hiçbir sayı değişmez: eski kayıttaki krallık aynı kalır.

## etki adları: vergi, maas, imtiyaz, isletme (yüzde) · ordu, moral, destek (gün), halk, soylu, isci,
## guvenlik, ikna (yüzde puan), lord_asker, mesruiyet (hedefe)
const BICIMLER := {
	"mutlak": {"ad": "Mutlak krallık", "ozet": "Son söz yalnız senin. Kanun için konseye sormazsın, ama halk ve soylular bunu unutmaz.",
		"etki": {"vergi": 12, "destek": -1, "soylu": -6, "ikna": -8}},
	"feodal": {"ad": "Feodal krallık", "ozet": "Toprağı lordlarınla paylaşırsın. Onlar daha çok asker besler, sana daha kolay katılır, hazine ise zayıf kalır.",
		"etki": {"vergi": -10, "lord_asker": 12, "ikna": 10, "soylu": 8, "halk": -4}},
	"secimli": {"ad": "Seçimli krallık", "ozet": "Tacı her altmış günde bir yeniden hak edersin. Halk sana güvenir, seçimi kaybedersen yanına bir başvekil dikilir.",
		"etki": {"destek": 1, "halk": 8, "vergi": -7, "soylu": -5, "mesruiyet": 5}},
	"kabile": {"ad": "Kabile birliği", "ozet": "Çadır kapısı herkese açık. Savaşçın çok, maaşı az, vergisi seyrektir.",
		"etki": {"maas": -12, "ordu": 12, "moral": 6, "vergi": -15, "soylu": -4}},
	"cumhuriyet": {"ad": "Tüccar cumhuriyeti", "ozet": "Taç yerine mühür taşırsın. Meclisi loncalar kurar, para bol, kılıç nazlıdır. Altmış günde bir seçim vardır.",
		"etki": {"imtiyaz": 25, "isletme": 12, "isci": 6, "soylu": -10, "maas": 8, "lord_asker": -5}},
}
const SECIMLI := ["secimli", "cumhuriyet"]
## Kanun: ad, üç kademe [ad, etki]; ortadaki etkisizdir.
const KANUNLAR := {
	"asker": ["Asker alımı", [["Gönüllüler yeter", {"ordu": -8, "halk": 6, "destek": 1}], ["Alışılmış düzen", {}], ["Her evden bir er", {"ordu": 14, "halk": -8, "isci": -4}]]],
	"toprak": ["Toprak düzeni", [["Toprak işleyenindir", {"halk": 8, "soylu": -10, "vergi": 3}], ["Eski senetler geçerli", {}], ["Toprak beylerindir", {"soylu": 10, "halk": -8, "lord_asker": 4}]]],
	"ticaret": ["Ticaret kanunu", [["Yollar serbest", {"imtiyaz": 15, "vergi": -5}], ["Kapı vergisi", {}], ["Ağır gümrük", {"vergi": 7, "imtiyaz": -20, "isci": -4}]]],
	"adalet": ["Adalet", [["Affedici yargı", {"halk": 5, "guvenlik": -6, "mesruiyet": 3}], ["Töre neyse o", {}], ["Demir yumruk", {"guvenlik": 10, "halk": -6, "destek": -1}]]],
	"soz": ["Söz ve ozanlar", [["Her türkü serbest", {"halk": 4, "destek": 1, "mesruiyet": -6}], ["Küfür yasak", {}], ["Yalnız övgü", {"mesruiyet": 10, "halk": -5, "isci": -3}]]],
	"ganimet": ["Ganimet payı", [["Asker eşit alır", {"moral": 6, "vergi": -4}], ["Rütbeye göre", {}], ["Önce hazine", {"vergi": 4, "moral": -5}]]],
}
const BICIM_ARA := 40        # biçim değiştirmeler arası gün
const KANUN_ARA := 5
const SECIM_ARA := 60
const TAC_BEDELI := 800
const TASIMA_BEDELI := 300
const BASKENT := {"vergi": 15.0, "sadakat": 8.0, "garnizon": 8}

static func varsayilan() -> Dictionary:
	var k := {}
	for ad in KANUNLAR:
		k[ad] = 1
	return {"bicim": "", "bicim_gun": -999, "baskent": "", "tac": 0, "mesruiyet": 40.0, "kanun": k, "kanun_gun": -999,
		"secim": 0, "vaat": 0, "vekil": "", "zafer": 0, "kuruldu": false}

static func durum() -> Dictionary:
	if Kampanya.taht.is_empty():
		Kampanya.taht = varsayilan()
	return Kampanya.taht

static func kral() -> bool:
	return Kampanya.statu == "kral" and Kampanya.oyuncu_krallik == Kampanya.OYUNCU_K

static func dogrula(v) -> Dictionary:
	var d := varsayilan()
	if not v is Dictionary:
		return d
	if v.get("bicim") is String and BICIMLER.has(v["bicim"]):
		d["bicim"] = v["bicim"]
	for ad in ["baskent", "vekil"]:
		if v.get(ad) is String:
			d[ad] = v[ad]
	for ad in ["bicim_gun", "kanun_gun", "tac", "secim", "vaat", "zafer"]:
		var x = v.get(ad)
		if (x is int or x is float) and is_finite(float(x)):
			d[ad] = clampi(int(clampf(x, -999, 1e9)), -999, Kampanya.gun() + SECIM_ARA)
	d["vaat"] = clampi(d["vaat"], 0, 5)
	d["tac"] = maxi(0, d["tac"])
	d["zafer"] = clampi(d["zafer"], 0, 9)
	var m = v.get("mesruiyet")
	if (m is int or m is float) and is_finite(float(m)):
		d["mesruiyet"] = clampf(float(m), 0.0, 100.0)
	if v.get("kanun") is Dictionary:
		for ad in KANUNLAR:
			if v["kanun"].get(ad) is int:
				d["kanun"][ad] = clampi(v["kanun"][ad], 0, 2)
	if v.get("kulis") is Array:
		d["kulis"] = v["kulis"].filter(func(x): return x is String)
	d["kuruldu"] = v.get("kuruldu") is bool and v["kuruldu"] and d["bicim"] != ""
	return d

# ---------------------------------------------------------------- etkiler

static func etki(ad: String) -> float:
	if not kral():
		return 0.0
	var t: float = Kampanya.Soylular.etki(ad) + Kampanya.Imparatorluk.etki(ad)
	if Kampanya.taht.is_empty():
		return t
	var d := durum()
	if d["bicim"] != "":
		t += float(BICIMLER[d["bicim"]]["etki"].get(ad, 0))
	for k in KANUNLAR:
		t += float(KANUNLAR[k][1][int(d["kanun"][k])][1].get(ad, 0))
	if ad == "vergi":
		if String(d["vekil"]) != "":
			t -= 15.0
		if d["kuruldu"]:  # meşru hükümdara vergi gönüllü ödenir
			t += (float(d["mesruiyet"]) - 40.0) * 0.12
	elif ad == "ikna" and d["kuruldu"]:
		t += (float(d["mesruiyet"]) - 40.0) * 0.25
	return t

static func carpan(ad: String) -> float:
	return maxf(0.3, 1.0 + etki(ad) / 100.0)

static func etki_yazisi(e: Dictionary) -> String:
	if e.is_empty():
		return "Değişiklik yok"
	var p: Array[String] = []
	for ad in e:
		p.append({"vergi": "vergi %%%+d", "maas": "maaşlar %%%+d", "imtiyaz": "imtiyaz geliri %%%+d", "isletme": "işletme kârı %%%+d",
			"ordu": "ordu sınırı %+d", "moral": "moral %+d", "destek": "halk desteği günde %+d", "halk": "halk %+d", "soylu": "soylular %+d",
			"isci": "işçiler %+d", "guvenlik": "güvenlik %+d", "ikna": "lord ikna şansı %+d puan", "lord_asker": "lord başına asker %+d", "mesruiyet": "meşruiyet hedefi %+d"}[ad] % int(e[ad]))
	return ", ".join(p)

static func baskent_mi(y: Dictionary) -> bool:
	return kral() and not Kampanya.taht.is_empty() and String(durum()["baskent"]) == y.get("ad", "?") and y.get("krallik", -1) == Kampanya.OYUNCU_K

# ---------------------------------------------------------------- kuruluş, başkent, taç

## Başkent olabilecek yerler: kendi şehirlerin; yoksa kalelerin; o da yoksa köylerin.
static func baskent_adaylari() -> Array:
	var benim: Array = Kampanya.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["krallik"] == Kampanya.OYUNCU_K)
	for tur in ["sehir", "kale", "koy"]:
		var l := benim.filter(func(y): return y["tur"] == tur)
		if not l.is_empty():
			return l
	return []

static func ad_temizle(ad: String) -> String:
	var t := ""
	for c in ad.strip_edges():
		if c.unicode_at(0) >= 32 and c not in ["[", "]", "%", "\\"]:
			t += c
	return t.left(28).strip_edges()

static func kur(ad: String, baskent: String, bicim: String) -> String:
	var K := Kampanya
	var d := durum()
	if not kral():
		return "Önce kendi krallığını ilan etmelisin."
	if d["kuruldu"]:
		return "Tahtın zaten kurulu."
	if ad_temizle(ad).length() < 3:
		return "Krallığına en az üç harfli bir ad ver."
	if not BICIMLER.has(bicim):
		return "Bir yönetim biçimi seç."
	if not baskent_adaylari().any(func(y): return y["ad"] == baskent):
		return "Başkentini kendi topraklarından seç."
	K.oyuncu_krallik_adi = ad_temizle(ad)
	d["baskent"] = baskent
	d["bicim"] = bicim
	d["bicim_gun"] = K.gun()
	d["kuruldu"] = true
	d["secim"] = K.gun() + SECIM_ARA if bicim in SECIMLI else 0
	K.haber("Gün %d: %s kuruldu. Başkent %s, yönetim: %s." % [K.gun(), K.oyuncu_krallik_adi, baskent, BICIMLER[bicim]["ad"].to_lower()])
	return ""

static func bicim_engeli() -> String:
	var d := durum()
	if not kral() or not d["kuruldu"]:
		return "Önce tahtını kur."
	if not Kampanya.isyanci().is_empty():
		return "Taht mücadelesi sürerken yönetim değişmez."
	var kalan := int(d["bicim_gun"]) + BICIM_ARA - Kampanya.gun()
	if kalan > 0:
		return "Yönetim %d gün sonra yeniden değişebilir." % kalan
	return "Bunun için halk desteği en az 40 olmalı." if Kampanya.destek < 40 else ""

static func bicim_degistir(b: String) -> String:
	var K := Kampanya
	var d := durum()
	if bicim_engeli() != "":
		return bicim_engeli()
	if not BICIMLER.has(b) or b == d["bicim"]:
		return "Bu yönetim zaten sürüyor."
	d["bicim"] = b
	d["bicim_gun"] = K.gun()
	d["mesruiyet"] = maxf(0.0, float(d["mesruiyet"]) - 15.0)
	K.destek = maxi(0, K.destek - 10)
	d["secim"] = K.gun() + SECIM_ARA if b in SECIMLI else 0
	d["vaat"] = 0
	d["vekil"] = ""
	d["zafer"] = 0
	K.haber("Gün %d: Yönetim değişti: %s. Eski düzene alışanlar homurdanıyor." % [K.gun(), BICIMLER[b]["ad"].to_lower()])
	return ""

static func baskent_tasi(ad: String) -> String:
	var K := Kampanya
	var d := durum()
	if not kral() or not d["kuruldu"]:
		return "Önce tahtını kur."
	if ad == d["baskent"] or not baskent_adaylari().any(func(y): return y["ad"] == ad):
		return "Başkent buraya taşınamaz."
	if K.altin < TASIMA_BEDELI:
		return "%d altın gerekli." % TASIMA_BEDELI
	K.Maliye.isle("sehir", -TASIMA_BEDELI)
	d["baskent"] = ad
	d["mesruiyet"] = maxf(0.0, float(d["mesruiyet"]) - 8.0)
	K.haber("Gün %d: Başkent %s şehrine taşındı. Arşiv arabaları üç gün yolda kaldı." % [K.gun(), ad] if K.yerlesim_bul(ad)["tur"] == "sehir" else "Gün %d: Başkent artık %s." % [K.gun(), ad])
	return ""

static func tac_engeli() -> String:
	var K := Kampanya
	var d := durum()
	if not kral() or not d["kuruldu"]:
		return "Önce tahtını kur."
	var muhur: bool = d["bicim"] == "cumhuriyet"
	if String(d["baskent"]) == "":
		return "Önce bir başkentin olmalı. Kendine ait bir yer edin."
	if int(d["tac"]) > 0:
		return "Mührü zaten kuşandın." if muhur else "Tacını zaten giydin."
	if not K.isyanci().is_empty():
		return "Taht mücadelesi sürerken tören yapılmaz."
	var b: Dictionary = K.yerlesim_bul(d["baskent"])
	if b.is_empty() or (b["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) > 8.0:
		return ("Mühür başkentte kuşanılır" if muhur else "Taç başkentte giyilir") + ". %s yanına git." % d["baskent"]
	if K.altin < TAC_BEDELI:
		return "Tören için %d altın gerekli." % TAC_BEDELI
	return ""

static func tac_giy() -> String:
	var K := Kampanya
	var h := tac_engeli()
	if h != "":
		return h
	var d := durum()
	K.Maliye.isle("sehir", -TAC_BEDELI)
	d["tac"] = K.gun()
	d["mesruiyet"] = minf(100.0, float(d["mesruiyet"]) + 25.0)
	K.destek = mini(100, K.destek + 10)
	K.moral = minf(100.0, K.moral + 10.0)
	K.un += 20
	for k in K.KRALLIKLAR.size():
		if K.yasiyor(k) and not K.oyuncuya_dusman(k):
			K.iliski_degistir(k, 3)
	K.haber("Gün %d: %s, %s adına %s. Çanlar akşama kadar susmadı." % [K.gun(), K.oyuncu_adi, K.oyuncu_krallik_adi, "mührü kuşandı" if d["bicim"] == "cumhuriyet" else "taç giydi"])
	return ""

# ---------------------------------------------------------------- kanunlar

## Konseyin üç üyesi bu değişikliğe ne der (halk temsilcisi, komutan, hazinedar)
static func kanun_oylari(ad: String, kademe: int) -> Array:
	var e: Dictionary = KANUNLAR[ad][1][kademe][1]
	var eski: Dictionary = KANUNLAR[ad][1][int(durum()["kanun"][ad])][1]
	var fark := func(k: String) -> float: return float(e.get(k, 0)) - float(eski.get(k, 0))
	# Üye kendi işine bakar; hükümdarın gücü onu yumuşatır. İlgisiz üye ancak sevilen hükümdara evet der.
	var taban: float = (Kampanya.destek - 50) * 0.1 + (float(durum()["mesruiyet"]) - 40.0) * 0.1
	var halk: float = taban + fark.call("halk") + fark.call("isci") * 0.5 + fark.call("destek") * 4.0
	var komutan: float = taban + fark.call("ordu") * 0.6 + fark.call("moral") + fark.call("lord_asker") + fark.call("guvenlik") * 0.5 + fark.call("soylu") * 0.3
	var hazinedar: float = taban + fark.call("vergi") * 1.2 + fark.call("imtiyaz") * 0.4 + fark.call("isletme") * 0.5
	return [halk >= _oy_esigi(ad, kademe, 0), komutan >= _oy_esigi(ad, kademe, 1), hazinedar >= _oy_esigi(ad, kademe, 2)]

## Her üyenin her kanuna karşı sabit bir çekincesi vardır (-1..5): konsey bir anda değil, kademeyle ikna olur.
static func _oy_esigi(ad: String, kademe: int, uye: int) -> float:
	return absi(hash("oy:%s:%d:%d" % [ad, kademe, uye])) % 61 / 10.0 - 1.0

## Bütün oylar: üç meclis üyesi, en az üç lord varsa lordlar da. [[ad, evet, ikna edilebilir]]
static func meclis(ad: String, kademe: int) -> Array:
	var yeni: Dictionary = KANUNLAR[ad][1][kademe][1]
	var eski: Dictionary = KANUNLAR[ad][1][int(durum()["kanun"][ad])][1]
	var fark := {}
	for k in yeni.keys() + eski.keys():
		fark[k] = float(yeni.get(k, 0)) - float(eski.get(k, 0))
	return Kampanya.Soylular.oylar(kanun_oylari(ad, kademe), fark)

static func cogunluk(ad: String, kademe: int) -> bool:
	var l := meclis(ad, kademe)
	return l.filter(func(o): return o[1]).size() * 2 > l.size()

static func kanun_engeli(ad: String, kademe: int) -> String:
	var K := Kampanya
	var d := durum()
	if not kral() or not d["kuruldu"]:
		return "Önce tahtını kur."
	if not KANUNLAR.has(ad) or kademe < 0 or kademe > 2 or int(d["kanun"][ad]) == kademe:
		return "Bu kanun zaten yürürlükte."
	if not K.isyanci().is_empty():
		return "Taht mücadelesi sürerken kanun çıkmaz."
	var kalan := int(d["kanun_gun"]) + KANUN_ARA - K.gun()
	if kalan > 0:
		return "Yeni kanun için %d gün bekle." % kalan
	# Eski düzene dönmek için çoğunluk aranmaz: kötü kanun krallığı kilitlemesin
	if d["bicim"] != "mutlak" and kademe != 1 and not cogunluk(ad, kademe):
		return "Konseyde çoğunluk yok."
	return ""

static func kanun_cikar(ad: String, kademe: int) -> String:
	var h := kanun_engeli(ad, kademe)
	if h != "":
		return h
	var K := Kampanya
	var d := durum()
	if d["bicim"] == "mutlak" and kademe != 1 and not cogunluk(ad, kademe):
		K.destek = maxi(0, K.destek - 5)  # konseye rağmen
	d["kanun"][ad] = kademe
	d["kanun_gun"] = K.gun()
	d.erase("kulis")
	K.haber("Gün %d: Yeni kanun: %s, \"%s\"." % [K.gun(), KANUNLAR[ad][0].to_lower(), KANUNLAR[ad][1][kademe][0]])
	return ""

# ---------------------------------------------------------------- seçim

const VAAT_BEDELI := 200

static func secim_kalan() -> int:
	var d := durum()
	return maxi(0, int(d["secim"]) - Kampanya.gun()) if d["bicim"] in SECIMLI and int(d["secim"]) > 0 else -1

static func secim_gucu() -> float:
	return float(durum()["mesruiyet"]) * 0.35 + Kampanya.destek * 0.45 + int(durum()["vaat"]) * 6.0

## Rakibin gücü: lordlarının sayısı, savaş ve üst üste kazandığın seçimlerle artar; seçim gününe bağlı, önceden bilinir.
static func rakip_gucu() -> float:
	var K := Kampanya
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(durum()["secim"]), K.oyuncu_krallik_adi])
	return 34.0 + r.randf_range(0.0, 14.0) + minf(24.0, int(durum().get("zafer", 0)) * 6.0) + minf(10.0, K.lordlarim().size() * 1.5) + (6.0 if K.krallik_savasta(K.OYUNCU_K) else 0.0)

static func rakip_adi() -> String:
	var l: Array = Kampanya.lordlarim()
	if l.is_empty():
		return ["Loncabaşı Harun", "Yargıç Selma", "Hatip Doruk"][absi(hash(int(durum()["secim"]))) % 3]
	return l[absi(hash(int(durum()["secim"]))) % l.size()]["ad"]

static func vaat_ver() -> String:
	var K := Kampanya
	var d := durum()
	if secim_kalan() < 0 or secim_kalan() > 20:
		return "Seçime yirmi günden çok varken kimse vaat dinlemez."
	if int(d["vaat"]) >= 5:
		return "Halk daha fazla vaade inanmıyor."
	if K.altin < VAAT_BEDELI:
		return "%d altın gerekli." % VAAT_BEDELI
	K.Maliye.isle("sehir", -VAAT_BEDELI)
	d["vaat"] = int(d["vaat"]) + 1
	return ""

static func _secim_gunu() -> void:
	var K := Kampanya
	var d := durum()
	var kalan := secim_kalan()
	if kalan < 0:
		return
	if kalan == 10:
		K.haber("Gün %d: Seçime on gün kaldı. Rakibin %s. Gücün %d, onunki %d." % [K.gun(), rakip_adi(), roundi(secim_gucu()), roundi(rakip_gucu())])
	if kalan > 0:
		return
	if secim_gucu() >= rakip_gucu():
		d["mesruiyet"] = minf(100.0, float(d["mesruiyet"]) + 10.0)
		d["vekil"] = ""
		d["zafer"] = int(d["zafer"]) + 1
		K.un += 10
		K.haber("Gün %d: Seçimi kazandın! Halk seni omuzlarda taşıdı." % K.gun())
	else:
		d["mesruiyet"] = maxf(0.0, float(d["mesruiyet"]) - 12.0)
		d["zafer"] = 0
		K.destek = mini(K.destek, maxi(26, K.destek - 8))
		d["vekil"] = rakip_adi()
		K.haber("Gün %d: Seçimi %s kazandı. %s sende, ama hazinenin anahtarı artık başvekilde: gelecek seçime kadar vergi %%15 az." % [K.gun(), d["vekil"], "Mühür" if d["bicim"] == "cumhuriyet" else "Taç"])
	d["vaat"] = 0
	d["secim"] = K.gun() + SECIM_ARA

# ---------------------------------------------------------------- gün

## Meşruiyetin yöneldiği değer ve nedenleri
static func mesruiyet_kalemleri() -> Array:
	var K := Kampanya
	var d := durum()
	var k: Array = [["Taban", 35.0], ["Mühür" if d["bicim"] == "cumhuriyet" else "Taç", 20.0 if int(d["tac"]) > 0 else 0.0], ["Başkent", 5.0 if String(d["baskent"]) != "" else -15.0],
		["Halk desteği", clampf((K.destek - 50) * 0.3, -15.0, 15.0)], ["Lordların", minf(12.0, K.lordlarim().size() * 2.0)],
		["Evlilik bağı", 6.0 if not K.es.is_empty() else 0.0], ["Kuşaklar", minf(9.0, K.soy.size() * 3.0)], ["Yönetim ve kanunlar", etki("mesruiyet")]]
	return k.filter(func(x): return x[1] != 0.0)

static func mesruiyet_hedefi() -> float:
	return clampf(mesruiyet_kalemleri().reduce(func(t, x): return t + float(x[1]), 0.0), 0.0, 100.0)

static func gunluk() -> void:
	var K := Kampanya
	if not kral():
		if not K.taht.is_empty():
			K.taht = {}  # taç düştü: yeni krallık sıfırdan kurulur
		return
	var d := durum()
	if not d["kuruldu"]:
		if K.gun() % 5 == 0:
			K.haber("Gün %d: Krallığın var, tahtın yok. Klan ekranının Krallık sayfasından başkentini ve yönetimini seç." % K.gun())
		return
	_baskent_denetle(d)
	d["mesruiyet"] = move_toward(float(d["mesruiyet"]), mesruiyet_hedefi(), 0.5)
	_secim_gunu()

static func _baskent_denetle(d: Dictionary) -> void:
	var K := Kampanya
	if String(d["baskent"]) != "":
		var y: Dictionary = K.yerlesim_bul(d["baskent"])
		if not y.is_empty() and y["krallik"] == K.OYUNCU_K:
			if y["sahip"] == "Sen":
				return
			d["baskent"] = ""  # lorda geçmiş: cezasız taşınır
	if String(d["baskent"]) != "":
		d["mesruiyet"] = maxf(0.0, float(d["mesruiyet"]) - 20.0)
		K.destek = maxi(0, K.destek - 10)
		K.haber("Gün %d: Başkentin %s düştü! Taht yurtsuz kaldı, meşruiyetin sarsıldı." % [K.gun(), d["baskent"]])
		d["baskent"] = ""
	var a := baskent_adaylari()
	if not a.is_empty():
		a.sort_custom(func(p, q): return K.refah(p) > K.refah(q))
		d["baskent"] = a[0]["ad"]
		K.haber("Gün %d: Saray halkı %s yolunu tuttu. Yeni başkent orası." % [K.gun(), a[0]["ad"]])
