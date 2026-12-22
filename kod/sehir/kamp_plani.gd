extends RefCounted
## 0.84 ordu kampının planı. Köy planıyla aynı sözlük biçimi; her kamp aynı düzende kurulur (Roma usulü).
const YARI := 24.0
const GIRIS := Vector2(0, 18)
const MEKANLAR := {
	"kapi": ["Kamp kapısı", "kapi"], "otag": ["Komutan otağı", "krallik"], "sifa": ["Şifa çadırı", "can"],
	"talim": ["Talim alanı", "kilic"], "ates": ["Kamp ateşi", "moral"], "ambar": ["Ağırlıklar", "yuk"], "nobet": ["Nöbet yeri", "hedef"],
}
const TALIM := Rect2(8, -9, 13, 14)

static func kur(asker: int) -> Dictionary:
	var binalar: Array = [
		_b("otag", Vector2(0, -15.5), Vector2(8.5, 6.0), Vector2(0, 1), 3.2),
		_b("sifacadir", Vector2(-15.5, -9), Vector2(5.0, 7.0), Vector2(1, 0), 2.6),
		_b("ates", Vector2(0, 0), Vector2(2.4, 2.4), Vector2(0, 1), 0.6),
		_b("araba", Vector2(-15.5, 7.5), Vector2(2.4, 4.2), Vector2(1, 0), 1.6),
		_b("araba", Vector2(-18.8, 7.5), Vector2(2.4, 4.2), Vector2(1, 0), 1.6),
		_b("nobetkule", Vector2(15.5, 15.5), Vector2(2.6, 2.6), Vector2(-1, 0), 4.2),
	]
	# Asker çadırları: ordu büyüdükçe sıra uzar
	var yerler := [Vector2(-7.5, 12), Vector2(7.5, 12), Vector2(-7.5, 17), Vector2(-9.5, -17.5), Vector2(9.5, -17.5), Vector2(-16, 0), Vector2(-12.5, 18.5), Vector2(15.5, -17.5), Vector2(-15.5, -17.5), Vector2(20.5, 11.4)]
	for i in clampi(ceili(asker / 8.0), 2, yerler.size()):
		var p: Vector2 = yerler[i]
		binalar.append(_b("cadir", p, Vector2(3.4, 3.8), Vector2(0, -1) if p.y > 3.0 else Vector2(0, 1), 2.1))
	return {"koy": true, "kamp": true, "binalar": binalar, "tezgahlar": [], "kiyi": 0, "tarlalar": [], "agil": Rect2(12.5, 6.8, 5.5, 5.0),
		"mekanlar": MEKANLAR, "yari": YARI, "giris": GIRIS,
		"kapilar": {"kapi": Vector2(0, 21.5), "otag": Vector2(0, -10.8), "sifa": Vector2(-11.4, -9), "talim": Vector2(6.6, -2), "ates": Vector2(0, 2.9), "ambar": Vector2(-12.6, 7.5), "nobet": Vector2(12.6, 15.5)},
		"bakis": {"kapi": Vector2(0, -1), "otag": Vector2(0, 1), "sifa": Vector2(1, 0), "talim": Vector2(-1, 0), "ates": Vector2(0, 1), "ambar": Vector2(1, 0), "nobet": Vector2(-1, 0)}}

static func _b(tur: String, merkez: Vector2, boyut: Vector2, yon: Vector2, h: float) -> Dictionary:
	return {"tur": tur, "ana": false, "merkez": merkez, "boyut": boyut, "yon": yon, "h": h}

## Çadır araları: gezen askerlerin yolu.
static func yol_agi() -> Dictionary:
	return {"dugum": [Vector2(-4.5, -9), Vector2(4.5, -9), Vector2(4.5, 6.5), Vector2(-4.5, 6.5), Vector2(-10.6, 1.8)],
		"komsu": {0: [1, 3], 1: [0, 2], 2: [1, 3], 3: [2, 0, 4], 4: [3]}}
