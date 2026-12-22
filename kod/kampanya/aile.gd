extends RefCounted
## 0.72 aile: yaş, çocuklar, eğitim, soy ağacı, isteğe bağlı kalıcı ölüm.
## Durum Kampanya.aile sözlüğünde. Aile takvimi oyun takviminden hızlıdır: sekiz gün bir yaş.
## Eski kayıtlarda yaşlanma ve ölüm kapalı gelir; ikisi de Aile sayfasından açılır.

const YAS_GUN := 8
const YETISKIN := 15
const EGITIM_YASI := 5
const COCUK_AZAMI := 4
const EGITIM_BEDEL := 80
const CEYIZ := 150
const DUGUN_ARA := 30         # aynı sarayla iki düğün arası
const DEVIR_ARA := 14
const YASLI := 50
const OLUM_YASI := 60
const DUSME_OLUMU := 0.05      # kalıcı ölüm açıkken yenilgide
const BASLANGIC_YASI := [20, 30, 45]
const ADLAR := ["Aral", "Umay", "Tuna", "Defne", "Alp", "Sera", "Ilgaz", "Nil", "Bora", "Ayla", "Doruk", "Elif", "Kaan", "Selin", "Yağız", "Derya"]

## [ad, metin, beceriler]
const EGITIMLER := {
	"kilic": ["Silah ustası", "Kılıç, kalkan ve at", ["tek_el", "savunma", "binicilik"]],
	"av": ["Avcıbaşı", "Yay, iz ve uzun yol", ["okculuk", "izcilik", "atletizm"]],
	"defter": ["Kâtip", "Pazar, defter ve zanaat", ["ticaret", "idare", "zanaat"]],
	"saray": ["Saray hocası", "Söz, buyruk ve sır", ["liderlik", "soz", "gizlilik"]],
	"sefer": ["Yaşlı komutan", "Sefer, kuşatma ve azık", ["taktik", "kusatma", "levazim"]],
	"sifa": ["Hekim", "Yara, ot ve sabır", ["hekimlik", "levazim", "soz"]],
}

static func varsayilan() -> Dictionary:
	return {"yas": 30.0, "yaslan": false, "olum": false, "cocuklar": [], "agac": [], "dogum": 0, "nasihat": 0, "devir": -99, "dugun": {}}

static func durum() -> Dictionary:
	if Kampanya.aile.is_empty():
		Kampanya.aile = varsayilan()
		Kampanya.aile["yas"] = float(BASLANGIC_YASI[clampi(int(Kampanya.oyuncu_gorunus.get("yas", 1)), 0, 2)])
	return Kampanya.aile

## Yeni oyunda yaşlanma açık, kalıcı ölüm kapalı başlar.
static func baslat() -> void:
	Kampanya.aile = {}
	durum()["yaslan"] = true

