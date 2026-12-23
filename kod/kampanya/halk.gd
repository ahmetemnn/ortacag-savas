extends RefCounted
## 0.63 üç zümre: halk, soylular, işçiler. Vergi yükü, dilekçeler, suç, göç, öfke ve ayaklanma.
## Durum y["halk"] sözlüğünde, yalnız oyuncunun şehirlerinde. 50 hoşnutluk nötrdür: hiçbir şeye
## dokunulmayan eski şehirde sadakat ve gelir aynı kalır.

const Dilekce := preload("res://kod/kampanya/dilekceler.gd")
const ZUMRE := {
	"halk": ["Halk", 0.5, "70 üstünde gönüllüler artar, 30 altında insanlar göç eder"],
	"soylu": ["Soylular", 0.2, "70 üstünde garnizona adam yollar, 30 altında garnizon çok yavaş dolar"],
	"isci": ["İşçiler", 0.3, "70 üstünde inşaat hızlanır, 30 altında iş bırakır"],
}
const VERGI := {"halk": [10.0, 0.0, -12.0], "soylu": [6.0, 0.0, -8.0], "isci": [8.0, 0.0, -10.0]}
## Yapı seviyesi başına zümrenin hoşnutluğu
const YAPI := {
	"halk": {"firin": 3.0, "kuyu": 3.0, "meydan": 3.0, "hamam": 2.0, "sifahane": 2.0},
	"soylu": {"hazine": 3.0, "mahkeme": 3.0, "medrese": 3.0, "ibadethane": 2.0, "hara": 2.0},
	"isci": {"lonca": 4.0, "degirmen": 2.0, "ambar": 2.0, "liman": 2.0, "han": 2.0},
}
## Yükün kime bindiği: ad, gelir çarpanı, zümre etkileri
const YUK := {
	"esit": ["Eşit", 1.0, {}],
	"soylu": ["Soylulara", 1.06, {"soylu": -24.0, "halk": 4.0, "isci": 3.0}],
	"isci": ["İşçilere", 1.08, {"isci": -24.0, "soylu": 6.0}],
	"halk": ["Halka", 1.10, {"halk": -22.0, "soylu": 6.0}],
}
const BOS := {"halk": 50.0, "soylu": 50.0, "isci": 50.0, "yuk": "esit", "ofke": 0.0, "goc": 0.0,
	"dilekce": "", "dilekce_gun": 0, "isyan": 0, "son": ""}
const KUSKUN := 30.0
const HOSNUT := 70.0
const OFKE_ESIK := 30.0      # sadakat bunun altındayken öfke birikir
const DILEKCE_SURE := 7
const KAMP_YAKIN := 35.0
const ISYAN_SURE := 10       # bu kadar gün çözülmezse isyancılar kapıya dayanır

# ---------------------------------------------------------------- durum

static func durum(y: Dictionary) -> Dictionary:
	if not y.get("halk") is Dictionary:
		y["halk"] = BOS.duplicate()
		y["halk"]["dilekce_gun"] = Kampanya.gun() + 3 + absi(hash(y.get("ad", ""))) % 6
	return y["halk"]

static func deger(y: Dictionary, ad: String):
	var h = y.get("halk")
	return h.get(ad, BOS[ad]) if h is Dictionary else BOS[ad]

static func dogrula(y: Dictionary) -> void:
	if not y.has("halk"):
		return
	if not y["halk"] is Dictionary or y.get("tur") != "sehir":
		y.erase("halk")
		return
	var t := BOS.duplicate()
	for ad in BOS:
		var d = y["halk"].get(ad)
		if BOS[ad] is String:
			if d is String:
				t[ad] = d
		elif (d is int or d is float) and is_finite(float(d)):
			t[ad] = clampi(int(clampf(d, 0, 1e9)), 0, Kampanya.gun() + 30) if BOS[ad] is int else clampf(float(d), 0.0, 100.0)
	t["goc"] = clampf(float(y["halk"].get("goc", 0.0)) if y["halk"].get("goc") is float and is_finite(y["halk"]["goc"]) else 0.0, -0.3, 0.3)
	if not YUK.has(t["yuk"]):
		t["yuk"] = "esit"
	if not Dilekce.LISTE.has(t["dilekce"]):
		t["dilekce"] = ""
	if not Dilekce.LISTE.has(t["son"]):
		t["son"] = ""
	y["halk"] = t

