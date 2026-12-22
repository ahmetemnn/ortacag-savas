extends RefCounted
## 0.87 kanun: suç, aranma, ödül avcıları, sığınak, af, kelle ilanları ve paralı asker sözleşmesi.
## Durum Kampanya.kanun içinde; bütün işlevler saf veri üzerinde çalışır, pencereler kanun_arayuz.gd'de.

const N := 8
const SUPHELI := 20.0
const ARANIYOR := 45.0
const AZILI := 75.0
const SEVIYE_ADI := ["Temiz", "Şüpheli", "Aranıyor", "Azılı"]
const SOGUMA := 0.6  # günlük; sığınakta yatana üç katı
const HARAC_ARA := 20
const AVCI_ODUL := 500
const AVCI_ARA := 7
const AVCI_OMUR := 8
const AVCI_ADI := ["Kement Sırrı", "Topal Behram", "Kara Peçeliler", "İki Kardeş", "Demir Tasma", "Kuzgun Bölüğü", "Sessiz Alacaklı", "Yetim Rüstem"]
const REIS_ADI := ["Çolak Dursun", "Kırık Hançer Vela", "Sarı Tilki", "Kör Marten", "Gece Kuşu Ilda", "Dişsiz Orhun", "Kanlı Fener", "Üç Parmak Joren", "Yalancı Papaz", "Kurt Boğan"]
const KELLE_SURE := 25
const KEFARET_SURE := 30
const KEFARET_CETE := 3
const HAYDUT_AF := 1500
const HAYDUT_ARANMA := 45.0
## Sığınak: seviye -> [ad, bedel, kasa, saklanabilecek adam, günde gelen adam]
const SIGINAK := [["", 0, 0, 0, 0], ["Kuytu çadırlar", 500, 1500, 8, 1], ["Ağaç kale", 900, 5000, 16, 2], ["Gizli hisar", 1800, 15000, 28, 3]]
const SIGINAK_UZAK := 11.0
const ADAM_BEDEL := 20
const CALINTI_PAY := 0.5
const BASKIN_SURE := 5
const SOZLESME_SURE := 30
const AZAMI_ITIBAR := 5

static func durum() -> Dictionary:
	if Kampanya.kanun.is_empty():
		var a := []
		a.resize(N)
		a.fill(HAYDUT_ARANMA if Kampanya.statu == "haydut" else 0.0)
		Kampanya.kanun = {"aranma": a, "avci": 0, "harac": {}, "rusvet": {}, "kelle": {}, "kefaret": {}, "siginak": {}, "sozlesme": {}, "itibar": 0, "bozdu": -99}
	return Kampanya.kanun

# ---------------------------------------------------------------- aranma

static func aranma(k: int) -> float:
	return float(durum()["aranma"][k]) if k >= 0 and k < N else 0.0

static func seviye(k: int) -> int:
	var a := aranma(k)
	return 3 if a >= AZILI else (2 if a >= ARANIYOR else (1 if a >= SUPHELI else 0))

## Bağlısı olmayan oyuncuyu azılı sayıldığı krallığın orduları kovalar.
static func azili(k: int) -> bool:
	return Kampanya.statu == "bagimsiz" and aranma(k) >= AZILI

static func suc(k: int, n: float, neden := "") -> void:
	if k < 0 or k >= N or not Kampanya.yasiyor(k):
		return
	var once := seviye(k)
	durum()["aranma"][k] = clampf(aranma(k) + n, 0.0, 100.0)
	if n > 0.0 and seviye(k) > once and Kampanya.statu != "haydut":
		Kampanya.haber("Gün %d: %s seni kayda geçirdi: %s.%s" % [Kampanya.gun(), Kampanya.kr(k)["ad"], SEVIYE_ADI[seviye(k)].to_lower(), " Sebep: %s." % neden if neden != "" else ""])

## Başına konan toplam ödül
static func odul() -> int:
	var t := 0.0
	for k in N:
		if Kampanya.yasiyor(k) and aranma(k) >= SUPHELI:
			t += aranma(k)
	return int(t * 10.0)

static func ceza(k: int) -> int:
	return ceili(aranma(k) * (16.0 if seviye(k) < 3 else 26.0))

static func ceza_engeli(k: int) -> String:
	var K := Kampanya
	if K.statu == "haydut":
		return "Haydut reisinin parası değil, başı istenir. Önce genel af gerekir."
	if aranma(k) < 1.0:
		return "Orada bir suçun yok."
	if K.altin < ceza(k):
		return "Yeterli altının yok (%d)." % ceza(k)
	return ""

static func ceza_ode(k: int) -> String:
	var h := ceza_engeli(k)
	if h != "":
		return h
	Kampanya.Maliye.kalem = "diger"
	Kampanya.altin -= ceza(k)
	durum()["aranma"][k] = 0.0
	if durum()["kefaret"].get("krallik", -1) == k:
		durum()["kefaret"] = {}
	Kampanya.haber("Gün %d: %s cezanı aldı ve adını listeden sildi." % [Kampanya.gun(), Kampanya.kr(k)["ad"]])
	return ""

