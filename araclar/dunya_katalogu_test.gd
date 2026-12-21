extends Node
## godot --headless res://araclar/dunya_katalogu_test.tscn
## OC-0043: katalog adlarının gerçek Kampanya sabitleriyle benzersizliği, adetleri ve konum seçici.
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_adlar()
	_lordlar()
	_bagimsiz()
	_konum()
	print("dunya_katalogu_test: %d denetim, %d hata" % [sayac, hata])
	get_tree().quit(1 if hata > 0 else 0)

func _adlar() -> void:
	var gorulen := {}
	for ad in Kampanya.YER_ADLARI.reduce(func(a, b): return a + b, []):
		gorulen[String(ad).to_lower()] = true
	for ad in DunyaKatalogu.bagimsiz_adlari():
		gorulen[ad.to_lower()] = true
	var mevcut_toplam := gorulen.size()
	denetle(mevcut_toplam == 77 + 12 or mevcut_toplam > 70, "mevcut ad havuzu okundu")
	var eklenen := 0
	for k in Kampanya.KRALLIKLAR.size():
		var mevcut: Array = Kampanya.YER_ADLARI[k]
		# Mevcut dizilimle aynı tür dağılımı (kampanya.gd _yerlesimleri_kur)
		var turler := ["sehir", "kale", "koy", "sehir", "koy", "kale", "koy", "koy", "sehir", "koy", "koy"]
		var say := {"sehir": 0, "kale": 0, "koy": 0}
		for i in mevcut.size():
			say[turler[i]] += 1
		for tur in ["sehir", "kale", "koy"]:
			var yeni := DunyaKatalogu.yer_adlari(k, tur)
			var hedef: int = {"sehir": DunyaKatalogu.SEHIR_HEDEF, "kale": DunyaKatalogu.KALE_HEDEF, "koy": DunyaKatalogu.KOY_HEDEF}[tur]
			denetle(say[tur] + yeni.size() >= hedef, "krallık %d %s: %d + %d >= %d" % [k, tur, say[tur], yeni.size(), hedef])
			for ad in yeni:
				eklenen += 1
				var anahtar := ad.to_lower()
				denetle(ad.strip_edges() == ad and ad != "", "ad temiz: " + ad)
				denetle(not gorulen.has(anahtar), "global benzersiz: " + ad)
				gorulen[anahtar] = true
	denetle(eklenen == 8 * (2 + 4 + 12), "ek yer adedi 144, bulunan %d" % eklenen)
	denetle(DunyaKatalogu.yer_adlari(-1, "koy").is_empty(), "negatif krallık boş")
	denetle(DunyaKatalogu.yer_adlari(8, "koy").is_empty(), "sınır dışı krallık boş")
	denetle(DunyaKatalogu.yer_adlari(0, "ejder").is_empty(), "geçersiz tür boş")
	denetle(DunyaKatalogu.yer_adlari(0, "") .is_empty(), "boş tür boş")
	var a1 := DunyaKatalogu.yer_adlari(3, "kale")
	a1.append("x")
	denetle(DunyaKatalogu.yer_adlari(3, "kale").size() == 4, "dönen dizi sabit veriyi değiştirmez")
	denetle(DunyaKatalogu.yer_adlari(5, "koy") == DunyaKatalogu.yer_adlari(5, "koy"), "yer adları deterministik")

func _lordlar() -> void:
	var gorulen := {}
	for l in Kampanya.LORDLAR:
		for ad in l:
			gorulen[String(ad).to_lower()] = true
	for k in Kampanya.KRALLIKLAR.size():
		var yeni := DunyaKatalogu.lord_adlari(k)
		denetle(yeni.size() == 10, "krallık %d: 10 yeni lord" % k)
		denetle(Kampanya.LORDLAR[k].size() + yeni.size() == DunyaKatalogu.LORD_HEDEF, "krallık %d: 3 + 10 = 13" % k)
		denetle(Kampanya.LORDLAR[k].size() == 3, "mevcut üç lord / indeks korunur: %d" % k)
		for ad in yeni:
			denetle(not gorulen.has(ad.to_lower()), "lord adı benzersiz: " + ad)
			gorulen[ad.to_lower()] = true
	denetle(DunyaKatalogu.lord_adlari(-1).is_empty() and DunyaKatalogu.lord_adlari(8).is_empty(), "geçersiz lord krallığı boş")
	# Lord adları yer adlarıyla da çakışmasın
	var yerler := {}
	for k in Kampanya.KRALLIKLAR.size():
		for ad in Kampanya.YER_ADLARI[k]:
			yerler[String(ad).to_lower()] = true
		for tur in ["sehir", "kale", "koy"]:
			for ad in DunyaKatalogu.yer_adlari(k, tur):
				yerler[ad.to_lower()] = true
	for k in Kampanya.KRALLIKLAR.size():
		for ad in DunyaKatalogu.lord_adlari(k):
			denetle(not yerler.has(ad.to_lower()), "lord adı yer adı değil: " + ad)

