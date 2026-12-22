extends Node
## 0.59 komutan kişilikleri: tepe ve geçit arazisi, yamaç üstünlüğü, yedek, pusu, sahte ricat, bilgi.
const YUVA := 902061
var K := Kampanya
var Z := Kampanya.Komutan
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
	K.yeni_oyun("lord", 3, false)
	seed(5900)
	_arazi()
	_kimlik()
	for biyom in ["ova", "orman"]:
		for tip in Z.SIRA:
			for tepe in 3:
				await _savas(tip, tepe, biyom)
	K.bekleyen_savas = {}
	K.kayit_sil(YUVA)
	print("KİŞİLİK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _arazi() -> void:
	var say := [0, 0, 0]
	for t in 400:
		var l := AraziProfili.tepeler(1000 + t, "dag")
		say[l.size()] += 1
		denetle(l == AraziProfili.tepeler(1000 + t, "dag"), "tepeler deterministik") if t < 5 else null
		for p in l:
			for q in [Vector2(0, 14), Vector2(0, -14), Vector2(16, 17), Vector2(-16, 18), Vector2(-17, -18), Vector2(18, -22), Vector2(0, 0)]:
				if AraziProfili.tepe_yuksekligi(l, q.x, q.y) > 0.35:
					denetle(false, "saf yeri düz kalır: %s %s" % [p, q])
	denetle(say[0] > 40 and say[1] > 100 and say[2] > 60, "tepe dağılımı: %s" % str(say))
	denetle(AraziProfili.tepeler(1000, "arena").is_empty(), "bilinmeyen alanda tepe yok")
	# Eğim yürünebilir
	var l: Array[Vector3] = [Vector3(14, -2, 10.5)]
	var egim := 0.0
	for i in 200:
		var x := 14.0 + i * 0.055
		egim = maxf(egim, absf(AraziProfili.tepe_yuksekligi(l, x, -2) - AraziProfili.tepe_yuksekligi(l, x + 0.05, -2)) / 0.05)
	denetle(rad_to_deg(atan(egim)) < 35.0, "yamaç yürünür: %.0f derece" % rad_to_deg(atan(egim)))
	Dunya.tepeler.assign(l)
	denetle(Savasci.yamac_carpani(2.0) > 1.1 and Savasci.yamac_carpani(-2.0) < 0.9 and is_equal_approx(Savasci.yamac_carpani(0.0), 1.0), "yukarıdan vuran üstün")
	denetle(Dunya.zemine(Vector3(14, 0.1, -2)).y > AraziProfili.TEPE_H and Dunya.zemine(Vector3(14, 9.0, -2)).y == 9.0, "tepeye konan gövde zeminin üstünde")
	Dunya.tepeler.clear()
	denetle(Savasci.yamac_carpani(5.0) == 1.0, "tepesiz alanda etkisiz")

func _kimlik() -> void:
	var say := {}
	for d in K.ordular:
		if d["tur"] == "lord":
			var t: String = Z.kisilik(d)
			say[t] = int(say.get(t, 0)) + 1
	denetle(say.size() == 6 and say.values().all(func(n): return n >= 6), "lordlar altı kişiliğe dağılır: %s" % str(say))
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 5)[0]
	K.yoldaslar = []
	denetle("bilmiyorsun" in K.Kesif.komutan_bilgisi(d), "tanımadığın komutan bilinmez")
	K.Kesif.komutan_tanindi(d)
	denetle("bilmiyorsun" not in K.Kesif.komutan_bilgisi(d) and K.kaydet() and K.yukle(YUVA), "yenilen komutan tanınır")
	d = K.ordular.filter(func(x): return x["ad"] == d["ad"])[0]
	denetle("bilmiyorsun" not in K.Kesif.komutan_bilgisi(d), "bilgi kayda geçer")