## Surlu yerin kapısındaki nöbetçi: "" ise geçiş serbest
static func kapi_engeli(y: Dictionary) -> String:
	var K := Kampanya
	var k: int = K.yer_krallik(y)
	if y.get("tur", "koy") == "koy" or y.get("sahip") == "Sen" or k < 0 or seviye(k) < 2 or K.statu == "haydut":
		return ""
	if int(durum()["rusvet"].get(y["ad"], -9)) >= K.gun():
		return ""
	return "Kapıdaki nöbetçi yüzünü duvardaki ilanla karşılaştırıyor. %s seni arıyor." % K.kr(k)["ad"]

static func rusvet(y: Dictionary) -> int:
	return 40 + int(aranma(Kampanya.yer_krallik(y)) * 2.0)

static func rusvet_sansi() -> float:
	return clampf(0.65 + Kampanya.Beceri.ikna() / 100.0, 0.3, 0.95)

## Döner: [hata ya da sonuç metni, içeri girildi mi]
static func rusvet_ver(y: Dictionary) -> Array:
	var K := Kampanya
	if K.altin < rusvet(y):
		return ["Yeterli altının yok.", false]
	K.Maliye.kalem = "diger"
	K.altin -= rusvet(y)
	if randf() < rusvet_sansi():
		durum()["rusvet"][y["ad"]] = K.gun() + 1
		return ["Nöbetçi keseyi tarttı, sonra başka tarafa baktı. Yarına kadar rahatsın.", true]
	suc(K.yer_krallik(y), 6.0, "nöbetçiye rüşvet")
	return ["Nöbetçi parayı aldı, sonra düdüğünü çaldı. Kaçmak zorunda kaldın.", false]

# ---------------------------------------------------------------- köy ve yol

static func _yer_kral(y: Dictionary) -> int:
	return Kampanya.yer_krallik(y)

static func koy_engeli(y: Dictionary) -> String:
	var K := Kampanya
	if y["tur"] != "koy":
		return "Yalnız köyler sıkıştırılır."
	if y["sahip"] == "Sen" or K.himayede(y):
		return "Bu köy senin korumanda."
	if K.oyuncu_krallik >= 0 and K.yer_krallik(y) == K.oyuncu_krallik:
		return "Kendi ülkenin köyüne el kaldıramazsın."
	var once := int(durum()["harac"].get(y["ad"], -99))
	if K.gun() - once < HARAC_ARA:
		return "Köyde alınacak bir şey kalmadı (%d gün sonra)." % (HARAC_ARA - (K.gun() - once))
	return ""

## Bağımsız köyün arkasında saray yoktur; bedeli adının lekelenmesidir.
static func _bagimsiz_bedeli(y: Dictionary, n: int) -> void:
	if _yer_kral(y) < 0:
		Kampanya.un = maxi(0, Kampanya.un - n)

## Savaştaki ülkenin köyünden almak yağma sayılır ama aranma yarıya iner.
static func _suc_payi(y: Dictionary) -> float:
	var K := Kampanya
	var k: int = K.yer_krallik(y)
	return 0.5 if k >= 0 and (K.kisisel_dusman.has(k) or (K.oyuncu_krallik >= 0 and K.savasta(K.oyuncu_krallik, k))) else 1.0

static func milis(y: Dictionary) -> int:
	return 6 + int(Kampanya.refah(y) / 30.0)

static func harac_sansi(y: Dictionary) -> float:
	return clampf(float(Kampanya.toplam(Kampanya.oyuncu()["birlik"])) / (milis(y) * 2.0), 0.05, 0.95)

## Döner: [hata, sonuç]
static func harac_iste(y: Dictionary) -> Array:
	var h := koy_engeli(y)
	if h != "":
		return [h, ""]
	var K := Kampanya
	durum()["harac"][y["ad"]] = K.gun()
	K.KoyYasami.guven_ekle(y, -20.0)
	_bagimsiz_bedeli(y, 3)
	suc(_yer_kral(y), 9.0 * _suc_payi(y), "%s köyünden haraç" % y["ad"])
	if randf() >= harac_sansi(y):
		K.moral = maxf(0.0, K.moral - 3.0)
		return ["", "Köylüler dirgenlerini kaptı ve kapıları sürgüledi. Eli boş dönüyorsun, adamların önüne bakıyor."]
	var para := 25 + int(K.refah(y) * 0.2)
	K.Maliye.kalem = "savas"
	K.altin += para
	K.yiyecek += 12.0
	y["refah"] = maxf(50.0, K.refah(y) - 30.0)
	return ["", "Muhtar keseyi masaya bıraktı, gözünü kaldırmadı. %d altın ve 12 yiyecek aldın." % para]

static func _artik_sil() -> void:
	Kampanya.ordular = Kampanya.ordular.filter(func(o): return not o.has("soygun"))

