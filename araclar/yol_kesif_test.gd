extends Node
## godot --headless res://araclar/yol_kesif_test.tscn
## 0.54 keşif: sis ve görüş, gözcü, iz, kamp/pusu, 60 kalıntı, 30 haydut kampı, yol ve kervan olayları, kayıt.
const YUVA := 902055
const Kesif := preload("res://kod/kampanya/kesif.gd")
const Olaylar := preload("res://kod/kampanya/yol_olaylari.gd")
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
	seed(54)
	_yerler()
	_sis()
	_iz()
	_hal()
	_kalinti()
	_kamplar()
	_olay_verisi()
	_olay_akisi()
	_kayit()
	await _harita()
	K.kayit_sil(YUVA)
	print("YOL VE KEŞİF · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yerler() -> void:
	var n := Kesif.noktalar()
	var k := Kesif.kamplar()
	denetle(n.size() == 60, "60 keşif noktası: %d" % n.size())
	denetle(k.size() == 27 and K.SINIR_KOYLERI.size() == 3, "30 haydut kampı: %d + 3" % k.size())
	var adlar := {}
	var turler := {}
	for x in n:
		denetle(not adlar.has(x["ad"]), "kalıntı adı benzersiz: " + x["ad"])
		adlar[x["ad"]] = true
		turler[x["tur"]] = int(turler.get(x["tur"], 0)) + 1
		var b: Array = Kesif.TURLER[x["tur"]][2]
		denetle(b.is_empty() or K.biyom(x["konum"].x, x["konum"].y) in b, "tür biyoma uygun: " + x["ad"])
	denetle(turler.size() == Kesif.TURLER.size(), "her türden var: %s" % turler)
	print("  türler %s" % turler)
	var ulasilmaz := 0
	var merkez: Vector2 = K.yerlesim_bul("Halvenna")["konum"]
	for x in n + k:
		denetle(K.gecilir_mi(x["konum"]), "yer yürünebilir")
		var yol := K.yol_bul(merkez, x["konum"])
		if yol.is_empty() or yol[yol.size() - 1].distance_to(x["konum"]) > 6.0:
			ulasilmaz += 1
		for y in K.yerlesimler:
			if y["konum"].distance_to(x["konum"]) < 5.9:
				denetle(false, "yerleşim üstünde: %s" % y["ad"])
	denetle(ulasilmaz <= 6, "çoğu yer karadan ulaşılır, ulaşılmaz: %d" % ulasilmaz)
	Kesif._yer_imza = 0
	Kesif._noktalar = []
	denetle(Kesif.noktalar() == n and Kesif.kamplar() == k, "yerler deterministik")

func _sis() -> void:
	var o: Dictionary = K.oyuncu()
	Kesif.guncelle()
	var oran := Kesif.acik_oran()
	denetle(Kesif.biliniyor(o["konum"]) and oran > 0.0 and oran < 0.25, "sis yalnız çevrede açık: %.2f" % oran)
	var uzak := {}
	for d in K.ordular:
		if d["tur"] == "lord" and (d["konum"] as Vector2).distance_to(o["konum"]) > 150.0:
			uzak = d
	var g := Kesif.gorunen_ordular()
	denetle(g.has(o["id"]) and not g.has(uzak["id"]), "uzak ordu görünmez")
	var eski: Vector2 = uzak["konum"]
	uzak["konum"] = o["konum"] + Vector2(10, 0)
	denetle(Kesif.gorunen_ordular().has(uzak["id"]), "yakın ordu görünür")
	uzak["konum"] = o["konum"] + Vector2(55, 0)
	denetle(not Kesif.gorunen_ordular().has(uzak["id"]), "görüş dışı")
	K.altin = 100
	denetle(Kesif.gozcu_yolla() == "" and K.altin == 100 - Kesif.GOZCU_ALTIN, "gözcü çıkar")
	denetle(Kesif.gorunen_ordular().has(uzak["id"]), "gözcü uzağı görür")
	denetle(Kesif.gozcu_yolla() != "", "gözcü dinlenir")
	Kesif.guncelle()
	denetle(Kesif.acik_oran() > oran, "gözcü haritayı açar")
	K.saat += Kesif.GOZCU_SURE + 0.1
	denetle(not Kesif.gorunen_ordular().has(uzak["id"]), "gözcü süresi biter")
	uzak["konum"] = eski

func _iz() -> void:
	var o: Dictionary = K.oyuncu()
	var h: Dictionary = K.ordular.filter(func(d): return d["tur"] == "haydut")[0]
	var eski: Vector2 = h["konum"]
	h["konum"] = o["konum"] + Vector2(3, 0)
	h["yol"] = PackedVector2Array([o["konum"] + Vector2(3, -30)])
	Kesif.izler = []
	Kesif.iz_birak()
	denetle(Kesif.izler.size() >= 1, "çete iz bırakır")
	var m := Kesif.iz_oku()
	denetle(m.begins_with("İz:") and "kuzey" in m and "taze" in m, "iz okunur: " + m)
	denetle(Kesif.iz_oku() == "", "aynı iz tekrar haber verilmez")
	K.saat += Kesif.IZ_OMUR + 1.0
	h["yol"] = PackedVector2Array()
	Kesif.iz_birak()
	denetle(Kesif.izler.all(func(i): return i[5] != h["id"]), "eski iz silinir")
	h["konum"] = eski

func _hal() -> void:
	var o: Dictionary = K.oyuncu()
	var eski: Vector2 = o["konum"]
	K.can_yuzde = 50.0
	K.moral = 40.0
	denetle(Kesif.hal_sec("kamp") == "", "kamp kurulur")
	Kesif.dinlen(10.0)
	denetle(K.can_yuzde > 55.0 and K.moral > 41.0, "kampta toparlanılır")
	Kesif.hal_sec("")
	var can: float = K.can_yuzde
	Kesif.dinlen(10.0)
	denetle(K.can_yuzde == can, "kampsız dinlenme yok")
	for x in range(-int(K.YARI.x), int(K.YARI.x), int(7 * K.olcek)):
		for z in range(-int(K.YARI.y), int(K.YARI.y), int(7 * K.olcek)):
			if K.biyom(x, z) == "orman" and K.gecilir_mi(Vector2(x, z)):
				o["konum"] = Vector2(x, z)
	denetle(Kesif.hal_sec("pusu") == "" and Kesif.pusuda(), "ormanda pusu")
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "haydut")[0]
	var kur: Dictionary = K.savas_kurulumu(d)
	Kesif.hal_sec("")
	denetle(kur["pusu"] and float(kur["d_beceri"]) < float(K.savas_kurulumu(d)["d_beceri"]), "pusu savaşa yansır")
	for x in range(-int(K.YARI.x), int(K.YARI.x), int(7 * K.olcek)):
		for z in range(-int(K.YARI.y), int(K.YARI.y), int(7 * K.olcek)):
			var p := Vector2(x, z)
			if K.biyom(x, z) == "col" and K.gecilir_mi(p) and K.nehir_uzakligi(p) > 12.0:
				o["konum"] = p
	denetle(Kesif.hal_sec("pusu") != "", "açık çölde pusu olmaz")
	o["konum"] = eski

