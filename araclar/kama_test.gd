extends Node
## godot --headless res://araclar/kama_test.tscn
## Kama formasyonu: 1-200 kişi için benzersizlik, merkezleme, simetri, sıra
## kapasiteleri, sınırlar, geçersiz girdi ve belirlenimcilik.
const Kama := preload("res://kod/oyun/kama.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_ornekler()
	for n in range(1, 201):
		_formasyon(n)
	_gecersiz()
	_buyuk()
	_belirlenimci()
	print("KAMA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _ornekler() -> void:
	denetle(Kama.yuva(0, 1) == Vector2(0, 0), "Tek kişi uçta")
	# 4 kişi: uç + tam 3'lü sıra.
	denetle(Kama.yuva(0, 4) == Vector2(0, 0), "4: uç")
	denetle(Kama.yuva(1, 4) == Vector2(-1, 1), "4: sol")
	denetle(Kama.yuva(2, 4) == Vector2(0, 1), "4: orta")
	denetle(Kama.yuva(3, 4) == Vector2(1, 1), "4: sağ")
	# 3 kişi: eksik ikinci sıra ortalanır.
	denetle(Kama.yuva(1, 3) == Vector2(-0.5, 1), "3: eksik sol")
	denetle(Kama.yuva(2, 3) == Vector2(0.5, 1), "3: eksik sağ")
	# 5 kişi: üçüncü sırada tek kişi ortada.
	denetle(Kama.yuva(4, 5) == Vector2(0, 2), "5: tek kişi ortada")
	# 9 kişi tam üç sıra; son kişi en sağda.
	denetle(Kama.yuva(8, 9) == Vector2(2, 2), "9: son sağ uç")
	denetle(Kama.yuva(4, 9) == Vector2(-2, 2), "9: üçüncü sıra sol uç")

func _formasyon(n: int) -> void:
	var gorulen := {}
	var siralar := {}  # sira -> Array[float] x
	var onceki := Vector2(-INF, -1.0)
	var beklenen_sira := int(ceil(sqrt(float(n))))
	for i in n:
		var p: Vector2 = Kama.yuva(i, n)
		denetle(typeof(p) == TYPE_VECTOR2, "%d/%d dönüş Vector2" % [i, n])
		denetle(not gorulen.has(p), "%d kişi benzersiz %d %s" % [n, i, p])
		gorulen[p] = true
		var r := int(p.y)
		denetle(p.y == float(r) and r >= 0, "%d/%d sıra tamsayı %s" % [i, n, p])
		denetle(p.x * 2.0 == roundf(p.x * 2.0), "%d/%d sütun yarım adım %s" % [i, n, p])
		denetle(absf(p.x) <= float(r) + 0.001, "%d/%d sütun sıra sınırında %s" % [i, n, p])
		denetle(r < beklenen_sira, "%d/%d sıra sınırı %s" % [i, n, p])
		# Sıralama: önce sıra, sonra soldan sağa artan; komşular 1 aralıklı.
		if r == int(onceki.y):
			denetle(is_equal_approx(p.x - onceki.x, 1.0), "%d/%d bitişik sütun" % [i, n])
		else:
			denetle(r == int(onceki.y) + 1, "%d/%d sıra atlamaz" % [i, n])
		onceki = p
		if not siralar.has(r):
			siralar[r] = []
		siralar[r].append(p.x)
	denetle(gorulen.size() == n, "%d kişi tümü yerleşti" % n)
	denetle(siralar.size() == beklenen_sira, "%d kişi sıra sayısı %d" % [n, siralar.size()])
	for r: int in siralar:
		var xs: Array = siralar[r]
		var kap: int = 2 * r + 1
		denetle(xs.size() <= kap, "%d kişi sıra %d kapasite" % [n, r])
		if r < beklenen_sira - 1:
			denetle(xs.size() == kap, "%d kişi sıra %d dolu" % [n, r])
		var toplam: float = 0.0
		for x in xs:
			toplam += x
			# Simetri: her x için -x aynı sırada var.
			denetle(gorulen.has(Vector2(-x, r)), "%d kişi sıra %d simetri %s" % [n, r, x])
		denetle(is_zero_approx(toplam / xs.size()), "%d kişi sıra %d ortalı" % [n, r])
		denetle(is_equal_approx(xs.min(), -xs.max()), "%d kişi sıra %d uçlar" % [n, r])

func _gecersiz() -> void:
	for n in [-5, -1, 0]:
		for i in [-1, 0, 1, 5]:
			denetle(Kama.yuva(i, n) == Vector2.ZERO, "Geçersiz toplam %d/%d" % [i, n])
	for n in [1, 2, 50, 200]:
		for i in [-1000, -1, n, n + 1, 1 << 40]:
			denetle(Kama.yuva(i, n) == Vector2.ZERO, "Aralık dışı %d/%d" % [i, n])
	denetle(Kama.yuva(-9223372036854775807 - 1, 10) == Vector2.ZERO, "En küçük int")

## Taşma/float hatası yok: tam kare sınırlarında doğru sıra.
## Vector2 32 bit float olduğundan beklenen değer de Vector2 üzerinden yuvarlanır.
func _buyuk() -> void:
	var maks := 9223372036854775807
	for r in [1000, 46340, 3037000498, 3037000499]:
		var bas: int = r * r
		denetle(Kama.yuva(bas, maks).y == Vector2(0, r).y, "Kare sınırı %d" % r)
		denetle(Kama.yuva(bas - 1, maks).y == Vector2(0, r - 1).y, "Kare öncesi %d" % r)
	var son := Kama.yuva(maks - 1, maks)
	var r_son := 3037000499
	var beklenen_x := float(maks - 1 - r_son * r_son) - float(maks - r_son * r_son - 1) * 0.5
	denetle(son == Vector2(beklenen_x, r_son), "En büyük girdi %s" % son)

func _belirlenimci() -> void:
	for i in 200:
		denetle(Kama.yuva(i, 200) == Kama.yuva(i, 200), "Belirlenimci %d" % i)
