extends RefCounted
## 0.57 savaş sonrası: yaralılar, sargı ve hekim, şifahane, esir askerler, esir lord pazarlığı ve ganimet payı.
## Durum Kampanya.sifa sözlüğünde; eski kayıtta ilk okumada boş kurulur. Yalnız oyuncu ordusunu ilgilendirir.
##
## Yaralı: [tür, kademe, kimlik ("" karma), gazi, paralı, kalan gün]. İyileşene kadar orduda sayılmaz ama yer ve yavaşlatır.

const YARALI_ZAFER := 0.45  # kayıpların yaralı kalan payı
const YARALI_YENILGI := 0.18
const OLUM := [0.06, 0.02, 0.005]  # günlük: bakımsız, sargılı, hekimli
const BEKLEME := 10  # iyileşen asker ordu doluyken bu kadar gün bekler, sonra evine döner
const AGIRLAMA_GUN := 3
const BEZ_FIYATI := 2
const BEZ_KUMAS := 25  # bir yük kumaştan sargı
const HEKIM_BEDEL := 120
const HEKIM_MAAS := 6
const SIFAHANE_BEDEL := 5  # yaralı başına
const ARABA_YARALI := 5
const TUTSAK_ORAN := 0.25
const TUTSAK_FIDYE := 12
const PAZARLIK := [[0.7, 1.0], [1.0, 0.6], [1.6, 0.25]]  # [bedel çarpanı, kabul şansı]
const PAZARLIK_ARA := 4
const AGIRLA_GIDER := 5
const PAY_ORAN := 0.3

static func durum() -> Dictionary:
	var K := Kampanya
	if K.sifa.is_empty():
		K.sifa = {"yarali": [], "bez": 0, "hekim": false, "sifahane": {}, "tutsak": {}, "pay": false, "saliverme": {}}
	return K.sifa

static func _yarali_dogrula(l) -> Array:
	var s: Array = []
	if l is Array:
		for a in l:
			if a is Array and a.size() == 6 and a[0] in Kampanya.TUR_ADI and (a[1] is int or a[1] is float) and int(a[1]) in [0, 1, 2] and a[2] is String and (a[5] is float or a[5] is int):
				var id: String = a[2] if Kampanya.Birlikler.var_mi(a[2]) and Kampanya.Birlikler.tur(a[2]) == a[0] and Kampanya.Birlikler.kademe(a[2]) == int(a[1]) else ""
				s.append([a[0], int(a[1]), id, a[3] == true and id != "", a[4] == true and id != "", clampf(float(a[5]), -float(BEKLEME), 30.0)])
	return s

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var s := {"yarali": _yarali_dogrula(v.get("yarali")), "bez": maxi(0, int(v["bez"])) if v.get("bez") is int or v.get("bez") is float else 0,
		"hekim": (v.get("hekim") is bool and v["hekim"]), "sifahane": {}, "tutsak": {}, "pay": (v.get("pay") is bool and v["pay"]), "saliverme": v["saliverme"] if v.get("saliverme") is Dictionary else {}}
	if v.get("sifahane") is Dictionary:
		for y in v["sifahane"]:
			var l := _yarali_dogrula(v["sifahane"][y])
			if y is String and not l.is_empty():
				s["sifahane"][y] = l
	if v.get("tutsak") is Dictionary:
		for k in v["tutsak"]:
			if k is int and k >= -1 and k < 8 and (v["tutsak"][k] is int or v["tutsak"][k] is float) and int(v["tutsak"][k]) > 0:
				s["tutsak"][k] = int(v["tutsak"][k])
	return s

# ---------------------------------------------------------------- yaralılar

## Savaştan önce alınır, yarali_ayir ile kayıplar karşılaştırılır.
static func cek(o: Dictionary) -> Dictionary:
	Kampanya.kademe_esitle(o)
	return {"kademe": (o["kademe"] as Dictionary).duplicate(true), "kadro": Kampanya.Birlikler.kadro(o).duplicate(true)}

