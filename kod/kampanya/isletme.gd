extends RefCounted
## 0.61 işletmeler: işçi, ustalık, ocak yakıtı, maden riski, ambar ve üretim zinciri.
## Tür yerleşimin y["atolye"] alanında, ayrıntı y["isletme"] içindedir. Eski kayıtlarda ayrıntı yoktur;
## varsayılan (4 işçi, acemi) eski kârı aynen verir.

const Uretim := preload("res://kod/kampanya/uretim.gd")
const TABAN_ISCI := 4
const AZAMI_ISCI := 8
const ISCI_BEDELI := 60
const AMBAR := 60
const OCAKLI := ["demirci", "silahci", "zirhci", "kuyumcu", "camci"]  # kömür yakar
const YAKIT := 0.5  # ürün başına kömür
const YAKIT_PRIMI := 0.15
## Ham madde ocakları yalnız arazisi uygun yerde açılır: tür -> gereken köy ürünü
const HAM := {"demirmaden": "demir", "komurocak": "komur", "tasocak": "tas", "bickihane": "kereste", "tuzla": "tuz"}
const MADEN := ["demirmaden", "komurocak", "tasocak"]
const HAM_MENZIL := 45.0
const GOCUK_SANS := 0.025
const GOCUK_GUN := 4

static func varsayilan() -> Dictionary:
	return {"isci": TABAN_ISCI, "ustalik": 0.0, "mal_al": false, "birikim": 0.0, "ambar": {}, "derin": false, "duruk": 0}

static func durum(y: Dictionary) -> Dictionary:
	if not y.get("isletme") is Dictionary:
		if not y.has("atolye"):
			return varsayilan()  # yalnız önizleme: yerleşime yazılmaz
		y["isletme"] = varsayilan()
	return y["isletme"]

static func dogrula(y: Dictionary) -> void:
	if not y.has("atolye"):
		y.erase("isletme")
		return
	if not y["atolye"] is String or not Kampanya.ATOLYELER.has(y["atolye"]):
		y.erase("atolye")
		y.erase("isletme")
		return
	var e = y.get("isletme")
	if not e is Dictionary:
		y.erase("isletme")
		return
	var s := varsayilan()
	if e.get("isci") is int:
		s["isci"] = clampi(e["isci"], 1, AZAMI_ISCI)
	for a in ["ustalik", "birikim"]:
		if (e.get(a) is float or e.get(a) is int) and is_finite(float(e[a])):
			s[a] = clampf(float(e[a]), 0.0, 100.0 if a == "ustalik" else 2000.0)
	for a in ["mal_al", "derin"]:
		s[a] = e.get(a) is bool and e[a]
	if e.get("duruk") is int:
		s["duruk"] = clampi(e["duruk"], 0, GOCUK_GUN)
	if e.get("ambar") is Dictionary:
		for m in e["ambar"]:
			if Kampanya.MALLAR.has(m) and e["ambar"][m] is int and e["ambar"][m] > 0:
				s["ambar"][m] = mini(e["ambar"][m], AMBAR)
	y["isletme"] = s

# ---------------------------------------------------------------- kurma

static func azami() -> int:
	return Kampanya.AZAMI_ATOLYE + clampi(int(Kampanya.yetenek_al("ticaret")) / 40, 0, 3)

## "" kurulabilir, yoksa neden
static func yer_engeli(y: Dictionary, tur: String) -> String:
	if not HAM.has(tur):
		return ""
	var K := Kampanya
	var m: String = HAM[tur]
	if K.BIYOM_URUN.get(K.biyom(y["konum"].x, y["konum"].y), []).has(m):
		return ""
	for z in K.yerlesimler:
		if z["tur"] == "koy" and (z["konum"] as Vector2).distance_to(y["konum"]) < HAM_MENZIL:
			K.pazar_hazirla(z)
			if z["uretim"].has(m):
				return ""
	return "Bu yörede %s çıkmıyor." % K.MALLAR[m][0].to_lower()

# ---------------------------------------------------------------- işçi

static func isci_siniri(y: Dictionary) -> int:
	return clampi(TABAN_ISCI + int(Kampanya.refah(y) / 1500.0), TABAN_ISCI, AZAMI_ISCI)

static func isci_al(y: Dictionary) -> String:
	var e := durum(y)
	if int(e["isci"]) >= isci_siniri(y):
		return "Şehirde bu işe gelecek başka işçi yok. Refah arttıkça çoğalır."
	if Kampanya.altin < ISCI_BEDELI:
		return "%d altın gerekli." % ISCI_BEDELI
	Kampanya.Maliye.kalem = "isletme"
	Kampanya.altin -= ISCI_BEDELI
	# Yeni gelen acemi, ortalama ustalığı düşürür
	e["ustalik"] = float(e["ustalik"]) * float(e["isci"]) / (float(e["isci"]) + 1.0)
	e["isci"] = int(e["isci"]) + 1
	return ""

static func isci_cikar(y: Dictionary) -> String:
	var e := durum(y)
	if int(e["isci"]) <= 1:
		return "En az bir işçi kalmalı."
	e["isci"] = int(e["isci"]) - 1
	return ""