func _kalinti() -> void:
	var d := Kesif.durum()
	for tur in Kesif.TURLER:
		denetle(Kesif.SECIMLER[tur].size() >= 2, "seçenekler: " + tur)
		for s in Kesif.SECIMLER[tur]:
			denetle(s.size() in [3, 6] and s[2] is Dictionary, "seçenek biçimi: " + s[0])
	K.altin = 5000
	K.oyuncu()["katir"] = 30
	var once := K.kervanlar().size()
	denetle(once == 0, "kervan yok")
	for n in Kesif.noktalar():
		d["nokta"][n["no"]] = {"gun": 1}
		var i: int = int(n["no"]) % Kesif.SECIMLER[n["tur"]].size()
		var m := Kesif.nokta_sec(n, i)
		denetle(m != "" and Kesif.nokta_secildi(n), "karar verilir: " + n["ad"])
		denetle(Kesif.nokta_sec(n, i) == "", "ikinci karar yok")
		denetle(K.altin >= 0 and K.moral >= 0.0 and K.can_yuzde >= 5.0 and K.toplam(K.oyuncu()["birlik"]) >= 1, "etki sınırları")
		K.altin = 5000
		K.yiyecek = 200.0
		K.can_yuzde = 100.0
	denetle(Kesif.kervan_carpani() >= 1.0 and Kesif.kervan_carpani() <= 1.2, "kervansaray kârı sınırlı")
	var kule: Dictionary = Kesif.noktalar().filter(func(n): return n["tur"] == "kule")[0]
	d["nokta"][kule["no"]]["secim"] = 0
	var h: Dictionary = K.ordular.filter(func(x): return x["tur"] == "haydut")[0]
	h["konum"] = kule["konum"] + Vector2(20, 0)
	denetle(Kesif.gorunen_ordular().has(h["id"]), "onarılan kule çevresini gösterir")

