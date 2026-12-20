extends Node
## godot --headless res://araclar/meslek_test.tscn
## Meslek: adlar, beceri tablosu, kademe sınırları (0/24/25/49/50),
## geçersiz meslek/beceri/seviye ve dönen dizinin bağımsızlığı.
const Meslek := preload("res://kod/kampanya/meslek.gd")
const TABLO := {
	"muhafiz": ["Muhafız", ["tek_el", "mizrak"]],
	"izci": ["İzci", ["okculuk", "binicilik"]],
	"tacir": ["Tacir", ["ticaret", "liderlik"]],
	"tabip": ["Tabip", ["hekimlik", "taktik"]],
}
const SINIRLAR := [[0, 1.30], [1, 1.30], [24, 1.30], [25, 1.20], [49, 1.20], [50, 1.10], [51, 1.10], [100, 1.10], [9999, 1.10]]
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_adlar()
	_tablo()
	_sinirlar()
	_ilgisiz()
	_gecersiz()
	print("MESLEK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _adlar() -> void:
	denetle(Meslek.ADLAR.size() == 4, "dört meslek")
	for m in TABLO:
		denetle(Meslek.ADLAR.get(m, "") == TABLO[m][0], "%s adı" % m)

func _tablo() -> void:
	var hepsi := {}
	for m in TABLO:
		var b := Meslek.beceriler(m)
		denetle(b == TABLO[m][1], "%s becerileri sıralı" % m)
		denetle(b.size() == 2 and b[0] != b[1], "%s iki farklı beceri" % m)
		for y in b:
			hepsi[y] = true
		# Dönen dizi değiştirilince tablo bozulmaz.
		b.append("bozuk")
		b[0] = "bozuk"
		denetle(Meslek.beceriler(m) == TABLO[m][1], "%s tablo korunur" % m)
	denetle(hepsi.size() == 8, "sekiz beceri birbirinden farklı")

func _sinirlar() -> void:
	for m in TABLO:
		for y in TABLO[m][1]:
			for s in SINIRLAR:
				var c := Meslek.carpan(m, y, s[0])
				denetle(is_equal_approx(c, s[1]), "%s/%s %d → %.2f (%.2f)" % [m, y, s[0], s[1], c])
			var onceki := Meslek.carpan(m, y, 0)
			var bozuk := false
			for sv in range(0, 120):
				var c := Meslek.carpan(m, y, sv)
				if c > onceki:
					bozuk = true
				onceki = c
			denetle(not bozuk, "%s/%s seviye artınca çarpan artmaz" % [m, y])

func _ilgisiz() -> void:
	for m in TABLO:
		for d in TABLO:
			if d == m:
				continue
			for y in TABLO[d][1]:
				for s in [0, 25, 50]:
					denetle(Meslek.carpan(m, y, s) == 1.0, "%s ilgisiz %s %d → 1.0" % [m, y, s])
		for y in ["", "iki_el", "Tek_el", " mizrak", "okculuk "]:
			if y in TABLO[m][1]:
				continue
			denetle(Meslek.carpan(m, y, 10) == 1.0, "%s '%s' → 1.0" % [m, y])

func _gecersiz() -> void:
	for m in ["", "asker", "Muhafiz", "muhafız", " izci", "TACIR", "tabip "]:
		denetle(Meslek.beceriler(m) == [], "'%s' boş dizi" % m)
		for y in ["tek_el", "okculuk", "ticaret", "hekimlik"]:
			denetle(Meslek.carpan(m, y, 10) == 1.0, "'%s'/%s → 1.0" % [m, y])
	for m in TABLO:
		for y in TABLO[m][1]:
			for s in [-1, -25, -9999]:
				denetle(Meslek.carpan(m, y, s) == 1.0, "%s/%s negatif %d → 1.0" % [m, y, s])
