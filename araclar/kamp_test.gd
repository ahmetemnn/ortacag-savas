extends Node
## 0.84: kamp kuralları, plan, sahne, pencereler, kayıt.
const YUVA := 902088
const C := preload("res://kod/kampanya/kamp.gd")
const P := preload("res://kod/sehir/kamp_plani.gd")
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
	_kurallar()
	_buyruk()
	_konsey()
	_plan()
	_kayit()
	await _sahne()
	K.kayit_sil(YUVA)
	print("KAMP · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni() -> void:
	K.yeni_oyun("lord", 0, false)
	seed(84)
	K.yiyecek = 500.0
	K.altin = 3000

func _kurallar() -> void:
	denetle(C.engel() != "", "kamp kurulmadan girilmez")
	K.Kesif.hal_sec("kamp")
	denetle(C.engel() == "", "kampta girilir")
	var o: Dictionary = K.oyuncu()
	K.kademe_esitle(o)
	if not o.has("tecrube"):
		o["tecrube"] = {"piyade": 0.0, "okcu": 0.0, "suvari": 0.0, "atli_okcu": 0.0}
	var once: float = o["tecrube"]["piyade"]
	var saat: float = K.saat
	var yorgun: float = K.Ikmal.durum()["yorgun"]
	denetle(C.talim() == "" and o["tecrube"]["piyade"] > once and is_equal_approx(K.saat, saat + 4.0) and K.Ikmal.durum()["yorgun"] > yorgun, "talim tecrübe verir, zaman ve güç alır")
	denetle(C.talim() != "", "günde bir talim")
	K.saat_ekle(24.0)
	K.Ikmal.durum()["yorgun"] = 80.0
	denetle(C.talim() != "", "bitkin ordu çalışmaz")
	K.can_yuzde = 100.0
	var xp: float = float(K.yetenek_xp.get("mizrak", 0.0)) + 100.0 * K.yetenek_al("mizrak")
	denetle(C.kendin("mizrak") == "" and K.can_yuzde < 100.0 and float(K.yetenek_xp.get("mizrak", 0.0)) + 100.0 * K.yetenek_al("mizrak") > xp, "kendin talim")
	K.saat += 24.0
	K.can_yuzde = 30.0
	denetle(C.kendin("mizrak") != "", "yaralıyken talim yok")
	# Yaralılar
	denetle(C.ziyaret(false) != "", "yaralı yokken ziyaret yok")
	K.Sifa.durum()["yarali"] = [["piyade", 0, "", false, false, 5.0]]
	denetle(C.ziyaret(true) != "" and not C.yapildi("ziyaret"), "ot yoksa otlu bakım yok")
	K.yuk(o)["ot"] = 1
	denetle(C.ziyaret(true) == "" and is_equal_approx(K.Sifa.durum()["yarali"][0][5], 3.0) and not K.yuk(o).has("ot"), "ot yarayı hızla kapatır")
	denetle(C.ziyaret(false) != "", "günde bir ziyaret")
	# Ateş
	K.saat = floorf(K.saat / 24.0) * 24.0 + 12.0
	denetle(C.ates(false)[0] != "", "gündüz ateş yok")
	K.saat += 8.0
	K.moral = 50.0
	denetle(C.ates(true)[0] != "" and not C.yapildi("ates"), "içki yoksa açılmaz")
	K.yuk(o)["bira"] = 2
	var s: Array = C.ates(true)
	denetle(s[0] == "" and s[1] != "" and K.moral > 54.0 and K.yuk(o)["bira"] == 1, "bira moral verir")
	denetle(C.ates(false)[0] != "", "gecede bir")

	# Gece yarısı aynı geceyi bölmez, ertesi akşam yeni gecedir
	K.saat = floorf(K.saat / 24.0) * 24.0 + 25.0
	denetle(C.ates(false)[0] != "", "gece yarısından sonra aynı gece")
	K.saat += 18.0
	denetle(C.ates(false)[0] == "", "ertesi akşam yeni ateş")
	# Akşama kadar dinlenmek yorgunluğu düşürür
	K.Ikmal.durum()["yorgun"] = 70.0
	C.gecir(10.0, 6.0)
	denetle(is_equal_approx(K.Ikmal.durum()["yorgun"], 10.0), "dinlenme yorgunluğu düşürür (%.0f)" % K.Ikmal.durum()["yorgun"])
	# Yakındaki düşman
	var d: Dictionary = K._ordu("haydut", "Kovalayan", -1, (o["konum"] as Vector2) + Vector2(3, 0), {"piyade": 9, "okcu": 0, "suvari": 0, "atli_okcu": 0})
	K.ordular.append(d)
	denetle(C.engel() != "", "düşman yakınken kampa sığınılmaz")
	K.ordular.erase(d)
	denetle(C.engel() == "", "düşman gidince açılır")
	# Kuşatma hazırlığı kampta da ilerler
	var kale: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "kale" and K.yer_krallik(y) == 1)[0]
	var eski: Vector2 = o["konum"]
	o["konum"] = kale["konum"] + Vector2(0, 4)
	K.savas_ilan(0, 1)
	K.Kusatma.kur(kale)
	denetle(K.Kusatma.etkin(), "kuşatma kuruldu")
	var is_once: String = var_to_str(K.kusatma)
	C.gecir(4.0)
	denetle(var_to_str(K.kusatma) != is_once, "kampta geçen saat hazırlığa işler")
	K.Kusatma.kaldir()
	K.savaslar.clear()
	o["konum"] = eski
	K.Kesif.hal_sec("kamp")
	K.yiyecek = 500.0
	K.Ikmal.durum()["yorgun"] = 0.0

