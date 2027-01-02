extends Node
## Kampanya durumu: coğrafya, krallıklar, yerleşimler, haritada gezen ordular ve zaman.
## Otomatik yüklenir; savaş sahnesine geçip dönünce de yaşamaya devam eder.

const KAYIT := "user://kampanya.sav"  # eski tek kayıt (yuva 1'e taşınır)
const YUVA_SAYISI := 3
var yuva := 1
## Karakter oluşturma ekranında seçilenler
const Evlilik := preload("res://kod/kampanya/evlilik.gd")
var soy := []
var es := {}
var oyuncu_adi := "Adsız"
var oyuncu_model := "paladin"
var oyuncu_renk := Color("41587f")
var oyuncu_renk2 := Color("b3913f")
var oyuncu_simge := 0
## Karakter oluşturmadan gelen görünüş ve hikâye
var oyuncu_gorunus := {}  # yas (0 genç,1 orta,2 yaşlı), boy, irilik, ten (0-3), sac (0-4), bolum (0-4), renk3
var oyuncu_hikaye := ""
var oyuncu_koken := 7
var ticaret: Dictionary = {}  # fiyat geçmişi, talep, ambargo, imtiyaz (Ticaret)
var sifa: Dictionary = {}  # yaralılar, sargı, hekim, esir askerler (Sifa)
var _savas_once: Dictionary = {}
var ikmal: Dictionary = {}  # yorgunluk, ok, araba, yedek at, üs, sofra (Ikmal)
var kesif: Dictionary = {}  # sis, bulunan kalıntılar, yıkılan kamplar, görülen olaylar (Kesif)
var gorevler: Array = []  # {tur, ad, metin, durum, hedef, bitis, ...}

static func yuva_yolu(y: int) -> String:
	return "user://kampanya_%d.sav" % y
## Haritanın yarı boyutları (x: batı→doğu, y: kuzey→güney; 3D'de z).
var YARI := Vector2(220, 160)
var HUCRE := 4.0
## Oyun saati / gerçek saniye (zaman yalnız ordun yürürken ya da beklerken akar).
const SAAT_HIZI := 2.0

## Birlik türlerinin savaş gücü ağırlıkları
const GUC := {"piyade": 1.0, "okcu": 0.95, "suvari": 1.6, "atli_okcu": 1.5}
const TUR_ADI := {"piyade": "Piyade", "okcu": "Okçu", "suvari": "Süvari", "atli_okcu": "Atlı okçu"}

const ESKI_KRALLIKLAR := [
	{"ad": "Aldrenor", "renk": Color("41587f"), "renk2": Color("d6ccb6"), "biyom": "ova", "merkez": Vector2(-128, 22), "model": "paladin",
		"piyade": [["kilic", 0.5], ["mizrak", 0.35], ["balta", 0.15]], "oran": [0.5, 0.2, 0.3, 0.0],
		"tarif": "Batı ovalarının ağır zırhlı şövalyeleri", "beceri": 0.55},
	{"ad": "Karvhal", "renk": Color("3f5537"), "renk2": Color("221f1c"), "biyom": "dag", "merkez": Vector2(-25, -108), "model": "sovalye",
		"piyade": [["balta", 0.6], ["kilic", 0.25], ["iki_elli", 0.15]], "oran": [0.7, 0.2, 0.1, 0.0],
		"tarif": "Kuzey dağlarının baltalı klanları", "beceri": 0.55},
	{"ad": "Sereth", "renk": Color("a8853f"), "renk2": Color("cdbb92"), "biyom": "col", "merkez": Vector2(15, 118), "model": "paladin",
		"piyade": [["mizrak", 0.55], ["kilic", 0.45]], "oran": [0.45, 0.2, 0.2, 0.15],
		"tarif": "Güney çölünün şehirleri, hafif süvari ve mızraklılar", "beceri": 0.5},
	{"ad": "Tuvrak", "renk": Color("8e4630"), "renk2": Color("b07a40"), "biyom": "bozkir", "merkez": Vector2(150, 0), "model": "sovalye",
		"piyade": [["kilic", 0.5], ["mizrak", 0.3], ["balta", 0.2]], "oran": [0.35, 0.15, 0.2, 0.3],
		"tarif": "Doğu bozkırının atlı okçu boyları", "beceri": 0.5},
	{"ad": "Velmira", "renk": Color("5b6a36"), "renk2": Color("6e5536"), "biyom": "orman", "merkez": Vector2(-100, -55), "model": "paladin",
		"piyade": [["kilic", 0.5], ["mizrak", 0.5]], "oran": [0.45, 0.4, 0.15, 0.0],
		"tarif": "Ormanlı göller ülkesinin okçuları", "beceri": 0.5},
	{"ad": "Ostgard", "renk": Color("5e6873"), "renk2": Color("2e3546"), "biyom": "kiyi", "merkez": Vector2(-188, -118), "model": "paladin",
		"piyade": [["kilic", 0.6], ["balta", 0.4]], "oran": [0.75, 0.15, 0.1, 0.0],
		"tarif": "Soğuk adaların kalkan duvarlı denizcileri", "beceri": 0.55},
	{"ad": "Drakmor", "renk": Color("2e2826"), "renk2": Color("7a2c25"), "biyom": "volkan", "merkez": Vector2(118, 96), "model": "sovalye",
		"piyade": [["iki_elli", 0.55], ["balta", 0.25], ["kilic", 0.2]], "oran": [0.6, 0.15, 0.25, 0.0],
		"tarif": "Volkanik kara toprakların iki elli kılıçlıları", "beceri": 0.6},
	{"ad": "Halvenia", "renk": Color("5a3b5c"), "renk2": Color("b3913f"), "biyom": "ova", "merkez": Vector2(18, 4), "model": "paladin",
		"piyade": [["mizrak", 0.4], ["kilic", 0.45], ["balta", 0.15]], "oran": [0.55, 0.25, 0.2, 0.0],
		"tarif": "Merkezin zengin imparatorluğu, disiplinli piyade", "beceri": 0.55},
]

const YER_ADLARI := [
	["Aldrenhal", "Westmarch", "Brunvale", "Caer Lodan", "Harrowby", "Elmsford", "Dunmere", "Ashcombe", "Redwick", "Thornbury"],
	["Karvhold", "Skarnheim", "Ulvgrat", "Dornak", "Grimsfjell", "Hollvik", "Járnberg", "Frostgil", "Hrafnvik", "Skeldal"],
	["Sereth-Ka", "Ashmir", "Qadesh", "Zahrun", "Tel Varis", "Minra", "Suhail", "Kharim", "Ozzara", "Bayt Amar"],
	["Tuvra Orda", "Karasu", "Altınyurt", "Böriyar", "Ulagan", "Kızılbel", "Tengiz", "Aktepe", "Sarıgöl", "Yelbük"],
	["Velmirith", "Silvarel", "Thornhollow", "Ilwen", "Mossgate", "Lirendal", "Fenhollow", "Briarwood", "Elderglen", "Willowmere"],
	["Ostgard", "Kaldvik", "Stormholm", "Ravnsund", "Hvítnes", "Skerholm", "Sælvik"],
	["Drakmor", "Ashgrave", "Kul-Varak", "Emberfall", "Morrowgate", "Cinderreach", "Vulgrath", "Scorchmere", "Blackspire", "Smoldar"],
	["Halvenna", "Aurelion", "Valcastra", "Pontirra", "Mirabel", "Severa", "Lucerna", "Tiberna", "Castra Nova", "Ostiana"],
]
const LORDLAR := [
	["Kral Edric", "Leydi Rowena", "Lord Galbrecht"],
	["Jarl Hrothgar", "Sigrun", "Brakki"],
	["Emir Kaltar", "Nasira", "Ozrah"],
	["Han Arslan", "Tolun Bey", "Kayra Hatun"],
	["Kraliçe Elowen", "Thalric", "Caelan"],
	["Kral Ragnvald", "Asta", "Torvik"],
	["Lord Vorgath", "Mordesse", "Kaelith"],
	["İmparator Cassian", "Livia", "Severus"],
]
## Savaş halindeki krallık çiftleri
const SAVASLAR := [[0, 7], [1, 5], [2, 6], [3, 7], [1, 4], [3, 6]]

## Ostgard adaları [merkez, yarıçap] ve ana karaya uzanan sığlık
const ADALAR := [[Vector2(-188, -122), 34.0], [Vector2(-128, -146), 17.0], [Vector2(-206, -62), 17.0]]
const SIGLIK := [Vector2(-170, -98), Vector2(-142, -80)]
const GOLLER := [[Vector2(-78, -42), 9.0], [Vector2(-118, -30), 7.0], [Vector2(-92, -78), 6.0]]
const VOLKAN := Vector2(150, 120)

const BASLANGICLAR := {
	"parali": {"ad": "Paralı asker", "tarif": "Birkaç adam ve biraz parayla, hiçbir krallığa bağlı olmadan başlarsın.",
		"birlik": {"piyade": 8, "okcu": 3, "suvari": 1, "atli_okcu": 0}, "altin": 400},
	"lord": {"ad": "Küçük lord", "tarif": "Seçtiğin krallığa bağlı, bir köyü ve küçük ordusu olan bir soylusun.",
		"birlik": {"piyade": 11, "okcu": 4, "suvari": 3, "atli_okcu": 0}, "altin": 1000},
	"haydut": {"ad": "Haydut reisi", "tarif": "Kanun dışı bir çeten var. Bütün krallıklar sana düşman, eşkıyalar dost.",
		"birlik": {"piyade": 12, "okcu": 4, "suvari": 0, "atli_okcu": 0}, "altin": 150},
	"tuccar": {"ad": "Kervan tüccarı", "tarif": "Az asker ama çok para, katırlar ve bir yük mal. Ticaretle zenginleş.",
		"birlik": {"piyade": 4, "okcu": 1, "suvari": 2, "atli_okcu": 0}, "altin": 3000},
}

var _n := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var izgara: AStarGrid2D
var arazi_mesh: ArrayMesh
var deniz_tabani_mesh: ArrayMesh

# ---------------------------------------------------------------- durum (kaydedilir)
var aktif := false
var baslangic := "parali"
var oyuncu_krallik := -1
var altin := 0:
	set(v):
		var fark := v - altin
		altin = v
		Maliye.yaz(fark)
var taht := {}  # yönetim biçimi, başkent, meşruiyet, kanunlar: yonetim.gd
var soylular := {}  # lordların bağlılığı, saray koltukları, istekler, veraset: soylular.gd
var diplomasi := {}  # güven, saldırmazlık, haraç, savaş nedeni, teklifler: diplomasi.gd
var sampiyona := {}  # arena sıralaması, sezon ve davet: turnuva.gd
var savunma := {}  # oyuncunun içinde olduğu kuşatılmış yer: kusatma.gd
var kusatma := {}  # oyuncunun süren kuşatması: kusatma.gd
var ozel_esya := {}  # oyuncunun dövdüğü eşyalar: demirci.gd
var demirci := {}  # nadir malzeme ve sıra numarası
var kamp := {}  # ordu kampı işleri ve günün buyruğu: kamp.gd
var tarih: Array = []  # dünyanın kalıcı tarihçesi: tarihce.gd
var denge := {}  # kalesiz ve yıkılmış krallıkların günü: dunya_dengesi.gd
var zafer := {}  # kazanılan zaferler ve Fırtına Çağı: zafer.gd
var imparator := {}  # eyaletler, valiler, ferman: imparatorluk.gd
var kanun := {}  # aranma, sığınak, ödül avcıları, sözleşme: kanun.gd
var isler := {}  # yapılan yerleşim görevlerinin günü: isler.gd
var hikaye := {}  # isteğe bağlı ana hikâye: hikaye.gd
var hafiza := {}  # lordların oyuncu hakkındaki anıları ve sözler: hafiza.gd
var aile := {}  # yaş, çocuklar, soy ağacı: aile.gd
var gecmis := ""  # 0.70 başlangıç geçmişi (gecmis.gd); eski kayıtta boş
var icsavas := {}  # lord hizipleri, iç savaş, kopuş, sürgünler: icsavas.gd
var casusluk := {}  # casuslar, karşı istihbarat, komplo: casusluk.gd
var maliye := {}  # defter, kasa, borç, hazine: maliye.gd
var saat := 8.0  # toplam oyun saati
var yerlesimler: Array = []  # {ad, tur: "sehir"/"kale"/"koy", krallik, konum, sahip}
var ordular: Array = []  # {id, ad, tur, krallik, konum, hedef, yol, birlik, durum, bekle, takip}
var sonraki_id := 1
var olaylar: Array = []  # son olaylar (haber akışı)
## Savaş sahnesine giderken: {dusman_id, kurulum}
var bekleyen_savas := {}
# Diplomasi
const Elci := preload("res://kod/kampanya/elci.gd")
var elci_gunleri := {}
var muttefik := -1
var ittifak_sonu := 0
var savaslar: Array = []  # [a, b, başlangıç günü, a'nın yorgunluğu, b'nin yorgunluğu]
var gunluk: Array = []  # olay günlüğü (en yeni başta)
var iliski: Array = []  # krallık başına oyuncuyla ilişki (-100..100)
var statu := "bagimsiz"  # bagimsiz, parali, vasal, kral, haydut
var kisisel_dusman: Array = []  # bağımsız oyuncunun kendi başına savaştığı krallıklar
var yikik: Array = []  # yıkılmış krallıklar
var oyuncu_krallik_adi := ""
var yoldaslar: Array = []  # {ad, beceri}
## Ordunun yiyeceği (gün başına asker sayısı/10 tüketilir), morali (0-100) ve ünü
var yiyecek := 0.0
var moral := 70.0
## Oyuncu karakterinin canı (yüzde). Savaşta yaralanınca düşer, günler içinde iyileşir.
var can_yuzde := 100.0
# Karakter gelişimi
var yetenek := {}  # ad -> 0..150
var yetenek_xp := {}
var ozellik := {}  # ad -> 1..10
var odak := {}  # yetenek -> 0..5
var ozellik_puan := 0
var odak_puan := 0
var perk_secim := {}  # yetenek -> [25, 50, 75, 100 basamaklarında seçilen: -1, 0, 1]
var seviye := 1
var tecrube := 0.0
var bos_puan := 0
var ekipman := {"silah": 0, "zirh": 0, "migfer": 0, "at": 0}  # eski kademe sistemi (yalnız geçiş için)
var envanter := {}  # eşya id -> adet
var kusanilan := {}  # yuva -> eşya id
var turnuvalar := {}  # şehir adı -> turnuvanın son günü
var turnuva := {}  # süren turnuva
var un := 0
var _son_gun := 1

func _ready() -> void:
	if FileAccess.file_exists(KAYIT) and not FileAccess.file_exists(yuva_yolu(1)):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(KAYIT), ProjectSettings.globalize_path(yuva_yolu(1)))
	_n.seed = 4242
	_n.frequency = 0.011
	_n.fractal_octaves = 4
	_n2.seed = 99
	_n2.frequency = 0.03
	_n2.fractal_octaves = 3

# ---------------------------------------------------------------- coğrafya

const Sefer := preload("res://kod/kampanya/sefer.gd")
var sefer := Sefer.new()
const YolAgi := preload("res://kod/kampanya/yol_agi.gd")
var yol_agi := YolAgi.new()
const Deniz := preload("res://kod/kampanya/deniz.gd")
var deniz := Deniz.new()
const Atlas := preload("res://kod/kampanya/kitalar.gd")
var KRALLIKLAR := ESKI_KRALLIKLAR.duplicate(true)
var SINIR_KOYLERI := ESKI_SINIR_KOYLERI.duplicate(true)
var olcek := 1.0
var ana_kara := PackedByteArray()

## Eski kayıtların yolları, koordinatları ve keşif hücreleri kendi dünyalarında kalır.
func _atlas_sec(yeni: bool) -> void:
	var oran := 3.0 if yeni else 1.0
	if oran == olcek:
		return
	olcek = oran
	YARI = Vector2(792, 576) if yeni else Vector2(220, 160)
	HUCRE = 8.0 if yeni else 4.0
	SINIR_ADIM = 9.0 if yeni else 3.0
	for i in KRALLIKLAR.size():
		KRALLIKLAR[i].merkez = ESKI_KRALLIKLAR[i].merkez * oran
	for i in SINIR_KOYLERI.size():
		SINIR_KOYLERI[i][2] = ESKI_SINIR_KOYLERI[i][2] * oran
	izgara = null
	yol_agi = YolAgi.new()
	deniz = Deniz.new()
	_yer_biyomu.clear()
	_akis_yollari = []
	ana_kara.clear()
	arazi_mesh = null
	deniz_tabani_mesh = null
	_kopru_onbellek.clear()
	_sinir_onbellek.clear()
	_sinir_taban.clear()
	_sinir_imza_son = -1
	_sinir_yer_imza = -1


## > 0 ise kara.
func kara_degeri(x: float, z: float) -> float:
	x /= olcek
	z /= olcek
	var n := _n.get_noise_2d(x, z)
	if olcek > 1.0:
		return Atlas.kiyi(Vector2(x, z), n, _n2.get_noise_2d(x, z))
	var d := Vector2((x - 12.0) / 188.0, (z - 8.0) / 140.0).length()
	var v := 1.0 - d + n * 0.3
	var p := Vector2(x, z)
	for ada in ADALAR:
		v = maxf(v, 1.0 - p.distance_to(ada[0]) / ada[1] + n * 0.35)
	var sd := _parca_uzakligi(p, SIGLIK[0], SIGLIK[1])
	v = maxf(v, 0.12 - sd / 40.0)
	for g in GOLLER:
		var gd: float = p.distance_to(g[0]) / g[1] + n * 0.4
		if gd < 1.0:
			v = minf(v, (gd - 1.0) * 0.5)
	return v

static func _parca_uzakligi(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func yukseklik(x: float, z: float) -> float:
	return _yuzey_yuksekligi(x, z, kara_degeri(x, z))

func _yuzey_yuksekligi(x: float, z: float, v: float) -> float:
	if v <= 0.0:
		return maxf(-4.0, v * 30.0) - 0.4
	var p := Vector2(x, z)
	var kiyi := smoothstep(0.0, 0.15, v)
	# Ovalar: hafif dalgalı; bazı yerlerde yumuşak tepeler
	var h := 0.3 + minf(v, 0.25) * 3.0
	h += (_n2.get_noise_2d(x, z) * 0.5 + 0.5) * 1.0 * kiyi
	var tepe := smoothstep(0.15, 0.5, _n.get_noise_2d(x * 0.7 + 300.0, z * 0.7))
	h += tepe * (_n2.get_noise_2d(x * 1.6, z * 1.6) * 0.5 + 0.5) * 3.5 * kiyi
	# Dağ sıraları: sırt çizgisi boyunca keskin zirveler, aralarda geçitler
	for dg in DAGLAR:
		var d := _cizgi_uzakligi(p / olcek, dg[0], dg[1] * 1.6)
		if d >= dg[1]:
			continue
		var w := 1.0 - d / float(dg[1])
		w = w * w * (3.0 - 2.0 * w)
		var gecit := clampf(_n2.get_noise_2d(x * 0.45 + 77.0, z * 0.45) * 1.6 + 0.75, 0.25, 1.0)
		var sirt := 1.0 - absf(_n.get_noise_2d(x * 2.6, z * 2.6))
		h += w * kiyi * gecit * (float(dg[2]) * 0.35 + pow(sirt, 3.0) * float(dg[2]) * 0.8)
	# Volkan
	var dv := (p / olcek).distance_to(VOLKAN)
	h += 17.0 * pow(maxf(0.0, 1.0 - dv / 28.0), 1.6) - 5.0 * maxf(0.0, 1.0 - dv / 4.0)
	# Nehirler: yatak suyun altına iner, çevresi düzleşir (verimli vadi)
	var nd := nehir_uzakligi(p)
	if nd < 14.0:
		var gen := nehir_genisligi(p)
		h = lerpf(h, minf(h, 0.55), (1.0 - smoothstep(gen, gen * 5.0, nd)) * 0.75)
		if nd < gen:
			h = lerpf(h, -0.45, 1.0 - smoothstep(gen * 0.45, gen, nd))
	return h

## Dağ sıraları: [sırt noktaları, genişlik, yükseklik]
const DAGLAR := [
	[[Vector2(-165, -88), Vector2(-112, -112), Vector2(-55, -122), Vector2(5, -135), Vector2(60, -122), Vector2(105, -98)], 30.0, 19.0],
	[[Vector2(84, -78), Vector2(100, -40), Vector2(96, -8), Vector2(80, 34)], 15.0, 12.0],
	[[Vector2(70, 58), Vector2(76, 100), Vector2(80, 150)], 14.0, 10.0],
	[[Vector2(-178, 34), Vector2(-160, 70), Vector2(-138, 100)], 16.0, 8.0],
	[[Vector2(-48, -70), Vector2(-40, -36), Vector2(-52, -8)], 11.0, 7.0],
	[[Vector2(140, 50), Vector2(175, 58), Vector2(200, 40)], 13.0, 9.0],
]
## Nehirler: kaynaktan denize
const NEHIRLER := [
	[Vector2(-40, -98), Vector2(-62, -66), Vector2(-78, -44), Vector2(-108, -14), Vector2(-146, 6), Vector2(-200, 18)],
	[Vector2(38, -100), Vector2(30, -62), Vector2(8, -26), Vector2(-6, 28), Vector2(-12, 80), Vector2(-24, 160)],
	[Vector2(102, -32), Vector2(132, -24), Vector2(168, -44), Vector2(214, -58)],
	[Vector2(62, 84), Vector2(44, 112), Vector2(38, 160)],
	[Vector2(-120, 92), Vector2(-90, 110), Vector2(-60, 150)],
]

static func _cizgi_uzakligi(p: Vector2, noktalar: Array, kaba: float) -> float:
	var en := INF
	for i in noktalar.size() - 1:
		var a: Vector2 = noktalar[i]
		var b: Vector2 = noktalar[i + 1]
		if p.x < minf(a.x, b.x) - kaba or p.x > maxf(a.x, b.x) + kaba or p.y < minf(a.y, b.y) - kaba or p.y > maxf(a.y, b.y) + kaba:
			continue
		en = minf(en, _parca_uzakligi(p, a, b))
	return en

## Nehir yatağına uzaklık (kıvrımlı).
func nehir_uzakligi(p: Vector2) -> float:
	p /= olcek
	var en := INF
	var k := Vector2(_n2.get_noise_2d(p.x * 1.3, p.y * 1.3), _n2.get_noise_2d(p.x * 1.3 + 500.0, p.y * 1.3)) * 7.0
	var q := p + k
	for nh in NEHIRLER:
		en = minf(en, _cizgi_uzakligi(q, nh, 16.0))
	return en

## Nehir yarı genişliği: denize yaklaştıkça genişler.
func nehir_genisligi(p: Vector2) -> float:
	return lerpf(1.4, 3.0, clampf(1.0 - kara_degeri(p.x, p.y) * 3.0, 0.0, 1.0))

## Köprüler: nehir boyunca KOPRU_ARALIK'ta bir, iki yakası kara olan dar yerde. Yalnız araziden
## deterministik hesaplanır; kayda girmez, eski kayıtları etkilemez. {"orta", "a", "b"} (a/b: kıyı uçları)
const KOPRU_ARALIK := 30.0
var _kopru_onbellek: Array = []

func kopruler() -> Array:
	if not _kopru_onbellek.is_empty():
		return _kopru_onbellek
	var sonuc: Array = []
	for nh in NEHIRLER:
		var yol := 0.0
		var sonraki := KOPRU_ARALIK * 0.5 * olcek
		for i in nh.size() - 1:
			var a: Vector2 = nh[i] * olcek
			var b: Vector2 = nh[i + 1] * olcek
			var uz := a.distance_to(b)
			while sonraki <= yol + uz:
				var k := _kopru_kur(a.lerp(b, (sonraki - yol) / uz), (b - a).normalized())
				if not k.is_empty() and sonuc.all(func(x): return x["orta"].distance_to(k["orta"]) > KOPRU_ARALIK * 0.5):
					sonuc.append(k)
				sonraki += KOPRU_ARALIK * olcek
			yol += uz
	_kopru_onbellek = sonuc
	return sonuc

func _kopru_kur(p: Vector2, yon: Vector2) -> Dictionary:
	# Gerçek yatak gürültüyle kaydığı için yakındaki en derin nehir noktasını ara
	var en := Vector2.INF
	var en_d := 2.5
	for dj in range(-int(10 * olcek), int(10 * olcek) + 1, int(2 * olcek)):
		for di in range(-int(10 * olcek), int(10 * olcek) + 1, int(2 * olcek)):
			var q := p + Vector2(di, dj)
			if not nehirde(q):
				continue
			var d := nehir_uzakligi(q)
			if d < en_d:
				en_d = d
				en = q
	if en == Vector2.INF:
		return {}
	var dik := Vector2(-yon.y, yon.x)
	var uclar: Array[Vector2] = []
	for s in [-1.0, 1.0]:
		var uc := Vector2.INF
		var t := 1.0
		while t <= 10.0 * olcek:
			var q: Vector2 = en + dik * s * t
			var h := yukseklik(q.x, q.y)
			if not nehirde(q) and h > 0.3 and h < 6.0:
				uc = en + dik * s * (t + 1.0)
				break
			t += 0.5
		if uc == Vector2.INF:
			return {}
		uclar.append(uc)
	if uclar[0].distance_to(uclar[1]) > 24.0:
		return {}
	return {"orta": (uclar[0] + uclar[1]) * 0.5, "a": uclar[0], "b": uclar[1]}

## Krallık sınır parçaları (kara üzerinde): ardışık nokta çiftleri [a0, b0, a1, b1, ...].
## Fetihle değişir: her ızgara noktası kendi taban bölgesindeki en yakın krallık yerleşimine aittir;
## o yerleşim el değiştirince o parça yeni sahibe geçer. Bölge ve en yakın yer ızgarası bir kez
## hesaplanır (pahalı); sahiplik değişince yalnız ucuz yeniden çizim yapılır. Kayda girmez.
var SINIR_ADIM := 3.0
var _sinir_onbellek := PackedVector2Array()
var _sinir_imza_son := -1
var _sinir_taban := PackedInt32Array()   # taban bölge, -1 su
var _sinir_yakin_ad: Array = []          # ızgara noktası başına en yakın yerleşimin adı ("" yok)
var _sinir_yer_imza := -1

func _sinir_boyut() -> Vector2i:
	return Vector2i(int(YARI.x * 2 / SINIR_ADIM) + 1, int(YARI.y * 2 / SINIR_ADIM) + 1)

## Sahiplik imzası: krallık yerleşimlerinin sahibi değişince değişir (harita bununla yeniden çizer).
func sinir_imzasi() -> int:
	var dizi: Array = []
	for y in yerlesimler:
		if not y.get("bagimsiz", false):
			dizi.append(y["ad"])
			dizi.append(int(y["krallik"]))
	return hash(dizi)

func _sinir_izgarasi() -> void:
	var boy := _sinir_boyut()
	if _sinir_taban.is_empty():
		_sinir_taban.resize(boy.x * boy.y)
		for j in boy.y:
			for i in boy.x:
				var x := -YARI.x + i * SINIR_ADIM
				var z := -YARI.y + j * SINIR_ADIM
				_sinir_taban[j * boy.x + i] = bolge(x, z) if yukseklik(x, z) > 0.3 else -1
	var adlar: Array = []
	for y in yerlesimler:
		if not y.get("bagimsiz", false):
			adlar.append(y["ad"])
	var imza := hash(adlar)
	if imza == _sinir_yer_imza:
		return
	_sinir_yer_imza = imza
	# Taban bölgeye göre yerleşim kümeleri (yerleşimin kendi taban bölgesi)
	var kume: Dictionary = {}
	for y in yerlesimler:
		if y.get("bagimsiz", false):
			continue
		var p: Vector2 = y["konum"]
		var tb := bolge(p.x, p.y)
		if not kume.has(tb):
			kume[tb] = []
		kume[tb].append([p, y["ad"]])
	_sinir_yakin_ad.resize(boy.x * boy.y)
	for j in boy.y:
		for i in boy.x:
			var n := j * boy.x + i
			var tb := _sinir_taban[n]
			var en := ""
			if tb >= 0 and kume.has(tb):
				var q := Vector2(-YARI.x + i * SINIR_ADIM, -YARI.y + j * SINIR_ADIM)
				var en_d := INF
				for c in kume[tb]:
					var d: float = q.distance_squared_to(c[0])
					if d < en_d:
						en_d = d
						en = c[1]
			_sinir_yakin_ad[n] = en

func sinir_parcalari() -> PackedVector2Array:
	var imza := sinir_imzasi()
	if imza == _sinir_imza_son and not _sinir_onbellek.is_empty():
		return _sinir_onbellek
	_sinir_izgarasi()
	var boy := _sinir_boyut()
	var nx := boy.x
	var nz := boy.y
	var s := SINIR_ADIM
	var sahip: Dictionary = {}
	for y in yerlesimler:
		if not y.get("bagimsiz", false):
			sahip[y["ad"]] = int(y["krallik"])
	var b := PackedInt32Array()
	b.resize(nx * nz)
	for n in nx * nz:
		var tb := _sinir_taban[n]
		var ad: String = _sinir_yakin_ad[n]
		b[n] = tb if tb < 0 or ad == "" else int(sahip.get(ad, tb))
	# Kare yürüyüşü: hücre kenarlarında krallık değişiyorsa kenar ortalarını birleştir (merdivensiz çizgi)
	var sonuc := PackedVector2Array()
	for j in nz - 1:
		for i in nx - 1:
			var c := [b[j * nx + i], b[j * nx + i + 1], b[(j + 1) * nx + i + 1], b[(j + 1) * nx + i]]
			if c.has(-1) or (c[0] == c[1] and c[1] == c[2] and c[2] == c[3]):
				continue
			var p := Vector2(-YARI.x + i * s, -YARI.y + j * s)
			var orta := [p + Vector2(s * 0.5, 0), p + Vector2(s, s * 0.5), p + Vector2(s * 0.5, s), p + Vector2(0, s * 0.5)]
			var farkli: Array = []
			for e in 4:
				if c[e] != c[(e + 1) % 4]:
					farkli.append(e)
			if farkli.size() == 2:
				sonuc.append(orta[farkli[0]])
				sonuc.append(orta[farkli[1]])
			elif farkli.size() == 4 and c[0] == c[2] and c[1] == c[3]:
				sonuc.append(orta[0])
				sonuc.append(orta[3])
				sonuc.append(orta[1])
				sonuc.append(orta[2])
			else:
				for e in farkli:
					sonuc.append(orta[e])
					sonuc.append(p + Vector2(s, s) * 0.5)
	_sinir_onbellek = sonuc
	_sinir_imza_son = imza
	return sonuc

## Bir noktanın güncel sınır sahibi (test ve arayüz için): -1 su.
func sinir_sahibi(p: Vector2) -> int:
	sinir_parcalari()
	var boy := _sinir_boyut()
	var i := clampi(roundi((p.x + YARI.x) / SINIR_ADIM), 0, boy.x - 1)
	var j := clampi(roundi((p.y + YARI.y) / SINIR_ADIM), 0, boy.y - 1)
	var n := j * boy.x + i
	var tb := _sinir_taban[n]
	var ad: String = _sinir_yakin_ad[n]
	if tb < 0 or ad == "":
		return tb
	var y := yerlesim_bul(ad)
	return tb if y.is_empty() else int(y["krallik"])

## Sığ geçit: nehirden yürüyerek (yavaş) geçilebilir.
func nehirde(p: Vector2) -> bool:
	return _nehirde(p, yukseklik(p.x, p.y))

func _nehirde(p: Vector2, h: float) -> bool:
	return h <= 0.15 and kara_degeri(p.x, p.y) > 0.02 and nehir_uzakligi(p) < 4.0

## Noktanın ait olduğu krallık bölgesi (sınırlar gürültüyle kıvrılır).
func bolge(x: float, z: float) -> int:
	var en := 0
	var en_d := INF
	for i in KRALLIKLAR.size():
		var d: float = Vector2(x, z).distance_to(KRALLIKLAR[i]["merkez"]) + _n2.get_noise_2d(x * 0.8 + i * 173.0, z * 0.8) * 34.0
		if d < en_d:
			en_d = d
			en = i
	return en

## Bölge sınırlarında yumuşak geçiş için krallık ağırlıkları (toplamı 1).
func bolge_agirliklari(x: float, z: float) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(KRALLIKLAR.size())
	var en := INF
	for i in KRALLIKLAR.size():
		d[i] = Vector2(x, z).distance_to(KRALLIKLAR[i]["merkez"]) + _n2.get_noise_2d(x * 0.8 + i * 173.0, z * 0.8) * 34.0
		en = minf(en, d[i])
	var t := 0.0
	for i in d.size():
		d[i] = exp(-(d[i] - en) / 7.0)
		t += d[i]
	for i in d.size():
		d[i] /= t
	return d

## Savaş alanı türü: "ova", "orman", "bozkir", "col", "kar", "volkan", "kiyi"
func biyom(x: float, z: float) -> String:
	return _biyom(x, z, yukseklik(x, z))

func _biyom(x: float, z: float, h: float) -> String:
	var b: String = KRALLIKLAR[bolge(x, z)]["biyom"]
	if b == "volkan" or b == "col":
		return b
	if h > 10.0 or (b == "dag" and h > 7.0):
		return "kar"
	return b

func kara_mi(p: Vector2) -> bool:
	return yukseklik(p.x, p.y) > 0.15

## Yürünemez: deniz ve karlı zirveler.
func gecilir_mi(p: Vector2) -> bool:
	if absf(p.x) > YARI.x - 1.0 or absf(p.y) > YARI.y - 1.0:
		return false  # arazi haritanın dışında da sürüyor, ordular çıkmasın
	var h := yukseklik(p.x, p.y)
	return (h > 0.15 and h < 13.0) or _nehirde(p, h)

func izgara_hazirla() -> void:
	if izgara != null:
		return
	izgara = AStarGrid2D.new()
	izgara.region = Rect2i(0, 0, int(YARI.x * 2 / HUCRE), int(YARI.y * 2 / HUCRE))
	izgara.cell_size = Vector2(HUCRE, HUCRE)
	izgara.offset = -YARI + Vector2(HUCRE, HUCRE) * 0.5
	izgara.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	izgara.update()
	# Deniz de bu hücre merkezlerini kullanır. İlk limanda araziyi tekrar tarama.
	var kiyi := PackedFloat32Array()
	if olcek > 1.0:
		kiyi.resize(izgara.region.get_area())
	for j in izgara.region.size.y:
		for i in izgara.region.size.x:
			var p := izgara.offset + Vector2(i, j) * HUCRE
			var v := kara_degeri(p.x, p.y)
			if not kiyi.is_empty():
				kiyi[j * izgara.region.size.x + i] = v
			var h := _yuzey_yuksekligi(p.x, p.y, v)
			if not ((h > 0.15 and h < 13.0) or _nehirde(p, h)):
				izgara.set_point_solid(Vector2i(i, j), true)
			else:
				var b := _biyom(p.x, p.y, h)
				izgara.set_point_weight_scale(Vector2i(i, j), 4.0 if h <= 0.15 else 1.0 + maxf(0.0, h - 4.0) * 0.25 + (0.4 if b == "orman" else 0.0))
	deniz.kiyi_degerleri = kiyi
	# Köprü hücreleri sığ geçitten hızlı: normal yol ağırlığı
	for k in kopruler():
		var a: Vector2 = k["a"]
		var n := int(a.distance_to(k["b"]) / (HUCRE * 0.5)) + 1
		for s in n + 1:
			var c := hucre(a.lerp(k["b"], float(s) / n))
			izgara.set_point_solid(c, false)
			izgara.set_point_weight_scale(c, 1.0)

	if olcek > 1.0:
		# Yalnız ana geçit ağına bağlı hücrelere yerleşim ve keşif noktası koy.
		var boy := izgara.region.size
		ana_kara.resize(boy.x * boy.y)
		var ilk := _acik_hucre(hucre(Vector2(54, 12)))
		var kuyruk: Array[Vector2i] = [ilk]
		ana_kara[ilk.y * boy.x + ilk.x] = 1
		var sira := 0
		while sira < kuyruk.size():
			var c := kuyruk[sira]
			sira += 1
			for yon in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q: Vector2i = c + yon
				var no := q.y * boy.x + q.x
				if izgara.is_in_boundsv(q) and not ana_kara[no] and not izgara.is_point_solid(q):
					ana_kara[no] = 1
					kuyruk.append(q)

func bagli_mi(p: Vector2) -> bool:
	if olcek == 1.0:
		return true
	izgara_hazirla()
	var c := hucre(p)
	return ana_kara[c.y * izgara.region.size.x + c.x] == 1

func hucre(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x + YARI.x) / HUCRE), 0, izgara.region.size.x - 1), clampi(int((p.y + YARI.y) / HUCRE), 0, izgara.region.size.y - 1))