# ---------------------------------------------------------------- hoşnutluk

static func kalemler(y: Dictionary, zumre: String) -> Array:
	var K := Kampanya
	var k: Array = [["Alışkanlık", 50.0], ["Vergi", VERGI[zumre][K.vergi_kademesi(y)]]]
	k.append(["Vergi yükü", float(YUK[deger(y, "yuk")][2].get(zumre, 0.0))])
	var yapi := 0.0
	for tur in YAPI[zumre]:
		yapi += YAPI[zumre][tur] * K.bina_seviye(y, tur)
	k.append(["Yapılar", yapi])
	k.append(["Yönetim ve kanunlar", K.Yonetim.etki(zumre)])
	match zumre:
		"halk":
			if K.krallik_savasta(y["krallik"]):
				k.append(["Savaş", -4.0])
			if K.Maliye.odenek_var("halk"):
				k.append(["Aşevi", 8.0])
		"soylu":
			if K.Yapi.deger(y, "guvenlik") < K.Yapi.DUSUK:
				k.append(["Hırsızlık", -6.0])
		"isci":
			if y.has("atolye") and not K.atolye_kapali(y):
				k.append(["İşletmen iş veriyor", 5.0])
	return k.filter(func(x): return x[1] != 0.0)

static func hedef(y: Dictionary, zumre: String) -> float:
	return clampf(kalemler(y, zumre).reduce(func(t, x): return t + float(x[1]), 0.0), 0.0, 100.0)

## Sadakate katkı: nüfus payıyla ağırlıklı ortalamanın nötrden farkı
static func sadakat_payi(y: Dictionary) -> float:
	var t := 0.0
	for z in ZUMRE:
		t += (float(deger(y, z)) - 50.0) * float(ZUMRE[z][1])
	return t * 0.45

static func gelir_carpani(y: Dictionary) -> float:
	return 0.0 if isyanda(y) else float(YUK[deger(y, "yuk")][1])

static func en_ofkeli(y: Dictionary) -> String:
	var en := "halk"
	for z in ZUMRE:
		if float(deger(y, z)) < float(deger(y, en)):
			en = z
	return en

static func hosnut(y: Dictionary, z: String) -> bool:
	return Kampanya.Yapi.yonetilen(y) and float(deger(y, z)) > HOSNUT

static func kuskun(y: Dictionary, z: String) -> bool:
	return Kampanya.Yapi.yonetilen(y) and float(deger(y, z)) < KUSKUN

static func yuk_sec(y: Dictionary, yuk: String) -> String:
	if not Kampanya.sehir_yonetilir(y) or not YUK.has(yuk):
		return "Vergi yükü değiştirilemedi."
	durum(y)["yuk"] = yuk
	return ""

static func _ekle(y: Dictionary, z: String, n: float) -> void:
	var h := durum(y)
	h[z] = clampf(float(h[z]) + n, 0.0, 100.0)

# ---------------------------------------------------------------- gün

static func gunluk() -> void:
	var K := Kampanya
	var yeni_dilekce := false
	for y in K.yerlesimler:
		if not K.Yapi.yonetilen(y):
			continue
		var h := durum(y)
		for z in ZUMRE:
			h[z] = move_toward(float(h[z]), hedef(y, z), 1.5)
		if isyanda(y):
			_isyan_gunu(y, h)
			if y["sahip"] != "Sen":
				continue
		else:
			_suc_gunu(y)
			_ofke_gunu(y, h)
		_goc_gunu(y, h)
		if String(h["dilekce"]) != "" and K.gun() - int(h["dilekce_gun"]) >= DILEKCE_SURE:
			var z: String = Dilekce.LISTE[h["dilekce"]]["zumre"]
			_ekle(y, z, -8.0)
			K.haber("Gün %d: %s dilekçesi yanıtsız kaldı, %s kırgın." % [K.gun(), y["ad"], ZUMRE[z][0].to_lower()])
			_dilekce_kapat(h)
		elif String(h["dilekce"]) == "" and not yeni_dilekce and not isyanda(y) and K.gun() >= int(h["dilekce_gun"]) and K.sehir_yonetilir(y):
			yeni_dilekce = _dilekce_sec(y, h)

