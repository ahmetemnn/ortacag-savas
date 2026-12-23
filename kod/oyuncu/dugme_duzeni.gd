class_name DugmeDuzeni
extends RefCounted
## Savaş ekranındaki düğmelerin yeri. Varsayılan yerleşim, solak ayna, düğme boyu, çentik payı ve
## oyuncunun sürükleyerek verdiği yerler burada birleşir; dokunma ve çizim aynı sonucu kullanır.

const ADLAR := {"saldiri": "SALDIR", "blok": "BLOK", "tekme": "TEKME", "can": "Can", "kamera": "Kamera",
	"ayar": "Ayarlar", "silah": "Silah", "binek": "Binek", "komut": "Komutlar", "harita": "Harita", "mini": "Mini harita"}
const MINI_BOY := [0.0, 1.95, 2.4]
const PANEL_EN := 4.91  # komut panelinin iki yan boşluğuyla genişliği (birim)

static func birim(b: Vector2) -> float:
	var kisa := minf(b.x, b.y)
	var uzun := maxf(b.x, b.y)
	if uzun < kisa * 1.62:  # tablet: başparmak büyümez, düğme de büyümesin
		return maxf(60.0, uzun / 14.0)
	return maxf(60.0, kisa / 6.5)

## Yan kenardan boşluk: çentik varsa onun ötesi.
static func yan(b: Vector2, en_az: float) -> float:
	var u := birim(b)
	var p := GuvenliAlan.pay(b).x
	return maxf(u * en_az, p + u * 0.1 if p > 0.0 else 0.0)

static func alt(b: Vector2) -> float:
	var u := birim(b)
	return maxf(u * 0.35, GuvenliAlan.pay(b).z + u * 0.05)

static func ust(b: Vector2) -> float:
	return GuvenliAlan.pay(b).y

## Komut düğmesi ve komut panelinin yatay kayması. Solakta blok hâlinde sağa taşınır, sırası bozulmaz.
static func sol_kayma(b: Vector2, en: float) -> float:
	var u := birim(b)
	var d := yan(b, 0.18) - u * 0.18
	return b.x - u * en - d if Ayarlar.solak else d

static func gorunur(id: String) -> bool:
	return id != "mini" or Ayarlar.mini_harita > 0

static func varsayilan(id: String, b: Vector2) -> Rect2:
	var u := birim(b)
	var k: float = Ayarlar.dugme_boyu
	var r := Rect2()
	match id:
		"saldiri":
			var s := u * 1.6 * k
			r = Rect2(b.x - yan(b, 0.35) - s, b.y - alt(b) - s, s, s)
		"blok":
			var s := _duz("saldiri", b)
			r = Rect2(s.position.x - u * 1.45 * k, s.end.y - u * 1.35 * k, u * 1.25 * k, u * 1.25 * k)
		"tekme":
			var s := _duz("blok", b)
			r = Rect2(s.get_center().x - u * 0.38 * k, s.position.y - u * 0.95 * k, u * 0.76 * k, u * 0.76 * k)
		"can":
			var s := _duz("saldiri", b)
			r = Rect2(s.get_center().x - u * 0.62, s.position.y - u * 1.4, u * 1.24, u * 1.24)
		"kamera":
			# Can halkası ile çakışmasın: kısa ekranda ya da büyük düğmede sütun yukarı kayar (sütun 1,995 birim)
			var y := minf(ust(b) + u, b.y - alt(b) - u * (1.6 * k + 1.4 + 2.05))
			r = Rect2(b.x - yan(b, 0.3) - u * 0.8, y, u * 0.8, u * 0.55)
		"ayar":
			var s := _duz("kamera", b)
			r = Rect2(s.position.x - u * 0.75, s.position.y, u * 0.6, s.size.y)
		"silah":
			var s := _duz("kamera", b)
			r = Rect2(s.position.x, s.end.y + u * 0.12, s.size.x, s.size.y * 1.1)
		"binek":
			var s := _duz("silah", b)
			r = Rect2(s.position.x, s.end.y + u * 0.12, s.size.x, s.size.y)
		"komut":
			return Rect2(sol_kayma(b, 3.77) + u * 0.3, ust(b) + u * 1.05, u * 1.75, u * 0.58)
		"harita":
			return Rect2(sol_kayma(b, 3.77) + u * 2.12, ust(b) + u * 1.05, u * 1.35, u * 0.58)
		"mini":
			var s: float = u * MINI_BOY[Ayarlar.mini_harita]
			r = Rect2(yan(b, 0.3), ust(b) + u * 1.78, s, s)
	return ayna(r, b) if Ayarlar.solak else r

