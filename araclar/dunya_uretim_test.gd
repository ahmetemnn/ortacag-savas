extends Node
## godot --headless res://araclar/dunya_uretim_test.tscn
## OC-0043 entegrasyonu: 8 krallıkta 32 şehir / 48 kale / 120 köy, 12 bağımsız yerleşim, 104 lord,
## benzersiz adlar, mesafe, kayıt/yükleme. Yalnız ayrılmış test yuvasını kullanır.
const YUVA := 902043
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
	K.yeni_oyun("tuccar", 2, false)
	_yerler()
	_lordlar()
	_bagimsiz_kurallari()
	_yollar()
	_kopru()
	_sinir()
	_himaye()
	_av_cetesi()
	_tarafsizlik()
	_ek_lordlar()
	_kayit()
	_eski_kayit()
	_bagimsiz_yikilis()
	K.kayit_sil(YUVA)
	print("dunya_uretim_test: %d denetim, %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yerler() -> void:
	var say := {}
	var adlar := {}
	var bagimsiz := 0
	for y in K.yerlesimler:
		denetle(not adlar.has(y["ad"]), "ad benzersiz: " + y["ad"])
		adlar[y["ad"]] = true
		denetle(y["krallik"] >= 0 and y["krallik"] < K.KRALLIKLAR.size(), "krallik geçerli: " + y["ad"])
		if y.has("bagimsiz"):
			bagimsiz += 1
			continue
		if K.SINIR_KOYLERI.any(func(s): return s[0] == y["ad"]):
			continue
		var kt: String = "%d/%s" % [y["krallik"], y["tur"]]
		say[kt] = int(say.get(kt, 0)) + 1
	for k in K.KRALLIKLAR.size():
		denetle(int(say.get("%d/sehir" % k, 0)) == 4, "krallık %d: 4 şehir (%s)" % [k, say.get("%d/sehir" % k, 0)])
		denetle(int(say.get("%d/kale" % k, 0)) == 6, "krallık %d: 6 kale (%s)" % [k, say.get("%d/kale" % k, 0)])
		denetle(int(say.get("%d/koy" % k, 0)) == 15, "krallık %d: 15 köy (%s)" % [k, say.get("%d/koy" % k, 0)])
		# Mevcut adlar ve sıra korunur
		for i in K.YER_ADLARI[k].size():
			var y: Dictionary = K.yerlesim_bul(K.YER_ADLARI[k][i])
			denetle(not y.is_empty(), "mevcut yer korundu: " + K.YER_ADLARI[k][i])
	denetle(bagimsiz == 12, "12 bağımsız yerleşim: %d" % bagimsiz)
	for i in K.yerlesimler.size():
		for j in i:
			var d: float = K.yerlesimler[i]["konum"].distance_to(K.yerlesimler[j]["konum"])
			if d < 5.99 and not K.SINIR_KOYLERI.any(func(s): return s[0] == K.yerlesimler[i]["ad"] or s[0] == K.yerlesimler[j]["ad"]):
				denetle(false, "yerler çok yakın: %s / %s (%.1f)" % [K.yerlesimler[i]["ad"], K.yerlesimler[j]["ad"], d])
	for i in K.yerlesimler.size():
		for j in i:
			var a: Dictionary = K.yerlesimler[i]
			var b: Dictionary = K.yerlesimler[j]
			if a["tur"] != "koy" and b["tur"] != "koy" and a["konum"].distance_to(b["konum"]) < 15.99:
				denetle(false, "surlu yerler iç içe: %s / %s" % [a["ad"], b["ad"]])
	for y in K.yerlesimler:
		denetle(K.gecilir_mi(y["konum"]), "yer yürünebilir: " + y["ad"])
		denetle(K.kr(y["krallik"]).has("ad"), "kr() güvenli: " + y["ad"])

func _lordlar() -> void:
	var lordlar := K.ordular.filter(func(o): return o["tur"] == "lord")
	denetle(lordlar.size() >= 100, "en az 100 lord: %d" % lordlar.size())
	var adlar := {}
	for o in lordlar:
		denetle(not adlar.has(o["ad"]), "lord adı benzersiz: " + o["ad"])
		adlar[o["ad"]] = true
	for k in K.KRALLIKLAR.size():
		var kl := lordlar.filter(func(o): return o["krallik"] == k)
		denetle(kl.size() == 13, "krallık %d: 13 lord (%d)" % [k, kl.size()])
		for l in K.LORDLAR[k].size():
			denetle(kl.any(func(o): return o["lord_no"] == l and o["ad"] == K.LORDLAR[k][l]), "mevcut lord indeksi korundu %d/%d" % [k, l])
	var ek := lordlar.filter(func(o): return o["lord_no"] >= 3)
	var toplam := 0
	for o in lordlar:
		toplam += K.toplam(o["birlik"])
	denetle(toplam > 0 and ek.size() == 80, "80 ek lord, toplam asker %d" % toplam)

func _kayit() -> void:
	var n := K.yerlesimler.size()
	var o := K.ordular.size()
	denetle(K.kaydet(), "kayıt yazıldı")
	K.yerlesimler = []
	K.ordular = []
	denetle(K.yukle(YUVA), "kayıt yüklendi")
	denetle(K.yerlesimler.size() == n and K.ordular.size() == o, "yerleşim/ordu sayısı korundu")
	denetle(K.yerlesimler.filter(func(y): return y.has("bagimsiz")).size() == 12, "bağımsız bayrağı kayıtta")

## Bağımsız yerleşim tarafsızdır: düşman sayılmaz, ticaret yolu savaşta kapanmaz.
func _bagimsiz_kurallari() -> void:
	var b: Dictionary = K.yerlesimler.filter(func(y): return y.has("bagimsiz"))[0]
	denetle(K.yer_krallik(b) == -1, "bağımsız yer_krallik -1")
	var normal: Dictionary = K.yerlesimler[0]
	denetle(K.yer_krallik(normal) == int(normal["krallik"]), "normal yer krallığı korunur")
	var savaslar_once: Array = K.savaslar.duplicate(true)
	for k in K.KRALLIKLAR.size():
		K.savaslar.append([K.oyuncu_krallik if K.oyuncu_krallik >= 0 else 0, k, K.gun()])
	denetle(not K.oyuncuya_dusman(K.yer_krallik(b)), "bağımsız yer düşman sayılmaz")
	var ob := b.duplicate()
	var dusman_yer := normal.duplicate()
	for k in K.KRALLIKLAR.size():
		if k != int(b["krallik"]):
			dusman_yer["krallik"] = k
			denetle(K.akis_acik(ob, dusman_yer), "bağımsızla ticaret savaşta açık (krallık %d)" % k)
	K.savaslar = savaslar_once

## Eski (0.49) biçimli kayıt: 80 yer, 3 lord/krallık, bağımsız yok. Yüklenir, gün işler, yeni yerler eklenmez.
func _eski_kayit() -> void:
	var eski_adlar := {}
	for k in K.KRALLIKLAR.size():
		for a in K.YER_ADLARI[k]:
			eski_adlar[a] = true
	for s in K.SINIR_KOYLERI:
		eski_adlar[s[0]] = true
	K.yerlesimler = K.yerlesimler.filter(func(y): return eski_adlar.has(y["ad"]))
	K.ordular = K.ordular.filter(func(o): return o["tur"] != "lord" or o["lord_no"] < 3)
	var n := K.yerlesimler.size()
	var lordlar := K.ordular.filter(func(o): return o["tur"] == "lord").size()
	denetle(K.kaydet(), "eski biçim kayıt yazıldı")
	K.yerlesimler = []
	K.ordular = []
	denetle(K.yukle(YUVA), "eski biçim kayıt yüklendi")
	denetle(K.yerlesimler.size() == n and K.yerlesimler.filter(func(y): return y.has("bagimsiz")).is_empty(), "eski kayıtta yerleşim sayısı sabit, bağımsız yok (%d)" % n)
	denetle(K.ordular.filter(func(o): return o["tur"] == "lord").size() == lordlar, "eski kayıtta lord sayısı sabit (%d)" % lordlar)
	K.saat_ekle(72.0)
	K.ticaret_akisi()
	denetle(K.yerlesimler.size() == n, "gün işleyince yeni yerleşim doğmaz")
	denetle(K.kaydet() and K.yukle(YUVA), "eski kayıt tekrar kaydedilip yüklenir")

## Bağımsız yerleşim bir krallığı ayakta tutmaz ve lord yurdu olmaz.
func _bagimsiz_yikilis() -> void:
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 2, false)
	var b: Dictionary = K.yerlesimler.filter(func(y): return y.has("bagimsiz"))[0]
	var k: int = b["krallik"]
	for o in K.ordular:
		if o["tur"] == "lord":
			for y in K.yerlesimler.filter(func(x): return x.has("bagimsiz")):
				denetle(o["konum"].distance_to(y["konum"]) > 4.5 or o["krallik"] != y["krallik"] or \
					K.yerlesimler.any(func(x): return not x.has("bagimsiz") and x["krallik"] == o["krallik"] and x["konum"].distance_to(o["konum"]) <= 4.5),
					"lord bağımsız yerde doğmaz: " + o["ad"])
	K.yerlesimler = K.yerlesimler.filter(func(y): return y.has("bagimsiz") or y["krallik"] != k)
	K.saat_ekle(24.0)
	denetle(K.yikik.has(k), "yalnız bağımsız yer kalan krallık %d yıkılır" % k)
	denetle(K.yerlesimler.has(b) and b["krallik"] == k, "bağımsız yer yerinde kalır")

