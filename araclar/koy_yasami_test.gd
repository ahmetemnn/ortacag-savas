extends Node
## godot --headless res://araclar/koy_yasami_test.tscn
## 0.53 köy yaşamı: güven, ekin/hasat, kuraklık, baskın, onarım, nakliye, gezilebilir köy planı ve sahnesi.
const YUVA := 902054
const Koy := preload("res://kod/kampanya/koy_yasami.gd")
const Plan := preload("res://kod/sehir/koy_plani.gd")
const Sehir := preload("res://kod/sehir/sehir_plani.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	if K.kayit_var(YUVA):
		printerr("Test yuvası dolu, işlem yapılmadı.")
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 0, false)
	seed(53)
	_planlar()
	_guven()
	_hasat_ve_kuraklik()
	_baskin()
	_nakliye()
	_kayit()
	await _sahne()
	_yil()
	K.kayit_sil(YUVA)
	print("KÖY YAŞAMI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _koyler() -> Array:
	return K.yerlesimler.filter(func(y): return y["tur"] == "koy")

func _planlar() -> void:
	var bicim := {}
	for y in _koyler():
		var p: Dictionary = Plan.kur(y["ad"])
		denetle(Plan.kur(y["ad"]) == p, "deterministik: " + y["ad"])
		bicim[hash(p)] = true
		var alanlar: Array[Rect2] = []
		for b in p["binalar"] + p["tezgahlar"]:
			alanlar.append(Sehir.alan(b))
		denetle(p["binalar"].filter(func(b): return b["tur"] == "ev").size() >= 6, "%s: en az 6 ev" % y["ad"])
		var engel: Array[Rect2] = alanlar.duplicate()
		var a: Rect2 = p["agil"]
		engel.append(a)
		for i in alanlar.size():
			for j in i:
				if alanlar[i].intersects(alanlar[j]):
					denetle(false, "%s: binalar çakışıyor %s %s" % [y["ad"], alanlar[i], alanlar[j]])
			for t in p["tarlalar"]:
				if alanlar[i].intersects(t):
					denetle(false, "%s: tarlada bina" % y["ad"])
		var gor := {Vector2i(Plan.GIRIS): true}
		var kuyruk: Array[Vector2i] = [Vector2i(Plan.GIRIS)]
		while not kuyruk.is_empty():
			var c: Vector2i = kuyruk.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + d
				if absi(n.x) <= 45 and absi(n.y) <= 45 and not gor.has(n) and not engel.any(func(r): return r.grow(0.45).has_point(Vector2(n))):
					gor[n] = true
					kuyruk.append(n)
		for tur in p["kapilar"]:
			denetle(gor.has(Vector2i((p["kapilar"][tur] as Vector2).round())), "%s: %s ulaşılır" % [y["ad"], tur])
		var ag: Dictionary = Plan.sokak_agi()
		var temiz := true
		for i in ag["dugum"].size():
			for j in ag["komsu"][i]:
				var yan: Vector2 = (ag["dugum"][j] - ag["dugum"][i]).normalized().orthogonal()
				for s in 21:
					for serit in [-2.1, -1.5]:
						if engel.any(func(r): return r.grow(0.25).has_point(ag["dugum"][i].lerp(ag["dugum"][j], s / 20.0) + yan * serit)):
							temiz = false
		# Görevlilerin durduğu yer şeridin dışında
		for tur in ["muhtar", "agil", "degirmen"]:
			var b: Dictionary = p["binalar"].filter(func(x): return x["tur"] == tur)[0]
			var q: Vector2 = p["kapilar"][tur] + Vector2(-b["yon"].y, b["yon"].x) * 1.5
			if maxf(absf(q.x), absf(q.y)) < 17.5 + 2.1 + 0.6 and maxf(absf(q.x), absf(q.y)) > 14.0:
				temiz = false
		denetle(temiz, "%s: halk yolu açık" % y["ad"])
	denetle(bicim.size() > 100, "köy planları farklı: %d" % bicim.size())

func _guven() -> void:
	var y: Dictionary = _koyler()[0]
	denetle(is_equal_approx(Koy.fiyat_carpani(y), 1.0), "ilk güvende fiyat değişmez")
	var f := K.gonullu_fiyat(y, "piyade")
	var e := K.yiyecek_fiyati(y, 5)
	Koy.guven_ekle(y, 200.0)
	denetle(Koy.guven(y) == 100.0 and is_equal_approx(Koy.fiyat_carpani(y), 0.75), "tam güvende %25 indirim")
	denetle(K.gonullu_fiyat(y, "piyade") < f and K.yiyecek_fiyati(y, 5) <= e, "güven fiyata yansır")
	denetle(Koy.ek_gonullu(y) == 3, "dost köy daha çok gönüllü çıkarır")
	Koy.guven_ekle(y, -200.0)
	denetle(Koy.guven(y) == 0.0 and Koy.fiyat_carpani(y) > 1.0, "küskün köy pahalı")
	denetle(Koy.fiyat_carpani(K.yerlesim_bul("Aldrenhal")) == 1.0, "şehirde güven yok")
	Koy.guven_ekle(y, 30.0)

func _hasat_ve_kuraklik() -> void:
	var y: Dictionary = _koyler()[1]
	var k := Koy.hazirla(y)
	k["ekin"] = 0.5
	denetle(Koy.hasada_yardim(y) != "", "ham ekin biçilmez")
	k["ekin"] = 0.9
	var refah := K.refah(y)
	var gun := K.gun()
	var g := Koy.guven(y)
	K.oyuncu()["birlik"]["piyade"] = 10
	denetle(Koy.hasada_yardim(y) == "" and K.gun() == gun + 1, "hasat bir gün sürer")
	denetle(K.refah(y) > refah and Koy.guven(y) > g and float(k["ekin"]) == 0.0, "hasat refah ve güven getirir")
	denetle(Koy.hasat_engeli(y) != "", "yılda bir hasat")
	# Kuraklık yalnız yazın, bölgece ve deterministik
	var kurak := 0
	for yil in 40:
		for b in 8:
			var m: Vector2 = K.KRALLIKLAR[b]["merkez"]
			denetle(not Koy.kurak_mi(m, yil * 120 + 10) and not Koy.kurak_mi(m, yil * 120 + 100), "bahar ve kışta kuraklık yok")
			if Koy.kurak_mi(m, yil * 120 + 45):
				kurak += 1
	denetle(kurak > 50 and kurak < 130, "kuraklık oranı makul: %d/320" % kurak)
	var saat := K.saat
	for yil in 200:
		if Koy.kurak_mi(y["konum"], yil * 120 + 45):
			K.saat = (yil * 120 + 44) * 24.0 + 1.0
			break
	K.altin = 1000
	denetle(Koy.kuyu_kaz(y) == "" and K.altin == 1000 - Koy.KUYU_ALTIN and Koy.kuyu_var(y), "kuyu açılır")
	denetle(Koy.kuyu_kaz(y) != "", "yılda bir kuyu")
	# Kuyusuz kuraklık hasadı kalıcı azaltır
	var a: Dictionary = _koyler()[5]
	var c: Dictionary = _koyler()[6]
	for z in [a, c]:
		z["refah"] = 300.0
		Koy.hazirla(z)["ekin"] = 1.0
	Koy.hazirla(a)["kayip"] = 20 * Koy.KURAK_KAYIP
	Koy.hasat(a, 1.0)
	Koy.hasat(c, 1.0)
	denetle(K.refah(a) < K.refah(c) - 5.0, "kuraklık hasadı eksiltir: %.0f / %.0f" % [K.refah(a), K.refah(c)])
	K.saat = saat

func _baskin() -> void:
	var y: Dictionary = _koyler()[2]
	var k := Koy.hazirla(y)
	var guclu := {"id": 91001, "ad": "Deneme", "tur": "haydut", "krallik": -1, "konum": y["konum"], "birlik": {"piyade": 80, "okcu": 0, "suvari": 0, "atli_okcu": 0}, "kacis": 0.0}
	var zayif: Dictionary = guclu.duplicate(true)
	zayif["birlik"]["piyade"] = 3
	k["suru"] = 20
	denetle(not Koy.baskin(y, guclu) and float(k["hasar"]) >= 20.0 and int(k["suru"]) == 13, "güçlü çete zarar verir")
	var hasar := float(k["hasar"])
	denetle(Koy.baskin(y, zayif) and float(k["hasar"]) == hasar, "zayıf çete püskürtülür")
	var s := Koy.savunma(y)
	Koy.guven_ekle(y, 60.0)
	denetle(Koy.savunma(y) > s * 1.4, "dost köy daha iyi savunur")
	Koy.guven_ekle(y, -60.0)
	K.altin = 500
	denetle(Koy.onar(y, false) == "" and K.altin == 500 - Koy.ONARIM_ALTIN and float(k["hasar"]) < hasar, "altınla onarım")
	k["hasar"] = 30.0
	K.yuk(K.oyuncu())["kereste"] = Koy.ONARIM_KERESTE
	denetle(Koy.onar(y, true) == "" and not K.yuk(K.oyuncu()).has("kereste"), "keresteyle onarım")
	denetle(Koy.onar(y, true) != "", "hasarsız köy onarılmaz")
	# Çeteyi yenmek yakındaki köylerin güvenini artırır
	var g := Koy.guven(y)
	K.oyuncu_yendi(guclu)
	denetle(is_equal_approx(Koy.guven(y), g + 6.0), "çeteyi yenen oyuncuya güven artar")

func _nakliye() -> void:
	var y: Dictionary = _koyler()[3]
	var o: Dictionary = K.oyuncu()
	o["yuk"] = {}
	o["birlik"]["piyade"] = 20
	K.altin = 2000
	denetle(Koy.nakliye_al(y) == "", "yük alınır")
	var g: Dictionary = K.gorev("nakliye")
	denetle(K.altin == 2000 - int(g["guvence"]) and int(g["guvence"]) > 0, "güvence alınır")
	denetle(int(o["yuk"].get(g["mal"], 0)) == Koy.NAKLIYE_ADET, "mal yüke girer")
	denetle(Koy.nakliye_al(_koyler()[4]) != "", "aynı anda tek nakliye")
	denetle(Koy.nakliye_teslim(K.yerlesimler.filter(func(z): return z["tur"] == "sehir" and z["ad"] != g["hedef"])[0]) != "", "yanlış şehirde teslim yok")
	var guven := Koy.guven(y)
	var altin := K.altin
	denetle(Koy.nakliye_teslim(K.yerlesim_bul(g["hedef"])) == "" and K.altin == altin + int(g["ucret"]) + int(g["guvence"]) and o["yuk"].is_empty() and Koy.guven(y) > guven, "teslim ödenir")
	denetle(K.gorev("nakliye").is_empty(), "görev kapanır")
	# Satıp kaçan tazminat öder
	denetle(Koy.nakliye_al(y) != "", "aynı köy hemen yeni yük vermez")
	Koy.hazirla(y)["nakliye_gun"] = -100
	denetle(Koy.nakliye_al(y) == "", "yeni yük")
	denetle(K.gorevler.filter(func(x): return x["tur"] == "nakliye").size() == 1, "biten nakliyeler birikmez")
	g = K.gorev("nakliye")
	o["yuk"] = {}
	altin = K.altin
	var saat := K.saat
	K.saat = (int(g["bitis"]) + 1) * 24.0
	Koy._nakliye_gunu()
	K.saat = saat
	denetle(g["durum"] == "basarisiz" and K.altin <= altin - Koy.NAKLIYE_ADET * int(K.MALLAR[g["mal"]][1]), "satılan yükün bedeli ödenir")
	denetle(Koy.guven(y) < guven, "güven düşer")

func _kayit() -> void:
	var y: Dictionary = _koyler()[2]
	Koy.hazirla(y)["guven"] = 71.0
	var ad: String = y["ad"]
	denetle(K.kaydet() and K.yukle(YUVA) and Koy.guven(K.yerlesim_bul(ad)) == 71.0, "köy durumu kayıtta")
	# Eski kayıt: alan yok, gün işler
	for z in K.yerlesimler:
		z.erase("koy")
	K.saat_ekle(24.0)
	denetle(_koyler().all(func(z): return z["koy"]["guven"] > 25.0), "eski kayıtta köy durumu kurulur")

func _sahne() -> void:
	var y: Dictionary = _koyler()[0]
	var k := Koy.hazirla(y)
	k["hasar"] = 60.0
	k["ekin"] = 0.8
	k["hasat_yil"] = -1
	denetle(SehirSahnesi.engel(y) == "", "dost köy gezilir")
	K.statu = "haydut"
	denetle(SehirSahnesi.engel(y) != "", "haydut köye giremez")
	K.statu = "bagimsiz"
	SehirSahnesi.hedef_sehir = y["ad"]
	var s: SehirSahnesi = load("res://sahneler/sehir.tscn").instantiate()
	add_child(s)
	for i in 5:
		await get_tree().physics_frame
	denetle(s.plan["koy"] and s.plan["binalar"].any(func(b): return b.get("harap", false)), "yanmış evler görünür")
	denetle(s.find_child("Ekin", true, false) != null and s.find_child("Suru", true, false) != null, "ekin ve sürü çizilir")
	for tur in s.plan["kapilar"]:
		s._isinla(tur)
		s._yakini_bul()
		denetle(s._mekan == tur, "%s etkileşimi: %s" % [tur, s._mekan])
		s.etkiles()
		denetle(s.arayuz.pencere_acik(), "%s penceresi" % tur)
		s.arayuz._pencere_kapat()
	# Hasat ve onarım sahnede görünür
	K.oyuncu()["birlik"]["piyade"] = 20
	K.altin = 5000
	K.yiyecek = 500.0
	k["ekin"] = 0.95
	var yanik: int = s.plan["binalar"].filter(func(b): return b.get("harap", false)).size()
	s._sonuc("muhtar", Koy.onar.bind(y, false), "")
	denetle(s.plan["binalar"].filter(func(b): return b.get("harap", false)).size() < yanik, "onarım görünür")
	s._hasat()
	await get_tree().process_frame
	denetle(s.find_child("Ekin", true, false) == null, "biçilen tarla boşalır")
	s.arayuz._pencere_kapat()
	s.oyuncu.position = Vector3(0, 0.05, 40)
	s._girdi = Vector2(0, 1)
	for i in 150:
		await get_tree().physics_frame
	denetle(s.oyuncu.position.z < Plan.YARI + 1.0, "köy sınırı aşılmaz")
	s._girdi = Vector2.ZERO
	s.free()

## Bir yıl: refah çökmez, baskınlar olur ama köyler ayakta kalır.
func _yil() -> void:
	K.yeni_oyun("tuccar", 0, false)
	seed(7)
	var ilk := 0.0
	for y in _koyler():
		ilk += K.refah(y)
	var t := Time.get_ticks_usec()
	var baskin := 0
	var hasat := {}
	var en_hasar := 0.0
	for g in 120:
		K.yiyecek = 500.0
		K.altin = 5000
		K.saat_ekle(24.0)
		for y in _koyler():
			if int(y["koy"]["baskin"]) == K.gun():
				baskin += 1
			if int(y["koy"]["hasat_yil"]) == 0:
				hasat[y["ad"]] = true
			en_hasar = maxf(en_hasar, float(y["koy"]["hasar"]))
	var son := 0.0
	for y in _koyler():
		son += K.refah(y)
	var n := _koyler().size()
	print("  yıl: refah ort %.0f → %.0f, baskın %d, hasat %d/%d, en çok hasar %.0f, gün başına %.1f ms" % [ilk / n, son / n, baskin, hasat.size(), n, en_hasar, (Time.get_ticks_usec() - t) / 120000.0])
	denetle(hasat.size() == n, "her köy yılda bir hasat kaldırır")
	denetle(son > ilk * 0.7 and son < ilk * 1.6, "köy refahı dengede")
