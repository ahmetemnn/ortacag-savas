extends Node
## 0.65: tahtın kuruluşu, yönetim biçimleri, kanunlar, taç, meşruiyet, başkent, seçim, kayıt.
const YUVA := 902065
const T := preload("res://kod/kampanya/yonetim.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("lord", 0, false)
	seed(65)
	K.savaslar.clear()
	var s: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir")
	var y: Dictionary = s[0]
	denetle(T.etki("vergi") == 0.0 and not T.kral() and T.kur("Deneme", y.ad, "feodal") != "", "kral değilken taht yok")
	K.krallik_kur("Hisar")
	for q in [s[0], s[1]]:
		q.sahip = "Sen"
		q.krallik = K.OYUNCU_K
		q.refah = 4000.0
		q.garnizon = {"piyade": 20, "okcu": 12, "suvari": 0, "atli_okcu": 0}
	_notr(y)
	_tablo()
	_kurulus(y, s[1])
	_kanunlar()
	_tac(y)
	_mesruiyet()
	_secim()
	_baskent(y, s[1])
	_kayit()
	_pencere()
	_dusus()
	await _dokunus()
	K.kayit_sil(YUVA)
	print("TAHT · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _notr(y: Dictionary) -> void:
	var g: int = K.gunluk_gelir()
	var m: int = K.gunluk_maas()
	var o: int = K.ordu_siniri()
	T.durum()
	for ad in ["vergi", "maas", "ordu", "moral", "destek", "halk", "ikna", "lord_asker"]:
		denetle(T.etki(ad) == 0.0, "kurulmamış taht nötr: " + ad)
	denetle(K.gunluk_gelir() == g and K.gunluk_maas() == m and K.ordu_siniri() == o and K.garnizon_siniri(y) == 32, "eski krallığın sayıları aynı")

func _tablo() -> void:
	for b in T.BICIMLER:
		denetle(T.BICIMLER[b].etki.size() >= 3 and not "%" + "+d" in T.etki_yazisi(T.BICIMLER[b].etki), "biçim " + b)
	for ad in T.KANUNLAR:
		var k: Array = T.KANUNLAR[ad][1]
		denetle(k.size() == 3 and k[1][1].is_empty(), "orta kademe nötr " + ad)
		for i in [0, 2]:
			var arti := false
			var eksi := false
			for e in k[i][1]:
				var iyi: bool = (k[i][1][e] > 0) != (e == "maas")
				arti = arti or iyi
				eksi = eksi or not iyi
			denetle(arti and eksi, "her kanunun bedeli var %s/%d" % [ad, i])
			denetle(T.etki_yazisi(k[i][1]) != "", "yazı")

func _kurulus(y: Dictionary, z: Dictionary) -> void:
	denetle(T.kur("ab", y.ad, "feodal") != "" and T.kur("Hisar", "Yok", "feodal") != "" and T.kur("Hisar", y.ad, "yok") != "", "geçersiz kuruluş")
	denetle(T.ad_temizle("  [b]Gök%s ova\n ") == "bGöks ova", "ad temizlenir (%s)" % T.ad_temizle("  [b]Gök%s ova\n "))
	var g: int = K.gunluk_gelir()
	denetle(T.kur("Gökova", y.ad, "feodal") == "" and K.kr(K.OYUNCU_K).ad == "Gökova" and T.baskent_mi(y) and not T.baskent_mi(z), "taht kuruldu")
	denetle(T.kur("Başka", y.ad, "mutlak") != "", "iki kez kurulmaz")
	denetle(K.garnizon_siniri(y) == 40 and K.gunluk_gelir() != g and K.vergi_geliri(y) > K.vergi_geliri(z), "başkent ve feodal etkisi (%d, %d)" % [g, K.gunluk_gelir()])
	denetle(T.bicim_degistir("mutlak") != "", "kırk gün beklenir")
	var d: Dictionary = T.durum()
	d.bicim_gun = K.gun() - 40
	K.destek = 60
	denetle(T.bicim_degistir("mutlak") == "" and K.destek == 50 and d.mesruiyet == 25.0, "yönetim değişir, bedeli var")
	for b in T.BICIMLER:
		d.bicim = b
		denetle(K.gunluk_gelir() > 0 and K.gunluk_maas() >= 0 and K.ordu_siniri() > 0, "biçim çalışır " + b)
	d.bicim = "feodal"
	d.mesruiyet = 40.0

func _kanunlar() -> void:
	var d: Dictionary = T.durum()
	d.kanun_gun = -999
	K.destek = 80
	denetle(T.kanun_engeli("asker", 1) != "" and T.kanun_engeli("yok", 0) != "", "yürürlükteki ve olmayan kanun")
	var gecen := ""
	for ad in T.KANUNLAR:
		for i in [0, 2]:
			if gecen == "" and T.kanun_engeli(ad, i) == "":
				gecen = ad
				denetle(T.kanun_cikar(ad, i) == "" and d.kanun[ad] == i, "kanun çıktı " + ad)
	denetle(gecen != "", "yüksek destekte bir kanun geçer")
	denetle(T.kanun_cikar("adalet", 2) != "", "beş gün beklenir")
	K.destek = 5
	d.mesruiyet = 0.0
	d.kanun_gun = -999
	for ad in d.kanun:
		d.kanun[ad] = 1
	var engelli := 0
	for ad in T.KANUNLAR:
		for i in [0, 2]:
			engelli += int(T.kanun_engeli(ad, i) != "")
	denetle(engelli >= 8, "düşük destekte konsey direnir (%d/12)" % engelli)
	d.bicim = "mutlak"
	denetle(T.kanun_cikar("soz", 2) == "" and d.kanun.soz == 2, "mutlak kral konseye sormaz")
	d.bicim = "feodal"
	d.kanun.soz = 1
	K.destek = 60
	d.mesruiyet = 40.0
	d.kanun.adalet = 2
	K.destek = 30
	d.kanun_gun = -999
	denetle(T.kanun_engeli("adalet", 1) == "", "kötü kanundan dönüş kilitlenmez")
	d.kanun.adalet = 1
	K.destek = 60
	var onceki := -1
	for ds in [30, 45, 60, 75, 90]:
		K.destek = ds
		var n := 0
		for ad in T.KANUNLAR:
			for i in [0, 2]:
				n += int(T.kanun_engeli(ad, i) == "")
		print("KANUN destek ", ds, " geçen ", n)
		denetle(n >= onceki and n < 12, "destek arttıkça konsey yumuşar (%d: %d)" % [ds, n])
		onceki = n
	denetle(onceki >= 6, "sevilen hükümdar çoğunu geçirir")
	K.destek = 60
	d.kanun.asker = 2
	denetle(T.etki("ordu") == 14.0, "kanun etkisi")
	d.kanun.asker = 1

func _tac(y: Dictionary) -> void:
	K.altin = 100
	K.oyuncu().konum = y.konum + Vector2(60, 0)
	denetle("başkentte" in T.tac_giy(), "taç başkentte giyilir")
	K.oyuncu().konum = y.konum
	denetle(T.tac_giy() != "", "parasız tören olmaz")
	K.altin = 1000
	K.destek = 60
	denetle(T.tac_giy() == "" and K.altin == 200 and K.destek == 70 and T.durum().mesruiyet == 65.0, "taç giyildi")
	denetle(T.tac_giy() != "", "bir kez")

func _mesruiyet() -> void:
	var d: Dictionary = T.durum()
	var v: float = T.etki("vergi")
	d.mesruiyet = 90.0
	denetle(T.etki("vergi") > v and T.etki("ikna") > 10.0, "meşruiyet vergi ve ikna")
	K.destek = 90
	var iyi: float = T.mesruiyet_hedefi()
	K.destek = 10
	denetle(T.mesruiyet_hedefi() < iyi and iyi <= 100.0, "destek meşruiyeti etkiler")
	K.destek = 60
	for i in 200:
		d.mesruiyet = move_toward(d.mesruiyet, T.mesruiyet_hedefi(), 0.5)
	denetle(is_equal_approx(d.mesruiyet, T.mesruiyet_hedefi()), "hedefe oturur (%.0f)" % d.mesruiyet)

func _secim() -> void:
	var d: Dictionary = T.durum()
	denetle(T.secim_kalan() == -1 and T.vaat_ver() != "", "feodalde seçim yok")
	d.bicim = "secimli"
	d.secim = K.gun() + 15
	K.altin = 5000
	var r: float = T.rakip_gucu()
	denetle(T.rakip_gucu() == r and T.rakip_adi() == T.rakip_adi(), "rakip değişmez")
	var g: float = T.secim_gucu()
	denetle(T.vaat_ver() == "" and T.secim_gucu() == g + 6.0 and K.altin == 4800, "vaat")
	for i in 6:
		T.vaat_ver()
	denetle(d.vaat == 5, "vaat sınırı")
	K.destek = 80
	d.mesruiyet = 80.0
	d.secim = K.gun()
	T._secim_gunu()
	denetle(d.vekil == "" and d.mesruiyet == 90.0 and d.secim == K.gun() + T.SECIM_ARA and d.vaat == 0, "seçim kazanıldı")
	K.destek = 30
	d.mesruiyet = 10.0
	d.secim = K.gun()
	var v: float = T.etki("vergi")
	T._secim_gunu()
	denetle(d.vekil != "" and T.etki("vergi") < v - 14.0 and K.destek >= 26, "seçim kaybı: başvekil")
	K.destek = 60
	d.vekil = ""
	d.bicim = "feodal"
	d.secim = 0

func _baskent(y: Dictionary, z: Dictionary) -> void:
	var d: Dictionary = T.durum()
	K.altin = 1000
	d.mesruiyet = 60.0
	denetle(T.baskent_tasi(y.ad) != "" and T.baskent_tasi(z.ad) == "" and d.baskent == z.ad and K.altin == 700 and d.mesruiyet == 52.0, "başkent taşınır")
	K.yz_ele_gecir({"krallik": 2, "ad": "Test"}, z)
	T.gunluk()
	denetle(d.baskent == y.ad and d.mesruiyet <= 33.0, "başkent düşünce yenisi seçilir, meşruiyet sarsılır (%.0f)" % d.mesruiyet)

func _kayit() -> void:
	var d: Dictionary = T.durum()
	d.kanun.toprak = 0
	d.vekil = "Deneme"
	var once: Dictionary = K.taht.duplicate(true)
	denetle(K.kaydet() and K.yukle() and K.taht == once, "kayıt")
	for bozuk in [null, 3, {"bicim": "x", "kanun": {"asker": 9, "toprak": "a"}, "mesruiyet": NAN, "secim": INF, "vaat": 1e12, "tac": -5, "kuruldu": 1}, {"kanun": []}]:
		var t := T.dogrula(bozuk)
		denetle(t.bicim == "" and t.kanun.size() == 6 and t.kanun.values().all(func(x): return x in [0, 1, 2]) and t.mesruiyet == 40.0 and t.tac == 0 and not t.kuruldu, "bozuk %s" % [bozuk])

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	var ui := HaritaArayuz.new()
	add_child(ui)
	K.taht = {}
	K.altin = 3000
	K.destek = 80
	Klan.ac(ui, "krallik")
	denetle(_bas(ui, "Tahtını kur"), "klandan açılır")
	var l: Array = ui._pencere.find_children("*", "LineEdit", true, false)
	l[0].yaz("  Deneme Ülkesi\n")
	denetle(_bas(ui, "Seç") and _bas(ui, "Tahtı kur") and T.durum().kuruldu and K.oyuncu_krallik_adi == "Deneme Ülkesi", "pencereden kuruluş")
	T.durum().bicim = "cumhuriyet"
	T.durum().secim = K.gun() + 9
	ui._taht_penceresi()
	denetle(_bas(ui, "Vaat ver") and T.durum().vaat == 1, "pencereden vaat")
	T.durum().bicim = "mutlak"
	T.durum().bicim_gun = -99
	ui._taht_penceresi()
	denetle(_bas(ui, "Geç") and T.durum().bicim == "mutlak" and _bas(ui, "Vazgeç"), "yönetim değişimi onay ister")
	denetle(K.lord_yap(0, K.yerlesim_bul(T.durum().baskent)) != "" if not K.yoldaslar.is_empty() else true, "başkent verilmez")
	denetle(_bas(ui, "Yollar serbest") and _bas(ui, "Yürürlüğe koy") and T.durum().kanun.ticaret == 0, "pencereden kanun")
	Klan.ac(ui, "krallik")
	ui._konsey()
	ui.free()

func _dokunus() -> void:
	var g := AdGiris.new()
	g.position = Vector2(100, 100)
	g.size = Vector2(300, 60)
	g.max_length = 12
	add_child(g)
	await get_tree().process_frame
	for basili in [true, false]:
		var o := InputEventScreenTouch.new()
		o.position = Vector2(200, 130)
		o.pressed = basili
		get_viewport().push_input(o, true)
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(g.has_focus() and g.is_editing(), "ad kutusu dokunuşla açılır")
	g.yaz("Çok uzun bir krallık adı")
	denetle(g.text.length() == 12, "uzunluk sınırı")
	g.yaz("   ")
	denetle(g.text.length() == 12, "boş ad yazılmaz")
	g.free()

func _dusus() -> void:
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1
	T.gunluk()
	denetle(K.taht.is_empty() and T.etki("vergi") == 0.0, "taç düşünce taht silinir")
