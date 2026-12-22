extends RefCounted
## 0.80 isteğe bağlı ana hikâye. Durum Kampanya.hikaye içindedir; boş sözlük = davet henüz gelmedi.
const B := preload("res://kod/kampanya/hikaye_bolumleri.gd")
const EKSEN := ["adalet", "demir", "golge"]
const KISI := ["deva", "tarn", "ysolde", "mihra"]
const DAVET_GUNU := 3
const ARA_SAAT := 18.0  # bölümler arası nefes
const VARIS := 7.0
const ORDU_AZAMI := 140

static func durum() -> Dictionary:
	return Kampanya.hikaye

static func _bos() -> Dictionary:
	return {"asama": "davet", "bolum": 0, "adim": 0, "hedef": "", "sayac": 0, "bas": 0, "bekle": 0.0, "secim": [], "son": "", "saray": "",
		"adalet": 0, "demir": 0, "golge": 0, "deva": 0, "tarn": 0, "ysolde": 0, "mihra": 0}

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var d := _bos()
	if not v.get("asama") in ["davet", "giris", "adim", "karar", "bitti"]:
		return {}
	d["asama"] = v["asama"]
	for a in ["bolum", "adim", "sayac", "bas"] + EKSEN + KISI:
		if v.get(a) is int:
			d[a] = clampi(v[a], 0, 100000)
	d["bolum"] = mini(d["bolum"], B.BOLUMLER.size() - 1)
	d["adim"] = mini(d["adim"], B.BOLUMLER[d["bolum"]]["adimlar"].size() - 1)
	d["bas"] = mini(d["bas"], Kampanya.gun())
	if (v.get("bekle") is float or v.get("bekle") is int) and is_finite(v["bekle"]):
		d["bekle"] = clampf(v["bekle"], 0.0, Kampanya.saat + 48.0)
	for a in ["hedef", "saray"]:
		if v.get(a) is String:
			d[a] = v[a]
	if v.get("secim") is Array:
		for x in v["secim"].slice(0, B.BOLUMLER.size() - 1):
			d["secim"].append(clampi(x, 0, 2) if x is int else 0)
	if v.get("son") is String and B.SONLAR.has(v["son"]):
		d["son"] = v["son"]
	if d["asama"] == "bitti" and d["son"] == "":
		d["asama"] = "karar"
		d["bolum"] = B.BOLUMLER.size() - 1
	return d

static func suruyor() -> bool:
	return durum().get("asama", "") in ["giris", "adim", "karar"]

static func bolum() -> Dictionary:
	return B.BOLUMLER[int(durum().get("bolum", 0))]

static func adim() -> Dictionary:
	return bolum()["adimlar"][int(durum()["adim"])] if durum().get("asama", "") == "adim" else {}

static func basla() -> void:
	if suruyor() or durum().get("asama", "") == "bitti":
		return
	Kampanya.hikaye = _bos()
	durum()["asama"] = "giris"
	Kampanya.haber("Gün %d: Mihra sana yarısı erimiş bir mühür parçası bıraktı." % Kampanya.gun())

static func reddet() -> void:
	if durum().is_empty():
		Kampanya.hikaye = _bos()

## Bölüm girişini okudu: ilk adım başlar.
static func yola_cik() -> void:
	if durum().get("asama", "") != "giris":
		return
	durum()["asama"] = "adim"
	_adim_kur(0)

static func _adim_kur(i: int) -> void:
	var d := durum()
	d["adim"] = i
	d["sayac"] = 0
	d["bas"] = Kampanya.gun()
	d["hedef"] = ""
	var a := adim()
	if a["tur"] == "git":
		d["hedef"] = _hedef_sec(a)
	elif a["tur"] == "yen":
		_ordu_kur(a)
	if a.get("saray", false):
		d["saray"] = d["hedef"]  # finalde aynı yere dönülür