## Her yerleşime krallığın ilk yerleşiminden (bağımsızlar için en yakın krallık yerinden) kara yolu var.
func _yollar() -> void:
	var ulasilamaz: Array = []
	for y in K.yerlesimler:
		var baslangic: Dictionary = K.yerlesim_bul(K.YER_ADLARI[y["krallik"]][0])
		if baslangic.is_empty() or is_same(baslangic, y):
			continue
		var yol: PackedVector2Array = K.yol_bul(baslangic["konum"], y["konum"])
		if yol.is_empty() or yol[-1].distance_to(y["konum"]) >= 8.0:
			ulasilamaz.append(y["ad"])
	denetle(ulasilamaz.is_empty(), "tüm yerleşimlere yol var, ulaşılamayan: %s" % [ulasilamaz])

## Köprüler: deterministik, iki ucu kara, ortası nehre yakın, yol ızgarasında normal ağırlık.
func _kopru() -> void:
	var kp: Array = K.kopruler()
	denetle(kp.size() >= 8, "en az 8 köprü: %d" % kp.size())
	var eski := kp.duplicate(true)
	K._kopru_onbellek = []
	denetle(K.kopruler() == eski, "köprüler deterministik")
	for k in kp:
		for uc in [k["a"], k["b"]]:
			denetle(K.gecilir_mi(uc) and not K.nehirde(uc), "köprü ucu kara: %s" % [uc])
		denetle(k["a"].distance_to(k["b"]) <= 24.0, "köprü kısa: %.1f" % k["a"].distance_to(k["b"]))
		var nehir := false
		for s in 11:
			if K.nehirde(k["a"].lerp(k["b"], s / 10.0)):
				nehir = true
		denetle(nehir, "köprü nehri aşıyor: %s" % [k["orta"]])
		var n := int(k["a"].distance_to(k["b"]) / (K.HUCRE * 0.5)) + 1
		var agir := false
		for s in n + 1:
			var c: Vector2i = K.hucre(k["a"].lerp(k["b"], float(s) / n))
			if K.izgara.is_point_solid(c) or K.izgara.get_point_weight_scale(c) > 2.0:
				agir = true
		denetle(not agir, "köprü hücreleri normal ağırlık")
		var yol: PackedVector2Array = K.yol_bul(k["a"], k["b"])
		var uz := 0.0
		var onceki: Vector2 = k["a"]
		for p in yol:
			uz += onceki.distance_to(p)
			onceki = p
		denetle(not yol.is_empty() and uz <= k["a"].distance_to(k["b"]) * 1.6 + 2.0, "yol köprüden geçer (%.1f)" % uz)

