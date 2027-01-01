extends RefCounted
## 0.60 ticaret: otuz mal, fiyat geçmişi, talep dalgaları, rota önerileri ve kervan rotası, ambargo, imtiyaz ve tekel.
## Durum Kampanya.ticaret sözlüğünde. Fiyatın kendisi eskisi gibi stoktan çıkar; talep onun üstüne çarpandır.

const ORNEK_ARA := 3  # kaç günde bir fiyat örneği
const ORNEK_SAYI := 12
const OLCEK := 60.0  # oran × ölçek = bir bayt
const TALEP_SANS := 0.32  # günlük yeni dalga
const TALEP_AZAMI := 5
const AMBARGO_KOY := -40
const AMBARGO_KALK := -25
const IMTIYAZ_GUN := 30
const AZAMI_IMTIYAZ := 3
const TEKEL_SEHIR := 3

## Talep dalgası nedenleri: [mal listesi, en az çarpan, en çok, gün, haber]
const NEDENLER := {
	"senlik": [["sarap", "bira", "bal", "boya"], 1.3, 1.6, 8, "%s şenliğe hazırlanıyor, %s arıyorlar."],
	"salgin": [["ot", "mum", "yag"], 1.5, 1.9, 12, "%s şehrinde ateşli hastalık var, %s kapış kapış."],
	"insaat": [["tas", "kereste", "cam", "alet"], 1.3, 1.6, 14, "%s surlarını onarıyor, %s gerekiyor."],
	"savas": [["silah", "zirh", "deri", "kenevir"], 1.3, 1.7, 10, "%s asker topluyor, %s istiyor."],
	"kitlik": [["tahil", "balik", "peynir", "tuz"], 1.5, 2.0, 10, "%s ambarları boş, %s bulan zengin olur."],
	"dugun": [["taki", "ipek", "kumas", "gumus"], 1.3, 1.6, 7, "%s sarayında düğün var, %s aranıyor."],
}

static func durum() -> Dictionary:
	var K := Kampanya
	if K.ticaret.is_empty():
		K.ticaret = {"gecmis": {}, "talep": {}, "ambargo": {}, "yasak": {}, "imtiyaz": {}}
	return K.ticaret

static func dogrula(v) -> Dictionary:
	if not v is Dictionary or v.is_empty():
		return {}
	var K := Kampanya
	var s := {"gecmis": {}, "talep": {}, "ambargo": {}, "yasak": {}, "imtiyaz": {}}
	var mallar: Array = K.MALLAR.keys()
	if v.get("gecmis") is Dictionary:
		for y in v["gecmis"]:
			var l: Array = []
			if v["gecmis"][y] is Array:
				for b in v["gecmis"][y]:
					if b is PackedByteArray and b.size() == mallar.size():
						l.append(b)
			if y is String and not l.is_empty():
				s["gecmis"][y] = l.slice(-ORNEK_SAYI)
	if v.get("talep") is Dictionary:
		for y in v["talep"]:
			var t = v["talep"][y]
			if y is String and t is Dictionary and mallar.has(t.get("mal")) and NEDENLER.has(t.get("neden")) and t.get("carpan") is float and t.get("bitis") is int:
				s["talep"][y] = {"mal": t["mal"], "neden": t["neden"], "carpan": clampf(t["carpan"], 1.0, 2.0), "bitis": t["bitis"]}
	for a in ["ambargo", "yasak"]:
		if v.get(a) is Dictionary:
			for k in v[a]:
				if k is int and k >= 0 and k < 8:
					s[a][k] = int(v[a][k]) if v[a][k] is int else 0
	if v.get("imtiyaz") is Dictionary:
		for y in v["imtiyaz"]:
			var t = v["imtiyaz"][y]
			if y is String and t is Dictionary and mallar.has(t.get("mal")) and t.get("bitis") is int and s["imtiyaz"].size() < AZAMI_IMTIYAZ:
				s["imtiyaz"][y] = {"mal": t["mal"], "bitis": t["bitis"]}
	return s

