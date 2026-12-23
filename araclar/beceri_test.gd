extends Node
## 0.71: 18 beceri, 120 yetenek, etkilerin hesaplara yansıması, kazanım yolları, eski kayıt, ekran.
const YUVA := 902071
const B := preload("res://kod/kampanya/beceri.gd")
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
	K.yeni_oyun("lord", 0, false)
	_tanim()
	_etki()
	_kazanim()
	_kayit()
	await _ekran()
	K.kayit_sil(YUVA)
	print("BECERİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kaynak(yol: String) -> String:
	var t := ""
	for d in DirAccess.get_directories_at(yol):
		t += _kaynak(yol + "/" + d)
	for f in DirAccess.get_files_at(yol):
		if f.ends_with(".gd"):
			t += FileAccess.get_file_as_string(yol + "/" + f)
	return t

func _tanim() -> void:
	denetle(K.YETENEKLER.size() == 18, "18 beceri")
	var n := 0
	var adlar := {}
	var kaynak := _kaynak("res://kod")
	for y in K.YETENEKLER:
		var bagli := 0
		for o in K.OZELLIKLER:
			bagli += int((K.OZELLIKLER[o][2] as Array).has(y))
		denetle(bagli == 1, "tek özelliğe bağlı " + y)
		denetle(B.NASIL.has(y) and B.yazi(y) != "", "açıklama " + y)
		for basamak in K.PERKLER[y]:
			denetle(basamak.size() == 2, "iki seçenek " + y)
			for p in basamak:
				n += 1
				denetle(p.size() == 4 and not adlar.has(p[0]), "ad tekrarsız " + p[0])
				adlar[p[0]] = true
				denetle('perk("%s")' % p[2] in kaynak or p[2].ends_with("_hasar"), "etki kullanılıyor " + p[2])
	denetle(n == 120, "120 yetenek (%d)" % n)
	for o in K.OZELLIKLER:
		denetle(K.OZELLIKLER[o][2].size() == 3, "özellik başına üç beceri " + o)

func _fark(y: String, f: Callable) -> Array:
	K.yetenek[y] = 0
	var a: float = f.call()
	K.yetenek[y] = 100
	var b: float = f.call()
	K.yetenek[y] = 0
	return [a, b]

func _etki() -> void:
	for y in B.YENI:
		denetle(K.yetenek_al(y) == 0, "sıfırdan başlar " + y)
	denetle(B.yorgunluk() == 1.0 and B.yemek() == 1.0 and B.gorus() == 1.0 and B.sur() == 1.0 and B.ikna() == 0.0 and B.casus() == 0.0 and B.gelir() == 1.0 and B.esya() == 1.0 and B.isletme() == 1.0, "sıfırken etkisiz")
	var kale: Dictionary = K.yerlesimler.filter(func(y): return y.tur == "kale" and y.krallik == 2)[0]
	var lord: Dictionary = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik == 2 and o.lord_no > 2)[0]
	K.oyuncu().birlik.piyade = 60
	K.iliski[2] = 0
	var x := _fark("savunma", func(): return K.oyuncu_gelisimi().can)
	denetle(is_equal_approx(x[1] - x[0], 20.0), "savunma canı %s" % [x])
	x = _fark("levazim", func(): return K.gunluk_yemek())
	denetle(is_equal_approx(x[1], x[0] * 0.88), "levazım %s" % [x])
	x = _fark("izcilik", func(): return K.Kesif.gorus())
	denetle(is_equal_approx(x[1], x[0] * 1.16), "izcilik %s" % [x])
	x = _fark("kusatma", func(): return K.sur_carpani(kale))
	denetle(x[1] < x[0] and x[1] >= 1.0, "kuşatma %s" % [x])
	x = _fark("kusatma", func(): return K.kusatma_kurulumu(kale).d_beceri if K.has_method("kusatma_kurulumu") else 0.0)
	denetle(x[1] <= x[0], "sahnede kuşatma %s" % [x])
	x = _fark("soz", func(): return K.ikna_sansi(lord))
	denetle(x[1] > x[0], "söz %s" % [x])
	x = _fark("gizlilik", func(): return K.Casusluk.sans({"beceri": 2, "tecrube": 0}, "rapor", 2))
	denetle(is_equal_approx(x[1] - x[0], 0.1), "gizlilik %s" % [x])
	for y in K.yerlesimler.filter(func(q): return q.krallik == 0 and q.tur == "sehir"):
		y.sahip = "Sen"
	x = _fark("idare", func(): return K.gunluk_gelir())
	denetle(x[1] > x[0] * 1.06, "idare %s" % [x])
	x = _fark("zanaat", func(): return K.ekipman_fiyati("zirh", 3))
	denetle(x[1] < x[0], "zanaat %s" % [x])
	x = _fark("atletizm", func(): return _yorul())
	denetle(x[1] < x[0] * 0.75, "atletizm %s" % [x])
	# Bütün indirimler birikse de teçhizat al-sat kazandırmaz
	for y in K.YETENEKLER:
		K.yetenek[y] = 150
		var a := []
		for i in 4:
			a.append(0 if i < K.PERKLER[y].size() else -1)
		K.perk_secim[y] = a
	K.gecmis = "demirci"
	K.oyuncu_koken = 6
	for id in Esyalar.hepsi():
		denetle(K.esya_satis_fiyati(id) <= K.esya_alis_fiyati(id), "eşya makası " + id)
	denetle(K.gunluk_yemek() > 1.0 and B.sur() >= 0.4 and B.yorgunluk() >= 0.3 and K.sur_carpani(kale) >= 1.0, "en üst düzeyde sınırlar")
	K.gecmis = ""
	K.perk_secim = {}
	for y in B.YENI:
		K.yetenek[y] = 0