## Kayıpların bir kısmı ölmez, yaralı kalır. Döner: yaralı sayısı.
static func yarali_ayir(o: Dictionary, once: Dictionary, kazandi: bool) -> int:
	var K := Kampanya
	var B := K.Birlikler
	K.kademe_esitle(o)
	var sans := clampf((YARALI_ZAFER if kazandi else YARALI_YENILGI) + K.yetenek_al("hekimlik") * 0.002 + (0.12 if hekim_var() else 0.0), 0.0, 0.8)
	var yeni: Array = []
	var ekle := func(t: String, kd: int, id: String, gazi: bool, parali: bool) -> void:
		if randf() < sans:
			yeni.append([t, kd, id, gazi, parali, randf_range(4.0, 9.0)])
	for t in once["kademe"]:
		for kd in 3:
			var giden: int = int(once["kademe"][t][kd]) - int(o["kademe"][t][kd])
			for id in once["kadro"]:
				if B.tur(id) != t or B.kademe(id) != kd:
					continue
				var a: Array = once["kadro"][id]
				var b: Array = B.kadro(o).get(id, [0, 0, 0])
				var n := int(a[0]) - int(b[0])
				var g := maxi(0, int(a[1]) - int(b[1]))
				var p := maxi(0, int(a[2]) - int(b[2]))
				for i in n:
					ekle.call(t, kd, id, i < g, i >= g and i < g + p)
				giden -= n
			for i in giden:
				ekle.call(t, kd, "", false, false)
	durum()["yarali"].append_array(yeni)
	K._savas_once = {}
	return yeni.size()

static func yarali_sayisi() -> int:
	return durum()["yarali"].size()

## Yaralılar iyileşince kendi rütbe ve ocağına döner; orduda yer yoksa bekler.
static func _don(o: Dictionary, a: Array) -> bool:
	var K := Kampanya
	if K.toplam(o["birlik"]) >= K.ordu_siniri():
		return false
	K.asker_ekle(o, a[0], 1, a[1])
	if a[2] != "":
		K.Birlikler.ekle(o, a[2], 1, 1 if a[3] else 0, 1 if a[4] else 0)
	return true

## Hâlâ yatan yaralılar; iyileşip yer bekleyenler sayılmaz.
static func yatan() -> int:
	return durum()["yarali"].filter(func(a): return float(a[5]) > 0.0).size()

static func bakim() -> int:
	return 2 if hekim_var() else (1 if int(durum()["bez"]) > 0 else 0)

## Tutulan hekim ya da hekimlik görevindeki becerikli yoldaş
static func hekim_var() -> bool:
	return durum()["hekim"] or Kampanya.Yoldas.etki("hekim") >= 25.0

static func iyilesme_hizi(dinleniyor: bool) -> float:
	return 1.0 + Kampanya.yetenek_al("hekimlik") * 0.006 + (0.6 if durum()["hekim"] else 0.0) + Kampanya.Yoldas.etki("hekim") / 100.0 + (0.5 if dinleniyor else 0.0)

static func gunluk(o: Dictionary, dinleniyor: bool) -> Array[String]:
	var K := Kampanya
	var d := durum()
	var haber: Array[String] = []
	var b := bakim()
	var hiz := iyilesme_hizi(dinleniyor)
	var kalan: Array = []
	var olen := 0
	var donen := 0
	var giden := 0
	for a in d["yarali"]:
		if float(a[5]) > 0.0:
			var bb := b
			if b == 1:  # her yaralıya günde bir sargı; yetmeyen bakımsız kalır
				if int(d["bez"]) > 0:
					d["bez"] = int(d["bez"]) - 1
				else:
					bb = 0
			if randf() < OLUM[bb]:
				olen += 1
				continue
			a[5] = maxf(0.0, float(a[5]) - hiz * (1.0 if bb > 0 else 0.5))
		if float(a[5]) > 0.0:
			kalan.append(a)
		elif _don(o, a):
			donen += 1
		elif _bekle(a):
			kalan.append(a)
		else:
			giden += 1
	d["yarali"] = kalan
	if donen > 0:
		haber.append("%d yaralı iyileşip safa döndü." % donen)
	if olen > 0:
		haber.append("%d yaralı öldü.%s" % [olen, " Sargı ya da hekim gerek." if b == 0 else ""])
	for y in d["sifahane"].keys():
		var yatak: Array = []
		var hiz2: float = 2.0 + K.Yapi.etki(K.yerlesim_bul(y), "sifa")
		for a in d["sifahane"][y]:
			if float(a[5]) > 0.0:
				a[5] = maxf(0.0, float(a[5]) - hiz2)
				yatak.append(a)
			elif _bekle(a):
				yatak.append(a)
			else:
				giden += 1
		if yatak.is_empty():
			d["sifahane"].erase(y)
		else:
			d["sifahane"][y] = yatak
	if giden > 0:
		haber.append("%d iyileşen asker orduda yer bulamayınca evine döndü." % giden)
	for x in K.esirler():
		if x.get("agirla", false):
			x["agirla_gun"] = int(x.get("agirla_gun", 0)) + 1
	haber.append_array(_tutsak_gunu(o))
	return haber

