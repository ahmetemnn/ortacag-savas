extends RefCounted
## 0.81: yerleşimlerin verdiği görevler. Etkin görev Kampanya.gorevler içinde {"tur": "is"} kaydıdır,
## yapılanların günü Kampanya.isler sözlüğündedir ("şablon/sıra" -> gün).
const L := preload("res://kod/kampanya/is_listesi.gd")
const AZAMI := 4
const YENILEME := 6   # ilanlar altı günde bir değişir
const TEKRAR := 60    # aynı görev bu kadar gün sonra yeniden çıkabilir
const GECMIS := 20
const TUR_ADI := {"koy": "köy", "kale": "kale", "sehir": "şehir"}

static func tumu() -> Array:
	var l: Array = []
	for s in L.LISTE:
		for i in L.LISTE[s]["gorev"].size():
			l.append("%s/%d" % [s, i])
	return l

static func _sablon(kimlik: String) -> Dictionary:
	return L.LISTE.get(kimlik.get_slice("/", 0), {})

static func _gorev(kimlik: String) -> Array:
	var s := _sablon(kimlik)
	var i := int(kimlik.get_slice("/", 1))
	return s["gorev"][i] if not s.is_empty() and i >= 0 and i < s["gorev"].size() else []

static func etkin() -> Array:
	return Kampanya.gorevler.filter(func(g): return g["tur"] == "is" and g["durum"] == "aktif")

static func _yer(ad: String) -> Dictionary:
	return Kampanya.yerlesim_bul(ad)

# ---------------------------------------------------------------- ilanlar

## Yerin bu dönemki ilanları (en çok iki). Aynı dönemde hep aynı ilanlar çıkar.
static func ilanlar(y: Dictionary) -> Array:
	var K := Kampanya
	if K.oyuncuya_dusman(K.yer_krallik(y)) and not (K.statu == "haydut" and y["tur"] == "koy"):
		return []
	var donem := K.gun() / YENILEME
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s/%d" % [y["ad"], donem])
	var uretim: Array = []
	if K.pazar_var(y):
		K.pazar_hazirla(y)
		uretim = y["uretim"]
	# Yer kendi ürettiğini aramaz; pazara giremeyen haydut da mal getiremez
	var adaylar := tumu().filter(func(k): return _sablon(k)["kim"] == y["tur"] and (not _sablon(k)["adim"].has("getir") or (K.statu != "haydut" and not uretim.has(_gorev(k)[2]["mal"]))))
	var secilen: Array = []
	var alinan := K.gorevler.filter(func(g): return g["tur"] == "is" and g.get("veren", "") == y["ad"] and int(g.get("donem", -1)) == donem).map(func(g): return g["kimlik"])
	for deneme in 2:
		var k: String = adaylar[r.randi() % adaylar.size()]
		adaylar.erase(k)
		if alinan.has(k) or etkin().any(func(g): return g["kimlik"] == k) or K.gun() - int(K.isler.get(k, -1000)) < TEKRAR:
			continue
		secilen.append(k)
	return secilen

## Yerin ilanla ya da süren bir işle aradığı mal kendi pazarından alınamaz.
static func aranan(y: Dictionary, m: String) -> bool:
	return etkin().any(func(g): return g["veren"] == y["ad"] and g["mal"] == m and adim(g) == "getir") \
		or ilanlar(y).any(func(k): return _sablon(k)["adim"].has("getir") and _gorev(k)[2]["mal"] == m)

static func _komsular(y: Dictionary, tur: String, az: float) -> Array:
	var K := Kampanya
	var p: Vector2 = y["konum"]
	var l: Array = K.yerlesimler.filter(func(z): return z["tur"] == tur and z["ad"] != y["ad"] and p.distance_to(z["konum"]) >= az and not K.oyuncuya_dusman(K.yer_krallik(z)))
	l.sort_custom(func(a, b): return p.distance_squared_to(a["konum"]) < p.distance_squared_to(b["konum"]))
	return l

static func _yol_var(a: Vector2, b: Vector2) -> bool:
	return not Kampanya.yol_bul(a, b).is_empty()

