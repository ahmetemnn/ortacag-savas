extends RefCounted
## 0.53 köy yaşamı: güven, ekin, sürü, kuraklık, baskın, onarım ve nakliye.
## Veri köyün sözlüğünde y["koy"] altında tutulur; eski kayıtta yoksa ilk bakışta addan üretilir.
## Özgün kural "köyün hafızası": oyuncunun yardımı güveni artırır; güvenen köy ucuza asker ve erzak
## verir, daha çok gönüllü çıkarır, baskında omuz omuza dövüşür ve yaklaşan çeteyi haber verir.

const GUVEN_ILK := 30.0
const GUVEN_DOST := 60.0
const EKIN_GUN := 62.0          # ilkbaharda ekilen tarla yaz sonunda olgunlaşır
const HASAT_ESIK := 0.85        # oyuncu bu orandan sonra hasada yardım edebilir
const BASKIN_MENZIL := 10.0
const BASKIN_SANS := 0.22
const BASKIN_ARA := 8           # aynı köye iki baskın arasında en az gün
const KURAK_SANS := 28          # yüzde: bir bölgenin yazı kurak geçer
const ONARIM_ALTIN := 120
const ONARIM_KERESTE := 4
const KUYU_ALTIN := 150
const KOYUN_ALTIN := 65
const KOYUN_ERZAK := 14.0
const NAKLIYE_GUN := 12
const NAKLIYE_ADET := 8
const NAKLIYE_ARA := 15         # aynı köy bu kadar gün sonra yeni yük verir
const KURAK_KAYIP := 0.022      # kuyusuz her kurak gün hasattan kalıcı düşer

static func hazirla(y: Dictionary) -> Dictionary:
	if not y.get("koy") is Dictionary:
		var h := absi(hash("koy:" + String(y["ad"])))
		y["koy"] = {"guven": GUVEN_ILK, "ekin": 0.0, "suru": 8 + h % 13, "hasar": 0.0, "kuyu": -1, "baskin": -100, "hasat_yil": -1}
		# Yıl ortasında açılan köyün tarlası mevsime uygun olsun
		var g := (Kampanya.gun() - 1) % 120
		if g < 90:
			y["koy"]["ekin"] = clampf(g / EKIN_GUN, 0.0, 0.95)
	return y["koy"]

static func koy_mu(y: Dictionary) -> bool:
	return y.get("tur") == "koy"

static func guven(y: Dictionary) -> float:
	return float(hazirla(y)["guven"])

static func guven_ekle(y: Dictionary, n: float) -> void:
	var k := hazirla(y)
	k["guven"] = clampf(float(k["guven"]) + n, 0.0, 100.0)

static func guven_adi(g: float) -> String:
	if g < 15.0: return "Küskün"
	if g < 45.0: return "Mesafeli"
	if g < GUVEN_DOST: return "Sıcak"
	if g < 85.0: return "Dost"
	return "Bizden biri"

## Köyde fiyat çarpanı: ilk güvende 1, tam güvende 0,75, küskün köyde 1,1.
static func fiyat_carpani(y: Dictionary) -> float:
	if not koy_mu(y):
		return 1.0
	var g := guven(y)
	return 1.0 - 0.25 * (g - GUVEN_ILK) / (100.0 - GUVEN_ILK) if g >= GUVEN_ILK else 1.1 - 0.1 * g / GUVEN_ILK

static func ek_gonullu(y: Dictionary) -> int:
	return 3 if koy_mu(y) and guven(y) >= GUVEN_DOST else 0

## Bölgenin bu yılki kuraklığı: yaz ortasındaki 20 gün. Deterministik, kayda girmez.
static func kurak_mi(konum: Vector2, gun: int) -> bool:
	var g := (gun - 1) % 120
	if g < 34 or g >= 54:
		return false
	return absi(hash([(gun - 1) / 120, Kampanya.bolge(konum.x, konum.y), "kurak"])) % 100 < KURAK_SANS

static func yil() -> int:
	return (Kampanya.gun() - 1) / 120

static func mevsim_gunu(gun: int) -> int:
	return (gun - 1) % 120

