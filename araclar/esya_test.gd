extends Node
## 0.86: katalog sayıları, denge, nitelikler, kültür, dükkân, yadigâr, kayıt, pencere.
const YUVA := 902092
const KT := preload("res://kod/kampanya/esya_katalogu.gd")
const D := preload("res://kod/kampanya/demirci.gd")
const Temas := preload("res://kod/oyun/temas_sesi.gd")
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
	seed(86)
	_katalog()
	_nitelik()
	_ocak()
	_dagilim()
	_yadigar()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("EŞYA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _katalog() -> void:
	var say := {}
	var adlar := {}
	for id: String in Esyalar.hepsi():
		var s := Esyalar.simge(id)
		var t := Esyalar.tur(id)
		denetle(not "#" in id and Esyalar.YUVALAR.any(func(y): return Esyalar.yuvaya_uyar(id, y)), "yuvası var " + id)
		denetle(ResourceLoader.exists("res://assets/ikon/%s.svg" % s), "simge " + s)
		denetle(not adlar.has(Esyalar.ad(id)), "ad tek " + Esyalar.ad(id))
		adlar[Esyalar.ad(id)] = true
		denetle(Esyalar.fiyat(id) > 0 and Esyalar.kademe(id) in [1, 2, 3, 4] and Esyalar.kultur(id) < K.KRALLIKLAR.size(), "satır " + id)
		var g: String = t
		if t in ["tek_el", "iki_el"]:
			g = {"e_balta": "balta", "e_topuz": "topuz"}.get(s, "kilic")
		say[g] = int(say.get(g, 0)) + 1
		if t in ["bas", "govde", "eldiven", "bacak", "kalkan"]:
			denetle(Temas.esya(id) != "", "temas sesi " + id)
	var hedef := {"kilic": 40, "balta": 20, "topuz": 15, "mizrak": 20, "yay": 15, "kalkan": 25, "govde": 40, "bas": 30, "eldiven": 20, "bacak": 20, "eyer": 15}
	for g in hedef:
		denetle(say.get(g, 0) == hedef[g], "%s sayısı %d" % [g, say.get(g, 0)])
	denetle(KT.YADIGAR.size() == 10, "on yadigâr")
	# Kademe arttıkça değer ve fiyat artar; hiçbir ek eşya eski zirveyi belirgin geçmez
	for t in ["tek_el", "iki_el", "mizrak", "yay", "kalkan", "govde", "bas", "eldiven", "bacak", "eyer"]:
		for k in [1, 2, 3]:
			var ust := 0.0
			var alt := INF
			for id in Esyalar.hepsi():
				if Esyalar.tur(id) == t and Esyalar.kademe(id) == k: ust = maxf(ust, Esyalar.deger(id))
				if Esyalar.tur(id) == t and Esyalar.kademe(id) == k + 1: alt = minf(alt, Esyalar.deger(id))
			denetle(ust < alt, "%s kademe %d < %d (%.2f, %.2f)" % [t, k, k + 1, ust, alt])

func _nitelik() -> void:
	for id: String in Esyalar.hepsi():
		if Esyalar.tur(id) in Esyalar.NITELIKSIZ:
			denetle(not Esyalar.var_mi(id + "#4") and Esyalar.nitelikli(id, 5) == id, "niteliksiz " + id)
			continue
		var onceki := 0.0
		var of := 0
		for n in 6:
			var x := Esyalar.nitelikli(id, n)
			denetle(Esyalar.var_mi(x) and Esyalar.nitelik(x) == n and Esyalar.kok(x) == id, "kimlik " + x)
			denetle(Esyalar.deger(x) > onceki and Esyalar.fiyat(x) > of, "nitelik sırası " + x)
			denetle(D.erit_kazanci(x) * 60 <= Esyalar.fiyat(x) * 0.4 + 1, "eritme kârsız " + x)
			onceki = Esyalar.deger(x)
			of = Esyalar.fiyat(x)
		denetle(Esyalar.deger(id + "#5") > Esyalar.deger(id + "#0"), "şaheser kabadan iyi " + id)
	for x in ["", "#", "kilic#", "kilic#2", "kilic#9", "kilic#4#1", "yok#3", "ozel:9#2", "ozel:9"]:
		denetle(not Esyalar.var_mi(x), "geçersiz kimlik '%s'" % x)
	denetle(Esyalar.tam_ad("kilic#4") == "Kılıç (seçkin)" and Esyalar.tam_ad("kilic") == "Kılıç", "tam ad")

func _ocak() -> void:
	# Nadir malzemeyle dövmek, aynı nitelikteki en iyi dükkân işinden geri kalmaz
	for t in D.TURLER:
		var tr: Array = D.TURLER[t]
		var en := 0.0
		for id in Esyalar.hepsi():
			if Esyalar.tur(id) == tr[1]:
				en = maxf(en, Esyalar.deger(id + "#5"))
		var iyi := 0.0
		for n in D.NADIR:
			if t in D.NADIR[n][1]:
				iyi = maxf(iyi, D.onizleme({"tur": t, "malzeme": n, "denge": "agir", "sus": "sade"})["en_cok"])
		denetle(iyi >= en * 0.98, "ocak değerini korur %s %.2f / %.2f" % [t, iyi, en])
	K.ozel_esya["ozel:1"] = {"ad": "Deneme", "tur": "kalkan", "kademe": 1, "fiyat": 200, "agirlik": 4.2, "deger": 90.0, "simge": "e_kalkan", "nitelik": 0, "malzeme": "demir", "denge": "dengeli", "sus": "sade", "bicim": "kalkan", "zafer": 0, "gun": 1}
	denetle(D.erit_kazanci("ozel:1") == 2, "kaba dövme kalkan erir")
	K.ozel_esya.erase("ozel:1")
	var var_olan := {"at": 0, "ok": 0, "pelerin": 0}
	for i in 3000:
		var t := Esyalar.tur(Esyalar.rastgele(1, 4))
		if var_olan.has(t): var_olan[t] += 1
	for t in var_olan:
		denetle(var_olan[t] > 120, "%s seyrekleşmedi (%d/3000)" % [t, var_olan[t]])

func _dagilim() -> void:
	var n := [0, 0, 0, 0, 0, 0]
	var yerli := 0
	var yabanci := 0
	for i in 3000:
		var id := Esyalar.rastgele(1, 4, [], 2)
		if not Esyalar.tur(id) in Esyalar.NITELIKSIZ:
			n[Esyalar.nitelik(id)] += 1
		if Esyalar.kultur(id) == 2: yerli += 1
		elif Esyalar.kultur(id) >= 0: yabanci += 1
	denetle(n[2] > n[0] and n[2] > n[3] and n[3] > n[4] and n[4] > n[5] and n[5] > 0, "nitelik dağılımı %s" % [n])
	denetle(yerli > yabanci, "kültür işi öne çıkar %d/%d" % [yerli, yabanci])
	denetle(Esyalar.tur(Esyalar.rastgele(1, 4, ["yay"])) == "yay" and Esyalar.rastgele(4, 4, ["ok"]) == "", "süzgeç")
	var y: Dictionary = K.yerlesimler.filter(func(v): return v["tur"] == "sehir")[0]
	y.erase("dukkan")
	var st: Dictionary = K.dukkan(y)
	denetle(st.size() >= 8 and st.keys().all(func(i): return Esyalar.var_mi(i) and not Esyalar.yadigar_mi(i)), "dükkân")
	K.altin = 100000
	var id: String = st.keys()[0]
	denetle(K.esya_satin_al(y, id) == "" and K.envanter.has(id), "alınır")
	var once: int = K.altin
	denetle(K.esya_sat(y, id) == "" and K.altin > once, "satılır")

func _yadigar() -> void:
	var bul := {}
	for i in 30:
		Esyalar.yadigar_bul(1.0)
	for id in KT.YADIGAR:
		denetle(int(K.envanter.get(id, 0)) == 1, "tek " + id)
		var e: String = KT.YADIGAR[id][1]
		if e == "yakin": e = "mizrak_hasar"
		K.esya_cikar("yadigar")
		var once: float = K.perk(e)
		denetle(K.esya_kusan(id) == "" and K.kusanilan["yadigar"] == id, "kuşanılır " + id)
		denetle(is_equal_approx(K.perk(e), once + KT.YADIGAR[id][2]), "etki " + e)
		bul[id] = true
		denetle(D.erit_kazanci(id) == 0, "erimez")
	denetle(Esyalar.yadigar_bul(1.0) == "", "hepsi bulunduysa yenisi yok")
	var y: Dictionary = K.yerlesimler.filter(func(v): return v["tur"] == "sehir")[0]
	denetle(K.esya_sat(y, "yad_yanik_muhur") != "" and K.envanter.has("yad_yanik_muhur"), "satılmaz")
	K.esya_cikar("yadigar")
	var ik: float = K.Beceri.ikna()
	K.esya_kusan("yad_suskun_can")
	denetle(is_equal_approx(K.Beceri.ikna(), ik + 3.0), "ikna puanı yüzde birimiyle")
	var g: Dictionary = K.oyuncu_gelisimi()
	denetle(g["hasar"] > 0.0, "gelişim okunur")

func _kayit() -> void:
	K.envanter["ay_egrisi#5"] = 2
	K.esya_kusan("ay_egrisi#5", "silah1")
	var e: Dictionary = K.envanter.duplicate()
	var k: Dictionary = K.kusanilan.duplicate()
	K.kaydet()
	K.envanter = {}
	denetle(K.yukle(YUVA) and K.envanter == e and K.kusanilan == k, "kayıt birebir")

func _pencere() -> void:
	var ui = load("res://kod/kampanya/harita_arayuz.gd").new()
	add_child(ui)
	ui.set_process(false)
	await get_tree().process_frame
	ui.envanter_penceresi()
	await get_tree().process_frame
	var y: Dictionary = K.yerlesimler.filter(func(v): return v["tur"] == "sehir")[0]
	ui.envanter_penceresi(y, "envanter")
	await get_tree().process_frame
	denetle(ui.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("Sat ")), "satış düğmesi")
	ui.envanter_penceresi(y)
	await get_tree().process_frame
	denetle(ui.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("Al ")), "alış düğmesi")
	ui.queue_free()
	# Alım düğmeleri dar ve geniş ekranda görünür kalır
	for g in [Vector2i(1280, 720), Vector2i(1560, 720)]:
		var sv := SubViewport.new()
		sv.size = g
		add_child(sv)
		var dar = load("res://kod/kampanya/harita_arayuz.gd").new()
		sv.add_child(dar)
		dar.set_process(false)
		await get_tree().process_frame
		for kaynak in ["dukkan", "envanter"]:
			dar.envanter_penceresi(y, kaynak)
			for i in 4: await get_tree().process_frame
			var n := 0
			for b in dar.find_children("*", "Button", true, false):
				if (b.text.begins_with("Al ") or b.text.begins_with("Sat ")) and not b.is_queued_for_deletion():
					n += 1
					denetle(b.get_global_rect().end.x <= g.x, "düğme ekranda %s (%d / %d)" % [b.text, b.get_global_rect().end.x, g.x])
			denetle(n > 0, "düğme var")
		sv.queue_free()
