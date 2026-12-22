extends Node
## 0.68: casus tutma, görevler, yakalanma, karşı istihbarat, yabancı casus, komplo, kayıt.
const YUVA := 902068
const C := preload("res://kod/kampanya/casusluk.gd")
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
	seed(68)
	K.savaslar.clear()
	var a: int = K.altin
	C.gunluk()
	denetle(K.altin == a and C.haftalik() == 0, "casussuz oyun aynı")
	_tutma()
	_gorevler()
	_yakalanma()
	_yabanci()
	_komplo()
	_kayit()
	_inceleme()
	await _pencere()
	K.kayit_sil(YUVA)
	print("CASUS · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _casus(beceri := 5) -> Dictionary:
	var d: Dictionary = C.durum()
	var c := {"no": d.no, "ad": "Deneme %d" % d.no, "kilik": "mumcu", "beceri": beceri, "tecrube": 0, "gorev": "", "k": -1, "hedef": "", "bitis": 0, "esir": -1}
	d.casuslar.append(c)
	d.no += 1
	return c

func _tutma() -> void:
	var s: Array = K.yerlesimler.filter(func(y): return y.tur == "sehir")
	var adayli: Array = s.filter(func(y): return not C.aday(y).is_empty())
	denetle(adayli.size() >= 10 and adayli.size() < 32, "çoğu şehirde aday (%d/32)" % adayli.size())
	denetle(C.aday(adayli[0]) == C.aday(adayli[0]) and C.aday(K.yerlesimler.filter(func(y): return y.tur == "koy")[0]).is_empty(), "aday sabit, köyde yok")
	K.altin = 10
	denetle(C.tut(adayli[0]) != "", "parasız casus olmaz")
	K.altin = 5000
	for y in adayli:
		C.tut(y)
	denetle(C.durum().casuslar.size() == C.azami() and C.haftalik() > 0, "sınıra kadar")
	denetle(C.birak(C.durum().casuslar[0].no) == "" and C.durum().casuslar.size() == C.azami() - 1, "yol verme")
	C.durum().casuslar.clear()

func _gorevler() -> void:
	K.altin = 9000
	var c := _casus()
	denetle(C.yolla(c.no, "rapor", K.oyuncu_krallik) != "" and C.yolla(c.no, "yok", 1) != "" and C.yolla(c.no, "plan", 1, "Yok") != "", "geçersiz görev")
	for g in C.GOREVLER:
		var h: Array = C.hedefler(g, 1)
		denetle(not h.is_empty(), "hedef var " + g)
		c.gorev = ""
		var st: String = K.statu
		K.statu = "kral" if g == "nifak" else st
		denetle(C.yolla(c.no, g, 1, h[0][1]) == "" and c.gorev == g and C.yolla(c.no, g, 1, h[0][1]) != "", "yollandı " + g)
		K.statu = st
	c.gorev = ""
	# Etkiler
	var lord: Dictionary = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik == 1 and o.get("lord_no", 0) == 1)[0]
	denetle(not K.Kesif.gorunen_ordular().has(lord.id), "uzak ordu görünmez")
	c.merge({"gorev": "rapor", "k": 1, "hedef": ""}, true)
	denetle(C._basari(c) != "" and C.raporlu(1) and K.Kesif.gorunen_ordular().has(lord.id), "rapor orduları gösterir")
	var y: Dictionary = K.yerlesim_bul(C.hedefler("plan", 1)[0][1])
	var s: float = K.sur_carpani(y)
	c.merge({"gorev": "plan", "k": 1, "hedef": y.ad}, true)
	C._basari(c)
	denetle(K.sur_carpani(y) < s and K.sur_carpani(y) >= 1.0, "plan surları zayıflatır (%.2f → %.2f)" % [s, K.sur_carpani(y)])
	var g0: int = K.toplam(K.garnizon(y))
	var r0: float = K.refah(y)
	c.merge({"gorev": "ambar", "k": 1, "hedef": y.ad}, true)
	C._basari(c)
	denetle(K.toplam(K.garnizon(y)) < g0 and K.refah(y) < r0, "ambar")
	var i0: float = K.ikna_sansi(lord)
	c.merge({"gorev": "nifak", "k": 1, "hedef": lord.ad}, true)
	C._basari(c)
	denetle(K.ikna_sansi(lord) > i0 + 0.1, "nifak")
	var cikan := 0
	for i in 30:
		K.savaslar.clear()
		c.merge({"gorev": "soylenti", "k": 1, "hedef": ""}, true)
		C._basari(c)
		cikan += K.savaslar.size()
	denetle(cikan > 8 and cikan < 26, "söylenti bazen savaş çıkarır (%d/30)" % cikan)
	K.savaslar.clear()
	K.saat += 24.0 * 30
	C.gunluk()
	denetle(not C.raporlu(1) and C.plan_carpani(y) == 1.0 and C.nifak_payi(lord.ad) == 0.0, "etkiler söner")
	c.gorev = ""