func _kamplar() -> void:
	denetle(Kesif.cete_hedefi() == 10, "bütün kamplar ayakta: 10 çete")
	var k: Dictionary = Kesif.kamplar()[0]
	var o := Kesif.kamp_ordusu(k)
	o = Kesif.kamp_ordusu(k)
	denetle(K.toplam(o["birlik"]) == Kesif.kamp_mevcudu(k) and K.ordular.filter(func(x): return int(x.get("gizli_kamp", -1)) == int(k["no"])).size() == 1, "kampın tek savunma ordusu olur")
	K.oyuncu_yendi(o)
	K.yenildi(o)
	denetle(not Kesif.kamp_yasiyor(0) and not K.ordular.has(o), "yenilen kamp yıkılır")
	var o2 := Kesif.kamp_ordusu(Kesif.kamplar()[1])
	K.yenildi(o2)
	denetle(Kesif.kamp_yasiyor(1), "başkasının yendiği savunma kampı yıkmaz")
	for x in Kesif.kamplar():
		Kesif.durum()["kamp"][x["no"]] = {"yikildi": K.gun()}
	denetle(Kesif.cete_hedefi() == 2 and Kesif.cikis_noktasi() == Vector2.INF, "kaynak kuruyunca çete çıkmaz")
	var n := K.ordular.size()
	K._haydut_cikar()
	denetle(K.ordular.size() == n, "kampsız çete doğmaz")
	K.saat += Kesif.KAMP_DONUS * 24.0
	denetle(Kesif.yasayan_kamplar().size() == 27, "kamplar zamanla geri döner")
	K._haydut_cikar()
	denetle(K.ordular.size() == n + 1, "yaşayan kamptan çete çıkar")
	Kesif.durum()["kamp"].clear()