func _bagimsiz() -> void:
	var b := DunyaKatalogu.bagimsiz_adlari()
	denetle(b.size() == DunyaKatalogu.BAGIMSIZ_HEDEF, "12 bağımsız ad")
	var tekil := {}
	var diger := {}
	for k in Kampanya.KRALLIKLAR.size():
		for ad in Kampanya.YER_ADLARI[k]:
			diger[String(ad).to_lower()] = true
		for tur in ["sehir", "kale", "koy"]:
			for ad in DunyaKatalogu.yer_adlari(k, tur):
				diger[ad.to_lower()] = true
	for ad in b:
		denetle(not tekil.has(ad.to_lower()), "bağımsız tekrar yok: " + ad)
		denetle(not diger.has(ad.to_lower()), "bağımsız havuz ayrı: " + ad)
		tekil[ad.to_lower()] = true

func _gecerli_mi(s: Array[Vector2], mevcut: Array[Vector2], d: float) -> bool:
	for i in s.size():
		for m in mevcut:
			if s[i].distance_to(m) < d:
				return false
		for j in i:
			if s[i].distance_to(s[j]) < d:
				return false
	return true

func _konum() -> void:
	var merkez := Vector2(10, 10)
	var adaylar: Array[Vector2] = []
	for x in range(-40, 41, 5):
		for y in range(-40, 41, 5):
			adaylar.append(Vector2(x, y))
	var mevcut: Array[Vector2] = [Vector2(12, 8), Vector2(-30, 30)]
	var kopya := adaylar.duplicate()
	var s1 := DunyaKatalogu.konum_sec(adaylar, mevcut, merkez, 16.0)
	var s2 := DunyaKatalogu.konum_sec(adaylar, mevcut, merkez, 16.0)
	denetle(s1 == s2 and not s1.is_empty(), "deterministik ve boş değil: %d" % s1.size())
	denetle(adaylar == kopya and mevcut.size() == 2, "girdiler değişmedi")
	denetle(_gecerli_mi(s1, mevcut, 16.0), "mesafe >= 16 (birbirine ve mevcutlara)")
	var ters := adaylar.duplicate()
	ters.reverse()
	denetle(DunyaKatalogu.konum_sec(ters, mevcut, merkez, 16.0) == s1, "aday sırasından bağımsız")
	denetle(s1[0].distance_to(merkez) <= s1[s1.size() - 1].distance_to(merkez), "merkeze yakından uzağa sıralı")
	# Eksik aday: istenen adetten az döner, çökmez
	var az: Array[Vector2] = [Vector2(0, 0), Vector2(1, 1), Vector2(2, 2)]
	denetle(DunyaKatalogu.konum_sec(az, [], merkez, 16.0).size() == 1, "yakın adaylardan yalnız biri")
	denetle(DunyaKatalogu.konum_sec(az, [], merkez, 0.0).size() == 3, "min_mesafe 0: hepsi")
	# Mevcutla çakışan aday elenir
	var tek: Array[Vector2] = [Vector2(12, 8)]
	denetle(DunyaKatalogu.konum_sec(tek, mevcut, merkez, 1.0).is_empty(), "mevcut üstündeki aday elenir")
	# Güvenli girdiler
	var bos: Array[Vector2] = []
	denetle(DunyaKatalogu.konum_sec(bos, mevcut, merkez, 5.0).is_empty(), "boş aday güvenli")
	denetle(DunyaKatalogu.konum_sec(adaylar, bos, merkez, 5.0).size() > 0, "boş mevcut güvenli")
	denetle(DunyaKatalogu.konum_sec(adaylar, mevcut, merkez, -1.0).is_empty(), "negatif mesafe boş")
	denetle(DunyaKatalogu.konum_sec(adaylar, mevcut, merkez, NAN).is_empty(), "NaN mesafe boş")
	denetle(DunyaKatalogu.konum_sec(adaylar, mevcut, merkez, INF).is_empty(), "sonsuz mesafe boş")
	denetle(DunyaKatalogu.konum_sec(adaylar, mevcut, Vector2(NAN, 0), 5.0).is_empty(), "geçersiz merkez boş")
	var kirli: Array[Vector2] = [Vector2(NAN, 1), Vector2(INF, 0), Vector2(50, 50), Vector2(50, 50)]
	var ks := DunyaKatalogu.konum_sec(kirli, [Vector2(NAN, NAN)], merkez, 5.0)
	denetle(ks.size() == 1 and ks[0] == Vector2(50, 50), "geçersiz ve yinelenen adaylar elenir")