# ---------------------------------------------------------------- üretim

static func _eldeki(y: Dictionary, e: Dictionary, m: String) -> float:
	return Kampanya._stok(y, m) + float(e["ambar"].get(m, 0))

static func adet(y: Dictionary, tur: String) -> int:
	var K := Kampanya
	var e := durum(y)
	if K.atolye_kapali(y) or int(e["duruk"]) > 0:
		return 0
	K.pazar_hazirla(y)
	var eldeki := {}
	for m in Uretim.recete(tur):
		eldeki[m] = _eldeki(y, e, m)
	return Uretim.adet(tur, eldeki, int(e["isci"]))

static func ocak_yaniyor(y: Dictionary, tur: String, n: int) -> bool:
	return tur in OCAKLI and n > 0 and _eldeki(y, durum(y), "komur") >= n * YAKIT

## Girdisini kendi işletmelerinden alan zincir: halka başına %10, arada kervan hattı varsa %20
static func zincir(y: Dictionary, tur: String) -> Array:
	var K := Kampanya
	var girdiler: Array = Uretim.recete(tur).keys()
	if tur in OCAKLI:
		girdiler.append("komur")
	var l: Array = []
	for z in K.yerlesimler:
		if not z.has("atolye") or is_same(z, y) or adet(z, z["atolye"]) == 0:  # duran işletme beslemez
			continue
		var urun: String = K.ATOLYELER[z["atolye"]][2]
		if not girdiler.has(urun):
			continue
		var hat: bool = K.kervanlar().any(func(k): return k.get("rota") is Array and y["ad"] in k["rota"] and z["ad"] in k["rota"] and K.Ticaret.rota_acik(k))
		var h := {"mal": urun, "yer": z["ad"], "pay": 0.2 if hat else 0.1}
		var i := l.find_custom(func(x): return x["mal"] == urun)
		if i < 0:
			l.append(h)
		elif h["pay"] > l[i]["pay"]:
			l[i] = h
	return l

static func kar(y: Dictionary, tur: String) -> int:
	return int(hesap(y, tur)["kar"])

## Günün hesabı: adet, kâr ve kalemleri. Durumu değiştirmez.
static func hesap(y: Dictionary, tur: String) -> Dictionary:
	var K := Kampanya
	var e := durum(y)
	var n := adet(y, tur)
	var s := {"adet": n, "kar": 0, "ocak": false, "zincir": [], "ambardan": {}}
	if n == 0:
		return s
	var a: Array = K.ATOLYELER[tur]
	var deger := float(a[3]) / 20.0
	var r_cik: float = K.fiyat(y, a[2]) / float(K.MALLAR[a[2]][1])
	var recete := Uretim.recete(tur)
	var r_gir := 0.0
	for m in recete:
		r_gir += K.fiyat(y, m) / float(K.MALLAR[m][1])
	r_gir = 0.9 if recete.is_empty() else r_gir / recete.size()
	var tam := maxf(0.0, deger * (r_cik - 0.55 * r_gir) - 10.0)
	# Dörtten sonraki işçi birbirinin ayağına dolanır: yarım verim
	var is_gucu := minf(n, TABAN_ISCI) + maxf(0.0, n - TABAN_ISCI) * 0.5
	var carpan := 1.0 + float(e["ustalik"]) * 0.0025
	s["ocak"] = ocak_yaniyor(y, tur, n)
	if s["ocak"]:
		carpan += YAKIT_PRIMI
	s["zincir"] = zincir(y, tur)
	for h in s["zincir"]:
		carpan += float(h["pay"])
	carpan += K.Yonetim.etki("isletme") / 100.0
	if K.Yapi.yonetilen(y):
		carpan += K.Yapi.etki(y, "isletme") / 100.0
	if tur in MADEN and e["derin"]:
		carpan += 0.35
	var k: float = tam * is_gucu / TABAN_ISCI * carpan * (1.0 + K.perk("atolye_kar") + K.perk("ticaret_prensi")) * K.Beceri.isletme()
	# Boşta kalan fazla işçinin yevmiyesi
	k -= 2.0 * maxi(0, int(e["isci"]) - maxi(n, TABAN_ISCI))
	# Ambardan verilen girdi, pazardan alınmayan maldır: satış değeri kasaya yazılır
	for m in recete:
		var b := mini(int(e["ambar"].get(m, 0)), n * int(recete[m]))
		if b > 0:
			s["ambardan"][m] = b
			k += b * K.satis_fiyati(y, m) * 1.05
	s["kar"] = roundi(k)
	return s