func _yakalanma() -> void:
	var c := _casus(1)
	for g in C.GOREVLER:
		denetle(C.sans(c, g, 2) >= 0.1 and C.sans(c, g, 2) < C.sans(C.durum().casuslar[0], g, 2), "beceri olasılığı artırır " + g)
	var esir := 0
	var basari := 0
	for i in 200:
		c.merge({"gorev": "ambar", "k": 2, "hedef": C.hedefler("ambar", 2)[0][1], "esir": -1}, true)
		var t: int = c.tecrube
		C.durum().yangin.clear()
		C._sonuc(c)
		esir += int(c.esir >= 0)
		basari += int(c.tecrube > t)
		c.beceri = 1
		c.tecrube = 0
	denetle(esir > 25 and esir < 110 and basari > 40, "yakalanma payı (%d esir, %d başarı)" % [esir, basari])
	c.esir = 2
	K.altin = 0
	denetle(C.kurtar(c.no) != "", "parasız kurtarma")
	K.altin = 1000
	denetle(C.kurtar(c.no) == "" and c.esir == -1 and K.altin == 1000 - C.kurtarma_bedeli(c), "kurtarma")
	# Ücret ödenmezse gider
	K.altin = 0
	var n: int = C.durum().casuslar.size()
	while K.gun() % 7 != 0:
		K.saat += 24.0
	C.gunluk()
	denetle(C.durum().casuslar.size() == n - 1 and K.altin == 0, "ücretsiz casus gider")

func _yabanci() -> void:
	K.altin = 2000
	var y: Dictionary = K.yerlesimler.filter(func(a): return a.tur == "sehir" and a.krallik == 0)[0]
	y.sahip = "Sen"
	var d: Dictionary = C.durum()
	for x in [[0, 0], [3, 0]]:
		d.karsi = x[0]
		for i in 150:
			d.yabanci = {}
			d.yabanci_gun = 0
			C._yabanci_gunu()
			x[1] += int(not d.yabanci.is_empty())
			y.refah = 4000.0
			K.altin = 2000
		if x[0] == 0:
			denetle(x[1] < 40, "gözsüz sarayda casus az yakalanır (%d)" % x[1])
		else:
			denetle(x[1] > 100, "her kapıda adam (%d)" % x[1])
	for ne in ["cevir", "fidye", "gonder", "sus"]:
		d.yabanci = {"k": 3, "ad": "X", "gun": K.gun()}
		denetle(C.yabanci_karar(ne) == "" and d.yabanci.is_empty(), "karar " + ne)
	denetle(C.yabanci_karar("cevir") != "" and C.raporlu(3), "çevrilen casus haber verir")
	d.yabanci = {"k": 3, "ad": "X", "gun": K.gun() - 9}
	C._yabanci_gunu()
	denetle(d.yabanci.is_empty(), "kararsız kalınca kaçar")

func _saray() -> Array:
	K.krallik_kur("Hisar")
	var s: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir").slice(0, 3)
	for q in s:
		q.sahip = "Sen"
		q.krallik = K.OYUNCU_K
	K.Yonetim.kur("Hisar", s[0].ad, "feodal")
	var l: Array = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik != K.OYUNCU_K and o.get("lord_no", 0) > 2).slice(0, 5)
	for o in l:
		o.krallik = K.OYUNCU_K
		K.Soylular.kayit(o.ad).bag = 50.0
	return l