## İyileşip yer bekleyen: kalan gün eksiye sayar. Süresi dolduysa false.
static func _bekle(a: Array) -> bool:
	a[5] = float(a[5]) - 1.0
	return float(a[5]) >= -float(BEKLEME)

static func bez_al(n: int) -> String:
	var K := Kampanya
	if K.altin < n * BEZ_FIYATI:
		return "%d altın gerekli." % (n * BEZ_FIYATI)
	K.Maliye.kalem = "ordu"
	K.altin -= n * BEZ_FIYATI
	durum()["bez"] = int(durum()["bez"]) + n
	return ""

static func bez_kes() -> String:
	var yk: Dictionary = Kampanya.yuk(Kampanya.oyuncu())
	if int(yk.get("kumas", 0)) <= 0:
		return "Yükünde kumaş yok."
	yk["kumas"] = int(yk["kumas"]) - 1
	if int(yk["kumas"]) <= 0:
		yk.erase("kumas")
	durum()["bez"] = int(durum()["bez"]) + BEZ_KUMAS
	return ""

static func hekim_tut() -> String:
	var K := Kampanya
	if durum()["hekim"]:
		return "Zaten bir hekimin var."
	if K.altin < HEKIM_BEDEL:
		return "%d altın gerekli." % HEKIM_BEDEL
	K.Maliye.kalem = "ordu"
	K.altin -= HEKIM_BEDEL
	durum()["hekim"] = true
	return ""

static func gunluk_gider() -> int:
	var g := HEKIM_MAAS if durum()["hekim"] else 0
	for d in Kampanya.esirler():
		if d.get("agirla", false):
			g += AGIRLA_GIDER
	return g

## Yürüyüş hızı: arabaya sığmayan yaralılar ve esir kafilesi yavaşlatır.
static func hiz_carpani(o: Dictionary) -> float:
	var n := maxi(0, yatan() - int(Kampanya.Ikmal.durum()["araba"]) * ARABA_YARALI) + tutsak_sayisi() * 0.5
	return 1.0 if n <= 0 else 1.0 - 0.3 * clampf(n / maxf(1.0, Kampanya.toplam(o["birlik"])), 0.0, 1.0)

static func ek_bogaz() -> float:
	return yarali_sayisi() + tutsak_sayisi() * 0.5

# ---------------------------------------------------------------- şifahane

static func birak_bedeli() -> int:
	return yatan() * SIFAHANE_BEDEL

static func sifahaneye_birak(y: Dictionary) -> String:
	var K := Kampanya
	var d := durum()
	if d["yarali"].is_empty():
		return "Yaralın yok."
	var b := birak_bedeli()
	if K.altin < b:
		return "%d altın gerekli." % b
	K.Maliye.kalem = "ordu"
	K.altin -= b
	if not d["sifahane"].has(y["ad"]):
		d["sifahane"][y["ad"]] = []
	d["sifahane"][y["ad"]].append_array(d["yarali"])
	d["yarali"] = []
	return ""

static func sifahanede(y: Dictionary) -> Array:
	return durum()["sifahane"].get(y["ad"], [])

## İyileşenleri orduya alır. Döner: alınan sayı.
static func taburcu(y: Dictionary) -> int:
	var d := durum()
	var kalan: Array = []
	var n := 0
	for a in sifahanede(y):
		if float(a[5]) <= 0.0 and _don(Kampanya.oyuncu(), a):
			n += 1
		else:
			kalan.append(a)
	if kalan.is_empty():
		d["sifahane"].erase(y["ad"])
	else:
		d["sifahane"][y["ad"]] = kalan
	return n

# ---------------------------------------------------------------- esir askerler

static func tutsak_sayisi() -> int:
	var n := 0
	for k in durum()["tutsak"]:
		n += int(durum()["tutsak"][k])
	return n

## Yenilen ordudan esir: krallık numarası ya da -1 (haydut). Ordunun yarısından fazlası güdülemez.
static func tutsak_al(krallik: int, dusman: int) -> int:
	var K := Kampanya
	var k := krallik if krallik >= 0 and krallik < 8 else -1
	var n := mini(int(dusman * TUTSAK_ORAN * randf_range(0.7, 1.3)), K.toplam(K.oyuncu()["birlik"]) / 2 - tutsak_sayisi())
	if n <= 0:
		return 0
	durum()["tutsak"][k] = int(durum()["tutsak"].get(k, 0)) + n
	return n

static func _tutsak_dus(k: int, n: int) -> void:
	var t: Dictionary = durum()["tutsak"]
	t[k] = int(t.get(k, 0)) - n
	if int(t[k]) <= 0:
		t.erase(k)