static func _suc_gunu(y: Dictionary) -> void:
	var K := Kampanya
	var acik: float = K.Yapi.DUSUK - K.Yapi.deger(y, "guvenlik")
	if acik <= 0.0 or randf() > 0.03 + acik * 0.004:
		return
	match randi() % 3:
		0:
			var n := mini(K.altin, 10 + int(acik * randf_range(1.0, 2.5)))
			K.Maliye.kalem = "sehir"
			K.altin -= n
			K.haber("Gün %d: %s sokaklarında tahsildar soyuldu, %d altın gitti." % [K.gun(), y["ad"], n])
		1:
			y["refah"] = K.refah(y) * 0.985
			K.haber("Gün %d: %s pazarında dükkânlar soyuldu, esnaf zararda." % [K.gun(), y["ad"]])
		2:
			if y.get("insaat") is Dictionary and y["insaat"].get("kalan") is int:
				y["insaat"]["kalan"] += 1
				K.haber("Gün %d: %s inşaatından kereste çalındı, iş bir gün gecikti." % [K.gun(), y["ad"]])
			else:
				_ekle(y, "soylu", -3.0)
				K.haber("Gün %d: %s konaklarından birine hırsız girdi, soylular bekçi istiyor." % [K.gun(), y["ad"]])

static func _ofke_gunu(y: Dictionary, h: Dictionary) -> void:
	var K := Kampanya
	var once: float = h["ofke"]
	var s: float = K.Yapi.deger(y, "sadakat")
	var artis := minf(12.0, (OFKE_ESIK - s) * 0.6) if s < OFKE_ESIK else -5.0
	if K.Yapi.deger(y, "devriye") > K.gun():
		artis -= 3.0
	h["ofke"] = clampf(once + artis, 0.0, 100.0)
	if once < 40.0 and h["ofke"] >= 40.0:
		K.haber("Gün %d: %s hanlarında adın fısıltıyla anılıyor. Öfke birikiyor." % [K.gun(), y["ad"]])
	elif once < 70.0 and h["ofke"] >= 70.0:
		K.haber("Gün %d: %s meydanında kalabalık toplanıyor. Birkaç güne ayaklanma çıkabilir." % [K.gun(), y["ad"]])
	elif h["ofke"] >= 100.0:
		ayaklan(y)

static func _goc_gunu(y: Dictionary, h: Dictionary) -> void:
	var K := Kampanya
	if not kuskun(y, "halk") and not isyanda(y):
		h["goc"] = move_toward(float(h["goc"]), 0.0, 0.001)
		return
	if float(h["goc"]) <= -0.25:
		return
	h["goc"] = float(h["goc"]) - 0.005
	# Gidenler, halkı hoşnut en yakın şehrine yerleşir; yoksa başka diyara gider
	var en := {}
	for z in K.yerlesimler:
		if z != y and K.Yapi.yonetilen(z) and float(deger(z, "halk")) >= 50.0 and not isyanda(z):
			if en.is_empty() or (z["konum"] as Vector2).distance_to(y["konum"]) < (en["konum"] as Vector2).distance_to(y["konum"]):
				en = z
	if not en.is_empty():
		durum(en)["goc"] = minf(0.25, float(durum(en)["goc"]) + 0.004)
	if K.gun() % 7 == 0:
		K.haber("Gün %d: %s kapısından yüklü arabalar çıkıyor, insanlar %s göçüyor." % [K.gun(), y["ad"], "%s şehrine" % en["ad"] if not en.is_empty() else "başka diyarlara"])

# ---------------------------------------------------------------- dilekçe

