extends RefCounted
## 0.70 kültür ve geçmiş: on başlangıç ve sekiz kültür izi. Kampanya.gecmis adıyla kaydedilir;
## boşsa (eski kayıtlar, denemeler) hiçbir etki yoktur. "bas" eski dört başlangıçtan biridir.

const LISTE := {
	"koylu": {"ad": "Köylü", "tarif": "Elinde orak, arkanda komşuların. Paran yok ama köylü sana güvenir.", "bas": "parali",
		"birlik": {"piyade": 12, "okcu": 1, "suvari": 0, "atli_okcu": 0}, "altin": 150, "un": 0,
		"yetenek": {"liderlik": 20, "tek_el": 15, "hekimlik": 15}, "ekipman": {"silah": 0, "zirh": 0, "migfer": 0, "at": 0},
		"ozellik": {"dayaniklilik": 2, "karizma": 1}, "iz": "Köylerde asker %20 daha ucuz", "etki": {"koy_asker": 20}},
	"avci": {"ad": "Avcı", "tarif": "Ormanı avucunun içi gibi bilirsin. Yanında iyi nişancılar var.", "bas": "parali",
		"birlik": {"piyade": 3, "okcu": 8, "suvari": 0, "atli_okcu": 0}, "altin": 250, "un": 0,
		"yetenek": {"okculuk": 35, "taktik": 15}, "ekipman": {"silah": 0, "zirh": 1, "migfer": 0, "at": 0},
		"ozellik": {"ceviklik": 2, "kurnazlik": 1}, "iz": "Orman seni yavaşlatmaz, ordun %8 az yer", "etki": {"orman": 1, "yemek": 8}},
	"tuccar": {"ad": "Tüccar", "tarif": "Az asker, çok para, katırlar ve bir yük mal. Ticaretle zenginleş.", "bas": "tuccar",
		"birlik": {"piyade": 4, "okcu": 1, "suvari": 2, "atli_okcu": 0}, "altin": 3000, "un": 0,
		"yetenek": {"ticaret": 35, "binicilik": 20}, "ekipman": {"silah": 0, "zirh": 0, "migfer": 0, "at": 1},
		"ozellik": {"karizma": 2, "kurnazlik": 1}, "iz": "Pazarda %3 daha iyi fiyat", "etki": {"pazar": 3}},
	"parali": {"ad": "Paralı asker", "tarif": "Birkaç adam ve biraz parayla, hiçbir krallığa bağlı olmadan başlarsın.", "bas": "parali",
		"birlik": {"piyade": 8, "okcu": 3, "suvari": 1, "atli_okcu": 0}, "altin": 400, "un": 0,
		"yetenek": {"tek_el": 25, "okculuk": 25, "taktik": 15}, "ekipman": {"silah": 1, "zirh": 1, "migfer": 0, "at": 0},
		"ozellik": {"kuvvet": 2, "ceviklik": 1}, "iz": "Askerlerin %8 daha az maaş ister", "etki": {"maas": 8}},
	"haydut": {"ad": "Haydut", "tarif": "Kanun dışı bir çeten var. Bütün krallıklar sana düşman, eşkıyalar dost.", "bas": "haydut",
		"birlik": {"piyade": 12, "okcu": 4, "suvari": 0, "atli_okcu": 0}, "altin": 150, "un": 0,
		"yetenek": {"tek_el": 30, "okculuk": 20, "taktik": 20}, "ekipman": {"silah": 1, "zirh": 0, "migfer": 0, "at": 0},
		"ozellik": {"kuvvet": 1, "kurnazlik": 2}, "iz": "Savaş ganimeti %15 fazla", "etki": {"ganimet": 15}},
	"demirci": {"ad": "Demirci", "tarif": "Kendi dövdüğün zırhla yola çıkarsın. Demirin iyisini de kötüsünü de tanırsın.", "bas": "parali",
		"birlik": {"piyade": 7, "okcu": 2, "suvari": 0, "atli_okcu": 0}, "altin": 300, "un": 0,
		"yetenek": {"tek_el": 25, "iki_el": 20, "ticaret": 10}, "ekipman": {"silah": 2, "zirh": 1, "migfer": 1, "at": 0},
		"ozellik": {"kuvvet": 2, "zeka": 1}, "iz": "Silah ve zırh %15 daha ucuz", "etki": {"esya": 15}},
	"soylu": {"ad": "Soylu", "tarif": "Seçtiğin krallığa bağlı, bir köyü ve küçük ordusu olan bir lordsun.", "bas": "lord",
		"birlik": {"piyade": 11, "okcu": 4, "suvari": 3, "atli_okcu": 0}, "altin": 1000, "un": 40,
		"yetenek": {"liderlik": 30, "binicilik": 25, "tek_el": 25}, "ekipman": {"silah": 1, "zirh": 1, "migfer": 1, "at": 1},
		"ozellik": {"karizma": 2, "dayaniklilik": 1}, "iz": "Lordları ikna etme şansı 5 puan fazla", "etki": {"ikna": 5}},
	"prens": {"ad": "Sürgün prens", "tarif": "Tahtın amcanın elinde. Birkaç sadık şövalye ve bir hak iddiasından başka bir şeyin kalmadı.", "bas": "parali",
		"birlik": {"piyade": 4, "okcu": 1, "suvari": 5, "atli_okcu": 0}, "altin": 500, "un": 15,
		"yetenek": {"liderlik": 25, "tek_el": 20, "binicilik": 20}, "ekipman": {"silah": 1, "zirh": 1, "migfer": 1, "at": 1},
		"ozellik": {"karizma": 2, "zeka": 1}, "iz": "Ünün artınca tahtın için ayaklanma başlatabilirsin; kökenindeki krallık seni sevmez", "etki": {"taht": 1}},
	"sovalye": {"ad": "Yoksul şövalye", "tarif": "Bir at, bir zırh, bir ad. Kese boş, turnuvalar dolu.", "bas": "parali",
		"birlik": {"piyade": 1, "okcu": 0, "suvari": 2, "atli_okcu": 0}, "altin": 190, "un": 10,
		"yetenek": {"tek_el": 30, "mizrak": 25, "binicilik": 30}, "ekipman": {"silah": 2, "zirh": 2, "migfer": 1, "at": 1},
		"ozellik": {"kuvvet": 1, "dayaniklilik": 2}, "iz": "Turnuva ödülü yarı yarıya fazla", "etki": {"turnuva": 50}},
	"gocebe": {"ad": "Göçebe", "tarif": "Obanın atlıları seninle. Yurdun sırtında, ufuk önünde.", "bas": "parali",
		"birlik": {"piyade": 0, "okcu": 1, "suvari": 2, "atli_okcu": 4}, "altin": 200, "un": 0,
		"yetenek": {"binicilik": 30, "okculuk": 25}, "ekipman": {"silah": 0, "zirh": 0, "migfer": 0, "at": 2},
		"ozellik": {"ceviklik": 2, "dayaniklilik": 1}, "iz": "Haritada %5 daha hızlı", "etki": {"hiz": 5}},
}