# ---------------------------------------------------------------- fiyat geçmişi

static func ornekle() -> void:
	if Kampanya.gun() % ORNEK_ARA == 0:
		_ornek_al()

static func _ornek_al() -> void:
	var K := Kampanya
	var d := durum()
	var mallar: Array = K.MALLAR.keys()
	for y in K.yerlesimler:
		if y["tur"] != "sehir" or not y.has("stok"):
			continue
		var b := PackedByteArray()
		b.resize(mallar.size())
		for i in mallar.size():
			b[i] = clampi(roundi(K.fiyat(y, mallar[i]) / float(K.MALLAR[mallar[i]][1]) * OLCEK), 1, 255)
		if not d["gecmis"].has(y["ad"]):
			d["gecmis"][y["ad"]] = []
		var l: Array = d["gecmis"][y["ad"]]
		l.append(b)
		if l.size() > ORNEK_SAYI:
			l.pop_front()

## Eskiden yeniye fiyatlar
static func gecmis(y: Dictionary, m: String) -> PackedFloat32Array:
	var K := Kampanya
	var i: int = K.MALLAR.keys().find(m)
	var s := PackedFloat32Array()
	for b in durum()["gecmis"].get(y["ad"], []):
		s.append(b[i] / OLCEK * float(K.MALLAR[m][1]))
	return s

## Şimdiki fiyatın son örneklerin ortalamasına oranı: 1'den büyükse pahalılaşıyor.
static func egilim(y: Dictionary, m: String) -> float:
	var g := gecmis(y, m)
	if g.size() < 2:
		return 1.0
	var t := 0.0
	for x in g:
		t += x
	return Kampanya.fiyat(y, m) / maxf(1.0, t / g.size())

# ---------------------------------------------------------------- talep dalgaları

static func talep_carpani(y: Dictionary, m: String) -> float:
	if Kampanya.ticaret.is_empty():
		return 1.0
	var t = Kampanya.ticaret["talep"].get(y["ad"])
	return float(t["carpan"]) if t != null and t["mal"] == m else 1.0