static func _dilekce_kapat(h: Dictionary) -> void:
	h["dilekce"] = ""
	h["dilekce_gun"] = Kampanya.gun() + randi_range(9, 15)

static func _kosul(y: Dictionary, k: String) -> bool:
	var K := Kampanya
	match k:
		"": return true
		"savas": return K.krallik_savasta(y["krallik"])
		"baris": return not K.krallik_savasta(y["krallik"])
		"kamp": return K.ordular.any(func(o): return o["tur"] == "haydut" and not o.has("ayaklanma") and not o.has("sabit") and not o.has("avci") and (o["konum"] as Vector2).distance_to(y["konum"]) < KAMP_YAKIN) \
			or K.yerlesimler.any(func(z): return z.get("kamp_var", false) and (z["konum"] as Vector2).distance_to(y["konum"]) < KAMP_YAKIN)
		"suc": return K.Yapi.deger(y, "guvenlik") < 45.0
		"yuksek_vergi": return K.vergi_kademesi(y) == 2
		"insaat": return not K.Insaat._proje(y, K.Insaat._binalar(y)).is_empty()
		"isletme": return y.has("atolye")
	return false

static func _dilekce_sec(y: Dictionary, h: Dictionary) -> bool:
	var K := Kampanya
	var acik := {}
	for z in K.yerlesimler:
		acik[deger(z, "dilekce")] = true
	var uygun: Array = Dilekce.LISTE.keys().filter(func(d): return not acik.has(d) and d != h["son"] and _kosul(y, Dilekce.LISTE[d].get("kosul", "")))
	if uygun.is_empty():
		return false
	# Koşullu dilekçe günün derdidir: iki kat olası
	uygun += uygun.filter(func(d): return Dilekce.LISTE[d].get("kosul", "") != "")
	h["dilekce"] = uygun[randi() % uygun.size()]
	h["dilekce_gun"] = K.gun()
	K.haber("Gün %d: %s şehrinden dilekçe geldi: %s. Şehir yönetiminde %d gün içinde yanıtla." % [K.gun(), y["ad"], Dilekce.LISTE[h["dilekce"]]["ad"], DILEKCE_SURE])
	return true

## Bedeller şehrin büyüklüğüne göre
static func bedel(y: Dictionary, etki: Dictionary) -> int:
	return int(roundf(float(etki.get("altin", 0)) * clampf(Kampanya.Yapi.nufus(y) / 8000.0, 0.6, 1.8) / 5.0)) * 5

static func etki_yazisi(y: Dictionary, etki: Dictionary) -> String:
	var p: Array[String] = []
	var a := bedel(y, etki)
	if a != 0:
		p.append("%+d altın" % a)
	for ad in etki:
		var d = etki[ad]
		match ad:
			"altin": pass
			"goc": p.append("nüfus %s" % ("artar" if d > 0 else "azalır"))
			"refah": p.append("refah %%%+d" % int(d))
			"gonullu": p.append("%d gönüllü" % int(d))
			_: p.append("%s %+d" % [{"halk": "halk", "soylu": "soylular", "isci": "işçiler", "sadakat": "sadakat", "guvenlik": "güvenlik", "un": "ün", "ofke": "öfke"}[ad], int(d)])
	return ", ".join(p)

static func yanitla(y: Dictionary, i: int) -> String:
	var K := Kampanya
	var h := durum(y)
	var d: String = h["dilekce"]
	if not K.sehir_yonetilir(y) or not Dilekce.LISTE.has(d) or i < 0 or i >= Dilekce.LISTE[d]["secenekler"].size():
		return "Bekleyen dilekçe yok."
	var e: Dictionary = Dilekce.LISTE[d]["secenekler"][i][1]
	var a := bedel(y, e)
	if K.altin + a < 0:
		return "%d altın gerekli." % -a
	K.Maliye.kalem = "sehir"
	K.altin += a
	var kent: Dictionary = K.Yapi.durum(y)
	for ad in e:
		match ad:
			"halk", "soylu", "isci": _ekle(y, ad, e[ad])
			"sadakat", "guvenlik": kent[ad] = clampf(float(kent[ad]) + e[ad], 0.0, 100.0)
			"goc": h["goc"] = clampf(float(h["goc"]) + e[ad], -0.25, 0.25)
			"refah": y["refah"] = K.refah(y) * (1.0 + e[ad] / 100.0)
			"un": K.un = maxi(0, K.un + int(e[ad]))
			"ofke": h["ofke"] = clampf(float(h["ofke"]) + e[ad], 0.0, 95.0)
			"gonullu":
				if y.has("gonullu"):
					y["gonullu"]["piyade"] = int(y["gonullu"].get("piyade", 0)) + int(e[ad])
	_dilekce_kapat(h)
	h["son"] = d
	return ""