## İlanın bu yer için kesinleşmiş hali; uygun hedef yoksa boş. Aynı dönemde aynı sonucu verir.
static func hazirla(y: Dictionary, kimlik: String) -> Dictionary:
	var K := Kampanya
	var s := _sablon(kimlik)
	var v := _gorev(kimlik)
	if v.is_empty():
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s/%s/%d" % [y["ad"], kimlik, K.gun() / YENILEME])
	var ek: Dictionary = v[2]
	var adimlar: Array = s["adim"]
	var hedefler: Array = []
	var p: Vector2 = y["konum"]
	var tek := adimlar.any(func(a): return a in ["git", "gotur"])
	var adet := 1 if tek else (3 if adimlar.has("ara") else int(s.get("n", 0)))
	if adimlar.has("ara") and tek:
		adet = 4
	for i in adet:
		var tur: String = ek.get("hedef", "koy") if tek and i == adet - 1 else String(s.get("hedef", "koy"))
		var l := _komsular(y, tur, 35.0 if tek and i == adet - 1 else 8.0)
		var aday := l.slice(0, 6).filter(func(z): return not hedefler.has(z["ad"]))
		while not aday.is_empty():
			var z: Dictionary = aday[r.randi() % aday.size()]
			aday.erase(z)
			if (is_finite(K.sefer.mesafe(p, z.konum)) if K.olcek > 1.0 else _yol_var(p, z.konum)):
				hedefler.append(z["ad"])
				break
	if hedefler.size() < adet:
		return {}
	var uzak := 0.0
	var son := p
	for h in hedefler:
		uzak += K.sefer.mesafe(son, _yer(h)["konum"])
		son = _yer(h)["konum"]
	if adimlar.has("don"):
		uzak += K.sefer.mesafe(son, p)
	if not is_finite(uzak):
		return {}
	var n := int(ek.get("n", 0))
	var mal: String = ek.get("mal", "")
	var fiyat := int(K.MALLAR[mal][1]) * n if mal != "" else 0
	var gun := int(s["sure"]) if int(s["sure"]) > 0 else ceili(uzak / 55.0) + 2
	gun = maxi(gun, ceili(uzak / 45.0) + 3) if int(s["sure"]) > 0 else gun
	# Uzun yollarda her ek birimin ödülü azalır, süre gerçek yolun tamamına göre kalır.
	var bedel := uzak
	if K.olcek > 1.0 and uzak > 600.0:
		bedel = 600.0 + 750.0 * (1.0 - exp(-(uzak - 600.0) / 750.0))
	var odul := 30.0 + bedel * 1.3
	for a in adimlar:
		match a:
			"getir": odul += fiyat * 1.45
			"gotur": odul += 40.0 + fiyat * 0.12
			"ara": odul += 70.0
			"avla": odul += 110.0 + 260.0 * float(s.get("oran", 0.6))
			"asker": odul += n * 55.0
			"koru", "koru_hedef": odul += int(s.get("gun", 1)) * 60.0
			"zafer": odul += 130.0 * int(ek.get("zafer", n))
	var g := {"tur": "is", "kimlik": kimlik, "ad": v[0], "durum": "aktif", "veren": y["ad"], "donem": K.gun() / YENILEME,
		"adim": 0, "sayac": 0, "hedefler": hedefler, "gezilen": [], "dogru": r.randi() % 3, "n": n, "mal": mal,
		"guvence": fiyat if adimlar.has("gotur") else 0, "gun": gun, "bitis": K.gun() + gun, "odul": roundi(odul / 5.0) * 5, "un": 1 + adimlar.size(), "carpan": 1.0}
	var hedef_metni: String = hedefler.back() if tek else ", ".join(hedefler)
	g["metin"] = String(v[1]).format({"yer": y["ad"], "hedef": hedef_metni, "mal": String(K.MALLAR[mal][0]).to_lower() if mal != "" else "", "n": n, "gun": gun})
	return g