static func _hedef_sec(a: Dictionary) -> String:
	var K := Kampanya
	if a.get("saray", false) and not K.yerlesim_bul(durum()["saray"]).is_empty():
		return durum()["saray"]
	var p: Vector2 = K.oyuncu()["konum"]
	var adaylar: Array = K.yerlesimler.filter(func(y): return y["tur"] == a["yer"])
	var az := 70.0 if a.get("uzak", false) else 22.0
	# Uygun uzaklıktakiler önce; düşman toprağı ancak başka yer yoksa
	var puan := func(y) -> float:
		var u: float = p.distance_to(y["konum"])
		return absf(u - az) + (300.0 if u < az else 0.0) + (150.0 if K.oyuncuya_dusman(K.yer_krallik(y)) else 0.0)
	adaylar.sort_custom(func(x, y): return puan.call(x) < puan.call(y))
	for y in adaylar.slice(0, 12):
		if not K.yol_bul(p, y["konum"]).is_empty():
			return y["ad"]
	return adaylar[0]["ad"] if not adaylar.is_empty() else ""

static func ordu() -> Dictionary:
	for o in Kampanya.ordular:
		if o.has("hikaye"):
			return o
	return {}

static func _ordu_kur(a: Dictionary) -> void:
	var K := Kampanya
	_ordu_sil()
	var p: Vector2 = K.oyuncu()["konum"]
	var yer := p
	for i in 24:
		var q: Vector2 = p + Vector2.from_angle(randf() * TAU) * randf_range(13.0, 24.0)
		if K.gecilir_mi(q) and not K.yol_bul(p, q).is_empty():
			yer = q
			break
	if yer == p:
		yer = K._bos_kara(p, 12.0)
	var no := int(durum()["bolum"])
	var n := clampi(roundi(K.toplam(K.oyuncu()["birlik"]) * float(a["oran"])), maxi(10 + no * 3, int(a.get("en_az", 0))), ORDU_AZAMI)
	var atli := int(n * 0.2) if no >= 4 else 0
	var okcu := int(n * 0.25)
	var o: Dictionary = K._ordu("haydut", a["ad"], -1, yer, {"piyade": n - okcu - atli, "okcu": okcu, "suvari": atli, "atli_okcu": 0})
	o["hikaye"] = no
	o["sabit"] = true  # yerinden kıpırdamaz, lordlar karışmaz
	K.ordular.append(o)

static func _ordu_sil() -> void:
	Kampanya.ordular = Kampanya.ordular.filter(func(o): return not o.has("hikaye"))

## Yüklemede: adımı geçmiş hikâye orduları kalkar.
static func sahipsizleri_sil() -> void:
	if adim().get("tur", "") != "yen":
		_ordu_sil()

## Oyundaki olaylar: "zafer", "fetih"
static func oldu(ne: String) -> void:
	if adim().get("tur", "") == ne:
		durum()["sayac"] = int(durum()["sayac"]) + 1

static func yendin(d: Dictionary) -> void:
	if d.has("hikaye") and adim().get("tur", "") == "yen":
		durum()["sayac"] = 1
	oldu("zafer")
	# Kuşatan ordu surların önünde ya da üstünde yenildi: yer savunuldu
	if d.get("durum", "") == "kusat":
		var y: Dictionary = Kampanya.yerlesim_bul(d.get("hedef_yer", ""))
		if not y.is_empty() and y["tur"] != "koy" and not Kampanya.oyuncuya_dusman(Kampanya.yer_krallik(y)) and (y["konum"] as Vector2).distance_to(d["konum"]) < 9.0:
			oldu("fetih")

static func vardi(ad: String) -> void:
	if adim().get("tur", "") == "git" and durum()["hedef"] == ad:
		durum()["sayac"] = 1

static func dost_sayisi(esik: int) -> int:
	var n := 0
	for k in Kampanya.KRALLIKLAR.size():
		if Kampanya.yasiyor(k) and int(Kampanya.iliski[k]) >= esik:
			n += 1
	return n

