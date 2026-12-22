extends Node
## 0.73: lord hafızası, saygı/korku/güven, rakiplik, sözler, konuşma, kayıt, pencere.
const YUVA := 902073
const H := preload("res://kod/kampanya/hafiza.gd")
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
	_yeni()
	_bos()
	_anilar()
	_sozler()
	_konus()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("HAFIZA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni() -> void:
	K.yeni_oyun("lord", 0, false)
	seed(73)
	K.altin = 5000

func _lordlar(k: int) -> Array:
	return K.ordular.filter(func(o): return o.tur == "lord" and o.krallik == k and o.lord_no > 2)

func _huylu(h: String) -> Dictionary:
	return K.ordular.filter(func(o): return o.tur == "lord" and o.krallik != 0 and o.lord_no > 2 and K.Soylular.huy(o.ad) == h)[0]

func _bos() -> void:
	var ad: String = _lordlar(3)[0].ad
	denetle(not H.tanir(ad) and H.ikna(ad) == 0.0 and H.gozunde(ad) == 1.0 and H.ruh(ad) == "yabanci" and H.ani_sozu(ad) == "", "tanınmayan lord etkisiz")
	H.bak(ad)
	H.selam(ad)
	H.gunluk()
	denetle(K.hafiza.is_empty(), "bakmak kayıt açmaz")

func _anilar() -> void:
	var l: Dictionary = _huylu("hirsli")
	var ad: String = l.ad
	K.oyuncu_yendi(l)
	denetle(H.bak(ad).yengi == 1 and H.bak(ad).korku == 10.0 and H.bak(ad).saygi == 5.0 and H.ani_sozu(ad) != "", "yenilgi hatırlanır")
	K.oyuncu_yendi(l)
	denetle(H.bak(ad).korku == 15.0, "tekrar eden olay azalır")
	K.oyuncu_yendi(l)
	denetle(H.rakip(ad) and H.ruh(ad) == "rakip" and H.ikna(ad) < 0.0, "üç yengi rakip yapar")
	var once: float = K.ikna_sansi(l)
	K.esir_al(l)
	K.esir_birak(l)
	denetle(H.bak(ad).guven > 5.0 and K.ikna_sansi(l) >= once, "karşılıksız bırakmak")
	K._lord_katil(l)
	denetle(not H.rakip(ad), "katılan lordla hesap kapanır")
	var l2: Dictionary = _huylu("sadik")
	K.yenilgi_uygula(l2)
	denetle(H.bak(l2.ad).ani[0][0] == "yendi" and H.bak(l2.ad).saygi < 0.0, "seni yenen lord")
	H._kayit(l2.ad).korku = 80.0
	denetle(H.gozunde(l2.ad) > 1.3 and H.ruh(l2.ad) == "korku", "korkan lord")
	for i in 100:
		H.gunluk()
	denetle(H.bak(l2.ad).korku < 60.0, "korku zamanla azalır")
	# Olay sınırı ve uç değerler
	for i in 60:
		H.oldu(l2.ad, "soz_bozdun")
	denetle(H.bak(l2.ad).guven >= -100.0 and H.bak(l2.ad).ani.size() == H.ANI_AZAMI and H.ikna(l2.ad) >= -0.33, "sınırlar")
	H.oldu("Sen", "toprak")
	H.oldu("", "toprak")
	denetle(not H.tanir("Sen") and not H.tanir(""), "oyuncu kendini hatırlamaz")

func _sozler() -> void:
	_yeni()
	var a: Dictionary = _lordlar(3)[0]
	var b: Dictionary = _lordlar(4)[0]
	denetle(H.soz_engeli(a.ad, "yok") != "" and H.soz_ver(a.ad, "dokunma") == "" and H.soz_ver(a.ad, "altin") != "", "söz verme")
	K.saat += 24.0 * 24
	H.gunluk()
	denetle(not H.bak(a.ad).soz.is_empty(), "süre dolmadı")
	K.saat += 24.0
	var il: int = K.iliski[3]
	H.gunluk()
	denetle(H.bak(a.ad).soz.is_empty() and H.bak(a.ad).guven > 15.0 and K.iliski[3] == il + 1 and H.soz_engeli(a.ad, "altin") != "", "dokunmama sözü tutuldu")
	# Bozma: ona saldırmak ve toprağını almak
	H._kayit(a.ad).soz_gun = -99
	H.soz_ver(a.ad, "dokunma")
	H.saldirdi(a.ad)
	denetle(H.bak(a.ad).soz.is_empty() and H.bak(a.ad).ani[0][0] == "soz_tuttun", "savunma sözü bozmaz")
	H.soz_ver(a.ad, "dokunma")
	H.saldirdin(a.ad)
	denetle(H.bak(a.ad).soz.is_empty() and H.bak(a.ad).ani[0][0] == "soz_bozdun", "söz bozuldu")
	H._kayit(b.ad).guven = 0.0
	H.soz_ver(b.ad, "dokunma")
	var y: Dictionary = K.yerlesimler.filter(func(q): return q.tur == "kale" and q.krallik == 4)[0]
	y.sahip = b.ad
	K.kusatma_kazanildi(y)
	denetle(H.bak(b.ad).ani.any(func(n): return n[0] == "toprak") and H.bak(b.ad).ani[0][0] == "soz_bozdun", "toprağını almak sözü bozar")
	# Altın sözü
	var c: Dictionary = _lordlar(5)[0]
	denetle(H.soz_ver(c.ad, "altin") == "", "altın sözü")
	K.altin = 100
	denetle(H.soz_ode(c.ad) != "", "parasız ödenmez")
	K.altin = 500
	denetle(H.soz_ode(c.ad) == "" and K.altin == 350 and H.bak(c.ad).guven > 10.0 and H.soz_ode(c.ad) != "", "ödendi")
	denetle(H.soz_ver(c.ad, "altin") != "", "söz üst üste verilmez")
	H._kayit(c.ad).soz_gun = -99
	H.soz_ver(c.ad, "altin")
	K.saat += 24.0 * 16
	H.gunluk()
	denetle(H.bak(c.ad).ani[0][0] == "soz_bozdun", "ödenmeyen söz bozulur")
	# Düşman sözü
	K.savaslar = [[6, 7, K.gun(), 0, 0]]
	var d: Dictionary = _lordlar(6)[0]
	denetle(H.soz_ver(d.ad, "dusman") == "", "düşman sözü")
	K.oyuncu_yendi(_lordlar(2)[0])
	denetle(not H.bak(d.ad).soz.is_empty(), "ilgisiz ordu saymaz")
	K.oyuncu_yendi(_lordlar(7)[0])
	denetle(H.bak(d.ad).soz.is_empty() and H.bak(d.ad).ani[0][0] == "soz_tuttun", "düşmanını yendin")
	H._kayit(d.ad).soz_gun = -99
	H.soz_ver(d.ad, "dusman")
	var gv: float = H.bak(d.ad).guven
	K.savaslar = []
	H.gunluk()
	denetle(H.bak(d.ad).soz.is_empty() and H.bak(d.ad).guven > gv - 1.0, "barış gelince söz cezasız düşer")
	H._kayit(d.ad).soz_gun = -99
	denetle(H.soz_engeli(d.ad, "dusman") != "", "barışta düşman sözü yok")
	for i in [1, 2, 3]:
		H.soz_ver(_lordlar(1)[i].ad, "altin")
	denetle(H.sozler().size() == 3 and H.soz_ver(_lordlar(1)[4].ad, "altin") != "", "söz sınırı")
	# Lord silinirse kaydı da silinir
	var s: Dictionary = _lordlar(1)[1]
	K.ordular.erase(s)
	H.gunluk()
	denetle(not H.tanir(s.ad), "yok olan lord unutulur")

func _konus() -> void:
	_yeni()
	for h in K.Soylular.HUYLAR:
		var l: Dictionary = _huylu(h)
		for ne in ["hal", "ov", "gozdagi", "armagan"]:
			K.hafiza.erase(l.ad)
			var r: Array = H.konus(l.ad, ne)
			denetle(r[0] == "" and r[1].begins_with("\""), "%s %s" % [h, ne])
			denetle(H.konus(l.ad, ne)[0] != "", "ardışık konuşma yok")
	# Bedava laf tavanda durur; bir kez karşılaşılan lord yabancı değildir
	var ht: Dictionary = _huylu("gururlu")
	K.hafiza.erase(ht.ad)
	for i in 40:
		H._kayit(ht.ad).konus = -99
		H.konus(ht.ad, "ov")
	denetle(H.bak(ht.ad).saygi == H.LAF_TAVAN and H.bak(ht.ad).guven <= H.LAF_TAVAN, "laf tavanı")
	K.hafiza.erase(ht.ad)
	H.oldu(ht.ad, "fidye")
	denetle(H.ruh(ht.ad) == "tanidik", "tanıdık")
	var kend: Dictionary = _huylu("hirsli")
	kend.krallik = K.OYUNCU_K
	K.hafiza.erase(kend.ad)
	denetle(H.ruh(kend.ad) == "bagli" and "Yeminim" in H.konus(kend.ad, "gozdagi")[1], "kendi lordun")
	# Masada bedelle verilen esir karşılıksız sayılmaz
	var es: Dictionary = _huylu("acgozlu")
	K.hafiza.erase(es.ad)
	K.esir_al(es)
	K.esir_birak(es, false)
	denetle(H.bak(es.ad).ani[0][0] == "fidye", "bedelli bırakma")
	for r in H.SELAM:
		denetle(H.SELAM[r].size() == 3 and H.RUHLAR.has(r), "selam " + r)
	var g: Dictionary = _huylu("gururlu")
	K.hafiza.erase(g.ad)
	H.konus(g.ad, "ov")
	denetle(H.bak(g.ad).saygi == 8.0, "gururlu övgü sever")
	K.hafiza.erase(g.ad)
	K.oyuncu().birlik.suvari = 200
	H.konus(g.ad, "gozdagi")
	denetle(H.bak(g.ad).korku > 0.0, "güçlünün gözdağı")
	K.oyuncu().birlik = {"piyade": 1, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	g.birlik.piyade = 40
	K.hafiza.erase(g.ad)
	H.konus(g.ad, "gozdagi")
	denetle(H.bak(g.ad).korku == 0.0 and H.bak(g.ad).saygi < 0.0, "zayıfın gözdağı")

func _kayit() -> void:
	var a: Dictionary = _lordlar(3)[0]
	H.oldu(a.ad, "armagan")
	H.soz_ver(a.ad, "altin")
	var once: Dictionary = K.hafiza.duplicate(true)
	denetle(K.kaydet() and K.yukle() and K.hafiza == once, "kayıt birebir")
	for bozuk in [null, 5, {"A": 3, 7: {}, "B": {"saygi": NAN, "ani": [1, ["yok", 2], ["yendin", INF]], "soz": {"tur": "x"}, "konus": "z"}}]:
		var t := H.dogrula(bozuk)
		denetle(t.is_empty() or (t.size() == 1 and t.B.saygi == 0.0 and t.B.soz.is_empty() and t.B.ani.size() == 1), "bozuk %s" % [bozuk])

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	_yeni()
	K.savaslar = []
	var l: Dictionary = _lordlar(3)[0]
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	ui.ordu_bilgisi(l)
	denetle(_bas(ui, "Lordla konuş"), "haritadan konuşma")
	await get_tree().process_frame
	denetle(_bas(ui, "Halini sor") and H.tanir(l.ad), "pencereden hal hatır")
	await get_tree().process_frame
	denetle(_bas(ui, "Söz ver") and H.bak(l.ad).soz.tur == "dokunma", "pencereden söz")
	await get_tree().process_frame
	H._kayit(l.ad).soz = {"tur": "altin", "bitis": K.gun() + 5, "tamam": false}
	Klan.ac(ui, "uyeler")
	denetle(_bas(ui, "Sözünü tut") and H.bak(l.ad).soz.is_empty(), "klandan söz ödeme")
	await get_tree().process_frame
	ui._lord_konusma(l.ad, _pencere_bos, "", false)
	denetle(not ui._pencere.find_children("*", "Button", true, false).any(func(b): return b.visible and (b.text == "Kapat" or (b.text == "" and b.icon != null))), "karşılaşmadan kapatarak kaçılmaz")
	Ansiklopedi.git(ui, "lord", l.ad)
	denetle(ui._pencere.find_children("*", "Label", true, false).any(func(q): return "saygı" in q.text), "ansiklopedide hafıza")
	ui.free()

func _pencere_bos() -> void:
	pass
