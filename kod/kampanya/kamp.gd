extends RefCounted
## 0.84 ordu kampı: talim, yaralı ziyareti, ateş başı, günün buyruğu ve konsey.
## Kampanya.kamp: {iş: son yapıldığı gün, "buyruk": kimlik, "buyruk_saat": saat}. Her iş günde bir kez yapılır.
const TALIM_SAAT := 4.0
const TALIM_YORGUN := 14.0
const KENDIN_SAAT := 2.0
const BUYRUK_SURE := 24.0
const BUYRUKLAR := {
	"nobet": ["Çift nöbet", "Bir gün boyunca görüşün %15 artar."],
	"yuruyus": ["Zorlu yürüyüş", "Bir gün boyunca ordu %8 hızlı yürür, ama daha çabuk yorulur."],
	"silahbasi": ["Silah başı", "Bir gün içindeki savaşlara ordun daha yüksek moralle girer, otomatik çözümde %4 güçlü sayılır."],
}
const HIKAYELER := [
	"Yaşlı bir mızrakçı, ilk savaşında korkudan miğferini ters taktığını anlattı. Ateşin çevresi kahkahadan yıkıldı.",
	"Genç bir okçu annesine mektup yazdırdı. Yazan asker de kendi annesine bir satır ekledi.",
	"İki asker aynı kıza âşık olduklarını bu gece öğrendi. Kız ikisini de unutmuş olabilir diye uzlaştılar.",
	"Birisi eski bir türküye başladı. Üçüncü kıtayı kimse bilmiyordu, herkes kendi köyününkini söyledi.",
	"Aşçı çorbanın sırrını soranlara yine aynı yanıtı verdi: \"Açlık.\"",
	"Bir gazi, kaybettiği arkadaşlarının adlarını tek tek saydı. Ateşe kimse odun atmadı, sönmesin diye herkes üfledi.",
	"Askerler zar yerine düğmeyle oynadı. Sabah üç kişinin ceketi açıktı.",
	"Bir çırak yıldızlara bakıp yol tarif etti. Yanlıştı ama öyle güzel anlattı ki kimse düzeltmedi.",
]

static func durum() -> Dictionary:
	return Kampanya.kamp

static func dogrula(v) -> Dictionary:
	var d := {}
	if not v is Dictionary:
		return d
	for a in ["talim", "kendin", "ziyaret", "ates", "yol_isi"]:
		if v.get(a) is int:
			d[a] = clampi(v[a], 0, Kampanya.gun())
	if BUYRUKLAR.has(v.get("buyruk")) and v.get("buyruk_saat") is float and is_finite(v["buyruk_saat"]):
		d["buyruk"] = v["buyruk"]
		d["buyruk_saat"] = clampf(v["buyruk_saat"], 0.0, Kampanya.saat)
	return d

static func engel() -> String:
	var K := Kampanya
	if K.Kesif.hal() != "kamp":
		return "Önce kamp kur."
	if not K.bekleyen_savas.is_empty() or not K.savunma.is_empty():
		return "Şimdi kampta dolaşmanın sırası değil."
	return "Düşman yakında, herkes silah başında." if dusman_yakin() else ""

const TEHLIKE := 14.0

## Kampta ordular yürümediği için kovalanan ordu buraya sığınamaz. Yalnız görülen düşman sayılır.
static func dusman_yakin() -> bool:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var yakin: Array = K.ordular.filter(func(x): return x["tur"] != "oyuncu" and (x["konum"] as Vector2).distance_to(o["konum"]) < TEHLIKE and x.get("durum", "") != "yenik" and not x.get("esir", false) and not x.has("sabit") and not x.has("gizli_kamp") and not x.has("kamp_koyu") and K.dusman_mi(o, x))
	if yakin.is_empty():
		return false
	var gor: Dictionary = K.Kesif.gorunen_ordular()
	return yakin.any(func(x): return gor.has(x["id"]))

static func yapildi(ne: String) -> bool:
	return int(durum().get(ne, 0)) == Kampanya.gun()

static func gece() -> bool:
	var s := fmod(Kampanya.saat, 24.0)
	return s >= 18.0 or s < 5.0

# ---------------------------------------------------------------- talim

static func talim_engeli() -> String:
	var K := Kampanya
	if yapildi("talim"):
		return "Bugünkü talim bitti."
	if K.toplam(K.oyuncu()["birlik"]) < 3:
		return "Talim için en az 3 asker gerek."
	if float(K.Ikmal.durum()["yorgun"]) > 60.0:
		return "Askerler ayakta duramıyor, önce dinlensinler."
	return ""

