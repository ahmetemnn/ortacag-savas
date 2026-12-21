class_name DuzenGeometrisi
extends RefCounted
## Yedi ek düzenin saf yuva geometrisi (0.44). Sahne, RNG ve önbellek yok.
## Eksenler: x yatay (sağ +), y arkaya (+). Ön sıra y=0 (halkalar ve kare merkezde).
## Birim aralık ~1: gerçek mesafeyi çağıran Birlik ile çarpar.
## Her yuva O(1) hesaplanır; en yakın iki yuva en az MIN_ARALIK birimdir.

const KIMLIKLER: Array[String] = ["cember", "kare", "hilal", "kaplumbaga", "mizrak", "bolme", "sutun"]
const MAKS_TOPLAM := 250
const MIN_ARALIK := 0.65
const HILAL_ACI := TAU / 3.0

## i. yuvanın konumu. Geçersiz girdide Vector2.ZERO.
static func yuva(tur: String, i: int, toplam: int, sutun: int) -> Vector2:
	if not KIMLIKLER.has(tur) or toplam < 1 or toplam > MAKS_TOPLAM or i < 0 or i >= toplam or sutun < 1:
		return Vector2.ZERO
	var c := mini(sutun, toplam)
	match tur:
		"cember":
			return _cember(i, toplam)
		"kare":
			return _kare(i, toplam)
		"hilal":
			return _hilal(i, toplam, c)
		"kaplumbaga":
			return _izgara(i, toplam, mini(c, ceili(sqrt(float(toplam)))), 0.7, 0.7)
		"mizrak":
			return _izgara(i, toplam, maxi(1, (c + 1) / 2), 0.7, 0.85)
		"bolme":
			return _bolme(i, toplam, c)
		"sutun":
			return _izgara(i, toplam, mini(c, 2), 0.95, 1.0)
	return Vector2.ZERO

## Düzgün ızgara. Son eksik sıra yanlara dengeli ortalanır.
static func _izgara(i: int, m: int, genislik: int, sx: float, sy: float) -> Vector2:
	var w := maxi(1, genislik)
	@warning_ignore("integer_division")
	var r := i / w
	var k := i % w
	var sira := mini(w, m - r * w)
	return Vector2((k - (sira - 1) * 0.5) * sx, r * sy)

## Tek halka; komşu yuvalar arasındaki kiriş 0,8 birim. İlk yuva ön orta.
static func _cember(i: int, n: int) -> Vector2:
	if n == 1:
		return Vector2.ZERO
	var r := 0.8 / (2.0 * sin(PI / n))
	var a := -PI * 0.5 + TAU * i / n
	return Vector2(cos(a), sin(a)) * r

## Boş kare çevre. İlk yuva ön kenarın ortası, saat yönünde.
static func _kare(i: int, n: int) -> Vector2:
	if n == 1:
		return Vector2.ZERO
	var h := maxf(n / 8.0, 0.5)
	var p := 8.0 * h
	var u := fposmod(p * i / n + h, p)
	var kenar := 2.0 * h
	var s := mini(int(u / kenar), 3)
	var d := u - s * kenar
	match s:
		0:
			return Vector2(-h + d, -h)
		1:
			return Vector2(h, -h + d)
		2:
			return Vector2(h - d, h)
	return Vector2(-h, h - d)

## Düşmana dönük boynuzlu yay. Her sıra eş merkezli, arkadaki sıra daha geniş yarıçaplı.
static func _hilal(i: int, n: int, c: int) -> Vector2:
	var sira_aralik := 0.95
	var yay := 0.9
	var d0 := 0.0
	var r0 := 3.0
	var yari := 0.0
	if c >= 2:
		d0 = HILAL_ACI / (c - 1)
		r0 = yay / (2.0 * sin(d0 * 0.5))
		yari = HILAL_ACI * 0.5
	@warning_ignore("integer_division")
	var r := i / c
	var k := i % c
	var sira := mini(c, n - r * c)
	var yaricap := r0 + r * sira_aralik
	var a := (k - (sira - 1) * 0.5) * d0 * r0 / yaricap
	return Vector2(sin(a) * yaricap, cos(a) * yaricap - r0 * cos(yari))

## İki kanat, ortada açıklık. Sol kanat tek sayıda fazlayı alır.
static func _bolme(i: int, n: int, c: int) -> Vector2:
	var sol := (n + 1) / 2
	var sag := n - sol
	var w := maxi(1, (c + 1) / 2)
	var acik := maxf(3.0, c * 0.25)
	var yerel := i
	var m := sol
	var isaret := -1.0
	if i >= sol:
		yerel = i - sol
		m = sag
		isaret = 1.0
	var wk := mini(w, m)
	var p := _izgara(yerel, m, w, 0.8, 0.85)
	var merkez := acik * 0.5 + (wk - 1) * 0.4 + 0.4
	return Vector2(isaret * merkez + p.x, p.y)