static func _s(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var d := varsayilan()
	var g: int = Kampanya.gun()
	d["yas"] = _s(v.get("yas"), 15, 120, 30)
	d["yaslan"] = (v.get("yaslan") is bool and v["yaslan"])
	d["olum"] = (v.get("olum") is bool and v["olum"])
	d["dogum"] = int(_s(v.get("dogum"), 0, g + 200, 0))
	d["nasihat"] = int(_s(v.get("nasihat"), 0, g + 60, 0))
	d["devir"] = int(_s(v.get("devir"), -99, g, -99))
	if v.get("dugun") is Dictionary:
		for k in v["dugun"]:
			if k is int and k >= 0 and k < 8:
				d["dugun"][k] = int(_s(v["dugun"][k], 0, g, 0))
	if v.get("duyuru") is String and v["duyuru"] != "":
		d["duyuru"] = v["duyuru"].left(300)
	if v.get("cocuklar") is Array:
		for c in v["cocuklar"].slice(0, COCUK_AZAMI * 2):
			if c is Dictionary and c.get("ad") is String:
				var b := {}
				if c.get("bilgi") is Dictionary:
					for e in c["bilgi"]:
						if EGITIMLER.has(e):
							b[e] = _s(c["bilgi"][e], 0, 100, 0)
				d["cocuklar"].append({"ad": c["ad"].left(24), "yas": _s(c.get("yas"), 0, 120, 0), "egitim": c["egitim"] if c.get("egitim") is String and EGITIMLER.has(c["egitim"]) else "", "bilgi": b,
					"kardes": c.get("kardes") is bool and c["kardes"], "huy": c["huy"] if Kampanya.Soylular.VARIS_HUYU.has(c.get("huy")) else _huy_sec(c["ad"])})
	if v.get("agac") is Array:
		for a in v["agac"].slice(-24):
			if a is Dictionary and a.get("ad") is String:
				d["agac"].append({"ad": a["ad"], "es": a["es"] if a.get("es") is String else "", "yas": int(_s(a.get("yas"), 0, 130, 0)), "son": a["son"] if a.get("son") is String else "", "gun": int(_s(a.get("gun"), 0, g, 0)), "un": int(_s(a.get("un"), 0, 1e6, 0)), "cocuk": int(_s(a.get("cocuk"), 0, 9, 0))})
	return d

# ---------------------------------------------------------------- yaş

static func yas() -> int:
	return int(durum()["yas"])

static func yasli() -> int:
	return maxi(0, yas() - YASLI) if durum()["yaslan"] else 0

## Yaşlılık savaşta canı azaltır, sofrada sözü ağırlaştırır.
static func can() -> float:
	return -minf(25.0, yasli() * 1.5)

static func ikna() -> float:
	return minf(6.0, yasli() * 0.4)

## Emekli olan ebeveynin nasihati
static func ogrenme() -> float:
	return 1.1 if int(Kampanya.aile.get("nasihat", 0)) > Kampanya.gun() else 1.0

static func olum_sansi() -> float:
	return 0.0 if not durum()["olum"] or not durum()["yaslan"] or yas() < OLUM_YASI else 0.0012 * (yas() - OLUM_YASI + 2)

# ---------------------------------------------------------------- çocuklar

static func yetiskin(c: Dictionary) -> bool:
	return float(c["yas"]) >= YETISKIN

static func yetiskinler() -> Array:
	var l: Array = Kampanya.aile.get("cocuklar", []).filter(yetiskin)
	# Önce kendi çocukların, sonra kardeşlerin; ikisi de yaş sırasıyla
	l.sort_custom(func(a, b): return float(a["yas"]) > float(b["yas"]) if a["kardes"] == b["kardes"] else not a["kardes"])
	return l

static func ozler() -> Array:
	return Kampanya.aile.get("cocuklar", []).filter(func(c): return not c["kardes"])

static func kardesler() -> Array:
	return Kampanya.aile.get("cocuklar", []).filter(func(c): return c["kardes"])

## Yeni aile üyesi; huyu doğuştandır, ad değişince değişmez.
static func uye(ad: String, y := 0.0, bilgi := {}) -> Dictionary:
	return {"ad": ad, "yas": y, "egitim": "", "bilgi": bilgi, "kardes": false, "huy": _huy_sec(ad)}

static func bul(ad: String) -> Dictionary:
	for c in Kampanya.aile.get("cocuklar", []):
		if c["ad"] == ad:
			return c
	return {}

static func huy(ad: String) -> String:
	var c := bul(ad)
	return c["huy"] if not c.is_empty() else _huy_sec(ad)

static func _huy_sec(ad: String) -> String:
	var h: Array = Kampanya.Soylular.VARIS_HUYU.keys()
	return h[absi(hash("varis:" + ad)) % h.size()]

static func _yeni_ad() -> String:
	var bos: Array = ADLAR.filter(func(a): return bul(a).is_empty() and Kampanya.oyuncu_adi.get_slice(" ", 0) != a)
	return bos[randi() % bos.size()]

static func es_yasi() -> float:
	return float(Kampanya.es.get("yas", 30)) + (Kampanya.gun() - int(Kampanya.es.get("gun", 0))) / float(YAS_GUN)

## 0.72 öncesi evlilikte eşin yaşı yazılı değildir: bugün otuz sayılır.
static func es_onar() -> void:
	var e: Dictionary = Kampanya.es
	if not e.is_empty() and not (e.get("yas") is int or e.get("yas") is float):
		e["yas"] = 30.0 - (Kampanya.gun() - int(e.get("gun", 0))) / float(YAS_GUN)

static func _dogum_gunu() -> void:
	var K := Kampanya
	var d := durum()
	if K.es.is_empty() or ozler().size() >= COCUK_AZAMI or K.gun() < maxi(int(d["dogum"]), int(K.es.get("gun", 0)) + 12):
		return
	if es_yasi() > 48.0 or randf() > 0.05:
		return
	var ad := _yeni_ad()
	d["cocuklar"].append(uye(ad))
	d["dogum"] = K.gun() + 30
	K.moral = minf(100.0, K.moral + 5.0)
	K.haber("Gün %d: Bir çocuğun oldu! Adını %s koydun. Aile sayfasından değiştirebilirsin." % [K.gun(), ad])

static func ad_ver(eski: String, yeni: String) -> String:
	var c := bul(eski)
	var a := Kampanya.Yonetim.ad_temizle(yeni)
	if c.is_empty():
		return "Böyle bir çocuğun yok."
	var kullanilan: Array = Kampanya.Soylular.varisler().map(func(x): return x[0]) + [Kampanya.es.get("varis", ""), Kampanya.es.get("ilk_varis", ""), Kampanya.oyuncu_adi]
	if a == "" or (a != eski and (not bul(a).is_empty() or kullanilan.has(a))):
		return "Bu ad kullanılamaz."
	if Kampanya.es.get("varis", "") == eski:
		Kampanya.es["varis"] = a
	if Kampanya.es.get("ilk_varis", "") == eski:
		Kampanya.es["ilk_varis"] = a
	c["ad"] = a
	return ""

static func egitim_engeli(c: Dictionary, e: String) -> String:
	if c.is_empty() or not EGITIMLER.has(e):
		return "Geçersiz seçim."
	if int(c["yas"]) < EGITIM_YASI:
		return "Eğitim %d yaşında başlar." % EGITIM_YASI
	if yetiskin(c):
		return "Eğitimi bitti."
	if c["egitim"] == e:
		return "Zaten bu hocadan ders alıyor."
	if Kampanya.altin < EGITIM_BEDEL:
		return "%d altın gerekli." % EGITIM_BEDEL
	return ""

static func egit(ad: String, e: String) -> String:
	var c := bul(ad)
	var h := egitim_engeli(c, e)
	if h != "":
		return h
	Kampanya.Maliye.isle("diger", -EGITIM_BEDEL)
	c["egitim"] = e
	return ""

## Öğrendiklerinin yetişkinlikte vereceği beceri puanları {beceri: puan}
static func mirasi(c: Dictionary) -> Dictionary:
	var t := {}
	for e in c.get("bilgi", {}):
		for b in EGITIMLER[e][2]:
			t[b] = int(t.get(b, 0)) + int(float(c["bilgi"][e]) * (0.06 if c["kardes"] else 0.12))  # kardeşin öğrendiği klana yarı yansır
	return t

static func evlendir_engeli(c: Dictionary, k: int) -> String:
	var K := Kampanya
	if c.is_empty() or not yetiskin(c):
		return "Yetişkin değil."
	if k < 0 or k >= 8 or not K.yasiyor(k) or K.oyuncuya_dusman(k) or k == K.oyuncu_krallik:
		return "Bu sarayla düğün yapılamaz."
	if int(K.iliski[k]) < -20:
		return "Seninle konuşmuyorlar."
	var kalan: int = int(durum()["dugun"].get(k, -99)) + DUGUN_ARA - K.gun()
	if kalan > 0:
		return "Bu sarayla %d gün sonra yeniden düğün yapılabilir." % kalan
	if K.altin < CEYIZ:
		return "Çeyiz için %d altın gerekli." % CEYIZ
	return ""

## Yetişkin çocuk başka saraya gelin ya da damat gider: ilişki artar, mirastan çıkar.
static func evlendir(ad: String, k: int) -> String:
	var K := Kampanya
	var c := bul(ad)
	var h := evlendir_engeli(c, k)
	if h != "":
		return h
	K.Maliye.isle("diplomasi", -CEYIZ)
	durum()["dugun"][k] = K.gun()
	durum()["cocuklar"].erase(c)
	if K.es.get("varis", "") == ad:
		_varis_tazele()
	K.iliski_degistir(k, 18)
	K.Diplomasi.guven_ekle(k, 12.0)
	K.haber("Gün %d: %s, %s sarayında evlendi. İki aile artık akraba." % [K.gun(), ad, K.kr(k)["ad"]])
	return ""

## En büyük yetişkin çocuk varis olur; yoksa kuzene dönülür.
static func _varis_tazele() -> void:
	var K := Kampanya
	if K.es.is_empty():
		return
	if not K.es.has("ilk_varis"):
		K.es["ilk_varis"] = K.es["varis"]
	var l := yetiskinler()
	K.es["varis"] = l[0]["ad"] if not l.is_empty() else K.es["ilk_varis"]

static func _buyut(gun: float) -> void:
	var K := Kampanya
	for c in durum()["cocuklar"]:
		var once := yetiskin(c)
		c["yas"] = float(c["yas"]) + gun / YAS_GUN
		if not once and c["egitim"] != "" and int(c["yas"]) >= EGITIM_YASI:
			c["bilgi"][c["egitim"]] = minf(100.0, float(c["bilgi"].get(c["egitim"], 0.0)) + gun * 1.3)
		if not once and yetiskin(c):
			c["egitim"] = ""
			var degisti := false
			# Hükümdarın elle seçtiği varise dokunulmaz
			var elle: bool = K.Yonetim.kral() and K.Soylular.durum()["veraset"] == "secilen" and K.es.get("elle", false)
			if not K.es.is_empty() and not elle and (bul(K.es["varis"]).is_empty() or bul(K.es["varis"])["kardes"]):
				_varis_tazele()
				degisti = K.es["varis"] == c["ad"]
			K.haber("Gün %d: %s yetişkin oldu%s." % [K.gun(), c["ad"], ", artık varisin" if degisti else ""])

# ---------------------------------------------------------------- devir ve ölüm

## Kampanya.miras_devret ve ölüm buradan geçer. Yeni kişinin yaşı ve aldığı eğitim uygulanır.
static func devral(ad: String, son: String) -> void:
	var K := Kampanya
	var d := durum()
	var c := bul(ad)
	if not c.is_empty() and not yetiskin(c):
		c = {}
	d["agac"].append({"ad": K.oyuncu_adi, "es": K.es.get("ad", ""), "yas": yas(), "son": son, "gun": K.gun(), "un": K.un, "cocuk": ozler().size()})
	while d["agac"].size() > 24:
		d["agac"].pop_front()
	if c.is_empty():
		d["yas"] = 24.0
	else:
		d["yas"] = float(c["yas"])
		var m := mirasi(c)
		for b in m:
			K.yetenek[b] = mini(K.YETENEK_SINIRI, K.yetenek_al(b) + int(m[b]))
		d["cocuklar"].erase(c)
	# Eski reisin çocukları yeni reisin kardeşi (ya da akrabası) olur; onun kardeşleri klandan ayrılır
	d["cocuklar"] = ozler()
	for x in d["cocuklar"]:
		x["kardes"] = true
	d["devir"] = K.gun()
	d["dogum"] = 0
	d["nasihat"] = K.gun() + 40 if son == "emekli" else 0
	if not K.oyuncu_gorunus.is_empty():
		K.oyuncu_gorunus["yas"] = 0 if float(d["yas"]) < 28.0 else (1 if float(d["yas"]) < 48.0 else 2)

static func varis_adi() -> String:
	var K := Kampanya
	if not K.es.is_empty():
		return K.es["varis"]
	var l := yetiskinler()
	return l[0]["ad"] if not l.is_empty() else ""

## Kalıcı ölüm: klan yıkılmaz, varis (yoksa uzak bir akraba) yerine geçer.
static func ol(neden: String) -> void:
	var K := Kampanya
	var eski: String = K.oyuncu_adi
	var y := yas()
	var ad := varis_adi()
	if ad == "":
		ad = "%s %d" % [ADLAR[absi(hash(eski)) % ADLAR.size()], K.soy.size() + 2]
	K._miras_uygula(ad, "öldü")
	K.can_yuzde = 100.0
	K.moral = maxf(0.0, K.moral - 15.0)
	var m := "%s %d yaşında %s. Klanın başına %s geçti." % [eski, y, neden, K.oyuncu_adi]
	K.haber("Gün %d: %s" % [K.gun(), m])
	durum()["duyuru"] = m

## Savaş yenilgisinden sonra
static func yenilgi() -> void:
	if durum()["olum"] and Kampanya.turnuva.is_empty() and randf() < DUSME_OLUMU + yasli() * 0.002:
		ol("savaş meydanında can verdi")

static func gunluk() -> void:
	var K := Kampanya
	var d := durum()
	_buyut(1.0)
	_dogum_gunu()
	if d["yaslan"]:
		var once := yas()
		d["yas"] = float(d["yas"]) + 1.0 / YAS_GUN
		if once < YASLI and yas() >= YASLI:
			K.haber("Gün %d: Elli yaşına bastın. Kolun eskisi kadar güçlü değil ama sözün daha çok dinleniyor." % K.gun())
	if K.bekleyen_savas.is_empty() and K.turnuva.is_empty() and randf() < olum_sansi():
		ol("yatağında, uykusunda öldü")

static func ayar(ad: String) -> void:
	durum()[ad] = not durum()[ad]