static func _tutsak_gunu(o: Dictionary) -> Array[String]:
	var K := Kampanya
	var s: Array[String] = []
	var n := tutsak_sayisi()
	if n == 0:
		return s
	# Muhafız azsa kaçarlar
	var fazla: int = n - int(K.toplam(o["birlik"]) / 2)
	if fazla > 0 or randf() < 0.05:
		var k: int = durum()["tutsak"].keys()[0]
		var g := mini(int(durum()["tutsak"][k]), maxi(1, maxi(fazla, n / 6)))
		_tutsak_dus(k, g)
		s.append("%d esir gece kaçtı." % g)
	return s

## Orduya katılma payı: moral ve ün ikna eder; savaşta olduğun krallığın askeri daha zor katılır.
static func katilim_orani(k: int) -> float:
	var K := Kampanya
	var s := 0.15 + K.moral * 0.003 + minf(0.15, K.un * 0.001)
	if k >= 0 and K.oyuncuya_dusman(k):
		s -= 0.1
	s += K.Yoldas.etki("elci") / 100.0
	return clampf(s, 0.05, 0.7)

## Bir gruba bir kez sorulur: katılanlar gelir, kalanlar silahsız dağılır.
static func askere_al(k: int) -> String:
	var K := Kampanya
	var B := K.Birlikler
	var o: Dictionary = K.oyuncu()
	var n := int(durum()["tutsak"].get(k, 0))
	if n <= 0:
		return "Bu gruptan esir yok."
	if K.toplam(o["birlik"]) >= K.ordu_siniri():
		return "Ordun dolu."
	var gelen := 0
	var sorulan := 0
	for i in n:
		if K.toplam(o["birlik"]) >= K.ordu_siniri():
			break  # yer kalmayınca ötekilere sorulmaz, esir kalırlar
		sorulan += 1
		if randf() < katilim_orani(k):
			K.asker_ekle(o, "piyade", 1, 0)
			var l: Array = B.yuvadakiler(k, "piyade", 0) if k >= 0 else []
			if not l.is_empty():
				B.ekle(o, l[0])
			gelen += 1
	_tutsak_dus(k, sorulan)
	return "%d esir sancağının altına girdi, %d kişi silahını bırakıp dağıldı.%s" % [gelen, sorulan - gelen, " Ordun doldu, %d esir bekliyor." % (n - sorulan) if n > sorulan else ""]

static func odeyen(k: int) -> bool:
	return k >= 0 and Kampanya.yasiyor(k)

static func tutsak_fidye(k: int) -> String:
	var K := Kampanya
	var n := int(durum()["tutsak"].get(k, 0))
	if n <= 0 or not odeyen(k):
		return "Bunlar için fidye ödeyen çıkmaz."
	_tutsak_dus(k, n)
	K.Maliye.kalem = "savas"
	K.altin += n * TUTSAK_FIDYE
	K.Yoldas.oldu("fidye", 0.5)
	K.Yoldas.oldu("kazanc", 0.5)
	return "%s %d asker için %d altın ödedi." % [K.kr(k)["ad"], n, n * TUTSAK_FIDYE]

static func tutsak_saliver(k: int) -> String:
	var K := Kampanya
	var n := int(durum()["tutsak"].get(k, 0))
	if n <= 0:
		return "Bu gruptan esir yok."
	_tutsak_dus(k, n)
	K.Yoldas.oldu("merhamet", 0.5)
	if odeyen(k):
		# İyilik saldırının yarasını kapatmaz: küçük ve seyrek
		var gun := int(durum()["saliverme"].get(k, -100))
		var i := clampi(n / 8, 0, 2) if K.gun() - gun >= 15 else 0
		if i == 0:
			return "%d asker evine döndü." % n
		durum()["saliverme"][k] = K.gun()
		K.iliski_degistir(k, i)
		return "%d asker evine döndü. %s ile ilişkin +%d." % [n, K.kr(k)["ad"], i]
	return "%d kişi dağlara karıştı." % n

# ---------------------------------------------------------------- esir lordlar

## Zindanı olan ve oyuncunun elindeki yer; ordu yanındaysa seçilebilir.
static func zindana_koy(d: Dictionary, y: Dictionary) -> String:
	if y.is_empty() or y.get("sahip") != "Sen" or y["tur"] == "koy":
		return "Kendi kale ya da şehrinin yanında olmalısın."
	d["zindan"] = y["ad"]
	return ""

