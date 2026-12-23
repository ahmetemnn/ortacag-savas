extends Node
## 0.90 alfa: yeni oyundan zafere ve devamına tam akış. Her kapı oyunun kendi işleviyle geçilir; yalnız asker ve altın
## hızlandırılır. Her durakta kayıt/yükleme yapılır, ana pencereler açılır, harita gerçek yapay zekâyla ilerler.
const YUVA := 902140
var K := Kampanya
var h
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
	for bas in ["lord", "parali", "tuccar", "haydut"]:
		await _yol(bas)
	K.kayit_sil(YUVA)
	print("ALFA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _harita() -> void:
	if h != null:
		h.queue_free()
		await get_tree().process_frame
	h = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	h._arayuz.set_process(false)
	await get_tree().process_frame

func _gun(n: int) -> void:
	for g in n:
		for i in 12:
			K.saat_ekle(2.0)
			for d in K.ordular.duplicate():
				if d["tur"] != "oyuncu":
					h._yz(d, 2.0, true)
		await get_tree().process_frame

func _guclen(n := 90) -> void:
	K.altin = maxi(K.altin, 12000)
	K.yiyecek = 500.0
	K.moral = 80.0
	K.can_yuzde = 100.0
	K.oyuncu()["birlik"] = {"piyade": n / 2, "okcu": n / 4, "suvari": n - n / 2 - n / 4, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())

## Durak: kaydet, yükle, haritayı yeniden kur, ana pencereleri aç
func _durak(ad: String) -> void:
	var statu: String = K.statu
	var altin: int = K.altin
	var yer: int = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size()
	denetle(K.kaydet() and K.yukle(YUVA) and K.statu == statu and K.altin == altin and K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size() == yer, "%s: kayıt ve yükleme" % ad)
	await _harita()
	var a = h._arayuz
	for s in Klan.SEKMELER:
		Klan.ac(a, s[0])
		await get_tree().process_frame
		denetle(a.pencere_acik(), "%s: klan/%s" % [ad, s[0]])
	for f in [a.karakter_penceresi, a.envanter_penceresi, a._ordu_penceresi, a._krallik_penceresi, a.ZaferArayuz.ac.bind(a), a.KanunArayuz.ac.bind(a)]:
		f.call()
		await get_tree().process_frame
		denetle(a.pencere_acik(), "%s: pencere %s" % [ad, f.get_method()])
	a._pencere_kapat()

func _yaninda(y: Dictionary) -> void:
	K.oyuncu()["konum"] = K.kapi_onu(y)
	K.oyuncu()["yol"] = PackedVector2Array()

## Kuşatma kampından hücuma: gerçek düğme yolu
func _al(y: Dictionary) -> bool:
	_guclen()
	_yaninda(y)
	y["garnizon"] = {"piyade": 4, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	y.erase("garnizon_kadro")
	var e: String = K.Kusatma.kur(y)
	if e != "":
		denetle(false, "%s kuşatılamadı: %s" % [y["ad"], e])
		return false
	for i in 60:
		K.saat_ekle(1.0)
		K.Kusatma.ilerle(1.0)
		if not K.Kusatma.etkin() or K.Kusatma.hucum_engeli(y) == "" and i > 24:
			break
	h.kusatma_sec(y, "otomatik")
	h._arayuz._pencere_kapat()
	K.oyuncu()["kacis"] = 0.0
	return y["sahip"] == "Sen"

func _surlu(k: int) -> Array:
	return K.yerlesimler.filter(func(y): return y["tur"] != "koy" and K.yer_krallik(y) == k)

func _yol(bas: String) -> void:
	seed(90)
	K.yeni_oyun(bas, 0 if bas == "lord" else -1, false)
	await _harita()
	denetle(K.toplam(K.oyuncu()["birlik"]) > 0 and K.yiyecek > 0.0, bas + ": başlangıç ordusu ve azığı")
	await _durak(bas + " başlangıç")
	await _gun(3)
	# İlk adımlar: pazar, asker, iş ilanı
	var dost: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == ("koy" if bas == "haydut" else "sehir") and (bas == "haydut" or not K.oyuncuya_dusman(K.yer_krallik(y))))[0]
	_yaninda(dost)
	h._arayuz.yerlesim_ac(dost)
	await get_tree().process_frame
	denetle(h._arayuz.pencere_acik(), bas + ": yerleşim penceresi")
	_guclen(20)
	K.oyuncu()["birlik"]["piyade"] = 0
	K.kademe_esitle(K.oyuncu())
	dost["gonullu"] = {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	denetle(K.asker_al(dost, "piyade") == "", bas + ": asker alınır")
	# Hizmet ya da af yolu
	if bas == "haydut":
		K.altin = 20000
		denetle(K.Kanun.genel_af(1) == "" and K.statu == "bagimsiz", "haydut affedilir")
	if K.statu == "bagimsiz":
		var k := 1 if bas == "haydut" else 3  # eski hayduda yalnız affeden saray iş verir
		denetle(K.parali_ol(k) == "" and K.ayril() == "", bas + ": sözleşme yapılır, bozulur")
		K.un = maxi(K.un, K.KRALLIK_UN)
		denetle(K.savas_ilan_et(5) == "", bas + ": savaş açar")
		# İlk kale: krallık
		denetle(_al(_surlu(5)[0]) and K.statu == "kral", bas + ": ilk kaleyle krallık kurulur")
	else:
		K.savaslar = [[K.oyuncu_krallik, 5, K.gun(), 0, 0]]
		denetle(_al(_surlu(5)[0]) and K.statu == "vasal", bas + ": vasal toprak alır")
		K.un = mini(K.un, K.TAC_UN - 1)
		denetle(K.ayril() != "" and K.statu == "vasal", bas + ": ünü yetmeyen taç takamaz")
		_guclen()
		K.un = K.TAC_UN
		denetle(K.ayril() == "" and K.statu == "kral", bas + ": toprakla ayrılan krallık kurar")
	await _durak(bas + " krallık")
	# Taht ve taç
	var b: Dictionary = K.Yonetim.baskent_adaylari()[0]
	denetle(K.Yonetim.kur("Alfa Krallığı", b["ad"], "feodal") == "", bas + ": taht kurulur")
	_guclen()
	_yaninda(b)
	denetle(K.Yonetim.tac_giy() == "", bas + ": taç giyilir")
	await _gun(2)
	# Fetih: üç ülkede eyalet
	for k in [5, 6, 4]:
		K.iliski[k] = -40
		if not K.savasta(K.OYUNCU_K, k):
			K.savas_ilan(K.OYUNCU_K, k)
		for y in _surlu(k).slice(0, 10 if k == 5 else 9):
			if K.savasta(K.OYUNCU_K, k):
				_al(y)
	var bizim: Array = K.Zafer.bizim_yerler().filter(func(y): return y["tur"] != "koy")
	denetle(bizim.size() >= 24, "%s: fetihler tutulur (%d)" % [bas, bizim.size()])
	await _durak(bas + " fetih")
	_guclen()
	var I := K.Imparatorluk
	for e in I.N:
		K.altin = 20000
		I.kur(e)
	denetle(I.eyaletler().size() >= 3, "%s: eyaletler (%s)" % [bas, I.eyaletler()])
	K.Yonetim.durum()["mesruiyet"] = 70.0
	denetle(I.ilan_et() == "", bas + ": imparatorluk")
	# Eksik kalan surlu yerler
	for k in range(8):
		if K.Zafer.sartlar("fetih").all(func(s): return s[1] >= s[2]):
			break
		if K.yasiyor(k):
			if not K.savasta(K.OYUNCU_K, k):
				K.savas_ilan(K.OYUNCU_K, k)
			for y in _surlu(k):
				if K.Zafer.sartlar("fetih").all(func(s): return s[1] >= s[2]):
					break
				if K.savasta(K.OYUNCU_K, k):
					_al(y)
	K.Zafer.gunluk()
	denetle(K.Zafer.kazandi("fetih"), "%s: fetih zaferi %s" % [bas, K.Zafer.sartlar("fetih")])
	h._arayuz._pencere_kapat()
	h._kesif_saat = 1.0
	h._kesif_adimi(K.oyuncu(), 0.1)
	await get_tree().process_frame
	denetle(K.Zafer.bekleyen() == "" and h._arayuz.pencere_acik(), bas + ": kutlama haritada açılır")
	h._arayuz._pencere_kapat()
	# Devam
	await _durak(bas + " zafer")
	denetle(K.Zafer.cag_baslat() == "", bas + ": Fırtına Çağı")
	_guclen()
	var g: int = K.gun()
	await _gun(12)
	denetle(K.gun() == g + 12 and K.Zafer.kazandi("fetih") and K.Zafer.bekleyen() == "", bas + ": zaferden sonra dünya sürer")
	await _durak(bas + " devam")