## En yakın yürünebilir hücre
func _acik_hucre(c: Vector2i) -> Vector2i:
	if not izgara.is_point_solid(c):
		return c
	for r in range(1, 12):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var q := c + Vector2i(di, dj)
				if izgara.is_in_boundsv(q) and not izgara.is_point_solid(q):
					return q
	return c

func yol_bul(a: Vector2, b: Vector2) -> PackedVector2Array:
	izgara_hazirla()
	var ca := _acik_hucre(hucre(a))
	var cb := _acik_hucre(hucre(b))
	if ca == cb:
		# Aynı hücre: doğrudan hedefe yürü.
		return PackedVector2Array([b]) if gecilir_mi(b) else PackedVector2Array([izgara.get_point_position(ca)])
	var yol := izgara.get_point_path(ca, cb, false)
	if yol.size() > 0 and gecilir_mi(b):
		yol[yol.size() - 1] = b
	# Başlangıç hücresinin ortası ordunun gerisinde kalabilir: oraya geri yürümesin
	# (yol her yenilendiğinde ileri geri gidip takılıyordu). Ordu yürünebilir bir
	# yerdeyse yol doğrudan bulunduğu yerden başlar.
	var basta := yol.size() > 0 and gecilir_mi(a)
	if basta:
		yol[0] = a
	# Gereksiz ara noktaları at (düz çizgide yürünebilen)
	var sade := PackedVector2Array()
	if yol.is_empty():
		return sade
	if not basta:
		sade.append(yol[0])
	var i := 0
	while i < yol.size() - 1:
		var j := mini(i + 16, yol.size() - 1) if olcek > 1.0 else yol.size() - 1
		while j > i + 1 and not _duz_gecilir(yol[i], yol[j]):
			j -= 1
		sade.append(yol[j])
		i = j
	return sade

func _duz_gecilir(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / (HUCRE * 0.5)) + 1
	for k in n + 1:
		var c := hucre(a.lerp(b, float(k) / n))
		if izgara.is_point_solid(c) or izgara.get_point_weight_scale(c) > 2.0:
			return false
	return true

# ---------------------------------------------------------------- yeni oyun

func yeni_oyun(bas: String, krallik := -1, hemen_kaydet := true, gecmis_ := "") -> void:
	_atlas_sec(true)
	gecmis = Gecmis.dogrula(gecmis_)
	seed(int(Time.get_unix_time_from_system()))
	aktif = true
	baslangic = bas
	oyuncu_krallik = krallik if bas == "lord" else -1
	statu = {"lord": "vasal", "haydut": "haydut"}.get(bas, "bagimsiz")
	elci_gunleri.clear()
	_ittifak_sil()
	savaslar = []
	for s in SAVASLAR:
		savaslar.append([s[0], s[1], 1, 0, 0])
	iliski = []
	for i in KRALLIKLAR.size() + 2:  # oyuncunun krallığı ve asi taraf da sayılır
		iliski.append(0)
	if krallik >= 0:
		iliski[krallik] = 30
	kisisel_dusman = []
	yikik = []
	oyuncu_krallik_adi = ""
	yoldaslar = []
	_kimlik_yukle({})
	soy = []
	yasa = ""
	destek = 60
	oylama_gunu = -10
	es = {}
	gorevler = []
	kesif = {}
	ikmal = {}
	sifa = {}
	ticaret = {}
	altin = Gecmis.bilgi().get("altin", BASLANGICLAR[bas]["altin"])
	maliye = {}
	casusluk = {}
	icsavas = {}
	hafiza = {}
	hikaye = {}
	isler = {}
	kanun = {}
	imparator = {}
	zafer = {}
	denge = {}
	tarih = []
	kamp = {}
	ozel_esya = {}
	demirci = {}
	kusatma = {}
	savunma = {}
	sampiyona = {}
	Aile.baslat()
	taht = {}
	soylular = {}
	diplomasi = {}
	saat = 8.0
	_akis_yollari.clear()
	yerlesimler.clear()
	_kultur_doygunluk = PackedFloat32Array()
	ordular.clear()
	olaylar.clear()
	gunluk = []
	if has_meta("sonuc"):
		remove_meta("sonuc")
	sonraki_id = 1
	bekleyen_savas = {}
	yiyecek = 30.0
	moral = 70.0
	un = Gecmis.bilgi().get("un", 0 if bas != "lord" else 40)
	_son_gun = 1
	can_yuzde = 100.0
	_gelisim_baslat(bas)
	izgara_hazirla()
	_yerlesimleri_kur()
	for y in yerlesimler:
		_gonullu_yenile(y, true)
	for k in KRALLIKLAR.size():
		for l in DunyaKatalogu.LORD_HEDEF:
			_lord_cikar(k, l, true)
	for i in 12:
		_haydut_cikar()
	# Oyuncu
	var bas_yeri: Dictionary
	match bas:
		"lord":
			var koyler := yerlesimler.filter(func(y): return y["krallik"] == krallik and y["tur"] == "koy")
			bas_yeri = koyler[0]
			bas_yeri["sahip"] = "Sen"
		"haydut":
			bas_yeri = {"konum": _bos_kara(Atlas.YERLER[4][10], 30.0)}
		_:
			var ks := clampi(oyuncu_koken, 0, KRALLIKLAR.size() - 1)
			var sehirler := yerlesimler.filter(func(y): return y["krallik"] == ks and y["tur"] == "sehir")
			if sehirler.is_empty():
				sehirler = yerlesimler.filter(func(y): return y["tur"] == "sehir")
			bas_yeri = sehirler[0]
	var o := _ordu("oyuncu", "Senin ordun", oyuncu_krallik, bas_yeri["konum"] + Vector2(3, 3), Gecmis.bilgi().get("birlik", BASLANGICLAR[bas]["birlik"]).duplicate())
	o["id"] = 0
	o["kademe"] = {}
	o["tecrube"] = {"piyade": 0.0, "okcu": 0.0, "suvari": 0.0, "atli_okcu": 0.0}
	o["yuk"] = {}
	o["katir"] = 0
	if bas == "tuccar":
		o["katir"] = 4
		o["yuk"] = {"baharat": 10, "tuz": 10}
	kademe_esitle(o)
	ordular.push_front(o)
	Ikmal.durum()["bozulma"] = true
	_sinirlari_kur()
	yol_agi.kur()
	for i in 3:
		_turnuva_ac()
	haber("Gün 1: Yolculuğun başlıyor. " + Gecmis.bilgi().get("tarif", BASLANGICLAR[bas]["tarif"]))
	if hemen_kaydet:
		kaydet()

func _bos_kara(merkez: Vector2, r: float) -> Vector2:
	for i in 200:
		var p := merkez + Vector2(randf_range(-r, r), randf_range(-r, r))
		if gecilir_mi(p) and yukseklik(p.x, p.y) < 6.0:
			return p
	return merkez

const ESKI_SINIR_KOYLERI := [
	["Sazlı Geçit", 0, Vector2(-128, -18)],
	["Yelkonak", 3, Vector2(102, -48)],
	["Kırkçeşme", 7, Vector2(-2, -44)]
]

## Sonradan eklenen sınır köyleri ve kampları: üretilen yerleşimler bunların üstüne binmesin.
func _sinir_noktalari() -> Array[Vector2]:
	var s: Array[Vector2] = []
	for v in SINIR_KOYLERI:
		s.append(v[2])
		s.append(v[2] + Vector2(12, 12))
	return s

## Eski kayıtların ticaret yolları yerleşim indekslerine bağlı. Yalnız sona ekle.
func _sinirlari_kur() -> void:
	for veri in SINIR_KOYLERI:
		if not yerlesim_bul(veri[0]).is_empty():
			continue
		var merkez := yerlesim_bul(YER_ADLARI[veri[1]][0])
		if merkez.is_empty():
			continue
		var y := {"ad": veri[0], "tur": "koy", "krallik": merkez.krallik,
			"konum": veri[2], "sahip": merkez.sahip, "kamp_var": true}
		_gonullu_yenile(y, true)
		yerlesimler.append(y)
		var kamp := _ordu("haydut", y.ad + " haydut kampı", -1, y.konum + Vector2(12, 12),
			{"piyade": 12, "okcu": 6, "suvari": 0, "atli_okcu": 0})
		kamp["kamp_koyu"] = y.ad
		ordular.append(kamp)

const KesifOlayi := preload("res://kod/kampanya/kesif_olayi.gd")

func kesfet(y: Dictionary) -> String:
	if y.has("kesif_gunu") or (oyuncu().konum as Vector2).distance_to(y.konum) > 6.0:
		return ""
	var sira := yerlesimler.find(y)
	if sira < 0 or not is_same(yerlesimler[sira], y):
		return ""
	y["kesif_gunu"] = gun()
	var olay := KesifOlayi.sec(gun(), sira)
	var once := moral
	altin += olay.altin
	moral = minf(100.0, moral + olay.moral)
	var adet := 0
	for yer in yerlesimler:
		if yer.has("kesif_gunu"):
			adet += 1
	yetenek_kazan("izcilik", 8.0)
	var sonuc := "%s keşfedildi (%d/%d)." % [y.ad, adet, yerlesimler.size()]
	sonuc += " %s (+%d altın, +%.1f moral)" % [olay.metin, olay.altin, moral - once]
	haber(sonuc)
	return sonuc

func _yerlesimleri_kur() -> void:
	# İndeksle tutulan ticaret ve görev verileri için önce eski adlar, sonra ek adlar.
	var turler := ["sehir", "kale", "koy", "sehir", "koy", "kale", "koy", "koy", "sehir", "koy"]
	var sira := [0, 4, 10, 1, 11, 5, 12, 13, 2, 14]
	for k in KRALLIKLAR.size():
		for i in YER_ADLARI[k].size():
			yerlesimler.append({"ad": YER_ADLARI[k][i], "tur": turler[i], "krallik": k,
				"konum": Atlas.YERLER[k][sira[i]], "sahip": LORDLAR[k][i % 3]})
	for k in KRALLIKLAR.size():
		var lord := 0
		var kullanilan := sira.slice(0, YER_ADLARI[k].size())
		for grup in [["sehir", 0, 4], ["kale", 4, 10], ["koy", 10, 25]]:
			var adlar := DunyaKatalogu.yer_adlari(k, grup[0])
			var i := 0
			for no in range(grup[1], grup[2]):
				if no in kullanilan:
					continue
				yerlesimler.append({"ad": adlar[i], "tur": grup[0], "krallik": k,
					"konum": Atlas.YERLER[k][no], "sahip": lord_adi(k, LORDLAR[k].size() + lord)})
				i += 1
				lord = (lord + 1) % DunyaKatalogu.lord_adlari(k).size()
	var serbest := DunyaKatalogu.bagimsiz_adlari()
	for i in serbest.size():
		var p: Vector2 = Atlas.BAGIMSIZ[i]
		yerlesimler.append({"ad": serbest[i], "tur": "koy", "krallik": bolge(p.x, p.y),
			"konum": p, "sahip": serbest[i] + " Meclisi", "bagimsiz": true})

func _ordu(tur: String, ad: String, krallik: int, konum: Vector2, birlik: Dictionary) -> Dictionary:
	var o := {"id": sonraki_id, "ad": ad, "tur": tur, "krallik": krallik, "konum": konum, "hedef": konum,
		"yol": PackedVector2Array(), "birlik": birlik, "durum": "bekle", "bekle": randf_range(0.0, 10.0), "takip": -1,
		"kacis": 0.0, "dirilis": 0.0, "lord_no": -1}
	sonraki_id += 1
	return o

func krallik_birligi(k: int, sayi: int) -> Dictionary:
	var oran: Array = kr(k)["oran"]
	var b := {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var turler := ["piyade", "okcu", "suvari", "atli_okcu"]
	for i in 4:
		b[turler[i]] = int(round(sayi * oran[i]))
	return b

## Lord adı: ilk üç indeks mevcut LORDLAR'dan, sonrası DunyaKatalogu ek adlarından.
func lord_adi(k: int, l: int) -> String:
	var mevcut: Array = LORDLAR[k]
	if l < mevcut.size():
		return mevcut[l]
	var ek := DunyaKatalogu.lord_adlari(k)
	return ek[(l - mevcut.size()) % ek.size()] if not ek.is_empty() else mevcut[l % mevcut.size()]

## Ek lordlar (lord_no >= 3) küçük bölük sahibidir: krallık gücü ve savaş temposu 24 lordlu dengeye yakın kalır.
const LORD_ASKER := 70
const EK_LORD_ASKER := 25

func ek_lord(d: Dictionary) -> bool:
	return int(d.get("lord_no", -1)) >= 3

func lord_asker_siniri(d: Dictionary) -> int:
	var n: int = EK_LORD_ASKER if ek_lord(d) else LORD_ASKER
	return maxi(10, n + int(Yonetim.etki("lord_asker")) + (5 if Soylular.bag(d["ad"]) >= 75.0 else 0)) if d["krallik"] == OYUNCU_K else n

func lord_donus_askeri(d: Dictionary) -> int:
	return 12 if ek_lord(d) else 20

func _lord_cikar(k: int, l: int, ilk: bool) -> void:
	var evler := yerlesimler.filter(func(y): return yer_krallik(y) == k)
	var ev: Dictionary = evler[l % evler.size()] if ilk else evler[0]
	var sayi := randi_range(28, 48) if ilk else 18
	if l >= LORDLAR[k].size():
		sayi = randi_range(14, 24) if ilk else 12  # ek lordlar küçük bölük: mobilde ordu maliyeti düşük
	if l == 0:
		sayi += 12
	var o := _ordu("lord", lord_adi(k, l), k, ev["konum"] + Vector2(randf_range(-4, 4), randf_range(-4, 4)), krallik_birligi(k, sayi))
	o["lord_no"] = l
	ordular.append(o)

const HAYDUT_ADLARI := {"orman": "Orman eşkıyaları", "kar": "Dağ haydutları", "dag": "Dağ haydutları", "col": "Çöl akıncıları",
	"bozkir": "Bozkır yağmacıları", "kiyi": "Deniz yağmacıları", "volkan": "Kül haydutları", "ova": "Yol kesiciler"}

func _haydut_cikar() -> void:
	# Çeteler yaşayan gizli kamplardan çıkar; bütün kamplar yıkıldıysa yeni çete yok
	var p := Kesif.cikis_noktasi()
	if p == Vector2.INF:
		return
	if not gecilir_mi(p):
		p = _bos_kara(p, 6.0)
	var b := biyom(p.x, p.y)
	var sayi := randi_range(6, 18)
	var birlik := {"piyade": int(sayi * 0.7), "okcu": sayi - int(sayi * 0.7), "suvari": 0, "atli_okcu": 0}
	if b == "bozkir" or b == "col":
		birlik["atli_okcu"] = randi_range(1, 4)
	ordular.append(_ordu("haydut", HAYDUT_ADLARI.get(b, "Haydutlar"), -1, p, birlik))

# ---------------------------------------------------------------- ilişkiler ve güç

func savasta(a: int, b: int) -> bool:
	return _savas_kaydi(a, b).size() > 0

func _savas_kaydi(a: int, b: int) -> Array:
	for s in savaslar:
		if (s[0] == a and s[1] == b) or (s[0] == b and s[1] == a):
			return s
	return []

## Oyuncu bu krallıkla düşman mı? (krallığı üzerinden ya da kendi başına)
func oyuncuya_dusman(k: int) -> bool:
	if k < 0:
		return false
	if statu == "haydut":
		return true
	if oyuncu_krallik >= 0:
		return savasta(oyuncu_krallik, k)
	return kisisel_dusman.has(k) or Kanun.azili(k)

func dusman_mi(a: Dictionary, b: Dictionary) -> bool:
	var ta: String = a["tur"]
	var tb: String = b["tur"]
	if ta == "haydut" and tb == "haydut":
		return false
	if (ta == "oyuncu" or ta == "kervan") and (tb == "oyuncu" or tb == "kervan"):
		return false
	if ta == "oyuncu" or tb == "oyuncu" or ta == "kervan" or tb == "kervan":
		var digeri := b if (ta == "oyuncu" or ta == "kervan") else a
		if statu == "haydut":
			return digeri["tur"] != "haydut" or digeri.has("sabit") or digeri.has("avci")
		if digeri["tur"] == "haydut":
			return true
		return oyuncuya_dusman(digeri["krallik"])
	if ta == "haydut" or tb == "haydut":
		# Haraç avcılarıyla uğraşmak haminin işidir, lordlar karışmaz
		for d in [a, b]:
			if d.has("himaye_avi") or d.has("ayaklanma") or d.has("sabit") or d.has("avci"):  # bunlar oyuncunun meselesi
				return false
		return true
	return savasta(a["krallik"], b["krallik"])

static func toplam(b: Dictionary) -> int:
	var t := 0
	for k in b:
		t += int(b[k])
	return t

## Krallık başına stratejik mal doygunluğu (0..1). Günde bir hesaplanır, kayda girmez.
var _kultur_doygunluk := PackedFloat32Array()

func kultur_doygunlugu(k: int) -> float:
	k = IcSavas.kok(k)
	if k < 0 or k >= KRALLIKLAR.size():
		return 0.0
	if _kultur_doygunluk.size() != KRALLIKLAR.size():
		kultur_doygunlugu_hesapla()
	return _kultur_doygunluk[k]

func kultur_doygunlugu_hesapla() -> void:
	_kultur_doygunluk.resize(KRALLIKLAR.size())
	for k in KRALLIKLAR.size():
		var mal: String = Kultur.uzmanlik(k)["mal"]
		var toplam_oran := 0.0
		var n := 0
		for y in yerlesimler:
			if yer_krallik(y) != k or y["tur"] == "koy" or not pazar_var(y):
				continue
			pazar_hazirla(y)  # deterministik ve tekrar güvenli; açılmamış pazar ilk kez kurulur
			if not (y["stok"] is Dictionary):
				continue
			var hedef := _stok_hedefi(y, mal)
			if hedef <= 0.0:
				continue
			toplam_oran += minf(1.0, _stok(y, mal) / hedef)
			n += 1
		_kultur_doygunluk[k] = toplam_oran / n if n > 0 else 0.5

## Birlik türünün kültür çarpanı (1.0 = bonus yok).
func kultur_carpani(k: int, tur: String) -> float:
	k = IcSavas.kok(k)
	if k < 0 or k >= KRALLIKLAR.size():
		return 1.0
	return 1.0 + Kultur.bonus(k, tur, kultur_doygunlugu(k))

func guc(o: Dictionary) -> float:
	var g := 0.0
	# Oyuncu ordusunun "krallik" alanı başlangıçta kalır; güncel bağlılık oyuncu_krallik'tedir
	var kk: int = oyuncu_krallik if o.get("tur") == "oyuncu" else (int(o.get("krallik", -1)) if o.get("tur") != "haydut" else -1)
	var ok := Ikmal.ok_gucu(o) if o["tur"] == "oyuncu" else 1.0
	for k in o["birlik"]:
		g += float(o["birlik"][k]) * GUC[k] * kultur_carpani(kk, k) * (ok if k in ["okcu", "atli_okcu"] else 1.0) * (Yoldas.guc_carpani(k) if o["tur"] == "oyuncu" else 1.0)
	if o.has("kademe"):
		kademe_esitle(o)
		for k in o["kademe"]:
			g += (float(o["kademe"][k][1]) * KADEME_GUC[1] + float(o["kademe"][k][2]) * KADEME_GUC[2]) * GUC[k] * kultur_carpani(kk, k) * (Yoldas.guc_carpani(k) if o["tur"] == "oyuncu" else 1.0)
		g += Birlikler.ek_guc(o, kk)
		g *= Birlikler.komutan_carpani(o)
	var beceri := 0.4 if o["tur"] == "haydut" else (0.55 if o["krallik"] < 0 else float(kr(o["krallik"])["beceri"]))
	if o["tur"] == "oyuncu":
		g *= Ikmal.guc_carpani() * Kamp.carpan("guc")
		g += 4.0
		g *= (1.0 + yetenek_al("taktik") * 0.004) * (1.0 + perk("taktik_guc"))
	return g * (0.6 + beceri)

func hiz(o: Dictionary) -> float:
	return biyom_hizi(o, biyom(o["konum"].x, o["konum"].y)) * yol_agi.carpan(o["konum"])

func biyom_hizi(o: Dictionary, b: String) -> float:
	var t := maxi(1, toplam(o["birlik"]))
	var atli := float(o["birlik"]["suvari"] + o["birlik"]["atli_okcu"]) / t
	if o["tur"] == "oyuncu":
		atli += float(Ikmal.binekli(o)) / t
	var v := 4.2 + atli * 1.6 - clampf((t - 20) * 0.012, 0.0, 0.9)
	if o["tur"] == "haydut":
		v += 0.3
	if o["tur"] == "oyuncu":
		v += 0.4
		if mizac == "atılgan":
			v *= 1.05
		v *= yuk_carpani(o) * Gecmis.artis("hiz") * (1.0 + perk("harita_hiz") + ozellik_al("kurnazlik") * 0.01)
	if (b == "orman" or b == "kar") and not (o["tur"] == "oyuncu" and Gecmis.etki(b) > 0.0):
		v *= 0.8
	if o["tur"] == "oyuncu":
		v *= Ikmal.hiz_carpani(b) * Sifa.hiz_carpani(o) * Kamp.carpan("hiz")
	return v

func oyuncu() -> Dictionary:
	return ordular[0]

func ordu_bul(id: int) -> Dictionary:
	for o in ordular:
		if o["id"] == id:
			return o
	return {}

func renk(o: Dictionary) -> Color:
	match o["tur"]:
		"haydut": return Color("4a4238")
		"oyuncu", "kervan":
			if oyuncu_krallik >= 0: return kr(oyuncu_krallik)["renk"]
			return oyuncu_renk
	return kr(o["krallik"])["renk"]

func model(o: Dictionary) -> String:
	if o["krallik"] >= 0:
		return kr(o["krallik"])["model"]
	return "sovalye" if o["tur"] == "haydut" else "paladin"

func gun() -> int:
	return int(saat / 24.0) + 1

func haber(metin: String) -> void:
	Tarihce.yaz(metin)
	gunluk.push_front(metin)
	if gunluk.size() > 150:
		gunluk.pop_back()
	olaylar.push_front(metin)
	if olaylar.size() > 6:
		olaylar.pop_back()

# ---------------------------------------------------------------- otomatik çözüm

## İki ordu arasında savaşı hesaplar; kayıpları uygular. Kazanan a ise true.
func otomatik_coz(a: Dictionary, b: Dictionary, b_carpan := 1.0, oyuncunun := false) -> bool:
	var ga := guc(a)
	var gb := guc(b) * b_carpan
	var ba := toplam(a["birlik"])
	var bb := toplam(b["birlik"])
	var tur := 0
	# Her turda yukarı yuvarlamak küçük savaşta kaybı ikiye katlıyordu; oyuncunun savaşlarında kesirler birikir.
	# Lordlar arası savaş aynı kalır: dünya dengesi 10.000 günlük simülasyonla buna göre ölçüldü.
	# oyuncunun: oyuncu ordusu lord ya da garnizon kılığında (sur savunması, isyan bastırma) dövüşüyorsa.
	var biriktir: bool = oyuncunun or a["tur"] == "oyuncu" or b["tur"] == "oyuncu"
	var artik := [0.0, 0.0]
	while tur < 40:
		tur += 1
		var kay := [gb / maxf(1.0, ga + gb) * maxf(ba, bb) * randf_range(0.05, 0.12), ga / maxf(1.0, ga + gb) * maxf(ba, bb) * randf_range(0.05, 0.12)]
		if biriktir:
			for i in 2:
				artik[i] += kay[i]
				kay[i] = floorf(artik[i])
				artik[i] -= kay[i]
		_kayip(a, int(ceil(kay[0])))
		_kayip(b, int(ceil(kay[1])))
		ga = guc(a)
		gb = guc(b) * b_carpan
		# Dörtte birinin altına düşen taraf bozulur
		if toplam(a["birlik"]) <= ba * 0.25 or toplam(b["birlik"]) <= bb * 0.25:
			break
	var a_kazandi := ga / maxf(1, ba) * ba >= gb / maxf(1, bb) * bb
	if toplam(a["birlik"]) <= ba * 0.25 and toplam(b["birlik"]) > bb * 0.25:
		a_kazandi = false
	elif toplam(b["birlik"]) <= bb * 0.25 and toplam(a["birlik"]) > ba * 0.25:
		a_kazandi = true
	return a_kazandi

func _kayip(o: Dictionary, n: int) -> void:
	for i in n:
		var adaylar := []
		for k in o["birlik"]:
			for j in int(o["birlik"][k]):
				adaylar.append(k)
		if adaylar.is_empty():
			return
		var k: String = adaylar[randi() % adaylar.size()]
		o["birlik"][k] = int(o["birlik"][k]) - 1

## Birliğin her türünden aynı oranda kayıp
func oranla_kayip(o: Dictionary, oran: float) -> void:
	for k in o["birlik"]:
		var n := int(o["birlik"][k])
		o["birlik"][k] = n - int(round(n * clampf(oran, 0.0, 1.0)))

## Yenilen ordu: lordsa başkentinde günler sonra yeniden toplanır, haydutsa dağılır.
func yenildi(o: Dictionary) -> void:
	if o["tur"] == "lord":
		o["durum"] = "yenik"
		o["dirilis"] = saat + 72.0
		for k in o["birlik"]:
			o["birlik"][k] = 0
	elif o["tur"] != "oyuncu":
		if o.has("gorev") and not o.get("oyuncu_yendi", false):
			o["birlik"] = (o["gorev_birlik"] as Dictionary).duplicate()
			o["konum"] = _bos_kara(o["konum"], 25.0)
			o["yol"] = PackedVector2Array()
			return
		if o.get("taht", false):
			destek = 50
			haber("İsyan bastırıldı. Vergi gelirlerin normale döndü.")
		if o.has("ayaklanma"):
			Halk.bastirildi(o)
		if o.has("kamp_koyu"):
			var koy := yerlesim_bul(o.kamp_koyu)
			if not koy.is_empty() and koy.get("kamp_var", false):
				koy["kamp_var"] = false
				koy["refah"] = minf(608.0, refah(koy) + 50.0)
				haber("%s dağıtıldı. Halk köye geri dönüyor." % o.ad)
		if o.has("gizli_kamp") and o.get("oyuncu_yendi_kamp", false):
			Kesif.kamp_yikildi(int(o["gizli_kamp"]))
		if o["tur"] == "kervan":
			haber("Gün %d: %s yağmalandı! Kuruluşundan beri sana %d altın getirmişti." % [gun(), o["ad"], int(o.get("kar", 0))])
		ordular.erase(o)

# ---------------------------------------------------------------- kayıt

func _kayit_verisi() -> Dictionary:
	return {"gecmis": gecmis, "aile": aile, "hafiza": hafiza, "hikaye": hikaye, "isler": isler, "kanun": kanun, "imparator": imparator, "zafer": zafer, "denge": denge, "tarih": tarih, "kamp": kamp, "ozel_esya": ozel_esya, "demirci": demirci, "kusatma": kusatma, "savunma": savunma, "sampiyona": sampiyona, "meslek": meslek, "mizac": mizac, "ustalik": ustalik,
		"yasa": yasa, "destek": destek, "oylama_gunu": oylama_gunu, "soy": soy, "es": es, "oyuncu_adi": oyuncu_adi, "oyuncu_model": oyuncu_model, "oyuncu_renk": oyuncu_renk, "oyuncu_renk2": oyuncu_renk2, "oyuncu_simge": oyuncu_simge,
		"oyuncu_gorunus": oyuncu_gorunus, "oyuncu_hikaye": oyuncu_hikaye, "oyuncu_koken": oyuncu_koken, "gorevler": gorevler, "kesif": kesif, "ikmal": ikmal, "sifa": sifa, "ticaret": ticaret, "maliye": maliye, "taht": taht, "soylular": soylular, "diplomasi": diplomasi, "casusluk": casusluk, "icsavas": icsavas,
		"ozet": {"ad": oyuncu_adi, "gun": gun(), "altin": altin, "asker": toplam(oyuncu()["birlik"]) if not ordular.is_empty() else 0, "baslangic": baslangic, "gecmis": gecmis, "seviye": seviye},
		"elci_gunleri": elci_gunleri, "muttefik": muttefik, "ittifak_sonu": ittifak_sonu,
		"savaslar": savaslar, "iliski": iliski, "statu": statu, "kisisel_dusman": kisisel_dusman, "yikik": yikik, "oyuncu_krallik_adi": oyuncu_krallik_adi, "yoldaslar": yoldaslar,
		"surum": 3, "atlas": 2 if olcek > 1.0 else 1, "can_yuzde": can_yuzde, "yetenek": yetenek, "yetenek_xp": yetenek_xp, "ozellik": ozellik, "odak": odak, "ozellik_puan": ozellik_puan, "odak_puan": odak_puan, "perk_secim": perk_secim, "seviye": seviye, "tecrube": tecrube, "bos_puan": bos_puan, "ekipman": ekipman, "envanter": envanter, "kusanilan": kusanilan, "turnuvalar": turnuvalar, "turnuva": turnuva, "yiyecek": yiyecek, "moral": moral, "un": un, "son_gun": _son_gun, "baslangic": baslangic, "oyuncu_krallik": oyuncu_krallik, "altin": altin, "saat": saat,
		"yerlesimler": yerlesimler, "ordular": ordular, "sonraki_id": sonraki_id, "olaylar": olaylar, "gunluk": gunluk, "savas_raporu": get_meta("sonuc", ""), "bekleyen_savas": bekleyen_savas}

## Dosya sonundaki imza (0.98): veri baytlarının sha256 özeti. Eski kayıtlarda yoktur, onlar yapısıyla sınanır.
const KAYIT_IMZA := "OSK1"
const KAYIT_KUYRUK := 36

## Dosya biçimi v3 korunur. Kısa/yarıda kalmış bir dosyada get_var çağırma.
func _oku(yol: String) -> Dictionary:
	if not FileAccess.file_exists(yol):
		return {}
	var f := FileAccess.open(yol, FileAccess.READ)
	if f == null or f.get_length() < 8:
		return {}
	return _coz(f.get_buffer(f.get_length()))

func _coz(b: PackedByteArray) -> Dictionary:
	if b.size() < 8:
		return {}
	var n := b.decode_u32(0)
	if n == b.size() - 4 - KAYIT_KUYRUK and b.slice(4 + n, 8 + n).get_string_from_ascii() == KAYIT_IMZA:
		if _sha(b.slice(4, 4 + n)) != b.slice(8 + n):
			return {}
	elif n != b.size() - 4:
		return {}
	var veri = bytes_to_var(b.slice(4, 4 + n))
	return veri if veri is Dictionary else {}

static func _sha(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish()

static func _paketle(d: Dictionary) -> PackedByteArray:
	var v := var_to_bytes(d)
	var b: PackedByteArray = []
	b.resize(4)
	b.encode_u32(0, v.size())
	b.append_array(v)
	b.append_array(KAYIT_IMZA.to_ascii_buffer())
	b.append_array(_sha(v))
	return b

func _uyumlu(d: Dictionary) -> bool:
	if d.get("surum") != 3 or not d.has_all(["yiyecek", "moral", "un", "son_gun", "baslangic",
			"oyuncu_krallik", "altin", "saat", "yerlesimler", "ordular", "sonraki_id", "olaylar", "bekleyen_savas"]):
		return false
	for a in ["yiyecek", "moral", "un", "son_gun", "altin", "saat", "sonraki_id", "oyuncu_krallik"]:
		if not (d[a] is int or d[a] is float) or not is_finite(d[a]):
			return false
	if not d.get("ozet", {}) is Dictionary or not d.get("ekipman", {}) is Dictionary or not d.get("iliski", []) is Array:
		return false
	if not d.ordular is Array or d.ordular.is_empty() or not d.ordular[0] is Dictionary:
		return false
	if not d.ordular[0].has_all(["birlik", "konum"]) or d.ordular[0].get("tur") != "oyuncu":
		return false
	if not d.yerlesimler is Array or d.yerlesimler.is_empty() or not d.olaylar is Array:
		return false
	if not d.ordular.all(func(o): return o is Dictionary) or not d.yerlesimler.all(func(o): return o is Dictionary and o.get("ad") is String and o.get("konum") is Vector2):
		return false
	if not d.get("soy", []) is Array or not d.get("es", {}) is Dictionary:
		return false
	for kayit in d.get("soy", []):
		if not kayit is String:
			return false
	var e: Dictionary = d.get("es", {})
	if not e.is_empty() and (not e.get("ad") is String or not e.get("gun") is int or not e.get("varis") is String):
		return false
	if not d.bekleyen_savas is Dictionary or not d.get("turnuva", {}) is Dictionary:
		return false
	return BASLANGICLAR.has(d.baslangic)

## Ana kayıt ilk tercih. Yarım kalan değiştirmede önce doğrulanmış geçici dosya, sonra yedek.
func _kaynak(y: int) -> Dictionary:
	var yol := yuva_yolu(y)
	for ek in ["", ".yeni", ".yedek"]:
		var veri := _oku(yol + ek)
		if _uyumlu(veri):
			return {"veri": veri, "yol": yol + ek, "kurtarildi": ek != ""}
	return {}

var _uyari: CanvasLayer

func _kayit_hatasi() -> bool:
	if not is_instance_valid(_uyari):
		_uyari = CanvasLayer.new()
		_uyari.layer = 110
		add_child(_uyari)
		var l := Label.new()
		_uyari.add_child(l)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_preset(Control.PRESET_CENTER_TOP)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		l.position.y = 8
		l.text = "Kayıt başarısız. Depolama alanını kontrol edip tekrar dene."
		l.add_theme_color_override("font_color", Color("ffcc8e"))
		l.add_theme_constant_override("outline_size", 7)
		l.add_theme_font_size_override("font_size", 24)
		get_tree().create_timer(6.0).timeout.connect(_uyari.queue_free)
	return false

func kaydet() -> bool:
	if ordular.is_empty() or yerlesimler.is_empty():
		return _kayit_hatasi()
	var yol := yuva_yolu(yuva)
	var ad := ProjectSettings.globalize_path(yol)
	var yeni := ad + ".yeni"
	var yedek := ad + ".yedek"
	if not _gecici_kurtar(yol):
		return _kayit_hatasi()
	var ana_saglam := _uyumlu(_oku(yol))
	var f := FileAccess.open(yol + ".yeni", FileAccess.WRITE)
	if f == null:
		return _kayit_hatasi()
	var basarili := f.store_buffer(_paketle(_kayit_verisi()))
	f.flush()
	var hata := f.get_error()
	f.close()
	if not basarili or hata != OK or not _uyumlu(_oku(yol + ".yeni")):
		DirAccess.remove_absolute(yeni)
		return _kayit_hatasi()
	if ana_saglam:
		_eski_yedekle(yol)
	if ana_saglam and DirAccess.rename_absolute(ad, yedek) != OK:
		return _kayit_hatasi()
	if DirAccess.rename_absolute(yeni, ad) != OK:
		if ana_saglam:
			DirAccess.rename_absolute(yedek, ad)
		return _kayit_hatasi()
	if is_instance_valid(_uyari):
		_uyari.queue_free()
	return true

## Beş oyun gününde bir eski kopya: kötü bir durum kaydedildiyse geri dönülecek yer kalsın.
const ESKI_ARA := 5

func _eski_yedekle(yol: String) -> void:
	var g := gun()
	if _eski_gun.get(yol, -99) == -99:
		var e := _oku(yol + ".eski")
		_eski_gun[yol] = int(float(e["saat"]) / 24.0) + 1 if _uyumlu(e) else -98
	if absi(g - int(_eski_gun[yol])) >= ESKI_ARA and _kopyala(yol, yol + ".eski"):
		_eski_gun[yol] = g

## Yarım kalan değiştirmede tek güncel kopya .yeni olabilir: üstüne yazmadan önce ana ada taşınır.
func _gecici_kurtar(yol: String) -> bool:
	if _uyumlu(_oku(yol)) or not _uyumlu(_oku(yol + ".yeni")):
		return true
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(yol + ".yeni"), ProjectSettings.globalize_path(yol)) == OK

## Önce geçici ada kopyalar ve sınar: yer biterse hedefteki sağlam kopya durur.
func _kopyala(kaynak: String, hedef: String) -> bool:
	var gecici := ProjectSettings.globalize_path(hedef + ".tmp")
	var oldu: bool = DirAccess.copy_absolute(ProjectSettings.globalize_path(kaynak), gecici) == OK and _uyumlu(_oku(hedef + ".tmp"))
	if oldu:
		oldu = DirAccess.rename_absolute(gecici, ProjectSettings.globalize_path(hedef)) == OK
	if not oldu and FileAccess.file_exists(hedef + ".tmp"):
		DirAccess.remove_absolute(gecici)
	return oldu

## Oyuncu başka bir kayda geçerken bırakılan ilerleme: otomatik kayıt bu iki kopyaya dokunmaz.
func _oncekine_al(yol: String) -> bool:
	if not _gecici_kurtar(yol):
		return false
	var ana := FileAccess.get_file_as_bytes(yol) if FileAccess.file_exists(yol) else PackedByteArray()
	if not _uyumlu(_coz(ana)) or (FileAccess.file_exists(yol + ".onceki") and FileAccess.get_file_as_bytes(yol + ".onceki") == ana):
		return true
	if _uyumlu(_oku(yol + ".onceki")) and not _kopyala(yol + ".onceki", yol + ".onceki2"):
		return false
	return _kopyala(yol, yol + ".onceki")

## Yeni kampanyanın ilk kaydı. Yuvadaki eski kampanya "bıraktığın ilerleme" olarak saklanır.
func yeni_kampanya_kaydet() -> bool:
	var yol := yuva_yolu(yuva)
	if not _oncekine_al(yol) or not kaydet():
		return false
	for ek in [".elle", ".eski", ".yedek"]:  # önceki kampanyanın kopyaları yenisininmiş gibi görünmesin
		if FileAccess.file_exists(yol + ek):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(yol + ek))
	_eski_gun.erase(yol)
	return true