## Sınır parçaları: çift sayıda nokta, iki yanı farklı sahip, deterministik, fetihle değişir.
func _sinir() -> void:
	var t := Time.get_ticks_msec()
	var pr: PackedVector2Array = K.sinir_parcalari()
	var ilk_ms := Time.get_ticks_msec() - t
	denetle(pr.size() > 0 and pr.size() % 2 == 0, "sınır parçaları var: %d (ilk %d ms, sunucu CPU)" % [pr.size() / 2, ilk_ms])
	var eski := pr.duplicate()
	K._sinir_onbellek = PackedVector2Array()
	denetle(K.sinir_parcalari() == eski, "sınır deterministik")
	var hatali := 0
	var ciftler := {}
	for i in range(0, pr.size(), 2):
		var m := (pr[i] + pr[i + 1]) * 0.5
		var d := (pr[i + 1] - pr[i]).normalized()
		var n := Vector2(-d.y, d.x) * K.SINIR_ADIM * 0.7
		var a := K.sinir_sahibi(m + n)
		var b := K.sinir_sahibi(m - n)
		if a == b:
			hatali += 1
		ciftler["%d-%d" % [mini(a, b), maxi(a, b)]] = true
	denetle(hatali * 20 <= pr.size() / 2, "parçaların en az %%95'inin iki yanı farklı sahip (hatalı %d / %d)" % [hatali, pr.size() / 2])
	denetle(ciftler.size() >= 7, "en az 7 komşu krallık çifti: %d" % ciftler.size())
	# Fetih: bir kale başka krallığa geçince çevresi yeni sahibe döner, uzak bölgeler değişmez
	var kale: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "kale" and int(y["krallik"]) == 0 and not y.has("bagimsiz"))[0]
	var yeni_k := 3
	var uzak := Vector2(K.KRALLIKLAR[6]["merkez"])
	var uzak_once := K.sinir_sahibi(uzak)
	denetle(K.sinir_sahibi(kale["konum"]) == 0, "fetih öncesi kale bölgesi kendi krallığı")
	var imza_once := K.sinir_imzasi()
	kale["krallik"] = yeni_k
	denetle(K.sinir_imzasi() != imza_once, "sahiplik imzası değişti")
	t = Time.get_ticks_msec()
	var yeni: PackedVector2Array = K.sinir_parcalari()
	var yeniden_ms := Time.get_ticks_msec() - t
	denetle(yeni != eski, "fetihten sonra sınır değişti")
	denetle(K.sinir_sahibi(kale["konum"]) == yeni_k, "fethedilen kale çevresi yeni sahibe geçti")
	denetle(K.sinir_sahibi(uzak) == uzak_once, "uzak bölge değişmedi")
	denetle(yeniden_ms <= ilk_ms, "yeniden çizim ilk hesaptan ucuz (%d ms ≤ %d ms)" % [yeniden_ms, ilk_ms])
	kale["krallik"] = 0
	denetle(K.sinir_parcalari() == eski, "geri alınınca sınır eski haline döner")

