extends Node
## 0.61 işletmeler: on beş tür, yöre şartı, işçi, ustalık, ocak, maden riski, mal olarak kâr, ambar, zincir, kayıt.
const YUVA := 902061
var K := Kampanya
var I := Kampanya.Isletme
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
	seed(61)
	_turler()
	_isci()
	_ocak_ve_zincir()
	_maden()
	_mal()
	_sinir()
	_kayit()
	_geri_odeme()
	_arayuz()
	K.kayit_sil(YUVA)
	print("İŞLETME · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _sehirler() -> Array:
	return K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and not K.atolye_kapali(y))

func _temizle() -> void:
	for y in K.yerlesimler:
		y.erase("atolye")
		y.erase("isletme")
	K.altin = 50000

func _bol(y: Dictionary) -> void:
	K.pazar_hazirla(y)
	for m in K.MALLAR:
		y["stok"][m] = 12.0

func _kur(y: Dictionary, tur: String) -> void:
	y.erase("isletme")
	y["atolye"] = tur

func _turler() -> void:
	denetle(K.ATOLYELER.size() == 15, "on beş işletme")
	for t in K.ATOLYELER:
		var a: Array = K.ATOLYELER[t]
		denetle(K.MALLAR.has(a[2]) and I.Uretim.RECETELER.has(t), "reçete ve ürün: " + t)
		denetle((a[1] == "") == I.Uretim.recete(t).is_empty(), "girdi tablosu uyumlu: " + t)
		denetle(I.Uretim.recete(t).keys().all(func(m): return K.MALLAR.has(m)), "girdiler tanımlı: " + t)
		var yer := _sehirler().filter(func(y): return I.yer_engeli(y, t) == "").size()
		denetle(yer >= 3, "%s kurulacak şehir var: %d" % [t, yer])
		if I.HAM.has(t):
			denetle(yer < _sehirler().size(), "%s her yerde açılmaz" % t)
	_temizle()
	var uymaz: Array = _sehirler().filter(func(y): return I.yer_engeli(y, "demirmaden") != "")
	denetle(K.atolye_kur(uymaz[0], "demirmaden") != "" and not uymaz[0].has("atolye") and K.altin == 50000, "uygunsuz yörede maden açılmaz")

func _isci() -> void:
	_temizle()
	var y: Dictionary = _sehirler()[0]
	denetle(K.atolye_kur(y, "dokuma") == "", "dokuma")
	_bol(y)
	y["refah"] = 9000.0
	var ilk := K.atolye_kar(y, "dokuma")
	denetle(K.atolye_adet(y, "dokuma") == 4 and ilk > 0, "varsayılan dört işçi")
	I.durum(y)["ustalik"] = 40.0
	denetle(I.isci_al(y) == "" and K.altin == 50000 - 1400 - 60 and K.atolye_adet(y, "dokuma") == 5, "işçi üretimi artırır")
	denetle(is_equal_approx(I.durum(y)["ustalik"], 32.0), "acemi ustalığı düşürür")
	for i in 10:
		I.isci_al(y)
	denetle(int(I.durum(y)["isci"]) == I.isci_siniri(y) and I.isci_siniri(y) == 8, "işçi sınırı")
	I.durum(y)["ustalik"] = 0.0
	var sekiz := K.atolye_kar(y, "dokuma")
	denetle(sekiz > ilk and sekiz < ilk * 2, "fazla işçi yarım verim: %d → %d" % [ilk, sekiz])
	y["stok"]["yun"] = 4.0
	denetle(K.atolye_kar(y, "dokuma") < ilk + 30, "boş işçi yevmiyesi")
	for i in 12:
		I.isci_cikar(y)
	denetle(int(I.durum(y)["isci"]) == 1, "son işçi kalır")
	y["refah"] = 1000.0
	denetle(I.isci_siniri(y) == 4, "yoksul şehirde işçi az")
	_bol(y)
	I.durum(y)["isci"] = 4
	K.altin = 0
	denetle(I.isci_al(y) != "", "parasız işçi yok")
	var u: float = I.durum(y)["ustalik"]
	K._atolye_gunu()
	denetle(I.durum(y)["ustalik"] > u, "ustalık artar")