func _savas(tip: String, tepe: int, biyom: String) -> void:
	var ad := "%s/%d/%s" % [tip, tepe, biyom]
	var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 5)[0]
	d["birlik"] = {"piyade": 24, "okcu": 8, "suvari": 6, "atli_okcu": 3}
	K.oyuncu()["birlik"] = {"piyade": 24, "okcu": 8, "suvari": 6, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	var kur := K.savas_kurulumu(d)
	kur["d_komutan"] = tip
	kur["biyom"] = biyom
	K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": kur}
	# Bu tepe sayısını veren bir konum ara
	for i in 4000:
		var p := Vector2(-150.0 + (i % 60) * 5.0, -100.0 + (i / 60) * 5.0)
		var t := AraziProfili.sefer_tohumu(p, biyom)
		if t != 7 and AraziProfili.tepeler(t, biyom).size() == tepe:
			K.oyuncu()["konum"] = p
			break
	var ana := preload("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	var s := Savas.ornek
	denetle(Dunya.tepeler.size() == tepe, "sahne tepesi: %s" % ad)
	if s.mevzi != null:
		s.mevzi_onayla()
	s._process(3.1)
	denetle(s.zeka != null and s.zeka.tip == tip and s.savasiyor(), "komutan kuruldu: %s" % ad)
	if s.zeka == null:
		ana.free()
		return
	var toplam := 0
	for b in s.dusman_birlikleri:
		toplam += b.uyeler.size()
	var canli := Savasci.hepsi.filter(func(x): return x.takim == 1 and x.canli()).size()
	denetle(toplam == canli, "bölünen birlikte asker kaybolmaz: %s %d/%d" % [ad, toplam, canli])
	var piyade: Birlik = s._canli_birlik(s.dusman_birlikleri, "piyade")
	if tip == "temkinli":
		denetle(piyade.emir == Birlik.Emir.TUT and piyade.merkez.is_equal_approx(s.zeka.mevki()), "mevziyi tutar: " + ad)
		denetle(piyade.canli_merkez().distance_to(s.zeka.mevki()) < 4.0, "savaş başlarken mevzisindedir: " + ad)
	if tip == "yedekci" or (tip == "kurnaz" and biyom == "orman"):
		denetle(s.zeka._yedek != null and s.zeka._yedek.has_meta("yedek"), "adam ayırır: " + ad)
	if tip == "kurnaz" and biyom == "orman":
		denetle(s.gorunen_dusman().size() == s.dusman_birlikleri.size() - 1 and s.zeka._yedek.uyeler.all(func(u): return not u.visible), "pusu kolu haritada görünmez: " + ad)
	# Hızlandırılmış karar akışı: düşman hattı yaklaşınca tepkiler
	var dost: Birlik = s._canli_birlik(s.muttefik_birlikleri, "piyade")
	var tasi := func(p: Vector3) -> void:
		for u in dost.uyeler:
			if is_instance_valid(u):
				u.global_position = p + Vector3(randf_range(-2, 2), 0.5, randf_range(-1, 1))
	s.evre_suresi = 4.0
	tasi.call(piyade.canli_merkez() + Vector3(0, 0, 12))
	s._dusman_komutani()
	if tip in ["temkinli", "nisanci"]:
		denetle(piyade.korunan == null, "mevzi okçu koruması için bırakılmaz: " + ad)
	if tip == "kurnaz":
		denetle(s.zeka.evre == 1 and piyade.emir == Birlik.Emir.TUT and piyade.merkez.z >= -36.0, "sahte ricat: " + ad)
		tasi.call(piyade.canli_merkez() + Vector3(0, 0, 3))
		s.evre_suresi = 7.0
		s._dusman_komutani()
		denetle(s.zeka.evre == 2 and piyade.emir == Birlik.Emir.SALDIR, "kovalanınca döner: " + ad)
		denetle(s.duyuru.begins_with("Sahte ricat"), "sahte ricat haberi ezilmez: %s · %s" % [ad, s.duyuru])
	tasi.call(piyade.canli_merkez() + Vector3(0, 0, 3))
	s.evre_suresi = 20.0
	s._dusman_komutani()
	denetle(s.zeka._yedek == null or s.zeka._yedek.korunan == null, "yedek okçu korumasına çağrılmaz: " + ad)
	denetle(piyade.emir in [Birlik.Emir.SALDIR, Birlik.Emir.ILERLE] or piyade.korunan != null, "temasta savaşır: " + ad)
	s.evre_suresi = 70.0
	s._dusman_komutani()
	denetle(s.zeka._yedek == null or not s.zeka._yedek.has_meta("yedek"), "yedek sonunda girer: " + ad)
	denetle(s.gorunen_dusman().size() == s.dusman_birlikleri.size() and s.dusman_birlikleri.all(func(b): return b.uyeler.all(func(u): return not is_instance_valid(u) or u.visible)), "savaşan herkes görünür: " + ad)
	denetle(s.dusman_birlikleri.all(func(b): return b._canli_sayisi() == 0 or b.emir != Birlik.Emir.TUT or b.kanat or b.korunan != null or b.tur == "okcu"), "sonsuza dek bekleyen birlik yok: " + ad)
	if tepe > 0 and tip == "temkinli":
		for i in 3:
			await get_tree().physics_frame
		denetle(Savasci.hepsi.all(func(x): return x.govde.global_position.y > -3.0), "kimse zeminden düşmez: " + ad)
	ana.free()
	await get_tree().process_frame
