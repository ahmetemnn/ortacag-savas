extends RefCounted
## 0.58 yoldaşlar: 25 kişi, on görev, sadakat ve iki bölümlük öykü.
## Yoldaş kaydı Kampanya.yoldaslar içinde: {ad, beceri, sadakat, gorev, bolum, gun, yemin}. Eski kayıttaki
## {ad, beceri} ve kurtarılan kardeş gibi listede olmayan kişiler de çalışır; onların öyküsü yoktur.

const Oykuler := preload("res://kod/kampanya/yoldas_oykuleri.gd")

## görev -> [ad, etki tarifi, tam beceride etki]
const GOREVLER := {
	"maresal": ["Mareşal", "ordu sınırı +%d", 12.0],
	"kaptan": ["Kaptan", "piyade gücü +%%%d", 12.0],
	"suvari": ["Süvaribaşı", "atlı gücü +%%%d", 12.0],
	"okcu": ["Okçubaşı", "okçu gücü +%%%d", 12.0],
	"hekim": ["Hekim", "yaralılar %%%d hızlı iyileşir", 60.0],
	"muhendis": ["Mühendis", "sur üstünlüğü −%%%d", 30.0],
	"izci": ["İzci", "görüş +%%%d", 30.0],
	"levazim": ["Levazımcı", "yiyecek gideri −%%%d", 20.0],
	"hazinedar": ["Hazinedar", "günlük gelir +%%%d", 15.0],
	"elci": ["Elçi", "fidye ve ikna şansı +%%%d", 15.0],
}
## ad -> [kültür, asıl görev, sevdiği, sevmediği]
const KISILER := {
	"Arven Kılıçdeler": [0, "maresal", "fetih", "yenilgi"], "Doruk Taşyürek": [1, "kaptan", "zafer", "fidye"],
	"Mira Ok-gözü": [4, "okcu", "kesif", "fetih"], "Bastian Kara": [6, "muhendis", "fetih", "merhamet"],
	"Yaren Rüzgâr": [3, "suvari", "kesif", "yenilgi"], "Hakon Demirkol": [5, "kaptan", "ziyafet", "maassiz"],
	"Selin Ayaz": [1, "izci", "kesif", "ziyafet"], "Tarık Sancakçı": [2, "maresal", "zafer", "yenilgi"],
	"Elif Gökbörü": [3, "izci", "merhamet", "fidye"], "Corvin Gri": [7, "hazinedar", "kazanc", "ziyafet"],
	"Asena Kurtgözü": [3, "suvari", "zafer", "merhamet"], "Ulric Ağır": [6, "muhendis", "ziyafet", "aclik"],
	"Nehir Sessiz": [4, "hekim", "merhamet", "fetih"], "Baran Yıldırım": [2, "suvari", "zafer", "maassiz"],
	"Lysa Dikendil": [7, "elci", "kazanc", "yorgun"], "Kaan Atabey": [3, "maresal", "fetih", "fidye"],
	"Ivo Usta": [5, "muhendis", "kesif", "aclik"], "Zeynep Çelikkol": [0, "kaptan", "merhamet", "fidye"],
	"Rauf Kervancı": [2, "levazim", "kazanc", "merhamet"], "Ingrid Köpük": [5, "levazim", "ziyafet", "aclik"],
	"Teoman Yayan": [4, "okcu", "zafer", "yenilgi"], "Livia Mürekkep": [7, "elci", "merhamet", "fetih"],
	"Orsolya Kül": [6, "hekim", "kesif", "maassiz"], "Berk Tuzcu": [1, "hazinedar", "kazanc", "merhamet"],
	"Defne Aksöz": [0, "elci", "merhamet", "fidye"],
}
const OLAY_ADI := {"zafer": "zafer", "fetih": "fetih", "merhamet": "merhamet", "kazanc": "kazanç", "kesif": "keşif", "ziyafet": "zengin sofra",
	"yenilgi": "yenilgi", "fidye": "esir satmak", "yorgun": "bitkin yürüyüş", "maassiz": "eksik maaş", "aclik": "açlık"}
## Herkesin gönlünü etkileyen olaylar; kişisel sevgi ve nefret bunun üstüne eklenir.
const GENEL := {"zafer": 1.0, "yenilgi": -3.0, "aclik": -4.0, "maassiz": -3.0}
const SEVGI := 3.0
const NEFRET := -4.0
const BASLANGIC := 50.0
const YEMIN := 80.0
const AYRILIK := 10.0
const OYKU_SADAKAT := [40.0, 55.0]
const OYKU_GUN := [6, 14]
const DONUS_GUN := 40
const GOREV_ARA := 3  # görev değişimi arası gün
const ASIL_BECERI := 1.0
const YABANCI_BECERI := 0.5

static func adlar() -> Array:
	return KISILER.keys()