## Himaye: engeller, bedel, günlük gelir, haydut tehdidiyle bozulma, kayıt.
func _himaye() -> void:
	var b: Dictionary = K.yerlesimler.filter(func(y): return y.has("bagimsiz"))[0]
	var normal: Dictionary = K.yerlesimler[0]
	denetle(K.himaye_engeli(normal) != "", "krallık yeri himaye edilemez")
	K.un = 0
	K.altin = 100000
	denetle(K.himaye_engeli(b) != "", "ün yetmezse engel")
	K.un = K.HIMAYE_UN
	K.altin = K.himaye_bedeli(b) - 1
	denetle(K.himaye_engeli(b) != "", "altın yetmezse engel")
	K.altin = K.himaye_bedeli(b) + 50
	var gelir_once: int = K.gunluk_gelir()
	denetle(K.himaye_al(b) == "" and K.himayede(b) and K.altin == 50, "himaye alındı, bedel düştü")
	denetle(K.himaye_engeli(b) != "", "ikinci kez himaye yok")
	denetle(K.gunluk_gelir() == gelir_once + K.himaye_geliri(b) and K.himaye_geliri(b) >= 3, "günlük gelire haraç eklendi")
	# Haydutsuz gün: himaye sürer
	var haydutlar := K.ordular.filter(func(o): return o["tur"] == "haydut")
	for h in haydutlar:
		K.ordular.erase(h)
	K._himaye_gunu()
	denetle(K.himayede(b) and int(b["himaye_tehdit"]) == 0, "tehdit yok, himaye sürer")
	# Kayıt/yükleme alanları korur
	denetle(K.kaydet() and K.yukle(YUVA), "himayeli kayıt")
	b = K.yerlesim_bul(b["ad"])
	denetle(K.himayede(b), "himaye kayıtta korunur")
	# Haydut tehdidi HIMAYE_SABIR gün sürerse bozulur
	var hd := {"id": 99999, "ad": "Test haydutları", "tur": "haydut", "krallik": -1, "konum": b["konum"] + Vector2(3, 0),
		"hedef": b["konum"], "yol": PackedVector2Array(), "birlik": {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0},
		"durum": "bekle", "bekle": 99.0, "takip": -1, "kacis": 0.0, "dirilis": 0.0, "lord_no": -1}
	K.ordular.append(hd)
	denetle(K.himaye_av_hedefi(hd, 0.1) == b, "haydut himayeli yeri hedefler")
	denetle(K.himaye_av_hedefi(hd, 0.9).is_empty(), "olasılık dışında hedef yok")
	var uzak_hd := hd.duplicate()
	uzak_hd["konum"] = b["konum"] + Vector2(K.HIMAYE_AV_MENZIL + 5.0, 0)
	denetle(K.himaye_av_hedefi(uzak_hd, 0.1).is_empty() or K.himaye_av_hedefi(uzak_hd, 0.1) != b, "menzil dışı hedeflenmez")
	var un_once: int = K.un
	for i in K.HIMAYE_SABIR - 1:
		K._himaye_gunu()
	denetle(K.himayede(b) and int(b["himaye_tehdit"]) == K.HIMAYE_SABIR - 1, "tehdit sayılıyor")
	K.ordular.erase(hd)
	K._himaye_gunu()
	denetle(K.himayede(b) and int(b["himaye_tehdit"]) == 0, "haydut temizlenince sayaç sıfırlanır")
	K.ordular.append(hd)
	for i in K.HIMAYE_SABIR:
		K._himaye_gunu()
	denetle(not K.himayede(b) and K.un == un_once - 5, "korunmayan meclis himayeyi bozar, -5 ün")
	K.ordular.erase(hd)