static func gunluk() -> void:
	var K := Kampanya
	var ceteler := K.ordular.filter(func(o): return o["tur"] == "haydut" and not o.has("himaye_avi") and not o.has("ayaklanma") and not o.has("sabit") and not o.has("avci") and not o.has("gorev") and not o.has("kamp_koyu") and not o.get("taht", false) and K.toplam(o["birlik"]) > 0)
	var g := mevsim_gunu(K.gun())
	var bicen: Array = []
	for y in K.yerlesimler:
		if not koy_mu(y):
			continue
		var k := hazirla(y)
		var konum: Vector2 = y["konum"]
		var kurak := kurak_mi(konum, K.gun())
		if g >= 90 or int(k.get("hasat_yil", -1)) == yil():  # kış ya da bu yıl biçilmiş tarla
			k["ekin"] = 0.0
		else:
			var uretim := float(K.HavaProfili.durum(K.saat, K.biyom(konum.x, konum.y)).uretim)
			var hiz := uretim / EKIN_GUN * (1.0 - 0.6 * float(k["hasar"]) / 100.0)
			if kurak and not kuyu_var(y):
				hiz *= 0.3
				k["kayip"] = minf(0.5, float(k.get("kayip", 0.0)) + KURAK_KAYIP)
			k["ekin"] = minf(1.0, float(k["ekin"]) + hiz)
			# Olgun tarla biçilir; sonbahar sonunda yarım ekin de toplanır
			if float(k["ekin"]) >= 1.0 or (g == 89 and float(k["ekin"]) > 0.2):
				hasat(y, 1.0)
				if ilgili(y):
					bicen.append(y["ad"])
		if kurak and not kuyu_var(y):
			y["refah"] = maxf(114.0, K.refah(y) * 0.997)
		if float(k["hasar"]) > 0.0:
			y["refah"] = maxf(114.0, K.refah(y) * (1.0 - 0.003 * float(k["hasar"]) / 100.0))
			k["hasar"] = maxf(0.0, float(k["hasar"]) - 0.8)
		if g < 90 and int(k["suru"]) < suru_siniri(y) and randf() < 0.18:
			k["suru"] = int(k["suru"]) + 1
		# İlgilenilmeyen köyde güven yavaşça ilk düzeye döner
		k["guven"] = move_toward(float(k["guven"]), GUVEN_ILK, 0.08)
		_baskin_denetle(y, k, ceteler)
	if not bicen.is_empty():
		K.haber("Gün %d: Hasat kalktı: %s%s." % [K.gun(), ", ".join(bicen.slice(0, 3)), " ve %d köy daha" % (bicen.size() - 3) if bicen.size() > 3 else ""])
	_nakliye_gunu()

static func suru_siniri(y: Dictionary) -> int:
	return 6 + int(Kampanya.refah(y) / 22.0)

static func kuyu_var(y: Dictionary) -> bool:
	return int(hazirla(y).get("kuyu", -1)) == yil()

## Hasat: refah artar, köyün ürünü pazarına düşer. verim oyuncu yardımında 1,2.
static func hasat(y: Dictionary, verim: float) -> void:
	var K := Kampanya
	var k := hazirla(y)
	var oran := float(k["ekin"]) * (1.0 - float(k.get("kayip", 0.0))) * verim
	k["kayip"] = 0.0
	y["refah"] = minf(608.0, K.refah(y) * (1.0 + 0.07 * oran))
	K.pazar_hazirla(y)
	for m in y["uretim"]:
		y["stok"][m] = minf(60.0, K._stok(y, m) + 10.0 * oran)
	k["ekin"] = 0.0
	k["hasat_yil"] = yil()

## Haberi oyuncuyu ilgilendiren köy: kendi köyü, himayesi ya da dostu.
static func ilgili(y: Dictionary) -> bool:
	return y.get("sahip") == "Sen" or Kampanya.himayede(y) or guven(y) >= GUVEN_DOST

static func savunma(y: Dictionary) -> float:
	return Kampanya.milis(y) * 0.45 * (1.5 if guven(y) >= GUVEN_DOST else 1.0)

