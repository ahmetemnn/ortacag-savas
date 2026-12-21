extends RefCounted
## 0.51 kültüre göre harita mimarisi. Biçim kurucu kültürden gelir, fetihle değişmez;
## yalnız sancak/külah rengi (renk) yeni sahibi gösterir. Yerleşim başına tek mesh kalır.
## Durum tutmaz, global RNG kullanmaz: aynı ad her zaman aynı yerleşimi üretir.

## kenar: şehir surunun köşe sayısı · kule/ev: aşağıdaki _kule ve _ev biçimleri
const BICIMLER := [
	{"ad": "Şövalye kenti", "kenar": 14, "kule": "koni", "ev": "besik", "sur_h": 1.6, "tas": Color(0.62, 0.58, 0.5), "cati": Color(0.55, 0.25, 0.18), "duvar": Color(0.7, 0.65, 0.55)},
	{"ad": "Kütük hisar", "kenar": 6, "kule": "piramit", "ev": "uzun", "sur_h": 1.5, "tas": Color(0.4, 0.3, 0.2), "cati": Color(0.3, 0.24, 0.18), "duvar": Color(0.46, 0.36, 0.25)},
	{"ad": "Kerpiç şehir", "kenar": 4, "kule": "mazgal", "ev": "duz", "sur_h": 1.8, "tas": Color(0.82, 0.72, 0.55), "cati": Color(0.85, 0.78, 0.62), "duvar": Color(0.86, 0.77, 0.6)},
	{"ad": "Otağ kenti", "kenar": 10, "kule": "mazgal", "ev": "cadir", "sur_h": 0.8, "tas": Color(0.52, 0.43, 0.3), "cati": Color(0.8, 0.74, 0.62), "duvar": Color(0.68, 0.55, 0.4)},
	{"ad": "Göl korusu", "kenar": 12, "kule": "dik", "ev": "dik", "sur_h": 1.3, "tas": Color(0.66, 0.67, 0.6), "cati": Color(0.27, 0.36, 0.24), "duvar": Color(0.62, 0.55, 0.42)},
	{"ad": "Fiyort limanı", "kenar": 8, "kule": "piramit", "ev": "tekne", "sur_h": 1.4, "tas": Color(0.48, 0.51, 0.54), "cati": Color(0.3, 0.33, 0.37), "duvar": Color(0.5, 0.42, 0.34)},
	{"ad": "Kül kalesi", "kenar": 6, "kule": "sivri", "ev": "blok", "sur_h": 2.1, "tas": Color(0.3, 0.27, 0.26), "cati": Color(0.4, 0.17, 0.13), "duvar": Color(0.36, 0.32, 0.3)},
	{"ad": "Lejyon kenti", "kenar": 4, "kule": "mazgal", "ev": "sira", "sur_h": 1.6, "tas": Color(0.76, 0.73, 0.67), "cati": Color(0.66, 0.3, 0.2), "duvar": Color(0.82, 0.77, 0.68)},
]
const SUR_R := 9.5
const EV_SAYISI := {"sehir": 16, "koy": 7}
const EV_DENEME := 5

## Surlu yerlerin kule dahil dış yarıçapı; komşu surlar bu çemberlere göre küçültülür.
const DIS_R := {"sehir": 11.0, "kale": 8.8}
const SUR_ARASI := 0.6

## Surlu yer başına görsel ölçek (ad → 0..1): komşu surların iç içe geçmesini önler.
## Konumlar ve oynanış değişmez; eski kayıtlardaki sıkışık yerleşimler de düzelir.
static func olcekler(yerler: Array) -> Dictionary:
	var surlu := yerler.filter(func(y): return DIS_R.has(y["tur"]))
	var sonuc := {}
	for y in surlu:
		sonuc[y["ad"]] = 1.0
	for i in surlu.size():
		for j in i:
			var a: Dictionary = surlu[i]
			var b: Dictionary = surlu[j]
			var gerek: float = DIS_R[a["tur"]] + DIS_R[b["tur"]]
			var o := maxf(0.4, ((a["konum"] as Vector2).distance_to(b["konum"]) - SUR_ARASI) / gerek)
			if o < 1.0:
				sonuc[a["ad"]] = minf(sonuc[a["ad"]], o)
				sonuc[b["ad"]] = minf(sonuc[b["ad"]], o)
	return sonuc

static func bicim(k: int) -> Dictionary:
	return BICIMLER[k] if k >= 0 and k < BICIMLER.size() else BICIMLER[0]

## uygun(Vector2 yerel) -> bool: ev buraya konabilir mi (su, nehir, köprü).
static func kur(st: SurfaceTool, tur: String, k: int, renk: Color, r: RandomNumberGenerator, uygun: Callable) -> void:
	var b := bicim(k)
	match tur:
		"sehir":
			var ic := _sur(st, b, renk)
			_evler(st, b, r, uygun, EV_SAYISI["sehir"], 2.6, ic)
			_merkez(st, b, renk, 1.0)
		"kale":
			_kale(st, b, renk)
		_:
			_evler(st, b, r, uygun, EV_SAYISI["koy"], 1.0, 5.0)