static func al_engeli(g: Dictionary) -> String:
	var K := Kampanya
	if g.is_empty():
		return "Bu iş için uygun yol kalmadı."
	if etkin().size() >= AZAMI:
		return "En çok %d iş taşıyabilirsin." % AZAMI
	if etkin().any(func(x): return x["kimlik"] == g["kimlik"]):
		return "Bu iş zaten sende."
	if _adimlar(g).has("gotur"):
		if K.altin < int(g["guvence"]):
			return "Yük için %d altın güvence gerekiyor." % int(g["guvence"])
		if K.yuk_agirligi(K.oyuncu()) + int(g["n"]) * int(K.MALLAR[g["mal"]][2]) > K.kapasite(K.oyuncu()):
			return "Yükünde yer yok."
	return ""

static func al(g: Dictionary) -> String:
	var h := al_engeli(g)
	if h != "":
		return h
	var K := Kampanya
	if int(g["guvence"]) > 0:
		K.Maliye.kalem = "diger"
		K.altin -= int(g["guvence"])
		_mal(String(g["mal"]), int(g["n"]))
	# Biten işler günlükte birikmesin
	var biten := K.gorevler.filter(func(x): return x["tur"] == "is" and x["durum"] != "aktif")
	for x in biten.slice(0, maxi(0, biten.size() - GECMIS)):
		K.gorevler.erase(x)
	K.gorevler.append(g)
	_adim_basla(g)
	K.haber("Gün %d: Yeni iş: %s (%s)" % [K.gun(), g["ad"], g["veren"]])
	return ""

static func _mal(m: String, n: int) -> void:
	var yk: Dictionary = Kampanya.yuk(Kampanya.oyuncu())
	yk[m] = int(yk.get(m, 0)) + n
	if int(yk[m]) <= 0:
		yk.erase(m)

# ---------------------------------------------------------------- adımlar

static func _adimlar(g: Dictionary) -> Array:
	return _sablon(g["kimlik"])["adim"]

static func adim(g: Dictionary) -> String:
	return _adimlar(g)[int(g["adim"])]

static func _hedef(g: Dictionary) -> String:
	return g["hedefler"].back() if not g["hedefler"].is_empty() else ""

static func _ek(g: Dictionary) -> Dictionary:
	return _gorev(g["kimlik"])[2]

static func _zafer_sayisi(g: Dictionary) -> int:
	return int(_ek(g).get("zafer", _ek(g).get("n", 1)))

static func ordu(g: Dictionary) -> Dictionary:
	for o in Kampanya.ordular:
		if o.get("is", "") == g["kimlik"]:
			return o
	return {}

static func _adim_basla(g: Dictionary) -> void:
	g["sayac"] = 0
	if adim(g) == "avla":
		_ordu_kur(g)

static func _ordu_kur(g: Dictionary) -> void:
	var K := Kampanya
	_ordu_sil(g)
	var p: Vector2 = K.oyuncu()["konum"]
	var yer := Vector2.INF
	for i in 24:
		var q: Vector2 = p + Vector2.from_angle(randf() * TAU) * randf_range(12.0, 26.0)
		if K.gecilir_mi(q) and _yol_var(p, q):
			yer = q
			break
	if yer == Vector2.INF:
		yer = K._bos_kara(p, 12.0)
	var n := clampi(roundi(K.toplam(K.oyuncu()["birlik"]) * float(_sablon(g["kimlik"])["oran"])), 8, 90)
	var okcu := int(n * 0.25)
	var o: Dictionary = K._ordu("haydut", _ek(g).get("cete", "Eşkıya"), -1, yer, {"piyade": n - okcu, "okcu": okcu, "suvari": 0, "atli_okcu": 0})
	o["is"] = g["kimlik"]
	o["sabit"] = true
	K.ordular.append(o)

static func _ordu_sil(g: Dictionary) -> void:
	Kampanya.ordular = Kampanya.ordular.filter(func(o): return o.get("is", "") != g["kimlik"])

static func _ilerle(g: Dictionary) -> String:
	if int(g["adim"]) + 1 >= _adimlar(g).size():
		return _bitir(g)
	g["adim"] = int(g["adim"]) + 1
	_adim_basla(g)
	return "%s: %s" % [g["ad"], adim_metni(g)]