## Bir küçük çete savaşının dörtte biri kadar tecrübe; ün ve ganimet yok.
static func talim() -> String:
	var h := talim_engeli()
	if h != "":
		return h
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var top := maxi(1, K.toplam(o["birlik"]))
	var kazanc := (4.0 + 0.05 * top) * (1.0 + K.perk("tecrube") + K.ozellik_al("zeka") * 0.03) * (1.25 if not K.Yoldas.gorevde("kaptan").is_empty() else 1.0)
	if o.has("tecrube"):
		for t in o["tecrube"]:
			if int(o["birlik"][t]) > 0:
				o["tecrube"][t] = float(o["tecrube"][t]) + kazanc * float(o["birlik"][t]) / top
	K.yetenek_kazan("liderlik", 4.0)
	gecir(TALIM_SAAT)
	durum()["talim"] = K.gun()  # gece yarısını aşan talim yeni günün hakkıdır
	K.Ikmal.durum()["yorgun"] = minf(100.0, float(K.Ikmal.durum()["yorgun"]) + TALIM_YORGUN)
	return ""

static func kendin_engeli() -> String:
	if yapildi("kendin"):
		return "Kolun bugünlük yeter diyor."
	if Kampanya.can_yuzde < 40.0:
		return "Yaran açılır, önce iyileş."
	return ""

static func kendin(silah: String) -> String:
	var h := kendin_engeli()
	if h != "":
		return h
	var K := Kampanya
	K.yetenek_kazan(K.SILAH_YETENEGI.get(silah, "tek_el"), 7.0)
	K.yetenek_kazan("savunma", 3.0)
	K.can_yuzde = maxf(5.0, K.can_yuzde - 4.0)
	gecir(KENDIN_SAAT)
	durum()["kendin"] = K.gun()
	return ""

## Kampta geçen süre: kuşatma hazırlığı da saat saat ilerler. dinlenme: saatte azalan yorgunluk.
static func gecir(saat: float, dinlenme := 0.0) -> void:
	var K := Kampanya
	var kalan := saat
	while kalan > 0.001:
		var dt := minf(1.0, kalan)
		kalan -= dt
		K.saat_ekle(dt, 0.0)
		if K.Kusatma.etkin():
			K.Kusatma.ilerle(dt)
	if dinlenme > 0.0:
		K.Ikmal.dinlen(saat, dinlenme)
		K.Kesif.dinlen(saat)

## Gece yarısı günü böler, geceyi bölmez.
static func gece_no() -> int:
	return maxi(0, floori((Kampanya.saat - 5.0) / 24.0) + 1)

# ---------------------------------------------------------------- yaralılar

static func ziyaret_engeli(otlu: bool) -> String:
	var K := Kampanya
	if K.Sifa.yatan() == 0:
		return "Yatan yaralın yok."
	if yapildi("ziyaret"):
		return "Bugün yanlarındaydın, uyusunlar."
	if otlu and K.Ikmal.serbest(K.oyuncu(), "ot") <= 0:
		return "Yükünde şifalı ot yok."
	return ""

static func ziyaret(otlu: bool) -> String:
	var h := ziyaret_engeli(otlu)
	if h != "":
		return h
	var K := Kampanya
	durum()["ziyaret"] = K.gun()
	if otlu:
		var yk: Dictionary = K.yuk(K.oyuncu())
		yk["ot"] = int(yk["ot"]) - 1
		if int(yk["ot"]) <= 0:
			yk.erase("ot")
	for a in K.Sifa.durum()["yarali"]:
		if float(a[5]) > 0.0:
			a[5] = maxf(0.1, float(a[5]) - (2.0 if otlu else 0.6))  # safa dönüş günlük bakımda olur
	K.yetenek_kazan("hekimlik", 5.0)
	K.moral = minf(100.0, K.moral + K.Ikmal.moral_payi(2.0, K.moral))
	K.Yoldas.oldu("merhamet", 0.3)
	return ""

# ---------------------------------------------------------------- ateş başı

static func ates_engeli() -> String:
	if not gece():
		return "Ateş gün batınca yakılır."
	return "Bu gece ateşin başındaydın." if int(durum().get("ates", -1)) == gece_no() else ""

## Döner: [hata, hikâye]. İçki varsa bir yükü paylaşılır.
static func ates(ickili: bool) -> Array:
	var K := Kampanya
	var h := ates_engeli()
	if h != "":
		return [h, ""]
	var pay := 3.0
	if ickili:
		var icki := icki_var()
		if icki == "":
			return ["Yükünde bira ya da şarap yok.", ""]
		var yk: Dictionary = K.yuk(K.oyuncu())
		yk[icki] = int(yk[icki]) - 1
		if int(yk[icki]) <= 0:
			yk.erase(icki)
		pay = 7.0
	durum()["ates"] = gece_no()
	K.moral = minf(100.0, K.moral + K.Ikmal.moral_payi(pay, K.moral))
	return ["", HIKAYELER[absi(hash([gece_no(), "ates"])) % HIKAYELER.size()]]