## Şehir suru; evlerin sığacağı iç yarıçapı döndürür.
static func _sur(st: SurfaceTool, b: Dictionary, renk: Color) -> float:
	var n: int = b["kenar"]
	var h: float = b["sur_h"]
	var tas: Color = b["tas"]
	var adim := 3 if n >= 12 else (2 if n >= 8 else 1)
	for i in n:
		var p0 := _kose(i, n, SUR_R)
		var p1 := _kose(i + 1, n, SUR_R)
		var d := p1 - p0
		HaritaSahne.kutu(st, (p0 + p1) * 0.5 + Vector3(0, h, 0), Vector3(d.length() + 0.3, h * 2.0, 0.6), tas, -atan2(d.z, d.x))
		if i % adim == 0:
			_kule(st, p0, 0.9, h * 2.0 + 1.2, tas, renk, b["kule"])
	return SUR_R * cos(PI / n) - 1.7

static func _kose(i: int, n: int, r: float) -> Vector3:
	var a := (i + 0.5) * TAU / n
	return Vector3(cos(a), 0, sin(a)) * r

static func _kale(st: SurfaceTool, b: Dictionary, renk: Color) -> void:
	var y := 5.0
	var h: float = b["sur_h"] * 1.75
	var tas: Color = b["tas"]
	for i in 4:
		_kule(st, _kose(i, 4, y * 1.41), 1.1, h + 1.4, tas, renk, b["kule"])
		var a := i * PI / 2
		var yatay := i % 2 == 0
		HaritaSahne.kutu(st, Vector3(cos(a) * y, h * 0.5, sin(a) * y), Vector3(0.7 if yatay else y * 2, h, y * 2 if yatay else 0.7), tas)
	_merkez(st, b, renk, 1.25)

static func _kule(st: SurfaceTool, p: Vector3, r: float, h: float, tas: Color, renk: Color, tip: String) -> void:
	var t := tas.darkened(0.05)
	match tip:
		"koni":
			HaritaSahne.silindir(st, p, r, h, t, 7)
			HaritaSahne.koni(st, p + Vector3(0, h, 0), r * 1.2, r * 1.6, renk, 7)
		"dik":
			HaritaSahne.silindir(st, p, r * 0.75, h * 1.15, t, 6)
			HaritaSahne.koni(st, p + Vector3(0, h * 1.15, 0), r, r * 3.0, renk, 6)
		"piramit":
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(r * 1.8, h, r * 1.8), t)
			HaritaSahne.koni(st, p + Vector3(0, h, 0), r * 1.6, r * 1.5, renk, 4)
		"sivri":
			HaritaSahne.silindir(st, p, r, h, t, 4)
			HaritaSahne.koni(st, p + Vector3(0, h, 0), r * 0.95, r * 3.2, t.lerp(renk, 0.35), 4)
		_:  # mazgal: düz, taşkın tepe
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(r * 1.8, h, r * 1.8), t)
			HaritaSahne.kutu(st, p + Vector3(0, h + 0.25, 0), Vector3(r * 2.2, 0.5, r * 2.2), renk.lerp(tas, 0.45))