static func _savunan(ad: String, p: Vector2, n: int, okcu: float, soygun: Dictionary) -> Dictionary:
	_artik_sil()
	var K := Kampanya
	var o: Dictionary = K._ordu("haydut", ad, -1, p, {"piyade": n - int(n * okcu), "okcu": int(n * okcu), "suvari": 0, "atli_okcu": 0})
	o["sabit"] = true
	o["soygun"] = soygun
	K.ordular.append(o)
	return o

## Yağma: önce köyün milisi dağıtılır. Döner: savunan ordu ya da {}
static func yagma_ordusu(y: Dictionary) -> Dictionary:
	if koy_engeli(y) != "":
		return {}
	durum()["harac"][y["ad"]] = Kampanya.gun()
	_bagimsiz_bedeli(y, 6)
	suc(_yer_kral(y), 12.0 * _suc_payi(y), "%s köyüne saldırı" % y["ad"])
	return _savunan(y["ad"] + " milisi", y["konum"], milis(y), 0.3, {"tur": "yagma", "yer": y["ad"], "pay": _suc_payi(y)})

const KERVAN_MAL := [["kumas", 4], ["tuz", 6], ["sarap", 4], ["demir", 4], ["baharat", 2], ["ipek", 2], ["deri", 5], ["kurk", 3]]

## Pusudayken yoldan geçen tüccar kervanı. Saatte bir denenir. Döner: kervan teklifi ya da {}
static func kervan_gecti() -> Dictionary:
	var K := Kampanya
	if not K.Kesif.pusuda() or not K.statu in ["haydut", "bagimsiz"] or int(durum().get("kervan", -99)) >= K.gun():
		return {}
	var p: Vector2 = K.oyuncu()["konum"]
	var k: int = K.bolge(p.x, p.y)
	if k < 0 or k >= N or randf() >= (0.14 if K.statu == "haydut" else 0.06):
		return {}
	durum()["kervan"] = K.gun() + (1 if K.statu == "haydut" else 4)
	var yuku := {}
	for i in 2:
		var m: Array = KERVAN_MAL[randi() % KERVAN_MAL.size()]
		yuku[m[0]] = m[1] + randi_range(0, 3)
	return {"krallik": k, "koruma": clampi(int(K.toplam(K.oyuncu()["birlik"]) * randf_range(0.4, 0.95)), 6, 45), "yuk": yuku}

static func yol_parasi(t: Dictionary) -> int:
	return 25 + int(t["koruma"]) * 2

static func yol_parasi_al(t: Dictionary) -> void:
	Kampanya.Maliye.kalem = "savas"
	Kampanya.altin += yol_parasi(t)
	suc(int(t["krallik"]), 5.0, "yol kesmek")

static func kervan_ordusu(t: Dictionary) -> Dictionary:
	suc(int(t["krallik"]), 12.0, "kervan baskını")
	var o := _savunan("Tüccar kervanı", Kampanya.oyuncu()["konum"], int(t["koruma"]), 0.4, {"tur": "kervan", "krallik": t["krallik"], "yuk": t["yuk"]})
	o["baskin"] = true  # pusuya düşmüş sayılır
	return o

static func _yuk_al(mallar: Dictionary) -> String:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var alinan: Array[String] = []
	for m in mallar:
		var n := mini(int(mallar[m]), maxi(0, (K.kapasite(o) - K.yuk_agirligi(o)) / int(K.MALLAR[m][2])))
		if n > 0:
			K.yuk(o)[m] = int(K.yuk(o).get(m, 0)) + n
			alinan.append("%d %s" % [n, String(K.MALLAR[m][0]).to_lower()])
	return ", ".join(alinan)

static func _soygun_bitti(s: Dictionary) -> void:
	var K := Kampanya
	if s["tur"] == "yagma":
		var y: Dictionary = K.yerlesim_bul(s["yer"])
		if y.is_empty():
			return
		var para := 60 + int(K.refah(y) * 0.45)
		K.Maliye.kalem = "savas"
		K.altin += para
		K.yiyecek += 30.0
		y["refah"] = maxf(50.0, K.refah(y) - 140.0)
		K.KoyYasami.guven_ekle(y, -60.0)
		suc(_yer_kral(y), 16.0 * float(s["pay"]), "%s yağması" % y["ad"])
		K.iliski_degistir(_yer_kral(y), -10)
		K.haber("Gün %d: %s yağmalandı. Ambarlardan %d altın ve 30 yiyecek çıktı." % [K.gun(), y["ad"], para])
	else:
		suc(int(s["krallik"]), 10.0, "kervan yağması")
		K.iliski_degistir(int(s["krallik"]), -5)
		var ne := _yuk_al(s["yuk"])
		K.haber("Gün %d: Kervanın yükü senin: %s." % [K.gun(), ne if ne != "" else "taşıyacak yerin olmadığı için hepsi yolda kaldı"])

# ---------------------------------------------------------------- ödül avcıları

static func avcilar() -> Dictionary:
	for o in Kampanya.ordular:
		if o.has("avci"):
			return o
	return {}

