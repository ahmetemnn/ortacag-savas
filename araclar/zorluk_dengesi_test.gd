extends Node
## godot --headless res://araclar/zorluk_dengesi_test.tscn
## Zorluk dengesi: kimlikler, monoton sıra, sınırlar, normal referans, geçersiz kimlik, yalıtım.
const ZD := preload("res://kod/dovus/zorluk_dengesi.gd")
const CARPANLAR := ["tepki", "blok", "isabet", "saldirganlik", "tehdit", "moral"]
## Zorlukla artması beklenen çarpanlar; tepki ve moral azalır.
const ARTAN := ["blok", "isabet", "saldirganlik", "tehdit"]
const AZALAN := ["tepki", "moral"]
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_kimlikler()
	_normal()
	_monoton()
	_sinirlar()
	_gecersiz()
	_yalitim()
	print("ZORLUK_DENGESI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kimlikler() -> void:
	denetle(Array(ZD.KIMLIKLER) == ["cok_kolay", "kolay", "normal", "zor", "cok_zor"], "Kimlik sırası")
	for k in ZD.KIMLIKLER:
		var p := ZD.profil(k)
		denetle(p.size() == CARPANLAR.size() + 1, "Alan sayısı %s" % k)
		denetle(p.has("ad") and typeof(p["ad"]) == TYPE_STRING and p["ad"] != "", "Ad %s" % k)
		for a in CARPANLAR:
			denetle(p.has(a) and typeof(p[a]) == TYPE_FLOAT, "Alan %s.%s" % [k, a])

func _normal() -> void:
	var p := ZD.profil("normal")
	for a in CARPANLAR:
		denetle(is_equal_approx(p[a], 1.0), "Normal 1.0 %s" % a)

func _monoton() -> void:
	for a in ARTAN:
		for i in range(1, ZD.KIMLIKLER.size()):
			denetle(ZD.profil(ZD.KIMLIKLER[i])[a] > ZD.profil(ZD.KIMLIKLER[i - 1])[a], "Artan %s @%d" % [a, i])
	for a in AZALAN:
		for i in range(1, ZD.KIMLIKLER.size()):
			denetle(ZD.profil(ZD.KIMLIKLER[i])[a] < ZD.profil(ZD.KIMLIKLER[i - 1])[a], "Azalan %s @%d" % [a, i])
	var z := ZD.profil("zor")
	var k := ZD.profil("kolay")
	denetle(z["tepki"] < 1.0 and z["blok"] > 1.0 and z["isabet"] > 1.0 and z["moral"] < 1.0, "Zor yönü")
	denetle(k["tepki"] > 1.0 and k["blok"] < 1.0 and k["isabet"] < 1.0 and k["moral"] > 1.0, "Kolay yönü")

func _sinirlar() -> void:
	for k in ZD.KIMLIKLER:
		var p := ZD.profil(k)
		for a in CARPANLAR:
			denetle(p[a] >= 0.5 and p[a] <= 1.5, "Sınır 0.5..1.5 %s.%s" % [k, a])

func _gecersiz() -> void:
	for k in ["", "bilinmeyen", "Normal", "ZOR", " zor"]:
		denetle(ZD.profil(k).is_empty(), "Geçersiz kimlik '%s'" % k)

func _yalitim() -> void:
	var a := ZD.profil("zor")
	a["tepki"] = 99.0
	a["ek"] = 1
	a.erase("blok")
	var b := ZD.profil("zor")
	denetle(is_equal_approx(b["tepki"], 0.85) and b.has("blok") and not b.has("ek"), "Sözlük yalıtımı")