## Yerleşimin simge yapısı.
static func _merkez(st: SurfaceTool, b: Dictionary, renk: Color, o: float) -> void:
	var tas: Color = b["tas"]
	match b["ev"]:
		"uzun":  # büyük ahşap salon
			HaritaSahne.kutu(st, Vector3(0, 0.9, 0) * o, Vector3(2.6, 1.8, 4.6) * o, b["duvar"])
			HaritaSahne.prizma(st, Vector3(0, 1.8, 0) * o, Vector3(3.4, 3.2, 5.2) * o, renk.lerp(b["cati"], 0.4))
		"tekne":  # taş salon ve deniz feneri
			HaritaSahne.kutu(st, Vector3(-1.0, 0.8, 0) * o, Vector3(2.4, 1.6, 4.4) * o, tas)
			HaritaSahne.prizma(st, Vector3(-1.0, 1.6, 0) * o, Vector3(3.0, 1.8, 5.0) * o, b["cati"])
			_kule(st, Vector3(1.6, 0, 0) * o, 0.9 * o, 6.0 * o, tas, renk, "piramit")
		"duz":  # kademeli saray ve kubbe
			HaritaSahne.kutu(st, Vector3(0, 1.5, 0) * o, Vector3(4.0, 3.0, 4.0) * o, tas)
			HaritaSahne.kure(st, Vector3(0, 3.2, 0) * o, 1.5 * o, renk)
		"cadir":  # hakan otağı
			HaritaSahne.silindir(st, Vector3.ZERO, 2.3 * o, 1.8 * o, b["cati"], 9)
			HaritaSahne.koni(st, Vector3(0, 1.8, 0) * o, 2.6 * o, 2.4 * o, renk, 9)
		"dik":
			_kule(st, Vector3.ZERO, 1.6 * o, 5.6 * o, tas, renk, "dik")
		"blok":  # daralan kara kule
			HaritaSahne.kutu(st, Vector3(0, 1.6, 0) * o, Vector3(3.8, 3.2, 3.8) * o, tas)
			HaritaSahne.kutu(st, Vector3(0, 4.2, 0) * o, Vector3(2.6, 2.4, 2.6) * o, tas.darkened(0.1))
			HaritaSahne.koni(st, Vector3(0, 5.4, 0) * o, 1.5 * o, 3.0 * o, renk, 4)
		"sira":  # sütunlu meclis
			HaritaSahne.kutu(st, Vector3(0, 0.3, 0) * o, Vector3(4.2, 0.6, 5.4) * o, tas)
			for x in [-1.0, 1.0]:
				for z in [-2.0, 0.0, 2.0]:
					HaritaSahne.kutu(st, Vector3(x * 1.6, 1.9, z) * o, Vector3(0.5, 2.6, 0.5) * o, tas.lightened(0.15))
			HaritaSahne.prizma(st, Vector3(0, 3.2, 0) * o, Vector3(4.4, 1.5, 5.6) * o, renk)
		_:
			_kule(st, Vector3.ZERO, 1.6 * o, 6.0 * o, tas, renk, "koni")

static func _evler(st: SurfaceTool, b: Dictionary, r: RandomNumberGenerator, uygun: Callable, adet: int, ic: float, dis: float) -> void:
	for i in adet:
		for deneme in EV_DENEME:
			var a := r.randf() * TAU
			var d := r.randf_range(ic, dis)
			var p := Vector2(cos(a), sin(a)) * d
			if uygun.call(p):
				_ev(st, Vector3(p.x, 0, p.y), b, r)
				break

static func _ev(st: SurfaceTool, p: Vector3, b: Dictionary, r: RandomNumberGenerator) -> void:
	var w := r.randf_range(1.2, 2.0)
	var d := r.randf_range(1.4, 2.4)
	var h := r.randf_range(1.0, 1.6)
	var a := r.randf() * PI
	var duvar: Color = b["duvar"] * r.randf_range(0.9, 1.05)
	var cati: Color = b["cati"] * r.randf_range(0.85, 1.1)
	match b["ev"]:
		"uzun":  # alçak duvar, yere yaklaşan uzun çatı
			w = 1.5
			d *= 1.5
			h = 0.6
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), duvar, a)
			HaritaSahne.prizma(st, p + Vector3(0, h * 0.7, 0), Vector3(w * 1.35, 1.5, d * 1.1), cati, a)
		"tekne":  # taş temel, ters tekne çatı ve çıkık omurga
			d *= 1.3
			HaritaSahne.kutu(st, p + Vector3(0, 0.45, 0), Vector3(w * 0.9, 0.9, d), duvar, a)
			HaritaSahne.prizma(st, p + Vector3(0, 0.9, 0), Vector3(w * 1.3, 0.9, d * 1.1), cati, a)
			HaritaSahne.kutu(st, p + Vector3(0, 1.8, 0), Vector3(0.18, 0.18, d * 1.4), cati.darkened(0.25), a)
		"duz":  # kerpiç küp ve dam odası
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), duvar, a)
			HaritaSahne.kutu(st, p + Vector3(0, h + 0.3, 0), Vector3(w * 0.55, 0.6, d * 0.5), cati, a)
		"cadir":
			HaritaSahne.silindir(st, p, w * 0.6, 0.8, duvar, 6)
			HaritaSahne.koni(st, p + Vector3(0, 0.8, 0), w * 0.7, 0.8, cati, 6)
		"dik":
			w *= 0.85
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.6, 0), Vector3(w, h * 1.2, d * 0.85), duvar, a)
			HaritaSahne.prizma(st, p + Vector3(0, h * 1.2, 0), Vector3(w * 1.25, h * 1.5, d * 0.95), cati, a)
		"blok":
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.6, 0), Vector3(w, h * 1.2, w), duvar, a)
			HaritaSahne.koni(st, p + Vector3(0, h * 1.2, 0), w * 0.8, h * 0.6, cati, 4)
		"sira":  # sokaklara hizalı, basık kiremit
			a = 0.0 if a < PI / 2 else PI / 2
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), duvar, a)
			HaritaSahne.prizma(st, p + Vector3(0, h, 0), Vector3(w * 1.15, h * 0.4, d * 1.1), cati, a)
		_:
			HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), duvar, a)
			HaritaSahne.prizma(st, p + Vector3(0, h, 0), Vector3(w * 1.15, h * 0.7, d * 1.1), cati, a)