static func _baskin_denetle(y: Dictionary, k: Dictionary, ceteler: Array) -> void:
	var K := Kampanya
	var konum: Vector2 = y["konum"]
	for c in ceteler:
		if (c["konum"] as Vector2).distance_squared_to(konum) > BASKIN_MENZIL * BASKIN_MENZIL:
			continue
		# Oyuncunun güçlü ordusu köydeyse çete yaklaşamaz
		var o: Dictionary = K.oyuncu()
		if K.statu != "haydut" and (o["konum"] as Vector2).distance_to(konum) < 8.0 and K.guc(o) > K.guc(c) * 0.8:
			return
		# Aynı çete için bir kez uyar; himayeli yerde himaye uyarısı zaten var
		if ilgili(y) and not K.himayede(y) and int(k.get("uyari", -1)) != int(c["id"]):
			k["uyari"] = int(c["id"])
			K.haber("Gün %d: %s yakınında %d kişilik bir çete dolaşıyor, köylü tedirgin." % [K.gun(), y["ad"], K.toplam(c["birlik"])])
		if K.gun() - int(k["baskin"]) >= BASKIN_ARA and randf() < BASKIN_SANS:
			baskin(y, c)
		return

## Çete köye saldırır. Döner: köy dayandı mı.
static func baskin(y: Dictionary, c: Dictionary) -> bool:
	var K := Kampanya
	var k := hazirla(y)
	k["baskin"] = K.gun()
	var hucum: float = K.guc(c) * randf_range(0.8, 1.2)
	if savunma(y) >= hucum:
		for t in c["birlik"]:
			c["birlik"][t] = int(int(c["birlik"][t]) * 0.6)
		if K.toplam(c["birlik"]) <= 0:
			K.yenildi(c)
		if ilgili(y):
			K.haber("Gün %d: %s köylüleri baskını püskürttü!" % [K.gun(), y["ad"]])
		return true
	k["hasar"] = minf(100.0, float(k["hasar"]) + randf_range(20.0, 35.0))
	k["suru"] = int(int(k["suru"]) * 0.65)
	k["ekin"] = float(k["ekin"]) * 0.8
	y["refah"] = maxf(114.0, K.refah(y) * 0.95)
	if ilgili(y):
		K.haber("Gün %d: %s baskına uğradı. Evler yandı, sürünün bir kısmı götürüldü." % [K.gun(), y["ad"]])
	return false

## Oyuncu bir çeteyi yendi: yakındaki köyler unutmaz.
static func cete_yenildi(konum: Vector2) -> void:
	for y in Kampanya.yerlesimler:
		if koy_mu(y) and konum.distance_to(y["konum"]) < 18.0:
			guven_ekle(y, 6.0)

# ---------------------------------------------------------------- oyuncunun yardımları (boş dizge: oldu)

static func onar(y: Dictionary, keresteyle: bool) -> String:
	var K := Kampanya
	var k := hazirla(y)
	if float(k["hasar"]) <= 0.0:
		return "Onarılacak bir şey yok."
	if keresteyle:
		var yk: Dictionary = K.yuk(K.oyuncu())
		if int(yk.get("kereste", 0)) < ONARIM_KERESTE:
			return "Yükünde %d kereste yok." % ONARIM_KERESTE
		yk["kereste"] = int(yk["kereste"]) - ONARIM_KERESTE
		if int(yk["kereste"]) <= 0:
			yk.erase("kereste")
	else:
		if K.altin < ONARIM_ALTIN:
			return "Yeterli altının yok."
		K.altin -= ONARIM_ALTIN
	k["hasar"] = maxf(0.0, float(k["hasar"]) - 35.0)
	guven_ekle(y, 8.0)
	return ""

static func kuyu_kaz(y: Dictionary) -> String:
	var K := Kampanya
	if not kurak_mi(y["konum"], K.gun()):
		return "Şu an kuraklık yok."
	if kuyu_var(y):
		return "Bu yıl kuyu zaten açıldı."
	if K.altin < KUYU_ALTIN:
		return "Yeterli altının yok."
	K.altin -= KUYU_ALTIN
	hazirla(y)["kuyu"] = yil()
	guven_ekle(y, 12.0)
	return ""

static func hasat_engeli(y: Dictionary) -> String:
	var K := Kampanya
	if float(hazirla(y)["ekin"]) < HASAT_ESIK:
		return "Ekin henüz olgunlaşmadı."
	if K.toplam(K.oyuncu()["birlik"]) < 5:
		return "Hasada yetecek adamın yok (en az 5)."
	return ""

## Bir gün sürer: ordu tarlaya iner, verim artar.
static func hasada_yardim(y: Dictionary) -> String:
	if hasat_engeli(y) == "":
		Kampanya.Yoldas.oldu("merhamet", 0.5)
	var h := hasat_engeli(y)
	if h != "":
		return h
	hasat(y, 1.2)
	guven_ekle(y, 8.0)
	Kampanya.yiyecek += 12.0
	Kampanya.saat_ekle(24.0, 2.0)
	return ""

