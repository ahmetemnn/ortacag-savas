extends Node
## 0.58 yoldaşlar: veri, görev etkileri, sadakat, öykü, kayıt ve arayüz.
const YUVA := 902060
var K := Kampanya
var Y := Kampanya.Yoldas
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 0, false)
	_veri()
	_etki()
	_sadakat()
	_oyku()
	_katilma()
	_tekrar()
	_kayit()
	_arayuz()
	K.kayit_sil(YUVA)
	print("YOLDAŞ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _veri() -> void:
	denetle(Y.KISILER.size() == 25 and Y.Oykuler.LISTE.size() == 25, "25 yoldaş")
	var g := {}
	for ad in Y.KISILER:
		var k: Array = Y.KISILER[ad]
		g[k[1]] = int(g.get(k[1], 0)) + 1
		denetle(Y.GOREVLER.has(k[1]) and Y.OLAY_ADI.has(k[2]) and Y.OLAY_ADI.has(k[3]) and k[2] != k[3], "kişi alanları: " + ad)
		var o: Dictionary = Y.Oykuler.LISTE.get(ad, {})
		denetle(o.has_all(["tarif", "teklif", "yemin", "veda", "bolumler"]) and o["bolumler"].size() == 2, "öyküsü tam: " + ad)
		for b in o["bolumler"]:
			denetle(b["secenekler"].size() >= 2 and b["secenekler"].any(func(s): return int(s["etki"].get("altin", 0)) >= 0), "bedelsiz çıkış: %s" % b["baslik"])
			for s in b["secenekler"]:
				for a in s["etki"]:
					if not a in ["altin", "moral", "un", "iliski", "guven", "saat", "yiyecek", "can"]:
						denetle(false, "bilinmeyen etki: " + a)
	denetle(g.size() == 10 and g.values().all(func(n): return n >= 2), "her görevin en az iki ustası: %s" % str(g))

func _kisi(ad: String, g := "") -> Dictionary:
	var x := Y.yeni(ad, 1.0)
	x["yemin"] = true
	K.yoldaslar.append(x)
	if g != "":
		Y.ata(x, g)
	return x

func _etki() -> void:
	K.yoldaslar = []
	var o := K.oyuncu()
	o["birlik"] = {"piyade": 20, "okcu": 20, "suvari": 10, "atli_okcu": 5}
	K.kademe_esitle(o)
	K.moral = 60.0
	denetle(Y.etki("maresal") == 0.0, "yoldaşsız etki yok")
	var g := K.guc(o)
	_kisi("Doruk Taşyürek", "kaptan")
	var g1 := K.guc(o)
	denetle(g1 > g and g1 < g * 1.13, "kaptan piyadeyi güçlendirir")
	_kisi("Teoman Yayan", "okcu")
	_kisi("Asena Kurtgözü", "suvari")
	denetle(K.guc(o) > g * 1.09 and K.guc(o) < g * 1.13, "üç dal birlikte %.2f" % (K.guc(o) / g))
	var s := K.ordu_siniri()
	_kisi("Arven Kılıçdeler", "maresal")
	denetle(K.ordu_siniri() == s + 12, "mareşal ordu sınırı")
	var gg := K.Kesif.gorus()
	_kisi("Selin Ayaz", "izci")
	denetle(is_equal_approx(K.Kesif.gorus(), gg * 1.3), "izci görüşü")
	var y := K.gunluk_yemek()
	_kisi("Rauf Kervancı", "levazim")
	denetle(is_equal_approx(K.gunluk_yemek(), y * 0.8), "levazımcı gideri azaltır")
	_kisi("Bastian Kara", "muhendis")
	denetle(is_equal_approx(K.sur_carpani(), 1.42), "mühendis suru zayıflatır")
	var i := K.Sifa.iyilesme_hizi(false)
	_kisi("Nehir Sessiz", "hekim")
	denetle(K.Sifa.iyilesme_hizi(false) > i and K.Sifa.hekim_var() and K.Sifa.bakim() == 2, "hekim yoldaş yaralıya bakar")
	var koy: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == "sehir")[0]
	koy["sahip"] = "Sen"
	var gel := K.gunluk_gelir()
	_kisi("Corvin Gri", "hazinedar")
	denetle(K.gunluk_gelir() == roundi(gel * 1.15), "hazinedar geliri artırır")
	koy["sahip"] = ""
	var kat := K.Sifa.katilim_orani(2)
	_kisi("Defne Aksöz", "elci")
	denetle(K.Sifa.katilim_orani(2) > kat, "elçi ikna eder")
	# Bir görev bir kişi; yanlış iş yarım verir
	Y.ata(Y.bul("Defne Aksöz"), "kaptan")
	denetle(Y.bul("Doruk Taşyürek")["gorev"] == "" and Y.gorevde("kaptan")["ad"] == "Defne Aksöz" and Y.gorevde("elci").is_empty(), "görev el değiştirir")
	denetle(is_equal_approx(Y.etki("kaptan"), 6.0), "yatkın olmayan yarım verir")
	var d: Dictionary = K.ordular.filter(func(q): return q["tur"] == "lord")[0]
	denetle(float(K.savas_kurulumu(d)["m_dal"]["okcu"]) > 0.05, "savaşa dal becerisi gider")