func _olay_verisi() -> void:
	var l: Array = Olaylar.LISTE
	denetle(l.size() >= 100, "en az 100 olay: %d" % l.size())
	var kimlik := {}
	var kurulan := {}
	var istenen := {}
	var anahtar := ["altin", "moral", "yiyecek", "un", "can", "asker", "iliski", "guven", "saat", "kervan_kar", "kervan_koruma"]
	var kervan := 0
	for e in l:
		denetle(not kimlik.has(e["id"]), "olay kimliği benzersiz: " + e["id"])
		kimlik[e["id"]] = true
		kervan += 1 if e["kosul"].get("kervan", false) else 0
		denetle(e["secenekler"].size() >= 2, "en az iki seçenek: " + e["id"])
		if e["kosul"].has("bayrak"):
			istenen[e["kosul"]["bayrak"]] = true
		for s in e["secenekler"]:
			if s.has("bayrak"):
				kurulan[s["bayrak"]] = true
			denetle(not s.has("sans") or (s.has("kotu_sonuc") and s.has("kotu_etki")), "riskli seçenek eksiksiz: " + e["id"])
			for a in s["etki"].keys() + s.get("kotu_etki", {}).keys():
				if not a in anahtar:
					denetle(false, "bilinmeyen etki %s: %s" % [a, e["id"]])
		# Parasız ve az askerli oyuncu da olaydan çıkabilir
		denetle(e["secenekler"].any(func(s): return int(s["etki"].get("altin", 0)) >= 0 and int(s["etki"].get("asker", 0)) >= 0), "bedelsiz çıkış var: " + e["id"])
	denetle(kurulan.keys().all(func(b): return istenen.has(b)) and istenen.keys().all(func(b): return kurulan.has(b)), "hikâye zincirleri tam: kurulan %s istenen %s" % [kurulan.keys(), istenen.keys()])
	denetle(kervan >= 20, "kervan olayları: %d" % kervan)

func _olay_akisi() -> void:
	if Olaylar.LISTE.is_empty():
		return
	var o: Dictionary = K.oyuncu()
	var d := Kesif.durum()
	var goruldu := {}
	K.altin = 3000
	denetle(K.kervan_kur(K.yerlesim_bul("Aldrenhal")) == "", "kervan")
	for i in 900:
		K.saat += 37.0
		K.altin = 3000
		K.yiyecek = 100.0
		K.can_yuzde = 100.0
		K.moral = 60.0
		o["birlik"]["piyade"] = 25
		o["konum"] = K.KRALLIKLAR[(i / 4) % 8]["merkez"]
		d["hal"] = "kamp" if i % 4 == 1 else ""
		if i % 4 == 0:
			K.kervanlar()[0]["konum"] = o["konum"]
			o["konum"] = K.KRALLIKLAR[(i / 4 + 3) % 8]["merkez"]
		var e := Kesif.olay_sec(i % 4 == 0)
		if e.is_empty():
			continue
		goruldu[e["id"]] = true
		if bool(e["kosul"].get("kamp", false)) != (i % 4 == 1):
			denetle(false, "kamp olayı yalnız kampta: " + e["id"])
		if e["kosul"].has("biyom"):
			var yer: Vector2 = K.kervanlar()[0]["konum"] if i % 4 == 0 else o["konum"]
			if not K.biyom(yer.x, yer.y) in e["kosul"]["biyom"]:
				denetle(false, "olay arazisi doğru yerden: " + e["id"])
		var s := i % int(e["secenekler"].size())
		if Kesif.secim_engeli(e["secenekler"][s]["etki"]) != "":
			continue
		denetle(Kesif.olay_uygula(e, s) != "", "olay uygulanır: " + e["id"])
		K.saat = maxf(K.saat, 0.0)
	print("  görülen olay %d/%d" % [goruldu.size(), Olaylar.LISTE.size()])
	d["hal"] = ""
	# Dolu orduya para karşılığı asker satılmaz
	o["birlik"]["piyade"] = K.ordu_siniri()
	denetle(Kesif.secim_engeli({"asker": 2, "altin": -10}) != "", "dolu ordu asker alamaz")
	o["birlik"]["piyade"] = 25
	denetle(goruldu.size() >= Olaylar.LISTE.size() * 0.75, "olayların çoğu görülebilir: %d" % goruldu.size())
	# Kervan sonucu kâra yansır ve süresi biter
	var k: Dictionary = K.kervanlar()[0]
	Kesif.etki_uygula({"kervan_kar": 30, "kervan_koruma": 3}, o["konum"])
	denetle(is_equal_approx(K._kervan_olay_carpani(k), 1.3), "kervan kararı kâra yansır")
	K.saat += 21 * 24.0
	denetle(K._kervan_olay_carpani(k) == 1.0, "kervan etkisi 20 gün sürer")

