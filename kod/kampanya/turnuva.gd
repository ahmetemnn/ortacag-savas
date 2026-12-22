extends RefCounted
## 0.74 turnuva çeşitleri, arena sıralaması ve sezon şampiyonası.
## Süren turnuva Kampanya.turnuva'da (eski biçim + "cesit"); sıralama Kampanya.sampiyona'da durur.
## Çeşit, şehir ve bitiş gününden türetilir; turnuvalar sözlüğünün biçimi değişmez.

const SEZON := 60
const DAVET_SURE := 12
const SAMPIYON_ODULU := 2000
const OK_HAKKI := 10
const OK_SURE := 80.0

const CESITLER := {
	"meydan": ["Meydan dövüşü", "Kalabalık takım dövüşü, dört tur"],
	"duello": ["Düello", "Sekiz savaşçı, bire bir, üç tur"],
	"atli": ["Atlı dövüş", "Sekiz atlı, bire bir, geniş arenada üç tur"],
	"okculuk": ["Okçuluk", "Üç hedef, on ok. En çok puanı toplayan kazanır"],
}
const TEK_TURLAR := [
	{"ad": "Çeyrek final", "takim": 2, "kisi": 1},
	{"ad": "Yarı final", "takim": 2, "kisi": 1},
	{"ad": "Final", "takim": 2, "kisi": 1},
]
const OK_TURLARI := [{"ad": "Final", "takim": 1, "kisi": 1}]
const PUAN := [10, 6, 3, 3]

static func varsayilan() -> Dictionary:
	return {"puan": {}, "bitis": Kampanya.gun() + SEZON, "davet": {}, "unvan": []}

static func durum() -> Dictionary:
	if Kampanya.sampiyona.is_empty():
		Kampanya.sampiyona = varsayilan()
	return Kampanya.sampiyona

static func _i(v, az: int, cok: int, yoksa: int) -> int:
	return int(clampf(float(v), az, cok)) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var g: int = Kampanya.gun()
	var d := {"puan": {}, "bitis": _i(v.get("bitis"), 0, g + SEZON, g + SEZON), "davet": {}, "unvan": []}
	if v.get("puan") is Dictionary:
		for ad in v["puan"]:
			if ad is String and d["puan"].size() < 40:
				d["puan"][ad] = _i(v["puan"][ad], 0, 9999, 0)
	var t = v.get("davet")
	if t is Dictionary and t.get("yer") is String:
		d["davet"] = {"yer": t["yer"], "bitis": _i(t.get("bitis"), 0, g + DAVET_SURE, g)}
	if v.get("unvan") is Array:
		for u in v["unvan"].slice(-10):
			if u is Array and u.size() == 2 and u[0] is String:
				d["unvan"].append([u[0], _i(u[1], 0, g, 0)])
	return d

# ---------------------------------------------------------------- çeşit ve katılımcılar

static func cesit(y: Dictionary) -> String:
	var b := int(Kampanya.turnuvalar.get(y["ad"], 0))
	return CESITLER.keys()[absi(hash(["turnuva", y["ad"], b])) % CESITLER.size()]

static func turlar(t: Dictionary) -> Array:
	match t.get("cesit", "meydan"):
		"duello", "atli": return TEK_TURLAR
		"okculuk": return OK_TURLARI
	return Kampanya.TURNUVA_TURLARI

static func kisi_sayisi(t: Dictionary) -> int:
	return 16 if t.get("cesit", "meydan") == "meydan" else 8

## Arena müdavimlerinin sabit becerisi: adı duyulan savaşçı her turnuvada aynı kişidir.
static func beceri(ad: String) -> float:
	return 0.42 + float(absi(hash("arena:" + ad)) % 1000) / 1000.0 * 0.34

static func katilimcilar(n: int, sampiyona := false) -> Array:
	var adlar: Array = Kampanya.TURNUVA_ADLARI.duplicate()
	adlar.shuffle()
	if sampiyona:
		adlar = siralama().map(func(x): return x[0]).filter(func(a): return a != "Sen").slice(0, n - 1)
	var l := [{"ad": "Sen", "beceri": 0.0, "model": "paladin"}]
	for i in n - 1:
		var ad: String = adlar[i] if i < adlar.size() else "Savaşçı %d" % (i + 1)
		l.append({"ad": ad, "beceri": beceri(ad) + (0.06 if sampiyona else 0.0), "model": ["paladin", "sovalye"][absi(hash(ad)) % 2]})
	return l

## Bire bir turnuvada öteki eşleşmeleri oynatır, kalanları döndürür (0 = oyuncu).
static func eleme(kalan: Array, katilimci: Array, rakip: int) -> Array:
	var l := kalan.filter(func(i): return i != 0 and i != rakip)
	l.shuffle()
	var s := [0]
	for i in range(0, l.size() - 1, 2):
		var a: float = float(katilimci[l[i]]["beceri"]) + randf() * 0.4
		var b: float = float(katilimci[l[i + 1]]["beceri"]) + randf() * 0.4
		s.append(l[i] if a >= b else l[i + 1])
	return s

# ---------------------------------------------------------------- okçuluk