static func avci_cikar() -> Dictionary:
	var K := Kampanya
	var n := clampi(int(K.toplam(K.oyuncu()["birlik"]) * randf_range(0.8, 1.15)), 8, 70)
	var ad: String = AVCI_ADI[randi() % AVCI_ADI.size()]
	var o: Dictionary = K._ordu("haydut", ad + " · ödül avcısı", -1, K._bos_kara(K.oyuncu()["konum"], 24.0), {"piyade": n - int(n * 0.3) - int(n * 0.3), "okcu": int(n * 0.3), "suvari": int(n * 0.3), "atli_okcu": 0})
	o["avci"] = K.gun() + AVCI_OMUR
	K.ordular.append(o)
	durum()["avci"] = K.gun()
	K.haber("Gün %d: %s başındaki %d altın için peşine düştü." % [K.gun(), ad, odul()])
	return o

static func _avci_gunu() -> void:
	var K := Kampanya
	var o := avcilar()
	if not o.is_empty():
		if K.gun() > int(o["avci"]) or odul() < AVCI_ODUL / 2:
			K.ordular.erase(o)
			K.haber("Gün %d: Ödül avcıları izini kaybetti." % K.gun())
		return
	if odul() >= AVCI_ODUL and K.gun() - int(durum()["avci"]) >= AVCI_ARA and randf() < 0.2:
		avci_cikar()

## Yenilgi metnine eklenir. Avcıya yenilen cezasını çeker: aranma düşer.
static func yenildin(d: Dictionary) -> String:
	if not d.has("avci"):
		return ""
	for k in N:
		durum()["aranma"][k] = aranma(k) * 0.4
	Kampanya.ordular.erase(d)
	Kampanya.saat_ekle(48.0)
	return "\nAvcılar seni zincire vurup ödüllerini aldı. İki gün zindanda yattın; suçlarının çoğu silindi."

# ---------------------------------------------------------------- kelle ilanı

static func kelle_ilani(y: Dictionary) -> Dictionary:
	var K := Kampanya
	var k: int = K.yer_krallik(y)
	if y["tur"] != "sehir" or k < 0 or k >= N or K.statu == "haydut":
		return {}
	var donem: int = K.gun() / 12
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s/kelle/%d" % [y["ad"], donem])
	if r.randf() > 0.55 or durum().get("kelle_son", "") == "%s/%d" % [y["ad"], donem]:
		return {}
	var n := r.randi_range(10, 18) + mini(26, K.gun() / 12)
	return {"ad": REIS_ADI[r.randi() % REIS_ADI.size()], "sayi": n, "odul": 120 + n * 14, "krallik": k, "yer": y["ad"], "anahtar": "%s/%d" % [y["ad"], donem]}

static func kelle_al(y: Dictionary) -> String:
	var K := Kampanya
	var t := kelle_ilani(y)
	if t.is_empty():
		return "İlan kalkmış."
	if not durum()["kelle"].is_empty():
		return "Peşinde olduğun biri zaten var."
	var p: Vector2 = K._bos_kara(y["konum"], 32.0)
	var n := int(t["sayi"])
	var o: Dictionary = K._ordu("haydut", t["ad"], -1, p, {"piyade": n - int(n * 0.35), "okcu": int(n * 0.35), "suvari": 0, "atli_okcu": 0})
	o["kelle"] = true
	o["sabit"] = true
	K.ordular.append(o)
	durum()["kelle_son"] = t["anahtar"]
	durum()["kelle"] = {"ad": t["ad"], "id": o["id"], "odul": t["odul"], "krallik": t["krallik"], "bitis": K.gun() + KELLE_SURE}
	return ""

static func _kelle_gunu() -> void:
	var K := Kampanya
	var t: Dictionary = durum()["kelle"]
	if t.is_empty():
		return
	var o: Dictionary = K.ordu_bul(int(t["id"]))
	if o.is_empty() or K.gun() > int(t["bitis"]):
		K.ordular.erase(o)
		durum()["kelle"] = {}
		K.haber("Gün %d: %s izini kaybettirdi, ilan duvardan indi." % [K.gun(), t["ad"]])

# ---------------------------------------------------------------- af

static func af_bedeli() -> int:
	return HAYDUT_AF + odul() / 4

## Haydut reisi bir saraydan genel af alır ve bağımsız olur.
static func genel_af(k: int) -> String:
	var K := Kampanya
	if K.statu != "haydut":
		return "Genel affa ihtiyacın yok."
	if not K.yasiyor(k) or k >= N:
		return "Böyle bir saray yok."
	if K.altin < af_bedeli():
		return "Kan parası %d altın." % af_bedeli()
	K.Maliye.kalem = "diger"
	K.altin -= af_bedeli()
	for i in N:
		durum()["aranma"][i] = 0.0 if i == k else minf(aranma(i), ARANIYOR - 5.0)
	K.statu = "bagimsiz"
	K.kisisel_dusman.erase(k)
	K.iliski[k] = maxi(int(K.iliski[k]), 0)
	K.haber("Gün %d: %s kan parasını aldı ve affını ilan etti. Artık haydut değilsin." % [K.gun(), K.kr(k)["ad"]])
	return ""