static func koyun_al(y: Dictionary) -> String:
	var K := Kampanya
	var k := hazirla(y)
	if int(k["suru"]) <= 4:
		return "Sürü çok küçük, çoban satmıyor."
	if K.altin < koyun_fiyati(y):
		return "Yeterli altının yok."
	K.altin -= koyun_fiyati(y)
	k["suru"] = int(k["suru"]) - 1
	K.yiyecek += KOYUN_ERZAK
	return ""

static func koyun_fiyati(y: Dictionary) -> int:
	return ceili(KOYUN_ALTIN * fiyat_carpani(y))

# ---------------------------------------------------------------- nakliye

static func nakliye_engeli(y: Dictionary) -> String:
	var K := Kampanya
	if K.statu == "haydut":
		return "Köylü malını bir haydutla yollamaz."
	if not K.gorev("nakliye").is_empty():
		return "Zaten bir nakliye işin var."
	if guven(y) < 15.0:
		return "Köylü malını sana emanet etmiyor."
	var kalan := int(hazirla(y).get("nakliye_gun", -100)) + NAKLIYE_ARA - K.gun()
	if kalan > 0:
		return "Ambar yeni boşaldı. %d gün sonra yeniden yük olur." % kalan
	K.pazar_hazirla(y)
	var m: String = y["uretim"][0]
	var o: Dictionary = K.oyuncu()
	if K.altin < depozito(y):
		return "Köy, yük için %d altın güvence istiyor." % depozito(y)
	if K.yuk_agirligi(o) + NAKLIYE_ADET * int(K.MALLAR[m][2]) > K.kapasite(o):
		return "Yükünde %d birim için yer yok." % (NAKLIYE_ADET * int(K.MALLAR[m][2]))
	if nakliye_hedefi(y).is_empty():
		return "Yakında gidilecek bir şehir yok."
	return ""

## Yükün değerinin yarısı güvence olarak alınır, teslimde geri verilir.
static func depozito(y: Dictionary) -> int:
	Kampanya.pazar_hazirla(y)
	return int(NAKLIYE_ADET * int(Kampanya.MALLAR[y["uretim"][0]][1]) * 0.5)

static func _yol_var(a: Vector2, b: Vector2) -> bool:
	var yol := Kampanya.yol_bul(a, b)
	return not yol.is_empty() and yol[yol.size() - 1].distance_to(b) < 8.0

## Düşman olmayan ve karadan ulaşılan en yakın şehir.
static func nakliye_hedefi(y: Dictionary) -> Dictionary:
	var sehirler: Array = Kampanya.yerlesimler.filter(func(z): return z["tur"] == "sehir" and not Kampanya.oyuncuya_dusman(Kampanya.yer_krallik(z)))
	var p: Vector2 = y["konum"]
	sehirler.sort_custom(func(a, b): return p.distance_squared_to(a["konum"]) < p.distance_squared_to(b["konum"]))
	for z in sehirler.slice(0, 6):
		if _yol_var(p, z["konum"]):
			return z
	return {}

static func nakliye_ucreti(y: Dictionary) -> int:
	var K := Kampanya
	K.pazar_hazirla(y)
	var z := nakliye_hedefi(y)
	var d: float = (z["konum"] as Vector2).distance_to(y["konum"]) if not z.is_empty() else 0.0
	return 50 + int(NAKLIYE_ADET * int(K.MALLAR[y["uretim"][0]][1]) * 0.08 + d * 1.6)