## Bütün işletmelerin günü; kasaya giren altını döndürür.
static func gunluk() -> int:
	var K := Kampanya
	var t := 0
	var uretim := 0.0  # mal olarak alınan ve zarar etmeyen kâr da ustalıktır
	for y in K.yerlesimler:
		if not y.has("atolye"):
			continue
		var tur: String = y["atolye"]
		var e := durum(y)
		y["atolye_son"] = 0
		y["atolye_giren"] = 0
		if int(e["duruk"]) > 0:
			e["duruk"] = int(e["duruk"]) - 1
			if int(e["duruk"]) == 0:
				K.haber("Gün %d: %s ocağı temizlendi, iş yeniden başladı." % [K.gun(), y["ad"]])
			continue
		var h := hesap(y, tur)
		var n: int = h["adet"]
		if n == 0:
			continue
		var urun: String = K.ATOLYELER[tur][2]
		var recete := Uretim.recete(tur)
		if h["ocak"]:
			# Önce pazarın kömürü yanar, ambardaki yedektir
			var yakit := n * YAKIT
			var pazardan := minf(yakit, K._stok(y, "komur"))
			y["stok"]["komur"] = K._stok(y, "komur") - pazardan
			if yakit - pazardan >= 0.5:
				_tuket(y, e, "komur", ceilf(yakit - pazardan))
		for m in recete:
			_tuket(y, e, m, n * int(recete[m]))
		var gelir: int = h["kar"]
		var pazara := n
		if e["mal_al"] and gelir > 0:
			# Kârı mal olarak: satma işini oyuncu üstlenir, payı biraz artar
			var birim: float = maxf(1.0, K.fiyat(y, urun))
			var hak := gelir * 1.15 + float(e["birikim"])
			var yer := AMBAR - int(e["ambar"].get(urun, 0))
			var al := mini(int(hak / birim), yer)
			if al > 0:
				e["ambar"][urun] = int(e["ambar"].get(urun, 0)) + al
			hak -= al * birim
			pazara = maxi(0, n - al)
			gelir = 0
			if al == yer:  # ambar dolu: kalan pay altın olarak kasaya girer
				gelir = int(hak / 1.15)
				hak = 0.0
			e["birikim"] = hak
		y["stok"][urun] = K._stok(y, urun) + pazara
		y["atolye_son"] = h["kar"]
		uretim += maxf(0.0, h["kar"])
		y["atolye_giren"] = gelir
		t += gelir
		e["ustalik"] = minf(100.0, float(e["ustalik"]) + 0.8)
		if tur in MADEN and e["derin"] and randf() < GOCUK_SANS:
			_gocuk(y, e)
	K.yetenek_kazan("zanaat", minf(4.0, uretim * 0.02))
	return t

static func _tuket(y: Dictionary, e: Dictionary, m: String, n: float) -> void:
	var b := mini(int(e["ambar"].get(m, 0)), int(n))
	if b > 0:
		e["ambar"][m] = int(e["ambar"][m]) - b
		if int(e["ambar"][m]) <= 0:
			e["ambar"].erase(m)
	y["stok"][m] = maxf(0.0, Kampanya._stok(y, m) - (n - b))

static func _gocuk(y: Dictionary, e: Dictionary) -> void:
	e["duruk"] = GOCUK_GUN
	e["isci"] = maxi(1, int(e["isci"]) - 1)
	Kampanya.haber("Gün %d: %s ocağında göçük oldu, bir işçi öldü. Galeri %d gün temizlenecek." % [Kampanya.gun(), y["ad"], GOCUK_GUN])

# ---------------------------------------------------------------- ambar

static func ambara_koy(y: Dictionary, m: String, n: int) -> int:
	var K := Kampanya
	var e := durum(y)
	var girdi: bool = Uretim.recete(y["atolye"]).has(m) or (m == "komur" and y["atolye"] in OCAKLI)
	if not girdi:
		return 0
	var yk: Dictionary = K.yuk(K.oyuncu())
	var k := clampi(mini(n, int(yk.get(m, 0))), 0, AMBAR - int(e["ambar"].get(m, 0)))
	if k <= 0:
		return 0
	yk[m] = int(yk[m]) - k
	if yk[m] <= 0:
		yk.erase(m)
	e["ambar"][m] = int(e["ambar"].get(m, 0)) + k
	return k

static func ambardan_al(y: Dictionary, m: String) -> int:
	var K := Kampanya
	var e := durum(y)
	var o: Dictionary = K.oyuncu()
	var bos: int = maxi(0, K.kapasite(o) - K.yuk_agirligi(o)) / int(K.MALLAR[m][2])
	var k := mini(int(e["ambar"].get(m, 0)), bos)
	if k <= 0:
		return 0
	e["ambar"][m] = int(e["ambar"][m]) - k
	if e["ambar"][m] <= 0:
		e["ambar"].erase(m)
	var yk: Dictionary = K.yuk(o)
	yk[m] = int(yk.get(m, 0)) + k
	return k

## İşletme satılırken ambarda kalan mal pazara dökülür: her birim fiyatı düşürür
static func ambar_degeri(y: Dictionary) -> int:
	var K := Kampanya
	var t := 0.0
	for m in durum(y)["ambar"]:
		for i in int(durum(y)["ambar"][m]):
			t += K._stok_fiyati(y, m, K._stok(y, m) + i + 1.0) * K.satis_carpani()
	return int(t * 0.8)

static func ambar_dok(y: Dictionary) -> void:
	for m in durum(y)["ambar"]:
		y["stok"][m] = Kampanya._stok(y, m) + int(durum(y)["ambar"][m])