static func _bitir(g: Dictionary) -> String:
	var K := Kampanya
	var para := roundi(int(g["odul"]) * float(g["carpan"]))
	g["durum"] = "tamam"
	K.isler[g["kimlik"]] = K.gun()
	K.Maliye.kalem = "diger"
	K.altin += para + int(g["guvence"])
	var un := int(g["un"]) if float(g["carpan"]) >= 0.5 else 0
	K.un += un
	if float(g["carpan"]) > 0.0:
		_gonul(g, 5.0 + 2.0 * _adimlar(g).size(), 3)
	g["sonuc"] = "Tamamlandı: +%d altın%s." % [para, ", +%d ün" % un if un > 0 else ""] + (" Güvencen geri verildi." if int(g["guvence"]) > 0 else "")
	K.haber("Gün %d: İş bitti: %s (+%d altın)" % [K.gun(), g["ad"], para])
	return "%s · %s" % [g["ad"], g["sonuc"]]

static func _gonul(g: Dictionary, guven: float, iliski: int) -> void:
	var K := Kampanya
	var y := _yer(g["veren"])
	if y.is_empty():
		return
	if y["tur"] == "koy":
		K.KoyYasami.guven_ekle(y, guven)
	elif K.yer_krallik(y) >= 0:
		K.iliski_degistir(K.yer_krallik(y), iliski)

static func birak(g: Dictionary) -> void:
	_basarisiz(g, "İşi yarım bıraktın.")

static func _basarisiz(g: Dictionary, neden: String) -> void:
	if g["durum"] != "aktif":
		return
	var K := Kampanya
	g["durum"] = "basarisiz"
	K.isler[g["kimlik"]] = K.gun()
	_ordu_sil(g)
	if int(g["guvence"]) > 0:
		# Eldeki yük geri alınır, eksiğin bedeli güvenceden kesilir
		var var_olan := mini(int(g["n"]), int(K.yuk(K.oyuncu()).get(g["mal"], 0))) if adim(g) == "gotur" else int(g["n"])
		if adim(g) == "gotur" and var_olan > 0:
			_mal(String(g["mal"]), -var_olan)
		K.Maliye.kalem = "diger"
		K.altin += int(int(g["guvence"]) * var_olan / float(maxi(1, int(g["n"]))))
	K.un = maxi(0, K.un - 2)
	_gonul(g, -6.0, -3)
	g["sonuc"] = neden + " -2 ün."
	K.haber("Gün %d: İş yarım kaldı: %s" % [K.gun(), g["ad"]])

## Yerleşime girildi. Döner: gösterilecek satırlar.
static func vardi(y: Dictionary) -> Array[String]:
	var l: Array[String] = []
	var ad: String = y["ad"]
	for g in etkin():
		match adim(g):
			"git":
				if ad == _hedef(g):
					l.append(_ilerle(g))
			"don":
				if ad == g["veren"]:
					l.append(_ilerle(g))
			"devriye":
				if g["hedefler"].has(ad) and not g["gezilen"].has(ad):
					g["gezilen"].append(ad)
					l.append(_ilerle(g) if g["gezilen"].size() >= g["hedefler"].size() else "%s: %d/%d yere uğradın" % [g["ad"], g["gezilen"].size(), g["hedefler"].size()])
			"ara":
				var i: int = g["hedefler"].find(ad)
				if i >= 0 and i < 3 and not g["gezilen"].has(ad):
					g["gezilen"].append(ad)
					if i == int(g["dogru"]) or g["gezilen"].size() >= 3:
						l.append(String(_ek(g).get("bulunan", "Aradığını buldun.")))
						l.append(_ilerle(g))
					else:
						var fark: Vector2 = _yer(g["hedefler"][int(g["dogru"])])["konum"] - y["konum"]
						l.append("%s: Burada yok. Görenler %s yönünü gösteriyor." % [g["ad"], Kampanya.Kesif.yon_adi(fark)])
	return l