var _eski_gun := {}

## Menüdeki Kaydet: otomatik kayıtların üstüne yazmadığı ayrı kopya
func elle_kaydet() -> bool:
	if not kaydet():
		return false
	var yol := yuva_yolu(yuva)
	return _kopyala(yol, yol + ".elle") or _kayit_hatasi()

const YEDEK_ADLARI := {".elle": "Elle kaydettiğin", ".onceki": "Bıraktığın ilerleme", ".onceki2": "Daha önce bıraktığın", ".yedek": "Bir önceki kayıt", ".eski": "Birkaç gün öncesi"}

## Yuvadaki açılabilir kopyalar: [[uzantı, ad, gün, altın, zaman, karakter adı]]
func yedekler(y: int) -> Array:
	var l := []
	for ek: String in YEDEK_ADLARI:
		var d := _oku(yuva_yolu(y) + ek)
		if _uyumlu(d):
			l.append([ek, YEDEK_ADLARI[ek], int(float(d["saat"]) / 24.0) + 1, int(d["altin"]), FileAccess.get_modified_time(yuva_yolu(y) + ek), str(d.get("oyuncu_adi", "Adsız"))])
	return l

## Kopyayı ana kayıt yapar; şimdiki kayıt "bıraktığın ilerleme" olarak kalır.
func yedege_don(y: int, ek: String) -> bool:
	if not YEDEK_ADLARI.has(ek):
		return false
	var f := FileAccess.open(yuva_yolu(y) + ek, FileAccess.READ)
	return f != null and kayit_al(y, f.get_buffer(f.get_length())) == ""

func kayit_baytlari(y: int) -> PackedByteArray:
	var k := _kaynak(y)
	return _paketle(k.veri) if not k.is_empty() else PackedByteArray()

## Dışarıdan gelen kaydı sınar ve yuvaya koyar. Döner: hata ya da ""
func kayit_al(y: int, b: PackedByteArray) -> String:
	var d := _coz(b)
	if not _uyumlu(d):
		return "Bu dosya geçerli bir kayıt değil ya da bozuk."
	var yol := yuva_yolu(y)
	var ad := ProjectSettings.globalize_path(yol)
	if not _oncekine_al(yol):
		return "Kayıt yazılamadı. Depolama alanını kontrol et."
	var f := FileAccess.open(yol + ".yeni", FileAccess.WRITE)
	var yazildi := f != null and f.store_buffer(_paketle(d))
	if f != null:
		f.close()
	if not yazildi:
		if FileAccess.file_exists(yol + ".yeni"):
			DirAccess.remove_absolute(ad + ".yeni")
		return "Kayıt yazılamadı. Depolama alanını kontrol et."
	if not _uyumlu(_oku(yol + ".yeni")):
		DirAccess.remove_absolute(ad + ".yeni")
		return "Kayıt yazılamadı. Depolama alanını kontrol et."
	if _uyumlu(_oku(yol)) and DirAccess.rename_absolute(ad, ad + ".yedek") != OK:
		return "Kayıt yazılamadı. Depolama alanını kontrol et."
	if DirAccess.rename_absolute(ad + ".yeni", ad) != OK:
		return "Kayıt yazılamadı. Depolama alanını kontrol et."
	_eski_gun.erase(yol)
	return ""

func kayit_var(y := -1) -> bool:
	var yol := yuva_yolu(yuva if y < 0 else y)
	return FileAccess.file_exists(yol) or FileAccess.file_exists(yol + ".yedek") or FileAccess.file_exists(yol + ".yeni")

func kayit_sil(y: int) -> void:
	for ek in ["", ".yedek", ".yeni", ".eski", ".elle", ".onceki", ".onceki2", ".eski.tmp", ".elle.tmp", ".onceki.tmp", ".onceki2.tmp"]:
		var yol: String = yuva_yolu(y) + ek
		if FileAccess.file_exists(yol):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(yol))

func yuva_ozeti(y: int) -> Dictionary:
	var kaynak := _kaynak(y)
	if kaynak.is_empty():
		if kayit_var(y):
			return {"ad": "Okunamıyor", "uyumlu": false, "zaman": 0}
		return {}
	var d: Dictionary = kaynak.veri
	var o: Dictionary = d.get("ozet", {"ad": d.get("oyuncu_adi", "Adsız"), "gun": int(float(d.saat) / 24.0) + 1,
		"altin": d.altin, "asker": toplam(d.ordular[0].birlik), "baslangic": d.baslangic, "gecmis": Gecmis.dogrula(d.get("gecmis")), "seviye": d.get("seviye", 1)}).duplicate()
	o["zaman"] = FileAccess.get_modified_time(kaynak.yol)
	o["uyumlu"] = true
	o["yedek"] = kaynak.kurtarildi
	o["savas"] = not d.bekleyen_savas.is_empty()
	return o

func son_yuva() -> int:
	var en := -1
	var t := 0
	for y in range(1, YUVA_SAYISI + 1):
		var o := yuva_ozeti(y)
		if o.get("uyumlu", false) and o.zaman >= t:
			t = o.zaman
			en = y
	return en

## Eksik ya da bozuk keşif verisi boş sayılır; Kesif.durum ilk bakışta yeniden kurar.
func _kesif_dogrula(v) -> Dictionary:
	if not v is Dictionary or not v.has_all(["nokta", "kamp", "gorulen", "bayrak", "olay_saat", "kervan_saat"]):
		return {}
	for a in ["nokta", "kamp", "gorulen", "bayrak"]:
		if not v[a] is Dictionary:
			return {}
	if not v.get("gozcu_yer") is Vector2:
		v["gozcu"] = -1000.0
	return v

func yukle(y := -1) -> bool:
	var hedef := y if y > 0 else yuva
	var kaynak := _kaynak(hedef)
	if kaynak.is_empty():
		return false
	yuva = hedef
	var d: Dictionary = kaynak.veri
	_atlas_sec(d.get("atlas", 1) == 2)
	oyuncu_adi = d.get("oyuncu_adi", "Adsız")
	soy = d.get("soy", [])
	es = d.get("es", {})
	if not es.is_empty() and not es.has("krallik"):  # 0.67 öncesi evlilik: saray, eşin adından bulunur
		for k in KRALLIKLAR.size():
			if Evlilik.teklif(k, soy.size() + 1, 0, 0).ad == es.get("ad", ""):
				es["krallik"] = k
	var kayit_model = d.get("oyuncu_model", "paladin")
	oyuncu_model = String(kayit_model) if kayit_model is String and GorunumProfili.MODELLER.has(kayit_model) else "paladin"
	oyuncu_renk = d.get("oyuncu_renk", Color("41587f"))
	oyuncu_renk2 = d.get("oyuncu_renk2", Color("b3913f"))
	oyuncu_simge = d.get("oyuncu_simge", 0)
	var kayit_gorunus = d.get("oyuncu_gorunus", {})
	oyuncu_gorunus = {}
	if kayit_gorunus is Dictionary and not kayit_gorunus.is_empty():
		var eski: Dictionary = kayit_gorunus.duplicate(true)
		if not eski.has("renk3"):
			eski.renk3 = oyuncu_renk.darkened(0.3)
		oyuncu_gorunus = GorunumProfili.duzelt(eski, oyuncu_model)
	oyuncu_hikaye = d.get("oyuncu_hikaye", "")
	oyuncu_koken = d.get("oyuncu_koken", 7)
	gecmis = Gecmis.dogrula(d.get("gecmis"))
	gorevler = d.get("gorevler", [])
	kesif = _kesif_dogrula(d.get("kesif", {}))
	ikmal = Ikmal.dogrula(d.get("ikmal", {}))
	sifa = Sifa.dogrula(d.get("sifa", {}))
	ticaret = Ticaret.dogrula(d.get("ticaret", {}))
	Kesif.izler = []  # izler kayda yazılmaz: önceki yuvadan kalmasın
	Kesif._iz_haber = {}
	yiyecek = d["yiyecek"]
	moral = d["moral"]
	un = d["un"]
	_son_gun = d["son_gun"]
	baslangic = d["baslangic"]
	oyuncu_krallik = d["oyuncu_krallik"]
	altin = d["altin"]
	saat = d["saat"]
	yasa = d.yasa if d.get("yasa") is String and YASALAR.has(d.yasa) else ""
	destek = clampi(d.destek, 0, 100) if d.get("destek") is int else 60
	oylama_gunu = clampi(d.oylama_gunu, -10, gun()) if d.get("oylama_gunu") is int else -10
	maliye = Maliye.dogrula(d.get("maliye", {}))  # saat yüklendikten sonra
	taht = Yonetim.dogrula(d["taht"]) if d.get("taht") is Dictionary and not d["taht"].is_empty() else {}
	soylular = Soylular.dogrula(d["soylular"]) if d.get("soylular") is Dictionary and not d["soylular"].is_empty() else {}
	diplomasi = Diplomasi.dogrula(d["diplomasi"]) if d.get("diplomasi") is Dictionary and not d["diplomasi"].is_empty() else {}
	casusluk = Casusluk.dogrula(d["casusluk"]) if d.get("casusluk") is Dictionary and not d["casusluk"].is_empty() else {}
	icsavas = IcSavas.dogrula(d.get("icsavas"))
	sampiyona = Turnuva.dogrula(d.get("sampiyona"))
	hafiza = Hafiza.dogrula(d.get("hafiza"))
	hikaye = Hikaye.dogrula(d.get("hikaye"))
	isler = Isler.dogrula(d.get("isler"))
	kanun = Kanun.dogrula(d.get("kanun"))
	imparator = Imparatorluk.dogrula(d.get("imparator"))
	zafer = Zafer.dogrula(d.get("zafer"))
	kamp = Kamp.dogrula(d.get("kamp"))
	denge = DunyaDengesi.dogrula(d.get("denge"))
	aile = Aile.dogrula(d.get("aile"))
	Aile.es_onar()
	yerlesimler = d["yerlesimler"]
	_kultur_doygunluk = PackedFloat32Array()
	ordular = d["ordular"]
	for x in ordular:
		if x.has("kadro"):
			x["kadro"] = Birlikler.dogrula(x["kadro"])
	for yer in yerlesimler:
		Isletme.dogrula(yer)
		Yapi.dogrula(yer)
		Halk.dogrula(yer)
		Kusatma.abluka_dogrula(yer)
		if yer.has("garnizon_kadro"):
			yer["garnizon_kadro"] = Birlikler.dogrula(yer["garnizon_kadro"])
	Halk.sahipsizleri_sil()
	if oyuncu_krallik != OYUNCU_K:  # 0.91 öncesi: taç düşünce sahipsiz krallıkta kalmış lordlar
		var yasayan: Array = range(KRALLIKLAR.size()).filter(func(i): return not d.get("yikik", []).has(i))
		for x in lordlarim():
			_lord_aktar(x, oyuncu_krallik if oyuncu_krallik >= 0 and oyuncu_krallik < KRALLIKLAR.size() else yasayan[absi(hash(x["ad"])) % yasayan.size()])
	for x in ordular:
		if x.has("hikaye"):
			x["sabit"] = true  # 0.80 kayıtları
	Hikaye.sahipsizleri_sil()
	Isler.onar()
	DunyaDengesi.sinira_al()
	kusatma = Kusatma.dogrula(d.get("kusatma"))
	savunma = Kusatma.savunma_dogrula(d.get("savunma"))
	sonraki_id = d["sonraki_id"]
	olaylar = d["olaylar"]
	gunluk = d.get("gunluk", olaylar.duplicate())
	tarih = Tarihce.dogrula(d.get("tarih"), gunluk)
	bekleyen_savas = d["bekleyen_savas"]
	# Sonuç ekranında kapanan oyunda rapor penceresi haritada yine çıksın
	var rapor = d.get("savas_raporu", "")
	if rapor is String and rapor != "":
		set_meta("sonuc", rapor)
	elif has_meta("sonuc"):
		remove_meta("sonuc")
	statu = d.get("statu", {"lord": "vasal", "haydut": "haydut"}.get(baslangic, "bagimsiz"))
	savaslar = d.get("savaslar", SAVASLAR.map(func(x): return [x[0], x[1], 1, 0, 0]))
	iliski = d.get("iliski", [0, 0, 0, 0, 0, 0, 0, 0, 0])
	kisisel_dusman = d.get("kisisel_dusman", [])
	yikik = d.get("yikik", [])
	elci_gunleri = {}
	var ziyaretler = d.get("elci_gunleri", {})
	if ziyaretler is Dictionary:
		for k in KRALLIKLAR.size():
			if ziyaretler.get(k) is int:
				elci_gunleri[k] = clampi(ziyaretler[k], -1, gun())
	muttefik = int(d.get("muttefik", -1))
	ittifak_sonu = int(d.get("ittifak_sonu", 0))
	if ittifak_kalan() == 0:
		_ittifak_sil()
	oyuncu_krallik_adi = d.get("oyuncu_krallik_adi", "")
	for k in yikik:  # 0.81 ve öncesinde yıkılış günü tutulmuyordu; prensin devraldığı krallık doğmaz
		if not denge["yikildi"].has(k) and kr(k)["ad"] != oyuncu_krallik_adi and oyuncu_krallik_adi != "Yeni " + kr(k)["ad"]:
			denge["yikildi"][k] = gun()
	yoldaslar = Yoldas.dogrula(d.get("yoldaslar", []))
	can_yuzde = d.get("can_yuzde", 100.0)
	yetenek = d.get("yetenek", {})
	_kimlik_yukle(d)
	yetenek_xp = d.get("yetenek_xp", {})
	seviye = d.get("seviye", 1)
	tecrube = d.get("tecrube", 0.0)
	bos_puan = d.get("bos_puan", 0)
	ozellik = d.get("ozellik", {})
	odak = d.get("odak", {})
	ozellik_puan = d.get("ozellik_puan", 0)
	odak_puan = d.get("odak_puan", 0)
	perk_secim = {}
	if d.get("perk_secim") is Dictionary:
		for ad in PERKLER:
			var eski = d.perk_secim.get(ad)
			if not eski is Array:
				continue
			var secimler := [-1, -1, -1, -1]
			for i in mini(eski.size(), secimler.size()):
				if eski[i] is int and eski[i] in [0, 1]:
					secimler[i] = eski[i]
			perk_secim[ad] = secimler
	if ozellik.is_empty():
		_ozellik_baslat(baslangic)
	ekipman = d.get("ekipman", {"silah": 0, "zirh": 0, "migfer": 0, "at": 0})
	envanter = d.get("envanter", {})
	kusanilan = d.get("kusanilan", {})
	ozel_esya = Demirci.esya_dogrula(d.get("ozel_esya"))
	demirci = Demirci.dogrula(d.get("demirci"))
	Demirci.onar()
	if kusanilan.is_empty():
		_esya_gecis()
	turnuvalar = d.get("turnuvalar", {})
	turnuva = d.get("turnuva", {})
	_sinirlari_kur()
	if kaynak.kurtarildi:
		haber("Gün %d: Kayıt yedekten kurtarıldı." % gun())
	if not turnuva.is_empty() and not _turnuva_gecerli():
		turnuva = {}
		haber("Eski veya eksik turnuva kaydı kapatıldı. Kampanyan devam ediyor.")
	if bekleyen_savas.get("turnuva", false) or bekleyen_savas.get("kurulum", {}).get("turnuva", false):
		bekleyen_savas = {}
	if not turnuva.is_empty():
		bekleyen_savas = {"turnuva": true, "kurulum": turnuva_kurulumu()}
	elif not bekleyen_savas.is_empty() and not bekleyen_savas.get("kurulum", {}).has("biyom"):
		bekleyen_savas = {}
	IcSavas.onar()
	aktif = true
	izgara_hazirla()
	yol_agi.kur()
	return true

# ---------------------------------------------------------------- savaş sahnesi ile bağlantı

const VARSAYILAN_BOLUK := [["mizrak", 0.3], ["kilic", 0.45], ["balta", 0.25]]
const HAYDUT_BOLUK := [["balta", 0.4], ["kilic", 0.4], ["iki_elli", 0.2]]

func _boluk(o: Dictionary) -> Array:
	if o["krallik"] >= 0:
		return kr(o["krallik"])["piyade"]
	if o["tur"] == "haydut" or (o["tur"] == "oyuncu" and baslangic == "haydut"):
		return HAYDUT_BOLUK
	return VARSAYILAN_BOLUK

func savas_kurulumu(d: Dictionary) -> Dictionary:
	var o := oyuncu()
	kademe_esitle(o)
	var p: Vector2 = o["konum"]
	var db := 0.4 if d["tur"] == "haydut" else (float(kr(d["krallik"])["beceri"]) if d["krallik"] >= 0 else 0.5)
	var pusu := Kesif.pusuya_dustu(d)
	if pusu:
		db = maxf(0.2, db - 0.12 - Beceri.deger("gizlilik") * 0.5)
	db = maxf(0.2, db - (1.0 - Kusatma.savas_carpani(d)) * 0.5)
	return {"d_komutan": Komutan.kisilik(d), "m_dal": Yoldas.savas_dallari(), "m_ok": Ikmal.ok_orani(o), "m_yorgun": Ikmal.yorgunluk_etkisi(), "pusu": pusu, "muttefik": o["birlik"].duplicate(), "dusman": d["birlik"].duplicate(),
		"uzman": {"suvari": Birlikler.karma(o, "suvari", 2), "atli_okcu": Birlikler.karma(o, "atli_okcu", 2)},
		"m_kadro": Birlikler.savas_sirasi(o), "m_komutan": Birlikler.etkin_komutan(o),
		"m_renk": renk(o), "d_renk": renk(d), "m_model": model(o), "d_model": model(d),
		"m_boluk": _boluk(o), "d_boluk": _boluk(d), "d_beceri": db, "m_beceri": 0.36 + ortalama_kademe(o) * 0.17, "m_moral": Kamp.savas_morali(), "m_can": can_yuzde,
		"biyom": biyom(p.x, p.y), "dusman_adi": d["ad"], "haydut": d["tur"] == "haydut",
		"m_kultur": kultur(o), "d_kultur": kultur(d), "m_kademe": ortalama_kademe(o), "d_kademe": ortalama_kademe(d),
		"m_renk2": renk2(o), "d_renk2": renk2(d), "oyuncu": oyuncu_gelisimi()}

## Görünüş kültürü: krallık numarası; haydutlar -1; krallıksız oyuncu Aldrenor tarzı.
func kultur(o: Dictionary) -> int:
	var k: int = IcSavas.kok(o.get("krallik", -1))
	if k >= 0 and k < KRALLIKLAR.size():
		return k
	if o["tur"] == "haydut" or (o["tur"] == "oyuncu" and baslangic == "haydut"):
		return -1
	return 0

func renk2(o: Dictionary) -> Color:
	var k: int = o.get("krallik", -1)
	if k >= 0:
		return kr(k)["renk2"]
	if o["tur"] == "oyuncu" or o["tur"] == "kervan":
		return oyuncu_renk2
	return Color("6b5a44")

## Savaş sahnesinden dönüş: kayıp oranlarını gerçek ordulara uygula.
func savas_sonucu(kazandi: bool, m_oran: float, d_oran: float) -> void:
	var o := oyuncu()
	_savas_once = Sifa.cek(o)
	Ikmal.savas_bitti(o, toplam((bekleyen_savas.get("kurulum", {}) as Dictionary).get("dusman", {})), kazandi)
	if bekleyen_savas.has("savunma_yeri"):
		var sy := yerlesim_bul(bekleyen_savas["savunma_yeri"])
		var sd := ordu_bul(int(bekleyen_savas.get("dusman_id", -1)))
		bekleyen_savas = {}
		if sy.is_empty() or sd.is_empty():
			set_meta("sonuc", "Savaş bitti.")
		else:
			Kusatma.hasar_ver(sy, Dunya.sur_hasari())
			set_meta("sonuc", Kusatma.savunma_sonucu(sd, sy, kazandi, m_oran, d_oran))
		o["kacis"] = saat + 2.5
		kaydet()
		return
	if bekleyen_savas.has("yerlesim"):
		var y := yerlesim_bul(bekleyen_savas["yerlesim"])
		if (bekleyen_savas.get("kurulum", {}) as Dictionary).has("araclar"):
			Kusatma.hasar_ver(y, Dunya.sur_hasari())
		bekleyen_savas = {}
		var once := toplam(o["birlik"])
		oranla_kayip(o, m_oran * hekim_carpani())
		var metin := ""
		if kazandi:
			var kayip := once - toplam(o["birlik"])
			var g_once: Dictionary = garnizon(y).duplicate()
			var g_k: int = yer_krallik(y)
			var yarali := Sifa.yarali_ayir(o, _savas_once, true)  # yeni gaziler sayılmadan önce
			tecrube_ver(o, guc(garnizon_ordusu(y)))
			metin = kusatma_kazanildi(y) + "\nKaybın: %d ölü, %d yaralı" % [kayip - yarali, yarali] + Sifa.saha(g_k, g_once)
		else:
			var g := garnizon_ordusu(y)
			oranla_kayip(g, d_oran)
			y["garnizon"] = g["birlik"]
			yetenek_kazan("kusatma", 20.0)  # yenilen de öğrenir
			metin = yenilgi_uygula(g)
		o["kacis"] = saat + 2.5
		set_meta("sonuc", metin)
		kaydet()
		return
	var d := ordu_bul(bekleyen_savas.get("dusman_id", -1))
	if kazandi and (bekleyen_savas.get("kurulum", {}) as Dictionary).get("pusu", false):
		yetenek_kazan("gizlilik", 12.0)
	bekleyen_savas = {}
	var once := toplam(o["birlik"])
	oranla_kayip(o, m_oran * hekim_carpani())
	var metin := ""
	if d.is_empty():
		metin = "Savaş bitti."
	elif kazandi:
		var kayip := once - toplam(o["birlik"])
		var yarali := Sifa.yarali_ayir(o, _savas_once, true)
		tecrube_ver(o, guc(d))
		yetenek_kazan("liderlik", toplam(d["birlik"]) * 0.8)
		var g := savas_ganimeti(d)
		g = Sifa.paylas(g)
		Maliye.kalem = "savas"
		altin += g
		metin = "ZAFER! %s yenildi.\nKaybın: %d ölü, %d yaralı · Ganimet: %d altın" % [d["ad"], kayip - yarali, yarali, g]
		metin += Sifa.saha(d["krallik"], d["birlik"])
		var ge := ganimet_esyasi(d)
		if not ge.is_empty():
			metin += "\nEşya: " + ", ".join(ge)
		haber("Gün %d: %s ordusunu yendin." % [gun(), d["ad"]])
		oyuncu_yendi(d)
		yenildi(d)
		esir_al(d)
	else:
		oranla_kayip(d, d_oran)
		metin = yenilgi_uygula(d)
		Kesif.kampa_don(d)
	o["kacis"] = saat + 2.5
	set_meta("sonuc", metin)
	kaydet()

## Oyuncu yenildi: ordusunun çoğu dağılır, en yakın dost yerleşime çekilir, zaman geçer.
func yenilgi_uygula(d: Dictionary) -> String:
	Kusatma.kaldir("Yenilgiden sonra kuşatma kampı dağıldı.")
	var o := oyuncu()
	if _savas_once.is_empty():
		_savas_once = Sifa.cek(o)
	var once := 0  # savaştan önceki mevcut
	for t in _savas_once["kademe"]:
		for n in _savas_once["kademe"][t]:
			once += int(n)
	oranla_kayip(o, 0.6)
	Sifa.bozgun()
	Yoldas.oldu("yenilgi")
	if d.get("tur", "") == "lord":
		Hafiza.oldu(d["ad"], "yendi")
	var yarali := Sifa.yarali_ayir(o, _savas_once, false)
	_savas_once = {}
	var kayip_altin := int(altin * 0.25)
	Maliye.kalem = "savas"
	altin -= kayip_altin
	var kayip_mal := yuk_kaybet(o, 0.5)
	Ikmal.bozgun()
	var en := {}
	var en_d := INF
	for y in yerlesimler:
		var dist: float = (y["konum"] as Vector2).distance_to(o["konum"])
		if dist <= 25.0:
			continue
		if oyuncuya_dusman(yer_krallik(y)):
			dist += 100000.0  # dost yer varken düşman kapısına çekilme; haydutta en yakına düşülür
		if dist < en_d:
			en_d = dist
			en = y
	if not en.is_empty():
		o["konum"] = en["konum"] + Vector2(3, 3)
	o["yol"] = PackedVector2Array()
	moral = maxf(0.0, moral - 15.0)
	var kalan := toplam(o["birlik"])
	Toparlanma.mesaj = ""
	Toparlanma.yenilgide = true
	saat_ekle(24.0)
	Toparlanma.yenilgide = false
	var donen := "\n\n" + Toparlanma.mesaj if Toparlanma.mesaj != "" else ""
	Aile.yenilgi()
	haber("Gün %d: %s seni yendi." % [gun(), d["ad"]])
	return "YENİLGİ. %s seni yendi.\nOrdunun çoğu dağıldı (%d → %d asker, %d yaralı), %d altın kaybettin.%s\nYaralı halde %s yakınlarına çekildin; bir gün geçti." % [
		d["ad"], once, kalan, yarali, kayip_altin, ("\nYükünün yarısı yağmalandı (~%d altınlık mal)." % kayip_mal) if kayip_mal > 0 else "", en.get("ad", "güvenli bir yer")] + Kanun.yenildin(d) + donen