func _kayit() -> void:
	var d := Kesif.durum()
	d["gorulen"]["deneme"] = 5
	var oran := Kesif.acik_oran()
	denetle(K.kaydet() and K.yukle(YUVA), "kayıt")
	denetle(int(Kesif.durum()["gorulen"].get("deneme", 0)) == 5 and is_equal_approx(Kesif.acik_oran(), oran), "keşif durumu korunur")
	K.kesif = K._kesif_dogrula({"nokta": 3})
	denetle(Kesif.durum().has("sis") and Kesif.acik_oran() < 0.6, "bozuk ya da eski kayıt temiz başlar")

func _harita() -> void:
	K.yeni_oyun("tuccar", 0, false)
	K.kaydet()
	var h: HaritaSahne = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(h._sis_mi != null and not h._gorunen.is_empty(), "sis ve görüş haritada")
	var gizli := K.ordular.filter(func(o): return not h._gorunen.has(o["id"]) and h._figurler.has(o["id"]))
	denetle(gizli.size() > 50 and gizli.all(func(o): return not h._figurler[o["id"]].visible), "gizli orduların figürü görünmez: %d" % gizli.size())
	var ui := h._arayuz
	denetle(ui._kesif_dugme.keys() == ["kusatma", "dolas", "gozcu", "kamp", "pusu"] and not ui._kesif_dugme["kusatma"].visible and not ui._kesif_dugme["dolas"].visible, "keşif düğmeleri")
	ui._hal("kamp")
	denetle(Kesif.hal() == "kamp" and h.zaman_hizi == 3, "kamp düğmesi")
	K.oyuncu()["yol"] = PackedVector2Array([K.oyuncu()["konum"] + Vector2(5, 0)])
	h._kesif_adimi(K.oyuncu(), 0.1)
	denetle(Kesif.hal() == "", "yürüyüş kampı bozar")
	K.oyuncu()["yol"] = PackedVector2Array()
	for n in [Kesif.noktalar()[0], Kesif.noktalar()[7]]:
		Kesif.durum()["nokta"][n["no"]] = {"gun": 1}
		h._hedef_nokta = {"nokta": n}
		h._kesif_adimi(K.oyuncu(), 0.1)
		denetle(ui.pencere_acik(), "kalıntı penceresi: " + n["ad"])
		ui._pencere_kapat()
	h._noktalari_ciz()
	denetle(h._nokta_mi.mesh != null, "kalıntılar çizilir")
	h._hedef_nokta = {"kamp": Kesif.kamplar()[2]}
	h._kesif_adimi(K.oyuncu(), 0.1)
	denetle(ui.pencere_acik(), "kamp penceresi")
	ui._pencere_kapat()
	_emir_iptali(h, ui)
	if not Olaylar.LISTE.is_empty():
		for e in Olaylar.LISTE:
			HaritaSahne.KesifArayuz.olay_ac(ui, e)
			if ui._pencere.find_children("*", "Button", true, false).is_empty():
				denetle(false, "olay penceresinde düğme yok: " + e["id"])
			ui._pencere_kapat()
	h.free()

