extends Node
## godot --headless res://araclar/kesif_olayi_test.tscn
## Keşif olayı: biçim, sınırlar, negatif girdi, tutarlılık, çeşitlilik,
## metin kuralları ve global RNG'nin korunması.
const KesifOlayi := preload("res://kod/kampanya/kesif_olayi.gd")
const GUN := 400
const BOLGE := 40
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_olay_tablosu()
	_bicim_ve_sinir()
	_negatif()
	_uc_degerler()
	_tutarlilik()
	_cesitlilik()
	_global_rng()
	print("KESIF · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _rakamsiz(s: String) -> bool:
	for c in s:
		if c >= "0" and c <= "9":
			return false
	return true

func _gecerli(d: Dictionary) -> bool:
	if d.size() != 3 or not (d.has("metin") and d.has("altin") and d.has("moral")):
		return false
	if typeof(d["metin"]) != TYPE_STRING or typeof(d["altin"]) != TYPE_INT or typeof(d["moral"]) != TYPE_INT:
		return false
	var a: int = d["altin"]
	var m: int = d["moral"]
	return a >= 0 and a <= 60 and m >= 0 and m <= 5 and (a > 0 or m > 0) \
		and String(d["metin"]).strip_edges() != ""

## Tablo: en az 6 olay, benzersiz, kısa, rakamsız metinler; aralıklar sınır içinde.
func _olay_tablosu() -> void:
	var o: Array = KesifOlayi.OLAYLAR
	denetle(o.size() >= 6, "En az altı olay (%d)" % o.size())
	var gorulen := {}
	for e in o:
		var t: String = e["metin"]
		denetle(not gorulen.has(t), "Benzersiz metin: " + t)
		gorulen[t] = true
		denetle(_rakamsiz(t), "Metin miktarsız: " + t)
		denetle(t.length() > 10 and t.length() <= 90, "Metin kısa: " + t)
		var aa: Array = e["altin"]
		var ma: Array = e["moral"]
		denetle(aa[0] >= 0 and aa[0] <= aa[1] and aa[1] <= 60, "Altın aralığı: " + t)
		denetle(ma[0] >= 0 and ma[0] <= ma[1] and ma[1] <= 5, "Moral aralığı: " + t)
		denetle(aa[0] > 0 or ma[0] > 0, "Olay en az bir pozitif: " + t)

func _bicim_ve_sinir() -> void:
	var bozuk := 0
	for g in GUN:
		for b in BOLGE:
			var d: Dictionary = KesifOlayi.sec(g, b)
			if not _gecerli(d) or not _rakamsiz(d["metin"]):
				bozuk += 1
				if bozuk <= 5:
					printerr("Geçersiz sonuç g=%d b=%d %s" % [g, b, d])
	denetle(bozuk == 0, "Tüm sonuçlar geçerli (%d bozuk)" % bozuk)
	# Dönen sözlük paylaşılmaz.
	var a: Dictionary = KesifOlayi.sec(3, 7)
	var kopya := a.duplicate()
	a["metin"] = "bozuk"
	a["altin"] = 999
	denetle(KesifOlayi.sec(3, 7) == kopya, "Sözlük her çağrıda yeni")
	var metinler := {}
	for e in KesifOlayi.OLAYLAR:
		metinler[e["metin"]] = e
	# Miktarlar seçilen olayın aralığında.
	var disari := 0
	for g in 200:
		for b in 10:
			var d: Dictionary = KesifOlayi.sec(g, b)
			var e: Dictionary = metinler.get(d["metin"], {})
			if e.is_empty():
				disari += 1
				continue
			var aa: Array = e["altin"]
			var ma: Array = e["moral"]
			if d["altin"] < aa[0] or d["altin"] > aa[1] or d["moral"] < ma[0] or d["moral"] > ma[1]:
				disari += 1
	denetle(disari == 0, "Miktarlar olay aralığında (%d dışarı)" % disari)

func _negatif() -> void:
	for p in [[-1, 0], [0, -1], [-1, -1], [-100, 5], [5, -100], [-9223372036854775807 - 1, 0], [0, -9223372036854775807 - 1]]:
		var d: Dictionary = KesifOlayi.sec(p[0], p[1])
		denetle(d.is_empty(), "Negatif girişte boş sözlük %s" % [p])

func _uc_degerler() -> void:
	for p in [[0, 0], [0, 1], [1, 0], [2147483647, 0], [4294967295, 4294967296], [9223372036854775807, 9223372036854775807], [123456789012, 3]]:
		var d: Dictionary = KesifOlayi.sec(p[0], p[1])
		denetle(_gecerli(d), "Uç değer geçerli %s" % [p])
		denetle(KesifOlayi.sec(p[0], p[1]) == d, "Uç değer tutarlı %s" % [p])

func _tutarlilik() -> void:
	var ilk := {}
	for g in 60:
		for b in 12:
			ilk[Vector2i(g, b)] = KesifOlayi.sec(g, b)
	# Ters sırayla ve araya başka çağrılar girerek yeniden sor.
	var farkli := 0
	for g in range(59, -1, -1):
		for b in range(11, -1, -1):
			KesifOlayi.sec(g + 1000, b + 7)
			if KesifOlayi.sec(g, b) != ilk[Vector2i(g, b)]:
				farkli += 1
	denetle(farkli == 0, "Aynı gün ve bölge aynı sonuç (%d farklı)" % farkli)
	# Global tohum değişse de sonuç değişmez.
	seed(1)
	var s1: Dictionary = KesifOlayi.sec(17, 4)
	seed(99999)
	randi()
	denetle(KesifOlayi.sec(17, 4) == s1, "Global tohumdan bağımsız")
	# Gün ve bölge yer değiştirince aynı sonuç zorunlu değil.
	var simetrik := 0
	for i in 200:
		if KesifOlayi.sec(i, i + 3) == KesifOlayi.sec(i + 3, i):
			simetrik += 1
	denetle(simetrik < 60, "Gün/bölge simetrik değil (%d/200)" % simetrik)

func _cesitlilik() -> void:
	var n: int = KesifOlayi.OLAYLAR.size()
	var say := {}
	var altinlar := {}
	var moraller := {}
	var toplam := 0
	for g in GUN:
		for b in BOLGE:
			var d: Dictionary = KesifOlayi.sec(g, b)
			say[d["metin"]] = int(say.get(d["metin"], 0)) + 1
			altinlar[d["altin"]] = true
			moraller[d["moral"]] = true
			toplam += 1
	denetle(say.size() == n, "Tüm olaylar görülür (%d/%d)" % [say.size(), n])
	var beklenen := float(toplam) / n
	for t in say:
		var oran: float = float(say[t]) / beklenen
		denetle(oran > 0.85 and oran < 1.15, "Olay sıklığı dengeli %.2f: %s" % [oran, t])
	denetle(altinlar.size() >= 40, "Altın miktarları yayılmış (%d farklı)" % altinlar.size())
	denetle(altinlar.has(0) and altinlar.has(60), "Altın uçları görülür")
	denetle(moraller.size() == 6, "Tüm moral değerleri görülür (%d)" % moraller.size())
	# Aynı gün komşu bölgeler ve aynı bölge komşu günler çoğunlukla farklı olay.
	var ayni_gun := 0
	var ayni_bolge := 0
	for i in 1000:
		if KesifOlayi.sec(50, i)["metin"] == KesifOlayi.sec(50, i + 1)["metin"]:
			ayni_gun += 1
		if KesifOlayi.sec(i, 9)["metin"] == KesifOlayi.sec(i + 1, 9)["metin"]:
			ayni_bolge += 1
	var sinir := int(1000.0 / n * 1.6)
	denetle(ayni_gun < sinir, "Komşu bölgeler bağımsız (%d/1000)" % ayni_gun)
	denetle(ayni_bolge < sinir, "Komşu günler bağımsız (%d/1000)" % ayni_bolge)

func _global_rng() -> void:
	seed(4242)
	var beklenen := [randi(), randf(), randi_range(0, 1000)]
	seed(4242)
	for g in 300:
		KesifOlayi.sec(g, g % 17)
	KesifOlayi.sec(-1, 3)
	KesifOlayi.sec(3, -1)
	var gercek := [randi(), randf(), randi_range(0, 1000)]
	denetle(gercek == beklenen, "Global RNG bozulmadı")