static func azami() -> int:
	return clampi(4 + Kampanya.un / 60, 4, GOREVLER.size())

static func fiyat(ad: String) -> int:
	return 300 + 50 * (hash(ad) % 5)

## Ordunda ya da lord değil: tavernada görülebilir.
static func bosta(ad: String) -> bool:
	return bul(ad).is_empty() and not Kampanya.icsavas.get("surgun", []).any(func(s): return s["ad"] == ad) and not Kampanya.ordular.any(func(o): return o["ad"] == ad)

static func _ayrilanlar() -> Dictionary:
	var d: Dictionary = Kampanya.Kesif.durum()
	if not d.get("ayrilan") is Dictionary:
		d["ayrilan"] = {}
	return d["ayrilan"]

static func yeni_ayrildi(ad: String) -> bool:
	return Kampanya.gun() - int(_ayrilanlar().get(ad, [-999])[0]) < DONUS_GUN

## Ayrılan kişi hatırlanır: dönerse öyküsü kaldığı yerdedir ve sana daha soğuktur.
static func ayril(x: Dictionary) -> void:
	_ayrilanlar()[x["ad"]] = [Kampanya.gun(), int(x.get("bolum", 0)), float(x["beceri"])]
	Kampanya.yoldaslar.erase(x)

static func yeni(ad: String, beceri: float) -> Dictionary:
	var x := {"ad": ad, "beceri": beceri, "sadakat": BASLANGIC, "gorev": "", "bolum": 0, "gun": Kampanya.gun(), "yemin": false, "gorev_gun": -100}
	var e = _ayrilanlar().get(ad)
	if e is Array and e.size() == 3:
		x["bolum"] = int(e[1])
		x["beceri"] = float(e[2])
		x["sadakat"] = 35.0
	return x

## Eski ya da bozuk kayıtları tamamlar; aynı görevde iki kişi bırakmaz.
static func dogrula(l) -> Array:
	var s: Array = []
	var dolu := {}
	if not l is Array:
		return s
	for x in l:
		if not x is Dictionary or not x.get("ad") is String or x["ad"] == "":
			continue
		var sayi := func(a: String, v: float) -> float:
			var y = x.get(a, v)
			return float(y) if (y is int or y is float) and is_finite(float(y)) else v
		var g: String = x["gorev"] if x.get("gorev") is String and GOREVLER.has(x["gorev"]) and not dolu.has(x["gorev"]) else ""
		if g != "":
			dolu[g] = true
		s.append({"ad": x["ad"], "beceri": clampf(sayi.call("beceri", 0.6), 0.1, 1.0), "sadakat": clampf(sayi.call("sadakat", BASLANGIC), 0.0, 100.0),
			"gorev": g, "bolum": clampi(int(sayi.call("bolum", 0.0)), 0, 2), "gun": int(sayi.call("gun", 0.0)), "yemin": (x.get("yemin") is bool and x["yemin"]), "gorev_gun": int(sayi.call("gorev_gun", -100.0))})
	return s

static func bul(ad: String) -> Dictionary:
	for x in Kampanya.yoldaslar:
		if x["ad"] == ad:
			return x
	return {}

static func gorevde(g: String) -> Dictionary:
	for x in Kampanya.yoldaslar:
		if x.get("gorev", "") == g:
			return x
	return {}

## 0..1: göreve yatkınlık × beceri × sadakat. Yemin etmiş yoldaş tam verir.
static func verim(x: Dictionary, g: String) -> float:
	if x.is_empty():
		return 0.0
	var k: Array = KISILER.get(x["ad"], [])
	var y := ASIL_BECERI if not k.is_empty() and k[1] == g else YABANCI_BECERI
	return y * float(x["beceri"]) * (1.0 if x.get("yemin", false) else 0.5 + 0.5 * clampf(float(x.get("sadakat", BASLANGIC)) / YEMIN, 0.0, 1.0))

## Görevin etkisi (yüzde ya da sayı); görevde kimse yoksa 0.
static func etki(g: String) -> float:
	return float(GOREVLER[g][2]) * verim(gorevde(g), g) if not Kampanya.yoldaslar.is_empty() else 0.0

## Görev bugün değiştirilebilir mi: "" ya da neden
static func ata_engeli(x: Dictionary) -> String:
	var kalan := int(x.get("gorev_gun", -100)) + GOREV_ARA - Kampanya.gun()
	return "%s yeni işine alışıyor, %d gün sonra değiştirebilirsin." % [x["ad"], kalan] if kalan > 0 else ""

static func ata(x: Dictionary, g: String) -> void:
	x["gorev_gun"] = Kampanya.gun()
	if g != "" and GOREVLER.has(g):
		var eski := gorevde(g)
		if not eski.is_empty():
			eski["gorev"] = ""
	x["gorev"] = g if GOREVLER.has(g) else ""