func _yorul() -> float:
	K.Ikmal.durum().yorgun = 0.0
	for i in 20:
		K.Ikmal.yuru(1.0, true, "ova", false, false)
	return K.Ikmal.durum().yorgun

func _kazanim() -> void:
	var xp := func(y: String, f: Callable) -> void:
		var a := [K.yetenek_al(y), K.yetenek_xp.get(y, 0.0)]
		f.call()
		denetle(K.yetenek_al(y) > a[0] or K.yetenek_xp.get(y, 0.0) > a[1], "gelişir " + y)
	K.altin = 5000
	xp.call("savunma", func(): K.savas_kazanimi({"tek_el": 20.0}))
	xp.call("atletizm", func(): _yorul())
	xp.call("levazim", func(): B.gunluk())
	xp.call("idare", func(): B.gunluk())
	xp.call("soz", func(): K._lord_katil(K.ordular.filter(func(o): return o.tur == "lord" and o.krallik == 3 and o.lord_no > 2)[0]))
	xp.call("izcilik", func(): K.yetenek_kazan("izcilik", 4.0))
	xp.call("kusatma", func(): K.kusatma_kazanildi(K.yerlesimler.filter(func(y): return y.tur == "kale" and y.krallik == 4)[0]))
	# İncelemede bulunan hatalar: yazılan her yol gerçekten geliştirir
	xp.call("zanaat", func(): K.ekipman = {"silah": 0, "zirh": 0, "migfer": 0, "at": 0}; K.altin = 9000; K.ekipman_al("zirh", 2))
	var ay: Dictionary = K.yerlesimler.filter(func(y): return y.tur == "sehir" and y.sahip == "Sen")[0]
	ay.atolye = "dokuma"
	K.pazar_hazirla(ay)
	K.Isletme.durum(ay).mal_al = true
	if int(K.Isletme.hesap(ay, "dokuma").kar) > 0:
		xp.call("zanaat", func(): K.Isletme.gunluk())
	ay.erase("atolye")
	var dl: Dictionary = K.ordular.filter(func(o): return o.tur == "haydut")[0]
	K.bekleyen_savas = {"dusman_id": dl.id, "kurulum": {"pusu": true, "dusman": {}}}
	xp.call("gizlilik", func(): K.savas_sonucu(true, 0.0, 1.0))
	K.gecmis = "haydut"
	denetle(is_equal_approx(K.ganimet_carpani(), 1.15), "ganimet çarpanı ortak")
	K.gecmis = ""
	# İdare paralı ücretini artırmaz
	var st: String = K.statu
	K.statu = "parali"
	for y in K.yerlesimler:
		if y.sahip == "Sen":
			y.sahip = "Biri"
	var ic := _fark("idare", func(): return K.gunluk_gelir())
	denetle(ic[0] == ic[1], "idare yalnız toprağa %s" % [ic])
	K.statu = st
	# İki basamaklı becerinin üçüncü basamağı yok
	K.yetenek.soz = 120
	K.perk_sec("soz", 0, 1)
	K.perk_sec("soz", 1, 0)
	K.perk_sec("soz", 2, 0)
	denetle(K.perk_secim.soz == [1, 0, -1, -1] and K.perk("ikna") == 5.0, "basamak sınırı")
	K.yetenek.savunma = 80
	var n := K.bekleyen_perk()
	K.perk_sec("savunma", 2, 0)
	denetle(K.bekleyen_perk() == n - 1 and K.perk("can") == 20.0, "yeni yetenek seçimi")

func _kayit() -> void:
	var y: Dictionary = K.yetenek.duplicate()
	var p: Dictionary = K.perk_secim.duplicate(true)
	denetle(K.kaydet() and K.yukle(), "kayıt")
	for a in y:
		denetle(K.yetenek_al(a) == y[a], "beceri geri geldi " + a)
	for a in p:
		denetle(K.perk_secim[a] == p[a], "yetenek geri geldi " + a)
	# Eski kayıt: yeni beceri yok
	for a in B.YENI:
		K.yetenek.erase(a)
		K.perk_secim.erase(a)
	denetle(K.kaydet() and K.yukle() and B.gelir() == 1.0 and K.yetenek_al("idare") == 0, "eski kayıt")
	for g in 5:
		K.saat += 24.0
		K._gun_gecti()
	denetle(K.yetenek_xp.get("levazim", 0.0) > 0.0 or K.yetenek_al("levazim") > 0, "eski kayıtta gelişir")

func _ekran() -> void:
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	K.yetenek.zanaat = 60
	for y in K.YETENEKLER:
		Gelisim.secili = y
		Gelisim.ac(ui)
		denetle(ui.YETENEK_SIMGE.has(y) and ResourceLoader.exists("res://assets/ikon/%s.svg" % ui.YETENEK_SIMGE[y]), "simge " + y)
		denetle(ui._pencere.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with("Şu anki etkisi: ")), "etki yazısı " + y)
		await get_tree().process_frame
	# Alttaki bir beceri seçilince liste yerinde kalır, dokunuş kaydırmayı geçirir
	Gelisim.ac(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	Gelisim._sol.scroll_vertical = 150
	var yer: int = Gelisim._sol.scroll_vertical
	var d: Array = Gelisim._sol.find_children("*", "Button", true, false)
	denetle(d.size() >= 18 and d.all(func(b): return b.mouse_filter == Control.MOUSE_FILTER_PASS), "liste dokunuşla kayar")
	d[-1].pressed.emit()
	for i in 3:
		await get_tree().process_frame
	denetle(yer > 0 and Gelisim._sol.scroll_vertical == yer, "liste yerinde (%d/%d)" % [Gelisim._sol.scroll_vertical, yer])
	Gelisim.secili = "tek_el"
	ui.free()
