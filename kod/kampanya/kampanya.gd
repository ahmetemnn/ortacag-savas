extends Node
## Kampanya durumu: coğrafya, krallıklar, yerleşimler, haritada gezen ordular ve zaman.
## Otomatik yüklenir; savaş sahnesine geçip dönünce de yaşamaya devam eder.

const KAYIT := "user://kampanya.sav"
## Haritanın yarı boyutları (x: batı→doğu, y: kuzey→güney; 3D'de z).
const YARI := Vector2(220, 160)
const HUCRE := 4.0
## Oyun saati / gerçek saniye (zaman yalnız ordun yürürken ya da beklerken akar).
const SAAT_HIZI := 2.0

## Birlik türlerinin savaş gücü ağırlıkları
const GUC := {"piyade": 1.0, "okcu": 0.95, "suvari": 1.6, "atli_okcu": 1.5}
const TUR_ADI := {"piyade": "Piyade", "okcu": "Okçu", "suvari": "Süvari", "atli_okcu": "Atlı okçu"}

const KRALLIKLAR := [
	{"ad": "Aldrenor", "renk": Color("3d5fb0"), "renk2": Color("e8e4da"), "biyom": "ova", "merkez": Vector2(-128, 22), "model": "paladin",
		"piyade": [["kilic", 0.5], ["mizrak", 0.35], ["balta", 0.15]], "oran": [0.5, 0.2, 0.3, 0.0],
		"tarif": "Batı ovalarının ağır zırhlı şövalyeleri", "beceri": 0.55},
	{"ad": "Karvhal", "renk": Color("2f5a34"), "renk2": Color("1a1a1a"), "biyom": "dag", "merkez": Vector2(-25, -108), "model": "sovalye",
		"piyade": [["balta", 0.6], ["kilic", 0.25], ["iki_elli", 0.15]], "oran": [0.7, 0.2, 0.1, 0.0],
		"tarif": "Kuzey dağlarının baltalı klanları", "beceri": 0.55},
	{"ad": "Sereth", "renk": Color("c9a23e"), "renk2": Color("e6d3a3"), "biyom": "col", "merkez": Vector2(15, 118), "model": "paladin",
		"piyade": [["mizrak", 0.55], ["kilic", 0.45]], "oran": [0.45, 0.2, 0.2, 0.15],
		"tarif": "Güney çölünün şehirleri, hafif süvari ve mızraklılar", "beceri": 0.5},
	{"ad": "Tuvrak", "renk": Color("b8462a"), "renk2": Color("e88a2e"), "biyom": "bozkir", "merkez": Vector2(150, 0), "model": "sovalye",
		"piyade": [["kilic", 0.5], ["mizrak", 0.3], ["balta", 0.2]], "oran": [0.35, 0.15, 0.2, 0.3],
		"tarif": "Doğu bozkırının atlı okçu boyları", "beceri": 0.5},
	{"ad": "Velmira", "renk": Color("557a2c"), "renk2": Color("7a5a35"), "biyom": "orman", "merkez": Vector2(-100, -55), "model": "paladin",
		"piyade": [["kilic", 0.5], ["mizrak", 0.5]], "oran": [0.45, 0.4, 0.15, 0.0],
		"tarif": "Ormanlı göller ülkesinin okçuları", "beceri": 0.5},
	{"ad": "Ostgard", "renk": Color("6d7a8a"), "renk2": Color("2a3550"), "biyom": "kiyi", "merkez": Vector2(-188, -118), "model": "paladin",
		"piyade": [["kilic", 0.6], ["balta", 0.4]], "oran": [0.75, 0.15, 0.1, 0.0],
		"tarif": "Soğuk adaların kalkan duvarlı denizcileri", "beceri": 0.55},
	{"ad": "Drakmor", "renk": Color("2a2222"), "renk2": Color("9a1f1f"), "biyom": "volkan", "merkez": Vector2(118, 96), "model": "sovalye",
		"piyade": [["iki_elli", 0.55], ["balta", 0.25], ["kilic", 0.2]], "oran": [0.6, 0.15, 0.25, 0.0],
		"tarif": "Volkanik kara toprakların iki elli kılıçlıları", "beceri": 0.6},
	{"ad": "Halvenia", "renk": Color("6a3d8a"), "renk2": Color("d4af37"), "biyom": "ova", "merkez": Vector2(18, 4), "model": "paladin",
		"piyade": [["mizrak", 0.4], ["kilic", 0.45], ["balta", 0.15]], "oran": [0.55, 0.25, 0.2, 0.0],
		"tarif": "Merkezin zengin imparatorluğu, disiplinli piyade", "beceri": 0.55},
]