# ---------------------------------------------------------------- ekonomi: asker, kademe, maaş, yiyecek

const KADEME_ADI := ["Acemi", "Asker", "Elit"]
## Kademe başına ek güç (acemi 0): asker +%35, elit +%80
const KADEME_GUC := [0.0, 0.35, 0.8]
const FIYAT := {"piyade": 25, "okcu": 30, "suvari": 70, "atli_okcu": 80}
## Günlük maaş (acemi); asker ×2, elit ×4
const MAAS := {"piyade": 1.0, "okcu": 1.0, "suvari": 2.0, "atli_okcu": 2.0}
const KADEME_MAAS := [1.0, 2.0, 4.0]
## Yükseltme: [tecrübe, altın] (acemi→asker, asker→elit)
const YUKSELTME := [[8.0, 40], [20.0, 110]]
const GELIR := {"koy": 30, "kale": 45, "sehir": 80}

## Oyuncunun kademe tablosunu birlik sayılarıyla eşler (kayıplar rastgele kademeden düşer).
func kademe_esitle(o: Dictionary) -> void:
	if not o.has("kademe"):
		return
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		if not o["kademe"].has(t):
			o["kademe"][t] = [0, 0, 0]
		var k: Array = o["kademe"][t]
		var n := int(o["birlik"][t])
		var top: int = k[0] + k[1] + k[2]
		while top > n:
			var adaylar := []
			for i in 3:
				for j in int(k[i]):
					adaylar.append(i)
			var i: int = adaylar[randi() % adaylar.size()]
			if o.has("kadro"):
				Birlikler.yuvadan_dustu(o, t, i, int(k[i]))
			k[i] -= 1
			top -= 1
		if top < n:
			k[0] += n - top
	if o.has("kadro"):
		Birlikler.esitle(o)

func asker_ekle(o: Dictionary, tur: String, sayi: int, kademe := 0) -> void:
	kademe_esitle(o)
	o["birlik"][tur] = int(o["birlik"][tur]) + sayi
	if o.has("kademe"):
		o["kademe"][tur][kademe] += sayi

## Belirli kademeden asker çıkarır (terhis ya da garnizona bırakma)
func asker_cikar(o: Dictionary, tur: String, kademe: int, sayi := 1) -> int:
	kademe_esitle(o)
	var n := mini(sayi, int(o["kademe"][tur][kademe]))
	o["kademe"][tur][kademe] -= n
	o["birlik"][tur] = int(o["birlik"][tur]) - n
	if o.has("kadro"):
		Birlikler.esitle(o)
	return n

## Oyuncunun yanında durduğu kendi yerleşimi (garnizon aktarmak için)
func yakin_kendi_yerlesim() -> Dictionary:
	var o := oyuncu()
	for y in yerlesimler:
		if y["sahip"] == "Sen" and y["tur"] != "koy" and (y["konum"] as Vector2).distance_to(o["konum"]) < 7.0:
			return y
	return {}

func ordu_siniri() -> int:
	return 25 + int(Gecmis.etki("ordu")) + (4 if mizac == "önder" else 0) + (20 if baslangic == "lord" else 0) + un / 5 + yetenek_al("liderlik") / 4 + ozellik_al("karizma") + int(perk("ordu_siniri")) + roundi(Yoldas.etki("maresal")) + int(Yonetim.etki("ordu"))

## Ortalama kademe (0..2): savaşta askerlerin becerisi
func ortalama_kademe(o: Dictionary) -> float:
	if not o.has("kademe"):
		return 0.5
	kademe_esitle(o)
	var t := 0.0
	var n := 0
	for k in o["kademe"]:
		var a: Array = o["kademe"][k]
		t += a[1] + a[2] * 2.0
		n += a[0] + a[1] + a[2]
	return t / maxf(1.0, n)

func gunluk_maas() -> int:
	var o := oyuncu()
	kademe_esitle(o)
	var m := 0.0
	for k in o["kademe"]:
		for i in 3:
			m += o["kademe"][k][i] * MAAS[k] * KADEME_MAAS[i]
	m += Birlikler.ek_maas(o)
	if statu == "kral" and yasa == "sefer":
		m *= 0.85
	m *= Yonetim.carpan("maas")
	m = m * Ikmal.maas_carpani() + Birlikler.garnizon_maasi() + Sifa.gunluk_gider()  # maaş düzeyi yalnız yanındaki orduya
	return int(ceil(m * (1.0 - yetenek_al("liderlik") * 0.002) * (1.0 - perk("maas")) * Gecmis.indirim("maas")))

func gunluk_yemek() -> float:
	return maxf(0.5, (toplam(oyuncu()["birlik"]) + 1 + Sifa.ek_bogaz()) / 10.0 * (1.0 - Yoldas.etki("levazim") / 100.0) * (1.0 - perk("yemek")) * (0.9 if mizac == "tutumlu" else 1.0) * Gecmis.indirim("yemek") * Beceri.yemek())

const Insaat := preload("res://kod/kampanya/insaat.gd")

func insaat_baslat(y: Dictionary, tur: String) -> String:
	if not sehir_yonetilir(y):
		return "Bu şehir sana ait değil."
	var t := Insaat.teklif(y, tur)
	if t.hata != "":
		return t.hata
	if Yapi.engel(y, tur) != "":
		return Yapi.engel(y, tur)
	if altin < t.altin:
		return "%d altın daha gerekiyor." % (t.altin - altin)
	Maliye.kalem = "sehir"
	altin -= int(t.altin)
	y.insaat = {"tur": tur, "kalan": t.gun}
	yetenek_kazan("idare", 6.0)
	return ""

func _insaat_gunu() -> void:
	for y in yerlesimler:
		if not y.has("insaat") or not sehir_yonetilir(y):
			continue
		if Halk.isyanda(y) or Halk.kuskun(y, "isci"):
			continue  # işçiler iş bıraktı
		var r := Insaat.ilerlet(y)
		if Halk.hosnut(y, "isci") and _son_gun % 3 == 0 and not r.insaat.is_empty():
			y.insaat = r.insaat
			r = Insaat.ilerlet(y)
		y.binalar = r.binalar
		if r.insaat.is_empty():
			y.erase("insaat")
		else:
			y.insaat = r.insaat
		if r.tamamlanan != "":
			haber("Gün %d · %s · %s %d. seviyeye ulaştı." % [_son_gun, y.ad, Insaat.BINALAR[r.tamamlanan][0], y.binalar[r.tamamlanan]])

const VERGI_AD := ["Düşük", "Dengeli", "Yüksek"]
const VERGI_CARPAN := [0.75, 1.0, 1.25]
const VERGI_REFAH := [0.005, 0.0, -0.010]

func sehir_yonetilir(y: Dictionary) -> bool:
	return y.get("tur") == "sehir" and y.get("sahip") == "Sen" and is_same(yerlesim_bul(y.ad), y) and not oyuncuya_dusman(y.krallik)

func vergi_kademesi(y: Dictionary) -> int:
	return clampi(y.vergi, 0, 2) if y.get("vergi") is int and y.get("sahip") == "Sen" else 1

func vergi_sec(y: Dictionary, kademe: int) -> String:
	if not sehir_yonetilir(y) or kademe < 0 or kademe > 2:
		return "Vergi değiştirilemedi."
	y.vergi = kademe
	return ""

func bina_seviye(y: Dictionary, tur: String) -> int:
	var b = y.get("binalar", {})
	return clampi(b[tur], 0, 3) if b is Dictionary and b.get(tur) is int else 0

func vergi_geliri(y: Dictionary, kademe := -1) -> int:
	var taban: int = GELIR[y.tur]
	if y.tur != "sehir":
		return roundi(taban * Imparatorluk.vergi_carpani(y) * (1.0 + Yonetim.BASKENT["vergi"] / 100.0 if Yonetim.baskent_mi(y) else 1.0))
	var oran := vergi_kademesi(y) if kademe < 0 else clampi(kademe, 0, 2)
	var guc := clampf(refah(y) / 4000.0, 0.4, 1.6)
	return roundi(taban * guc * VERGI_CARPAN[oran] * (1.0 + Yapi.etki(y, "vergi") / 100.0) * Yapi.vergi_carpani(y) * Imparatorluk.vergi_carpani(y) * (1.0 + Yonetim.BASKENT["vergi"] / 100.0 if Yonetim.baskent_mi(y) else 1.0))

func garnizon_siniri(y: Dictionary) -> int:
	return int(GARNIZON[y.tur]) + int(Yapi.etki(y, "garnizon")) + (int(Yonetim.BASKENT["garnizon"]) if Yonetim.baskent_mi(y) else 0)

func gunluk_gelir() -> int:
	var g := 0
	for y in yerlesimler:
		if y["sahip"] == "Sen":
			g += vergi_geliri(y)
		elif himayede(y):
			g += himaye_geliri(y)
	g += Soylular.krallik_vergisi()
	if statu == "kral":
		g = roundi(g * float({"halk": 0.85, "hazine": 1.2}.get(yasa, 1.0)) * Yonetim.carpan("vergi"))
		if not isyanci().is_empty():
			g = floori(g * 0.5)
	g += idare_payi(g)
	g += hizmet_ucreti()
	g += Ticaret.gunluk_gelir()
	return roundi(g * (1.0 + Yoldas.etki("hazinedar") / 100.0))

## İdare becerisinin toprak ve haraç gelirine katkısı
func idare_payi(toprak: int) -> int:
	return roundi(toprak * (Beceri.gelir() - 1.0))

func yiyecek_gunu() -> int:
	return int(yiyecek / gunluk_yemek())

## Savaştan sonra hayatta kalanlar tecrübe kazanır, ordu ün ve moral kazanır.
func tecrube_ver(o: Dictionary, yenilen_guc: float) -> void:
	if not o.has("tecrube"):
		return
	var top := maxi(1, toplam(o["birlik"]))
	for t in o["tecrube"]:
		if int(o["birlik"][t]) > 0:
			o["tecrube"][t] += yenilen_guc * 1.2 * float(o["birlik"][t]) / top * (1.0 + perk("tecrube") + ozellik_al("zeka") * 0.03)
	un += int(ceil(yenilen_guc / 4.0 * (1.0 + perk("un"))))
	moral = minf(100.0, moral + 8.0)
	var gazi := Birlikler.savas_gordu(o, yenilen_guc, guc(o))
	if gazi > 0:
		haber("Gün %d: %d askerin gazi oldu." % [gun(), gazi])

const ATLI_DAL := {"piyade": "suvari", "okcu": "atli_okcu"}
const UZMAN_AD := {"suvari": "Hassa süvarisi", "atli_okcu": "Akıncı"}

func atli_bedeli(tur: String) -> int:
	return yukseltme_bedeli(1) + int(FIYAT[ATLI_DAL[tur]])

func atli_egit(tur: String) -> bool:
	if not ATLI_DAL.has(tur) or ordular.is_empty() or not bekleyen_savas.is_empty() or not turnuva.is_empty():
		return false
	var o := oyuncu()
	if not yukseltilebilir(o, tur, 1) or altin < atli_bedeli(tur):
		return false
	var hedef: String = ATLI_DAL[tur]
	Maliye.kalem = "asker"
	altin -= atli_bedeli(tur)
	o.tecrube[tur] -= YUKSELTME[1][0]
	asker_cikar(o, tur, 1)
	asker_ekle(o, hedef, 1, 2)
	return true

func yukseltilebilir(o: Dictionary, tur: String, kademe: int) -> bool:
	if kademe < 0 or kademe >= 2 or not TUR_ADI.has(tur) or not o.has_all(["kademe", "tecrube", "birlik"]):
		return false
	kademe_esitle(o)
	return kademe < 2 and int(o["kademe"][tur][kademe]) > 0 and float(o["tecrube"][tur]) >= YUKSELTME[kademe][0] and altin >= yukseltme_bedeli(kademe)

func yukselt(o: Dictionary, tur: String, kademe: int) -> void:
	if not yukseltilebilir(o, tur, kademe):
		return
	o["tecrube"][tur] -= YUKSELTME[kademe][0]
	Maliye.kalem = "asker"
	altin -= yukseltme_bedeli(kademe)
	o["kademe"][tur][kademe] -= 1
	o["kademe"][tur][kademe + 1] += 1