func _sadakat() -> void:
	K.yoldaslar = []
	var a := Y.yeni("Elif Gökbörü", 0.6)
	var b := Y.yeni("Berk Tuzcu", 0.6)
	var c := Y.yeni("Kardeşin", 0.6)
	K.yoldaslar = [a, b, c]
	Y.oldu("merhamet")
	denetle(is_equal_approx(a["sadakat"], 53.0) and b["sadakat"] == 46.0 and c["sadakat"] == 50.0, "aynı iş herkesi başka etkiler")
	Y.oldu("yenilgi")
	denetle(c["sadakat"] == 47.0, "yenilgi herkesi sarsar")
	var v := Y.verim(a, "izci")
	a["sadakat"] = 95.0
	Y.gunluk()
	denetle(a["yemin"] and Y.verim(a, "izci") > v, "sadık yoldaş yemin eder ve daha iyi çalışır")
	a["sadakat"] = 0.0
	b["sadakat"] = 5.0
	Y.gunluk()
	denetle(K.yoldaslar.has(a) and not K.yoldaslar.has(b), "kırılan gider, yeminli kalır")
	# Olaysız bir yıl kimseyi kaçırmaz
	for i in 360:
		Y.gunluk()
	denetle(K.yoldaslar.has(c) and float(c["sadakat"]) > 20.0, "olaysız yılda gitmez: %.0f" % c["sadakat"])

func _oyku() -> void:
	var uygulanan := 0
	for ad in Y.KISILER:
		K.yoldaslar = [Y.yeni(ad, 0.6)]
		var x: Dictionary = K.yoldaslar[0]
		for b in 2:
			K.altin = 3000
			K.saat += 24.0 * 20
			K._son_gun = K.gun()
			x["sadakat"] = 70.0
			var sira := Y.oyku_sirasi()
			if sira.is_empty() or int(x["bolum"]) != b:
				denetle(false, "öykü sırası: %s %d %s %d %d" % [ad, b, str(x), K.gun(), int(K.Kesif.durum().get("oyku_gun", -10))])
				break
			uygulanan += 1 if Y.oyku_sec(x, (uygulanan + b) % sira["bolum"]["secenekler"].size()) != "" else 0
			denetle(Y.oyku_sirasi().is_empty(), "öyküler üst üste gelmez")
		denetle(int(x["bolum"]) == 2 and float(x["beceri"]) > 0.7, "iki bölüm biter: " + ad)
	denetle(uygulanan == 50, "elli bölüm uygulanır: %d" % uygulanan)
	K.yoldaslar = [Y.yeni("Kardeşin", 0.6)]
	K.saat += 24.0 * 40
	denetle(Y.oyku_sirasi().is_empty(), "listede olmayan yoldaşın öyküsü yok")

func _katilma() -> void:
	K.yoldaslar = []
	K.altin = 5000
	K.un = 0
	var s: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == "sehir")[0]
	for ad in ["Mira Ok-gözü", "Ivo Usta", "Berk Tuzcu", "Selin Ayaz"]:
		s["yoldas"] = ad
		denetle(K.yoldas_al(s) == "", "katılır: " + ad)
	s["yoldas"] = "Lysa Dikendil"
	denetle(K.yoldas_al(s) != "" and K.altin == 5000 - Y.fiyat("Mira Ok-gözü") - Y.fiyat("Ivo Usta") - Y.fiyat("Berk Tuzcu") - Y.fiyat("Selin Ayaz"), "ünsüz komutana dört yoldaş")
	K.un = 60
	denetle(K.yoldas_al(s) == "", "ün sınırı yükseltir")