const YER_ADLARI := [
	["Aldrenhal", "Westmarch", "Brunvale", "Caer Lodan", "Harrowby", "Elmsford", "Dunmere"],
	["Karvhold", "Skarnheim", "Ulvgrat", "Dornak", "Grimsfjell", "Hollvik", "Járnberg"],
	["Sereth-Ka", "Ashmir", "Qadesh", "Zahrun", "Tel Varis", "Minra", "Suhail"],
	["Tuvra Orda", "Karasu", "Altınyurt", "Böriyar", "Ulagan", "Kızılbel", "Tengiz"],
	["Velmirith", "Silvarel", "Thornhollow", "Ilwen", "Mossgate", "Lirendal", "Fenhollow"],
	["Ostgard", "Kaldvik", "Stormholm", "Ravnsund", "Hvítnes"],
	["Drakmor", "Ashgrave", "Kul-Varak", "Emberfall", "Morrowgate", "Cinderreach", "Vulgrath"],
	["Halvenna", "Aurelion", "Valcastra", "Pontirra", "Mirabel", "Severa", "Lucerna"],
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
	"tuccar": {"ad": "Kervan tüccarı", "tarif": "Az asker ama çok para. (Ticaret sonraki sürümde gelecek.)",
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
var altin := 0
var saat := 8.0  # toplam oyun saati
var yerlesimler: Array = []  # {ad, tur: "sehir"/"kale"/"koy", krallik, konum, sahip}
var ordular: Array = []  # {id, ad, tur, krallik, konum, hedef, yol, birlik, durum, bekle, takip}
var sonraki_id := 1
var olaylar: Array = []  # son olaylar (haber akışı)
## Savaş sahnesine giderken: {dusman_id, kurulum}
var bekleyen_savas := {}

func _ready() -> void:
	_n.seed = 4242
	_n.frequency = 0.011
	_n.fractal_octaves = 4
	_n2.seed = 99
	_n2.frequency = 0.03
	_n2.fractal_octaves = 3

# ---------------------------------------------------------------- coğrafya

## > 0 ise kara.
func kara_degeri(x: float, z: float) -> float:
	var n := _n.get_noise_2d(x, z)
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
	var v := kara_degeri(x, z)
	if v <= 0.0:
		return maxf(-4.0, v * 30.0) - 0.4
	var h := 0.3 + minf(v, 0.25) * 4.0
	h += (_n2.get_noise_2d(x, z) * 0.5 + 0.5) * 2.2 * smoothstep(0.0, 0.15, v)
	# Kuzey dağları (Karvhal)
	var dag := smoothstep(-55.0, -100.0, z) * smoothstep(-200.0, -150.0, x) * (1.0 - smoothstep(60.0, 110.0, x))
	dag *= smoothstep(55.0, 85.0, Vector2(x, z).distance_to(KRALLIKLAR[5]["merkez"]))
	if dag > 0.0:
		var r := 1.0 - absf(_n.get_noise_2d(x * 2.3, z * 2.3))
		h += dag * pow(r, 3.0) * 20.0 * smoothstep(0.02, 0.2, v)
	# Doğu-güney sırt (Sereth ile Drakmor arası)
	var sirt := 1.0 - smoothstep(0.0, 14.0, _parca_uzakligi(Vector2(x, z), Vector2(70, 60), Vector2(78, 150)))
	h += sirt * (6.0 + _n2.get_noise_2d(x * 2.0, z * 2.0) * 4.0)
	# Volkan
	var dv := Vector2(x, z).distance_to(VOLKAN)
	h += 17.0 * pow(maxf(0.0, 1.0 - dv / 28.0), 1.6) - 5.0 * maxf(0.0, 1.0 - dv / 4.0)
	return h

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

## Savaş alanı türü: "ova", "orman", "bozkir", "col", "kar", "volkan", "kiyi"
func biyom(x: float, z: float) -> String:
	var h := yukseklik(x, z)
	var b: String = KRALLIKLAR[bolge(x, z)]["biyom"]
	if b == "volkan" or b == "col":
		return b
	if h > 9.0 or (b == "dag" and h > 6.0):
		return "kar"
	return b

func kara_mi(p: Vector2) -> bool:
	return yukseklik(p.x, p.y) > 0.15

## Yürünemez: deniz ve karlı zirveler.
func gecilir_mi(p: Vector2) -> bool:
	var h := yukseklik(p.x, p.y)
	return h > 0.15 and h < 13.0

func izgara_hazirla() -> void:
	if izgara != null:
		return
	izgara = AStarGrid2D.new()
	izgara.region = Rect2i(0, 0, int(YARI.x * 2 / HUCRE), int(YARI.y * 2 / HUCRE))
	izgara.cell_size = Vector2(HUCRE, HUCRE)
	izgara.offset = -YARI + Vector2(HUCRE, HUCRE) * 0.5
	izgara.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	izgara.update()
	for j in izgara.region.size.y:
		for i in izgara.region.size.x:
			var p := izgara.offset + Vector2(i, j) * HUCRE
			if not gecilir_mi(p):
				izgara.set_point_solid(Vector2i(i, j), true)
			else:
				var h := yukseklik(p.x, p.y)
				var b := biyom(p.x, p.y)
				izgara.set_point_weight_scale(Vector2i(i, j), 1.0 + maxf(0.0, h - 4.0) * 0.25 + (0.4 if b == "orman" else 0.0))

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
	var yol := izgara.get_point_path(ca, cb, true)
	if yol.size() > 0 and gecilir_mi(b):
		yol[yol.size() - 1] = b
	# Gereksiz ara noktaları at (düz çizgide yürünebilen)
	var sade := PackedVector2Array()
	if yol.is_empty():
		return sade
	sade.append(yol[0])
	var i := 0
	while i < yol.size() - 1:
		var j := yol.size() - 1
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

func yeni_oyun(bas: String, krallik := -1) -> void:
	seed(int(Time.get_unix_time_from_system()))
	aktif = true
	baslangic = bas
	oyuncu_krallik = krallik if bas == "lord" else -1
	altin = BASLANGICLAR[bas]["altin"]
	saat = 8.0
	yerlesimler.clear()
	ordular.clear()
	olaylar.clear()
	sonraki_id = 1
	bekleyen_savas = {}
	izgara_hazirla()
	_yerlesimleri_kur()
	for k in KRALLIKLAR.size():
		for l in 3:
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
			bas_yeri = {"konum": _bos_kara(Vector2(-55, -20), 30.0)}
		"tuccar":
			bas_yeri = yerlesimler.filter(func(y): return y["krallik"] == 2 and y["tur"] == "sehir")[0]
		_:
			bas_yeri = yerlesimler.filter(func(y): return y["krallik"] == 7 and y["tur"] == "sehir")[0]
	var o := _ordu("oyuncu", "Senin ordun", oyuncu_krallik, bas_yeri["konum"] + Vector2(3, 3), BASLANGICLAR[bas]["birlik"].duplicate())
	o["id"] = 0
	ordular.push_front(o)
	haber("Gün 1: Yolculuğun başlıyor. " + BASLANGICLAR[bas]["tarif"])
	kaydet()

func _bos_kara(merkez: Vector2, r: float) -> Vector2:
	for i in 200:
		var p := merkez + Vector2(randf_range(-r, r), randf_range(-r, r))
		if gecilir_mi(p) and yukseklik(p.x, p.y) < 6.0:
			return p
	return merkez

func _yerlesimleri_kur() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 777
	for k in KRALLIKLAR.size():
		var adlar: Array = YER_ADLARI[k]
		var turler := ["sehir", "kale", "koy", "sehir", "koy", "kale", "koy"]
		var merkez: Vector2 = KRALLIKLAR[k]["merkez"]
		var konumlar: Array[Vector2] = []
		var deneme := 0
		while konumlar.size() < adlar.size() and deneme < 4000:
			deneme += 1
			var p: Vector2 = merkez if konumlar.is_empty() else merkez + Vector2(r.randf_range(-62, 62), r.randf_range(-58, 58))
			if not gecilir_mi(p) or yukseklik(p.x, p.y) > 7.0 or bolge(p.x, p.y) != k:
				if konumlar.is_empty():
					merkez += Vector2(r.randf_range(-6, 6), r.randf_range(-6, 6))
				continue
			var yakin := false
			for y in yerlesimler:
				if p.distance_to(y["konum"]) < 20.0:
					yakin = true
			for q in konumlar:
				if p.distance_to(q) < 20.0:
					yakin = true
			if yakin:
				continue
			konumlar.append(p)
			yerlesimler.append({"ad": adlar[konumlar.size() - 1], "tur": turler[konumlar.size() - 1], "krallik": k,
				"konum": p, "sahip": LORDLAR[k][(konumlar.size() - 1) % 3]})

func _ordu(tur: String, ad: String, krallik: int, konum: Vector2, birlik: Dictionary) -> Dictionary:
	var o := {"id": sonraki_id, "ad": ad, "tur": tur, "krallik": krallik, "konum": konum, "hedef": konum,
		"yol": PackedVector2Array(), "birlik": birlik, "durum": "bekle", "bekle": randf_range(0.0, 10.0), "takip": -1,
		"kacis": 0.0, "dirilis": 0.0, "lord_no": -1}
	sonraki_id += 1
	return o

func krallik_birligi(k: int, sayi: int) -> Dictionary:
	var oran: Array = KRALLIKLAR[k]["oran"]
	var b := {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	var turler := ["piyade", "okcu", "suvari", "atli_okcu"]
	for i in 4:
		b[turler[i]] = int(round(sayi * oran[i]))
	return b

func _lord_cikar(k: int, l: int, ilk: bool) -> void:
	var evler := yerlesimler.filter(func(y): return y["krallik"] == k)
	var ev: Dictionary = evler[l % evler.size()] if ilk else evler[0]
	var sayi := randi_range(28, 48) if ilk else 18
	if l == 0:
		sayi += 12
	var o := _ordu("lord", LORDLAR[k][l], k, ev["konum"] + Vector2(randf_range(-4, 4), randf_range(-4, 4)), krallik_birligi(k, sayi))
	o["lord_no"] = l
	ordular.append(o)

const HAYDUT_ADLARI := {"orman": "Orman eşkıyaları", "kar": "Dağ haydutları", "dag": "Dağ haydutları", "col": "Çöl akıncıları",
	"bozkir": "Bozkır yağmacıları", "kiyi": "Deniz yağmacıları", "volkan": "Kül haydutları", "ova": "Yol kesiciler"}

func _haydut_cikar() -> void:
	var p := _bos_kara(Vector2.ZERO, 190.0)
	# Yerleşimlerin dibinde doğmasınlar
	for i in 20:
		var yakin := false
		for y in yerlesimler:
			if p.distance_to(y["konum"]) < 14.0:
				yakin = true
		if not yakin:
			break
		p = _bos_kara(Vector2.ZERO, 190.0)
	var b := biyom(p.x, p.y)
	var sayi := randi_range(6, 18)
	var birlik := {"piyade": int(sayi * 0.7), "okcu": sayi - int(sayi * 0.7), "suvari": 0, "atli_okcu": 0}
	if b == "bozkir" or b == "col":
		birlik["atli_okcu"] = randi_range(1, 4)
	ordular.append(_ordu("haydut", HAYDUT_ADLARI.get(b, "Haydutlar"), -1, p, birlik))

# ---------------------------------------------------------------- ilişkiler ve güç

func savasta(a: int, b: int) -> bool:
	for s in SAVASLAR:
		if (s[0] == a and s[1] == b) or (s[0] == b and s[1] == a):
			return true
	return false

func dusman_mi(a: Dictionary, b: Dictionary) -> bool:
	var ta: String = a["tur"]
	var tb: String = b["tur"]
	if ta == "haydut" and tb == "haydut":
		return false
	if ta == "oyuncu" or tb == "oyuncu":
		var digeri := b if ta == "oyuncu" else a
		if baslangic == "haydut":
			return digeri["tur"] != "haydut"
		if digeri["tur"] == "haydut":
			return true
		return oyuncu_krallik >= 0 and savasta(oyuncu_krallik, digeri["krallik"])
	if ta == "haydut" or tb == "haydut":
		return true
	return savasta(a["krallik"], b["krallik"])

static func toplam(b: Dictionary) -> int:
	var t := 0
	for k in b:
		t += int(b[k])
	return t

func guc(o: Dictionary) -> float:
	var g := 0.0
	for k in o["birlik"]:
		g += float(o["birlik"][k]) * GUC[k]
	var beceri := 0.4 if o["tur"] == "haydut" else (0.55 if o["krallik"] < 0 else float(KRALLIKLAR[o["krallik"]]["beceri"]))
	if o["tur"] == "oyuncu":
		g += 4.0
	return g * (0.6 + beceri)

func hiz(o: Dictionary) -> float:
	var t := maxi(1, toplam(o["birlik"]))
	var atli := float(o["birlik"]["suvari"] + o["birlik"]["atli_okcu"]) / t
	var v := 4.2 + atli * 1.6 - clampf((t - 20) * 0.012, 0.0, 0.9)
	if o["tur"] == "haydut":
		v += 0.3
	if o["tur"] == "oyuncu":
		v += 0.4
	var b := biyom(o["konum"].x, o["konum"].y)
	if b == "orman" or b == "kar":
		v *= 0.8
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
		"oyuncu":
			if oyuncu_krallik >= 0: return KRALLIKLAR[oyuncu_krallik]["renk"]
			if baslangic == "haydut": return Color("3b3530")
			if baslangic == "tuccar": return Color("2f7f7a")
			return Color("8a5a2b")
	return KRALLIKLAR[o["krallik"]]["renk"]

func model(o: Dictionary) -> String:
	if o["krallik"] >= 0:
		return KRALLIKLAR[o["krallik"]]["model"]
	return "sovalye" if o["tur"] == "haydut" else "paladin"

func gun() -> int:
	return int(saat / 24.0) + 1

func haber(metin: String) -> void:
	olaylar.push_front(metin)
	if olaylar.size() > 6:
		olaylar.pop_back()

# ---------------------------------------------------------------- otomatik çözüm

## İki ordu arasında savaşı hesaplar; kayıpları uygular. Kazanan a ise true.
func otomatik_coz(a: Dictionary, b: Dictionary) -> bool:
	var ga := guc(a)
	var gb := guc(b)
	var ba := toplam(a["birlik"])
	var bb := toplam(b["birlik"])
	var tur := 0
	while tur < 40:
		tur += 1
		_kayip(a, int(ceil(gb / maxf(1.0, ga + gb) * maxf(ba, bb) * randf_range(0.05, 0.12))))
		_kayip(b, int(ceil(ga / maxf(1.0, ga + gb) * maxf(ba, bb) * randf_range(0.05, 0.12))))
		ga = guc(a)
		gb = guc(b)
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
		ordular.erase(o)

# ---------------------------------------------------------------- kayıt

func kaydet() -> void:
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"surum": 1, "baslangic": baslangic, "oyuncu_krallik": oyuncu_krallik, "altin": altin, "saat": saat,
		"yerlesimler": yerlesimler, "ordular": ordular, "sonraki_id": sonraki_id, "olaylar": olaylar, "bekleyen_savas": bekleyen_savas})

func kayit_var() -> bool:
	return FileAccess.file_exists(KAYIT)

func yukle() -> bool:
	var f := FileAccess.open(KAYIT, FileAccess.READ)
	if f == null:
		return false
	var d = f.get_var()
	if not d is Dictionary or d.get("surum", 0) != 1:
		return false
	baslangic = d["baslangic"]
	oyuncu_krallik = d["oyuncu_krallik"]
	altin = d["altin"]
	saat = d["saat"]
	yerlesimler = d["yerlesimler"]
	ordular = d["ordular"]
	sonraki_id = d["sonraki_id"]
	olaylar = d["olaylar"]
	bekleyen_savas = d["bekleyen_savas"]
	aktif = true
	izgara_hazirla()
	return true

# ---------------------------------------------------------------- savaş sahnesi ile bağlantı

const VARSAYILAN_BOLUK := [["mizrak", 0.3], ["kilic", 0.45], ["balta", 0.25]]
const HAYDUT_BOLUK := [["balta", 0.4], ["kilic", 0.4], ["iki_elli", 0.2]]

func _boluk(o: Dictionary) -> Array:
	if o["krallik"] >= 0:
		return KRALLIKLAR[o["krallik"]]["piyade"]
	if o["tur"] == "haydut" or (o["tur"] == "oyuncu" and baslangic == "haydut"):
		return HAYDUT_BOLUK
	return VARSAYILAN_BOLUK

func savas_kurulumu(d: Dictionary) -> Dictionary:
	var o := oyuncu()
	var p: Vector2 = o["konum"]
	var db := 0.4 if d["tur"] == "haydut" else (float(KRALLIKLAR[d["krallik"]]["beceri"]) if d["krallik"] >= 0 else 0.5)
	return {"muttefik": o["birlik"].duplicate(), "dusman": d["birlik"].duplicate(),
		"m_renk": renk(o), "d_renk": renk(d), "m_model": model(o), "d_model": model(d),
		"m_boluk": _boluk(o), "d_boluk": _boluk(d), "d_beceri": db, "m_beceri": 0.45,
		"biyom": biyom(p.x, p.y), "dusman_adi": d["ad"], "haydut": d["tur"] == "haydut"}

## Savaş sahnesinden dönüş: kayıp oranlarını gerçek ordulara uygula.
func savas_sonucu(kazandi: bool, m_oran: float, d_oran: float) -> void:
	var o := oyuncu()
	var d := ordu_bul(bekleyen_savas.get("dusman_id", -1))
	bekleyen_savas = {}
	var once := toplam(o["birlik"])
	oranla_kayip(o, m_oran)
	var metin := ""
	if d.is_empty():
		metin = "Savaş bitti."
	elif kazandi:
		var g := 20 + toplam(d["birlik"]) * 6 + (150 if d["tur"] == "lord" else 0)
		altin += g
		metin = "ZAFER! %s yenildi.\nKaybın: %d asker · Ganimet: %d altın" % [d["ad"], once - toplam(o["birlik"]), g]
		haber("Gün %d: %s ordusunu yendin." % [gun(), d["ad"]])
		yenildi(d)
	else:
		oranla_kayip(d, d_oran)
		metin = yenilgi_uygula(d)
	o["kacis"] = saat + 2.5
	set_meta("sonuc", metin)
	kaydet()

## Oyuncu yenildi: ordusunun çoğu dağılır, en yakın dost yerleşime çekilir, zaman geçer.
func yenilgi_uygula(d: Dictionary) -> String:
	var o := oyuncu()
	var once := toplam(o["birlik"])
	oranla_kayip(o, 0.6)
	var kayip_altin := int(altin * 0.25)
	altin -= kayip_altin
	var en := {}
	var en_d := INF
	for y in yerlesimler:
		if o["krallik"] >= 0 and savasta(o["krallik"], y["krallik"]):
			continue
		var dist: float = (y["konum"] as Vector2).distance_to(o["konum"])
		if dist > 25.0 and dist < en_d:
			en_d = dist
			en = y
	if not en.is_empty():
		o["konum"] = en["konum"] + Vector2(3, 3)
	o["yol"] = PackedVector2Array()
	saat += 24.0
	haber("Gün %d: %s seni yendi." % [gun(), d["ad"]])
	return "YENİLGİ. %s seni yendi.\nOrdunun çoğu dağıldı (%d → %d asker), %d altın kaybettin.\nYaralı halde %s yakınlarına çekildin; bir gün geçti." % [
		d["ad"], once, toplam(o["birlik"]), kayip_altin, en.get("ad", "güvenli bir yer")]