func _ocak_ve_zincir() -> void:
	_temizle()
	var y: Dictionary = _sehirler()[0]
	_bol(y)
	_kur(y, "demirci")
	var harli := K.atolye_kar(y, "demirci")
	y["stok"]["komur"] = 0.0
	var sonuk := K.atolye_kar(y, "demirci")
	denetle(harli > sonuk and sonuk > 0, "kömür kârı artırır: %d > %d" % [harli, sonuk])
	y["stok"]["komur"] = 12.0
	K._atolye_gunu()
	denetle(is_equal_approx(y["stok"]["komur"], 10.0) and is_equal_approx(y["stok"]["demir"], 8.0), "kömür yanar")
	_bol(y)
	var tek := K.atolye_kar(y, "demirci")
	var z: Dictionary = _sehirler().filter(func(q): return q != y and (q["konum"] as Vector2).distance_to(y["konum"]) < 110.0)[0]
	_kur(z, "demirmaden")
	denetle(I.zincir(y, "demirci").size() == 1 and K.atolye_kar(y, "demirci") > tek, "maden demirciyi besler")
	var yari := K.atolye_kar(y, "demirci")
	denetle(K.kervan_kur(y) == "", "kervan")
	var k: Dictionary = K.kervanlar()[-1]
	denetle(K.Ticaret.rota_ver(k, y["ad"], z["ad"]) == "" and K.atolye_kar(y, "demirci") > yari, "kervan hattı zinciri güçlendirir")
	var z2: Dictionary = _sehirler().filter(func(q): return q != y and q != z)[0]
	_kur(z2, "demirmaden")
	denetle(is_equal_approx(I.zincir(y, "demirci")[0]["pay"], 0.2), "en iyi halka seçilir")
	z2.erase("atolye")
	I.durum(z)["duruk"] = 3
	denetle(I.zincir(y, "demirci").is_empty(), "duran maden beslemez")
	I.durum(z)["duruk"] = 0
	z.erase("atolye")
	denetle(I.zincir(y, "demirci").is_empty(), "maden kapanınca zincir kopar")
	K.ordular.erase(k)

func _maden() -> void:
	_temizle()
	var y: Dictionary = _sehirler()[0]
	_bol(y)
	_kur(y, "komurocak")
	var e: Dictionary = I.durum(y)
	var sakin := K.atolye_kar(y, "komurocak")
	for i in 400:
		_bol(y)
		I.gunluk()
		denetle(int(e["duruk"]) == 0, "temkinli ocak göçmez") if int(e["duruk"]) > 0 else null
	e["ustalik"] = 0.0
	e["derin"] = true
	_bol(y)
	denetle(K.atolye_kar(y, "komurocak") > sakin, "derin kazı kazandırır")
	var gocuk := 0
	for i in 600:
		_bol(y)
		e["isci"] = 4
		I.gunluk()
		if int(e["duruk"]) == I.GOCUK_GUN:
			gocuk += 1
			denetle(int(e["isci"]) == 3 and K.atolye_adet(y, "komurocak") == 0 and K.atolye_kar(y, "komurocak") == 0, "göçükte üretim durur")
	denetle(gocuk >= 5 and gocuk <= 30, "göçük seyrek: %d" % gocuk)

func _mal() -> void:
	_temizle()
	var y: Dictionary = _sehirler()[0]
	_kur(y, "dokuma")
	var e: Dictionary = I.durum(y)
	e["mal_al"] = true
	var deger := 0.0
	var kar := 0.0
	for i in 20:
		_bol(y)
		kar += K.atolye_kar(y, "dokuma")
		var giren := I.gunluk()
		denetle(giren == 0, "mal alınca kasaya altın girmez") if i == 0 or giren != 0 else null
	_bol(y)
	deger = int(e["ambar"].get("kumas", 0)) * K.fiyat(y, "kumas")
	denetle(deger > kar * 0.8 and deger < kar * 1.25, "mal payı kâra yakın: %d / %d" % [deger, kar])
	var o: Dictionary = K.oyuncu()
	K.yuk(o).clear()
	var n: int = e["ambar"]["kumas"]
	denetle(I.ambardan_al(y, "kumas") == n and int(K.yuk(o)["kumas"]) == n and not e["ambar"].has("kumas"), "ambardan yüke")
	# Kendi girdini vermek, aynı pazardan alıp vermeye değmez
	e["mal_al"] = false
	_bol(y)
	denetle(K.satis_fiyati(y, "yun") * 1.05 <= K.alis_fiyati(y, "yun"), "al-ver sömürüsü yok")
	K.yuk(o)["yun"] = 8
	denetle(I.ambara_koy(y, "yun", 99) == 8 and not K.yuk(o).has("yun"), "ambara girdi")
	denetle(I.ambara_koy(y, "kumas", 5) == 0, "ambara yalnız girdi konur")
	y["stok"]["yun"] = 0.0
	denetle(K.atolye_adet(y, "dokuma") == 4, "ambar pazar boşken üretimi sürdürür")
	I.gunluk()
	denetle(int(e["ambar"]["yun"]) == 4 and y["stok"]["yun"] == 0.0, "önce ambar tükenir")
	# Dolu ambarda pay yanmaz
	e["mal_al"] = true
	e["ambar"] = {"kumas": 60}
	e["birikim"] = 0.0
	_bol(y)
	var bekle := K.atolye_kar(y, "dokuma")
	denetle(absi(I.gunluk() - bekle) <= 1 and int(y["atolye_giren"]) > 0 and int(e["ambar"]["kumas"]) == 60, "dolu ambar altın öder")
	# Ambar doldurup satma sömürüsü: pazarı boşaltıp ambara koymak zarar ettirir
	e["ambar"] = {}
	y["stok"]["yun"] = 40.0
	K.yuk(o).clear()
	o["katir"] = 20
	var once: int = K.altin
	var alinan := 0
	while alinan < 38 and K.mal_al(y, "yun") == "":
		alinan += 1
	I.ambara_koy(y, "yun", 99)
	denetle(alinan > 20 and I.ambar_degeri(y) < once - K.altin, "ambar satışı kazandırmaz: %d adet, %d < %d" % [alinan, I.ambar_degeri(y), once - K.altin])
	var stok_once: float = y["stok"]["yun"]
	var altin: int = K.altin
	K.atolye_sat(y)
	denetle(is_equal_approx(y["stok"]["yun"], stok_once + alinan), "dökülen mal pazara döner")
	denetle(K.altin > altin + 840 and not y.has("isletme"), "satışta ambar da değerlenir")