## [şu an, gereken]
static func ilerleme() -> Array:
	var K := Kampanya
	var a := adim()
	if a.is_empty():
		return [0, 1]
	var d := durum()
	match a["tur"]:
		"asker": return [K.toplam(K.oyuncu()["birlik"]), mini(int(a["n"]), K.ordu_siniri())]
		"un": return [K.un, int(a["n"])]
		"azik": return [K.yiyecek_gunu(), int(a["n"])]
		"bekle": return [K.gun() - int(d["bas"]), int(a["gun"])]
		"dost":
			var yasayan: int = range(K.KRALLIKLAR.size()).filter(func(k): return K.yasiyor(k)).size()
			return [dost_sayisi(int(a["esik"])), mini(int(a["n"]), yasayan)]
		"zafer", "fetih": return [int(d["sayac"]), int(a["n"])]
	return [int(d["sayac"]), 1]

static func _tamam() -> bool:
	var a := adim()
	var i := ilerleme()
	if int(i[0]) >= int(i[1]) or (a["tur"] != "un" and a.has("un") and Kampanya.un >= int(a["un"])):
		return true
	if a["tur"] != "git":
		return false
	var y: Dictionary = Kampanya.yerlesim_bul(durum()["hedef"])
	return not y.is_empty() and (Kampanya.oyuncu()["konum"] as Vector2).distance_to(y["konum"]) <= VARIS

## Saatte bir. Döner: açılacak pencere ("davet"/"giris"/"karar") ya da "".
static func denetle() -> String:
	var K := Kampanya
	var d := durum()
	if d.is_empty():
		return "davet" if K.gun() >= DAVET_GUNU else ""
	match d["asama"]:
		"giris", "karar":
			return d["asama"] if K.saat >= float(d["bekle"]) else ""
		"adim":
			var a := adim()
			if _tamam():
				if a["tur"] == "yen":
					_ordu_sil()
				if int(d["adim"]) + 1 < bolum()["adimlar"].size():
					_adim_kur(int(d["adim"]) + 1)
					K.haber("Gün %d: %s: %s." % [K.gun(), bolum()["ad"], adim_metni()])
					return "adim"
				d["asama"] = "karar"
				d["hedef"] = ""
				return "karar"
			# Hedef yer ya da ordu bir şekilde kaybolduysa yeniden kurulur
			if a["tur"] == "git" and K.yerlesim_bul(d["hedef"]).is_empty():
				d["hedef"] = _hedef_sec(a)
			elif a["tur"] == "yen" and ordu().is_empty():
				_ordu_kur(a)
	return ""

static func ertele() -> void:
	durum()["bekle"] = Kampanya.saat + 24.0

static func adim_metni() -> String:
	var a := adim()
	if a.is_empty():
		return ""
	return String(a["metin"]) % durum()["hedef"] if a["tur"] == "git" else String(a["metin"])

static func ipucu() -> String:
	var K := Kampanya
	var a := adim()
	if a.is_empty():
		return ""
	var hedef := Vector2.INF
	if a["tur"] == "git":
		var y: Dictionary = K.yerlesim_bul(durum()["hedef"])
		if not y.is_empty():
			hedef = y["konum"]
	elif a["tur"] == "yen":
		var o := ordu()
		if not o.is_empty():
			hedef = o["konum"]
	else:
		var i := ilerleme()
		return "%d / %d" % [mini(maxi(0, int(i[0])), int(i[1])), int(i[1])]
	if hedef == Vector2.INF:
		return ""
	var fark: Vector2 = hedef - K.oyuncu()["konum"]
	return "%s yönünde, %s yakınında" % [K.Kesif.yon_adi(fark), K._yakin_yerlesim_adi(hedef)] if a["tur"] == "yen" else "%s yönünde" % K.Kesif.yon_adi(fark)