static func zindani(d: Dictionary) -> Dictionary:
	var y: Dictionary = Kampanya.yerlesim_bul(String(d.get("zindan", ""))) if d.has("zindan") else {}
	return y if not y.is_empty() and (y.get("sahip") == "Sen" or (Kampanya.statu == "kral" and y["krallik"] == Kampanya.OYUNCU_K)) else {}

## Bir iki günlük ikram kimseyi değiştirmez.
static func agirlandi(d: Dictionary) -> bool:
	return d.get("agirla", false) and int(d.get("agirla_gun", 0)) >= AGIRLAMA_GUN

## Günlük kaçma olasılığı
static func kacis_sansi(d: Dictionary) -> float:
	if d.has("zindan") and zindani(d).is_empty():
		return 1.0  # kale düştü
	var s := 0.05
	if not zindani(d).is_empty():
		s = 0.008
	return s * (0.5 if d.get("agirla", false) else 1.0)

static func fidye_degeri(d: Dictionary) -> int:
	var f := 250 + (500 if int(d.get("lord_no", -1)) == 0 else 0)
	for y in Kampanya.yerlesimler:
		if y["sahip"] == d["ad"]:
			f += {"sehir": 250, "kale": 150, "koy": 50}[y["tur"]]
	return mini(f, 1600)

static func pazarlik_engeli(d: Dictionary) -> String:
	var kalan := int(d.get("pazarlik_gun", -100)) + PAZARLIK_ARA - Kampanya.gun()
	return "Elçi yolda, %d gün sonra yeniden sorabilirsin." % kalan if kalan > 0 else ""

static func pazarlik_sansi(d: Dictionary, i: int) -> float:
	if i == 0:
		return 1.0
	var K := Kampanya
	return clampf(float(PAZARLIK[i][1]) + K.yetenek_al("ticaret") * 0.002 + clampf(float(K.iliski[d["krallik"]]) * 0.003, -0.15, 0.15) + K.Yoldas.etki("elci") / 100.0, 0.05, 0.95)

## Döner: [oldu mu, metin]
static func fidye_iste(d: Dictionary, i: int) -> Array:
	var K := Kampanya
	if not d.get("esir", false) or i < 0 or i >= PAZARLIK.size():
		return [false, "Böyle bir esir yok."]
	var h := pazarlik_engeli(d)
	if h != "":
		return [false, h]
	if randf() >= pazarlik_sansi(d, i):
		d["pazarlik_gun"] = K.gun()
		return [false, "%s bu bedeli çok buldu. Elçi eli boş döndü." % K.kr(d["krallik"])["ad"]]
	var f := int(fidye_degeri(d) * float(PAZARLIK[i][0]))
	K.esir_fidye(d, f)
	return [true, "%s için %d altın alındı." % [d["ad"], f]]

static func serbest_kaldi(d: Dictionary) -> void:
	for a in ["zindan", "agirla", "agirla_gun", "pazarlik_gun"]:
		d.erase(a)

# ---------------------------------------------------------------- ganimet

## Ganimet altınından askerin payı düşülür; paylaşan komutanın ordusu sevinir.
static func paylas(altin: int) -> int:
	if not durum()["pay"]:
		return altin
	Kampanya.moral = minf(100.0, Kampanya.moral + 5.0)
	return altin - int(altin * PAY_ORAN)

## Zaferde sahadan toplananlar. Döner: metin satırı.
static func saha(krallik: int, dusman: Dictionary) -> String:
	var K := Kampanya
	var parca: Array[String] = []
	var ok := (int(dusman.get("okcu", 0)) + int(dusman.get("atli_okcu", 0))) / 3
	if ok > 0:
		K.Ikmal.durum()["ok"] = int(K.Ikmal.durum()["ok"]) + ok
		parca.append("%d demet ok" % ok)
	var n: int = K.toplam(dusman)
	var azik := int(n * 0.3)
	if azik > 0:
		K.yiyecek += azik
		parca.append("%d birim azık" % azik)
	var t := tutsak_al(krallik, n)
	if t > 0:
		parca.append("%d esir" % t)
	return "" if parca.is_empty() else "\nSahadan: " + ", ".join(parca)

## Yenilgide esirler dağılır, yaralıların yarısı ve yanındaki esir lordlar elden gider.
static func bozgun() -> void:
	var K := Kampanya
	var d := durum()
	d["tutsak"] = {}
	d["yarali"] = d["yarali"].filter(func(_a): return randf() < 0.5)
	for x in K.esirler():
		if zindani(x).is_empty() and randf() < 0.5:
			K._serbest(x, 24.0)
			K.haber("Gün %d: %s bozgunda elinden kurtuldu." % [K.gun(), x["ad"]])