func _sinir() -> void:
	_temizle()
	var l := _sehirler()
	for i in 3:
		denetle(K.atolye_kur(l[i], "bira") == "", "üç işletme")
	denetle(K.atolye_kur(l[3], "bira") != "", "acemi tüccar üçte kalır")
	K.yetenek["ticaret"] = 130.0
	denetle(I.azami() == 6 or K.yetenek_al("ticaret") < 120, "ticaret sınırı yükseltir: %d" % I.azami())
	K.yetenek["ticaret"] = 0.0

func _kayit() -> void:
	_temizle()
	var y: Dictionary = _sehirler()[0]
	_kur(y, "kuyumcu")
	var e: Dictionary = I.durum(y)
	e["isci"] = 6
	e["ustalik"] = 33.0
	e["ambar"] = {"gumus": 5}
	var ad: String = y["ad"]
	denetle(K.kaydet() and K.yukle(YUVA), "kaydet")
	y = K.yerlesim_bul(ad)
	denetle(y["atolye"] == "kuyumcu" and int(I.durum(y)["isci"]) == 6 and I.durum(y)["ambar"] == {"gumus": 5}, "kayda geçer")
	y["isletme"] = {"isci": 900, "ustalik": NAN, "ambar": {"yok": 3, "gumus": -4, "bal": "x"}, "duruk": 99, "derin": 1}
	denetle(K.kaydet() and K.yukle(YUVA), "bozuk kayıt")
	y = K.yerlesim_bul(ad)
	e = I.durum(y)
	denetle(int(e["isci"]) == 8 and e["ustalik"] == 0.0 and e["ambar"].is_empty() and int(e["duruk"]) == 4 and e["derin"] == false, "bozuk ayrıntı ayıklanır")
	# 0.60 kaydı: yalnız tür var
	y.erase("isletme")
	y["atolye"] = "dokuma"
	_bol(y)
	var r := K.fiyat(y, "kumas") / 95.0 * 70.0 - 0.55 * 70.0 * K.fiyat(y, "yun") / 30.0 - 10.0
	denetle(K.atolye_kar(y, "dokuma") == roundi(maxf(0.0, r) * (1.0 + K.perk("atolye_kar"))), "eski işletmenin kârı aynı")
	y["atolye"] = "bilinmeyen"
	denetle(K.kaydet() and K.yukle(YUVA) and not K.yerlesim_bul(ad).has("atolye"), "bilinmeyen tür düşer")

## Gerçek pazar akışıyla kurulan işletmelerin geri ödeme süresi
func _geri_odeme() -> void:
	_temizle()
	var toplam := {}
	var turler: Array = K.ATOLYELER.keys()
	var gun := 60
	var yerler := {}
	for i in turler.size():
		var t: String = turler[i]
		var uygun: Array = _sehirler().filter(func(y): return not y.has("atolye") and I.yer_engeli(y, t) == "")
		if uygun.is_empty():
			continue
		uygun.sort_custom(func(a, b): return K.atolye_kar(a, t) > K.atolye_kar(b, t))
		_kur(uygun[0], t)
		yerler[t] = uygun[0]
	for g in gun:
		K.saat += 24.0
		K._pazar_gunu()
		I.gunluk()
		for t in yerler:
			toplam[t] = int(toplam.get(t, 0)) + int(yerler[t].get("atolye_son", 0))
	for t in yerler:
		var gunluk: float = toplam[t] / float(gun)
		print("  %-11s günde %5.1f · %4.0f günde öder" % [t, gunluk, K.ATOLYELER[t][3] / maxf(gunluk, 0.01)])
		denetle(gunluk > 0.0 and gunluk < 150.0, "%s ne ölü ne de para basar: %.1f" % [t, gunluk])

func _arayuz() -> void:
	_temizle()
	var e := HaritaArayuz.new()
	add_child(e)
	e.set_process(false)
	var y: Dictionary = _sehirler()[0]
	e._atolye_penceresi(y)
	denetle(e.pencere_acik(), "kurma penceresi")
	for t in K.ATOLYELER:
		_kur(y, t)
		_bol(y)
		I.durum(y)["mal_al"] = true
		I.durum(y)["derin"] = true
		e._atolye_penceresi(y)
		denetle(e.pencere_acik() and e.find_children("*", "Button", true, false).size() >= 6, "yönetim penceresi " + t)
