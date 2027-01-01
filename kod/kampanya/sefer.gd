extends RefCounted
## Yollar harita biriminde, zaman oyun saatinde. Bu önbellek kayda yazılmaz.
## 390 birim her şehri en az iki pazara bağlar. Oyuncunun özel hattı daha uzun olabilir.
const PAZAR := 390.0
const KOY := 320.0
const HAT := 520.0
const KUSATMA := 300.0
const ESKI_HAT := 140.0
var _izgara: AStarGrid2D
var _mesafeler := {}

static func uzunluk(a: Vector2, yol: PackedVector2Array) -> float:
	var d := 0.0
	for p in yol:
		d += a.distance_to(p)
		a = p
	return d

## Sadece sabit hedeflerin yollarını sakla. Ağırlıklı güzergâh yönle değişebilir.
func mesafe(a: Vector2, b: Vector2, sakla := true) -> float:
	var k := Kampanya
	if k.olcek == 1.0:
		return a.distance_to(b)
	k.izgara_hazirla()
	if _izgara != k.izgara or _mesafeler.size() >= 4096:
		_izgara = k.izgara
		_mesafeler.clear()
	var anahtar := Vector4(a.x, a.y, b.x, b.y)
	if sakla and _mesafeler.has(anahtar):
		return _mesafeler[anahtar]
	var yol := k.yol_bul(a, b)
	var d := INF
	if not yol.is_empty() and yol[-1].distance_to(b) < 8.0:
		d = uzunluk(a, yol)
	if sakla:
		_mesafeler[anahtar] = d
	return d

func hat_uygun(a: Vector2, b: Vector2) -> bool:
	if Kampanya.olcek == 1.0:
		return a.distance_to(b) <= ESKI_HAT
	return a.distance_to(b) <= HAT and mesafe(a, b) <= HAT and mesafe(b, a) <= HAT

## Aynı biyomda bütün birliğin hızını bir kez hesapla. Oyuncunun konumunu değiştirme.
static func tahmin(o: Dictionary, yol: PackedVector2Array) -> Dictionary:
	var k := Kampanya
	var p: Vector2 = o.konum
	var saat := 0.0
	var hizlar := {}
	for q in yol:
		var d := p.distance_to(q)
		var n := maxi(1, ceili(d / 5.0))
		for i in n:
			var r := p.lerp(q, (i + 0.5) / n)
			var b: String = k.biyom(r.x, r.y)
			if not hizlar.has(b):
				hizlar[b] = k.biyom_hizi(o, b)
			saat += d / n / maxf(0.01, hizlar[b] * k.yol_agi.carpan(r))
		p = q
	# Tüketim gün değiştiğinde gerçekleşir. Bugün kalan saatleri hesaba kat.
	var ogun := floori((fposmod(k.saat, 24.0) + saat) / 24.0)
	return {"saat": saat, "ogun": ogun, "eksik": maxi(0, ogun - k.Ikmal.toplam_gun(o))}

static func ozet(o: Dictionary, yol: PackedVector2Array) -> String:
	var t := tahmin(o, yol)
	var saat := ceili(t.saat)
	var sure := "%d sa" % saat if saat < 24 else "%d gün %d sa" % [saat / 24, saat % 24]
	var erzak := "%d günlük erzak eksik" % t.eksik if t.eksik > 0 else "%d günlük erzak gerekir" % t.ogun
	return "Tahmini süre %s" % sure if t.ogun == 0 else "Yaklaşık %s · %s" % [sure, erzak]