## Yerleşimdeki gönüllüler: köylerde acemi piyade/okçu, şehirlerde süvari de, kalelerde asker kademesi.
func _gonullu_yenile(y: Dictionary, ilk := false) -> void:
	if not y.has("gonullu"):
		y["gonullu"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var g: Dictionary = y["gonullu"]
	var oran: Array = kr(y["krallik"])["oran"]
	var azami: int = {"koy": 7, "sehir": 9, "kale": 5}[y["tur"]] + (0 if ilk else KoyYasami.ek_gonullu(y))
	var ekle: int = azami if ilk else randi_range(1, 3)
	for i in ekle:
		if toplam(g) >= azami:
			break
		var r := randf()
		var t := "piyade"
		if y["tur"] == "koy":
			t = "okcu" if r < oran[1] + 0.15 else "piyade"
		else:
			var birikimli := 0.0
			var turler := ["piyade", "okcu", "suvari", "atli_okcu"]
			for j in 4:
				birikimli += oran[j]
				if r < birikimli:
					t = turler[j]
					break
		g[t] += 1
	if not ilk and Halk.hosnut(y, "halk") and int(g["piyade"]) < 14:
		g["piyade"] += 2
	if not ilk and Yapi.yonetilen(y) and int(g["suvari"]) < 4:
		g["suvari"] += int(Yapi.etki(y, "suvari"))

func gonullu_kademe(y: Dictionary) -> int:
	return 1 if y["tur"] == "kale" else 0

func gonullu_fiyat(y: Dictionary, tur: String) -> int:
	var f := float(FIYAT[tur]) * (2.2 if gonullu_kademe(y) == 1 else 1.0)
	if statu == "haydut":
		f *= 1.5
	if y["tur"] == "koy":
		f *= Gecmis.indirim("koy_asker")
	return int(f * (1.0 - perk("asker_fiyat")) * KoyYasami.fiyat_carpani(y))

func asker_al(y: Dictionary, tur: String) -> String:
	var o := oyuncu()
	if int(y["gonullu"][tur]) <= 0:
		return "Gönüllü kalmadı"
	if toplam(o["birlik"]) >= ordu_siniri():
		return "Ordun dolu (en fazla %d asker)" % ordu_siniri()
	var f := gonullu_fiyat(y, tur)
	if altin < f:
		return "Yeterli altının yok"
	Maliye.kalem = "asker"
	altin -= f
	y["gonullu"][tur] -= 1
	Birlikler.asker_al(o, y, tur, gonullu_kademe(y))
	if tur in ["okcu", "atli_okcu"]:
		Ikmal.durum()["ok"] = int(Ikmal.durum()["ok"]) + 1  # kendi sadağıyla gelir
	yetenek_kazan("liderlik", 1.5)
	return ""

func yiyecek_al(y: Dictionary, gun: int) -> String:
	var miktar := gunluk_yemek() * gun
	var fiyat := yiyecek_fiyati(y, gun)
	if altin < fiyat:
		return "Yeterli altının yok (%d altın)" % fiyat
	Maliye.kalem = "ordu"
	altin -= fiyat
	yiyecek += miktar
	return ""

func yiyecek_fiyati(y: Dictionary, gun: int) -> int:
	return int(ceil(gunluk_yemek() * gun * (6.0 if y["tur"] == "koy" else 8.0) * KoyYasami.fiyat_carpani(y)))

## Zamanı ilerletir; her yeni günde maaş, yiyecek, moral, gelir ve gönüllüler işlenir.
## dinlenme: 12 saatten uzun atlamalarda saatte azalan yorgunluk (kuşatma hazırlığı ve ağır işte 2)
func saat_ekle(dt: float, dinlenme := 8.0) -> void:
	if dt >= 12.0 and not ordular.is_empty():
		Ikmal.dinlen(dt, dinlenme)
	# Günler tek tek işlenir: haftalık işler gun() değerine bakar, atlanan ya da yinelenen gün olmasın
	while dt > 0.0:
		var adim := minf(dt, 24.0)
		dt -= adim
		saat += adim
		while gun() > _son_gun:
			_son_gun += 1
			_gun_gecti()

func _gun_gecti() -> void:
	var o := oyuncu()
	can_yuzde = minf(100.0, can_yuzde + (30.0 if _yerlesimde(o) else 15.0) + yetenek_al("hekimlik") * 0.1 + perk("iyilesme"))
	if can_yuzde < 100.0:
		yetenek_kazan("hekimlik", 3.0)
	_turnuva_gunu()
	_gorev_gunu()
	_insaat_gunu()
	_refah_gunu()
	Halk.gunluk()
	Yapi.gunluk()
	KoyYasami.gunluk()
	Yonetim.gunluk()
	Soylular.gunluk()
	konsey_gunu()
	_pazar_gunu()
	Diplomasi.gunluk()
	Casusluk.gunluk()
	IcSavas.gunluk()
	Kusatma.gunluk()
	_diplomasi_gunu()
	DunyaDengesi.gunluk()
	_lord_gunu()
	_av_cetesi_gunu()
	_himaye_gunu()
	var g := gunluk_gelir()
	var imtiyaz := Ticaret.gunluk_gelir()
	var ucret := hizmet_ucreti()
	var hazineye := Maliye.hazine_payi(g - imtiyaz)
	Maliye.durum()["hazine"] = int(Maliye.durum()["hazine"]) + hazineye
	Maliye.isle("vergi", g - imtiyaz - ucret - hazineye)
	Maliye.isle("ticaret", imtiyaz)
	Maliye.isle("sozlesme", ucret)
	var isletmeden := _atolye_gunu()
	Maliye.isle("isletme", isletmeden)
	Beceri.gunluk()
	Aile.gunluk()
	Hafiza.gunluk()
	Isler.gunluk()
	Kanun.gunluk()
	Imparatorluk.gunluk()
	var m := gunluk_maas()
	Maliye.maasi_tamamla(m)
	Maliye.kalem = "maas"
	if altin >= m:
		altin -= m
	else:
		altin = 0
		moral -= 20.0
		haber("Gün %d: Maaşları ödeyemedin, askerlerin huzursuz." % gun())
		Yoldas.oldu("maassiz")
		if Sifa.durum()["hekim"]:
			Sifa.durum()["hekim"] = false
			haber("Gün %d: Hekimin parasını alamayınca ayrıldı." % gun())
		var giden := Birlikler.parali_dagil(o)
		if giden > 0:
			haber("Gün %d: Parası kesilen %d paralı asker sancağını toplayıp gitti." % [gun(), giden])
	for m_ in [Ikmal.us_gunu(), Ikmal.boz(o)] + Sifa.gunluk(o, _yerlesimde(o) or Kesif.hal() == "kamp"):
		if m_ != "":
			haber("Gün %d: %s" % [gun(), m_])
	var ogun: Array = Ikmal.ogun(o, gunluk_yemek())
	moral += Ikmal.moral_payi(ogun[1] + Ikmal.maas_morali() - 4.0 * Ikmal.yorgunluk_etkisi(), moral)
	if int(Ikmal.durum()["maas"]) == 0 and Birlikler.parali_dagil(o) > 0:
		haber("Gün %d: Paralı askerler yarım maaşı kabul etmedi, gittiler." % gun())
	if Ikmal.sofra_morali(o) >= 2.0:
		Yoldas.oldu("ziyafet", 0.15)
	if Ikmal.yorgunluk_etkisi() > 0.3:
		Yoldas.oldu("yorgun", 0.25)
	if int(Ikmal.durum()["maas"]) == 0:
		Yoldas.oldu("maassiz", 0.3)
	Yoldas.gunluk()
	Maliye.gunluk()
	Zafer.gunluk()
	Toparlanma.gunluk()
	if not ogun[0]:
		Yoldas.oldu("aclik")
		haber("Gün %d: Yiyecek bitti! Askerlerin aç." % gun())
	moral = clampf(moral + (70.0 + perk("moral") + Yonetim.etki("moral") - moral) * 0.05, 0.0, 100.0)
	if toplam(o["birlik"]) > ordu_siniri():
		moral = maxf(0.0, moral - 4.0)
		if _son_gun % 3 == 0:
			haber("Gün %d: Ordun sınırını aşıyor (%d/%d), düzen bozuluyor." % [gun(), toplam(o["birlik"]), ordu_siniri()])
	if moral < 20.0 and toplam(o["birlik"]) > 0:
		var n := maxi(1, int(toplam(o["birlik"]) * 0.1))
		_kayip(o, n)
		kademe_esitle(o)
		haber("Gün %d: Moral çok düşük, %d asker kaçtı." % [gun(), n])
	if _son_gun % 3 == 0:
		for y in yerlesimler:
			_gonullu_yenile(y)
	for y in yerlesimler:
		if y["tur"] != "koy":
			var gz: Dictionary = garnizon(y)
			if y.has("garnizon_kadro"):
				Birlikler.garnizon_kadrosu(y)
			if not Kusatma.abluka(y).is_empty():
				continue  # kuşatılan yere takviye giremez
			var bos := garnizon_siniri(y) - toplam(gz)
			if bos > 0 and randf() < (0.2 if Halk.kuskun(y, "soylu") else (1.0 if Halk.hosnut(y, "soylu") else 0.7)):
				var ek := krallik_birligi(y["krallik"], 3 + (bina_seviye(y, "kisla") if y["sahip"] == "Sen" else 0))
				for t in ek:
					var al := mini(bos, int(ek[t]))
					gz[t] = int(gz.get(t, 0)) + al
					bos -= al


# ---------------------------------------------------------------- kuşatma

const GARNIZON := {"sehir": 32, "kale": 22, "koy": 0}
## Surların savunmaya kattığı güç (otomatik çözümde)
const SUR_CARPANI := 1.6

## Oyuncunun kuşatmasında surların payı: mühendis yoldaş azaltır.
func sur_carpani(y := {}) -> float:
	return (1.0 + (Yapi.sur_carpani(y) * Casusluk.plan_carpani(y) - 1.0) * (1.0 - Yoldas.etki("muhendis") / 100.0) * Beceri.sur()) * Kusatma.hucum_carpani(y)

func yerlesim_bul(ad: String) -> Dictionary:
	for y in yerlesimler:
		if y["ad"] == ad:
			return y
	return {}

## Refah: şehirde nüfus ve zenginlik, köyde hane. Barışta artar, savaşta ve el değiştirince düşer.
func refah(y: Dictionary) -> float:
	if not y.has("refah"):
		var taban: float = {"sehir": 4000.0, "kale": 1400.0, "koy": 380.0}[y["tur"]]
		y["refah"] = taban * (0.7 + float(abs(hash(y["ad"])) % 600) / 1000.0)
	return y["refah"]

func refah_adi(y: Dictionary) -> String:
	var taban: float = {"sehir": 4000.0, "kale": 1400.0, "koy": 380.0}[y["tur"]]
	var o := refah(y) / taban
	if o < 0.6: return "Yoksul"
	if o < 0.9: return "Orta"
	if o < 1.2: return "Varlıklı"
	return "Zengin"

func milis(y: Dictionary) -> int:
	return int(refah(y) / {"sehir": 110.0, "kale": 60.0, "koy": 14.0}[y["tur"]])

func krallik_savasta(k: int) -> bool:
	for s in savaslar:
		if s[0] == k or s[1] == k:
			return true
	return false

func _refah_gunu() -> void:
	for y in yerlesimler:
		var taban: float = {"sehir": 4000.0, "kale": 1400.0, "koy": 380.0}[y["tur"]]
		var deg := 0.004 if not krallik_savasta(yer_krallik(y)) else -0.002
		if y.get("kamp_var", false):
			deg -= 0.006
		if y.tur == "sehir":
			deg += VERGI_REFAH[vergi_kademesi(y)] + 0.01 * Yapi.etki(y, "refah")
		y["refah"] = clampf(refah(y) * (1.0 + deg), taban * 0.3, taban * 1.6)

func garnizon(y: Dictionary) -> Dictionary:
	if not y.has("garnizon"):
		y["garnizon"] = krallik_birligi(y["krallik"], GARNIZON[y["tur"]])
	return y["garnizon"]

## Garnizonu geçici bir ordu sözlüğü olarak verir (savaş hesapları için)
func garnizon_ordusu(y: Dictionary) -> Dictionary:
	return {"id": -2, "ad": y["ad"] + " garnizonu", "tur": "garnizon", "krallik": y["krallik"], "konum": y["konum"],
		"birlik": garnizon(y), "kacis": 0.0}

func kusatilabilir(y: Dictionary) -> bool:
	if y["tur"] == "koy":
		return false
	return oyuncuya_dusman(yer_krallik(y))

func kusatma_kurulumu(y: Dictionary) -> Dictionary:
	var o := oyuncu()
	var g: Dictionary = garnizon(y).duplicate()
	# Garnizonda atlılar surlarda yaya savaşır
	g["piyade"] += g["suvari"]
	g["okcu"] += g["atli_okcu"]
	g["suvari"] = 0
	g["atli_okcu"] = 0
	var kd: Dictionary = kr(y["krallik"])
	var m: Dictionary = o["birlik"].duplicate()
	# Kuşatmada atlılar attan iner
	m["piyade"] += m["suvari"]
	m["okcu"] += m["atli_okcu"]
	m["suvari"] = 0
	m["atli_okcu"] = 0
	var kadro := Birlikler.savas_sirasi(o)
	for cift in [["piyade", "suvari"], ["okcu", "atli_okcu"]]:
		kadro[cift[0]] += kadro[cift[1]]
		kadro[cift[1]] = []
		kadro[cift[0]].shuffle()
	return {"m_ok": Ikmal.ok_orani(o), "m_yorgun": Ikmal.yorgunluk_etkisi(), "muttefik": m, "dusman": g,
		"m_renk": renk(o), "d_renk": kd["renk"], "m_model": model(o), "d_model": kd["model"],
		"m_boluk": _boluk(o), "d_boluk": kd["piyade"], "d_beceri": maxf(0.1, float(kd["beceri"]) + 0.05 + (Yapi.sur_carpani(y) * Casusluk.plan_carpani(y) - SUR_CARPANI) * 0.25 - Yoldas.etki("muhendis") * 0.004 - (1.0 - Beceri.sur()) * 0.4 - (1.0 - Kusatma.hucum_carpani(y, false)) * 0.45), "m_dal": Yoldas.savas_dallari(),
		"m_kadro": kadro, "m_komutan": Birlikler.etkin_komutan(o),
		"m_beceri": 0.36 + ortalama_kademe(o) * 0.17, "m_moral": Kamp.savas_morali(), "m_can": can_yuzde,
		"biyom": biyom(y["konum"].x, y["konum"].y), "dusman_adi": y["ad"] + " garnizonu", "kusatma": true, "araclar": Kusatma.sahne_araclari(y), "d_aclik": mini(40, 6 * int(Kusatma.abluka(y).get("ac", 0))), "m_onarim": 1.0 + Yoldas.etki("muhendis") / 50.0,
		"sur_turu": y["tur"], "oyuncu": oyuncu_gelisimi(),
		"m_kultur": kultur(o), "m_kademe": ortalama_kademe(o), "m_renk2": renk2(o),
		"d_kultur": kultur({"tur": "garnizon", "krallik": y["krallik"]}), "d_kademe": 0.8, "d_renk2": kd["renk2"]}

## Oyuncu kuşatmayı kazandı: krallığa bağlıysa yerleşim onun olur, değilse yağmalar.
func kusatma_kazanildi(y: Dictionary, teslim := false) -> String:
	Kusatma.bitti(y)
	yetenek_kazan("kusatma", 80.0 + minf(60.0, toplam(garnizon(y)) * 1.0))
	var eski: String = kr(y["krallik"])["ad"]
	var ganimet := Sifa.paylas(int((250 if y["tur"] == "kale" else 500) * ganimet_carpani()))
	Maliye.kalem = "savas"
	altin += ganimet
	un += 15
	moral = minf(100.0, moral + 12.0)
	Yoldas.oldu("zafer")
	Yoldas.oldu("fetih")
	Hikaye.oldu("fetih")
	Hikaye.oldu("zafer")
	Isler.yendin({"tur": "sur"})
	Kanun.fethetti()
	Demirci.yendin({"tur": "sur"})
	var eski_k: int = y["krallik"]
	iliski_degistir(eski_k, -25)
	if oyuncu_krallik >= 0:
		yorgunluk_ekle(eski_k, 4)
	if (statu == "bagimsiz" or statu == "haydut") and un >= KRALLIK_UN and not IcSavas.taht_umudu():
		krallik_kur((klan_adi() if klan_adi() != "" else y["ad"]) + " Beyliği")
	if statu == "vasal" or statu == "kral":
		Hafiza.toprak_dustu(y["sahip"])
		var dolu := statu == "vasal" and oyuncu_krallik < KRALLIKLAR.size() and yerlesimler.filter(func(v): return v["sahip"] == "Sen").size() >= vasal_payi()
		y["krallik"] = oyuncu_krallik
		y["sahip"] = "Sen"
		y["garnizon"] = krallik_birligi(oyuncu_krallik, 8)
		y.erase("garnizon_kadro")
		y["refah"] = refah(y) * 0.8
		Yapi.fethedildi(y)
		haber("Gün %d: %s ele geçirdin! Artık %s krallığının." % [gun(), Turkce.ek(y["ad"], "i"), kr(oyuncu_krallik)["ad"]])
		if dolu:
			var devir := _vasal_devri(y)
			if devir != "":
				return ("TESLİM!" if teslim else "ZAFER!") + " %s düştü (%s → %s)." % [y["ad"], eski, kr(oyuncu_krallik)["ad"]] + "\nGanimet: %d altın.\n" % ganimet + devir
		return ("TESLİM!" if teslim else "ZAFER!") + " %s artık senin (%s → %s).\nGanimet: %d altın. Her gün gelir getirecek." % [y["ad"], eski, kr(oyuncu_krallik)["ad"], ganimet]
	y["garnizon"] = krallik_birligi(y["krallik"], 4)
	y.erase("garnizon_kadro")
	haber(("Gün %d: %s kapılarını sana açtı, haraç verdi." if teslim else "Gün %d: %s yağmaladın.") % [gun(), y["ad"] if teslim else Turkce.ek(y["ad"], "i")])
	Hafiza.toprak_dustu(y["sahip"], "toprak" if teslim else "yagma")
	y["refah"] = refah(y) * 0.6
	var neden := "Paralı asker olduğun için burayı elinde tutamazsın." if statu == "parali" else "Önce babanın tahtı: %d ün ve %d altınla Krallıklar sayfasındaki Hizip ve sürgün penceresinden sancağını kaldır." % [Gecmis.TAHT_UN, Gecmis.TAHT_BEDEL] if IcSavas.taht_umudu() else "Kendi krallığını kurmak için en az %d ün gerekir (şu an %d)." % [KRALLIK_UN, un]
	return ("TESLİM! %s kapılarını açtı ve haraç verdi: %d altın.\n%s" if teslim else "ZAFER! %s düştü ve yağmalandı: %d altın.\n%s") % [y["ad"], ganimet, neden]

## Yapay zekâ lordu bir yerleşimi ele geçirdi
func yz_ele_gecir(lord: Dictionary, y: Dictionary) -> void:
	var eski_sahip: String = y["sahip"]
	var giden := float(y.get("tahliye", 0.0))  # tahliye edilen halka yağma dokunmaz
	Kusatma.bitti(y)
	yorgunluk_ekle(y["krallik"], 4)
	y["krallik"] = lord["krallik"]
	y["sahip"] = lord["ad"]
	y.erase("vergi")
	y.erase("insaat")
	y.erase("kent")
	Halk.temizle(y)
	y["garnizon"] = krallik_birligi(lord["krallik"], 10)
	y.erase("garnizon_kadro")
	y["refah"] = refah(y) * 0.8 + giden
	if eski_sahip == "Sen":
		y["dost_halk"] = gun()
		Diplomasi.neden_ekle(int(lord["krallik"]), "toprak")
		haber("Gün %d: %s senin %s ele geçirdi!" % [gun(), lord["ad"], Turkce.ek(y["ad"], "i")])
	else:
		haber("Gün %d: %s, %s ele geçirdi." % [gun(), lord["ad"], Turkce.ek(y["ad"], "i")])


# ---------------------------------------------------------------- ticaret: pazar, yük, kervan, atölye

## Mallar: ad, taban fiyat, ağırlık (yük birimi)
const MALLAR := {
	"tahil": ["Tahıl", 12, 1], "tuz": ["Tuz", 35, 1], "balik": ["Tuzlu balık", 30, 1], "peynir": ["Peynir", 40, 1],
	"bal": ["Bal", 55, 1], "uzum": ["Üzüm", 28, 1], "sarap": ["Şarap", 75, 1], "bira": ["Bira", 40, 1],
	"yun": ["Yün", 30, 1], "kumas": ["Kumaş", 95, 1], "deri": ["Deri", 45, 1], "kurk": ["Kürk", 120, 1],
	"kereste": ["Kereste", 25, 2], "comlek": ["Çömlek", 38, 1], "demir": ["Demir", 60, 2], "alet": ["Alet", 115, 1],
	"silah": ["Silah", 240, 1], "zirh": ["Zırh", 330, 2], "baharat": ["Baharat", 210, 1], "ipek": ["İpek", 260, 1],
	"komur": ["Kömür", 22, 2], "tas": ["Kesme taş", 34, 2], "ot": ["Şifalı ot", 65, 1], "mum": ["Balmumu", 58, 1], "kenevir": ["Kenevir", 26, 1],
	"gumus": ["Gümüş", 190, 1], "yag": ["Zeytinyağı", 48, 1], "boya": ["Boya", 130, 1], "cam": ["Cam", 105, 1], "taki": ["Mücevher", 380, 1],
}
## Arazinin ham ürünleri (köyler bunları üretir)
const BIYOM_URUN := {
	"ova": ["tahil", "uzum", "yun", "comlek", "kenevir"], "orman": ["kereste", "bal", "kurk", "deri", "ot", "mum"],
	"dag": ["demir", "kurk", "peynir", "tas", "gumus"], "kar": ["kurk", "demir", "peynir", "gumus"], "col": ["baharat", "tuz", "uzum", "yag", "boya"],
	"bozkir": ["deri", "yun", "peynir", "ot"], "kiyi": ["balik", "tuz", "kereste", "yag"], "volkan": ["demir", "tuz", "komur", "tas"],
}
## Krallık şehirlerinin işlenmiş ürünleri
const SEHIR_URUN := [
	["zirh", "sarap", "alet"], ["silah", "alet", "bira"], ["ipek", "baharat", "comlek"], ["kumas", "deri"],
	["bira", "bal", "kumas"], ["silah", "balik"], ["silah", "zirh"], ["kumas", "sarap", "comlek"],
]
## 0.60 ile gelen şehir ürünleri (aynı sırayla); eski kayıtlara da eklenir.
const SEHIR_URUN_EK := [
	["mum"], ["gumus"], ["boya", "cam"], ["ot"], ["mum", "ot"], ["kenevir", "cam"], ["komur", "tas"], ["taki", "cam"],
]
## Atölyeler: ad, girdi (boş = yok), çıktı, kuruluş fiyatı
const ATOLYELER := {
	"dokuma": ["Dokuma tezgâhı", "yun", "kumas", 1400], "demirci": ["Demirci", "demir", "alet", 1500],
	"silahci": ["Silahçı", "demir", "silah", 2200], "zirhci": ["Zırhçı", "demir", "zirh", 2800],
	"saraphane": ["Şaraphane", "uzum", "sarap", 1300], "bira": ["Bira imalathanesi", "tahil", "bira", 1000],
	"comlekci": ["Çömlekçi", "", "comlek", 800],
	"demirmaden": ["Demir madeni", "", "demir", 2400], "komurocak": ["Kömür ocağı", "", "komur", 1100],
	"tasocak": ["Taş ocağı", "", "tas", 1200], "bickihane": ["Bıçkıhane", "", "kereste", 1000],
	"tuzla": ["Tuzla", "", "tuz", 1300], "camci": ["Camcı", "komur", "cam", 2300],
	"boyaci": ["Boyahane", "ot", "boya", 2400], "kuyumcu": ["Kuyumcu", "gumus", "taki", 3600],
}
const ATOLYE_URETIM := 4
const AZAMI_ATOLYE := 3
const KATIR_FIYATI := 60
const KERVAN_FIYATI := 1500  # 1000 altın sermaye + korumalar
const AZAMI_KERVAN := 3

func pazar_var(y: Dictionary) -> bool:
	return y["tur"] != "kale"

func _denge(y: Dictionary) -> float:
	return 24.0 if y["tur"] == "sehir" else 10.0

## Yerleşimin pazarını (ilk kez açılınca) kurar.
func pazar_hazirla(y: Dictionary) -> void:
	if y.has("stok") and y["stok"] is Dictionary and y.get("uretim") is Array:
		if not y["stok"].has("komur"):
			_pazar_genislet(y)
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(y["ad"])
	var b := biyom(y["konum"].x, y["konum"].y)
	var ham: Array = BIYOM_URUN.get(b, BIYOM_URUN["ova"])
	var uretim: Array = []
	if y["tur"] == "koy":
		uretim.append(ham[r.randi() % ham.size()])
		var ikinci: String = ham[r.randi() % ham.size()]
		if not uretim.has(ikinci):
			uretim.append(ikinci)
	else:
		# Oyuncunun kurduğu krallık (8) ya da sahipsiz şehir için dizin taşmasın
		uretim.append_array(SEHIR_URUN[posmod(int(y["krallik"]), SEHIR_URUN.size())])
		uretim.append_array(SEHIR_URUN_EK[posmod(int(y["krallik"]), SEHIR_URUN_EK.size())])
		uretim.append(ham[r.randi() % ham.size()])
	y["uretim"] = uretim
	if y.get("stok") is Dictionary:
		return  # eski kayıt: stoklar yerinde, yalnız üretim listesi yenilendi
	var stok := {}
	for m in MALLAR:
		stok[m] = _stok_hedefi(y, m) * r.randf_range(0.7, 1.3)
	y["stok"] = stok

## 0.59 ve öncesinin yirmi mallı pazarı otuz mala çıkar: eski stok ve üretim aynen kalır.
func _pazar_genislet(y: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([y["ad"], "otuz"])
	var yeni := MALLAR.keys().filter(func(m): return not y["stok"].has(m))
	if y["tur"] == "sehir":
		for m in SEHIR_URUN_EK[posmod(int(y["krallik"]), SEHIR_URUN_EK.size())]:
			if not y["uretim"].has(m):
				y["uretim"].append(m)
	elif r.randf() < 0.45:
		var ham: Array = BIYOM_URUN.get(biyom(y["konum"].x, y["konum"].y), []).filter(func(m): return yeni.has(m))
		if not ham.is_empty():
			y["uretim"].append(ham[r.randi() % ham.size()])
	for m in yeni:
		y["stok"][m] = _stok_hedefi(y, m) * r.randf_range(0.7, 1.3)

func _stok_hedefi(y: Dictionary, m: String) -> float:
	var d := _denge(y)
	if y.get("uretim", []).has(m):
		return d * 2.0
	return d * (0.0 if y["tur"] == "koy" else 0.4)

## Arz-talep: stok dengenin altındaysa pahalı, üstündeyse ucuz. Sınırlı: taban ×0.6..1.8.
const FIYAT_ALT := 0.6
const FIYAT_UST := 1.8
const ALIS_PAYI := 1.08
const SATIS_PAYI := 0.92
## Aynı pazarda satış, alıştan en az bu oranda düşük kalır (yetenek ve perk ne olursa olsun).
const ASGARI_MAKAS := 0.06

## Eksik ya da bozuk stok değerini (eski kayıt) sessizce sıfır sayar.
func _stok(y: Dictionary, m: String) -> float:
	var s = y["stok"].get(m, 0.0)
	if not (s is float or s is int) or not is_finite(float(s)):
		return 0.0
	return maxf(0.0, float(s))

func _stok_fiyati(y: Dictionary, m: String, s: float) -> float:
	return float(MALLAR[m][1]) * _stok_orani(_denge(y), s, Ticaret.talep_carpani(y, m))

func _stok_orani(d: float, s: float, prim: float) -> float:
	# Talep primi stok doldukça söner. Aynı kural hem pazarda hem akışta geçerli.
	if prim > 1.0:
		prim = lerpf(prim, 1.0, clampf((maxf(s, 0.0) - d * 0.4) / d, 0.0, 1.0))
	return clampf(pow((d + 4.0) / (maxf(s, 0.0) + 4.0), 0.45), FIYAT_ALT, FIYAT_UST) * prim

func fiyat(y: Dictionary, m: String) -> float:
	pazar_hazirla(y)
	return _stok_fiyati(y, m, _stok(y, m))

func alis_carpani() -> float:
	return (ALIS_PAYI - yetenek_al("ticaret") * 0.0006) * (1.0 - perk("fiyat")) * Gecmis.indirim("pazar")

## Satış çarpanı alış çarpanını hiçbir zaman geçemez: aynı pazarda al-sat kazandırmaz.
func satis_carpani() -> float:
	var c := (SATIS_PAYI + yetenek_al("ticaret") * 0.0006) * (1.0 + perk("fiyat")) * Gecmis.artis("pazar")
	# Geçmişin alış indirimi satış tavanını düşürmesin; yine de satış alışın altında kalır
	return minf(minf(c, alis_carpani() / Gecmis.indirim("pazar") * (1.0 - ASGARI_MAKAS)), alis_carpani() * 0.99)

## Bir sonraki birimin alış fiyatı: birim alındıktan sonraki (daha az) stokla hesaplanır.
func alis_fiyati(y: Dictionary, m: String) -> int:
	pazar_hazirla(y)
	return maxi(1, ceili(_stok_fiyati(y, m, _stok(y, m) - 1.0) * alis_carpani()))

## Bir sonraki birimin satış fiyatı: birim satıldıktan sonraki (daha çok) stokla hesaplanır.
## Böylece al ve hemen geri sat her zaman zarar ettirir.
func satis_fiyati(y: Dictionary, m: String) -> int:
	pazar_hazirla(y)
	return maxi(1, floori(_stok_fiyati(y, m, _stok(y, m) + 1.0) * satis_carpani() * Ticaret.satis_payi(y, m)))

## Köylerde yalnız yerel ürünler alınır; şehirde her şey alınır ve satılır.
func alinabilir(y: Dictionary, m: String) -> bool:
	if Ticaret.pazar_engeli(y) != "":
		return false
	pazar_hazirla(y)
	if y["tur"] == "koy" and not y["uretim"].has(m):
		return false
	return _stok(y, m) >= 1.0

func satilabilir(y: Dictionary) -> bool:
	return y["tur"] == "sehir" and Ticaret.pazar_engeli(y) == ""

func yuk(o: Dictionary) -> Dictionary:
	if not o.has("yuk"):
		o["yuk"] = {}
	return o["yuk"]

func yuk_agirligi(o: Dictionary) -> int:
	var t := 0
	var yk := yuk(o)
	for m in yk:
		t += int(yk[m]) * int(MALLAR[m][2])
	return t

func kapasite(o: Dictionary) -> int:
	var b: Dictionary = o["birlik"]
	return 10 + toplam(b) * 2 + (int(b["suvari"]) + int(b["atli_okcu"])) * 3 + int(o.get("katir", 0)) * 12 + (Ikmal.ek_kapasite() if o.get("tur") == "oyuncu" else 0)

func yuk_degeri(o: Dictionary) -> int:
	var t := 0
	var yk := yuk(o)
	for m in yk:
		t += int(yk[m]) * int(MALLAR[m][1])
	return t

## Yerleşime yürürken varılacak nokta: ada kıyısında kapı önü suya düşüyorsa yerin kendisi.
func kapi_onu(y: Dictionary) -> Vector2:
	var p: Vector2 = y["konum"] + Vector2(0, 4)
	return p if gecilir_mi(p) else y["konum"]

func mal_al(y: Dictionary, m: String, n := 1) -> String:
	var o := oyuncu()
	if Isler.aranan(y, m):
		return "Bu mal burada tükendi, halk da onu arıyor. Başka bir pazara bak."
	for i in n:
		if not alinabilir(y, m):
			return "Pazarda %s kalmadı." % MALLAR[m][0]
		var f := alis_fiyati(y, m)
		if altin < f:
			return "Yeterli altının yok."
		if yuk_agirligi(o) + int(MALLAR[m][2]) > kapasite(o):
			return "Yük kapasiten dolu. Katır alarak artırabilirsin."
		Maliye.kalem = "pazar"
		altin -= f
		y["stok"][m] = _stok(y, m) - 1.0
		yuk(o)[m] = int(yuk(o).get(m, 0)) + 1
	return ""

func mal_sat(y: Dictionary, m: String, n := 1) -> String:
	var o := oyuncu()
	if not satilabilir(y):
		return "Burada mal satamazsın, şehir pazarına git."
	for i in n:
		if int(yuk(o).get(m, 0)) <= 0:
			return ""
		var f := satis_fiyati(y, m)
		Maliye.kalem = "pazar"
		altin += f
		yetenek_kazan("ticaret", f * 0.03)
		y["stok"][m] = _stok(y, m) + 1.0
		yuk(o)[m] = int(yuk(o)[m]) - 1
		if yuk(o)[m] <= 0:
			yuk(o).erase(m)
	return ""

func katir_al() -> String:
	if altin < KATIR_FIYATI:
		return "Yeterli altının yok."
	Maliye.kalem = "pazar"
	altin -= KATIR_FIYATI
	oyuncu()["katir"] = int(oyuncu().get("katir", 0)) + 1
	return ""

## Yük taşıma sınırını aşan ordu yavaşlar.
func yuk_carpani(o: Dictionary) -> float:
	var k := kapasite(o)
	var a := yuk_agirligi(o)
	if a <= k:
		return 1.0
	return clampf(1.0 - float(a - k) / float(k), 0.4, 1.0)

## Yenilgide malın yarısı gider.
func yuk_kaybet(o: Dictionary, oran: float) -> int:
	var deger := 0
	var yk := yuk(o)
	for m in yk.keys():
		var n := int(round(int(yk[m]) * oran))
		deger += n * int(MALLAR[m][1])
		yk[m] = int(yk[m]) - n
		if yk[m] <= 0:
			yk.erase(m)
	return deger

## Günlük pazar: üretim/tüketimle stoklar dengeye döner, sonra mal komşu pazarlara akar.
const HavaProfili := preload("res://kod/oyun/hava.gd")

var _yer_biyomu := {}

func _pazar_gunu() -> void:
	var iklimler := {}
	_kultur_doygunluk = PackedFloat32Array()  # yeni günün stoklarıyla tembel yeniden hesap
	for y in yerlesimler:
		if not pazar_var(y) or not y.has("stok"):
			continue
		pazar_hazirla(y)
		if not _yer_biyomu.has(y["ad"]):
			_yer_biyomu[y["ad"]] = biyom(y["konum"].x, y["konum"].y)  # arazi değişmez
		var b: String = _yer_biyomu[y["ad"]]
		if not iklimler.has(b):
			iklimler[b] = float(HavaProfili.durum(saat, b).uretim)
		var stok: Dictionary = y["stok"]
		var uretim: Array = y["uretim"]
		var d := _denge(y)
		var bol: float = d * 2.0 * iklimler[b]
		var az := 0.0 if y["tur"] == "koy" else d * 0.4
		for m in MALLAR:
			var s := _stok(y, m)
			stok[m] = maxf(0.0, s + ((bol if m in uretim else az) - s) * 0.12)
	ticaret_akisi()
	Ticaret.gunluk()

# ---- şehirler arası ticaret akışı
# Köyler ham ürününü en yakın şehre gönderir; yakın şehirler arasında mal ucuzdan pahalıya
# akar. Savaştaki krallıklar arasında yol kapalıdır. Akış küçük ve sınırlıdır: fiyat
# farkını kapatmaz, yalnız yumuşatır. Kayda yeni alan eklemez (v3 uyumlu).

const AKIS_SEHIR_MENZIL := 90.0  # şehir-şehir yolu en fazla bu uzaklıkta
const AKIS_KOY_MENZIL := 70.0  # köy en yakın şehre bu uzaklıktan fazlaysa göndermez
const AKIS_ESIK := 0.12  # taban fiyata oranla bundan küçük farkta akış yok
const AKIS_KAT := 3.0  # fark başına günlük birim
const AKIS_AZAMI := 2.0  # bir yolda bir malın günlük en fazla akışı
const AKIS_PAY := 0.1  # kaynak stoğunun günlük en fazla payı

var _akis_yollari: Array = []  # [kaynak dizini, hedef dizini, tek_yon] — kayda girmez
var _akis_kaynagi: Array = []
## Son günün akışı (test ve arayüz için; kayda girmez): toplam taşınan birim, kapalı yol sayısı
var son_akis := {"birim": 0.0, "kapali": 0, "yol": 0}

func akis_yollari() -> Array:
	if is_same(_akis_kaynagi, yerlesimler) and not _akis_yollari.is_empty():
		return _akis_yollari
	_akis_kaynagi = yerlesimler
	_akis_yollari = []
	var sinir := Sefer.PAZAR if olcek > 1.0 else AKIS_SEHIR_MENZIL
	var sehirler: Array = []
	for i in yerlesimler.size():
		if yerlesimler[i]["tur"] == "sehir":
			sehirler.append(i)
	for i in yerlesimler.size():
		var y: Dictionary = yerlesimler[i]
		if not pazar_var(y):
			continue
		var p: Vector2 = y["konum"]
		if y["tur"] == "koy":
			var en := -1
			var en_d := Sefer.KOY if olcek > 1.0 else AKIS_KOY_MENZIL
			for j in sehirler:
				var q: Vector2 = yerlesimler[j]["konum"]
				if p.distance_to(q) >= en_d:
					continue
				var dd := sefer.mesafe(p, q)
				if dd < en_d:
					en_d = dd
					en = j
			if en >= 0:
				_akis_yollari.append([i, en, true])
		else:
			for j in sehirler:
				var q: Vector2 = yerlesimler[j]["konum"]
				if j > i and p.distance_to(q) <= sinir and sefer.mesafe(p, q) <= sinir:
					_akis_yollari.append([i, j, false])
	return _akis_yollari

## Bağımsız yerleşim hiçbir krallığa bağlı değildir: savaş/düşmanlık ve ticaret kapanması uygulanmaz (-1).
func yer_krallik(y: Dictionary) -> int:
	return -1 if y.get("bagimsiz", false) else int(y["krallik"])

# ---- bağımsız yerleşim himayesi
## Bağımsız meclis fethedilmez; oyuncu bedel ödeyip "hami" olur. Karşılığında günlük haraç alır.
## Hami, meclisi haydutlardan korumak zorundadır: art arda HIMAYE_SABIR gün yakınında haydut kalırsa
## meclis himayeyi bozar. Alanlar yerleşim sözlüğünde ("hami", "himaye_tehdit") saklanır; eski kayıtta yoktur.
const HIMAYE_UN := 15
const HIMAYE_SABIR := 4
const HIMAYE_TEHDIT_MESAFE := 14.0

func himaye_bedeli(y: Dictionary) -> int:
	return 200 + int(refah(y) * 0.3)

func himaye_geliri(y: Dictionary) -> int:
	return maxi(5, int(refah(y) / 40.0))  # bedel ~1 ayda geri döner

func himayede(y: Dictionary) -> bool:
	return y.get("bagimsiz", false) and y.get("hami", "") == "Sen"

## Boş dizge: uygun. Değilse oyuncuya gösterilecek neden.
func himaye_engeli(y: Dictionary) -> String:
	if not y.get("bagimsiz", false):
		return "Burası bir krallığa bağlı."
	if himayede(y):
		return "Bu meclis zaten himayende."
	if statu == "haydut":
		return "Meclis bir haydut reisine güvenmez."
	if un < HIMAYE_UN:
		return "Meclis seni tanımıyor (en az %d ün gerekir)." % HIMAYE_UN
	if altin < himaye_bedeli(y):
		return "Yeterli altının yok (%d gerekir)." % himaye_bedeli(y)
	return ""

func himaye_al(y: Dictionary) -> String:
	var engel := himaye_engeli(y)
	if engel != "":
		return engel
	Maliye.kalem = "sehir"
	altin -= himaye_bedeli(y)
	y["hami"] = "Sen"
	y["himaye_tehdit"] = 0
	un += 3
	haber("Gün %d: %s seni hamisi seçti. Günlük %d altın haraç ödeyecek." % [gun(), y["ad"], himaye_geliri(y)])
	return ""

## Haraç ödeyen meclisler haydutları çeker: gezintide %25 olasılıkla menzildeki en yakın himayeli yer.
const HIMAYE_AV_MENZIL := 60.0
const HIMAYE_AV_OLASILIK := 0.25

func himaye_av_hedefi(d: Dictionary, zar := -1.0) -> Dictionary:
	if (randf() if zar < 0.0 else zar) >= HIMAYE_AV_OLASILIK:
		return {}
	var en := {}
	var en_d := HIMAYE_AV_MENZIL
	for y in yerlesimler:
		if not himayede(y):
			continue
		var dd: float = (y["konum"] as Vector2).distance_to(d["konum"])
		if dd < en_d:
			en_d = dd
			en = y
	return en

## Haraç avcıları: himayeli bir meclisin yanına konan, yalnız oyuncunun kovabileceği çete.
## Lordların haydutları temizlemesine kalmadan himaye görevini canlı tutar. Aynı anda en çok iki tane.
const AV_CETESI_OLASILIK := 0.04
const AV_CETESI_AZAMI := 2

func av_cetesi_kur(y: Dictionary) -> Dictionary:
	var p := _bos_kara(y["konum"], 9.0)
	if p.distance_to(y["konum"]) > HIMAYE_TEHDIT_MESAFE - 1.0:
		p = y["konum"] + Vector2(3, 3)
	var sayi := randi_range(8, 16)
	var o := _ordu("haydut", "Haraç avcıları", -1, p, {"piyade": int(sayi * 0.7), "okcu": sayi - int(sayi * 0.7), "suvari": 0, "atli_okcu": 0})
	o["himaye_avi"] = y["ad"]
	ordular.append(o)
	return o

func _av_cetesi_gunu() -> void:
	# Himaye bittiyse çete dağılır
	for o in ordular.filter(func(x): return x.has("himaye_avi")):
		if not himayede(yerlesim_bul(o["himaye_avi"])):
			ordular.erase(o)
	for y in yerlesimler:
		if himayede(y) and randf() < AV_CETESI_OLASILIK:
			var ceteler := ordular.filter(func(x): return x.has("himaye_avi"))
			if ceteler.size() < AV_CETESI_AZAMI and not ceteler.any(func(x): return x["himaye_avi"] == y["ad"]):
				av_cetesi_kur(y)

func _himaye_gunu() -> void:
	for y in yerlesimler:
		if not himayede(y):
			continue
		if statu == "haydut":
			y.erase("hami")
			y.erase("himaye_tehdit")
			haber("Gün %d: %s meclisi bir haydudun himayesini reddetti." % [gun(), y["ad"]])
			continue
		var tehdit := ordular.any(func(o): return o["tur"] == "haydut" and not o.has("sabit") and not o.has("avci") and (o["konum"] as Vector2).distance_to(y["konum"]) <= HIMAYE_TEHDIT_MESAFE)
		y["himaye_tehdit"] = int(y.get("himaye_tehdit", 0)) + 1 if tehdit else 0
		if int(y["himaye_tehdit"]) >= HIMAYE_SABIR:
			y.erase("hami")
			y.erase("himaye_tehdit")
			un = maxi(0, un - 5)
			haber("Gün %d: %s meclisi haydutlara karşı korunmadığı için himayeni bozdu (-5 ün)." % [gun(), y["ad"]])
		elif tehdit:
			haber("Gün %d: %s yakınında haydutlar var. Meclis yardım bekliyor (%d/%d gün)." % [gun(), y["ad"], int(y["himaye_tehdit"]), HIMAYE_SABIR])

func akis_acik(a: Dictionary, b: Dictionary) -> bool:
	var ka := yer_krallik(a)
	var kb := yer_krallik(b)
	return ka < 0 or kb < 0 or ka == kb or (not savasta(ka, kb) and not Ticaret.yol_kapali(ka, kb))

## Bir gün boyunca komşu pazarlar arasında mal taşır. Toplam stok korunur.
func ticaret_akisi() -> void:
	var birim := 0.0
	var kapali := 0
	var yollar := akis_yollari()
	var mallar: Array = MALLAR.keys()
	var n_mal := mallar.size()
	# Fiyat oranı (taban = 1) ve günlük kota diziye alınır; üs alma yalnız stok değişince yinelenir.
	var oran: Dictionary = {}
	var kalan: Dictionary = {}  # aynı kaynaktan çıkan bütün yollar günlük kotayı paylaşır
	var uretir: Dictionary = {}
	var talepler: Dictionary = Ticaret.durum()["talep"]
	var hepsi := range(n_mal)
	for i in yerlesimler.size():
		var y: Dictionary = yerlesimler[i]
		if not pazar_var(y):
			continue
		pazar_hazirla(y)
		var o := PackedFloat32Array()
		var k := PackedFloat32Array()
		o.resize(n_mal)
		k.resize(n_mal)
		var u := []
		if y.tur == "koy":
			# Köy yalnız ürettiği 1–2 malı gönderir. Diğer mallara fiyat/kota gerekmez.
			for mal in y.uretim:
				var mi := mallar.find(mal)
				if mi >= 0 and not u.has(mi):
					u.append(mi)
		else:
			u = hepsi
		var d := _denge(y)
		var t = talepler.get(y.ad)
		for m in u:
			var s := _stok(y, mallar[m])
			if s == 0.0 and y.stok.has(mallar[m]):
				y.stok[mallar[m]] = 0.0
			o[m] = _stok_orani(d, s, float(t.carpan) if t != null and t.mal == mallar[m] else 1.0)
			k[m] = s * AKIS_PAY
		oran[i] = o
		kalan[i] = k
		uretir[i] = u
	for yol in yollar:
		var ai: int = yol[0]
		var bi: int = yol[1]
		var a: Dictionary = yerlesimler[ai]
		var b: Dictionary = yerlesimler[bi]
		if not akis_acik(a, b):
			kapali += 1
			continue
		var oa: PackedFloat32Array = oran[ai]
		var ob: PackedFloat32Array = oran[bi]
		var tek: bool = yol[2]
		var da := _denge(a)
		var db := _denge(b)
		var ta = talepler.get(a.ad)
		var tb = talepler.get(b.ad)
		var degisti := false
		for m in uretir[ai]:
			var fark := ob[m] - oa[m]
			if absf(fark) < AKIS_ESIK or (tek and fark < 0.0):
				continue
			var ki := ai if fark > 0.0 else bi
			fark = absf(fark)
			var n := minf(minf((fark - AKIS_ESIK) * AKIS_KAT + 0.25, AKIS_AZAMI), kalan[ki][m])
			if n < 0.05:
				continue
			var mal: String = mallar[m]
			kalan[ki][m] -= n
			var aktar := n if ki == ai else -n
			var sa := maxf(0.0, float(a.stok.get(mal, 0.0)) - aktar)
			var sb := maxf(0.0, float(b.stok.get(mal, 0.0)) + aktar)
			a.stok[mal] = sa
			b.stok[mal] = sb
			oa[m] = _stok_orani(da, sa, float(ta.carpan) if ta != null and ta.mal == mal else 1.0)
			ob[m] = _stok_orani(db, sb, float(tb.carpan) if tb != null and tb.mal == mal else 1.0)
			degisti = true
			birim += n
		if degisti:
			oran[ai] = oa
			oran[bi] = ob
	son_akis = {"birim": birim, "kapali": kapali, "yol": yollar.size()}

# ---- atölye

func atolye_sayisi() -> int:
	return yerlesimler.filter(func(y): return y.has("atolye")).size()

const Uretim := preload("res://kod/kampanya/uretim.gd")

const Turnuva := preload("res://kod/kampanya/turnuva.gd")
const Kusatma := preload("res://kod/kampanya/kusatma.gd")
const Hafiza := preload("res://kod/kampanya/hafiza.gd")
const Demirci := preload("res://kod/kampanya/demirci.gd")
const Kamp := preload("res://kod/kampanya/kamp.gd")
const Tarihce := preload("res://kod/kampanya/tarihce.gd")
const DunyaDengesi := preload("res://kod/kampanya/dunya_dengesi.gd")
const Toparlanma := preload("res://kod/kampanya/toparlanma.gd")
const Zafer := preload("res://kod/kampanya/zafer.gd")
const Imparatorluk := preload("res://kod/kampanya/imparatorluk.gd")
const Kanun := preload("res://kod/kampanya/kanun.gd")
const Isler := preload("res://kod/kampanya/isler.gd")
const Hikaye := preload("res://kod/kampanya/hikaye.gd")
const Aile := preload("res://kod/kampanya/aile.gd")
const Beceri := preload("res://kod/kampanya/beceri.gd")
const Gecmis := preload("res://kod/kampanya/gecmis.gd")
const IcSavas := preload("res://kod/kampanya/icsavas.gd")
const Casusluk := preload("res://kod/kampanya/casusluk.gd")
const Diplomasi := preload("res://kod/kampanya/diplomasi.gd")
const Soylular := preload("res://kod/kampanya/soylular.gd")
const Yonetim := preload("res://kod/kampanya/yonetim.gd")
const Maliye := preload("res://kod/kampanya/maliye.gd")
const Halk := preload("res://kod/kampanya/halk.gd")
const Yapi := preload("res://kod/kampanya/yapi.gd")
const Isletme := preload("res://kod/kampanya/isletme.gd")

func atolye_adet(y: Dictionary, tur: String) -> int:
	return Isletme.adet(y, tur)

func atolye_girdi(tur: String) -> String:
	var adlar := PackedStringArray()
	for mal in Uretim.recete(tur):
		adlar.append(MALLAR[mal][0])
	return " + ".join(adlar)

func atolye_kar(y: Dictionary, tur: String) -> int:
	return Isletme.kar(y, tur)

func atolye_kapali(y: Dictionary) -> bool:
	return atolye_kapali_nedeni(y) != ""

## "" açık, yoksa kısa neden
func atolye_kapali_nedeni(y: Dictionary) -> String:
	if oyuncuya_dusman(yer_krallik(y)):
		return "savaş"
	return "ambargo" if Ticaret.pazar_engeli(y) != "" else ""

func atolye_kur(y: Dictionary, tur: String) -> String:
	if y.has("atolye"):
		return "Bu şehirde zaten bir atölyen var."
	if atolye_sayisi() >= Isletme.azami():
		return "En fazla %d işletmen olabilir. Ticaret yeteneği sınırı yükseltir." % Isletme.azami()
	var engel: String = Isletme.yer_engeli(y, tur)
	if engel != "":
		return engel
	var f: int = ATOLYELER[tur][3]
	if altin < f:
		return "Yeterli altının yok (%d gerekli)." % f
	Maliye.kalem = "isletme"
	altin -= f
	y["atolye"] = tur
	y.erase("isletme")
	haber("Gün %d: %s %s kurdun." % [gun(), Turkce.ek(y["ad"], "de"), ATOLYELER[tur][0]])
	return ""

func atolye_sat(y: Dictionary) -> void:
	var f: int = ATOLYELER[y["atolye"]][3]
	Maliye.kalem = "isletme"
	altin += int(f * 0.6) + Isletme.ambar_degeri(y)
	Isletme.ambar_dok(y)
	y.erase("atolye")
	y.erase("isletme")
	y.erase("atolye_son")
	y.erase("atolye_giren")

func _atolye_gunu() -> int:
	return Isletme.gunluk()

# ---- kervan

func kervanlar() -> Array:
	return ordular.filter(func(x): return x["tur"] == "kervan")

func kervan_kur(y: Dictionary) -> String:
	if kervanlar().size() >= AZAMI_KERVAN:
		return "En fazla %d kervanın olabilir." % AZAMI_KERVAN
	if altin < KERVAN_FIYATI:
		return "Yeterli altının yok (%d gerekli)." % KERVAN_FIYATI
	Maliye.kalem = "kervan"
	altin -= KERVAN_FIYATI
	var no := 1
	while kervanlar().any(func(x): return x["ad"] == "Kervanın %d" % no):
		no += 1
	var k := _ordu("kervan", "Kervanın %d" % no, oyuncu_krallik, y["konum"] + Vector2(-3, 3), {"piyade": 6, "okcu": 2, "suvari": 2, "atli_okcu": 0})
	k["sermaye"] = 1000
	k["katir"] = 2
	k["yuk"] = {}
	k["kar"] = 0
	k["kurulus"] = gun()
	k["seferler"] = []
	k["durum"] = "bekle"
	k["bekle"] = 0.0
	ordular.append(k)
	haber("Gün %d: %s bir kervan yola çıktı." % [gun(), Turkce.ek(y["ad"], "den")])
	return ""

## Kervan bir pazara vardı: yükünü satar, en kârlı malı alıp yeni hedef seçer. Kâr sana gelir.
func kervan_ticaret(k: Dictionary) -> void:
	var y := {}
	var en_d := 8.0
	for s in yerlesimler:
		var dd: float = (s["konum"] as Vector2).distance_to(k["konum"])
		if s["tur"] == "sehir" and dd < en_d:
			en_d = dd
			y = s
	# Ambargolu şehirde kervan yükünü indiremez, mal da alamaz
	var kapali := not y.is_empty() and Ticaret.pazar_engeli(y) != ""
	if not y.is_empty() and not kapali:
		pazar_hazirla(y)
		var yk := yuk(k)
		var yuklu := not yk.is_empty()
		for m in yk.keys():
			for i in int(yk[m]):
				k["sermaye"] = int(k["sermaye"]) + satis_fiyati(y, m)
				y["stok"][m] = _stok(y, m) + 1.0
		yk.clear()
		if yuklu and int(k["sermaye"]) <= 1000:
			Maliye.sefer_yaz(k, y["ad"], int(k["sermaye"]) - 1000)
		if int(k["sermaye"]) > 1000:
			# Kârın çoğu korumalara, vergilere ve kervanbaşına gider
			var kar := int((int(k["sermaye"]) - 1000) * 0.25 * (1.0 + perk("kervan_kar") + perk("ticaret_prensi")) * Kesif.kervan_carpani() * _kervan_olay_carpani(k))
			if kar >= 40 and gun() - int(Kesif.durum().get("kervan_sevinc", -10)) >= 5:  # üç kervan üst üste sayılmaz
				Kesif.durum()["kervan_sevinc"] = gun()
				Yoldas.oldu("kazanc", 0.5)
			Maliye.kalem = "kervan"
			altin += kar
			k["kar"] = int(k.get("kar", 0)) + kar
			if yuklu:
				Maliye.sefer_yaz(k, y["ad"], kar)
			k["sermaye"] = 1000
			if kar >= 40:
				haber("Gün %d: %s %s %d altın kâr getirdi." % [gun(), k["ad"], Turkce.ek(y["ad"], "de"), kar])
	# Her ek birim kaynakta fiyatı artırır, hedefte düşürür.
	var secenekler := []
	var bos := kapasite(k) - yuk_agirligi(k)
	var rotada := Ticaret.rota_denetle(k)
	var uca_don: bool = rotada and not (y.get("ad", "") in k["rota"])  # hattından uzak kalan kervan uca yürür
	for s in yerlesimler:
		if s.tur != "sehir" or s == y or oyuncuya_dusman(s.krallik) or Ticaret.pazar_engeli(s) != "" or (rotada and not s.ad in k["rota"]):
			continue
		var bas: Vector2 = y.konum if not y.is_empty() and olcek > 1.0 else k.konum
		var sinir := Sefer.HAT if olcek > 1.0 else Sefer.ESKI_HAT
		if not uca_don and bas.distance_to(s.konum) > sinir:
			continue
		var uzaklik := sefer.mesafe(bas, s.konum, not y.is_empty())
		if not is_finite(uzaklik) or (not uca_don and uzaklik > sinir):
			continue
		pazar_hazirla(s)
		var plan := {"adet": 0, "kar": 0, "maliyet": 0, "mal": ""}
		if not y.is_empty() and not kapali and not oyuncuya_dusman(y.krallik) and yuk(k).is_empty():
			for m in MALLAR:
				if _stok(y, m) < 2.0:
					continue
				var teklif := kervan_teklif(y, s, m, k.sermaye, bos)
				if teklif.kar > plan.kar:
					plan = teklif
		plan["hedef"] = s
		plan["puan"] = float(plan.kar) / maxf(25.0, uzaklik)
		secenekler.append(plan)
	secenekler.shuffle()
	secenekler.sort_custom(func(a, b): return a.puan > b.puan)
	k["tahmin"] = 0
	k.erase("hedef_yer")
	for plan in secenekler:
		var hedef: Dictionary = plan.hedef
		var yol := yol_bul(k.konum, kapi_onu(hedef) if olcek > 1.0 else hedef.konum + Vector2(-3, 3))
		if yol.is_empty() or yol[-1].distance_to(hedef.konum) >= 8.0:
			continue
		if plan.adet > 0:
			k.sermaye -= plan.maliyet
			y.stok[plan.mal] = _stok(y, plan.mal) - plan.adet
			yuk(k)[plan.mal] = plan.adet
			k.tahmin = plan.kar
		k["hedef_yer"] = hedef.ad
		k.yol = yol
		k.durum = "gez"
		return

func _kervan_olay_carpani(k: Dictionary) -> float:
	var o: Dictionary = k.get("olay_kar", {})
	return 1.0 + float(o["yuzde"]) / 100.0 if not o.is_empty() and gun() <= int(o["bitis"]) else 1.0

func kervan_teklif(y: Dictionary, hedef: Dictionary, m: String, para: int, bos: int) -> Dictionary:
	var kaynak := _stok(y, m)
	var varis := _stok(hedef, m)
	var adet := 0
	var maliyet := 0
	var kar := 0
	var al := alis_carpani()
	var sat := satis_carpani()
	var agirlik := int(MALLAR[m][2])
	while kaynak - adet >= 2.0 and (adet + 1) * agirlik <= bos:
		var gider := maxi(1, ceili(_stok_fiyati(y, m, kaynak - adet - 1) * al))
		var gelir := maxi(1, floori(_stok_fiyati(hedef, m, varis + adet + 1) * sat))
		if gider >= gelir or maliyet + gider > para:
			break
		adet += 1
		maliyet += gider
		kar += gelir - gider
	return {"adet": adet, "kar": kar, "maliyet": maliyet, "mal": m}


# ---------------------------------------------------------------- diplomasi

const OYUNCU_K := 8  # oyuncunun kurduğu krallığın numarası
const KRALLIK_UN := 50  # kendi krallığını kurmak için gereken ün
const VASAL_UN := 40
const VASAL_ILISKI := 10

## Krallık verisi; 8 numara oyuncunun kurduğu krallık
func kr(k: int) -> Dictionary:
	if k < KRALLIKLAR.size():
		return KRALLIKLAR[k]
	if k == IcSavas.ASI:
		return IcSavas.krallik()
	var merkez := Vector2.ZERO
	var n := 0
	for y in yerlesimler:
		if y["krallik"] == k:
			merkez += y["konum"]
			n += 1
	return {"ad": oyuncu_krallik_adi if oyuncu_krallik_adi != "" else "Senin krallığın", "renk": oyuncu_renk, "renk2": oyuncu_renk2, "desen": oyuncu_simge,
		"bolum": int(oyuncu_gorunus.get("bolum", 0)), "renk3": oyuncu_gorunus.get("renk3", oyuncu_renk.darkened(0.3)),
		"olcek": float(oyuncu_gorunus.get("olcek", 1.0)), "kayma": float(oyuncu_gorunus.get("kayma", 0.0)), "cerceve": int(oyuncu_gorunus.get("cerceve", 0)),
		"biyom": "ova", "merkez": merkez / maxf(1, n), "model": "paladin", "piyade": VARSAYILAN_BOLUK,
		"oran": [0.5, 0.25, 0.25, 0.0], "tarif": "Senin kurduğun krallık", "beceri": 0.55}

func krallik_sayisi() -> int:
	return KRALLIKLAR.size() + (1 if oyuncu_krallik == OYUNCU_K else 0)

## Ekranlarda gezilecek krallık numaraları (iç savaşta asi taraf da)
func krallik_listesi() -> Array:
	return range(krallik_sayisi()) + ([IcSavas.ASI] if IcSavas.var_mi() else [])

func yasiyor(k: int) -> bool:
	if k == IcSavas.ASI:
		return IcSavas.var_mi()
	if k == OYUNCU_K:
		return oyuncu_krallik == OYUNCU_K
	return not yikik.has(k)

func iliski_degistir(k: int, n: int) -> void:
	if k < 0 or k >= iliski.size():
		return
	iliski[k] = clampi(int(iliski[k]) + n, -100, 100)

func yorgunluk_ekle(k: int, n: int) -> void:
	for s in savaslar:
		if s[0] == k:
			s[3] += n
		elif s[1] == k:
			s[4] += n

func krallik_gucu(k: int) -> float:
	var g := 0.0
	for o in ordular:
		if o.get("durum", "") == "yenik":
			continue
		# Oyuncu ordusunun "krallik" alanı başlangıçta kalır; güncel bağlılık oyuncu_krallik'tir
		if (o["tur"] == "lord" and o["krallik"] == k) or (o["tur"] == "oyuncu" and k == OYUNCU_K and oyuncu_krallik == OYUNCU_K):
			g += guc(o)
	for y in yerlesimler:
		if y["krallik"] == k and y["tur"] != "koy":
			g += guc(garnizon_ordusu(y)) * 0.5
	return g

func savas_sayisi(k: int) -> int:
	return savaslar.filter(func(s): return s[0] == k or s[1] == k).size()

func elci_teklifi(k: int) -> Dictionary:
	if statu != "kral" or oyuncu_krallik != OYUNCU_K or k < 0 or k >= KRALLIKLAR.size() or not yasiyor(k) or oyuncuya_dusman(k):
		return {"altin": 0, "kazanc": 0, "bekleme": 0, "aciklama": "Yalnız barışta olduğun bir krallığa hükümdar olarak elçi gönderebilirsin."}
	return Elci.teklif(iliski[k], un, gun(), elci_gunleri.get(k, -1))

func elci_gonder(k: int) -> String:
	var teklif := elci_teklifi(k)
	if teklif.kazanc <= 0:
		return teklif.aciklama
	if altin < teklif.altin:
		return "Elçi için %d altın daha gerekiyor." % (teklif.altin - altin)
	Maliye.kalem = "diplomasi"
	altin -= int(teklif.altin)
	iliski_degistir(k, teklif.kazanc)
	elci_gunleri[k] = gun()
	yetenek_kazan("soz", 5.0)
	haber("Gün %d: Elçin %s ile ilişkini %d puan artırdı. Hediye bedeli %d altın." % [gun(), kr(k).ad, teklif.kazanc, teklif.altin])
	return ""

const ITTIFAK_GUN := 30
const ITTIFAK_ILISKI := 20

func _ittifak_sil() -> void:
	muttefik = -1
	ittifak_sonu = 0

func ittifak_kalan() -> int:
	if statu != "kral" or oyuncu_krallik != OYUNCU_K or muttefik < 0 or muttefik >= KRALLIKLAR.size():
		return 0
	if not yasiyor(muttefik) or savasta(OYUNCU_K, muttefik):
		return 0
	return maxi(0, ittifak_sonu - gun())

func _ortak(a: int, b: int) -> bool:
	return ((a == OYUNCU_K and b == muttefik) or (b == OYUNCU_K and a == muttefik)) and ittifak_kalan() > 0

func ittifak_kur(k: int) -> String:
	if statu != "kral" or oyuncu_krallik != OYUNCU_K:
		return "Yalnız hükümdarlar ittifak kurabilir."
	if k < 0 or k >= KRALLIKLAR.size() or not yasiyor(k):
		return "Bu krallıkla görüşülemez."
	if ittifak_kalan() > 0:
		return "Zaten bir savunma ittifakın var."
	if savasta(k, OYUNCU_K):
		return "Önce barış yapmalısın."
	if int(iliski[k]) < ITTIFAK_ILISKI:
		return "İlişkiniz en az %d olmalı." % ITTIFAK_ILISKI
	if Diplomasi.guven(k) < Diplomasi.GUVEN_AZ + 10.0:
		return "Sözüne güvenmiyorlar."
	muttefik = k
	ittifak_sonu = gun() + ITTIFAK_GUN
	haber("Gün %d: %s ile %d günlük savunma ittifakı kuruldu." % [gun(), kr(k).ad, ITTIFAK_GUN])
	return ""

func ittifak_boz(k: int) -> String:
	if k != muttefik or ittifak_kalan() == 0:
		return "Etkin ittifak yok."
	_ittifak_sil()
	Diplomasi.soz_bozdu(k, 15.0)
	iliski_degistir(k, -10)
	haber("Gün %d: %s ile ittifakı erken bitirdin." % [gun(), kr(k).ad])
	return ""

func savas_ilan(a: int, b: int) -> void:
	if a == b or savasta(a, b) or _ortak(a, b) or Diplomasi.saldirmaz(a, b):
		return
	savaslar.append([a, b, gun(), 0, 0])
	haber("Gün %d: %s, %s savaş ilan etti!" % [gun(), kr(a)["ad"], Turkce.ek(kr(b)["ad"], "e")])
	if b == OYUNCU_K:
		Diplomasi.saldiriya_ugradi(a)
	elif b == muttefik and ittifak_kalan() > 0:
		Diplomasi.neden_ekle(a, "muttefik")

	# Yalnız yeni saldırılarda savunana destek verilir. İkinci bir çağrı zinciri başlatılmaz.
	if ittifak_kalan() > 0 and (b == OYUNCU_K or b == muttefik):
		var destek := muttefik if b == OYUNCU_K else OYUNCU_K
		if not savasta(a, destek) and not Diplomasi.saldirmaz(a, destek):
			savaslar.append([a, destek, gun(), 0, 0])
			if destek == OYUNCU_K:
				Diplomasi.savas_basladi(a)
			haber("Gün %d: %s, %s savunmasına katıldı." % [gun(), kr(destek).ad, kr(b).ad])

func baris_yap(a: int, b: int) -> void:
	var s := _savas_kaydi(a, b)
	if s.is_empty():
		return
	savaslar.erase(s)
	haber("Gün %d: %s ile %s barış yaptı." % [gun(), kr(a)["ad"], kr(b)["ad"]])
	for o in ordular:
		if o["tur"] == "lord" and o["durum"] == "kusat":
			var y := yerlesim_bul(o.get("hedef_yer", ""))
			if y.is_empty() or not savasta(o["krallik"], yer_krallik(y)):
				o["kusat_sure"] = 0.0
				o["yol"] = PackedVector2Array()
				o["durum"] = "bekle"

func _merkez_uzaklik(a: int, b: int) -> float:
	return (kr(a)["merkez"] as Vector2).distance_to(kr(b)["merkez"])

## Her gün: savaşlar yorar, barış yapılır, yeni savaşlar çıkar, toprağı kalmayan krallık yıkılır.
func _diplomasi_gunu() -> void:
	if muttefik >= 0 and ittifak_kalan() == 0:
		haber("Gün %d: Savunma ittifakının süresi doldu." % gun())
		Diplomasi.guven_ekle(muttefik, 8.0)
		_ittifak_sil()
	# Yıkılış
	for k in KRALLIKLAR.size():
		if yikik.has(k):
			continue
		if yerlesimler.filter(func(y): return yer_krallik(y) == k).is_empty():
			_krallik_yikildi(k)
	if oyuncu_krallik == OYUNCU_K and yerlesimler.filter(func(y): return y["krallik"] == OYUNCU_K).is_empty():
		_ittifak_sil()
		for s in savaslar.filter(func(x): return x[0] == OYUNCU_K or x[1] == OYUNCU_K):
			savaslar.erase(s)
		var yasayan: Array = range(KRALLIKLAR.size()).filter(func(i): return not yikik.has(i))
		if not yasayan.is_empty():
			for o in lordlarim():
				_lord_aktar(o, yasayan[randi() % yasayan.size()])
		oyuncu_krallik = -1
		statu = "bagimsiz"
		haber("Gün %d: Son toprağını kaybettin. Krallığın dağıldı, yeniden bağımsızsın." % gun())
	# Barış: oyuncu kralsa kendi savaşlarına o karar verir
	for s in savaslar.duplicate():
		if s[0] == OYUNCU_K or s[1] == OYUNCU_K or IcSavas.ic(s):
			continue
		var sure: int = gun() - int(s[2])
		if sure < 10:
			continue
		var p := 0.01 + 0.012 * float(maxi(s[3], s[4])) + 0.002 * float(sure - 10)
		if randf() < p:
			baris_yap(s[0], s[1])
	# Savaş ilanı
	for k in KRALLIKLAR.size():
		if yikik.has(k):
			continue
		var n := savas_sayisi(k)
		if n >= 2 or randf() > (0.03 if n == 0 else 0.008):
			continue
		var hedef := -1
		var en_d := INF
		for h in krallik_sayisi():
			if h == k or not yasiyor(h) or savasta(k, h) or _ortak(k, h) or Diplomasi.saldirmaz(k, h):
				continue
			# Oyuncunun krallığına aynı anda en fazla iki krallık saldırır
			if (h == OYUNCU_K or _ortak(h, OYUNCU_K)) and not savasta(k, OYUNCU_K) and savas_sayisi(OYUNCU_K) >= 2:
				continue
			var d := _merkez_uzaklik(k, h) * randf_range(0.8, 1.3)
			# Güçsüze saldırmak cazip
			d *= clampf(krallik_gucu(h) / maxf(1.0, krallik_gucu(k)), 0.5, 2.0)
			if h == OYUNCU_K and Diplomasi.hisim(k):
				d *= 2.0  # hısımına kolay kılıç çekmez
			if d < en_d:
				en_d = d
				hedef = h
		if hedef >= 0 and en_d < 260.0:
			savas_ilan(k, hedef)

func _krallik_yikildi(k: int) -> void:
	if k == muttefik:
		_ittifak_sil()
	yikik.append(k)
	kisisel_dusman.erase(k)
	DunyaDengesi.durum()["yikildi"][k] = gun()
	for s in savaslar.filter(func(x): return x[0] == k or x[1] == k):
		savaslar.erase(s)
	var yasayan: Array = range(KRALLIKLAR.size()).filter(func(i): return not yikik.has(i))
	for o in ordular:
		if o["tur"] == "lord" and o["krallik"] == k and not yasayan.is_empty():
			o["krallik"] = yasayan[randi() % yasayan.size()]
			o["durum"] = "yenik"
			if not o.get("esir", false):  # esir lord zindanda kalır
				o["dirilis"] = saat + 48.0
	haber("Gün %d: %s krallığı yıkıldı! Lordları başka krallıklara geçti." % [gun(), kr(k)["ad"]])
	if oyuncu_krallik == k:
		oyuncu_krallik = -1
		statu = "bagimsiz"
		haber("Gün %d: Hizmet ettiğin krallık yıkıldı, artık bağımsızsın." % gun())

# ---- oyuncunun diplomatik işlemleri

## Kral, toprağı az lorduna gündelik verir: biat eden, paralı askerlikte aldığından yoksul kalmasın.
const LORD_ODENEGI := 45

## Büyük ordunun ödeneği paralı ücretiyle artar, buraya kadar.
const ODENEK_UST := 70

## Toprağın olağan vergisinin yarısı ödenekten düşer: her yeni toprak geliri artırır.
## İsyan ve vergi kademesi hesaba girmez; ayaklanan ya da az vergi alan şehrin farkını kral ödemez.
func lord_odenegi() -> int:
	if statu != "vasal":
		return 0
	var t := 0.0
	for y in yerlesimler:
		if y["sahip"] == "Sen":
			t += GELIR[y.tur] * (clampf(refah(y) / 4000.0, 0.4, 1.6) if y.tur == "sehir" else 1.0)
	return maxi(0, clampi(parali_ucret(), LORD_ODENEGI, ODENEK_UST) - int(t * 0.5))

## Bağlı olduğun taçtan her gün gelen para
func hizmet_ucreti() -> int:
	return parali_ucret() if statu == "parali" else lord_odenegi()

func parali_ucret() -> int:
	return int((25 + int(guc(oyuncu()) * 0.6)) * Kanun.ucret_carpani())

func parali_olabilir(k: int) -> String:
	if statu != "bagimsiz":
		return "Önce şu anki bağlılığını bitirmelisin."
	if kisisel_dusman.has(k):
		return "Onlarla savaştasın."
	if int(iliski[k]) < -10:
		return "İlişkiniz çok kötü (%d)." % int(iliski[k])
	return Kanun.parali_engeli(k)

func parali_ol(k: int) -> String:
	var h := parali_olabilir(k)
	if h != "":
		return h
	statu = "parali"
	oyuncu_krallik = k
	Kanun.parali_basladi(k)
	haber("Gün %d: %s krallığına paralı asker olarak katıldın." % [gun(), kr(k)["ad"]])
	return ""

func vasal_olabilir(k: int) -> String:
	if statu == "haydut":
		return "Haydutların biatını kimse kabul etmez."
	if Kanun.seviye(k) >= 1:
		return "Orada aranıyorsun. Önce cezanı öde ya da kefaretini tamamla."
	if statu == "vasal":
		return "Zaten bir krallığa bağlısın."
	if statu == "parali" and oyuncu_krallik != k:
		return "Önce paralı asker sözleşmeni bitir."
	if oyuncuya_dusman(k) and statu != "kral":
		return "Onlarla savaştasın."
	if un < VASAL_UN:
		return "En az %d ün gerekir (şu an %d)." % [VASAL_UN, un]
	if int(iliski[k]) < VASAL_ILISKI:
		return "İlişkiniz en az %d olmalı (şu an %d)." % [VASAL_ILISKI, int(iliski[k])]
	return ""

func vasal_ol(k: int) -> String:
	var h := vasal_olabilir(k)
	if h != "":
		return h
	if statu == "kral":
		for y in yerlesimler:
			if y["krallik"] == OYUNCU_K:
				y["krallik"] = k
		for o in lordlarim():
			_lord_aktar(o, k)
		_ittifak_sil()
		for s in savaslar.filter(func(x): return x[0] == OYUNCU_K or x[1] == OYUNCU_K):
			savaslar.erase(s)
	statu = "vasal"
	oyuncu_krallik = k
	iliski_degistir(k, 10)
	haber("Gün %d: %s krallığına biat ettin. Artık onun lordusun." % [gun(), kr(k)["ad"]])
	return ""

## 1.1: vasallıktan taca geçmek hazırlık ister; aceleyle ilan edilen krallık bir ayda çöküyordu.
const TAC_UN := 120
const TAC_ALTIN := 1500
const TAC_ASKER := 40

func tac_engeli() -> String:
	if statu != "vasal" or oyuncu_krallik >= KRALLIKLAR.size() or yikik.has(oyuncu_krallik) or not yerlesimler.any(func(y): return y["sahip"] == "Sen"):
		return ""
	var n := toplam(oyuncu()["birlik"])
	if un >= TAC_UN and altin >= TAC_ALTIN and n >= TAC_ASKER:
		return ""
	return "Kendi krallığını ilan etmek için %d ün, %d altın ve %d asker gerekir (şu an %d ün, %d altın, %d asker). Para harcanmaz, ayakta kalacağını gösterir." % [TAC_UN, TAC_ALTIN, TAC_ASKER, un, altin, n]

## Vasalın payı: ünü arttıkça krallığın ona bırakacağı yerleşim sayısı artar
func vasal_payi() -> int:
	return 2 + un / 75

## Payı dolan vasalın aldığı yer krallığın en az topraklı lorduna geçer
func _vasal_devri(y: Dictionary) -> String:
	var sahip := {}
	for v in yerlesimler:
		if v["krallik"] == oyuncu_krallik:
			sahip[v["sahip"]] = int(sahip.get(v["sahip"], 0)) + 1
	var en: Dictionary = {}
	for o in ordular:
		if o["tur"] == "lord" and o["krallik"] == oyuncu_krallik and not o.get("esir", false):
			if en.is_empty() or int(sahip.get(o["ad"], 0)) < int(sahip.get(en["ad"], 0)):
				en = o
	if en.is_empty():
		return ""
	y["sahip"] = en["ad"]
	var odul := 500 if y["tur"] == "sehir" else 350
	Maliye.kalem = "savas"
	altin += odul
	iliski_degistir(oyuncu_krallik, 6)
	return "Kral payları böldü: %s artık %s adına yönetilecek. Sana %d altın ve krallığın minneti kaldı. Ünün arttıkça sana bırakılan yer sayısı artar (şimdi %d)." % [y["ad"], en["ad"], odul, vasal_payi()]

## Sözleşme ya da biattan ayrıl. Toprakların varsa onlarla kendi krallığını kurarsın.
func ayril(birak := false) -> String:
	var k := oyuncu_krallik
	if statu == "vasal" and not birak and tac_engeli() != "":
		return tac_engeli()
	if statu == "parali":
		Kanun.parali_ayrildi()
		statu = "bagimsiz"
		oyuncu_krallik = -1
		haber("Gün %d: %s ile sözleşmeni bitirdin." % [gun(), kr(k)["ad"]])
		return ""
	if statu != "vasal":
		return "Bağlı olduğun bir krallık yok."
	var topraklar := yerlesimler.filter(func(y): return y["sahip"] == "Sen")
	iliski_degistir(k, -40)
	if birak:
		for y in topraklar:
			y.erase("vergi")
			y.erase("insaat")
			y.erase("kent")
			Halk.temizle(y)
			y["sahip"] = IcSavas.hukumdar(k)
		topraklar = []
	if topraklar.is_empty():
		statu = "bagimsiz"
		oyuncu_krallik = -1
		haber("Gün %d: %s krallığından ayrıldın." % [gun(), kr(k)["ad"]])
		return ""
	krallik_kur("Özgür " + topraklar[0]["ad"])
	for y in topraklar:
		y["krallik"] = OYUNCU_K
	savas_ilan(k, OYUNCU_K)
	return ""

## Karakter oluşturmada verilen klan adı (yoksa boş).
func klan_adi() -> String:
	return String(oyuncu_gorunus.get("klan", ""))

func krallik_kur(ad: String) -> void:
	var eski := oyuncu_krallik
	var haydutken := statu == "haydut"
	var bagimsizdi := statu == "bagimsiz"
	statu = "kral"
	oyuncu_krallik = OYUNCU_K
	oyuncu_krallik_adi = ad
	taht = {}
	imparator = {}
	soylular = {}
	diplomasi = {}
	# Eski krallıktan kalan iddiacı ve küskünlük yeni tahta taşınmaz
	ordular = ordular.filter(func(o): return not o.get("taht", false) and not o.has("eyalet_isyani"))
	destek = maxi(destek, 60)
	yasa = ""
	if bagimsizdi:  # kişisel savaşlar yeni tahta geçer; vasallıktan kalma eski düşmanlık canlanmaz
		for k in kisisel_dusman:
			if ((k < KRALLIKLAR.size() and not yikik.has(k)) or (k == IcSavas.ASI and IcSavas.var_mi())) and not savasta(k, OYUNCU_K):
				savaslar.append([k, OYUNCU_K, gun(), 0, 0])
	kisisel_dusman.clear()
	if haydutken:
		# Eski haydut: bütün krallıklar düşman olarak başlar
		for k in KRALLIKLAR.size():
			if not yikik.has(k):
				savaslar.append([k, OYUNCU_K, gun(), 0, 0])
	haber("Gün %d: %s krallığını ilan ettin!" % [gun(), ad])
	if eski >= 0 and eski != OYUNCU_K:
		pass

func savas_ilan_et(k: int) -> String:
	if _ortak(OYUNCU_K, k):
		return "Önce savunma ittifakını bitirmelisin."
	if statu == "kral":
		Diplomasi.savas_aciliyor(k)
		savas_ilan(OYUNCU_K, k)
	elif statu == "bagimsiz":
		if not kisisel_dusman.has(k):
			kisisel_dusman.append(k)
		haber("Gün %d: Artık savaştasın: %s." % [gun(), IcSavas.ulke(k)])
	else:
		return "Savaş kararını bağlı olduğun krallık verir."
	iliski_degistir(k, -20)
	return ""

## Barış teklifi: zor durumdaki krallık kabul eder; yoksa haraç ister.
func baris_harac(k: int) -> int:
	if statu == "bagimsiz":
		return 0 if int(iliski[k]) > -30 else 300
	var s := _savas_kaydi(OYUNCU_K, k)
	if s.is_empty():
		return 0
	var yorg_k: int = s[3] if s[0] == k else s[4]
	var oran := krallik_gucu(k) / maxf(1.0, krallik_gucu(OYUNCU_K))
	if yorg_k >= 4 or oran < 0.8:
		return 0
	return int(clampf(oran - 0.6, 0.1, 3.0) * 1500.0)

func baris_teklif(k: int, harac_ode: bool) -> String:
	if statu == "bagimsiz":
		if not kisisel_dusman.has(k):
			return "Onlarla savaşta değilsin. Suçundan ötürü aranıyorsun, cezanı öde." if Kanun.azili(k) else "Onlarla savaşta değilsin."
		var h := baris_harac(k)
		if h > 0 and not harac_ode:
			return "harac:%d" % h
		if altin < h:
			return "Yeterli altının yok."
		altin -= h
		kisisel_dusman.erase(k)
		haber("Gün %d: %s ile barıştın." % [gun(), kr(k)["ad"]])
		return ""
	if statu != "kral":
		return "Barış kararını bağlı olduğun krallık verir."
	if not savasta(OYUNCU_K, k):
		return "Onlarla savaşta değilsin."
	var h := baris_harac(k)
	if h > 0 and not harac_ode:
		return "harac:%d" % h
	if altin < h:
		return "Yeterli altının yok."
	Maliye.kalem = "diplomasi"
	altin -= h
	baris_yap(OYUNCU_K, k)
	return ""

## Oyuncu bir orduyu yendi: ilişkiler ve savaş yorgunluğu değişir.
func oyuncu_yendi(d: Dictionary) -> void:
	Rehber.oldu("zafer")
	Yoldas.oldu("zafer", 1.0 if d["tur"] == "lord" else 0.4)
	Kesif.komutan_tanindi(d)
	Hafiza.yendin(d)
	Hikaye.yendin(d)
	Isler.yendin(d)
	Zafer.yendin(d)
	Demirci.yendin(d)
	if d.has("gorev"):
		d["oyuncu_yendi"] = true
		gorev_tamamla(d["gorev"])
	if d.has("gizli_kamp"):
		d["oyuncu_yendi_kamp"] = true
	if Kanun.yendin(d) or Imparatorluk.yendin(d):
		return
	if d["tur"] == "haydut":
		var p: Vector2 = d["konum"]
		iliski_degistir(bolge(p.x, p.y), 2)
		KoyYasami.cete_yenildi(p)
		return
	var k: int = d["krallik"]
	if k < 0:
		return
	iliski_degistir(k, -4)
	for s in savaslar:
		if s[0] == k: iliski_degistir(s[1], 3)
		elif s[1] == k: iliski_degistir(s[0], 3)
	if d["tur"] == "lord":
		yorgunluk_ekle(k, 1)


# ---------------------------------------------------------------- lordlar: yoldaşlar, esirler, ikna

const IKNA_FIYATI := 1500

func yoldas_hazirla(y: Dictionary) -> void:
	if y["tur"] != "sehir" or (y.has("yoldas") and Yoldas.bosta(String(y["yoldas"]))):
		return
	y["yoldas"] = _yeni_yoldas() if randf() < 0.6 else ""

func _yeni_yoldas() -> String:
	var teklifte := yerlesimler.map(func(x): return x.get("yoldas", ""))
	var bos: Array = Yoldas.adlar().filter(func(a): return Yoldas.bosta(a) and not teklifte.has(a) and not Yoldas.yeni_ayrildi(a))
	return bos[randi() % bos.size()] if not bos.is_empty() else ""

func yoldas_al(y: Dictionary) -> String:
	if y.get("yoldas", "") == "" or not Yoldas.bosta(y["yoldas"]):
		y["yoldas"] = ""
		return "Tavernada kimse yok."
	if yoldaslar.size() >= Yoldas.azami():
		return "En fazla %d yoldaşın olabilir. Ün arttıkça sınır yükselir." % Yoldas.azami()
	if altin < Yoldas.fiyat(y["yoldas"]):
		return "Yeterli altının yok."
	Maliye.kalem = "asker"
	altin -= Yoldas.fiyat(y["yoldas"])
	yoldaslar.append(Yoldas.yeni(y["yoldas"], randf_range(0.5, 0.7)))
	haber("Gün %d: %s sana katıldı." % [gun(), y["yoldas"]])
	y["yoldas"] = ""
	return ""

func lord_yap(i: int, y: Dictionary) -> String:
	if statu != "kral":
		return "Lord atamak için kendi krallığın olmalı."
	if y.is_empty() or y["sahip"] != "Sen" or y["krallik"] != OYUNCU_K:
		return "Verecek bir toprağın yok."
	if Yonetim.baskent_mi(y):
		return "Başkent lorda verilmez. Önce başkenti taşı."
	if Halk.isyanda(y):
		return "Ayaklanmış şehri kimse kabul etmez. Önce ayaklanmayı çöz."
	var yd: Dictionary = yoldaslar[i]
	yoldaslar.remove_at(i)
	y["sahip"] = yd["ad"]
	y.erase("vergi")
	y.erase("insaat")
	y.erase("kent")
	Halk.temizle(y)
	var o := _ordu("lord", yd["ad"], OYUNCU_K, y["konum"] + Vector2(3, -3), krallik_birligi(OYUNCU_K, 16))
	o["oyuncu_lordu"] = true
	o["emir"] = "serbest"
	ordular.append(o)
	Soylular.kayit(yd["ad"])["bag"] = 72.0  # yol arkadaşı vefalıdır
	haber("Gün %d: %s, %s lordu oldu." % [gun(), yd["ad"], y["ad"]])
	return ""

## Taç düşünce lordlar sahipsiz krallıkta kalmasın: yenilirlerse dirilemez, savaşları tanımazlardı.
func _lord_aktar(o: Dictionary, k: int) -> void:
	o["krallik"] = k
	for a in ["oyuncu_lordu", "emir", "hedef_yer"]:
		o.erase(a)
	if o.get("durum", "") != "yenik":
		o["durum"] = "bekle"
	o["yol"] = PackedVector2Array()

func lordlarim() -> Array:
	return ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == OYUNCU_K)

func esirler() -> Array:
	return ordular.filter(func(o): return o.get("esir", false))

## Yenilen lord esir düşer (kral değilse de).
func esir_al(d: Dictionary) -> void:
	if d["tur"] != "lord" or d["krallik"] == OYUNCU_K:
		return
	d["esir"] = true
	d["dirilis"] = saat + 1.0e6
	haber("Gün %d: %s esir düştü." % [gun(), d["ad"]])
	Hafiza.oldu(d["ad"], "esir")
	IcSavas.esir_dustu(d)

func _serbest(d: Dictionary, gecikme: float) -> void:
	d["esir"] = false
	d["dirilis"] = saat + gecikme
	Sifa.serbest_kaldi(d)

func esir_birak(d: Dictionary, karsiliksiz := true) -> void:
	var agirlandi := Sifa.agirlandi(d)
	_serbest(d, 24.0)
	iliski_degistir(d["krallik"], 11 if agirlandi else 8)
	Yoldas.oldu("merhamet")
	Hafiza.oldu(d["ad"], ("agirladin" if agirlandi else "saldin") if karsiliksiz else "fidye")
	haber("Gün %d: %s serbest bıraktın." % [gun(), Turkce.ek(d["ad"], "i")])

func fidye_degeri(d: Dictionary) -> int:
	return Sifa.fidye_degeri(d)

func esir_fidye(d: Dictionary, bedel := -1) -> void:
	Maliye.kalem = "savas"
	altin += bedel if bedel >= 0 else fidye_degeri(d)
	Yoldas.oldu("fidye")
	Yoldas.oldu("kazanc")
	_serbest(d, 24.0)
	iliski_degistir(d["krallik"], -3)
	Hafiza.oldu(d["ad"], "fidye")
	haber("Gün %d: %s fidyeyle serbest bırakıldı." % [gun(), d["ad"]])

## Esiri krallığına katılmaya ikna et (her esir için bir deneme).
func esir_ikna(d: Dictionary) -> String:
	if statu != "kral":
		return "Bunun için kendi krallığın olmalı."
	if d.get("lord_no", -1) == 0:
		return "Bir kral sana biat etmez."
	if d.get("ikna_denendi", false):
		return "Zaten reddetti."
	d["ikna_denendi"] = true
	if randf() < clampf((0.6 if Sifa.agirlandi(d) else 0.45) + Hafiza.ikna(d["ad"]) + (Yoldas.etki("elci") + Yonetim.etki("ikna") + Gecmis.etki("ikna") + Beceri.ikna() + Aile.ikna()) / 100.0, 0.05, 0.9):
		_lord_katil(d)
		_serbest(d, 12.0)
		return ""
	return "%s teklifini reddetti." % d["ad"]

func _lord_katil(d: Dictionary) -> void:
	Hafiza.katildi(d["ad"])
	yetenek_kazan("soz", 15.0)
	var eski: int = d["krallik"]
	iliski_degistir(eski, -15)
	d["krallik"] = OYUNCU_K
	d["oyuncu_lordu"] = true
	d["emir"] = "serbest"
	d["durum"] = "bekle" if not d.get("esir", false) else d["durum"]
	for y in yerlesimler:
		if y["sahip"] == d["ad"]:
			y["krallik"] = OYUNCU_K
	haber("Gün %d: %s, %s ayrılıp sana katıldı!" % [gun(), d["ad"], Turkce.ek(kr(eski)["ad"], "den")])

const Aileler := preload("res://kod/kampanya/aileler.gd")
const KoyYasami := preload("res://kod/kampanya/koy_yasami.gd")
const Kesif := preload("res://kod/kampanya/kesif.gd")
const Birlikler := preload("res://kod/kampanya/birlikler.gd")
const Ikmal := preload("res://kod/kampanya/ikmal.gd")
const Sifa := preload("res://kod/kampanya/sifa.gd")
const Ticaret := preload("res://kod/kampanya/ticaret.gd")
const Yoldas := preload("res://kod/kampanya/yoldas.gd")
const Komutan := preload("res://kod/oyun/komutan_zekasi.gd")

## Başka krallığın lordunu ikna et: toprağı az, krallığı yorgun olan daha kolay kabul eder.
func ikna_sansi(d: Dictionary) -> float:
	# Şehir ve kale sahibi lord daha bağlıdır
	var fief := 0.0
	for y in yerlesimler:
		if y["sahip"] == d["ad"]:
			fief += {"sehir": 0.30, "kale": 0.22, "koy": 0.15}[y["tur"]]
	var yorg := 0
	for s in savaslar:
		if s[0] == d["krallik"]: yorg += s[3]
		elif s[1] == d["krallik"]: yorg += s[4]
	return clampf(0.55 - fief + 0.04 * yorg + 0.004 * float(iliski[d["krallik"]]) + Aileler.ikna_etkisi(d["ad"]) + Casusluk.nifak_payi(d["ad"]) + Hafiza.ikna(d["ad"]) + (Yoldas.etki("elci") + Yonetim.etki("ikna") + Gecmis.etki("ikna") + Beceri.ikna() + Aile.ikna()) / 100.0, 0.05, 0.85)

func lord_ikna(d: Dictionary) -> String:
	if statu != "kral":
		return "Bunun için kendi krallığın olmalı."
	if d.get("lord_no", -1) == 0:
		return "Bir kral sana biat etmez."
	if gun() < int(d.get("teklif_gun", -100)) + 10:
		return "%s yakın zamanda reddetti, biraz bekle." % d["ad"]
	if altin < IKNA_FIYATI:
		return "Yeterli altının yok (%d gerekli)." % IKNA_FIYATI
	d["teklif_gun"] = gun()
	if randf() < ikna_sansi(d):
		altin -= IKNA_FIYATI
		_lord_katil(d)
		return ""
	return "%s teklifini reddetti." % d["ad"]

func _lord_gunu() -> void:
	for d in esirler():
		if randf() < Sifa.kacis_sansi(d):
			_serbest(d, 0.0)
			haber("Gün %d: Esirin %s kaçtı!" % [gun(), d["ad"]])
	if _son_gun % 10 == 0:
		for y in yerlesimler:
			if y["tur"] == "sehir":
				y["yoldas"] = _yeni_yoldas() if randf() < 0.4 else y.get("yoldas", "")

func _yerlesimde(o: Dictionary) -> bool:
	for y in yerlesimler:
		if (y["konum"] as Vector2).distance_to(o["konum"]) < 1.2 and not oyuncuya_dusman(yer_krallik(y)):
			return true
	return false

# ---------------------------------------------------------------- karakter gelişimi

const YETENEKLER := {
	"tek_el": ["Tek elli", "Kılıç ve balta hasarı"], "iki_el": ["İki elli", "İki elli kılıç hasarı"],
	"mizrak": ["Mızrak", "Mızrak hasarı"], "okculuk": ["Okçuluk", "Ok hasarı ve isabet"],
	"binicilik": ["Binicilik", "At hızı ve at üstünde hasar"], "liderlik": ["Liderlik", "Ordu sınırı, daha ucuz maaş"],
	"ticaret": ["Ticaret", "Daha iyi alış-satış fiyatı"], "taktik": ["Taktik", "Otomatik savaşta güç"],
	"hekimlik": ["Hekimlik", "Daha hızlı iyileşme, daha az asker kaybı"],
	"savunma": Beceri.YENI["savunma"], "atletizm": Beceri.YENI["atletizm"], "levazim": Beceri.YENI["levazim"],
	"gizlilik": Beceri.YENI["gizlilik"], "izcilik": Beceri.YENI["izcilik"], "kusatma": Beceri.YENI["kusatma"],
	"soz": Beceri.YENI["soz"], "idare": Beceri.YENI["idare"], "zanaat": Beceri.YENI["zanaat"],
}
const YETENEK_SINIRI := 150
const SILAH_YETENEGI := {"topuz": "tek_el", "kilic": "tek_el", "balta": "tek_el", "mizrak": "mizrak", "iki_elli": "iki_el"}

func _gelisim_baslat(bas: String) -> void:
	yetenek = {}
	yetenek_xp = {}
	seviye = 1
	tecrube = 0.0
	bos_puan = 0
	turnuva = {}
	turnuvalar = {}
	match bas:
		"lord":
			yetenek = {"liderlik": 30, "binicilik": 25, "tek_el": 25}
			ekipman = {"silah": 1, "zirh": 1, "migfer": 1, "at": 1}
		"tuccar":
			yetenek = {"ticaret": 35, "binicilik": 20}
			ekipman = {"silah": 0, "zirh": 0, "migfer": 0, "at": 1}
		"haydut":
			yetenek = {"tek_el": 30, "okculuk": 20, "taktik": 20}
			ekipman = {"silah": 1, "zirh": 0, "migfer": 0, "at": 0}
		_:
			yetenek = {"tek_el": 25, "okculuk": 25, "taktik": 15}
			ekipman = {"silah": 1, "zirh": 1, "migfer": 0, "at": 0}
	if gecmis != "":
		yetenek = Gecmis.bilgi()["yetenek"].duplicate()
		ekipman = Gecmis.bilgi()["ekipman"].duplicate()
	envanter = {}
	kusanilan = {}
	_esya_gecis(true)
	_ozellik_baslat(bas)

func yetenek_al(ad: String) -> int:
	return int(yetenek.get(ad, 0 if Beceri.YENI.has(ad) else 10))  # yeni beceriler sıfırdan başlar

func seviye_esigi() -> float:
	return 150.0 + 90.0 * seviye

## Kullandıkça gelişir; toplam tecrübe seviyeyi doldurur.
func yetenek_kazan(ad: String, xp: float) -> void:
	if xp <= 0.0:
		return
	var l := yetenek_al(ad)
	var x: float = float(yetenek_xp.get(ad, 0.0)) + xp * ogrenme_hizi(ad) * (1.0 + perk("ogrenme"))
	var gerek := 8.0 + l * 0.6
	while x >= gerek and l < YETENEK_SINIRI:
		x -= gerek
		l += 1
		gerek = 8.0 + l * 0.6
	yetenek[ad] = l
	yetenek_xp[ad] = x
	tecrube += xp
	while tecrube >= seviye_esigi():
		tecrube -= seviye_esigi()
		seviye += 1
		odak_puan += 1
		var ek := ""
		if seviye % 3 == 0:
			ozellik_puan += 1
			ek = " ve 1 özellik puanı"
		haber("Gün %d: Seviye atladın (%d)! 1 odak puanı%s kazandın." % [gun(), seviye, ek])

# ---- özellikler, odak, yetenek ağacı

const OZELLIKLER := {
	"kuvvet": ["Kuvvet", "Her puan yakın dövüş hasarını %1,5 artırır.", ["tek_el", "iki_el", "mizrak"]],
	"ceviklik": ["Çeviklik", "Her puan ok sapmasını %2 azaltır.", ["okculuk", "atletizm", "gizlilik"]],
	"dayaniklilik": ["Dayanıklılık", "Her puan savaşta +4 can verir.", ["binicilik", "savunma", "levazim"]],
	"kurnazlik": ["Kurnazlık", "Her puan haritada ordunu %1 hızlandırır.", ["taktik", "izcilik", "kusatma"]],
	"karizma": ["Karizma", "Her puan ordu sınırını 1 artırır.", ["liderlik", "ticaret", "soz"]],
	"zeka": ["Zekâ", "Her puan askerlerinin tecrübe kazancını %3 artırır.", ["hekimlik", "idare", "zanaat"]],
}
const OZELLIK_SINIRI := 10
const ODAK_SINIRI := 5
const PERK_ESIKLERI := [25, 50, 75, 100]
## Yetenek ağacı: her basamakta iki seçenek [ad, açıklama, etki, değer]
const PERKLER := {
	"tek_el": [
		[["Keskin ağız", "Tek elli silah hasarı +%6", "tek_el_hasar", 0.06], ["Kalkan duvarı", "Savaşta +12 can", "can", 12.0]],
		[["Seri vuruş", "Tek elli silah hasarı +%8", "tek_el_hasar", 0.08], ["Piyade eğitmeni", "Askerlerin tecrübe kazancı +%10", "tecrube", 0.1]],
		[["Kılıç dansı", "Tek elli silah hasarı +%10", "tek_el_hasar", 0.1], ["Sağlam duruş", "Savaşta +18 can", "can", 18.0]],
		[["Usta kılıççı", "Tek elli silah hasarı +%14", "tek_el_hasar", 0.14], ["Savaş narası", "Ordu morali +6", "moral", 6.0]]],
	"iki_el": [
		[["Ağır savuruş", "İki elli silah hasarı +%7", "iki_el_hasar", 0.07], ["Kalın yelek", "Savaşta +10 can", "can", 10.0]],
		[["Kemik kıran", "İki elli silah hasarı +%9", "iki_el_hasar", 0.09], ["Korkusuz", "Ordu morali +4", "moral", 4.0]],
		[["Kasırga", "İki elli silah hasarı +%11", "iki_el_hasar", 0.11], ["Yağmacı", "Savaş ganimeti +%15", "ganimet", 0.15]],
		[["Cellat", "İki elli silah hasarı +%15", "iki_el_hasar", 0.15], ["Efsanevi savaşçı", "Savaşta kazanılan ün +%20", "un", 0.2]]],
	"mizrak": [
		[["Uzun erim", "Mızrak hasarı +%7", "mizrak_hasar", 0.07], ["Mızrak duvarı", "Savaşta +10 can", "can", 10.0]],
		[["Delip geçen", "Mızrak hasarı +%9", "mizrak_hasar", 0.09], ["Süvari avcısı", "Otomatik savaşta güç +%5", "taktik_guc", 0.05]],
		[["Kargı hücumu", "Mızrak hasarı +%11", "mizrak_hasar", 0.11], ["Hızlı adımlar", "Haritada hız +%3", "harita_hiz", 0.03]],
		[["Mızrak ustası", "Mızrak hasarı +%15", "mizrak_hasar", 0.15], ["Sancaktar", "Ordu sınırı +6", "ordu_siniri", 6.0]]],
	"okculuk": [
		[["Dolu sadak", "Savaşa +6 okla girersin", "ok_sayisi", 6.0], ["Keskin göz", "Ok sapması -%8", "isabet", 0.08]],
		[["Güçlü çekiş", "Ok hasarı +%8", "ok_hasar", 0.08], ["Avcı", "Yiyecek tüketimi -%10", "yemek", 0.1]],
		[["Sakin nefes", "Ok sapması -%12", "isabet", 0.12], ["İkinci sadak", "Savaşa +10 okla girersin", "ok_sayisi", 10.0]],
		[["Ölüm yağmuru", "Ok hasarı +%15", "ok_hasar", 0.15], ["Usta okçu", "Ok sapması -%15", "isabet", 0.15]]],
	"binicilik": [
		[["Yol arkadaşı", "At hızı +%4", "at_hiz", 0.04], ["Seyis", "Haritada hız +%3", "harita_hiz", 0.03]],
		[["Hücum", "At hızı +%6", "at_hiz", 0.06], ["Eyer üstünde", "Savaşta +12 can", "can", 12.0]],
		[["Rüzgâr gibi", "Haritada hız +%5", "harita_hiz", 0.05], ["Süvari komutanı", "Otomatik savaşta güç +%6", "taktik_guc", 0.06]],
		[["Atlı efsane", "At hızı +%10", "at_hiz", 0.1], ["Akıncı", "Savaş ganimeti +%20", "ganimet", 0.2]]],
	"liderlik": [
		[["İlham verici", "Ordu morali +5", "moral", 5.0], ["Sözünün eri", "Asker toplama ücreti -%10", "asker_fiyat", 0.1]],
		[["Komutan", "Ordu sınırı +8", "ordu_siniri", 8.0], ["Tutumlu", "Asker maaşları -%8", "maas", 0.08]],
		[["Eğitimci", "Askerlerin tecrübe kazancı +%20", "tecrube", 0.2], ["Ucuz rütbe", "Kademe yükseltme bedeli -%25", "yukseltme", 0.25]],
		[["Ordular başkomutanı", "Ordu sınırı +15", "ordu_siniri", 15.0], ["Sevilen önder", "Ordu morali +10", "moral", 10.0]]],
	"ticaret": [
		[["Pazarlıkçı", "Alış-satış fiyatları %3 lehine", "fiyat", 0.03], ["Katır kervanı", "Kervan kârı +%15", "kervan_kar", 0.15]],
		[["Tüccar ağı", "Kervan kârı +%20", "kervan_kar", 0.2], ["Usta zanaat", "Atölye kârı +%20", "atolye_kar", 0.2]],
		[["Altın dil", "Alış-satış fiyatları %5 lehine", "fiyat", 0.05], ["Erzakçı", "Yiyecek tüketimi -%12", "yemek", 0.12]],
		[["Ticaret prensi", "Atölye ve kervan kârı +%25", "ticaret_prensi", 0.25], ["Hazinedar", "Asker maaşları -%10", "maas", 0.1]]],
	"taktik": [
		[["Pusu", "Otomatik savaşta güç +%5", "taktik_guc", 0.05], ["Kestirme yollar", "Haritada hız +%3", "harita_hiz", 0.03]],
		[["Kanat saldırısı", "Otomatik savaşta güç +%7", "taktik_guc", 0.07], ["Ganimet bölüşümü", "Savaş ganimeti +%15", "ganimet", 0.15]],
		[["Savaş planı", "Otomatik savaşta güç +%9", "taktik_guc", 0.09], ["Ün avcısı", "Savaşta kazanılan ün +%25", "un", 0.25]],
		[["Strateji ustası", "Otomatik savaşta güç +%12", "taktik_guc", 0.12], ["Gizli geçitler", "Haritada hız +%6", "harita_hiz", 0.06]]],
	"hekimlik": [
		[["Sargıcı", "Günde +5 iyileşme", "iyilesme", 5.0], ["Cerrah", "Savaşta asker kaybı -%8", "kayip", 0.08]],
		[["Şifalı otlar", "Günde +8 iyileşme", "iyilesme", 8.0], ["Temiz kamp", "Yiyecek tüketimi -%8", "yemek", 0.08]],
		[["Sahra hekimi", "Savaşta asker kaybı -%12", "kayip", 0.12], ["Moral bakımı", "Ordu morali +5", "moral", 5.0]],
		[["Mucize eller", "Savaşta asker kaybı -%18", "kayip", 0.18], ["Bilge", "Askerlerin tecrübe kazancı +%15", "tecrube", 0.15]]],
	"savunma": Beceri.PERKLER["savunma"],
	"atletizm": Beceri.PERKLER["atletizm"],
	"levazim": Beceri.PERKLER["levazim"],
	"gizlilik": Beceri.PERKLER["gizlilik"],
	"izcilik": Beceri.PERKLER["izcilik"],
	"kusatma": Beceri.PERKLER["kusatma"],
	"soz": Beceri.PERKLER["soz"],
	"idare": Beceri.PERKLER["idare"],
	"zanaat": Beceri.PERKLER["zanaat"],
}

func ozellik_al(ad: String) -> int:
	return int(ozellik.get(ad, 2))

func yetenek_ozelligi(y: String) -> String:
	for o in OZELLIKLER:
		if (OZELLIKLER[o][2] as Array).has(y):
			return o
	return "kuvvet"

func odak_al(y: String) -> int:
	return int(odak.get(y, 0))

## Öğrenme sınırı: bu seviyeden sonra yetenek çok yavaş gelişir.
func ogrenme_siniri(y: String) -> int:
	return mini(YETENEK_SINIRI, 20 + (15 if y == ustalik and y != "" else 0) + ozellik_al(yetenek_ozelligi(y)) * 10 + odak_al(y) * 25)

func ogrenme_hizi(y: String) -> float:
	var h := 0.55 + ozellik_al(yetenek_ozelligi(y)) * 0.12 + odak_al(y) * 0.35
	h *= Aile.ogrenme() * Meslek.carpan(meslek, y, yetenek_al(y)) * (1.0 + Yapi.ogrenme() / 100.0)
	if yetenek_al(y) >= ogrenme_siniri(y):
		h *= 0.1
	return h

func ozellik_ver(ad: String) -> void:
	if ozellik_puan > 0 and ozellik_al(ad) < OZELLIK_SINIRI:
		ozellik_puan -= 1
		ozellik[ad] = ozellik_al(ad) + 1

func odak_ver(y: String) -> void:
	if odak_puan > 0 and odak_al(y) < ODAK_SINIRI:
		odak_puan -= 1
		odak[y] = odak_al(y) + 1

func perk_secimi(y: String, basamak: int) -> int:
	var a: Array = perk_secim.get(y, [-1, -1, -1, -1])
	return int(a[basamak])

func perk_sec(y: String, basamak: int, secim: int) -> void:
	if not PERKLER.has(y) or basamak < 0 or basamak >= (PERKLER[y] as Array).size() or secim not in [0, 1]:
		return
	if yetenek_al(y) < PERK_ESIKLERI[basamak] or perk_secimi(y, basamak) >= 0:
		return
	var a: Array = perk_secim.get(y, [-1, -1, -1, -1]).duplicate()
	a[basamak] = secim
	perk_secim[y] = a
	haber("Gün %d: %s yeteneğinde \"%s\" seçtin." % [gun(), YETENEKLER[y][0], PERKLER[y][basamak][secim][0]])

## Seçilmeyi bekleyen yetenek ağacı basamağı sayısı
func bekleyen_perk() -> int:
	var n := 0
	for y in PERKLER:
		for i in (PERKLER[y] as Array).size():
			if yetenek_al(y) >= PERK_ESIKLERI[i] and perk_secimi(y, i) < 0:
				n += 1
	return n

## Seçilen yetenek ağacı etkilerinin toplamı
func perk(etki: String) -> float:
	var t := Esyalar.yadigar_etkisi(etki) + Zafer.etki(etki)
	for y in perk_secim:
		var a: Array = perk_secim[y]
		for i in a.size():
			if int(a[i]) >= 0 and PERKLER.has(y) and i < (PERKLER[y] as Array).size():
				var p: Array = PERKLER[y][i][int(a[i])]
				if p[2] == etki:
					t += float(p[3])
	return t

func yukseltme_bedeli(kademe: int) -> int:
	return int(YUKSELTME[kademe][1] * (1.0 - perk("yukseltme")))

func _ozellik_baslat(bas: String) -> void:
	ozellik = {"kuvvet": 2, "ceviklik": 2, "dayaniklilik": 2, "kurnazlik": 2, "karizma": 2, "zeka": 2}
	var ek: Dictionary = {"lord": {"karizma": 2, "dayaniklilik": 1}, "tuccar": {"karizma": 2, "kurnazlik": 1},
		"haydut": {"kuvvet": 1, "kurnazlik": 2}}.get(bas, {"kuvvet": 2, "ceviklik": 1})
	ek = Gecmis.bilgi().get("ozellik", ek)
	for o in ek:
		ozellik[o] += ek[o]
	odak = {}
	for y in yetenek:
		if int(yetenek[y]) >= 20:
			odak[y] = 1
	ozellik_puan = 1
	odak_puan = 2 + bos_puan + maxi(0, seviye - 1)
	bos_puan = 0
	perk_secim = {}

func puan_ver(ad: String) -> void:
	if bos_puan > 0 and yetenek_al(ad) < YETENEK_SINIRI:
		bos_puan -= 1
		yetenek[ad] = mini(YETENEK_SINIRI, yetenek_al(ad) + 5)

## Savaştan gelen yetenek tecrübesi {yetenek: xp}
func savas_kazanimi(k: Dictionary) -> void:
	var t := 0.0
	for ad in k:
		yetenek_kazan(ad, float(k[ad]))
		t += float(k[ad])
	yetenek_kazan("savunma", minf(20.0, t * 0.3))  # dövüşen korunmayı da öğrenir

func hekim_carpani() -> float:
	return (1.0 - yetenek_al("hekimlik") * 0.003) * (1.0 - perk("kayip"))

## Azalan getiri: eşik üstündeki payın bir bölümü işler. En iyi eşyayla bile kılıç sağlam eri tek vuruşta indirmez.
static func azalan(x: float, esik: float, pay: float) -> float:
	return x if x <= esik else esik + (x - esik) * pay

## Savaşta oyuncunun gücü: silah, zırh, yetenekler.
func oyuncu_gelisimi(arena_silahi := "") -> Dictionary:
	var sinif: String = arena_silahi if not arena_silahi.is_empty() else Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()]
	var sy: String = SILAH_YETENEGI[sinif]
	var koruma := {}
	var zirh_malzeme := {}
	const Temas := preload("res://kod/oyun/temas_sesi.gd")
	# Mevcut can katkısından ayrı, yalnızca isabet alan bölgeye küçük bir indirim.
	const TAVAN := {"govde": 0.14, "bas": 0.12, "eldiven": 0.08, "bacak": 0.09}
	var istenen := sy
	var hasar := 0.9
	var zirh := 0.0
	var kalkan := 0.0
	var yay := 1.0
	var ok := 20
	var at := 0.95
	var at_k := 0
	var eyer := 0.0
	for yv in kusanilan:
		var id: String = kusanilan[yv]
		if not Esyalar.var_mi(id):
			continue
		var t := Esyalar.tur(id)
		var dg := Esyalar.deger(id)
		match t:
			"bas", "govde", "eldiven", "bacak", "pelerin":
				zirh += dg
				if TAVAN.has(t):
					zirh_malzeme[t] = Temas.esya(id)
					koruma[t] = TAVAN[t] * clampf(Esyalar.kademe(id) / (3.0 if t in ["eldiven", "bacak"] else 4.0), 0.0, 1.0)
			"kalkan": kalkan = maxf(kalkan, dg)
			"yay": yay = maxf(yay, dg)
			"ok": ok = maxi(ok, int(dg))
			"at":
				at = dg
				at_k = Esyalar.kademe(id)
			"eyer": eyer = dg
			_:
				if t == istenen:
					hasar = maxf(hasar, dg)
	var govde: String = kusanilan.get("govde", "")
	var bas: String = kusanilan.get("bas", "")
	return {
		"hasar": azalan(hasar * (1.0 + yetenek_al(sy) * 0.004) * (1.0 + perk(sy + "_hasar") + ozellik_al("kuvvet") * 0.015), 1.5, 0.35),
		"koruma": koruma,
		"zirh_malzeme": zirh_malzeme,
		"can": azalan(zirh + kalkan * 0.1 + perk("can") + yetenek_al("savunma") * 0.2 + Aile.can() + ozellik_al("dayaniklilik") * 4.0, 130.0, 0.5),
		"at": at * (1.0 + yetenek_al("binicilik") * 0.0015) * (1.0 + perk("at_hiz")),
		"ok": azalan(yay * (1.0 + yetenek_al("okculuk") * 0.005) * (1.0 + perk("ok_hasar")), 1.5, 0.35),
		"ok_sayisi": ok + int(perk("ok_sayisi")),
		"at_can": Esyalar.at_cani(at_k) + yetenek_al("binicilik") * 0.4,
		"at_zirh": clampf(eyer * 0.015, 0.0, 0.4),
		"kalkan": kalkan * (1.0 + ozellik_al("dayaniklilik") * 0.03) if kalkan > 0.0 else 50.0,
		"sapma": clampf((1.0 - yetenek_al("okculuk") * 0.004) * (1.0 - perk("isabet") - ozellik_al("ceviklik") * 0.02), 0.3, 1.0),
		"zirh": clampi(Esyalar.kademe(govde) - 1, 0, 3) if Esyalar.var_mi(govde) else 0,
		"migfer": clampi(Esyalar.kademe(bas) - (1 if Esyalar.kademe(bas) > 1 else 0), 0, 3) if Esyalar.var_mi(bas) else 0,
	}