# ---------------------------------------------------------------- ayaklanma

static func isyanda(y: Dictionary) -> bool:
	return int(deger(y, "isyan")) > 0 and Kampanya.Yapi.yonetilen(y)

static func isyancilar(y: Dictionary) -> Dictionary:
	for o in Kampanya.ordular:
		if o.get("ayaklanma", "") == y["ad"]:
			return o
	return {}

static func ayaklan(y: Dictionary) -> void:
	var K := Kampanya
	var h := durum(y)
	if isyanda(y):
		return
	var z := en_ofkeli(y)
	var n := clampi(K.Yapi.nufus(y) / 260, 14, 48)
	var birlik := {"piyade": int(n * 0.75), "okcu": n - int(n * 0.75), "suvari": 0, "atli_okcu": 0}
	if z == "soylu":  # soyluların atı ve silahı var, adamı az
		birlik = {"piyade": int(n * 0.4), "okcu": int(n * 0.15), "suvari": int(n * 0.25), "atli_okcu": 0}
	var p: Vector2 = y["konum"]
	for yon in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var aday: Vector2 = p + yon * 8.0
		if K.gecilir_mi(aday) and not K.yol_bul(p, aday).is_empty():
			p = aday
			break
	var o: Dictionary = K._ordu("haydut", {"halk": "Ayaklanan halk", "soylu": "Asi soylular", "isci": "Ayaklanan işçiler"}[z] + " · " + y["ad"], -1, p, birlik)
	o["ayaklanma"] = y["ad"]
	K.ordular.append(o)
	h["isyan"] = K.gun()
	if String(h["dilekce"]) != "":
		_dilekce_kapat(h)
	K.haber("Gün %d: %s ayaklandı! Vergi durdu. %d gün içinde uzlaş ya da isyancıları dağıt, yoksa şehre saldıracaklar." % [K.gun(), y["ad"], ISYAN_SURE])

static func _bitir(y: Dictionary) -> void:
	var h := durum(y)
	h["isyan"] = 0
	h["ofke"] = 0.0
	var k: Dictionary = Kampanya.Yapi.durum(y)
	k["sadakat"] = maxf(38.0, float(k["sadakat"]))
	var o := isyancilar(y)
	if not o.is_empty():
		Kampanya.ordular.erase(o)

static func uzlasma_bedeli(y: Dictionary) -> int:
	return 150 + Kampanya.Yapi.nufus(y) / 30

static func uzlas(y: Dictionary) -> String:
	var K := Kampanya
	if not isyanda(y) or not K.bekleyen_savas.is_empty():
		return "Şu anda uzlaşamazsın."
	if K.altin < uzlasma_bedeli(y):
		return "%d altın gerekli." % uzlasma_bedeli(y)
	K.Maliye.kalem = "sehir"
	K.altin -= uzlasma_bedeli(y)
	y["vergi"] = 0
	durum(y)["yuk"] = "esit"
	_ekle(y, en_ofkeli(y), 25.0)
	_bitir(y)
	K.haber("Gün %d: %s ile uzlaştın. Vergi düştü, kalabalık evine döndü." % [K.gun(), y["ad"]])
	return ""