static func kefaret_engeli(k: int) -> String:
	if Kampanya.statu == "haydut":
		return "Haydut reisine iş verilmez."
	if seviye(k) < 1:
		return "Orada aranmıyorsun."
	return "Zaten bir kefaretin var." if not durum()["kefaret"].is_empty() else ""

static func kefaret_al(k: int) -> String:
	var h := kefaret_engeli(k)
	if h == "":
		durum()["kefaret"] = {"krallik": k, "kalan": KEFARET_CETE, "bitis": Kampanya.gun() + KEFARET_SURE, "puan": aranma(k)}
	return h

static func _kefaret_gunu() -> void:
	var f: Dictionary = durum()["kefaret"]
	if not f.is_empty() and Kampanya.gun() > int(f["bitis"]):
		durum()["kefaret"] = {}
		suc(int(f["krallik"]), 8.0, "tutulmayan kefaret")
		Kampanya.haber("Gün %d: Kefaretini zamanında tamamlayamadın." % Kampanya.gun())

## Dibe vuran haydut reisine kamptakiler katılır: parasız ve adamsız kalan oyun çıkmaza girmesin.
const YANDAS_ARA := 10
const YANDAS_ALT := 12

static func yandas_engeli() -> String:
	var K := Kampanya
	if K.statu != "haydut":
		return "Kamptakiler yalnız kendilerinden olana katılır."
	if K.toplam(K.oyuncu()["birlik"]) >= YANDAS_ALT:
		return "Adamın var. Ateş başındakiler kalabalık çete sevmez."
	var kalan := int(durum().get("yandas", -99)) + YANDAS_ARA - K.gun()
	return "Gelecek olan geldi. %d gün sonra yine sor." % kalan if kalan > 0 else ""

static func yandas_al() -> String:
	var h := yandas_engeli()
	if h == "":
		durum()["yandas"] = Kampanya.gun()
		Kampanya.asker_ekle(Kampanya.oyuncu(), "piyade", 5)
		Kampanya.asker_ekle(Kampanya.oyuncu(), "okcu", 2)
		Kampanya.yiyecek += 10.0  # kendi azıklarını getirirler
		Kampanya.moral = maxf(Kampanya.moral, 45.0)
	return h

# ---------------------------------------------------------------- sığınak

static func siginak() -> Dictionary:
	return durum()["siginak"]

static func siginak_engeli() -> String:
	var K := Kampanya
	if not siginak().is_empty():
		return "Zaten bir sığınağın var."
	if not K.statu in ["haydut", "bagimsiz"]:
		return "Bir krallığa bağlıyken gizli yuva kuramazsın."
	var p: Vector2 = K.oyuncu()["konum"]
	if not K.biyom(p.x, p.y) in ["orman", "dag", "kar", "volkan"]:
		return "Ormanlık ya da dağlık bir yere gel."
	for y in K.yerlesimler:
		if (y["konum"] as Vector2).distance_to(p) < SIGINAK_UZAK:
			return "%s çok yakın, duman görünür." % y["ad"]
	if K.altin < int(SIGINAK[1][1]):
		return "Yeterli altının yok (%d)." % int(SIGINAK[1][1])
	return ""

static func siginak_kur() -> String:
	var h := siginak_engeli()
	if h != "":
		return h
	Kampanya.Maliye.kalem = "sehir"
	Kampanya.altin -= int(SIGINAK[1][1])
	durum()["siginak"] = {"konum": Kampanya.oyuncu()["konum"], "seviye": 1, "kasa": 0, "adam": 2, "gun": Kampanya.gun(), "baskin": 0}
	Kampanya.haber("Gün %d: Kimsenin bilmediği bir yerde ateş yaktın. Artık bir sığınağın var." % Kampanya.gun())
	return ""

static func siginakta() -> bool:
	return not siginak().is_empty() and (siginak()["konum"] as Vector2).distance_to(Kampanya.oyuncu()["konum"]) < 5.0

static func siginak_buyut() -> String:
	var s := siginak()
	if int(s["seviye"]) >= SIGINAK.size() - 1:
		return "Daha fazla büyüyemez."
	var b := int(SIGINAK[int(s["seviye"]) + 1][1])
	if Kampanya.altin < b:
		return "Yeterli altının yok (%d)." % b
	Kampanya.Maliye.kalem = "sehir"
	Kampanya.altin -= b
	s["seviye"] = int(s["seviye"]) + 1
	return ""

## n > 0 yatırır, n < 0 çeker.
static func kasa(n: int) -> String:
	var s := siginak()
	n = clampi(n, -int(s["kasa"]), mini(Kampanya.altin, int(SIGINAK[int(s["seviye"])][2]) - int(s["kasa"])))
	if n == 0:
		return "Aktarılacak altın yok."
	Kampanya.Maliye.kalem = "kasa"
	Kampanya.altin -= n
	s["kasa"] = int(s["kasa"]) + n
	return ""

