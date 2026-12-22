extends Node
## 0.63: zümreler, vergi yükü, dilekçeler, suç, göç, öfke, ayaklanma ve kayıt.
const YUVA := 902063
var K := Kampanya
var H := Kampanya.Halk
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
	seed(63)
	K.savaslar.clear()
	_liste()
	var s: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir" and a.krallik == K.oyuncu_krallik)
	var y: Dictionary = s[0]
	for q in [s[0], s[1]]:
		q.sahip = "Sen"
		q.refah = 4000.0
		q.kamp_var = false
		q.garnizon = {"piyade": 20, "okcu": 12, "suvari": 0, "atli_okcu": 0}
	_notr(y)
	_zumre(y)
	_dilekce(y)
	_suc(y)
	_goc(y, s[1])
	_isyan(y)
	_kayip(s[1])
	_kayit(y.ad)
	_pencere(K.yerlesim_bul(y.ad))
	K.kayit_sil(YUVA)
	print("HALK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _temiz(y: Dictionary) -> Dictionary:
	y.erase("halk")
	y.erase("kent")
	y.vergi = 1
	y.binalar = {}
	y.erase("insaat")
	K.Yapi.durum(y)
	return H.durum(y)

func _liste() -> void:
	denetle(H.Dilekce.LISTE.size() >= 20, "dilekçe sayısı")
	for d in H.Dilekce.LISTE:
		var L: Dictionary = H.Dilekce.LISTE[d]
		denetle(H.ZUMRE.has(L.zumre) and L.secenekler.size() == 3, "dilekçe biçimi " + d)
		denetle(L.secenekler.any(func(x): return int(x[1].get("altin", 0)) >= 0), "bedelsiz yanıt " + d)
		for x in L.secenekler:
			denetle(H.etki_yazisi({"tur": "sehir", "refah": 4000.0, "ad": "x"}, x[1]) != "" , "etki yazısı " + d)

func _notr(y: Dictionary) -> void:
	_temiz(y)
	var g: int = K.vergi_geliri(y)
	for i in 40:
		for z in H.ZUMRE:
			H.durum(y)[z] = move_toward(H.durum(y)[z], H.hedef(y, z), 1.5)
	denetle(H.sadakat_payi(y) == 0.0 and g == 80 and K.vergi_geliri(y) == 80, "dokunulmayan şehir eskisi gibi")

func _zumre(y: Dictionary) -> void:
	var h := _temiz(y)
	denetle(H.yuk_sec(y, "soylu") == "" and K.vergi_geliri(y) == 85, "soylulara yük geliri artırır")
	denetle(H.hedef(y, "soylu") < H.KUSKUN and H.hedef(y, "halk") == 54.0, "yükün bedeli")
	denetle(H.yuk_sec(y, "olmaz") != "", "geçersiz yük")
	h.soylu = 20.0
	h.isci = 20.0
	y.insaat = {"tur": "kuyu", "kalan": 2}
	K._insaat_gunu()
	denetle(y.insaat.kalan == 2, "küskün işçi inşaatı durdurur")
	h.isci = 90.0
	K._son_gun = 3
	y.insaat = {"tur": "pazar", "kalan": 4}
	K._insaat_gunu()
	denetle(y.insaat.kalan == 2, "hoşnut işçi hızlanır")
	h.isci = 50.0
	y.vergi = 2
	denetle(H.hedef(y, "halk") < 50.0 and H.sadakat_payi(y) < 0.0, "yüksek vergi")

func _dilekce(y: Dictionary) -> void:
	var h := _temiz(y)
	K.altin = 5000
	for d in H.Dilekce.LISTE:
		for i in 3:
			h.dilekce = d
			var once: int = K.altin + H.bedel(y, H.Dilekce.LISTE[d].secenekler[i][1])
			denetle(H.yanitla(y, i) == "" and h.dilekce == "" and K.altin == once, "yanıt %s/%d" % [d, i])
			for z in H.ZUMRE:
				h[z] = 50.0
	h.dilekce = "yevmiye"
	K.altin = 0
	denetle(H.yanitla(y, 0) != "" and h.dilekce == "yevmiye", "parasız yanıt olmaz")
	denetle(H.yanitla(y, 7) != "", "olmayan seçenek")
	h.dilekce_gun = K.gun() - 8
	var o: float = h.isci
	H.gunluk()
	denetle(h.dilekce == "" and h.isci < o, "yanıtsız dilekçe kırar")
	h.dilekce_gun = K.gun()
	H.gunluk()
	denetle(H.Dilekce.LISTE.has(h.dilekce), "yeni dilekçe gelir")
	denetle(H.Dilekce.LISTE[h.dilekce].get("kosul", "") in ["", "baris", "suc", "kamp"], "koşul tutar (%s)" % h.dilekce)

func _suc(y: Dictionary) -> void:
	var h := _temiz(y)
	h.dilekce_gun = 99999
	K.altin = 1000
	y.kent.guvenlik = 60.0
	for i in 100:
		H._suc_gunu(y)
	denetle(K.altin == 1000, "güvenli şehirde suç yok")
	y.kent.guvenlik = 5.0
	for i in 200:
		H._suc_gunu(y)
	denetle(K.altin < 1000 and K.altin >= 0 and y.refah < 4000.0, "güvensiz şehirde suç (%d altın)" % K.altin)
	y.refah = 4000.0

func _goc(y: Dictionary, z: Dictionary) -> void:
	var h := _temiz(y)
	var h2 := _temiz(z)
	h.halk = 10.0
	for i in 30:
		H._goc_gunu(y, h)
	denetle(h.goc < -0.1 and h2.goc > 0.08 and h.goc >= -0.26, "göç bir şehirden ötekine (%.2f, %.2f)" % [h.goc, h2.goc])
	denetle(K.Yapi.hedef(y, "oran") < 1.0 and K.Yapi.hedef(z, "oran") > 1.0, "nüfusa yansır")

func _isyan(y: Dictionary) -> void:
	var h := _temiz(y)
	y.kent.sadakat = 10.0
	h.halk = 20.0
	var gun := 0
	while not H.isyanda(y) and gun < 40:
		H._ofke_gunu(y, h)
		gun += 1
	denetle(gun >= 7 and gun <= 15, "öfke birkaç uyarıdan sonra patlar (%d gün)" % gun)
	var o: Dictionary = H.isyancilar(y)
	denetle(not o.is_empty() and K.toplam(o.birlik) >= 14 and K.vergi_geliri(y) == 0, "isyancılar çıktı, vergi durdu")
	denetle(K.dusman_mi(K.oyuncu(), o) and not K.dusman_mi(K.ordular.filter(func(x): return x.tur == "lord")[0], o), "isyan oyuncunun meselesi")
	denetle(K.insaat_baslat(y, "kuyu") != "", "isyanda inşaat yok")
	H.ayaklan(y)
	denetle(K.ordular.filter(func(x): return x.has("ayaklanma")).size() == 1, "tek isyan")
	K.altin = 0
	denetle(H.uzlas(y) != "", "parasız uzlaşma olmaz")
	K.altin = 2000
	denetle(H.uzlas(y) == "" and K.altin < 2000 and not H.isyanda(y) and H.isyancilar(y).is_empty() and y.vergi == 0 and y.kent.sadakat >= 38.0, "uzlaşma")
	H.ayaklan(y)
	o = H.isyancilar(y)
	K.oyuncu_yendi(o)
	K.yenildi(o)
	denetle(not H.isyanda(y) and not K.ordular.has(o), "savaşla bastırma")
	H.ayaklan(y)
	y.garnizon = {"piyade": 200, "okcu": 50, "suvari": 0, "atli_okcu": 0}
	y.garnizon_kadro = K.Birlikler.dogrula({"ald_muhafiz": [40, 0, 0]})
	K.Birlikler.garnizon_kadrosu(y)
	H.garnizonla_dagit(y)
	denetle(not H.isyanda(y) and y.sahip == "Sen", "garnizon dağıtır")
	denetle(y.get("garnizon_kadro") is Dictionary and y.garnizon_kadro.has("ald_muhafiz"), "ocak askerleri milise dönüşmez")
	y.erase("garnizon_kadro")
	# Ayaklanan şehri düşman alırsa isyancı ortada kalmaz
	H.ayaklan(y)
	var eski: int = y.krallik
	K.yz_ele_gecir({"krallik": (eski + 1) % 8, "ad": "Test"}, y)
	denetle(not K.ordular.any(func(x): return x.has("ayaklanma")) and not y.has("halk"), "el değişince isyancılar dağılır")
	y.krallik = eski
	y.sahip = "Sen"
	K.ordular.append(K._ordu("haydut", "Çete", -1, y.konum + Vector2(20, 0), {"piyade": 5, "okcu": 0, "suvari": 0, "atli_okcu": 0}))
	denetle(H._kosul(y, "kamp"), "yakındaki çete dilekçe doğurur")
	K.ordular.pop_back()

func _kayip(y: Dictionary) -> void:
	var h := _temiz(y)
	H.ayaklan(y)
	h.isyan = K.gun() - H.ISYAN_SURE
	y.garnizon = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	if h.isyan <= 0:
		K.saat += 24.0 * 20
		h.isyan = K.gun() - H.ISYAN_SURE
	H.gunluk()
	denetle(y.sahip != "Sen" and not y.has("halk") and not y.has("kent") and H.isyancilar(y).is_empty(), "çözülmeyen isyan şehri kaybettirir (%s)" % y.sahip)

func _kayit(ad: String) -> void:
	var y: Dictionary = K.yerlesim_bul(ad)
	var h := _temiz(y)
	H.ayaklan(y)
	h.halk = 33.5
	h.yuk = "isci"
	h.son = "ozan"
	denetle(K.kaydet() and K.yukle(), "kayıt")
	y = K.yerlesim_bul(ad)
	denetle(H.isyanda(y) and y.halk.halk == 33.5 and y.halk.yuk == "isci" and y.halk.son == "ozan" and not H.isyancilar(y).is_empty(), "isyan geri yüklendi")
	for bozuk in [null, 3, {"halk": NAN, "yuk": 7, "goc": INF, "dilekce": "yok", "isyan": 1e12}, {"goc": "x"}, {}]:
		var z := {"tur": "sehir", "ad": "x", "halk": bozuk}
		H.dogrula(z)
		var t: Dictionary = H.durum(z)
		denetle(t.halk >= 0.0 and t.halk <= 100.0 and H.YUK.has(t.yuk) and absf(t.goc) <= 0.3 and t.dilekce == "" and t.isyan is int, "bozuk %s" % [bozuk])
	# İsyan ordusu kaybolmuşsa isyan kendiliğinden biter
	K.ordular.erase(H.isyancilar(y))
	H.gunluk()
	denetle(not H.isyanda(y), "ordusuz isyan biter")

func _pencere(y: Dictionary) -> void:
	var ui := HaritaArayuz.new()
	add_child(ui)
	K.altin = 3000
	var h := _temiz(y)
	h.dilekce = "ozan"
	h.dilekce_gun = K.gun()
	ui._sehir_yonet(y)
	var b: Array = ui._pencere.find_children("*", "Button", true, false).filter(func(q): return q.text == "Buyur")
	denetle(b.size() == 3, "dilekçe düğmeleri")
	b[0].pressed.emit()
	denetle(h.dilekce == "" and K.altin < 3000, "pencereden yanıt")
	for q in ui._pencere.find_children("*", "Button", true, false):
		if q.text == "Halka":
			q.pressed.emit()
			break
	denetle(h.yuk == "halk", "pencereden yük")
	H.ayaklan(y)
	ui._sehir_yonet(y)
	for q in ui._pencere.find_children("*", "Button", true, false):
		if q.text.begins_with("Uzlaş"):
			q.pressed.emit()
			break
	denetle(not H.isyanda(y), "pencereden uzlaşma")
	ui.yerlesim_ac(y)
	Klan.ac(ui, "topraklar")
	ui.free()
