extends Node
## 0.99 hata avında bulunan ve düzeltilen hatalar.
const Y := 902199
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _dokun(g: Dokunmatik, i: int, p: Vector2, bas: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = bas
	g._input(e)

func _kare(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	get_window().size = Vector2i(1600, 738)
	await _kare()
	K.yuva = Y
	K.yeni_oyun("lord", 5, false)
	# Ostgard kıyısındaki adacık ve doğu kenarı: hiçbir hedefe boş yol dönmez
	for a in [Vector2(-174.06, -29.41), Vector2(-171.6, -24.7), Vector2(218.1, -1.1), Vector2(-139, -79)]:
		var bos := K.yerlesimler.filter(func(y): return K.yol_bul(a, K.kapi_onu(y)).is_empty() and a.distance_to(K.kapi_onu(y)) > 3.0)
		denetle(bos.is_empty(), "%s noktasından %d yerleşime yol yok" % [a, bos.size()])
	# Kilitlenen ordu tek emirle hedefe varır
	for ad in ["Quillby", "Stormholm", "Caer Lodan"]:
		var hedef := K.kapi_onu(K.yerlesim_bul(ad))
		var p := Vector2(-174.06, -29.41)
		for q in K.yol_bul(p, hedef):
			p = q
		denetle(p.distance_to(hedef) < 6.0, "adacıktan %s: %.0f uzakta kaldı" % [ad, p.distance_to(hedef)])
	await _harita()
	await _savas()
	await _perde()
	K.kayit_sil(Y)
	print("HATA99 · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _harita() -> void:
	K.yeni_oyun("tuccar", -1, false)
	K.kaydet()
	var h: Node = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	await _kare(3)
	var y: Dictionary = K.yerlesimler.filter(func(v): return v["tur"] == "koy")[0]
	h._arayuz.yerlesim_ac(y)
	await _kare()
	K.altin -= 137
	K.oyuncu()["birlik"]["piyade"] += 3
	var altin := K.altin
	h._arayuz._pencere_kapat()
	await _kare(3)
	denetle(h.zaman_hizi == 0 and int(K._oku(K.yuva_yolu(Y))["altin"]) == altin, "zaman dururken pencere kapanınca kaydedilir")
	K.altin -= 5
	h.notification(NOTIFICATION_APPLICATION_PAUSED)
	denetle(int(K._oku(K.yuva_yolu(Y))["altin"]) == altin - 5, "arkaya alınınca kaydedilir")
	# Yenilgi metni savaştan önceki mevcudu yazar
	var o := K.oyuncu()
	o["birlik"] = {"piyade": 17, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	o["kademe"] = {}
	o["kadro"] = {}
	K.kademe_esitle(o)
	var d := K._ordu("haydut", "Çete", -1, o["konum"], {"piyade": 90, "okcu": 0, "suvari": 0, "atli_okcu": 0})
	K.ordular.append(d)
	h.savas_sec(d, "otomatik")
	await _kare()
	var yazi := ""
	for l in h._arayuz.find_children("*", "Label", true, false):
		yazi += l.text
	denetle("(17 → " in yazi, "yenilgide savaş öncesi asker sayısı")
	h.free()

func _savas() -> void:
	for kazan in [true, false]:
		K.yeni_oyun("lord", 0, false)
		K.savaslar = [[0, 1, 1, 0, 0]]
		var d: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 1)[0]
		d["birlik"] = {"piyade": 6, "okcu": 0, "suvari": 0, "atli_okcu": 0}
		K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": K.savas_kurulumu(d)}
		K.aktif = true
		K.kaydet()
		var a: Node = load("res://sahneler/ana.tscn").instantiate()
		add_child(a)
		await _kare(3)
		var s := Savas.ornek
		var altin := K.altin
		s._bitir(kazan)
		var son := K.altin
		denetle(K.bekleyen_savas.is_empty() and (son > altin if kazan else son < altin), "sonuç hemen işlenir (%s): %d → %d" % [kazan, altin, son])
		denetle(K.yukle(Y) and K.bekleyen_savas.is_empty() and K.altin == son, "sonuç ekranında kapanınca kaybolmaz")
		var rapor: String = K.get_meta("sonuc", "")
		K.remove_meta("sonuc")
		denetle(K.yukle(Y) and rapor != "" and K.get_meta("sonuc", "") == rapor, "savaş raporu kayıttan döner")
		s._kampanya_isle()
		denetle(K.altin == son, "sonuç iki kez işlenmez")
		a.free()
		var h: Node = load("res://sahneler/harita.tscn").instantiate()
		add_child(h)
		await _kare(3)
		denetle(h._arayuz.pencere_acik() and not K.has_meta("sonuc"), "rapor penceresi haritada açılır")
		h._arayuz._pencere_kapat()
		await _kare(3)
		h.free()
		denetle(K.yukle(Y) and not K.has_meta("sonuc"), "okunan rapor bir daha çıkmaz")
		await _kare()

func _perde() -> void:
	AnaSahne.mod = "hizli"
	K.aktif = false
	K.bekleyen_savas = {}
	for tur in 2:  # ikinci açılış, önceki savaştan kalan silinmiş kökle hata vermez
		var a: Node = load("res://sahneler/ana.tscn").instantiate()
		add_child(a)
		for i in 1200:  # ısınma bitip savaş kurulana dek
			await get_tree().process_frame
			if Savas.ornek.oyuncu != null:
				break
		if tur == 0:
			a.free()
			await _kare()
			continue
		var s := Savas.ornek
		if s.mevzi != null:
			s.mevzi_onayla()
		s._process(3.1)
		var g := Dokunmatik.ornek
		var perde := DikEkran.new()
		add_child(perde)
		denetle(g.harita_ac(s), "taktik harita açılır")
		_dokun(g, 12, g.taktik_harita.harita.get_center(), true)
		get_window().size = Vector2i(738, 1600)
		await _kare()
		denetle(get_tree().paused and g.taktik_harita == null, "dik tutunca taktik harita kapanır")
		get_window().size = Vector2i(1600, 738)
		await _kare()
		denetle(g.harita_ac(s), "yeniden açılır")
		_dokun(g, 31, g.taktik_harita.kapat_alani().get_center(), true)
		denetle(g.taktik_harita == null, "yeni parmakla kapanır")
		perde.free()
		a.free()
	AnaSahne.mod = ""