func _tekrar() -> void:
	# Aynı kişi iki kez tutulamaz; ayrılan kaldığı yerden ve soğuk döner
	K.yoldaslar = []
	K.altin = 9000
	K.un = 600
	var s: Array = K.yerlesimler.filter(func(q): return q["tur"] == "sehir")
	s[0]["yoldas"] = "Ulric Ağır"
	s[1]["yoldas"] = "Ulric Ağır"
	denetle(K.yoldas_al(s[0]) == "" and K.yoldas_al(s[1]) != "" and K.yoldaslar.size() == 1, "aynı kişi iki şehirden tutulamaz")
	var gorulen := {}
	for y in s:
		y.erase("yoldas")
	for y in s:
		K.yoldas_hazirla(y)
		if y["yoldas"] != "":
			denetle(not gorulen.has(y["yoldas"]) and y["yoldas"] != "Ulric Ağır", "tavernalarda tekrar yok")
			gorulen[y["yoldas"]] = true
	var x: Dictionary = K.yoldaslar[0]
	x["bolum"] = 2
	Y.ayril(x)
	denetle(Y.yeni_ayrildi("Ulric Ağır"), "ayrılan hemen dönmez")
	var y2 := Y.yeni("Ulric Ağır", 0.5)
	denetle(int(y2["bolum"]) == 2 and float(y2["sadakat"]) == 35.0, "dönenin öyküsü başa sarmaz")
	Y.ata(y2, "muhendis")
	denetle(Y.ata_engeli(y2) != "", "görev her gün değişmez")
	var b := Y.yeni("Berk Tuzcu", 0.6)
	K.yoldaslar = [b]
	for i in 60:
		Y.oldu("kazanc", 0.2)
	denetle(float(b["sadakat"]) < 85.0, "küçük kârlar hemen yemin ettirmez: %.0f" % b["sadakat"])

func _kayit() -> void:
	K.yoldaslar = [Y.yeni("Mira Ok-gözü", 0.6)]
	Y.ata(K.yoldaslar[0], "okcu")
	K.yoldaslar[0]["bolum"] = 1
	denetle(K.kaydet() and K.yukle(YUVA) and Y.gorevde("okcu")["bolum"] == 1, "kayda geçer")
	K.yoldaslar = [{"ad": "Kaan Atabey", "beceri": 0.55}, {"ad": "X", "beceri": "y", "gorev": "kral", "sadakat": 900}, 5]
	denetle(K.kaydet() and K.yukle(YUVA) and K.yoldaslar.size() == 2 and float(K.yoldaslar[0]["sadakat"]) == 50.0 and K.yoldaslar[1]["gorev"] == "", "eski ve bozuk kayıt tamamlanır")
	K.saat_ekle(24.0 * 3)

func _arayuz() -> void:
	K.yoldaslar = [Y.yeni("Mira Ok-gözü", 0.6), Y.yeni("Kardeşin", 0.5)]
	var e := HaritaArayuz.new()
	add_child(e)
	var bas := func(ad: String) -> bool:
		for b in e._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with(ad) and not b.disabled:
				b.pressed.emit()
				return true
		return false
	e._lordlar_penceresi()
	denetle(bas.call("Görev ve sadakat") and bas.call("Görev ver") and bas.call("Ver") and K.yoldaslar[0]["gorev"] == "maresal", "görev düğmeleri")
	Klan.ac(e, "uyeler")
	denetle(e.pencere_acik(), "klan sayfası")
	var x: Dictionary = K.yoldaslar[0]
	HaritaSahne.KesifArayuz.yoldas_ac(e, {"yoldas": x, "bolum": Y.Oykuler.LISTE[x["ad"]]["bolumler"][0]})
	denetle(e._pencere.find_children("*", "Button", true, false).size() >= 2, "öykü penceresi")
	e._yoldas_sayfasi(K.yoldaslar[1], e._pencere_kapat)
	denetle(bas.call("Yol ver") and bas.call("Yol ver") and K.yoldaslar.size() == 1, "yol verme onaylı")
	e.free()