func _buyruk() -> void:
	var o: Dictionary = K.oyuncu()
	var hiz: float = K.hiz(o)
	var guc: float = K.guc(o)
	var gor: float = K.Kesif.gorus()
	denetle(C.buyruk_ver("yuruyus") == "" and K.hiz(o) > hiz * 1.07 and C.buyruk_ver("nobet") != "", "zorlu yürüyüş")
	K.saat += 24.0
	denetle(C.buyruk() == "" and is_equal_approx(K.guc(o), guc), "buyruk bir gün sürer")
	C.buyruk_ver("silahbasi")
	denetle(K.guc(o) > guc * 1.02 and C.savas_morali() >= K.moral, "silah başı")
	K.saat += 24.0
	gor = K.Kesif.gorus()
	C.buyruk_ver("nobet")
	denetle(is_equal_approx(K.Kesif.gorus(), gor * 1.15), "çift nöbet")

func _konsey() -> void:
	var l := C.konsey()
	denetle(l.size() == 4 and l.all(func(x): return x[0] != "" and x[1] != ""), "dört danışman")
	var x: Dictionary = K.Yoldas.yeni("Mira Ok-gözü", 0.6)
	x["gorev"] = "izci"
	K.yoldaslar.append(x)
	denetle(C.konsey()[1][0] == "Mira Ok-gözü", "görevli yoldaş konuşur")

func _plan() -> void:
	for n in [0, 20, 60, 200]:
		var p := P.kur(n)
		var alanlar: Array = p["binalar"].map(func(b): return Rect2((b["merkez"] as Vector2) - b["boyut"] * 0.5, b["boyut"]))
		for i in alanlar.size():
			for j in i:
				denetle(not alanlar[i].intersects(alanlar[j]), "%d asker: %s / %s çakışmaz" % [n, p["binalar"][i], p["binalar"][j]])
			denetle(not alanlar[i].intersects(p["agil"]), "at çiti boş")
		for k in p["kapilar"]:
			denetle(alanlar.all(func(a): return not a.grow(0.45).has_point(p["kapilar"][k])), "kapı önü açık: " + k)
		# Kapıdan her yere yürünür
		var gor := {Vector2i(p["giris"]): true}
		var kuyruk: Array = [Vector2i(p["giris"])]
		while not kuyruk.is_empty():
			var c: Vector2i = kuyruk.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q: Vector2i = c + d
				if absi(q.x) <= 23 and absi(q.y) <= 23 and not gor.has(q) and not alanlar.any(func(a): return a.grow(0.45).has_point(Vector2(q))) and not p["agil"].grow(0.45).has_point(Vector2(q)):
					gor[q] = true
					kuyruk.append(q)
		for k in p["kapilar"]:
			denetle(gor.keys().any(func(q): return Vector2(q).distance_to(p["kapilar"][k]) < 1.6), "ulaşılır: " + k)
		var ag := P.yol_agi()
		for i in ag["dugum"].size():
			for j in ag["komsu"][i]:
				for t in 11:
					var q: Vector2 = (ag["dugum"][i] as Vector2).lerp(ag["dugum"][j], t / 10.0)
					denetle(alanlar.all(func(a): return not a.grow(0.9).has_point(q)), "yol açık %s" % q)

func _kayit() -> void:
	var once: Dictionary = C.durum().duplicate()
	K.kaydet()
	K.kamp = {}
	denetle(K.yukle(YUVA) and K.kamp == once and C.buyruk() == "nobet", "kamp kayıtta")
	denetle(C.dogrula(null).is_empty() and C.dogrula({"talim": "x", "buyruk": "yok", "buyruk_saat": INF}).is_empty(), "bozuk kayıt")

func _sahne() -> void:
	K.Kesif.hal_sec("kamp")
	K.oyuncu()["birlik"]["piyade"] = 40
	K.Sifa.durum()["yarali"] = [["piyade", 0, "", false, false, 5.0]]
	var s = load("res://sahneler/kamp.tscn").instantiate()
	add_child(s)
	for i in 20:
		await get_tree().physics_frame
	denetle(not s._cikiyor and s.oyuncu != null and s.kisiler.size() >= 10, "sahne açılır (%d kişi)" % (s.kisiler.size() if not s._cikiyor else 0))
	for tur in P.MEKANLAR:
		s.mekan_ac(tur)
		denetle(s.arayuz.pencere_acik(), "pencere: " + tur)
		await get_tree().process_frame
	K.saat += 24.0
	K.Ikmal.durum()["yorgun"] = 0.0
	s._is("talim", C.talim, "oldu")
	denetle(C.yapildi("talim") and s.arayuz.pencere_acik(), "sahneden talim")
	s._buyruklar()
	s._kapat()
	for k in s.kisiler:
		if k.rol in ["asker", "yoldas"]:
			s.konus(k)
			denetle(s.arayuz.pencere_acik(), "konuşma: " + k.rol)
			s._kapat()
	s._isinla("sifa")
	await get_tree().process_frame
	denetle(s.oyuncu.position.distance_to(Vector3(-11.4, 0.05, -9)) < 1.0, "mekâna gitme")
	var g: AskerGorsel = s.gorsel
	var once := g._boyalar.size()
	g.beden_uygula(K.oyuncu_gorunus)
	denetle(once > 0 and g._boyalar.size() == once, "Kamp görünümünü yenilemek boyaları çoğaltmaz")
	var son_boya: WeakRef = weakref(g._boyalar.values()[0].values()[0])
	s._cikiyor = true
	s.queue_free()
	await get_tree().process_frame
	denetle(son_boya.get_ref() == null, "Kapanan kampta malzeme tutulmaz")