# ---------------------------------------------------------------- eşyalar ve envanter

## Eski kademe ekipmanını gerçek eşyalara çevirir (yeni oyun ve eski kayıtlar).
func _esya_gecis(yeni := false) -> void:
	var silah: Array = ["pasli_kilic", "kilic", "usta_kilici", "efsanevi_kilic"]
	if yeni:  # karakter oluştururken seçilen silah gerçekten elinde olsun
		silah = {"mizrak": ["av_mizragi", "savas_mizragi", "suvari_kargisi", "suvari_kargisi"], "iki_elli": ["ciftlik_tirpani", "uzun_kilic", "agir_kilic", "cellat_kilici"],
			"balta": ["odun_baltasi", "savas_baltasi", "sakalli_balta", "sakalli_balta"], "topuz": ["budakli_sopa", "demir_topuz", "sivri_topuz", "sivri_topuz"]}.get(Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()], silah)
	var govde := ["kapitone", "zincir_gomlek", "pul_zirh", "levha_zirh"]
	var bas := ["", "demir_baslik", "burunluk_migfer", "kapali_migfer"]
	var atlar := ["yuk_beygiri", "binek_ati", "savas_ati", "soylu_at"]
	kusanilan = {"silah1": silah[clampi(int(ekipman["silah"]), 0, 3)], "silah2": "tahta_kalkan", "silah3": "av_yayi", "silah4": "ok_sadagi",
		"govde": govde[clampi(int(ekipman["zirh"]), 0, 3)], "at": atlar[clampi(int(ekipman["at"]), 0, 3)], "bacak": "deri_cizme"}
	var b: String = bas[clampi(int(ekipman["migfer"]), 0, 3)]
	if b != "":
		kusanilan["bas"] = b

