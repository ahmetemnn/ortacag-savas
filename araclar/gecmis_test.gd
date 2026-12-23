extends Node
## 0.70: on geçmiş, sekiz kültür izi, eski kayıt, sürgün prensin taht savaşı, karakter ekranı.
const YUVA := 902070
const G := preload("res://kod/kampanya/gecmis.gd")
const I := preload("res://kod/kampanya/icsavas.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	get_window().size = Vector2i(1600, 720)  # telefon oranı; başsız pencere kare açılır
	await get_tree().process_frame
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	_eski()
	_gecmisler()
	_etkiler()
	_prens()
	_kayit()
	await _ekran()
	K.kayit_sil(YUVA)
	print("GEÇMİŞ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kur(g: String, koken := 7) -> void:
	K.oyuncu_koken = koken
	var bas: String = G.LISTE[g].bas
	K.yeni_oyun(bas, koken if bas == "lord" else -1, false, g)

func _eski() -> void:
	K.oyuncu_koken = 3
	K.yeni_oyun("parali", -1, false)
	denetle(K.gecmis == "" and K.altin == 400 and K.ozellik.kuvvet == 4, "geçmişsiz oyun eskisi gibi")
	for e in ["ordu", "hiz", "pazar", "yemek", "ikna", "maas", "orman", "taht"]:
		denetle(G.etki(e) == 0.0, "geçmişsiz etki yok " + e)

func _gecmisler() -> void:
	denetle(G.LISTE.size() == 10 and G.KULTUR.size() == K.KRALLIKLAR.size(), "on geçmiş, sekiz kültür")
	for g in G.LISTE:
		var b: Dictionary = G.LISTE[g]
		denetle(K.BASLANGICLAR.has(b.bas) and b.birlik.size() == 4 and b.etki.size() > 0 and b.iz != "", "tanım " + g)
		denetle(b.yetenek.keys().all(func(y): return K.YETENEKLER.has(y)) and b.ozellik.keys().all(func(o): return K.OZELLIKLER.has(o)), "beceri adları " + g)
		denetle(b.ozellik.values().reduce(func(a, x): return a + x, 0) == 3, "özellik toplamı eşit " + g)
		for e in b.ekipman:
			denetle(int(b.ekipman[e]) < K.EKIPMAN[e].size(), "ekipman %s %s" % [g, e])
		_kur(g)
		denetle(K.gecmis == g and K.altin == b.altin and K.un == b.un and K.toplam(K.oyuncu().birlik) == K.toplam(b.birlik) and K.toplam(K.oyuncu().birlik) <= K.ordu_siniri(), "başlangıç " + g)
		denetle(K.yetenek == b.yetenek and K.kusanilan.size() > 0, "beceri ve teçhizat " + g)
		denetle(K.kaydet() and K.yukle() and K.gecmis == g, "kayıt " + g)
		K.saat += 24.0
		K._gun_gecti()
		denetle(is_finite(K.moral) and K.gunluk_yemek() > 0.0, "ilk gün " + g)

## Aynı oyunda yalnız geçmişi değiştirip karşılaştırır
func _fark(g: String, f: Callable, koken := 7) -> Array:
	K.oyuncu_koken = koken
	K.gecmis = ""
	var a: float = f.call()
	K.gecmis = g
	var b: float = f.call()
	return [a, b]

func _etkiler() -> void:
	_kur("parali")
	var koy: Dictionary = K.yerlesimler.filter(func(y): return y.tur == "koy")[0]
	var sehir: Dictionary = K.yerlesimler.filter(func(y): return y.tur == "sehir")[0]
	var x := _fark("koylu", func(): return K.gonullu_fiyat(koy, "piyade"))
	denetle(x[1] < x[0], "köylü ucuz asker %s" % [x])
	x = _fark("koylu", func(): return K.gonullu_fiyat(sehir, "piyade"))
	denetle(x[1] == x[0], "şehirde aynı")
	K.oyuncu().birlik.piyade = 60
	x = _fark("avci", func(): return K.gunluk_yemek())
	denetle(is_equal_approx(x[1], x[0] * 0.92), "avcı yemeği")
	x = _fark("parali", func(): return K.gunluk_yemek(), 5)
	denetle(is_equal_approx(x[1], x[0] * 0.94), "kıyı yemeği")
	x = _fark("parali", func(): return K.gunluk_maas())
	denetle(x[1] < x[0], "maaş %s" % [x])
	x = _fark("demirci", func(): return K.ekipman_fiyati("zirh", 3))
	denetle(x[1] < x[0], "demirci")
	x = _fark("gocebe", func(): return K.hiz(K.oyuncu()), 3)
	denetle(is_equal_approx(x[1], x[0] * 1.08), "göçebe hızı")
	x = _fark("parali", func(): return K.ordu_siniri(), 0)
	denetle(x[1] == x[0] + 3, "kültür ordu sınırı")
	# Hız: orman ve kar
	for t in [["orman", "avci", 7], ["orman", "parali", 4], ["kar", "parali", 1]]:
		for i in 20000:
			var p := Vector2(randf_range(-150, 150), randf_range(-110, 110))
			if K.gecilir_mi(p) and K.biyom(p.x, p.y) == t[0]:
				K.oyuncu().konum = p
				break
		x = _fark(t[1], func(): return K.hiz(K.oyuncu()), t[2])
		denetle(is_equal_approx(x[1], x[0] / 0.8), "%s yavaşlatmaz (%s)" % [t[0], x])
	# Pazar: hiçbir geçmişte al-sat aynı yerde kazandırmaz
	for g in G.LISTE:
		for k in 8:
			K.gecmis = g
			K.oyuncu_koken = k
			for ti in [0, 150]:
				K.yetenek.ticaret = ti
				for pk in [-1, 0, 1]:
					K.perk_secim["ticaret"] = [pk, pk, pk, pk]
					K.gecmis = g
					var sc := K.satis_carpani()
					denetle(sc < K.alis_carpani(), "makas %s %d" % [g, k])
					K.gecmis = ""
					denetle(sc >= K.satis_carpani() - 0.0001, "özellik satışı düşürmez %s %d" % [g, k])
				K.perk_secim = {}
	K.yetenek.ticaret = 0

func _prens() -> void:
	_kur("prens", 2)
	denetle(I.taht_iste() != "", "ünsüz taht istenmez")
	K.un = 100
	K.altin = 1000
	K.saat += 24.0 * 50
	denetle(I.taht_engeli() == "" and I.taht_iste() == "" and K.altin == 400, "taht savaşı " + I.taht_engeli())
	denetle(K.oyuncu_krallik == 9 and K.statu == "vasal" and K.oyuncuya_dusman(2) and I.saf_degistir() != "" and I.taht_iste() != "", "prens asilerin yanında")
	denetle(K.kaydet() and K.yukle() and I.taraf().prens == true and K.oyuncu_krallik == 9, "taht savaşı kaydı")
	# Güç yetmeden kazanılmaz
	for i in 100:
		I._taraf_gunu()
	denetle(I.var_mi(), "erken sonuç yok")
	I.taraf().gun = K.gun() - 21
	var n: int = K.yerlesimler.filter(func(y): return K.yer_krallik(y) in [2, 9]).size()
	for o in I.lordlar(9):
		o.birlik.suvari = 300
	var kral: String = I.hukumdar(2)
	I._taraf_gunu()
	denetle(I.var_mi(), "kendi kalesi olmadan taht yok")
	I.kaleler(9)[0].sahip = "Sen"
	# Prensin kendi ordusu paya katılır, önderin esirliği savaşı bitirmez
	var pay1: float = I.asi_orani()
	K.oyuncu().birlik.suvari = 60
	denetle(I.asi_orani() > pay1, "prens ordusu sayılır")
	var es: Dictionary = I.lordlar(2).filter(func(o): return o.lord_no > 0)[0]
	K.esir_al(es)
	I.taraf().gun = K.gun()
	K.esir_al(I._lord(I.taraf().lider))
	I._taraf_gunu()
	denetle(I.var_mi() and not I._lord(I.taraf().lider).get("esir", false), "prensin savaşı öndersiz kalmaz")
	I.taraf().gun = K.gun() - 21
	for o in I.lordlar(9):
		o.birlik.suvari = 300
	I._taraf_gunu()
	denetle(not K.lordlarim().any(func(o): return o.get("esir", false)), "zaferde esir lord kalmaz")
	denetle(K.statu == "kral" and K.oyuncu_krallik == 8 and not I.var_mi() and K.yikik.has(2), "taht alındı")
	denetle(K.yerlesimler.filter(func(y): return y.krallik == 8).size() == n and I._lord(kral).is_empty() and K.yerlesimler.any(func(y): return y.krallik == 8 and y.sahip == "Sen") and not K.yerlesimler.any(func(y): return y.sahip == kral), "bütün krallık onun")
	denetle(K.lordlarim().size() >= 8 and K.lordlarim().all(func(o): return o.get("oyuncu_lordu", false)), "lordlar onun")
	denetle(K.kaydet() and K.yukle() and K.statu == "kral", "zafer kaydı")
	for g in 3:
		K.saat += 24.0
		K._gun_gecti()
	denetle(K.statu == "kral", "krallık yaşıyor")
	# Yarım zafer ve yenilgi
	for sonuc in ["kopus", "yenilgi"]:
		_kur("prens", 5)
		K.un = 100
		K.altin = 1000
		I.durum()
		K.saat += 24.0 * 50
		denetle(I.taht_iste() == "", "taht savaşı " + sonuc)
		I.kaleler(9)[0].sahip = "Sen"
		I.taraf().gun = K.gun() - 61
		for o in I.lordlar(9):
			o.birlik = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
		if sonuc == "kopus":
			for o in I.lordlar(5):
				o.birlik = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
		else:
			I.lordlar(5)[0].birlik.suvari = 900
		var pay := I.asi_orani()
		I._taraf_gunu()
		denetle(not I.var_mi(), "sonuçlandı %s (%.2f)" % [sonuc, pay])
		if sonuc == "kopus" and pay >= 0.3:
			denetle(K.statu == "kral" and not K.yikik.has(5) and not K.savasta(5, 8) and K.lordlarim().size() >= 1, "yarım krallık")
		elif sonuc == "yenilgi":
			denetle(K.statu == "bagimsiz" and K.oyuncu_krallik == -1 and not K.yerlesimler.any(func(y): return y.sahip == "Sen"), "yenilen prens")
	# Kale alan prens kendiliğinden başka krallığa kral olmaz
	_kur("prens", 4)
	K.un = 60
	K.kusatma_kazanildi(I.kaleler(3)[0])
	denetle(K.statu == "bagimsiz", "prens tahtını bekler")
	_kur("sovalye")
	denetle(K.altin >= K.TURNUVA_UCRETI + 50, "şövalye turnuvaya girebilir")
	denetle(I.taht_engeli() != "", "başkası taht istemez")

func _kayit() -> void:
	_kur("gocebe", 3)
	for bozuk in [null, 5, "yok", {}]:
		denetle(G.dogrula(bozuk) == "", "bozuk %s" % [bozuk])

func _ekran() -> void:
	var e: Control = preload("res://sahneler/karakter_olustur.tscn").instantiate()
	add_child(e)
	await get_tree().process_frame
	for g in G.LISTE:
		e._gecmis = g
		e._koken = 4
		e._goster()
		denetle(e._bas == G.LISTE[g].bas and e._temel_ozellik().values().reduce(func(a, x): return a + x, 0) >= 15, "ekran " + g)
		await get_tree().process_frame
	# Kartın üstünden kaydırma, krallık seçince yerinde kalma
	e._adim = 0
	e._goster()
	await get_tree().process_frame
	denetle(e._icerik.find_children("*", "Button", true, false).all(func(b): return b.mouse_filter == Control.MOUSE_FILTER_PASS), "seçenekler kaydırmayı geçirir")
	await get_tree().process_frame
	e._kaydir.scroll_vertical = 400
	var yer: int = e._kaydir.scroll_vertical
	for b in e._icerik.find_children("*", "Button", true, false):
		if b.text == "Karvhal":
			b.pressed.emit()
			break
	for i in 4:
		await get_tree().process_frame
	denetle(yer > 0 and e._kaydir.scroll_vertical == yer and e._koken == 1, "krallık seçince liste yerinde (%d/%d)" % [e._kaydir.scroll_vertical, yer])
	for i in 10:
		e._adim = i
		e._goster()
		await get_tree().process_frame
	e.queue_free()
	await get_tree().process_frame
	_kur("prens", 2)
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	ui.karakter_penceresi()
	denetle(ui._pencere.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with("Sürgün prens")), "karakterde geçmiş")
	await get_tree().process_frame
	await get_tree().process_frame
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text == "Kapat":
			denetle(b.get_global_rect().end.y <= ui.get_viewport_rect().size.y, "karakterde Kapat ekranda")
	ui._icsavas_penceresi()
	denetle(ui._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "Sancağı kaldır" and b.disabled), "taht kartı kapalı")
	K.un = 100
	K.altin = 1000
	I.durum()
	K.saat += 24.0 * 50
	ui._icsavas_penceresi()
	for i in 2:
		for b in ui._pencere.find_children("*", "Button", true, false):
			if b.text == "Sancağı kaldır" and not b.disabled:
				b.pressed.emit()
				break
		await get_tree().process_frame
	denetle(K.oyuncu_krallik == 9, "pencereden taht savaşı")
	ui.free()