## Garnizonu isyancıların üstüne sürer. Döner: kısa sonuç metni.
static func garnizonla_dagit(y: Dictionary) -> String:
	var K := Kampanya
	var o := isyancilar(y)
	if o.is_empty() or not K.bekleyen_savas.is_empty():
		return "Ortada dağıtılacak kalabalık yok."
	var g: Dictionary = K.garnizon_ordusu(y)
	K.Birlikler.garnizon_kadrosu(y)
	var kazandi: bool = K.otomatik_coz(g, o, 1.0, true)
	y["garnizon"] = g["birlik"]
	K.Birlikler.garnizon_kadrosu(y)  # düşenler ocak askerleriyle milis arasında oranlanır
	if kazandi or K.toplam(o["birlik"]) <= 0:
		K.yenildi(o)
		return "Garnizon isyancıları dağıttı."
	return "Garnizon geri püskürtüldü, isyancılar %d kişi." % K.toplam(o["birlik"])

## Kampanya.yenildi: isyancı ordusu dağıldı.
static func bastirildi(o: Dictionary) -> void:
	var K := Kampanya
	var y: Dictionary = K.yerlesim_bul(o["ayaklanma"])
	if y.is_empty() or not isyanda(y):
		return
	_ekle(y, en_ofkeli(y), -6.0)
	y["refah"] = K.refah(y) * 0.95
	_bitir(y)
	K.haber("Gün %d: %s ayaklanması bastırıldı. Sokaklar sessiz, ama kimse unutmadı." % [K.gun(), y["ad"]])

## Şehir el değiştirince zümre kaydı ve ortadaki isyancılar da gider.
static func temizle(y: Dictionary) -> void:
	y.erase("halk")
	Kampanya.ordular = Kampanya.ordular.filter(func(o): return o.get("ayaklanma", "") != y["ad"])

## Yüklemede: şehri artık ayaklanmada olmayan isyancı ordular kalkar.
static func sahipsizleri_sil() -> void:
	var K := Kampanya
	K.ordular = K.ordular.filter(func(o): return not o.has("ayaklanma") or isyanda(K.yerlesim_bul(String(o["ayaklanma"]))))

static func _isyan_gunu(y: Dictionary, h: Dictionary) -> void:
	var K := Kampanya
	y["refah"] = K.refah(y) * 0.99
	var o := isyancilar(y)
	if o.is_empty():
		_bitir(y)
		return
	if K.gun() - int(h["isyan"]) < ISYAN_SURE or not K.bekleyen_savas.is_empty():
		return
	var g: Dictionary = K.garnizon_ordusu(y)
	K.Birlikler.garnizon_kadrosu(y)
	var aldi: bool = K.otomatik_coz(o, g, K.Yapi.sur_carpani(y))
	y["garnizon"] = g["birlik"]
	K.Birlikler.garnizon_kadrosu(y)  # düşenler ocak askerleriyle milis arasında oranlanır
	if not aldi:
		K.yenildi(o)
		return
	var lord := _yeni_efendi(y)
	K.ordular.erase(o)
	if lord.is_empty():
		_bitir(y)
		return
	K.haber("Gün %d: %s isyancıları surları aştı ve kapıyı %s için açtı." % [K.gun(), y["ad"], lord["ad"]])
	K.yz_ele_gecir(lord, y)
	if is_instance_valid(HaritaSahne.ornek):
		HaritaSahne.ornek._yerlesim_yenile(y)

## Şehri devralacak lord: hizmet ettiğin krallıktan, kendi krallığın varsa toprağın eski halkından; yoksa en yakını.
static func _yeni_efendi(y: Dictionary) -> Dictionary:
	var K := Kampanya
	var istenen: int = K.bolge(y["konum"].x, y["konum"].y) if K.statu == "kral" else int(y["krallik"])
	var en := {}
	var en_uz := INF
	for o in K.ordular:
		if o["tur"] != "lord" or o.get("esir", false) or o.get("durum", "") == "yenik" or o["krallik"] == K.OYUNCU_K:
			continue
		var uz: float = (o["konum"] as Vector2).distance_to(y["konum"]) + (0.0 if o["krallik"] == istenen else 10000.0)
		if uz < en_uz:
			en = o
			en_uz = uz
	return en