func esya_ekle(id: String, n := 1) -> void:
	if Esyalar.var_mi(id):
		envanter[id] = int(envanter.get(id, 0)) + n

func esya_eksilt(id: String, n := 1) -> bool:
	if int(envanter.get(id, 0)) < n:
		return false
	envanter[id] = int(envanter[id]) - n
	if int(envanter[id]) <= 0:
		envanter.erase(id)
	return true

## Envanterdeki eşyayı uygun yuvaya kuşanır (yuva boşsa "" ver, uygun ilk yuva seçilir)
func esya_kusan(id: String, yuva := "") -> String:
	if yuva == "":
		for yv in Esyalar.YUVALAR:
			if Esyalar.yuvaya_uyar(id, yv) and not kusanilan.has(yv):
				yuva = yv
				break
		if yuva == "":  # dolu silah yuvalarında aynı türün yerine geçer: yeni yay kılıcı indirmesin
			for yv in kusanilan:
				if Esyalar.yuvaya_uyar(id, yv) and Esyalar.var_mi(kusanilan[yv]) and Esyalar.tur(kusanilan[yv]) == Esyalar.tur(id):
					yuva = yv
					break
		if yuva == "":
			for yv in Esyalar.YUVALAR:
				if Esyalar.yuvaya_uyar(id, yv):
					yuva = yv
					break
	if yuva == "" or not Esyalar.yuvaya_uyar(id, yuva):
		return "Bu eşya oraya takılamaz"
	if not esya_eksilt(id):
		return "Envanterde yok"
	if kusanilan.has(yuva):
		esya_ekle(kusanilan[yuva])
	kusanilan[yuva] = id
	return ""

func esya_cikar(yuva: String) -> void:
	if kusanilan.has(yuva):
		esya_ekle(kusanilan[yuva])
		kusanilan.erase(yuva)

func esya_agirligi() -> float:
	var a := 0.0
	for id in envanter:
		a += Esyalar.agirlik(id) * int(envanter[id])
	for yv in kusanilan:
		a += Esyalar.agirlik(kusanilan[yv])
	return a

## Şehir dükkânı: haftada bir yenilenir; refaha göre daha iyi eşya
func dukkan(y: Dictionary) -> Dictionary:
	if not y.has("dukkan") or gun() - int(y.get("dukkan_gun", -99)) >= 7:
		var st := {}
		var zengin := refah(y) / 4000.0
		var ust := clampi(1 + int(zengin * 2.6), 2, 4)
		for i in randi_range(12, 17):
			var id := Esyalar.rastgele(1, ust, [], bolge(y["konum"].x, y["konum"].y), clampf(zengin - 0.6, -0.5, 0.5))
			if id != "":
				st[id] = int(st.get(id, 0)) + 1
		y["dukkan"] = st
		y["dukkan_gun"] = gun()
	return y["dukkan"]

func esya_alis_fiyati(id: String) -> int:
	return int(ceil(Esyalar.fiyat(id) * (1.0 - yetenek_al("ticaret") * 0.0008) * (1.0 - perk("fiyat")) * Gecmis.indirim("esya") * Beceri.esya()))

func esya_satis_fiyati(id: String) -> int:
	# İndirimler birikse de al-sat kazandırmaz
	return mini(int(Esyalar.fiyat(id) * (0.45 + (0.0 if Demirci.ozel_mi(id) else yetenek_al("ticaret") * 0.0008)) * (1.0 + perk("fiyat"))), int(esya_alis_fiyati(id) * 0.9))

func esya_satin_al(y: Dictionary, id: String) -> String:
	var st := dukkan(y)
	if int(st.get(id, 0)) <= 0:
		return "Dükkânda kalmadı"
	var f := esya_alis_fiyati(id)
	if altin < f:
		return "Yeterli altının yok (%d)" % f
	Maliye.kalem = "techizat"
	altin -= f
	st[id] = int(st[id]) - 1
	if int(st[id]) <= 0:
		st.erase(id)
	esya_ekle(id)
	yetenek_kazan("zanaat", minf(10.0, f / 150.0))
	yetenek_kazan("ticaret", f / 120.0)
	return ""