func _komplo() -> void:
	var l := _saray()
	var d: Dictionary = C.durum()
	d.komplo_gun = 0
	for i in 200:
		C._komplo_gunu()
	denetle(d.komplo.is_empty(), "küskün lord yoksa komplo yok")
	K.Soylular.kayit(l[0].ad).bag = 15.0
	for i in 200:
		if d.komplo.is_empty():
			C._komplo_gunu()
	denetle(not d.komplo.is_empty() and d.komplo.supheli.size() >= 5, "küskün lord varsa komplo çıkar")
	d.komplo.lord = l[0].ad  # elebaşı rastgele, deneme için sabit
	var p: Dictionary = d.komplo.duplicate(true)
	K.altin = 1000
	while d.komplo.supheli.size() > 1:
		denetle(C.sorgu() == "" and d.komplo.supheli.has(l[0].ad), "sorgu haini elemez")
	denetle(K.altin >= 400 and C.sorgu() != "", "sorgu sonlu (%d altın kaldı)" % K.altin)
	# Yanlış suçlama
	d.komplo = p.duplicate(true)
	var m: float = K.taht.mesruiyet
	denetle(C.sucla(l[1].ad) != "" and K.taht.mesruiyet < m and d.komplo.is_empty() and K.Soylular.kayit(l[1].ad).ihsan < -20.0, "yanlış suçlama")
	# Doğru suçlama
	d.komplo = p.duplicate(true)
	var y: Dictionary = K.yerlesimler.filter(func(q): return q.sahip == "Sen" and q.tur == "sehir")[1]
	y.sahip = l[0].ad
	denetle(C.sucla(l[0].ad) == "" and y.sahip == "Sen" and K.Soylular.lord(l[0].ad).is_empty(), "hain sürülür")
	# Gönlü alınan vazgeçer
	d.komplo = {"lord": l[2].ad, "tur": "halk", "gun": K.gun(), "supheli": [l[2].ad, l[3].ad], "ipucu": 0}
	K.Soylular.kayit(l[2].ad).bag = 60.0
	C._komplo_gunu()
	denetle(d.komplo.is_empty(), "gönlü alınan hain vazgeçer")
	# Gerçekleşen komplolar
	K.Soylular.kayit(l[2].ad).bag = 20.0
	K.Maliye.durum().kasa = 900
	K.destek = 60
	for t in C.KOMPLOLAR:
		d.komplo = {"lord": l[2].ad, "tur": t, "gun": K.gun() - 16, "supheli": [l[2].ad], "ipucu": 0}
		C._komplo_gunu()
		denetle(d.komplo.is_empty(), "komplo olur " + t)
	denetle(K.Maliye.durum().kasa == 603 and K.destek == 46 and l[2].krallik != K.OYUNCU_K, "komploların sonucu")

func _kayit() -> void:
	C.durum().casuslar.clear()
	var c := _casus(3)
	c.merge({"gorev": "plan", "k": 2, "hedef": "X", "bitis": K.gun() + 3}, true)
	C.durum().rapor[4] = K.gun() + 5
	C.durum().komplo = {"lord": "A", "tur": "kasa", "gun": K.gun(), "supheli": ["A", "B"], "ipucu": 1, "esik": 60.0}
	var once: Dictionary = K.casusluk.duplicate(true)
	denetle(K.kaydet() and K.yukle(), "kayıt")
	for k in once:
		denetle(K.casusluk[k] == once[k], "geri yüklendi %s: %s | %s" % [k, once[k], K.casusluk[k]])
	for bozuk in [null, 5, {"casuslar": [1, {"ad": 3}, {"ad": "A", "beceri": NAN, "gorev": "yok", "esir": 99}], "karsi": 77, "rapor": {"x": 1, 2: INF}, "yabanci": {"k": 1}, "komplo": {"lord": "A", "tur": "kasa", "supheli": []}}, {"casuslar": {}, "plan": []}]:
		var t := C.dogrula(bozuk)
		denetle(t.karsi in [0, 1, 2, 3] and t.yabanci.is_empty() and t.komplo.is_empty() and t.casuslar.all(func(x): return x.gorev == "" and x.esir == -1 and x.beceri == 1), "bozuk %s" % [bozuk])

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	K.casusluk = {}
	K.altin = 5000
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	var y: Dictionary = K.yerlesimler.filter(func(q): return not C.aday(q).is_empty())[0]
	ui._taverna_penceresi(y)
	denetle(_bas(ui, "Casus tut") and C.durum().casuslar.size() == 1, "tavernadan casus")
	Klan.ac(ui, "uyeler")
	denetle(_bas(ui, "Casuslar"), "klandan casusluk")
	denetle(_bas(ui, "Görev ver") and _bas(ui, "Seç") and _bas(ui, "Seç") and _bas(ui, "Yolla") and C.durum().casuslar[0].gorev == "rapor", "pencereden görev")
	denetle(_bas(ui, "Geri çağır") and C.durum().casuslar[0].gorev == "", "geri çağırma")
	denetle(_bas(ui, "25 altın") and C.durum().karsi == 1, "karşı istihbarat")
	C.durum().yabanci = {"k": 3, "ad": "X", "gun": K.gun()}
	var ls: Array = K.Soylular.lordlar().map(func(o): return o.ad)
	C.durum().komplo = {"lord": ls[0], "tur": "halk", "gun": K.gun(), "supheli": ls, "ipucu": 0}
	ui._casus_penceresi()
	denetle(_bas(ui, "Hizmetkârları") and C.durum().komplo.ipucu == 1, "pencereden sorgu")
	denetle(_bas(ui, "Buyur") and C.durum().yabanci.is_empty(), "pencereden karar")
	# Onaydan önce kareler geçer: eski pencere gerçekten silinmişken de geri dönülmeli
	for x in [["Suçla", "Suçla"], ["Yol ver", "Yol ver"]]:
		_bas(ui, x[0])
		await get_tree().process_frame
		await get_tree().process_frame
		denetle(_bas(ui, x[1]), "onay " + x[0])
		await get_tree().process_frame
		denetle(ui._pencere != null and ui._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "Yok" or b.text == "25 altın"), "onaydan sonra Casusluk açık " + x[0])
	denetle(C.durum().komplo.is_empty() and C.durum().casuslar.is_empty(), "onaylar uygulandı")
	# Üç teklifli tavernada Geri düğmesi ekranda kalır
	var boy: float = ui.get_viewport_rect().size.y
	var tasan := 0
	for t in K.yerlesimler.filter(func(q): return q.tur == "sehir" and not C.aday(q).is_empty()):
		t.yoldas = "Kaya" if t.get("yoldas", "") == "" else t.yoldas
		ui._taverna_penceresi(t)
		await get_tree().process_frame
		await get_tree().process_frame
		for b in ui._pencere.find_children("*", "Button", true, false):
			if b.text == "Geri" and b.get_global_rect().end.y > boy:
				tasan += 1
	denetle(tasan == 0, "tavernada Geri ekranda (%d taşan)" % tasan)
	ui.free()