static func nakliye_al(y: Dictionary) -> String:
	var h := nakliye_engeli(y)
	if h != "":
		return h
	var K := Kampanya
	var m: String = y["uretim"][0]
	var z := nakliye_hedefi(y)
	var yk: Dictionary = K.yuk(K.oyuncu())
	yk[m] = int(yk.get(m, 0)) + NAKLIYE_ADET
	var ucret := nakliye_ucreti(y)
	var guvence := depozito(y)
	K.altin -= guvence
	hazirla(y)["nakliye_gun"] = K.gun()
	# Biten nakliyeler günlükte birikmesin
	K.gorevler = K.gorevler.filter(func(g): return g["tur"] != "nakliye" or g["durum"] == "aktif")
	K.gorevler.append({"tur": "nakliye", "ad": "%s yükü" % y["ad"], "durum": "aktif", "hedef": z["ad"], "koy": y["ad"],
		"mal": m, "adet": NAKLIYE_ADET, "ucret": ucret, "guvence": guvence, "bitis": K.gun() + NAKLIYE_GUN,
		"metin": "%s köyünün %d birim %s yükünü %d. güne kadar %s şehrine götür. Ücret %d altın; verdiğin %d altın güvence teslimde geri ödenir. Yükü satar ya da kaybedersen bedelini de ödersin." % [
			y["ad"], NAKLIYE_ADET, String(K.MALLAR[m][0]).to_lower(), K.gun() + NAKLIYE_GUN, z["ad"], ucret, guvence]})
	K.haber("Gün %d: %s köyünün yükünü %s şehrine götürüyorsun." % [K.gun(), y["ad"], z["ad"]])
	return ""

## Hedef şehirde teslim.
static func nakliye_teslim(sehir: Dictionary) -> String:
	var K := Kampanya
	var g: Dictionary = K.gorev("nakliye")
	if g.is_empty() or g["hedef"] != sehir["ad"]:
		return "Bu şehre teslim edilecek yük yok."
	var yk: Dictionary = K.yuk(K.oyuncu())
	if int(yk.get(g["mal"], 0)) < int(g["adet"]):
		return "Yük eksik: %d birim gerekiyor." % int(g["adet"])
	yk[g["mal"]] = int(yk[g["mal"]]) - int(g["adet"])
	if int(yk[g["mal"]]) <= 0:
		yk.erase(g["mal"])
	K.altin += int(g["ucret"]) + int(g.get("guvence", 0))
	g["durum"] = "tamam"
	g["sonuc"] = "Yük teslim edildi: +%d altın, köyün güveni arttı." % int(g["ucret"])
	var y: Dictionary = K.yerlesim_bul(g["koy"])
	if not y.is_empty():
		guven_ekle(y, 10.0)
		y["refah"] = minf(608.0, K.refah(y) * 1.02)
	K.haber("Gün %d: %s teslim edildi, %d altın kazandın." % [K.gun(), g["ad"], int(g["ucret"])])
	return ""

static func _nakliye_gunu() -> void:
	var K := Kampanya
	var g: Dictionary = K.gorev("nakliye")
	if g.is_empty() or K.gun() <= int(g["bitis"]):
		return
	g["durum"] = "basarisiz"
	g["sonuc"] = "Yük yerine ulaşmadı. Köy sana küstü."
	# Köyün malı köye döner; satıldıysa eldeki kadarı
	var yk: Dictionary = K.yuk(K.oyuncu())
	var eksik := maxi(0, int(g["adet"]) - int(yk.get(g["mal"], 0)))
	yk[g["mal"]] = maxi(0, int(yk.get(g["mal"], 0)) - int(g["adet"]))
	# Satılan yükün bedeli tazmin edilir; nakliye bedava mal kapısı olmasın
	var tazmin := mini(K.altin, int(eksik * int(K.MALLAR[g["mal"]][1])))  # güvence de yanar
	K.altin -= tazmin
	if eksik == 0:
		K.altin += int(g.get("guvence", 0))
	if int(yk[g["mal"]]) <= 0:
		yk.erase(g["mal"])
	K.un = maxi(0, K.un - 3)
	var y: Dictionary = K.yerlesim_bul(g["koy"])
	if not y.is_empty():
		guven_ekle(y, -20.0)
	K.haber("Gün %d: %s zamanında teslim edilmedi. Köy sana küstü (-3 ün%s)." % [K.gun(), g["ad"], ", -%d altın tazminat" % tazmin if tazmin > 0 else ""])

## Yerleşim penceresinin durum satırı.
static func ozet(y: Dictionary) -> String:
	var k := hazirla(y)
	var s := "Güven %d (%s) · Ekin %%%d · Sürü %d" % [int(k["guven"]), guven_adi(float(k["guven"])), int(float(k["ekin"]) * 100.0), int(k["suru"])]
	if float(k["hasar"]) >= 1.0:
		s += " · Hasar %%%d" % int(k["hasar"])
	if kurak_mi(y["konum"], Kampanya.gun()):
		s += " · Kuraklık" + (" (kuyu açık)" if kuyu_var(y) else "")
	return s