static func adam_al(n: int) -> String:
	var K := Kampanya
	var s := siginak()
	n = mini(n, mini(int(s["adam"]), K.ordu_siniri() - K.toplam(K.oyuncu()["birlik"])))
	if n <= 0:
		return "Alınacak adam yok ya da ordun dolu."
	n = mini(n, K.altin / ADAM_BEDEL)
	if n <= 0:
		return "Yeterli altının yok."
	K.Maliye.kalem = "asker"
	K.altin -= n * ADAM_BEDEL
	s["adam"] = int(s["adam"]) - n
	K.asker_ekle(K.oyuncu(), "piyade", n - n / 3)
	K.asker_ekle(K.oyuncu(), "okcu", n / 3)
	return ""

## Sığınaktaki aracı: pazara giremeyenin malını yarı fiyatına alır. Nakliye emaneti satılmaz.
static func calinti_degeri() -> int:
	var K := Kampanya
	var t := 0
	for m in K.yuk(K.oyuncu()):
		t += K.Ikmal.serbest(K.oyuncu(), m) * int(K.MALLAR[m][1])
	return int(t * CALINTI_PAY)

static func calinti_sat() -> String:
	var K := Kampanya
	var f := calinti_degeri()
	if f <= 0:
		return "Satacak malın yok."
	var yk: Dictionary = K.yuk(K.oyuncu())
	for m in yk.keys():
		yk[m] = int(yk[m]) - K.Ikmal.serbest(K.oyuncu(), m)
		if int(yk[m]) <= 0:
			yk.erase(m)
	K.Maliye.kalem = "ticaret"
	K.altin += f
	return ""

static func _baskin_ordusu() -> Dictionary:
	for o in Kampanya.ordular:
		if o.has("siginak_baskini"):
			return o
	return {}

static func baskin_baslat() -> void:
	var K := Kampanya
	var s := siginak()
	s["baskin"] = K.gun() + BASKIN_SURE
	var n := clampi(12 + int(s["seviye"]) * 6 + K.gun() / 20, 14, 60)
	var o: Dictionary = K._ordu("haydut", "Kır bekçileri", -1, K._bos_kara(s["konum"], 6.0), {"piyade": n - int(n * 0.35), "okcu": int(n * 0.35), "suvari": 0, "atli_okcu": 0})
	o["sabit"] = true
	o["siginak_baskini"] = true
	K.ordular.append(o)
	K.haber("Gün %d: Kır bekçileri sığınağını buldu! %d gün içinde dağıtmazsan yakacaklar." % [K.gun(), BASKIN_SURE])

static func _siginak_gunu() -> void:
	var K := Kampanya
	var s := siginak()
	if s.is_empty():
		return
	var sv: Array = SIGINAK[int(s["seviye"])]
	if int(s["baskin"]) > 0:
		var o := _baskin_ordusu()
		if o.is_empty():
			s["baskin"] = 0
		elif K.gun() > int(s["baskin"]):
			K.ordular.erase(o)
			s["baskin"] = 0
			s["seviye"] = int(s["seviye"]) - 1
			s["kasa"] = mini(int(s["kasa"]) / 2, int(SIGINAK[int(s["seviye"])][2]))
			s["adam"] = 0
			if int(s["seviye"]) <= 0:
				durum()["siginak"] = {}
				K.haber("Gün %d: Sığınağın yakıldı, kasan bulundu. Geriye kül kaldı." % K.gun())
			else:
				K.haber("Gün %d: Bekçiler sığınağının bir bölümünü yaktı, kasanın yarısını aldı." % K.gun())
		return
	s["adam"] = mini(int(sv[3]), int(s["adam"]) + int(sv[4]))
	var en := 0.0
	for k in N:
		en = maxf(en, aranma(k))
	if en >= ARANIYOR and K.gun() - int(s["gun"]) > 12 and randf() < 0.015 * en / 50.0:
		baskin_baslat()

# ---------------------------------------------------------------- paralı askerlik

static func ucret_carpani() -> float:
	return 1.0 + 0.1 * int(durum()["itibar"])

static func pesinat() -> int:
	return 100 + 60 * int(durum()["itibar"])

static func sozlesme() -> Dictionary:
	if Kampanya.statu != "parali":
		return {}
	var s: Dictionary = durum()["sozlesme"]
	if s.is_empty() or int(s["krallik"]) != Kampanya.oyuncu_krallik:  # eski kayıttan süren sözleşme
		durum()["sozlesme"] = {"krallik": Kampanya.oyuncu_krallik, "bitis": Kampanya.gun() + SOZLESME_SURE, "zafer": 0, "pesin": 0, "serbest": true}
	return durum()["sozlesme"]