## İncelemede bulunan hatalar
func _inceleme() -> void:
	K.casusluk = {}
	K.altin = 5000
	var c := _casus(5)
	var d: Dictionary = C.durum()
	denetle(C.hedefler("nifak", 2).size() > 8, "bütün lordlar hedef olabilir")
	var st: String = K.statu
	K.statu = "vasal"
	denetle(C.yolla_engeli(c, "nifak", 2, C.hedefler("nifak", 2)[0][1]) != "", "nifak kral ister")
	K.statu = st
	# Aynı ambara ikinci kez
	var yer: String = C.hedefler("ambar", 2)[0][1]
	var c2 := _casus(5)
	denetle(C.yolla(c.no, "ambar", 2, yer) == "" and C.yolla_engeli(c2, "ambar", 2, yer) != "", "yolda casus varken ikincisi gitmez")
	var gz: Dictionary = K.garnizon(K.yerlesim_bul(yer))
	gz.merge({"piyade": 10, "suvari": 1}, true)
	C._basari(c)
	c.gorev = ""
	denetle(gz.piyade == 8 and gz.suvari == 1 and C.yolla_engeli(c2, "ambar", 2, yer) != "", "yangın kaybı ve bekleme")
	# Söylenti müttefiki seçmez
	K.savaslar.clear()
	var once: int = C._kavga_adayi(1)
	K.muttefik = once
	K.ittifak_sonu = K.gun() + 20
	denetle(once >= 0 and C._kavga_adayi(1) != once, "müttefik kavgaya sokulmaz")
	K._ittifak_sil()
	# Kasadan ücret, günlük karşı istihbarat
	K.altin = 0
	K.Maliye.durum().kasa = 5000
	K.Maliye.durum().kasadan = true
	while K.gun() % 7 != 0:
		K.saat += 24.0
	d.yabanci_gun = K.gun() + 90
	C.gunluk()
	denetle(d.casuslar.size() == 2 and K.Maliye.durum().kasa == 5000 - 120, "casus ücreti kasadan")
	K.Maliye.durum().kasa = 0
	for i in [1, 2, 3]:
		K.altin = 1000
		d.karsi = i
		for g in 7:
			K.saat += 24.0
			d.yabanci_gun = K.gun() + 90
			C.gunluk()
		denetle(K.altin == 1000 - C.KARSI[i][1] - 120, "günlük karşı istihbarat %d (%d)" % [i, K.altin])
	K.altin = 0
	var oldu: int = K.olaylar.size()
	d.casuslar.clear()
	K.saat += 24.0
	C.gunluk()
	denetle(d.karsi == 0 and K.olaylar.any(func(x): return "karşı istihbarat adamların dağıldı" in str(x)), "dağılma haberi (%d)" % oldu)
	# Hain her zaman en küskün değil
	var ls: Array = K.Soylular.lordlar().map(func(o): return o.ad)
	while ls.size() < 3:
		var o: Dictionary = K.ordular.filter(func(q): return q.tur == "lord" and q.krallik != K.OYUNCU_K and q.lord_no > 2)[0]
		o.krallik = K.OYUNCU_K
		ls.append(o.ad)
	for i in ls.size():
		K.Soylular.kayit(ls[i]).bag = 20.0 if i == 0 else 58.0
	var say := {}
	for i in 300:
		var h := C._hain_sec(ls)
		say[h] = say.get(h, 0) + 1
	denetle(say.get(ls[0], 0) > 80 and say.get(ls[0], 0) < 240 and say.size() >= 3, "hain dağılımı %s" % say)
	# Hoşgörü süresi taht kurulunca başlar
	var tk: Dictionary = K.taht
	K.taht = {}
	d.komplo_gun = 0
	C._komplo_gunu()
	denetle(d.komplo_gun >= K.gun() + 20, "komplo süresi")
	K.taht = tk