static func engel(s: Dictionary) -> String:
	return Kampanya.Kesif.secim_engeli({"altin": int(s["etki"].get("altin", 0))})

static func _uygula(e: Dictionary) -> String:
	var K := Kampanya
	var d := durum()
	for a in EKSEN + KISI:
		d[a] = int(d[a]) + int(e.get(a, 0))
	K.Maliye.kalem = "diger"
	var sigmayan := maxi(0, int(e.get("asker", 0)) - maxi(0, K.ordu_siniri() - K.toplam(K.oyuncu()["birlik"])))
	var yerel := e.duplicate()
	yerel.erase("iliski")  # hikâyede bütün krallıkları etkiler; Kesif yalnız bulunulan bölgeye işler
	var m: String = K.Kesif.etki_uygula(yerel, K.oyuncu()["konum"])
	if sigmayan > 0:
		K.altin += sigmayan * 30
		m += "\nOrduna sığmayan %d kişi evine döndü, silahları %d altın etti" % [sigmayan, sigmayan * 30]
	if e.has("iliski"):
		for k in K.KRALLIKLAR.size():
			if K.yasiyor(k):
				K.iliski_degistir(k, int(e["iliski"]))
		m += "\nKrallıklarla ilişki %+d" % int(e["iliski"])
	return m

## Bölüm sonu kararı. Döner: sonuç metni ("" ise yapılamadı).
static func karar_ver(i: int) -> String:
	var d := durum()
	if d.get("asama", "") != "karar":
		return ""
	var l: Array = bolum()["secenekler"]
	if i < 0 or i >= l.size() or engel(l[i]) != "":
		return ""
	var m := String(l[i]["sonuc"]) + _uygula(l[i]["etki"])
	d["secim"].append(i)
	Kampanya.haber("Gün %d: \"%s\" bölümü kapandı." % [Kampanya.gun(), bolum()["ad"]])
	d["bolum"] = int(d["bolum"]) + 1
	d["adim"] = 0
	d["asama"] = "giris"
	d["bekle"] = Kampanya.saat + ARA_SAAT
	return m

static func son_bolumde() -> bool:
	return durum().get("asama", "") == "karar" and int(durum()["bolum"]) == B.BOLUMLER.size() - 1

static func son_acik(id: String) -> bool:
	var k: Dictionary = B.SONLAR[id]["kosul"]
	for a in k:
		if int(durum().get(a, 0)) < int(k[a]):
			return false
	return true

static func son_sec(id: String) -> String:
	if not son_bolumde() or not B.SONLAR.has(id) or not son_acik(id):
		return ""
	var s: Dictionary = B.SONLAR[id]
	var d := durum()
	var m := String(s["metin"]) + "\n\n" + yoldaslar_ne_oldu(id) + _uygula(s["etki"])
	d["asama"] = "bitti"
	d["son"] = id
	Kampanya.haber("Gün %d: Kırık Tahtın Varisleri sona erdi: %s." % [Kampanya.gun(), s["ad"]])
	return m

## Sonsöz: kararların kişilerde bıraktığı iz.
static func yoldaslar_ne_oldu(id: String) -> String:
	var d := durum()
	var l: Array[String] = []
	if int(d["mihra"]) > 0:
		l.append("Mihra bir köyde çocuklara okuma öğretiyor.")
	if int(d["ysolde"]) >= 2:
		l.append("Ysolde kılıcını sana bıraktı, bir daha gerekmesin diye.")
	else:
		l.append("Ysolde eski kışlasına döndü ve kapıyı açık bıraktı.")
	if int(d["tarn"]) >= 2:
		l.append("Tarn'dan her bahar, içinde tek kelime olan bir mektup geliyor.")
	if int(d["deva"]) > 0 and id != "naip":
		l.append("Deva büyüyor. Tahtı hiç sormuyor.")
	return " ".join(l)