static func parali_engeli(k: int) -> String:
	if seviye(k) >= 1:
		return "Orada aranıyorsun. Önce cezanı öde ya da kefaretini tamamla."
	var kalan := 15 - (Kampanya.gun() - int(durum()["bozdu"]))
	return "Sözleşme bozdun, %d gün kimse seninle anlaşmaz." % kalan if kalan > 0 else ""

static func parali_basladi(k: int) -> void:
	Kampanya.Maliye.kalem = "sozlesme"
	Kampanya.altin += pesinat()
	durum()["sozlesme"] = {"krallik": k, "bitis": Kampanya.gun() + SOZLESME_SURE, "zafer": 0, "pesin": pesinat(), "serbest": false}

## Süre dolmadan ayrılan peşinatı geri verir, adı çıkar.
static func parali_ayrildi() -> void:
	var s := sozlesme()
	if s.is_empty():
		return
	if Kampanya.gun() < int(s["bitis"]) and not s.get("serbest", false):  # ilk süresini dolduran cezasız ayrılır
		Kampanya.Maliye.kalem = "sozlesme"
		Kampanya.altin = maxi(0, Kampanya.altin - int(s["pesin"]))
		Kampanya.iliski_degistir(int(s["krallik"]), -12)
		durum()["itibar"] = maxi(0, int(durum()["itibar"]) - 1)
		durum()["bozdu"] = Kampanya.gun()
	durum()["sozlesme"] = {}

static func sozlesme_primi(s: Dictionary) -> int:
	return 0 if int(s["zafer"]) == 0 else 200 + 80 * mini(8, int(s["zafer"]))

static func _sozlesme_gunu() -> void:
	var K := Kampanya
	var s := sozlesme()
	if s.is_empty():
		durum()["sozlesme"] = {}
		return
	if K.gun() < int(s["bitis"]):
		return
	var prim := sozlesme_primi(s)
	K.Maliye.kalem = "sozlesme"
	K.altin += prim
	if prim > 0:
		durum()["itibar"] = mini(AZAMI_ITIBAR, int(durum()["itibar"]) + 1)
		K.iliski_degistir(int(s["krallik"]), 8)
		K.haber("Gün %d: Sözleşme süren doldu. %d zafer için %d altın prim aldın, bölüğünün adı yayılıyor. Sözleşme yenilendi." % [K.gun(), int(s["zafer"]), prim])
	else:
		K.haber("Gün %d: Sözleşme süren doldu ama gösterecek zaferin yok. Prim alamadın, sözleşme yenilendi." % K.gun())
	durum()["sozlesme"] = {"krallik": s["krallik"], "bitis": K.gun() + SOZLESME_SURE, "zafer": 0, "pesin": 0, "serbest": true}

# ---------------------------------------------------------------- olaylar

## Oyuncunun her zaferinde. true: bu ordu olağan haydut sayılmaz, bölge ilişkisi artmaz.
static func yendin(d: Dictionary) -> bool:
	var K := Kampanya
	if d.has("soygun"):
		_soygun_bitti(d["soygun"])
		return true
	if d.has("avci"):
		K.un += 3
		K.haber("Gün %d: Ödül avcılarını dağıttın. Bir süre kimse peşine düşmeye cesaret edemez." % K.gun())
		return true
	if d.has("siginak_baskini"):
		if not siginak().is_empty():
			siginak()["baskin"] = 0
		K.haber("Gün %d: Kır bekçileri kaçtı, sığınağın yerini gören kalmadı." % K.gun())
		return true
	if d.has("kelle") and int(durum()["kelle"].get("id", -1)) == int(d["id"]):
		var t: Dictionary = durum()["kelle"]
		durum()["kelle"] = {}
		K.Maliye.kalem = "sozlesme"
		K.altin += int(t["odul"])
		K.un += 4
		K.iliski_degistir(int(t["krallik"]), 4)
		suc(int(t["krallik"]), -15.0)
		K.haber("Gün %d: %s yakalandı. %s ödülünü ödedi: %d altın." % [K.gun(), t["ad"], K.kr(t["krallik"])["ad"], int(t["odul"])])
	var f: Dictionary = durum()["kefaret"]
	if d["tur"] == "haydut" and not f.is_empty():
		f["kalan"] = int(f["kalan"]) - 1
		if int(f["kalan"]) <= 0:
			# Yalnız kefaret alındığındaki suç silinir; sonradan işlenen kalır
			durum()["aranma"][int(f["krallik"])] = maxf(0.0, aranma(int(f["krallik"])) - float(f["puan"]))
			durum()["kefaret"] = {}
			K.haber("Gün %d: Kefaretini tamamladın. %s eski suçlarını listeden sildi." % [K.gun(), K.kr(f["krallik"])["ad"]])
	var s := sozlesme()
	if not s.is_empty() and int(d.get("krallik", -1)) >= 0 and K.savasta(K.oyuncu_krallik, int(d["krallik"])):
		s["zafer"] = int(s["zafer"]) + 1
	return false

## Paralı askerin aldığı kale ya da şehir iki zafer sayılır.
static func fethetti() -> void:
	var s := sozlesme()
	if not s.is_empty():
		s["zafer"] = int(s["zafer"]) + 2