## Rakiplerin on oktan topladığı puan: [[ad, puan]] (oyuncu dahil, yüksekten düşüğe)
static func ok_siralamasi(t: Dictionary, puan: int) -> Array:
	var l := [["Sen", puan]]
	for i in range(1, t["katilimci"].size()):
		var k: Dictionary = t["katilimci"][i]
		var r := RandomNumberGenerator.new()
		r.seed = hash([k["ad"], t["yer"], t.get("tohum", 0)])
		var s := 0.0
		for n in OK_HAKKI:
			s += clampf(r.randfn(float(k["beceri"]) * 9.0, 2.4), 0.0, 14.0)
		l.append([k["ad"], int(s)])
	l.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[0] == "Sen")
	return l

# ---------------------------------------------------------------- sıralama ve sezon

static func puan_ver(ad: String, n: int) -> void:
	var p: Dictionary = durum()["puan"]
	p[ad] = int(p.get(ad, 0)) + n

static func siralama() -> Array:
	var p: Dictionary = durum()["puan"]
	var l := []
	for ad in Kampanya.TURNUVA_ADLARI + ["Sen"]:
		l.append([ad, int(p.get(ad, 0))])
	l.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else str(a[0]) < str(b[0]))
	return l

static func yerin() -> int:
	return siralama().find_custom(func(x): return x[0] == "Sen") + 1

## Oyuncunun katılmadığı turnuva: müdavimler puanları paylaşır
static func baskalari() -> void:
	var l: Array = Kampanya.TURNUVA_ADLARI.map(func(ad): return [ad, beceri(ad) + randf() * 0.5])
	l.sort_custom(func(a, b): return a[1] > b[1])
	for i in PUAN.size():
		puan_ver(l[i][0], PUAN[i])

## Biten turnuvada oyuncu kaçıncı oldu (0 birinci); kalan puanlar rakiplere
static func bitti(sira: int, katilimci: Array) -> void:
	var adlar: Array = katilimci.slice(1).map(func(k): return k["ad"]).filter(func(a): return Kampanya.TURNUVA_ADLARI.has(a))
	adlar.sort_custom(func(a, b): return beceri(a) > beceri(b))
	var j := 0
	for i in PUAN.size():
		if i == sira:
			puan_ver("Sen", PUAN[i])
		elif j < adlar.size():
			puan_ver(adlar[j], PUAN[i])
			j += 1

static func davetli(y: Dictionary) -> bool:
	var d: Dictionary = Kampanya.sampiyona.get("davet", {})
	return d.get("yer", "") == y["ad"] and int(d["bitis"]) >= Kampanya.gun() and not Kampanya.oyuncuya_dusman(Kampanya.yer_krallik(y))

## Şehirdeki turnuvanın son günü (yalnız şampiyona varsa davetin son günü)
static func bitis(y: Dictionary) -> int:
	return maxi(int(Kampanya.turnuvalar.get(y["ad"], 0)), int(Kampanya.sampiyona["davet"]["bitis"]) if davetli(y) else 0)

## Reis değişince eski unvanlar ölenin adıyla kalır.
static func devral(eski: String) -> void:
	for u in Kampanya.sampiyona.get("unvan", []):
		if u[0] == "Sen":
			u[0] = eski

static func _sampiyon(ad: String) -> void:
	var d := durum()
	d["unvan"].append([ad, Kampanya.gun()])
	if ad == "Sen":
		Kampanya.Zafer.durum()["sampiyon"] = int(Kampanya.Zafer.durum()["sampiyon"]) + 1
	while d["unvan"].size() > 10:
		d["unvan"].pop_front()

static func _baskasi_sampiyon() -> void:
	var l: Array = siralama().filter(func(x): return x[0] != "Sen").slice(0, 4)
	var ad: String = l[randi() % l.size()][0]
	_sampiyon(ad)
	Kampanya.haber("Gün %d: Büyük şampiyona sona erdi. Yılın şampiyonu %s." % [Kampanya.gun(), ad])
	_yeni_sezon()

static func _yeni_sezon() -> void:
	var d := durum()
	d["puan"] = {}
	d["davet"] = {}
	d["bitis"] = Kampanya.gun() + SEZON

static func gunluk() -> void:
	var K := Kampanya
	var d := durum()
	if not d["davet"].is_empty():
		if K.gun() > int(d["davet"]["bitis"]) and K.turnuva.is_empty():
			_baskasi_sampiyon()
		return
	if K.gun() < int(d["bitis"]):
		return
	if yerin() > 8 or int(d["puan"].get("Sen", 0)) == 0:
		_baskasi_sampiyon()
		return
	var s: Array = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and not K.oyuncuya_dusman(K.yer_krallik(y)))
	if s.is_empty():
		_baskasi_sampiyon()
		return
	var o: Vector2 = K.oyuncu()["konum"]
	s.sort_custom(func(a, b): return (a["konum"] as Vector2).distance_squared_to(o) < (b["konum"] as Vector2).distance_squared_to(o))
	var y: Dictionary = s[randi() % mini(5, s.size())]
	d["davet"] = {"yer": y["ad"], "bitis": K.gun() + DAVET_SURE}
	K.haber("Gün %d: Arena sıralamasında %d. oldun ve büyük şampiyonaya çağrıldın! Yer: %s, %d gün içinde." % [K.gun(), yerin(), y["ad"], DAVET_SURE])

static func davet_ozeti() -> String:
	var d: Dictionary = Kampanya.sampiyona.get("davet", {})
	return "" if d.is_empty() else "Büyük şampiyona: %s, %d gün kaldı." % [d["yer"], maxi(0, int(d["bitis"]) - Kampanya.gun())]