## Aynalanmamış yer: komşusuna göre dizilen düğmeler için.
static func _duz(id: String, b: Vector2) -> Rect2:
	var r := varsayilan(id, b)
	return ayna(r, b) if Ayarlar.solak else r

static func ayna(r: Rect2, b: Vector2) -> Rect2:
	return Rect2(b.x - r.end.x, r.position.y, r.size.x, r.size.y)

static var _anahtar := []
static var _yerler := {}
static var _gecerli := true

static func alan(id: String, b: Vector2) -> Rect2:
	var a := [b, GuvenliAlan.pay(b), Ayarlar.solak, Ayarlar.dugme_boyu, Ayarlar.mini_harita, Ayarlar.dugme_yerleri.hash()]
	if a != _anahtar:
		_anahtar = a
		_kur(b)
	return _yerler[id]

## Sürüklenen yerler bu ekranda üst üste binerse baştaki yerleşim gösterilir; kayıtlı yerler silinmez,
## ekran, boy ya da el eskiye dönünce yine geçerli olur.
static func _kur(b: Vector2) -> void:
	_yerler = {}
	for id: String in ADLAR:
		_yerler[id] = _kayitli(id, b)
	_gecerli = true
	if Ayarlar.dugme_yerleri.is_empty():
		return
	for id: String in ADLAR:
		if gorunur(id) and binen(id, _yerler[id], b) != "":
			_gecerli = false
	if not _gecerli:
		for id: String in ADLAR:
			_yerler[id] = varsayilan(id, b)

static func gecerli(b: Vector2) -> bool:
	alan("saldiri", b)
	return _gecerli

static func _kayitli(id: String, b: Vector2) -> Rect2:
	var r := varsayilan(id, b)
	var fark = Ayarlar.dugme_yerleri.get(id)
	if fark is Vector2:
		var d: Vector2 = fark
		r.position += Vector2(-d.x if Ayarlar.solak else d.x, d.y) * birim(b)
		r = sigdir(r, b)
	return r

static func sigdir(r: Rect2, b: Vector2) -> Rect2:
	var p := GuvenliAlan.pay(b)
	var bosluk := birim(b) * 0.06
	var az := Vector2(p.x + bosluk, p.y + bosluk)
	var cok := Vector2(b.x - p.x - bosluk, b.y - p.z - bosluk) - r.size
	r.position = r.position.clamp(az, cok.max(az))
	return r

## Üst ortadaki ordu gücü çubuğu: hiçbir düğme üstüne konmaz.
static func ust_serit(b: Vector2) -> Rect2:
	var u := birim(b)
	return Rect2(b.x * 0.5 - u * 2.4, ust(b), u * 4.8, u * 0.85)

## Açılan komut paneli; altına yalnız mini harita gelebilir (panel açılınca gizlenir).
static func komut_paneli(b: Vector2) -> Rect2:
	var u := birim(b)
	return Rect2(sol_kayma(b, PANEL_EN) + u * 0.18, ust(b) + u * 1.7, u * 4.55, u * 2.56)

## Verilen düğmenin bindiği ilk düğmenin kimliği, yoksa "".
static func binen(id: String, r: Rect2, b: Vector2) -> String:
	if ust_serit(b).intersects(r):
		return "serit"
	if id != "mini" and komut_paneli(b).grow(-1.0).intersects(r):
		return "panel"
	for o: String in ADLAR:
		if o != id and gorunur(o) and (_yerler[o] as Rect2).grow(-1.0).intersects(r):
			return o
	return ""