## Kaçılan ya da kaybedilen soygunda savunanlar haritada kalmaz.
static func dagit(d: Dictionary) -> void:
	if d.has("soygun"):
		Kampanya.ordular.erase(d)

static func gunluk() -> void:
	var K := Kampanya
	var d := durum()
	_artik_sil()
	for k in N:
		if float(d["aranma"][k]) > 0.0:
			var taban := HAYDUT_ARANMA if K.statu == "haydut" else 0.0
			if float(d["aranma"][k]) > taban:
				d["aranma"][k] = maxf(taban, float(d["aranma"][k]) - SOGUMA * (3.0 if siginakta() else 1.0))
	for a in d["harac"].keys():
		if K.gun() - int(d["harac"][a]) > HARAC_ARA:
			d["harac"].erase(a)
	for a in d["rusvet"].keys():
		if int(d["rusvet"][a]) < K.gun():
			d["rusvet"].erase(a)
	_avci_gunu()
	_kelle_gunu()
	_kefaret_gunu()
	_siginak_gunu()
	_sozlesme_gunu()
	if K.statu == "bagimsiz" and range(N).filter(func(k): return K.yasiyor(k) and aranma(k) >= AZILI).size() >= 3:
		K.statu = "haydut"
		d["kefaret"] = {}
		K.haber("Gün %d: Üç saray birden seni kanun dışı ilan etti. Artık bütün krallıklar düşmanın, eşkıyalar dostun. Genel af alana kadar böyle kalacak." % K.gun())

# ---------------------------------------------------------------- kayıt

static func _t(v, en_az: int, en_cok: int, yoksa: int) -> int:
	return clampi(int(v), en_az, en_cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty() or not v.get("aranma") is Array or v["aranma"].size() != N:
		return {}
	var K := Kampanya
	var g: int = K.gun()
	var d := {"aranma": [], "avci": _t(v.get("avci"), 0, g, 0), "harac": {}, "rusvet": {}, "kelle": {}, "kefaret": {}, "siginak": {}, "sozlesme": {},
		"itibar": _t(v.get("itibar"), 0, AZAMI_ITIBAR, 0), "bozdu": _t(v.get("bozdu"), -99, g, -99)}
	for x in v["aranma"]:
		d["aranma"].append(clampf(float(x), 0.0, 100.0) if (x is float or x is int) and is_finite(float(x)) else 0.0)
	if v.has("kervan"):
		d["kervan"] = _t(v["kervan"], -99, g + 5, -99)
	if v.has("yandas"):
		d["yandas"] = _t(v["yandas"], -99, g, -99)
	if v.get("kelle_son") is String:
		d["kelle_son"] = v["kelle_son"]
	for a in ["harac", "rusvet"]:
		if v.get(a) is Dictionary:
			for ad in v[a]:
				if ad is String and v[a][ad] is int:
					d[a][ad] = clampi(v[a][ad], -99, g + 2)
	var t = v.get("kelle")
	if t is Dictionary and t.get("ad") is String and t.get("id") is int and t.get("krallik") is int and t["krallik"] >= 0 and t["krallik"] < N:
		d["kelle"] = {"ad": t["ad"], "id": t["id"], "odul": _t(t.get("odul"), 0, 2000, 100), "krallik": t["krallik"], "bitis": _t(t.get("bitis"), 0, g + KELLE_SURE, g)}
	var f = v.get("kefaret")
	if f is Dictionary and f.get("krallik") is int and f["krallik"] >= 0 and f["krallik"] < N:
		d["kefaret"] = {"krallik": f["krallik"], "kalan": _t(f.get("kalan"), 1, KEFARET_CETE, KEFARET_CETE), "bitis": _t(f.get("bitis"), 0, g + KEFARET_SURE, g), "puan": float(_t(f.get("puan"), 0, 100, 100))}
	var s = v.get("siginak")
	if s is Dictionary and s.get("konum") is Vector2 and (s["konum"] as Vector2).is_finite():
		var sv := _t(s.get("seviye"), 1, SIGINAK.size() - 1, 1)
		d["siginak"] = {"konum": s["konum"], "seviye": sv, "kasa": _t(s.get("kasa"), 0, int(SIGINAK[sv][2]), 0), "adam": _t(s.get("adam"), 0, int(SIGINAK[sv][3]), 0),
			"gun": _t(s.get("gun"), 0, g, g), "baskin": _t(s.get("baskin"), 0, g + BASKIN_SURE, 0)}
	var z = v.get("sozlesme")
	if z is Dictionary and z.get("krallik") is int:
		d["sozlesme"] = {"krallik": z["krallik"], "bitis": _t(z.get("bitis"), 0, g + SOZLESME_SURE, g), "zafer": _t(z.get("zafer"), 0, 999, 0), "pesin": _t(z.get("pesin"), 0, 1000, 0), "serbest": z.get("serbest") is bool and z["serbest"]}
	return d