## Yarım kalan yürüyüş uzaktaki yerin penceresini açmamalı.
func _emir_iptali(h: HaritaSahne, ui) -> void:
	var o := K.oyuncu()
	var bas: Vector2 = o["konum"]
	var uzak: Dictionary = {}
	for y in K.yerlesimler:
		if y["tur"] == "sehir" and (y["konum"] as Vector2).distance_to(bas) > 80.0:
			uzak = y
			break
	var kur := func():
		ui._pencere_kapat()
		o["yol"] = PackedVector2Array([bas + Vector2(90, 0)])
		h._hedef_yer = uzak
		h._hedef_nokta = {"nokta": Kesif.noktalar()[7]}
	kur.call()
	ui._hal("kamp")
	h._oyuncu_yuru(o, 0.01)
	h._kesif_adimi(o, 0.01)
	denetle(not ui.pencere_acik() and Kesif.hal() == "kamp", "kamp kurunca uzak yer açılmaz")
	h._hedef_ordu = K.ordular[1]["id"]
	ui._hal("")
	ui._hal("kamp")
	h._oyuncu_yuru(o, 0.01)
	denetle(h._hedef_ordu == -1 and Kesif.hal() == "kamp", "kamp kovalamayı bitirir")
	# Yol olayı yürüyüşü silmez, yalnız durdurur
	Kesif.hal_sec("")
	var olay := false
	for i in 3000:
		kur.call()
		Kesif.durum()["olay_saat"] = -1000.0
		h._hedef_yer = {}
		h._kesif_saat = 1.0
		h._kesif_adimi(o, 0.0)
		if ui.pencere_acik():
			olay = true
			break
	denetle(olay and not o["yol"].is_empty() and not h._hedef_nokta.is_empty() and h.zaman_hizi == 0, "olay yürüyüşü durdurur ama hedefi korur")
	# Kamp savunucuları: kaçınca haritada kalmaz, dönünce tam mevcutla çıkar, pusuya düşmez
	kur.call()
	var k: Dictionary = Kesif.kamplar()[2]
	var d := Kesif.kamp_ordusu(k)
	Kesif.durum()["hal"] = "pusu"
	denetle(not Kesif.pusuya_dustu(d) and not K.savas_kurulumu(d)["pusu"], "yerleşik kamp pusuya düşmez")
	h._karsilasma(d)
	denetle(o["yol"].is_empty() and h._hedef_yer.is_empty() and h._hedef_nokta.is_empty(), "karşılaşma bütün hedefleri siler")
	h.savas_sec(d, "kac")
	denetle(not K.ordular.has(d) and Kesif.hal() == "", "kaçınca kamp ordusu çekilir")
	d = Kesif.kamp_ordusu(k)
	d["birlik"]["piyade"] = 1
	d = Kesif.kamp_ordusu(k)
	denetle(K.toplam(d["birlik"]) == Kesif.kamp_mevcudu(k), "kamp dönüşte tam mevcut")
	K.ordular.erase(d)
	# Onarılan kule hemen yükselir; dokunuşta en yakın hedef seçilir
	var kule: Dictionary = Kesif.noktalar().filter(func(n): return n["tur"] == "kule")[0]
	Kesif.durum()["nokta"][kule["no"]] = {"gun": 1}
	h._noktalari_ciz()
	var ag: Mesh = h._nokta_mi.mesh
	Kesif.durum()["nokta"][kule["no"]]["secim"] = 0
	h._noktalari_ciz()
	denetle(h._nokta_mi.mesh != ag, "onarılan kule yeniden çizilir")
	# Bildirilen hedef (isyancı) sisin içinde de kovalanır
	var gizli_lord: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and not Kesif.gorunen_ordular().has(x["id"]))[0]
	gizli_lord["taht"] = true
	denetle(Kesif.gorunen_ordular().has(gizli_lord["id"]), "isyancı ordunun yeri bilinir")
	gizli_lord.erase("taht")
	# Kısa yürüyüş de pusuyu bozar
	Kesif.durum()["hal"] = "pusu"
	o["yol"] = PackedVector2Array([o["konum"]])
	h._oyuncu_yuru(o, 0.1)
	denetle(Kesif.hal() == "", "tek adımlık yol pusuyu bozar")
	ui._pencere_kapat()
	# İzler başka yuvadan kalmaz
	Kesif.izler = [1]
	Kesif._iz_haber = {5: 9999.0}
	denetle(K.kaydet() and K.yukle(YUVA) and Kesif.izler.is_empty() and Kesif._iz_haber.is_empty(), "yüklemede izler temizlenir")
