extends Node
## godot --headless res://araclar/binek_dengesi_test.tscn
## Binek dengesi: on benzersiz tür, alan sınırları, referans değerler, rol farkları,
## geçersiz kimlik ve çağrılar arası yalıtım.
const BD := preload("res://kod/dovus/binek_dengesi.gd")
const ALANLAR := ["ad", "hiz", "ivme", "donus", "can", "zirh", "dayaniklilik", "camur", "yokus"]
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _p(k: String) -> Dictionary:
	return BD.profil(k)

func _ready() -> void:
	_kimlikler()
	_sinirlar()
	_referans()
	_roller()
	_gecersiz()
	_yalitim()
	print("BINEK_DENGESI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kimlikler() -> void:
	denetle(BD.KIMLIKLER.size() == 10, "On kimlik")
	var goruldu := {}
	var adlar := {}
	for k in BD.KIMLIKLER:
		denetle(not goruldu.has(k), "Kimlik benzersiz %s" % k)
		goruldu[k] = true
		var p := _p(k)
		denetle(not p.is_empty(), "Profil var %s" % k)
		denetle(p.size() == ALANLAR.size(), "Alan sayısı %s" % k)
		for a in ALANLAR:
			denetle(p.has(a), "Alan %s.%s" % [k, a])
		adlar[p.get("ad", "")] = true
	denetle(adlar.size() == 10, "Adlar benzersiz")

func _sinirlar() -> void:
	for k in BD.KIMLIKLER:
		var p := _p(k)
		denetle(p.ad is String and not String(p.ad).is_empty(), "Ad %s" % k)
		for a in ["hiz", "ivme", "donus", "can", "dayaniklilik"]:
			denetle(p[a] is float and is_finite(p[a]) and p[a] > 0.0, "Pozitif %s.%s" % [k, a])
		denetle(p.zirh >= 0.0 and p.zirh <= 0.6, "Zırh 0..0.6 %s" % k)
		denetle(p.camur >= 0.0 and p.camur <= 1.0, "Çamur 0..1 %s" % k)
		denetle(p.yokus >= 0.0 and p.yokus <= 1.0, "Yokuş 0..1 %s" % k)
		denetle(p.hiz >= 5.0 and p.hiz <= 13.0, "Makul hız %s" % k)
		denetle(p.ivme >= 2.0 and p.ivme <= 8.0, "Makul ivme %s" % k)
		denetle(p.donus >= 1.0 and p.donus <= 4.0, "Makul dönüş %s" % k)

func _referans() -> void:
	var p := _p("hafif_savas_ati")
	denetle(is_equal_approx(p.hiz, 9.5), "Referans hız 9.5")
	denetle(is_equal_approx(p.ivme, 5.0), "Referans ivme 5")
	denetle(is_equal_approx(p.donus, 2.4), "Referans dönüş 2.4")
	denetle(is_equal_approx(p.can, 170.0), "Referans can 170")

func _en(alan: String, buyuk: bool) -> String:
	var en := ""
	var deger := -INF if buyuk else INF
	for k in BD.KIMLIKLER:
		var v: float = _p(k)[alan]
		if (buyuk and v > deger) or (not buyuk and v < deger):
			deger = v
			en = k
	return en

func _roller() -> void:
	denetle(_en("hiz", true) == "hizli_at", "En hızlı: hızlı at")
	denetle(_en("hiz", false) == "yuk_ati", "En yavaş: yük atı")
	denetle(_en("zirh", true) == "agir_savas_ati", "En zırhlı: ağır savaş atı")
	denetle(_en("can", true) == "agir_savas_ati", "En çok can: ağır savaş atı")
	denetle(_en("dayaniklilik", true) == "dayanikli_at", "En dayanıklı: dayanıklı at")
	denetle(_en("dayaniklilik", false) == "hizli_at", "En az dayanıklı: hızlı at")
	denetle(_en("yokus", true) == "dag_ati", "Yokuşta en iyi: dağ atı")
	denetle(_en("donus", true) == "dag_ati", "En çevik dönüş: dağ atı")
	denetle(_en("camur", true) == "bozkir_ati", "Çamurda en iyi: bozkır atı")
	denetle(_en("camur", false) == "agir_savas_ati", "Çamurda en kötü: ağır savaş atı")
	denetle(_en("ivme", true) == "hizli_at", "En hızlı ivme: hızlı at")
	# Hız ile zırh/can arasında değiş tokuş.
	denetle(_p("hizli_at").hiz > _p("hafif_savas_ati").hiz and _p("hizli_at").can < _p("hafif_savas_ati").can, "Hızlı at kırılgan")
	denetle(_p("agir_savas_ati").hiz < _p("hafif_savas_ati").hiz and _p("agir_savas_ati").zirh > _p("hafif_savas_ati").zirh, "Ağır at yavaş ama zırhlı")
	denetle(_p("bozkir_ati").donus > _p("hafif_savas_ati").donus, "Bozkır atı daha çevik")
	denetle(_p("col_ati").dayaniklilik > _p("av_ati").dayaniklilik, "Çöl atı av atından dayanıklı")
	denetle(_p("muhafiz_ati").zirh > _p("hafif_savas_ati").zirh, "Muhafız zırhı hafifinkinden fazla")
	# Her tür farklı bir değer kümesi taşır.
	var imzalar := {}
	for k in BD.KIMLIKLER:
		var p := _p(k)
		imzalar["%s|%s|%s|%s" % [p.hiz, p.ivme, p.donus, p.can]] = true
	denetle(imzalar.size() == 10, "Değer kümeleri benzersiz")

func _gecersiz() -> void:
	for k in ["", "at", "YUK_ATI", "yuk_ati ", "hafif savas ati", "ejderha", "null", "Yuk_Ati"]:
		var p := _p(k)
		denetle(p is Dictionary and p.is_empty(), "Bilinmeyen kimlik boş: '%s'" % k)

func _yalitim() -> void:
	for k in BD.KIMLIKLER:
		var a := _p(k)
		var asil_hiz: float = a.hiz
		a.hiz = 999.0
		a["ek"] = 1
		a.erase("can")
		var b := _p(k)
		denetle(is_equal_approx(b.hiz, asil_hiz), "Yalıtım hız %s" % k)
		denetle(b.has("can") and not b.has("ek"), "Yalıtım alan %s" % k)
	var x := _p("av_ati")
	var y := _p("av_ati")
	denetle(x == y, "Eşit içerik")
	x.ad = "değişti"
	denetle(y.ad == "Av Atı", "Ayrı örnek")
	# Boş sözlük de her seferinde yeni.
	var e1 := _p("yok")
	e1["z"] = 1
	denetle(_p("yok").is_empty(), "Boş sözlük yalıtımı")