## Haraç avcıları: himayeli yere konar, lordlar karışmaz, himaye bitince dağılır.
func _av_cetesi() -> void:
	var b: Dictionary = K.yerlesimler.filter(func(y): return y.has("bagimsiz"))[1]
	b["hami"] = "Sen"
	b["himaye_tehdit"] = 0
	var c := K.av_cetesi_kur(b)
	denetle((c["konum"] as Vector2).distance_to(b["konum"]) <= K.HIMAYE_TEHDIT_MESAFE, "çete tehdit menzilinde")
	var lord: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord")[0]
	denetle(not K.dusman_mi(lord, c) and K.dusman_mi(K.oyuncu(), c), "çeteyle yalnız oyuncu savaşır")
	K._himaye_gunu()
	denetle(int(b["himaye_tehdit"]) == 1, "çete tehdit sayılır")
	K.yenildi(c)
	K._himaye_gunu()
	denetle(int(b["himaye_tehdit"]) == 0, "çete yenilince tehdit biter")
	c = K.av_cetesi_kur(b)
	b.erase("hami")
	K._av_cetesi_gunu()
	denetle(not K.ordular.has(c), "himaye bitince çete dağılır")

func _tarafsizlik() -> void:
	var b: Dictionary = K.yerlesimler.filter(func(y): return y.has("bagimsiz") and K.krallik_savasta(y["krallik"]))[0]
	var once := K.refah(b)
	K._refah_gunu()
	denetle(K.refah(b) > once, "bölge krallığının savaşı bağımsız yerin refahını düşürmez")
	for v in K.SINIR_KOYLERI:
		for y in K.yerlesimler:
			if y["ad"] == v[0] or K.YER_ADLARI.any(func(l): return l.has(y["ad"])):
				continue
			if y["konum"].distance_to(v[2]) < 11.0 or y["konum"].distance_to(v[2] + Vector2(12, 12)) < 11.0:
				denetle(false, "%s sınır köyü/kampı %s üstünde" % [y["ad"], v[0]])

## Ek lordlar küçük kalır; toprağı kalmayan krallığın lordu bağımsız yerde dirilmez.
func _ek_lordlar() -> void:
	var h: Node3D = preload("res://kod/kampanya/harita.gd").new()
	h.K = K
	var lordlar := K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 7)
	var ana: Dictionary = lordlar.filter(func(o): return o["lord_no"] == 1)[0]
	var ek: Dictionary = lordlar.filter(func(o): return o["lord_no"] == 5)[0]
	for d in [ana, ek]:
		d["durum"] = "bekle"
		d["bekle"] = 1.0e9
		for i in 60:
			h._yz(d, 24.0, false)
	denetle(K.toplam(ek["birlik"]) <= K.EK_LORD_ASKER + 4, "ek lord küçük kalır: %d" % K.toplam(ek["birlik"]))
	denetle(K.toplam(ana["birlik"]) >= K.LORD_ASKER, "ana lord büyür: %d" % K.toplam(ana["birlik"]))
	var eski := {}
	for y in K.yerlesimler:
		if K.yer_krallik(y) == 7:
			eski[y["ad"]] = true
			y["krallik"] = 0
	K.yenildi(ana)
	ana["dirilis"] = 0.0
	h._yz(ana, 0.1, false)
	denetle(ana["durum"] == "yenik", "topraksız krallığın lordu bağımsız yerde dirilmez")
	for y in K.yerlesimler:
		if eski.has(y["ad"]):
			y["krallik"] = 7
	h._yz(ana, 0.1, false)
	denetle(ana["durum"] == "bekle" and K.toplam(ana["birlik"]) > 0, "toprak varken dirilir")
	h.free()