func esya_sat(y: Dictionary, id: String) -> String:
	if Esyalar.yadigar_mi(id):
		return "Yadigâr satılmaz"
	if not esya_eksilt(id):
		return "Envanterde yok"
	var f := esya_satis_fiyati(id)
	Maliye.kalem = "techizat"
	altin += f
	var st := dukkan(y)
	st[id] = int(st.get(id, 0)) + 1
	yetenek_kazan("ticaret", f / 120.0)
	return ""

## Savaştan ganimet: yenilen gücüne göre 0-3 eşya. Eşya adlarını döndürür.
## Ganimeti artıran her şey; sahnede, otomatik savaşta ve kuşatmada aynıdır.
## Yenilen ordudan çıkan altın. Çeteler yağmaladıklarını üstlerinde taşır: avlamak kaybı ve azığı karşılar.
const GANIMET_ER := 6
const GANIMET_HAYDUT := 11
const GANIMET_CETE := 20  # çetenin ilk yirmi kişisi: büyük çete aynı boydaki lorddan zengin olmasın
## Haydut gibi dolaşan ama yağma taşımayanlar: köy milisi, kervan koruması, ödül avcısı, bekçi, isyancı.
const YAGMASIZ := ["soygun", "avci", "siginak_baskini", "ayaklanma", "eyalet_isyani", "taht"]

func cete_mi(d: Dictionary) -> bool:
	return d["tur"] == "haydut" and not YAGMASIZ.any(func(a): return d.has(a))

func savas_ganimeti(d: Dictionary) -> int:
	var n: int = toplam(d["birlik"])
	var er := n * GANIMET_ER + (mini(n, GANIMET_CETE) * (GANIMET_HAYDUT - GANIMET_ER) if cete_mi(d) else 0)
	return int((20 + er + (150 if d["tur"] == "lord" else 0)) * ganimet_carpani())

func ganimet_carpani() -> float:
	return (1.0 + perk("ganimet")) * Gecmis.artis("ganimet") * Zafer.ganimet()

func ganimet_esyasi(d: Dictionary) -> Array:
	var adlar := []
	var n: int = toplam(d["birlik"])
	var adet := clampi(int(n / 8.0 + randf() * 1.5), 0, 3)
	var ust := 2 if d["tur"] == "haydut" else (3 if d["tur"] != "lord" or n < 40 else 4)
	for i in adet:
		var id := Esyalar.rastgele(1, ust, [], int(d.get("krallik", -1)), 0.5 if d["tur"] == "lord" else -0.3)
		if id != "":
			esya_ekle(id)
			adlar.append(Esyalar.tam_ad(id))
	if d["tur"] == "lord":
		var y := Esyalar.yadigar_bul(0.02)
		if y != "":
			haber("Gün %d: %s" % [gun(), y])
	return adlar

# ---------------------------------------------------------------- ekipman

## yuva -> [ad, fiyat, değer]: silah hasar çarpanı, zırh/miğfer ek can, at hız çarpanı
const EKIPMAN := {
	"silah": [["Paslı silah", 0, 1.0], ["Sağlam silah", 600, 1.12], ["Usta işi silah", 1800, 1.25], ["Efsanevi silah", 4500, 1.4]],
	"zirh": [["Deri yelek", 0, 0.0], ["Zincir zırh", 700, 30.0], ["Pul zırh", 2200, 60.0], ["Levha zırh", 5500, 100.0]],
	"migfer": [["Başlıksız", 0, 0.0], ["Demir başlık", 350, 15.0], ["Burunluklu miğfer", 1000, 30.0], ["Kapalı miğfer", 2500, 50.0]],
	"at": [["Yük beygiri", 0, 1.0], ["Binek atı", 500, 1.08], ["Savaş atı", 1500, 1.16], ["Soylu at", 4000, 1.25]],
}
const YUVA_ADI := {"silah": "Silah", "zirh": "Zırh", "migfer": "Miğfer", "at": "At"}

## Eskisi %30'una geri alınır.
func ekipman_fiyati(yuva: String, k: int) -> int:
	return int(EKIPMAN[yuva][k][1] * Gecmis.indirim("esya") * Beceri.esya()) - int(EKIPMAN[yuva][ekipman[yuva]][1] * 0.3)

func ekipman_al(yuva: String, k: int) -> String:
	if k <= int(ekipman[yuva]):
		return "Bundan iyisi zaten sende."
	var f := ekipman_fiyati(yuva, k)
	if altin < f:
		return "Yeterli altının yok (%d gerekli)." % f
	Maliye.kalem = "techizat"
	altin -= f
	ekipman[yuva] = k
	yetenek_kazan("zanaat", minf(10.0, f / 150.0))
	return ""

# ---------------------------------------------------------------- turnuva

const TURNUVA_ADLARI := ["Demir Yumruk Garth", "Kızıl Selin", "Yalçın", "Ser Aldous", "Boran", "Ingrid Kanlıbalta", "Tahir",
	"Ulric Taşkalkan", "Aras Şahin", "Mira", "Varg", "Leon Altınmızrak", "Doruk", "Sabra", "Gunnar", "Nezih", "Bayan Elsbeth", "Karaca"]
const TURNUVA_UCRETI := 100
const TURNUVA_ODULU := 600

func turnuva_var_mi(y: Dictionary) -> bool:
	if Turnuva.davetli(y):
		return true
	return y["tur"] == "sehir" and int(turnuvalar.get(y["ad"], 0)) >= gun() and not oyuncuya_dusman(yer_krallik(y))

func _turnuva_ac() -> void:
	var adaylar := yerlesimler.filter(func(y): return y["tur"] == "sehir" and int(turnuvalar.get(y["ad"], 0)) < gun())
	if adaylar.is_empty():
		return
	var y: Dictionary = adaylar[randi() % adaylar.size()]
	turnuvalar[y["ad"]] = gun() + randi_range(7, 12)

func _turnuva_gunu() -> void:
	var etkin := 0
	for ad in turnuvalar.keys():
		if int(turnuvalar[ad]) >= gun():
			etkin += 1
		else:
			turnuvalar.erase(ad)
			Turnuva.baskalari()
	Turnuva.gunluk()
	if etkin < 4 and randf() < 0.35:
		_turnuva_ac()

## Turnuva biçimi: 16 kişi, 4 tur. Her turda son iki takım ayakta kalınca tur biter,
## bu iki takımın bütün üyeleri (yere düşenler dahil) üst tura geçer.
const TURNUVA_TURLARI := [
	{"ad": "1. tur", "takim": 4, "kisi": 4},
	{"ad": "2. tur", "takim": 4, "kisi": 2},
	{"ad": "Yarı final", "takim": 4, "kisi": 1},
	{"ad": "Final", "takim": 2, "kisi": 1},
]
const TURNUVA_SETLERI := [["kilic", "Kılıç ve kalkan"], ["balta", "Balta ve kalkan"], ["mizrak", "Mızrak ve kalkan"], ["iki_elli", "İki elli kılıç"]]
const TURNUVA_RENKLERI := [Color("41587f"), Color("8a3a2c"), Color("a3843e"), Color("4d6a3c")]
const TURNUVA_RENK_ADLARI := ["Mavi", "Kızıl", "Sarı", "Yeşil"]

func turnuva_basla(y: Dictionary, bahis: int, cesit := "meydan", buyuk := false) -> String:
	if not turnuva.is_empty() or not bekleyen_savas.is_empty():
		return "Devam eden bir karşılaşma var."
	if not Turnuva.CESITLER.has(cesit) or (buyuk and not Turnuva.davetli(y)):
		return "Böyle bir turnuva yok."
	if bahis not in [0, 100, 300]:
		return "Geçersiz bahis."
	if altin < TURNUVA_UCRETI + bahis:
		return "Yeterli altının yok."
	altin -= TURNUVA_UCRETI + bahis
	var t := {"yer": y["ad"], "tur": 0, "bahis": bahis, "cesit": cesit, "buyuk": buyuk, "tohum": randi() % 100000}
	t["katilimci"] = Turnuva.katilimcilar(Turnuva.kisi_sayisi(t), buyuk)
	t["kalan"] = range(Turnuva.kisi_sayisi(t))
	turnuva = t
	if buyuk:
		Turnuva.durum()["davet"] = {}
	else:
		turnuvalar.erase(y["ad"])
	_turnuva_eslestir()
	return ""

## Bu turun takımlarını kur: oyuncu 0. takımda; kalanlar karışık dağıtılır.
func _turnuva_gecerli() -> bool:
	if not turnuva.has_all(["tur", "yer", "katilimci", "takimlar", "set", "bahis"]):
		return false
	if not turnuva.tur is int or turnuva.tur < 0 or turnuva.tur >= Turnuva.turlar(turnuva).size() or not Turnuva.CESITLER.has(turnuva.get("cesit", "meydan")):
		return false
	if not turnuva.set is int or turnuva.set < 0 or turnuva.set >= TURNUVA_SETLERI.size():
		return false
	var bicim: Dictionary = Turnuva.turlar(turnuva)[turnuva.tur]
	var kisi_sayisi := Turnuva.kisi_sayisi(turnuva)
	if not turnuva.katilimci is Array or turnuva.katilimci.size() != kisi_sayisi:
		return false
	if not turnuva.takimlar is Array or turnuva.takimlar.size() != bicim.takim:
		return false
	var gorulen := {}
	for takim in turnuva.takimlar:
		if not takim is Array or takim.size() != bicim.kisi:
			return false
		for id in takim:
			if not id is int or id < 0 or id >= kisi_sayisi or gorulen.has(id):
				return false
			var kisi = turnuva.katilimci[id]
			if not kisi is Dictionary or not kisi.has_all(["ad", "model", "beceri"]):
				return false
			gorulen[id] = true
	return turnuva.takimlar[0].has(0)

func _turnuva_eslestir() -> void:
	var bicim: Dictionary = Turnuva.turlar(turnuva)[int(turnuva["tur"])]
	var digerleri: Array = (turnuva["kalan"] as Array).filter(func(i): return i != 0)
	digerleri.shuffle()
	var takimlar := []
	var sira := [0] + digerleri
	for t in int(bicim["takim"]):
		var uyeler := []
		for j in int(bicim["kisi"]):
			var idx: int = t * int(bicim["kisi"]) + j
			if idx < sira.size():
				uyeler.append(sira[idx])
		takimlar.append(uyeler)
	turnuva["takimlar"] = takimlar
	turnuva["set"] = randi() % TURNUVA_SETLERI.size()
	if turnuva.get("cesit", "") == "atli":
		turnuva["set"] = 2  # mızrak

func turnuva_kurulumu() -> Dictionary:
	if not turnuva.has("takimlar"):
		_turnuva_eslestir()
	var o := oyuncu()
	var y := yerlesim_bul(turnuva["yer"])
	var p: Vector2 = y["konum"] if not y.is_empty() else o["konum"]
	var tur := int(turnuva["tur"])
	var cesit: String = turnuva.get("cesit", "meydan")
	var bicim: Dictionary = Turnuva.turlar(turnuva)[tur]
	var takimlar := []
	for t in (turnuva["takimlar"] as Array).size():
		var uyeler := []
		for i in turnuva["takimlar"][t]:
			if i == 0:
				continue
			var kt: Dictionary = turnuva["katilimci"][i]
			uyeler.append({"ad": kt["ad"], "beceri": float(kt["beceri"]) + tur * 0.04, "model": kt["model"]})
		takimlar.append({"renk": TURNUVA_RENKLERI[t], "ad": TURNUVA_RENK_ADLARI[t], "uyeler": uyeler})
	var set_: Array = TURNUVA_SETLERI[int(turnuva["set"])]
	var aciklama := "%d takım × %d kişi" % [bicim["takim"], bicim["kisi"]] if int(bicim["kisi"]) > 1 else ("herkes kendi için, %d kişi" % bicim["takim"] if int(bicim["takim"]) > 2 else "bire bir")
	var kur := {"turnuva": true, "muttefik": {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0},
		"dusman": {"piyade": 1, "okcu": 0, "suvari": 0, "atli_okcu": 0},
		"m_renk": TURNUVA_RENKLERI[0], "d_renk": TURNUVA_RENKLERI[1], "m_model": "paladin", "d_model": "sovalye",
		"m_boluk": [["kilic", 1.0]], "d_boluk": [["kilic", 1.0]], "d_beceri": 0.5,
		"m_beceri": 0.5, "m_moral": 100.0, "m_can": 100.0, "biyom": biyom(p.x, p.y), "dusman_adi": "Rakipler",
		"tur_adi": bicim["ad"], "oyuncu": oyuncu_gelisimi(set_[0]),
		"t_takimlar": takimlar, "t_set": set_[0], "t_set_adi": set_[1], "t_aciklama": aciklama,
		"t_gecen": 2 if cesit == "meydan" and tur < TURNUVA_TURLARI.size() - 1 else 1, "t_cesit": cesit, "t_buyuk": turnuva.get("buyuk", false), "t_son": tur == Turnuva.turlar(turnuva).size() - 1}
	if cesit == "okculuk":
		kur.erase("t_takimlar")
		kur["dusman"]["piyade"] = 0
		kur["t_aciklama"] = "üç hedef, %d ok" % Turnuva.OK_HAKKI
		kur["t_set_adi"] = "yay"
	return kur

## Bir tur bitti. gecen: üst tura geçen takımların sırası. Turnuva sürüyorsa "" döner, bittiyse sonuç metni.
func turnuva_sonucu(kazandi: bool, gecen: Array = [], seyirci := 0, ok_puani := 0) -> String:
	if not _turnuva_gecerli():
		turnuva = {}
		return "Turnuva kaydı geçersiz. Kampanyaya dönüyorsun."
	var t := turnuva
	var tur: int = t["tur"]
	var bicim: Dictionary = Turnuva.turlar(t)[tur]
	var cesit: String = t.get("cesit", "meydan")
	var buyuk: bool = t.get("buyuk", false)
	var tek: bool = cesit != "meydan"
	if cesit == "okculuk":
		return _okculuk_sonucu(t, ok_puani, seyirci)
	if not kazandi:
		turnuva = {}
		if buyuk:
			Turnuva._baskasi_sampiyon()
		else:
			Turnuva.bitti([9, 2, 1][tur] if tek else [9, 9, 2, 1][tur], t["katilimci"])
		# Geçilen turların ünü zaten işlendi.
		haber("Gün %d: %s turnuvasında elendin (%s)." % [gun(), t.yer, bicim.ad])
		return "TURNUVA: %s aşamasında %s ve elendin.\n%s" % [bicim["ad"], "yenildin" if tek else "takımın yenildi",
			("Bahsini (%d altın) kaybettin." % t["bahis"]) if t["bahis"] > 0 else "Bir dahaki sefere!"]
	# Eksik/tekrarlı sonuçta bir sonraki turu boş takımlarla başlatma.
	var gerekli := 1 if tek or tur == TURNUVA_TURLARI.size() - 1 else 2
	var kazananlar := [0]
	for ti in gecen:
		if ti is int and ti > 0 and ti < t.takimlar.size() and not kazananlar.has(ti):
			kazananlar.append(ti)
	if kazananlar.size() != gerekli:
		return ""  # Geçerli rakip sırası yoksa aynı tur tekrar oynanır, ödül verilmez.
	var yeni := []
	for ti in kazananlar:
		yeni.append_array(t.takimlar[ti])
	if tek:
		yeni = Turnuva.eleme(t["kalan"], t["katilimci"], int(t["takimlar"][1][0]))
	t["kalan"] = yeni
	t["tur"] = tur + 1
	t["seyirci"] = maxi(int(t.get("seyirci", 0)), seyirci)
	if int(t["tur"]) < Turnuva.turlar(t).size():
		un += 2
		_turnuva_eslestir()
		return ""
	# Şampiyon
	return _turnuva_kazanildi(t, turnuva_odulu(cesit, buyuk))

## Birincilik ödülü (bahis ve seyirci payı hariç)
func turnuva_odulu(cesit: String, buyuk := false) -> int:
	var o: int = Turnuva.SAMPIYON_ODULU if buyuk else {"duello": 450, "atli": 550, "okculuk": 400}.get(cesit, TURNUVA_ODULU)
	return int(o * Gecmis.artis("turnuva"))

func _turnuva_kazanildi(t: Dictionary, taban: int) -> String:
	turnuva = {}
	var buyuk: bool = t.get("buyuk", false)
	var ilgi := int(t.get("seyirci", 0))
	var atilan := int(taban * ilgi / 250.0)  # coşan seyirci arenaya para atar
	var odul := taban + atilan + int(t["bahis"]) * 4
	Maliye.kalem = "sozlesme"
	altin += odul
	var unu := 40 if buyuk else 15
	un += unu
	if buyuk:
		Turnuva._sampiyon("Sen")
		Turnuva._yeni_sezon()
	else:
		Turnuva.bitti(0, t["katilimci"])
	var metin := "%s\n%s turnuvasını kazandın.\nÖdül: %d altın%s · +%d ün" % ["BÜYÜK ŞAMPİYON!" if buyuk else "TURNUVA ŞAMPİYONU!", t["yer"], odul, (" (bahsin 4 katı dahil)" if t["bahis"] > 0 else ""), unu]
	if atilan > 0:
		metin += "\nSeyirci ilgisi %%%d: arenaya %d altın attılar." % [ilgi, atilan]
	var armagan := Esyalar.rastgele(3, 4, [], -1, 1.0)
	if armagan != "":
		esya_ekle(armagan)
		metin += "\nArmağan: %s (envanterine eklendi)" % Esyalar.tam_ad(armagan)
	var yadigar := Esyalar.yadigar_bul(1.0) if buyuk else ""
	if yadigar != "":
		metin += "\n" + yadigar
	haber("Gün %d: %s turnuvasını kazandın!" % [gun(), t["yer"]])
	return metin

func _okculuk_sonucu(t: Dictionary, puan: int, seyirci: int) -> String:
	var l: Array = Turnuva.ok_siralamasi(t, puan)
	var sira: int = l.find_custom(func(x): return x[0] == "Sen")
	var liste := "\n".join(range(mini(4, l.size())).map(func(i): return "%d. %s · %d puan" % [i + 1, l[i][0], l[i][1]]))
	t["seyirci"] = seyirci
	if sira == 0:
		return _turnuva_kazanildi(t, turnuva_odulu("okculuk", t.get("buyuk", false))) + "\n" + liste
	turnuva = {}
	if t.get("buyuk", false):
		Turnuva._baskasi_sampiyon()
	else:
		Turnuva.bitti(sira, t["katilimci"])
	var pay := int(turnuva_odulu("okculuk") * [0.0, 0.5, 0.25][sira]) if sira < 3 else 0
	Maliye.kalem = "sozlesme"
	altin += pay
	haber("Gün %d: %s okçuluk turnuvasında %d. oldun." % [gun(), t["yer"], sira + 1])
	return "OKÇULUK: %d. oldun, %d puan topladın.%s%s\n%s" % [sira + 1, puan, "\nÖdül: %d altın" % pay if pay > 0 else "",
		"\nBahsini (%d altın) kaybettin." % t["bahis"] if t["bahis"] > 0 else "", liste]

# ---------------------------------------------------------------- görevler (karakter hikâyesinin yola çıkış olayı)

const BORC_TUTARI := 2000
const BORC_GUN := 40

func gorev(tur: String) -> Dictionary:
	for g in gorevler:
		if g["tur"] == tur and g["durum"] == "aktif":
			return g
	return {}

func _yakin_yerlesim_adi(p: Vector2) -> String:
	var en := ""
	var ed := INF
	for y in yerlesimler:
		var dd: float = p.distance_to(y["konum"])
		if dd < ed:
			ed = dd
			en = y["ad"]
	return en

func _gorev_haydudu(ad: String, tur: String, merkez: Vector2, uzak: float, birlik: Dictionary) -> Dictionary:
	var p := merkez
	for i in 30:
		var a := randf() * TAU
		p = _bos_kara(merkez + Vector2(cos(a), sin(a)) * uzak, 10.0)
		if p.distance_to(merkez) > uzak * 0.6:
			break
	var o := _ordu("haydut", ad, -1, p, birlik)
	o["gorev"] = tur
	o["gorev_birlik"] = birlik.duplicate()
	ordular.append(o)
	return o

## Karakter oluşturmanın son adımında seçilen olay. ek: {"kardes": ad}
func gorev_baslat(tur: String, ek := {}) -> void:
	var p: Vector2 = oyuncu()["konum"]
	match tur:
		"intikam":
			var o := _gorev_haydudu("Kara Pençe çetesi", "intikam", p, 38.0, {"piyade": 11, "okcu": 4, "suvari": 0, "atli_okcu": 0})
			gorevler.append({"tur": tur, "ad": "Kül ve intikam", "durum": "aktif", "hedef": o["id"],
				"metin": "Köyünü yakan Kara Pençe çetesini bul ve yok et. Ödül: ün ve çetenin ganimeti."})
		"kardes":
			var kad: String = ek.get("kardes", "Kardeşin")
			var o2 := _gorev_haydudu("Köle tüccarları", "kardes", p, 70.0, {"piyade": 8, "okcu": 3, "suvari": 2, "atli_okcu": 0})
			gorevler.append({"tur": tur, "ad": "Kayıp kardeş", "durum": "aktif", "hedef": o2["id"], "kardes": kad,
				"metin": "%s köle tüccarlarının elinde. Onları yenersen %s yoldaşın olarak sana katılır." % [kad, kad]})
		"borc":
			var sehir := _yakin_yerlesim_adi(p)
			Maliye.kalem = "borc"
			altin += 1500
			gorevler.append({"tur": tur, "ad": "Tefecinin defteri", "durum": "aktif", "hedef": sehir, "bitis": gun() + BORC_GUN,
				"metin": "%s şehrindeki tefeciden 1500 altın borç aldın. %d. güne kadar o şehre dönüp %d altın ödemelisin; yoksa adın kara listeye yazılır." % [sehir, gun() + BORC_GUN, BORC_TUTARI]})
		"mektup":
			var adaylar := yerlesimler.filter(func(y): return y["tur"] == "sehir" and p.distance_to(y["konum"]) > 80.0)
			if adaylar.is_empty():
				adaylar = yerlesimler.filter(func(y): return y["tur"] == "sehir")
			var hedef: Dictionary = adaylar[randi() % adaylar.size()]
			gorevler.append({"tur": tur, "ad": "Mühürlü mektup", "durum": "aktif", "hedef": hedef["ad"], "krallik": hedef["krallik"],
				"metin": "Babanın mühürlü mektubunu %s şehrindeki eski dostuna ulaştır. Ödül: altın ve %s krallığının dostluğu." % [hedef["ad"], kr(hedef["krallik"])["ad"]]})
	var g: Dictionary = gorevler.back() if not gorevler.is_empty() else {}
	if not g.is_empty():
		haber("Gün %d: Yeni görev: %s" % [gun(), g["ad"]])

func gorev_tamamla(tur: String) -> String:
	var g := gorev(tur)
	if g.is_empty():
		return ""
	g["durum"] = "tamam"
	var sonuc := ""
	match tur:
		"intikam":
			un += 15
			altin += 400
			sonuc = "Kara Pençe çetesi yok edildi. Köyünün intikamını aldın! +15 ün, +400 altın."
		"kardes":
			var kad: String = g.get("kardes", "Kardeşin")
			yoldaslar.append(Yoldas.yeni(kad, 0.62))
			un += 5
			sonuc = "%s kurtarıldı ve yoldaşın olarak sana katıldı! +5 ün." % kad
		"borc":
			Maliye.kalem = "borc"
			altin -= BORC_TUTARI
			un += 5
			sonuc = "Borcunu zamanında ödedin. Sözünün eri olarak tanınıyorsun. +5 ün."
		"mektup":
			altin += 600
			un += 5
			iliski_degistir(int(g.get("krallik", 0)), 10)
			sonuc = "Mektubu teslim ettin. Babanın dostu seni ödüllendirdi: +600 altın, +5 ün, ilişki +10."
	haber("Gün %d: Görev tamamlandı: %s" % [gun(), g["ad"]])
	g["sonuc"] = sonuc
	return sonuc

func _gorev_gunu() -> void:
	var g := gorev("borc")
	if not g.is_empty() and gun() > int(g["bitis"]):
		g["durum"] = "basarisiz"
		un = maxi(0, un - 15)
		var y := yerlesim_bul(g["hedef"])
		if not y.is_empty():
			iliski_degistir(yer_krallik(y), -15)
		g["sonuc"] = "Borcunu ödemedin. Tefeciler adını her yere yaydı: -15 ün%s." % (", ilişki -15" if not y.is_empty() and yer_krallik(y) >= 0 else "")
		haber("Gün %d: Görev başarısız: %s" % [gun(), g["ad"]])

## Görev haydudunun yaklaşık yeri (günlükte ipucu olarak gösterilir).
func gorev_ipucu(g: Dictionary) -> String:
	if g["tur"] == "is":
		return Isler.ipucu(g)
	if g["tur"] in ["intikam", "kardes"]:
		for o in ordular:
			if o.get("id", -1) == g["hedef"]:
				return "En son %s yakınlarında görüldüler." % _yakin_yerlesim_adi(o["konum"])
	if g["tur"] in ["borc", "nakliye"]:
		return "Kalan süre: %d gün" % maxi(0, int(g["bitis"]) - gun())
	return ""

# Hanedan geçmişi her devirde bir satır büyür. Klanın ortak varlıkları yerinde kalır.
func evlilik_teklifi(k: int) -> Dictionary:
	var t := Evlilik.teklif(k, soy.size() + 1, iliski[k] if k >= 0 and k < iliski.size() else 0, un)
	if t.ad == "":
		return t
	if not es.is_empty():
		t.hata = "Zaten evlisin."
	elif not yasiyor(k) or oyuncuya_dusman(k):
		t.hata = "Bu sarayla şu an evlilik yapılamaz."
	elif not bekleyen_savas.is_empty() or not turnuva.is_empty():
		t.hata = "Önce savaşı veya turnuvayı bitir."
	elif t.hata == "" and altin < t.altin:
		t.hata = "Düğün için altın yetersiz."
	return t

func evlen(k: int) -> String:
	var t := evlilik_teklifi(k)
	if t.hata != "":
		return t.hata
	var adlar := ["Ayla", "Bora", "Selin", "Alp", "Derya", "Yiğit", "Umay", "Eren"]
	var varis := "%s %d" % [adlar[(k + soy.size()) % adlar.size()], soy.size() + 2]
	es = {"ad": t.ad, "gun": gun(), "varis": varis, "krallik": k, "yas": t.yas}
	Zafer.evlendi(k)
	Aile._varis_tazele()  # yetişkin çocuk varsa varis odur
	if Yonetim.kral():
		Diplomasi.guven_ekle(k, 15.0)
	altin -= t.altin
	iliski_degistir(k, 10)
	haber("%s ile %s evlendi. %s ile ilişkiler güçlendi." % [oyuncu_adi, t.ad, kr(k).ad])
	return ""

func miras_engeli() -> String:
	if statu == "kral" and not isyanci().is_empty():
		return "Önce taht mücadelesini sonuçlandır."
	if es.is_empty() and Aile.yetiskinler().is_empty():
		return "Önce bir evlilik bağı kur."
	if not bekleyen_savas.is_empty() or not turnuva.is_empty():
		return "Önce savaşı veya turnuvayı bitir."
	var kalan := maxi(int(Aile.durum()["devir"]) + Aile.DEVIR_ARA - gun(), 0 if es.is_empty() else int(es.gun) + 14 - gun())
	return "Devir için %d gün kaldı." % kalan if kalan > 0 else ""

func miras_devret() -> String:
	var engel := miras_engeli()
	if engel != "":
		return engel
	_miras_uygula(Aile.varis_adi(), "emekli")
	return ""

## Klanın başına yeni kişi geçer; mülk, ordu ve beceriler kalır. son: "emekli" ya da "öldü"
func _miras_uygula(ad: String, son: String) -> void:
	soy.append("%s ve %s · %d. gün" % [oyuncu_adi, es.ad, gun()] if not es.is_empty() else "%s · %d. gün" % [oyuncu_adi, gun()])
	_kimlik_yukle({})
	if statu == "kral":
		destek = maxi(0, destek - 15)
	var ek := Soylular.devral()
	if not es.is_empty():
		ad = es.varis  # meclis düzeninde son sözü lordlar söyler
	Aile.devral(ad, son)
	Turnuva.devral(oyuncu_adi)
	oyuncu_adi = ad
	if statu == "kral":
		if not taht.is_empty():
			taht["tac"] = 0  # varis kendi törenini yapar
		_taht_kontrol()
	un -= ceili(un * 0.2)
	es = {}
	haber("%s klan reisliğini ve tüm mülkleri devraldı.%s" % [oyuncu_adi, ek])

# Konsey ve taht
const Oylama := preload("res://kod/kampanya/oylama.gd")
const YASALAR := {"halk": "Halk fermanı", "sefer": "Sefer düzeni", "hazine": "Hazine payı"}
var yasa := ""
var destek := 60
var oylama_gunu := -10

func isyanci() -> Dictionary:
	for o in ordular:
		if o.get("taht", false):
			return o
	return {}

func konsey_gunu() -> void:
	if statu != "kral" or not isyanci().is_empty():
		return
	var degisim := int({"halk": 3, "hazine": -3, "sefer": -1}.get(yasa, 0))
	var vergiler := 0
	for y in yerlesimler:
		if y.tur == "sehir" and y.sahip == "Sen":
			vergiler += 1 - vergi_kademesi(y)
	var once := destek
	destek = clampi(destek + degisim + clampi(vergiler, -3, 3) + int(Yonetim.etki("destek")), 0, 100)
	if once > 35 and destek <= 35:
		haber("Gün %d: Halk desteği %d kaldı, 25 olunca taht iddiacısı çıkar. Halk sofrası, düşük vergi ya da halktan yana kanunlar yardım eder." % [gun(), destek])
	_taht_kontrol()

func _taht_kontrol() -> void:
	if statu != "kral" or destek > 25 or not isyanci().is_empty():
		return
	for y in yerlesimler:
		if y.sahip != "Sen":
			continue
		var p: Vector2 = y.konum
		for yon in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var aday: Vector2 = p + yon * 10.0
			if gecilir_mi(aday) and not yol_bul(p, aday).is_empty():
				p = aday
				break
		var rakip := _ordu("haydut", "Taht iddiacısı · " + y.ad, -1, p,
			{"piyade": 16 + mini(soy.size(), 6), "okcu": 6, "suvari": 3, "atli_okcu": 0})
		rakip["taht"] = true
		ordular.append(rakip)
		haber("%s yakınında isyan çıktı. Vergi gelirlerin yarıya indi. Hanedan ekranından rakibinle yüzleş." % y.ad)
		return

func uzlas() -> String:
	var rakip := isyanci()
	if statu != "kral" or rakip.is_empty() or not bekleyen_savas.is_empty():
		return "Şu anda uzlaşamazsın."
	if altin < 500:
		return "Uzlaşma için 500 altın gerekli."
	altin -= 500
	ordular.erase(rakip)
	destek = 55
	yasa = "halk"
	oylama_gunu = gun()
	haber("Taht iddiacısı çekildi. Halk fermanı yürürlüğe girdi.")
	return ""

func konsey_oylari(tur: String) -> Array:
	return Oylama.oylar(tur, destek, krallik_savasta(OYUNCU_K), not es.is_empty())

func yasa_sec(tur: String) -> String:
	if statu != "kral" or not YASALAR.has(tur) or not isyanci().is_empty():
		return "Konsey şu anda bu kararı alamaz."
	if tur == yasa or gun() < oylama_gunu + 5:
		return "Bu yasa şu anda oylanamaz."
	var cogunluk := konsey_oylari(tur).count(true) >= 2
	if not cogunluk and Yonetim.durum()["bicim"] == "mutlak":
		destek = maxi(0, destek - 5)
	elif not cogunluk:
		return "Çoğunluk sağlanamadı. Düşük vergiyle halk desteğini artırabilirsin."
	yasa = tur
	oylama_gunu = gun()
	var mesaj := "%s yürürlüğe girdi." % str(YASALAR[tur])
	haber(mesaj)
	return mesaj

func sofra_kur() -> String:
	if statu != "kral" or not isyanci().is_empty() or destek >= 100:
		return "Şimdi sofra kurulamaz."
	if altin < 250:
		return "Sofra için 250 altın gerekli."
	altin -= 250
	destek = mini(100, destek + 10)
	return "Halk sofrası kuruldu."

const Meslek := preload("res://kod/kampanya/meslek.gd")
const MIZAC := {"tutumlu": "Tutumlu · %10 az erzak", "atılgan": "Atılgan · %5 hızlı yürüyüş", "önder": "Önder · +4 asker sınırı"}
var meslek := ""
var mizac := ""
var ustalik := ""

func kimlik_sec(m: String, t: String) -> bool:
	if not meslek.is_empty() or not Meslek.ADLAR.has(m) or not MIZAC.has(t):
		return false
	meslek = m
	mizac = t
	return true

func ustalik_sec(y: String) -> bool:
	if ustalik != "" or not Meslek.beceriler(meslek).has(y) or yetenek_al(y) < 25:
		return false
	ustalik = y
	return true

func _kimlik_yukle(d: Dictionary) -> void:
	meslek = ""
	mizac = ""
	ustalik = ""
	if d.get("meslek") is String and d.get("mizac") is String and kimlik_sec(d.meslek, d.mizac):
		if d.get("ustalik") is String:
			ustalik_sec(d.ustalik)