## Bu yerde elle verilecek bir şey var mı: [görev, düğme metni, engel]
static func teslimler(y: Dictionary) -> Array:
	var K := Kampanya
	var l: Array = []
	for g in etkin():
		var a := adim(g)
		if (a == "getir" and y["ad"] == g["veren"]) or (a == "gotur" and y["ad"] == _hedef(g)):
			var elde := int(K.yuk(K.oyuncu()).get(g["mal"], 0))
			l.append([g, "%d %s teslim et" % [int(g["n"]), String(K.MALLAR[g["mal"]][0]).to_lower()], "" if elde >= int(g["n"]) else "Yükünde %d / %d var." % [elde, int(g["n"])]])
		elif a == "asker" and y["ad"] == g["veren"]:
			var t: int = K.toplam(K.oyuncu()["birlik"])
			l.append([g, "%d asker bırak" % int(g["n"]), "" if t > int(g["n"]) else "Yeterli askerin yok."])
	return l

static func teslim(g: Dictionary, y: Dictionary) -> String:
	var K := Kampanya
	for t in teslimler(y):
		if not is_same(t[0], g):
			continue
		if t[2] != "":
			return t[2]
		if adim(g) == "asker":
			_asker_birak(y, int(g["n"]))
		else:
			_mal(String(g["mal"]), -int(g["n"]))
		return _ilerle(g)
	return ""

## Önce acemi yayalar kalır; süvari ve seçkinler ancak başkası yoksa gider.
static func _asker_birak(y: Dictionary, n: int) -> void:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var g: Dictionary = K.garnizon(y)
	K.Birlikler.garnizon_kadrosu(y)
	K.kademe_esitle(o)
	for kd in 3:
		for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
			if n <= 0:
				break
			var c: int = K.asker_cikar(o, t, kd, n)
			n -= c
			g[t] = int(g[t]) + c
	K.Birlikler.garnizon_kadrosu(y)

## Savaş kazanıldı.
static func yendin(d: Dictionary) -> void:
	for g in etkin():
		if adim(g) == "avla" and d.get("is", "") == g["kimlik"]:
			_haber(_ilerle(g))
		elif adim(g) == "zafer":
			g["sayac"] = int(g["sayac"]) + 1
			if int(g["sayac"]) >= _zafer_sayisi(g):
				_haber(_ilerle(g))

static func _haber(m: String) -> void:
	Kampanya.haber("Gün %d: %s" % [Kampanya.gun(), m])

static func gunluk() -> void:
	var K := Kampanya
	for g in etkin():
		if K.gun() > int(g["bitis"]):
			_basarisiz(g, "Süre doldu.")
			continue
		var a := adim(g)
		if a in ["koru", "koru_hedef"]:
			var y := _yer(g["veren"] if a == "koru" else _hedef(g))
			if not y.is_empty() and (K.oyuncu()["konum"] as Vector2).distance_to(y["konum"]) <= 9.0:
				g["sayac"] = int(g["sayac"]) + 1
				if int(g["sayac"]) >= int(_sablon(g["kimlik"])["gun"]):
					_haber(_ilerle(g))
		elif a == "avla" and ordu(g).is_empty():
			_ordu_kur(g)

# ---------------------------------------------------------------- karar

static func karar_bekleyen() -> Dictionary:
	for g in etkin():
		if adim(g) == "karar":
			return g
	return {}

static func karar(g: Dictionary) -> Array:
	return L.KARARLAR[_sablon(g["kimlik"])["karar"]]

static func karar_ver(g: Dictionary, i: int) -> String:
	if g["durum"] != "aktif" or adim(g) != "karar":
		return ""
	var K := Kampanya
	var s: Array = karar(g)[1][i]
	if K.Kesif.secim_engeli(s[2]) != "":
		return ""
	g["carpan"] = float(s[3])
	K.Maliye.kalem = "diger"
	var m: String = String(s[1]) + K.Kesif.etki_uygula(s[2], K.oyuncu()["konum"])
	return m + "\n\n" + _ilerle(g)

# ---------------------------------------------------------------- metin

static func _yere(ad: String) -> String:
	return "%s %s" % [ad, {"koy": "köyüne", "kale": "kalesine", "sehir": "şehrine"}[_yer(ad)["tur"]]]