## Krallık sırasıyla: [ad, metin, etki]
const KULTUR := [
	["Bozulmaz saf", "Ordu sınırın 3 fazla", {"ordu": 3}],
	["Kışın çocukları", "Kar seni yavaşlatmaz, ordun %4 az yer", {"kar": 1, "yemek": 4}],
	["Çöl pazarlığı", "Pazarda %2 daha iyi fiyat", {"pazar": 2}],
	["Eyerde doğmuş", "Haritada %3 daha hızlı", {"hiz": 3}],
	["Orman yürüyüşü", "Orman seni yavaşlatmaz", {"orman": 1}],
	["Balık ve tuz", "Ordun %6 az yer", {"yemek": 6}],
	["Ocak ustalığı", "Silah ve zırh %6 daha ucuz", {"esya": 6}],
	["Orta yolun halkı", "Lordları ikna etme şansı 3 puan fazla", {"ikna": 3}],
]

const TAHT_UN := 80
const TAHT_BEDEL := 600

static func dogrula(v) -> String:
	return v if v is String and LISTE.has(v) else ""

static func bilgi() -> Dictionary:
	return LISTE.get(Kampanya.gecmis, {})

## Geçmiş ve kültürün toplam etkisi (geçmişi olmayan eski oyunda hep 0)
static func etki(ad: String) -> float:
	var g: Dictionary = bilgi()
	if g.is_empty():
		return 0.0
	return float(g["etki"].get(ad, 0)) + float(KULTUR[clampi(Kampanya.oyuncu_koken, 0, 7)][2].get(ad, 0))

## 1 - yüzde/100: ucuzlatan etkiler için
static func indirim(ad: String) -> float:
	return 1.0 - etki(ad) / 100.0

static func artis(ad: String) -> float:
	return 1.0 + etki(ad) / 100.0
