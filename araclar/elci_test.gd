extends Node
## godot --headless res://araclar/elci_test.tscn
## Barış elçisi: sınırlar, bekleme, toparlanma, ün indirimi, sonlu kazanç ve saflık.
## Kayıt yuvasına ve kampanya durumuna dokunmaz.
const Elci := preload("res://kod/kampanya/elci.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_sozlesme()
	_bekleme()
	_iliski_sinirlari()
	_toparlanma()
	_un_indirimi()
	_sonlu_kazanc()
	_saflik()
	print("ELÇİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sozlesme() -> void:
	var t: Dictionary = Elci.teklif(0, 0, 10, -1)
	denetle(t.size() == 4 and t.has_all(["altin", "kazanc", "bekleme", "aciklama"]), "Dört anahtar")
	denetle(typeof(t.altin) == TYPE_INT and typeof(t.kazanc) == TYPE_INT and typeof(t.bekleme) == TYPE_INT, "Sayılar int")
	denetle(typeof(t.aciklama) == TYPE_STRING and not String(t.aciklama).is_empty(), "Açıklama dolu")
	denetle(t.kazanc > 0 and t.altin > 0 and t.bekleme == 0, "İlk ziyaret hazır")

func _bekleme() -> void:
	denetle(Elci.teklif(0, 0, 0, -1).bekleme == 0, "İlk ziyaret gün 0")
	denetle(Elci.teklif(0, 0, 0, -5).bekleme == 0, "Negatif son_gun = ilk ziyaret")
	for d in range(0, 8):
		var t: Dictionary = Elci.teklif(0, 0, 20 + d, 20)
		denetle(t.bekleme == maxi(0, 7 - d), "Bekleme gün +%d" % d)
		denetle((t.kazanc > 0) == (d >= 7), "Yalnız 7. günde hazır (+%d)" % d)
		if t.bekleme > 0:
			denetle(t.altin == 0 and t.kazanc == 0 and String(t.aciklama).contains(str(t.bekleme)), "Beklerken ücret yok, gün yazılı")
	denetle(Elci.teklif(0, 0, 100, 20).bekleme == 0, "Uzun aradan sonra hazır")
	denetle(Elci.teklif(0, 0, 5, 50).bekleme == 7, "Geri giden saat en fazla 7 gün bekletir")
	denetle(Elci.teklif(0, 0, -3, -1).kazanc > 0, "Negatif gün çökmez")

func _iliski_sinirlari() -> void:
	for i in [100, 101, 500]:
		var t: Dictionary = Elci.teklif(i, 50, 10, -1)
		denetle(t.kazanc == 0 and t.altin == 0, "İlişki %d: elçi gereksiz" % i)
	for i in range(-150, 100):
		var t: Dictionary = Elci.teklif(i, 0, 10, -1)
		var gercek := clampi(i, -100, 100)
		denetle(t.kazanc >= 1 and gercek + t.kazanc <= 100, "İlişki %d: 100'ü aşmaz" % i)
		denetle(t.kazanc <= 10 and t.altin >= 1 and t.altin <= 300, "İlişki %d: sınırlı değerler" % i)
	denetle(Elci.teklif(99, 0, 10, -1).kazanc == 1, "99'dan tam 100")
	denetle(Elci.teklif(-150, 0, 1, -1) == Elci.teklif(-100, 0, 1, -1), "-100 altı kırpılır")

func _toparlanma() -> void:
	var onceki := 1 << 30
	for i in range(-100, 100):
		var k: int = Elci.teklif(i, 0, 10, -1).kazanc
		denetle(k <= onceki, "Kazanç ilişki arttıkça artmaz (%d)" % i)
		onceki = k
	denetle(Elci.teklif(-100, 0, 10, -1).kazanc == 10, "En kötü ilişkide +10")
	denetle(Elci.teklif(0, 0, 10, -1).kazanc == 6, "Nötrde +6")
	denetle(Elci.teklif(-100, 0, 10, -1).kazanc > 2 * Elci.teklif(80, 0, 10, -1).kazanc, "Düşük ilişki daha hızlı toparlanır")
	# Puan başına altın: kötü ilişkiden toparlanmak cezalandırılmaz.
	var kotu: Dictionary = Elci.teklif(-100, 0, 10, -1)
	var iyi: Dictionary = Elci.teklif(80, 0, 10, -1)
	denetle(kotu.altin / float(kotu.kazanc) <= iyi.altin / float(iyi.kazanc), "Kötü ilişkide puan başı ücret makul")

func _un_indirimi() -> void:
	for i in [-100, -30, 0, 50, 99]:
		var onceki := 1 << 30
		for u in [0, 5, 50, 100, 199, 200, 201, 1000, 100000]:
			var t: Dictionary = Elci.teklif(i, u, 10, -1)
			denetle(t.altin <= onceki, "Ün arttıkça ücret artmaz (%d/%d)" % [i, u])
			denetle(t.kazanc == Elci.teklif(i, 0, 10, -1).kazanc, "Ün kazancı değiştirmez (%d/%d)" % [i, u])
			onceki = t.altin
		var tam: int = Elci.teklif(i, 0, 10, -1).altin
		var en: int = Elci.teklif(i, 100000, 10, -1).altin
		denetle(en == Elci.teklif(i, 200, 10, -1).altin, "İndirim 200 ünde doyar (%d)" % i)
		denetle(en >= tam * 60 / 100 and en < tam, "İndirim en fazla %%40 (%d)" % i)
		denetle(Elci.teklif(i, -50, 10, -1) == Elci.teklif(i, 0, 10, -1), "Negatif ün = 0 (%d)" % i)
	denetle(String(Elci.teklif(0, 100, 10, -1).aciklama).contains("%20"), "Açıklamada indirim")

## -100'den 100'e haftalık elçilerle sonlu sürede ve sonlu altınla ulaşılır; fazlası verilmez.
func _sonlu_kazanc() -> void:
	var iliski := -100
	var gun := 0
	var son := -1
	var ziyaret := 0
	var toplam := 0
	for adim in 1000:
		var t: Dictionary = Elci.teklif(iliski, 0, gun, son)
		if t.kazanc > 0:
			iliski += t.kazanc
			toplam += t.altin
			son = gun
			ziyaret += 1
		gun += 1
		if iliski >= 100:
			break
	denetle(iliski == 100, "100'e tam ulaşılır, aşılmaz")
	denetle(ziyaret >= 30 and ziyaret <= 45, "Dengeli ziyaret sayısı (%d)" % ziyaret)
	denetle(gun >= 7 * (ziyaret - 1), "Ziyaretler arası en az 7 gün (%d gün)" % gun)
	denetle(toplam > 0 and toplam < 10000, "Toplam ücret sonlu (%d)" % toplam)
	var t2: Dictionary = Elci.teklif(iliski, 0, gun + 365, son)
	denetle(t2.kazanc == 0 and t2.altin == 0, "100'de daha fazla kazanç yok")

func _saflik() -> void:
	var a: Dictionary = Elci.teklif(-37, 83, 41, 30)
	for n in 5:
		denetle(Elci.teklif(-37, 83, 41, 30) == a, "Deterministik")
	a.kazanc = 999
	denetle(Elci.teklif(-37, 83, 41, 30).kazanc != 999, "Dönen sözlük paylaşılmaz")
	var once: Array = Kampanya.iliski.duplicate()
	var un_once: int = Kampanya.un
	var altin_once: int = Kampanya.altin
	Elci.teklif(0, 0, 10, -1)
	denetle(Kampanya.iliski == once and Kampanya.un == un_once and Kampanya.altin == altin_once, "Kampanya durumu değişmez")