static func _talep_gunu() -> void:
	var K := Kampanya
	var t: Dictionary = durum()["talep"]
	for ad in t.keys():
		if K.gun() >= int(t[ad]["bitis"]):
			t.erase(ad)
	if t.size() >= TALEP_AZAMI or randf() > TALEP_SANS:
		return
	var l: Array = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and not t.has(y["ad"]))
	if l.is_empty():
		return
	var y: Dictionary = l[randi() % l.size()]
	var neden: String = NEDENLER.keys()[randi() % NEDENLER.size()]
	if neden == "savas" and not K.krallik_savasta(int(y["krallik"])):
		neden = "senlik"
	var n: Array = NEDENLER[neden]
	K.pazar_hazirla(y)
	var mallar: Array = n[0].filter(func(m): return not y["uretim"].has(m))
	if mallar.is_empty():
		return
	var m: String = mallar[randi() % mallar.size()]
	t[y["ad"]] = {"mal": m, "neden": neden, "carpan": randf_range(n[1], n[2]), "bitis": K.gun() + int(n[3])}
	# Yalnız tanıdığın ya da yakınındaki şehrin haberi ulaşır
	if y.has("kesif_gunu") or (y["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) < 90.0:
		K.haber("Gün %d: " % K.gun() + String(n[4]) % [y["ad"], K.MALLAR[m][0].to_lower()])

# ---------------------------------------------------------------- ambargo

## Pazar oyuncuya kapalı mı: "" ya da neden
static func pazar_engeli(y: Dictionary) -> String:
	var K := Kampanya
	var k: int = K.yer_krallik(y)
	if k < 0 or k >= 8 or y.get("sahip") == "Sen":
		return ""
	if durum()["yasak"].has(k):
		return "%s sana ambargo koydu. İlişkin %d'in üstüne çıkınca ya da %d altın kefaretle kalkar." % [K.kr(k)["ad"], AMBARGO_KALK, kefaret(k)]
	return K.Kanun.kapi_engeli(y)

static func kefaret(k: int) -> int:
	return 300 + maxi(0, -int(Kampanya.iliski[k])) * 10

static func kefaret_ode(k: int) -> String:
	var K := Kampanya
	if not durum()["yasak"].has(k):
		return "Ambargo yok."
	if K.oyuncuya_dusman(k):
		return "Savaş sürerken kefaret kabul etmezler."
	var b := kefaret(k)
	if K.altin < b:
		return "%d altın gerekli." % b
	K.Maliye.kalem = "ticaret"
	K.altin -= b
	K.iliski[k] = maxi(int(K.iliski[k]), AMBARGO_KALK + 3)
	durum()["yasak"].erase(k)
	return ""

## Kral olarak bir krallığa ambargo koyar ya da kaldırır. Krallığının şehirleriyle onlar arasında mal akmaz.
static func ambargo_degistir(k: int) -> String:
	var K := Kampanya
	if K.statu != "kral":
		return "Ambargo için kendi krallığın olmalı."
	var d: Dictionary = durum()["ambargo"]
	if d.has(k):
		if K.gun() - int(d[k]) < 5:
			return "Fermanın mührü kurumadı, birkaç gün bekle."
		d.erase(k)
		K.iliski_degistir(k, 4)
	else:
		d[k] = K.gun()
		K.iliski_degistir(k, -10)
	return ""

static func yol_kapali(ka: int, kb: int) -> bool:
	var K := Kampanya
	if K.ticaret.is_empty() or (ka != K.OYUNCU_K and kb != K.OYUNCU_K):
		return false
	var o := kb if ka == K.OYUNCU_K else ka
	return K.ticaret["ambargo"].has(o) or K.ticaret["yasak"].has(o)

static func _ambargo_gunu() -> void:
	var K := Kampanya
	var d := durum()
	for k in 8:
		var i := int(K.iliski[k]) if k < K.iliski.size() else 0
		if d["yasak"].has(k):
			if i >= AMBARGO_KALK or not K.yasiyor(k) or k == K.oyuncu_krallik:
				d["yasak"].erase(k)
				K.haber("Gün %d: %s pazarlarını sana yeniden açtı." % [K.gun(), K.kr(k)["ad"]])
		elif i <= AMBARGO_KOY and K.yasiyor(k) and k != K.oyuncu_krallik and K.statu != "haydut":
			d["yasak"][k] = K.gun()
			K.haber("Gün %d: %s sana ambargo koydu, pazarları kapalı." % [K.gun(), K.kr(k)["ad"]])
	for k in d["ambargo"].keys():
		if not K.yasiyor(k) or K.statu != "kral":
			d["ambargo"].erase(k)
	# Ambargo altındaki krallığın uzman malı şehirlerinde yavaşça tükenir
	if not d["ambargo"].is_empty():
		for y in K.yerlesimler:
			if y["tur"] == "sehir" and y.has("stok") and d["ambargo"].has(K.yer_krallik(y)):
				var m: String = Kultur.uzmanlik(K.yer_krallik(y)).get("mal", "")
				if m != "":
					y["stok"][m] = K._stok(y, m) * 0.96

# ---------------------------------------------------------------- imtiyaz ve tekel

## Meclis, malın bugünkü getirisine göre fiyat biçer: tek imtiyaz az kazandırır, asıl kâr tekelde ve kendi satışında.
static func imtiyaz_bedeli(y: Dictionary, m: String) -> int:
	return 80 + _pay(y, m, false) * 22

static func imtiyaz_engeli(y: Dictionary, m: String) -> String:
	var K := Kampanya
	var d: Dictionary = durum()["imtiyaz"]
	if y["tur"] != "sehir":
		return "İmtiyaz yalnız şehirde verilir."
	if d.has(y["ad"]):
		return "Bu şehirde zaten bir imtiyazın var."
	if d.size() >= AZAMI_IMTIYAZ:
		return "En çok %d imtiyazın olabilir." % AZAMI_IMTIYAZ
	var k: int = K.yer_krallik(y)
	if k >= 0 and k < K.iliski.size() and k != K.oyuncu_krallik and y.get("sahip") != "Sen" and int(K.iliski[k]) < 5:
		return "Şehir meclisi seni yeterince tanımıyor (ilişki 5 gerek)."
	if K.altin < imtiyaz_bedeli(y, m):
		return "%d altın gerekli." % imtiyaz_bedeli(y, m)
	return ""

static func imtiyaz_al(y: Dictionary, m: String) -> String:
	var h := imtiyaz_engeli(y, m)
	if h != "":
		return h
	var K := Kampanya
	K.Maliye.kalem = "ticaret"
	K.altin -= imtiyaz_bedeli(y, m)
	durum()["imtiyaz"][y["ad"]] = {"mal": m, "bitis": K.gun() + IMTIYAZ_GUN}
	return ""

## Aynı malın imtiyazı kaç şehirde
static func tekel_derecesi(m: String) -> int:
	var n := 0
	for t in durum()["imtiyaz"].values():
		if t["mal"] == m:
			n += 1
	return n

## Günlük imtiyaz payı: şehrin o maldaki satışı kadar, tekelde yarı yarıya fazla.
static func imtiyaz_geliri(ad: String) -> int:
	var K := Kampanya
	var t = durum()["imtiyaz"].get(ad)
	var y: Dictionary = K.yerlesim_bul(ad)
	if t == null or y.is_empty() or K.oyuncuya_dusman(K.yer_krallik(y)) or pazar_engeli(y) != "":
		return 0
	return _pay(y, t["mal"], tekel_derecesi(t["mal"]) >= TEKEL_SEHIR)

## Alınırsa günde yaklaşık ne getirir
static func imtiyaz_tahmini(y: Dictionary, m: String) -> int:
	return _pay(y, m, tekel_derecesi(m) + 1 >= TEKEL_SEHIR)

static func _pay(y: Dictionary, m: String, tekel: bool) -> int:
	var K := Kampanya
	K.pazar_hazirla(y)
	var satis := 0.35 + minf(1.2, K._stok(y, m) * 0.03)
	var g: float = (6.0 + sqrt(float(K.MALLAR[m][1])) * 1.6) * satis * clampf(K.fiyat(y, m) / float(K.MALLAR[m][1]), 0.6, 1.8)
	return roundi(g * (1.5 if tekel else 1.0) * (1.5 if int(K.Maliye.durum()["zafer"]) > 0 else 1.0) * K.Yonetim.carpan("imtiyaz"))

static func gunluk_gelir() -> int:
	var g := 0
	for ad in durum()["imtiyaz"]:
		g += imtiyaz_geliri(ad)
	return g

## İmtiyazlı malın o şehirdeki satışında ek pay
static func satis_payi(y: Dictionary, m: String) -> float:
	if Kampanya.ticaret.is_empty():
		return 1.0
	var t = Kampanya.ticaret["imtiyaz"].get(y["ad"])
	return 1.06 if t != null and t["mal"] == m else 1.0

static func _imtiyaz_gunu() -> void:
	var K := Kampanya
	var d: Dictionary = durum()["imtiyaz"]
	for ad in d.keys():
		if K.gun() >= int(d[ad]["bitis"]):
			K.haber("Gün %d: %s şehrindeki %s imtiyazın sona erdi." % [K.gun(), ad, K.MALLAR[d[ad]["mal"]][0].to_lower()])
			d.erase(ad)
	# Tekel göze batar
	if K.gun() % 10 == 0:
		for ad in d:
			var y: Dictionary = K.yerlesim_bul(ad)
			var k: int = K.yer_krallik(y) if not y.is_empty() else -1
			if tekel_derecesi(d[ad]["mal"]) >= TEKEL_SEHIR and k >= 0 and k < 8 and k != K.oyuncu_krallik:
				K.iliski_degistir(k, -1)

static func gunluk() -> void:
	_talep_gunu()
	_ambargo_gunu()
	_imtiyaz_gunu()
	ornekle()

# ---------------------------------------------------------------- rotalar

## Buradan alınıp tanıdığın şehirlerde satılacak en iyi işler. Uzak fiyat son bilinen örnektir.
static func rotalar(y: Dictionary, en_cok := 5) -> Array:
	var K := Kampanya
	K.pazar_hazirla(y)
	var l: Array = []
	var mallar: Array = K.MALLAR.keys()
	if durum()["gecmis"].is_empty():  # yeni oyun ya da eski kayıt: ilk defter
		for z in K.yerlesimler:
			if z["tur"] == "sehir":
				K.pazar_hazirla(z)
		_ornek_al()
	for z in K.yerlesimler:
		if z["tur"] != "sehir" or z == y or not z.has("kesif_gunu") or K.oyuncuya_dusman(K.yer_krallik(z)) or pazar_engeli(z) != "":
			continue
		var d := K.sefer.mesafe(y["konum"], z["konum"])
		if not is_finite(d):
			continue
		var orn: Array = durum()["gecmis"].get(z["ad"], [])
		if orn.is_empty():
			continue
		for i in mallar.size():
			var m: String = mallar[i]
			if not K.alinabilir(y, m):
				continue
			var al: int = K.alis_fiyati(y, m)
			var son: float = orn[-1][i] / OLCEK * float(K.MALLAR[m][1])
			var kar := floori(son * K.satis_carpani()) - al
			if kar <= 0:
				continue
			l.append({"mal": m, "yer": z["ad"], "kar": kar, "al": al, "gun": maxi(1, ceili(d / 90.0)), "puan": float(kar) / int(K.MALLAR[m][2]) / (d + 40.0)})
	l.sort_custom(func(a, b): return a["puan"] > b["puan"])
	# Aynı mal listeyi doldurmasın: mal başına en iyi iki hedef
	var say := {}
	var s: Array = []
	for x in l:
		say[x["mal"]] = int(say.get(x["mal"], 0)) + 1
		if int(say[x["mal"]]) <= 2:
			s.append(x)
		if s.size() >= en_cok:
			break
	return s

## Kervanın hattı var ve açık mı
static func rota_acik(k: Dictionary) -> bool:
	var K := Kampanya
	var r = k.get("rota")
	if not (r is Array and r.size() == 2):
		return false
	for ad in r:
		var y: Dictionary = K.yerlesim_bul(ad)
		if y.is_empty() or K.oyuncuya_dusman(K.yer_krallik(y)) or pazar_engeli(y) != "":
			return false
	return true

## Uçlardan biri kapanınca kervan durmaz: açılana dek serbest çalışır, oyuncuya bir kez haber verilir.
static func rota_denetle(k: Dictionary) -> bool:
	var K := Kampanya
	if not k.get("rota") is Array:
		return false
	var acik := rota_acik(k)
	if not acik and not k.get("rota_kapali", false):
		k["rota_kapali"] = true
		K.haber("Gün %d: %s hattı kapandı, kervan şimdilik serbest çalışıyor." % [K.gun(), k["ad"]])
	elif acik and k.has("rota_kapali"):
		k.erase("rota_kapali")
	return acik

static func rota_ver(k: Dictionary, a: String, b: String) -> String:
	var K := Kampanya
	if a == b:
		return "İki ayrı şehir seç."
	var ya: Dictionary = K.yerlesim_bul(a)
	var yb: Dictionary = K.yerlesim_bul(b)
	if ya.is_empty() or yb.is_empty() or ya["tur"] != "sehir" or yb["tur"] != "sehir":
		return "Rota iki şehir arasında olur."
	if not K.sefer.hat_uygun(ya["konum"], yb["konum"]):
		return "Bu iki şehir kervan için çok uzak."
	k["rota"] = [a, b]
	k.erase("rota_kapali")
	return ""