static func guc_carpani(t: String) -> float:
	return 1.0 + etki({"piyade": "kaptan", "okcu": "okcu"}.get(t, "suvari")) / 100.0

# ---------------------------------------------------------------- sadakat

## Sadakat yükseldikçe kazanmak zorlaşır.
static func sadakat_ekle(x: Dictionary, n: float) -> void:
	if n > 0.0:
		n *= clampf((110.0 - float(x.get("sadakat", BASLANGIC))) / 60.0, 0.15, 1.0)
	x["sadakat"] = clampf(float(x.get("sadakat", BASLANGIC)) + n, 0.0, 100.0)

## Oyun olaylarını yoldaşlara duyurur. pay: küçük olaylarda 1'den az.
static func oldu(olay: String, pay := 1.0) -> void:
	for x in Kampanya.yoldaslar:
		var k: Array = KISILER.get(x["ad"], [])
		var n: float = GENEL.get(olay, 0.0)
		if not k.is_empty():
			n += SEVGI if k[2] == olay else (NEFRET if k[3] == olay else 0.0)
		if n != 0.0:
			sadakat_ekle(x, n * pay)

static func gunluk() -> void:
	var K := Kampanya
	for x in K.yoldaslar.duplicate():
		var s := float(x.get("sadakat", BASLANGIC))
		# Görevsiz kalan sıkılır, görevli yavaşça bağlanır; uçlar kendiliğinden yumuşar
		s += (0.25 if x.get("gorev", "") != "" else -0.15) + (BASLANGIC - s) * 0.004
		x["sadakat"] = clampf(s, 0.0, 100.0)
		if s >= YEMIN and not x.get("yemin", false):
			x["yemin"] = true
			K.haber("Gün %d: %s sana yemin etti: \"%s\"" % [K.gun(), x["ad"], soz(x["ad"], "yemin", "Artık yolum senin yolun.")])
		elif s <= AYRILIK and not x.get("yemin", false):
			ayril(x)
			K.haber("Gün %d: %s ordudan ayrıldı: \"%s\"" % [K.gun(), x["ad"], soz(x["ad"], "veda", "Burada işim bitti.")])

static func soz(ad: String, alan: String, yedek: String) -> String:
	return String(Oykuler.LISTE.get(ad, {}).get(alan, yedek))

static func sadakat_adi(x: Dictionary) -> String:
	if x.get("yemin", false):
		return "Yeminli"
	var s := float(x.get("sadakat", BASLANGIC))
	return "Gitmek üzere" if s < 20.0 else ("Kırgın" if s < 40.0 else ("Yanında" if s < 65.0 else "Sadık"))

# ---------------------------------------------------------------- öykü

## Sırası gelen öykü bölümü: {} ya da {"yoldas": kayıt, "bolum": sözlük}
static func oyku_sirasi() -> Dictionary:
	var K := Kampanya
	if K.gun() - int(K.Kesif.durum().get("oyku_gun", -10)) < 3:
		return {}  # öyküler üst üste binmesin
	for x in K.yoldaslar:
		var b := int(x.get("bolum", 0))
		var o: Dictionary = Oykuler.LISTE.get(x["ad"], {})
		if o.is_empty() or b >= o["bolumler"].size():
			continue
		if float(x.get("sadakat", BASLANGIC)) >= OYKU_SADAKAT[b] and K.gun() - int(x.get("gun", 0)) >= OYKU_GUN[b]:
			return {"yoldas": x, "bolum": o["bolumler"][b]}
	return {}

static func oyku_sec(x: Dictionary, i: int) -> String:
	var K := Kampanya
	var b := int(x.get("bolum", 0))
	var l: Array = Oykuler.LISTE.get(x["ad"], {}).get("bolumler", [])
	if b >= l.size() or i < 0 or i >= l[b]["secenekler"].size():
		return ""
	var s: Dictionary = l[b]["secenekler"][i]
	if K.Kesif.secim_engeli(s["etki"]) != "":
		return ""
	K.Kesif.durum()["oyku_gun"] = K.gun()
	x["bolum"] = b + 1
	x["gun"] = K.gun()
	x["beceri"] = minf(1.0, float(x["beceri"]) + 0.08)  # birlikte yaşanan iş ustalaştırır
	sadakat_ekle(x, float(s["sadakat"]))
	return String(s["sonuc"]) + K.Kesif.etki_uygula(s["etki"], K.oyuncu()["konum"])

## Kendin savaştığında askere giden beceri artışı: dal -> 0..0,06
static func savas_dallari() -> Dictionary:
	return {"piyade": etki("kaptan") * 0.005, "okcu": etki("okcu") * 0.005, "atli": etki("suvari") * 0.005}