static func adim_metni(g: Dictionary) -> String:
	var K := Kampanya
	match adim(g):
		"getir": return "%d birim %s bul ve %s getir" % [int(g["n"]), String(K.MALLAR[g["mal"]][0]).to_lower(), _yere(g["veren"])]
		"gotur": return "Yükü %s teslim et" % _yere(_hedef(g))
		"git": return "%s git" % _yere(_hedef(g))
		"don": return "%s dön" % _yere(g["veren"])
		"ara": return "Şu köylerde sor: %s" % ", ".join(g["hedefler"].slice(0, 3).filter(func(a): return not g["gezilen"].has(a)))
		"avla": return "Yakındaki çeteyi yen: %s" % _ek(g).get("cete", "Eşkıya")
		"devriye": return "Uğranacak yerler: %s" % ", ".join(g["hedefler"].filter(func(a): return not g["gezilen"].has(a)))
		"asker": return "%s garnizonuna %d asker bırak" % [g["veren"], int(g["n"])]
		"koru": return "%s yakınında bekle: %d/%d gün" % [g["veren"], int(g["sayac"]), int(_sablon(g["kimlik"])["gun"])]
		"koru_hedef": return "%s yakınında bekle: %d/%d gün" % [_hedef(g), int(g["sayac"]), int(_sablon(g["kimlik"])["gun"])]
		"zafer": return "Savaş kazan: %d/%d" % [int(g["sayac"]), _zafer_sayisi(g)]
		"karar": return "Kararını ver"
	return ""

static func ipucu(g: Dictionary) -> String:
	var K := Kampanya
	var m := "%s\nKalan süre: %d gün · Ödül: %d altın" % [adim_metni(g), maxi(0, int(g["bitis"]) - K.gun()), int(g["odul"])]
	var hedef := Vector2.INF
	match adim(g):
		"avla":
			if not ordu(g).is_empty():
				hedef = ordu(g)["konum"]
		"git", "gotur", "koru_hedef": hedef = _yer(_hedef(g)).get("konum", Vector2.INF)
		"getir", "don", "asker", "koru": hedef = _yer(g["veren"]).get("konum", Vector2.INF)
	if hedef != Vector2.INF:
		var fark: Vector2 = hedef - K.oyuncu()["konum"]
		if fark.length() > 6.0:
			m += "\n%s yönünde, %s" % [K.Kesif.yon_adi(fark), "yakında" if fark.length() < 40.0 else "yaklaşık %d günlük yol" % maxi(1, roundi(fark.length() / 90.0))]
	return m

# ---------------------------------------------------------------- kayıt

static func dogrula(v) -> Dictionary:
	var d := {}
	if v is Dictionary:
		for k in v:
			if k is String and v[k] is int and not _gorev(k).is_empty():
				d[k] = clampi(v[k], -1000, Kampanya.gun())
	return d

## Bozuk ya da tanınmayan görevler ve sahipsiz görev orduları yüklemede düşer.
static func onar() -> void:
	var K := Kampanya
	K.gorevler = K.gorevler.filter(func(g): return g is Dictionary and (g.get("tur", "") != "is" or _gecerli(g)))
	var avlar := etkin().filter(func(g): return adim(g) == "avla").map(func(g): return g["kimlik"])
	K.ordular = K.ordular.filter(func(o): return not o.has("is") or avlar.has(o["is"]))

static func _gecerli(g: Dictionary) -> bool:
	for a in ["kimlik", "ad", "metin", "durum", "veren", "mal"]:
		if not g.get(a) is String:
			return false
	for a in ["adim", "sayac", "n", "guvence", "bitis", "odul", "un", "dogru"]:
		if not g.get(a) is int:
			return false
	if not g.get("hedefler") is Array or not g.get("gezilen") is Array or not g.get("carpan") is float or _gorev(g["kimlik"]).is_empty():
		return false
	if g["adim"] < 0 or g["adim"] >= _adimlar(g).size() or (g["mal"] != "" and not Kampanya.MALLAR.has(g["mal"])):
		return false
	return not _yer(g["veren"]).is_empty() and g["hedefler"].all(func(h): return h is String and not _yer(h).is_empty()) and g["dogru"] in [0, 1, 2]
