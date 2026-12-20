extends Node
## godot --headless res://araclar/evlilik_test.tscn
## Hanedan evliliği: sözleşme, sınırlar, sabit ad, yaş aralığı, şartlar ve saflık.
## Kayıt yuvasına ve kampanya durumuna dokunmaz.
const Evlilik := preload("res://kod/kampanya/evlilik.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_sozlesme()
	_gecersiz()
	_sabit_ad()
	_yas_ve_altin()
	_sartlar()
	_indirim()
	_saflik()
	print("EVLİLİK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sozlesme() -> void:
	var t: Dictionary = Evlilik.teklif(0, 1, 10, 25)
	denetle(t.size() == 4 and t.has_all(["ad", "yas", "altin", "hata"]), "Dört anahtar")
	denetle(typeof(t.ad) == TYPE_STRING and typeof(t.hata) == TYPE_STRING, "Metinler String")
	denetle(typeof(t.yas) == TYPE_INT and typeof(t.altin) == TYPE_INT, "Sayılar int")
	denetle(String(t.hata).is_empty(), "Tam sınırda uygun (10 ilişki, 25 ün)")
	denetle(not String(t.ad).is_empty() and t.altin > 0, "Aday ve bedel dolu")

func _gecersiz() -> void:
	for k in [-1, 8, 100, -9223372036854775807]:
		var t: Dictionary = Evlilik.teklif(k, 1, 50, 100)
		denetle(not String(t.hata).is_empty() and t.ad == "" and t.yas == 0 and t.altin == 0, "Geçersiz krallık %d" % k)
	for n in [0, -1, -9223372036854775807]:
		var t: Dictionary = Evlilik.teklif(0, n, 50, 100)
		denetle(not String(t.hata).is_empty() and t.ad == "" and t.altin == 0, "Geçersiz nesil %d" % n)

func _sabit_ad() -> void:
	var adlar := {}
	for k in 8:
		for n in range(1, 31):
			var a: Dictionary = Evlilik.teklif(k, n, -100, 0)
			var b: Dictionary = Evlilik.teklif(k, n, 100, 100000)
			denetle(a.ad == b.ad and a.yas == b.yas, "Ad/yaş ilişki ve ünden bağımsız k%d n%d" % [k, n])
			denetle(a.ad == Evlilik.teklif(k, n, 37, 61).ad, "Tekrar çağrıda aynı ad k%d n%d" % [k, n])
			denetle(String(a.ad).contains(" "), "Ad + hane k%d n%d" % [k, n])
			adlar[a.ad] = true
	denetle(adlar.size() > 150, "Adlar çeşitli (%d/240)" % adlar.size())
	denetle(Evlilik.teklif(0, 1, 50, 50).ad != Evlilik.teklif(1, 1, 50, 50).ad, "Krallıklar farklı")

func _yas_ve_altin() -> void:
	var yaslar := {}
	for k in 8:
		for n in [1, 2, 3, 7, 50, 1000, 2147483647, 9223372036854775807]:
			var t: Dictionary = Evlilik.teklif(k, n, 50, 50)
			denetle(t.yas >= 22 and t.yas <= 45, "Yaş 22-45 k%d n%d (%d)" % [k, n, t.yas])
			denetle(t.altin > 0 and t.altin <= 800, "Bedel sınırlı k%d n%d (%d)" % [k, n, t.altin])
			denetle(not String(t.ad).is_empty() and String(t.hata).is_empty(), "Büyük nesil geçerli k%d n%d" % [k, n])
			yaslar[t.yas] = true
	denetle(yaslar.size() > 8, "Yaşlar çeşitli")
	denetle(Evlilik.teklif(0, 5, 10, 25).altin > Evlilik.teklif(0, 1, 10, 25).altin, "Kuşakla bedel artar")
	denetle(Evlilik.teklif(0, 11, 10, 25).altin == Evlilik.teklif(0, 99, 10, 25).altin, "Kuşak etkisi tavanlı")

func _sartlar() -> void:
	denetle(not String(Evlilik.teklif(0, 1, 9, 25).hata).is_empty(), "9 ilişki yetmez")
	denetle(not String(Evlilik.teklif(0, 1, 10, 24).hata).is_empty(), "24 ün yetmez")
	denetle(String(Evlilik.teklif(0, 1, 9, 25).hata).contains("ilişki"), "İlişki şartı açıklanır")
	denetle(String(Evlilik.teklif(0, 1, 10, 24).hata).contains("ün"), "Ün şartı açıklanır")
	var iki: String = Evlilik.teklif(0, 1, -500, -5).hata
	denetle(iki.contains("ilişki") and iki.contains("ün") and iki.contains("-100") and iki.contains("(şu an 0)"), "İki şart, kırpılmış değerler")
	var t: Dictionary = Evlilik.teklif(3, 2, 0, 0)
	denetle(not String(t.ad).is_empty() and t.yas >= 22 and t.altin > 0, "Uygun değilken de aday gösterilir")
	denetle(String(Evlilik.teklif(7, 1, 100, 25).hata).is_empty() and String(Evlilik.teklif(7, 1, 10, 9999).hata).is_empty(), "Üst sınırlar uygun")

func _indirim() -> void:
	var taban: int = Evlilik.teklif(2, 1, 10, 25).altin
	denetle(Evlilik.teklif(2, 1, 100, 25).altin < taban, "İlişki indirimi")
	denetle(Evlilik.teklif(2, 1, 10, 500).altin < taban, "Ün indirimi")
	denetle(Evlilik.teklif(2, 1, 1000, 25).altin == Evlilik.teklif(2, 1, 100, 25).altin, "İlişki 100'de kırpılır")
	denetle(Evlilik.teklif(2, 1, 100, 9999999).altin >= 300 * 62 / 100, "İndirim tavanlı")
	var once := 1 << 30
	for i in range(-100, 101, 5):
		var a: int = Evlilik.teklif(2, 1, i, 25).altin
		denetle(a <= once, "İlişki arttıkça bedel artmaz (%d)" % i)
		once = a

func _saflik() -> void:
	seed(1)
	var r1 := randi()
	seed(1)
	var a: Dictionary = Evlilik.teklif(4, 3, 20, 40)
	var r2 := randi()
	denetle(r1 == r2, "Küresel rastgeleliğe dokunmaz")
	a.ad = "değişti"
	denetle(Evlilik.teklif(4, 3, 20, 40).ad != "değişti", "Sonuç her çağrıda yeni")
	denetle(Evlilik.new() is RefCounted, "RefCounted")