## Nakliye emaneti içilmez.
static func icki_var() -> String:
	for m in ["bira", "sarap"]:
		if Kampanya.Ikmal.serbest(Kampanya.oyuncu(), m) > 0:
			return m
	return ""

# ---------------------------------------------------------------- buyruk

static func buyruk() -> String:
	var d := durum()
	return d["buyruk"] if d.has("buyruk") and Kampanya.saat - float(d["buyruk_saat"]) < BUYRUK_SURE else ""

static func buyruk_ver(b: String) -> String:
	if not BUYRUKLAR.has(b):
		return "Böyle bir buyruk yok."
	if buyruk() != "":
		return "Bugünün buyruğu verildi: %s." % BUYRUKLAR[buyruk()][0]
	durum()["buyruk"] = b
	durum()["buyruk_saat"] = float(Kampanya.saat)
	return ""

static func carpan(ne: String) -> float:
	var b := buyruk()
	match ne:
		"gorus": return 1.15 if b == "nobet" else 1.0
		"hiz": return 1.08 if b == "yuruyus" else 1.0
		"yorgun": return 1.4 if b == "yuruyus" else 1.0
		"guc": return 1.04 if b == "silahbasi" else 1.0
	return 1.0

static func savas_morali() -> float:
	return minf(100.0, Kampanya.moral + (8.0 if buyruk() == "silahbasi" else 0.0))

# ---------------------------------------------------------------- konsey

## Danışmanların o anki gerçek duruma dayanan sözleri: [[konuşan, söz], ...]. Görevli yoldaş varsa o konuşur.
static func konsey() -> Array:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var l: Array = []
	var kim := func(g: String, yoksa: String) -> String:
		var x: Dictionary = K.Yoldas.gorevde(g)
		return x["ad"] if not x.is_empty() else yoksa
	# Azık
	var gun: int = K.Ikmal.toplam_gun(o)
	l.append([kim.call("levazim", "Aşçıbaşı"), "Azık %d gün yeter. %s" % [gun, "Bugün köy bulmazsak yarın kemer sıkarız." if gun < 3 else ("Yakında bir pazar iyi olur." if gun < 7 else "Kazanlar dolu.")]])
	# En yakın düşman (yalnız görülen)
	var gor: Dictionary = K.Kesif.gorunen_ordular()
	var en := {}
	var ed := INF
	for x in K.ordular:
		if x["tur"] != "oyuncu" and gor.has(x["id"]) and x.get("durum", "") != "yenik" and not x.get("esir", false) and K.dusman_mi(o, x):
			var d: float = (x["konum"] as Vector2).distance_to(o["konum"])
			if d < ed:
				ed = d
				en = x
	if en.is_empty():
		l.append([kim.call("izci", "Nöbetçi"), "Görüş alanımızda düşman yok. Bu, orada olmadığı anlamına gelmez."])
	else:
		var oran: float = K.guc(o) / maxf(0.1, K.guc(en))
		l.append([kim.call("izci", "Nöbetçi"), "%s yönünde %s, %d kişi. %s" % [String(K.Kesif.yon_adi(en["konum"] - o["konum"])).capitalize(), en["ad"], K.toplam(en["birlik"]), "Rahat yeneriz." if oran > 1.6 else ("Başa baş gideriz." if oran > 0.8 else "Bize ağır gelir, uzak duralım.")]])
	# Yorgunluk ve yaralı
	var yat: int = K.Sifa.yatan()
	l.append([kim.call("hekim", "Sargıcı"), ("%d yaralı yatıyor. %s" % [yat, "Bakımları iyi." if K.Sifa.bakim() > 0 else "Sargı yok, ölenler olacak."] if yat > 0 else "Çadırım boş, şükür.") + " Ordu %s." % String(K.Ikmal.yorgunluk_adi()).to_lower()])
	# Para
	var net: int = K.gunluk_gelir() - K.gunluk_maas()
	l.append([kim.call("hazinedar", "Kâtip"), "Günde %d altın gelir, %d altın maaş. %s" % [K.gunluk_gelir(), K.gunluk_maas(), "Kese büyüyor." if net >= 0 else "Bu gidişle kese %d gün dayanır." % int(K.altin / maxf(1.0, -net))]])
	return l
