extends Node
## godot --headless res://araclar/oylama_test.tscn
## Oylama: öneren üyenin oyu, eşikler, çeşitlilik, artan destekte oy
## kaybı olmaması, 80/0 sınırları ve bilinmeyen yasalar.
const Oylama := preload("res://kod/kampanya/oylama.gd")
const YASALAR := ["halk", "sefer", "hazine"]
const DURUMLAR := [[false, false], [true, false], [false, true], [true, true]]
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_bicim()
	_oneren()
	_esikler()
	_cesitlilik()
	_tekdüze()
	_sinirlar()
	_bilinmeyen()
	print("OYLAMA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

static func _evet(o: Array) -> int:
	var n := 0
	for v in o:
		if v:
			n += 1
	return n

func _bicim() -> void:
	for yasa in YASALAR + ["yok"]:
		var o := Oylama.oylar(yasa, 50, false, false)
		denetle(o.size() == 3, "%s üç oy" % yasa)
		for v in o:
			denetle(typeof(v) == TYPE_BOOL, "%s oyu bool" % yasa)
	# Dönen dizi ortak değil.
	var a := Oylama.oylar("halk", 0, false, false)
	a[1] = true
	denetle(Oylama.oylar("halk", 0, false, false) == [true, false, false], "Dizi kopyası")

func _oneren() -> void:
	var beklenen := {"halk": 0, "sefer": 1, "hazine": 2}
	for yasa in YASALAR:
		for d in DURUMLAR:
			for destek in [0, 1, 40, 100]:
				var o := Oylama.oylar(yasa, destek, d[0], d[1])
				denetle(o[beklenen[yasa]], "%s öneren evet %d %s" % [yasa, destek, d])

## [yasa, savasta, varis, üye, beklenen eşik]
func _esikler() -> void:
	var tablo := [
		["halk", false, false, 1, 70], ["halk", true, false, 1, 90],
		["halk", false, true, 1, 65], ["halk", true, true, 1, 85],
		["halk", false, false, 2, 60], ["halk", true, false, 2, 70],
		["halk", false, true, 2, 65], ["halk", true, true, 2, 75],
		["sefer", false, false, 0, 75], ["sefer", true, false, 0, 50],
		["sefer", false, true, 0, 85], ["sefer", true, true, 0, 60],
		["sefer", false, false, 2, 80], ["sefer", true, false, 2, 70],
		["sefer", false, true, 2, 65], ["sefer", true, true, 2, 55],
		["hazine", false, false, 0, 85], ["hazine", true, false, 0, 75],
		["hazine", false, true, 0, 75], ["hazine", true, true, 0, 65],
		["hazine", false, false, 1, 65], ["hazine", true, false, 1, 45],
		["hazine", false, true, 1, 75], ["hazine", true, true, 1, 55],
	]
	for t in tablo:
		var alt := Oylama.oylar(t[0], t[4] - 1, t[1], t[2])
		var tam := Oylama.oylar(t[0], t[4], t[1], t[2])
		denetle(not alt[t[3]], "%s üye %d eşik altı hayır %s" % [t[0], t[3], t])
		denetle(tam[t[3]], "%s üye %d eşikte evet %s" % [t[0], t[3], t])

func _cesitlilik() -> void:
	# Aynı destekte savaş ve varis sonucu değiştirir.
	denetle(Oylama.oylar("halk", 80, false, false)[1], "Barışta komutan halk yasasına evet")
	denetle(not Oylama.oylar("halk", 80, true, false)[1], "Savaşta komutan halk yasasına hayır")
	denetle(Oylama.oylar("sefer", 60, true, false)[0], "Savaşta halk sefere evet")
	denetle(not Oylama.oylar("sefer", 60, false, false)[0], "Barışta halk sefere hayır")
	denetle(Oylama.oylar("sefer", 65, false, true)[2], "Varisle hazinedar sefere evet")
	denetle(not Oylama.oylar("sefer", 65, false, false)[2], "Varissiz hazinedar sefere hayır")
	denetle(Oylama.oylar("hazine", 70, false, false)[1], "Varissiz komutan hazineye evet")
	denetle(not Oylama.oylar("hazine", 70, false, true)[1], "Varisle komutan hazineye hayır")
	# Aynı destekte yasalar farklı sonuç verir.
	var sonuclar := {}
	for yasa in YASALAR:
		sonuclar[str(Oylama.oylar(yasa, 70, false, false))] = true
	denetle(sonuclar.size() == 3, "70 destekte üç yasa farklı oy dağılımı")
	# Her yasada geçiş desteği duruma göre değişir.
	for yasa in YASALAR:
		var gecisler := {}
		for d in DURUMLAR:
			gecisler[_gecis(yasa, d[0], d[1])] = true
		denetle(gecisler.size() >= 3, "%s geçiş desteği çeşitli" % yasa)

static func _gecis(yasa: String, savasta: bool, varis: bool) -> int:
	for destek in range(0, 101):
		if _evet(Oylama.oylar(yasa, destek, savasta, varis)) >= 2:
			return destek
	return -1

func _tekdüze() -> void:
	for yasa in YASALAR:
		for d in DURUMLAR:
			var onceki := Oylama.oylar(yasa, 0, d[0], d[1])
			var bozuk := false
			for destek in range(1, 101):
				var o := Oylama.oylar(yasa, destek, d[0], d[1])
				for i in 3:
					if onceki[i] and not o[i]:
						bozuk = true
				onceki = o
			denetle(not bozuk, "%s %s destek artınca oy kaybı yok" % [yasa, d])

func _sinirlar() -> void:
	for yasa in YASALAR:
		for d in DURUMLAR:
			denetle(_evet(Oylama.oylar(yasa, 80, d[0], d[1])) >= 2, "%s %s 80'de geçer" % [yasa, d])
			denetle(_evet(Oylama.oylar(yasa, 100, d[0], d[1])) >= 2, "%s %s 100'de geçer" % [yasa, d])
			denetle(_evet(Oylama.oylar(yasa, 0, d[0], d[1])) == 1, "%s %s 0'da geçmez" % [yasa, d])
			# Aralık dışı destek sıkıştırılır.
			denetle(Oylama.oylar(yasa, -50, d[0], d[1]) == Oylama.oylar(yasa, 0, d[0], d[1]), "%s %s negatif = 0" % [yasa, d])
			denetle(Oylama.oylar(yasa, 500, d[0], d[1]) == Oylama.oylar(yasa, 100, d[0], d[1]), "%s %s 500 = 100" % [yasa, d])
	# 100 destekte herkes evet.
	for yasa in YASALAR:
		denetle(Oylama.oylar(yasa, 100, true, true) == [true, true, true], "%s 100 oybirliği" % yasa)

func _bilinmeyen() -> void:
	for yasa in ["", "vergi", "Halk", " sefer", "hazine ", "HAZINE"]:
		for d in DURUMLAR:
			for destek in [0, 80, 100]:
				denetle(Oylama.oylar(yasa, destek, d[0], d[1]) == [false, false, false], "Bilinmeyen '%s' üç false" % yasa)
