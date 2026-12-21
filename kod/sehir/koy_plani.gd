extends RefCounted
## 0.53 gezilebilir köyün planı: saf ve deterministik (köy adı). Sehir_plani ile aynı sözlük biçimi.
## Köy yolu güneyden girer, meydandan geçip muhtarın evine çıkar; batıda ağıl, doğuda değirmen ve tarlalar.

const Sehir := preload("res://kod/sehir/sehir_plani.gd")
const YARI := 46.0
const GIRIS := Vector2(0, 37)
const MEKANLAR := {
	"kapi": ["Köy yolu", "kapi", 6.0, 1.0, 3.0],
	"muhtar": ["Muhtar evi", "karakter", 10.0, 7.5, 3.6],
	"pazar": ["Köy pazarı", "pazar", 3.4, 2.2, 2.6],
	"tarla": ["Tarla", "tahil", 0.0, 0.0, 0.0],
	"agil": ["Ağıl", "yun", 8.0, 5.0, 2.8],
	"degirmen": ["Değirmen", "yuk", 7.0, 7.0, 7.5],
}
const TARLALAR := [Rect2(22.5, -40, 20, 17), Rect2(22.5, 14, 20, 24), Rect2(-42, -40, 20, 15)]
const AGIL := Rect2(-42, -8, 14, 16)

static func kur(ad: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("koyplan:" + ad)
	var ayna := -1.0 if r.randf() < 0.5 else 1.0
	var binalar: Array = []
	var kapilar := {"kapi": Vector2(0, 41), "pazar": Vector2(-4.5 * ayna, 6.5), "tarla": Vector2(20 * ayna, -26)}
	_ekle(binalar, kapilar, "muhtar", Vector2(0, -27), Vector2(0, 1))
	_ekle(binalar, kapilar, "degirmen", Vector2(26 * ayna, 0), Vector2(-ayna, 0))
	_ekle(binalar, kapilar, "agil", Vector2(-24.5 * ayna, 0), Vector2(ayna, 0))
	binalar.append({"tur": "cesme", "ana": false, "merkez": Vector2.ZERO, "boyut": Vector2(3, 3), "yon": Vector2(0, 1), "h": 1.6})
	var tarlalar: Array = []
	for t: Rect2 in TARLALAR:
		tarlalar.append(_ayna(t, ayna))
	var tezgahlar: Array = [{"tur": "pazar", "ana": false, "merkez": Vector2(-7.5 * ayna, 8.5), "boyut": Vector2(3.4, 2.2), "yon": Vector2(0, -1), "h": 2.6}]
	# Evler: yol ve meydan boyunca, tarla ve ağıl dışında
	var yasak: Array[Rect2] = [Rect2(-4.5, -21, 9, 66), Rect2(-13, -11, 26, 24), Rect2(-22, -22.5, 44, 7), Rect2(-22, 15, 44, 7), Rect2(-22, -22, 7, 44), Rect2(15, -22, 7, 44), _ayna(AGIL, ayna).grow(1.0)]
	for t in tarlalar:
		yasak.append(t.grow(1.0))
	var adet := 0
	for deneme in 400:
		if adet >= 10:
			break
		var b := Vector2(r.randf_range(5.0, 7.0), r.randf_range(5.0, 6.5))
		var c := Vector2(r.randf_range(-40, 40), r.randf_range(-41, 38))
		var a := Rect2(c - b * 0.5, b)
		if yasak.any(func(x): return x.intersects(a)) or binalar.any(func(x): return a.grow(1.6).intersects(Sehir.alan(x))) or tezgahlar.any(func(x): return a.grow(1.6).intersects(Sehir.alan(x))):
			continue
		if kapilar.values().any(func(k): return a.grow(2.4).has_point(k)):
			continue
		binalar.append({"tur": "ev", "ana": false, "merkez": c, "boyut": b, "yon": Vector2(-signf(c.x), 0), "h": r.randf_range(2.6, 3.3)})
		adet += 1
	return {"koy": true, "binalar": binalar, "kapilar": kapilar, "tezgahlar": tezgahlar, "kiyi": 0,
		"tarlalar": tarlalar, "agil": _ayna(AGIL, ayna), "mekanlar": MEKANLAR, "yari": YARI, "giris": GIRIS,
		"bakis": {"kapi": Vector2(0, -1), "pazar": Vector2(0, -1), "tarla": Vector2(-ayna, 0)}}

static func _ayna(t: Rect2, ayna: float) -> Rect2:
	return t if ayna > 0.0 else Rect2(Vector2(-t.end.x, t.position.y), t.size)

static func _ekle(binalar: Array, kapilar: Dictionary, tur: String, merkez: Vector2, yon: Vector2) -> void:
	var m: Array = MEKANLAR[tur]
	binalar.append({"tur": tur, "ana": true, "merkez": merkez, "boyut": Vector2(m[3], m[2]) if yon.x != 0.0 else Vector2(m[2], m[3]), "yon": yon, "h": m[4]})
	kapilar[tur] = merkez + yon * (float(m[3]) * 0.5 + 1.6)

## Meydanı çevreleyen halka yol ve köy yolu.
static func sokak_agi() -> Dictionary:
	var dugum: Array[Vector2] = [Vector2(-18.5, -19), Vector2(0, -19), Vector2(18.5, -19), Vector2(18.5, 18.5), Vector2(0, 18.5), Vector2(-18.5, 18.5), Vector2(0, 38)]
	var komsu := {0: [1, 5], 1: [0, 2], 2: [1, 3], 3: [2, 4], 4: [3, 5, 6], 5: [4, 0], 6: [4]}
	return {"dugum": dugum, "komsu": komsu}
