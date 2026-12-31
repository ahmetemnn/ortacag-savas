extends RefCounted
## 0.54 keşif: sis, görüş, gözcü, iz, kamp ve pusu, 60 kalıntı, 27 gizli haydut kampı (sınırdaki 3 ile 30) ve yol olayları.
## Yerler araziden deterministik üretilir ve kayda girmez; kayda yalnız Kampanya.kesif sözlüğündeki durum yazılır.
## Özgün kural "kaynağı kurut": gezgin çeteler yaşayan kamplardan çıkar. Kamp yıktıkça yollar boşalır,
## yıkılan kamp KAMP_DONUS gün sonra yeniden kurulur.

const Olaylar := preload("res://kod/kampanya/yol_olaylari.gd")

const HUCRE := 8.0
const GORUS := 34.0
const GOZCU_MENZIL := 75.0
const GOZCU_SURE := 6.0
const GOZCU_ARA := 18.0
const GOZCU_ALTIN := 15
const NOKTA_SAYISI := 60
const KAMP_SAYISI := 27
const KAMP_DONUS := 45
const OLAY_ARA := 30.0          # iki yol olayı arasında en az saat
const OLAY_SANS := 0.035        # yürürken saat başına
const KAMP_OLAY_SANS := 0.1  # kampta gece boyu en az bir şans olsun
const KERVAN_ARA := 110.0
const KERVAN_SANS := 0.02
const IZ_OMUR := 30.0
const IZ_AZAMI := 160

## tür -> [ad, simge, uygun biyomlar (boş: her yer)]
const TURLER := {
	"harabe": ["Yıkık manastır", "kale", []],
	"hoyuk": ["Eski höyük", "harita", ["ova", "bozkir", "col"]],
	"magara": ["Karanlık mağara", "kapi", ["dag", "kar", "volkan"]],
	"maden": ["Terk edilmiş ocak", "demir", ["dag", "volkan", "kar"]],
	"kule": ["Yıkık gözetleme kulesi", "hedef", []],
	"gemi": ["Karaya vurmuş gemi", "balik", ["kiyi"]],
	"koru": ["Kadim koru", "kereste", ["orman"]],
	"savas_alani": ["Unutulmuş savaş alanı", "kilic", ["ova", "bozkir", "orman"]],
	"kervansaray": ["Boş kervansaray", "kervan", ["col", "bozkir", "ova"]],
}
const SIFATLAR := ["Kuzgun", "Ak", "Kızıl", "Sessiz", "Yitik", "Kör", "Demir", "Rüzgâr", "Gölge", "Taş", "Kurt", "Ay", "Tuz", "Ozan", "Kül", "Buz", "Altın", "Yosun", "Geyik", "Fırtına"]

static var _noktalar: Array = []
static var _kamplar: Array = []
static var _yer_imza := 0
## [konum, yön, saat, kişi, atlı mı, ordu no]; kayda girmez
static var izler: Array = []
static var _iz_haber := {}

# ---------------------------------------------------------------- durum

static func durum() -> Dictionary:
	var K := Kampanya
	if K.kesif.is_empty():
		K.kesif = {"sis": PackedByteArray(), "nokta": {}, "kamp": {}, "gozcu": -1000.0, "hal": "", "olay_saat": K.saat, "kervan_saat": K.saat, "gorulen": {}, "bayrak": {}}
		izler = []
		_iz_haber = {}
		# Eski kayıt ya da yeni oyun: bilinen yerleşimlerin çevresi açık başlar
		for y in K.yerlesimler:
			if y.has("kesif_gunu") or y.get("sahip") == "Sen":
				_ac(y["konum"], GORUS)
	return K.kesif

static func izgara() -> Vector2i:
	return Vector2i(ceili(Kampanya.YARI.x * 2.0 / HUCRE), ceili(Kampanya.YARI.y * 2.0 / HUCRE))

static func _sis() -> PackedByteArray:
	var d: Dictionary = Kampanya.kesif
	var b := izgara()
	if not d.get("sis") is PackedByteArray or (d["sis"] as PackedByteArray).size() != b.x * b.y:
		var s := PackedByteArray()
		s.resize(b.x * b.y)
		d["sis"] = s
	return d["sis"]

## Çevreyi haritaya işler; yeni hücre açıldıysa true.
static func _ac(p: Vector2, r: float) -> bool:
	var s := _sis()
	var b := izgara()
	var yeni := false
	var c := (p + Kampanya.YARI) / HUCRE
	var n := ceili(r / HUCRE)
	for j in range(maxi(0, int(c.y) - n), mini(b.y, int(c.y) + n + 1)):
		for i in range(maxi(0, int(c.x) - n), mini(b.x, int(c.x) + n + 1)):
			if s[j * b.x + i] == 0 and Vector2(i + 0.5, j + 0.5).distance_to(c) * HUCRE <= r:
				s[j * b.x + i] = 1
				yeni = true
	if yeni:
		Kampanya.kesif["sis"] = s
	return yeni

static func biliniyor(p: Vector2) -> bool:
	durum()
	var b := izgara()
	var c := Vector2i((p + Kampanya.YARI) / HUCRE)
	if c.x < 0 or c.y < 0 or c.x >= b.x or c.y >= b.y:
		return false
	return _sis()[c.y * b.x + c.x] != 0

static func acik_oran() -> float:
	durum()
	var s := _sis()
	return float(s.count(1)) / maxf(1.0, s.size())

static func gorus() -> float:
	var K := Kampanya
	var p: Vector2 = K.oyuncu()["konum"]
	var h := float(K.HavaProfili.durum(K.saat, K.biyom(p.x, p.y)).gorus)
	return GORUS * lerpf(0.75, 1.0, h) * (1.0 + K.Yoldas.etki("izci") / 100.0) * K.Beceri.gorus() * K.Kamp.carpan("gorus")

## Oyuncu yürüdükçe: sis açılır, görüşe giren kalıntı ve kamplar bulunur. Bulunanların adlarını döndürür.
static func guncelle() -> Array:
	var K := Kampanya
	var d := durum()
	var p: Vector2 = K.oyuncu()["konum"]
	_ac(p, gorus())
	if gozcu_kalan() > 0.0:
		_ac(d["gozcu_yer"], GOZCU_MENZIL)
	var bulunan: Array = []
	var r := gorus()
	for n in noktalar():
		if not d["nokta"].has(n["no"]) and _goz_onunde(n["konum"], 0.75, r):
			d["nokta"][n["no"]] = {"gun": K.gun()}
			bulunan.append(n["ad"])
			K.haber("Gün %d: Bir kalıntı bulundu: %s." % [K.gun(), n["ad"]])
	for k in kamplar():
		var kd: Dictionary = d["kamp"].get(k["no"], {})
		if not kd.has("bulundu") and kamp_yasiyor(k["no"]) and _goz_onunde(k["konum"], 0.6, r):
			kd["bulundu"] = K.gun()
			d["kamp"][k["no"]] = kd
			bulunan.append("Haydut kampı")
			K.haber("Gün %d: Gizli bir haydut kampı bulundu." % K.gun())
	if not bulunan.is_empty():
		K.Yoldas.oldu("kesif", minf(1.0, 0.4 * bulunan.size()))
		K.yetenek_kazan("izcilik", 8.0 * bulunan.size())
	return bulunan

static func _goz_onunde(p: Vector2, oran: float, r: float) -> bool:
	if p.distance_to(Kampanya.oyuncu()["konum"]) < r * oran:
		return true
	return gozcu_kalan() > 0.0 and p.distance_to(Kampanya.kesif["gozcu_yer"]) < GOZCU_MENZIL * oran

## Şu an görülen ordular: oyuncunun ve gözcünün menzili, kendi toprakları, dostları ve onarılan kuleler.
static func gorunen_ordular() -> Dictionary:
	var K := Kampanya
	var d := durum()
	var gozler: Array = [[K.oyuncu()["konum"], gorus()]]
	if gozcu_kalan() > 0.0:
		gozler.append([d["gozcu_yer"], GOZCU_MENZIL])
	for y in K.yerlesimler:
		if y.get("sahip") == "Sen" or K.himayede(y):
			gozler.append([y["konum"], 24.0])
		elif y["tur"] == "koy" and y.get("koy") is Dictionary and float(y["koy"].get("guven", 0.0)) >= 60.0:
			gozler.append([y["konum"], 18.0])
	for n in noktalar():
		if n["tur"] == "kule" and d["nokta"].get(n["no"], {}).get("secim", -1) == 0:
			gozler.append([n["konum"], 45.0])
	for o in K.ordular:
		if o["tur"] == "kervan" or (o["tur"] == "lord" and o["krallik"] == K.OYUNCU_K):
			gozler.append([o["konum"], 20.0])
	var sonuc := {}
	for o in K.ordular:
		var p: Vector2 = o["konum"]
		if o["tur"] in ["oyuncu", "kervan"] or o.has("himaye_avi") or o.has("ayaklanma") or o.has("sabit") or o.has("avci") or o.has("kamp_koyu") or o.get("taht", false):  # yeri sana bildirilenler
			sonuc[o["id"]] = true
			continue
		if o["tur"] == "lord" and K.Casusluk.raporlu(o["krallik"]):  # casusun haberi
			sonuc[o["id"]] = true
			continue
		for g in gozler:
			if p.distance_squared_to(g[0]) < g[1] * g[1]:
				sonuc[o["id"]] = true
				break
	return sonuc

# ---------------------------------------------------------------- gözcü, kamp, pusu

static func gozcu_kalan() -> float:
	return maxf(0.0, float(durum().get("gozcu", -1000.0)) + GOZCU_SURE - Kampanya.saat)

static func gozcu_engeli() -> String:
	var K := Kampanya
	var kalan := float(durum().get("gozcu", -1000.0)) + GOZCU_ARA - K.saat
	if kalan > 0.0:
		return "Gözcülerin dinleniyor (%d saat)." % ceili(kalan)
	if K.toplam(K.oyuncu()["birlik"]) < 3:
		return "Gözcü çıkaracak adamın yok."
	if K.altin < GOZCU_ALTIN:
		return "Gözcüler için %d altın gerekli." % GOZCU_ALTIN
	return ""

static func gozcu_yolla() -> String:
	var h := gozcu_engeli()
	if h != "":
		return h
	var K := Kampanya
	K.altin -= GOZCU_ALTIN
	K.kesif["gozcu"] = K.saat
	K.kesif["gozcu_yer"] = K.oyuncu()["konum"]
	return ""

static func hal() -> String:
	return String(durum().get("hal", ""))

static func pusuda() -> bool:
	return hal() == "pusu"

## Yerleşik kamp pusuya düşmez; yalnız yoldaki ordular düşer.
static func pusuya_dustu(d: Dictionary) -> bool:
	return pusuda() and (d.has("baskin") or not (d.has("gizli_kamp") or d.has("sabit") or d.has("kamp_koyu") or d.has("himaye_avi") or d.has("ayaklanma") or d.get("taht", false)))

static func pusu_engeli() -> String:
	var K := Kampanya
	var p: Vector2 = K.oyuncu()["konum"]
	if K.biyom(p.x, p.y) in ["orman", "dag", "kar", "volkan"] or K.nehir_uzakligi(p) < 6.0:
		return ""
	return "Pusu için orman, dağ ya da nehir geçidi gerekir."

## hal: "" (dur), "kamp", "pusu"
static func hal_sec(yeni: String) -> String:
	if yeni == "pusu":
		var h := pusu_engeli()
		if h != "":
			return h
	durum()["hal"] = yeni
	return ""

## Kampta dinlenme: yara ve moral toparlanır.
static func dinlen(saat: float) -> void:
	var K := Kampanya
	if hal() != "kamp":
		return
	K.can_yuzde = minf(100.0, K.can_yuzde + saat * 0.9)
	if K.yiyecek > 0.0 and K.moral < 80.0:
		K.moral = minf(80.0, K.moral + saat * 0.2)

# ---------------------------------------------------------------- izler

## Saatte bir: oyuncuya 100 birimden yakın çete ve düşman orduları iz bırakır.
static func iz_birak() -> void:
	var K := Kampanya
	izler = izler.filter(func(i): return K.saat - float(i[2]) < IZ_OMUR and K.saat >= float(i[2]))
	var p: Vector2 = K.oyuncu()["konum"]
	for o in K.ordular:
		if o["tur"] == "oyuncu" or o["yol"].is_empty() or o.get("durum", "") == "yenik" or not K.dusman_mi(K.oyuncu(), o):
			continue
		var q: Vector2 = o["konum"]
		if q.distance_to(p) > 100.0:
			continue
		var b: Dictionary = o["birlik"]
		izler.append([q, (o["yol"][0] as Vector2 - q).normalized(), K.saat, K.toplam(b), int(b["suvari"]) + int(b["atli_okcu"]) > K.toplam(b) / 2, o["id"]])
	if izler.size() > IZ_AZAMI:
		izler = izler.slice(izler.size() - IZ_AZAMI)

## Yakındaki taze izi okur. Aynı ordunun izi 12 saatte bir haber verilir.
static func iz_oku() -> String:
	var K := Kampanya
	var p: Vector2 = K.oyuncu()["konum"]
	for i in range(izler.size() - 1, -1, -1):
		var z: Array = izler[i]
		if (z[0] as Vector2).distance_to(p) > 5.0 or K.saat - float(_iz_haber.get(z[5], -100.0)) < 12.0:
			continue
		_iz_haber[z[5]] = K.saat
		var yas := K.saat - float(z[2])
		return "İz: yaklaşık %d %s, %s yönüne, %s." % [maxi(5, roundi(int(z[3]) / 5.0) * 5), "atlı" if z[4] else "kişi", yon_adi(z[1]), "henüz taze" if yas < 4.0 else ("%d saatlik" % int(yas))]
	return ""

static func yon_adi(v: Vector2) -> String:
	return ["doğu", "güneydoğu", "güney", "güneybatı", "batı", "kuzeybatı", "kuzey", "kuzeydoğu"][posmod(roundi(v.angle() / (PI / 4)), 8)]

# ---------------------------------------------------------------- yerler

static func _hazirla() -> void:
	var K := Kampanya
	var imza := hash([K.olcek, K.yerlesimler.size(), K.yerlesimler[0]["ad"] if not K.yerlesimler.is_empty() else ""])
	if imza == _yer_imza and not _noktalar.is_empty():
		return
	_yer_imza = imza
	_noktalar = []
	_kamplar = []
	var r := RandomNumberGenerator.new()
	r.seed = 5400
	var dolu: Array[Vector2] = []
	for y in K.yerlesimler:
		dolu.append(y["konum"])
	# Kamplar önce: yerleşimlerden uzak kuytular
	for aralik in [20.0, 15.0, 11.0]:
		for i in 1500:
			if _kamplar.size() >= KAMP_SAYISI:
				break
			var p := Vector2(r.randf_range(10 - K.YARI.x, K.YARI.x - 10), r.randf_range(10 - K.YARI.y, K.YARI.y - 10))
			if not _kara(p) or dolu.any(func(q): return q.distance_to(p) < aralik * 0.75) or _kamplar.any(func(k): return k["konum"].distance_to(p) < aralik):
				continue
			_kamplar.append({"no": _kamplar.size(), "konum": p, "guc": r.randi_range(12, 26)})
	for k in _kamplar:
		dolu.append(k["konum"])
	# Her türden eşit sayıda; biyomu dar olanlar önce yer seçer
	var adlar := {}
	var turler: Array = TURLER.keys()
	turler.sort_custom(func(x, z): return (TURLER[x][2].size() if not TURLER[x][2].is_empty() else 99) < (TURLER[z][2].size() if not TURLER[z][2].is_empty() else 99))
	for t in turler.size():
		var tur: String = turler[t]
		var kota := ceili(float(NOKTA_SAYISI - _noktalar.size()) / (turler.size() - t))
		for aralik in [11.0, 8.0, 6.0]:
			for i in 1500:
				if kota <= 0:
					break
				var p := Vector2(r.randf_range(5 - K.YARI.x, K.YARI.x - 5), r.randf_range(5 - K.YARI.y, K.YARI.y - 5))
				if not TURLER[tur][2].is_empty() and not K.biyom(p.x, p.y) in TURLER[tur][2]:
					continue
				if not _kara(p) or dolu.any(func(q): return q.distance_to(p) < aralik):
					continue
				var ad := ""
				for j in 12:
					ad = "%s · %s" % [SIFATLAR[r.randi() % SIFATLAR.size()], TURLER[tur][0]]
					if not adlar.has(ad):
						break
				adlar[ad] = true
				_noktalar.append({"no": _noktalar.size(), "tur": tur, "konum": p, "ad": ad})
				dolu.append(p)
				kota -= 1

static func _kara(p: Vector2) -> bool:
	var h := Kampanya.yukseklik(p.x, p.y)
	return h > 0.5 and h < 8.0 and Kampanya.gecilir_mi(p) and Kampanya.bagli_mi(p)

static func noktalar() -> Array:
	_hazirla()
	return _noktalar

static func kamplar() -> Array:
	_hazirla()
	return _kamplar

static func bilinen_noktalar() -> Array:
	var d := durum()
	return noktalar().filter(func(n): return d["nokta"].has(n["no"]))

static func bilinen_kamplar() -> Array:
	var d := durum()
	return kamplar().filter(func(k): return kamp_yasiyor(k["no"]) and d["kamp"].get(k["no"], {}).has("bulundu"))

# ---------------------------------------------------------------- haydut kampları

static func kamp_yasiyor(no: int) -> bool:
	var y := int(durum()["kamp"].get(no, {}).get("yikildi", -1))
	return y < 0 or Kampanya.gun() - y >= KAMP_DONUS

static func yasayan_kamplar() -> Array:
	return kamplar().filter(func(k): return kamp_yasiyor(k["no"]))

## Haritada dolaşması beklenen çete sayısı: kamplar azaldıkça 10'dan 2'ye iner.
static func cete_hedefi() -> int:
	return 2 + roundi(8.0 * yasayan_kamplar().size() / maxf(1.0, kamplar().size()))

static func cikis_noktasi() -> Vector2:
	var l := yasayan_kamplar()
	return l[randi() % l.size()]["konum"] + Vector2(randf_range(-3, 3), randf_range(-3, 3)) if not l.is_empty() else Vector2.INF

static func kamp_mevcudu(k: Dictionary) -> int:
	return int(k["guc"]) + mini(14, Kampanya.gun() / 25)

## Saldırı için kampın savunucularını haritada bir çeteye dönüştürür.
static func kamp_ordusu(k: Dictionary) -> Dictionary:
	var K := Kampanya
	for o in K.ordular.duplicate():  # yarım kalmış eski savunucular: kamp yeniden toparlandı
		if int(o.get("gizli_kamp", -1)) == int(k["no"]):
			K.ordular.erase(o)
	var n := kamp_mevcudu(k)
	var o: Dictionary = K._ordu("haydut", "Kamp haydutları", -1, k["konum"], {"piyade": int(n * 0.65), "okcu": n - int(n * 0.65), "suvari": 0, "atli_okcu": 0})
	o["gizli_kamp"] = k["no"]
	K.ordular.append(o)
	return o

## Kaçış ya da yenilgiden sonra savunucular çadırlarına döner; haritada artık ordu kalmaz.
static func kampa_don(d: Dictionary) -> void:
	Kampanya.Kanun.dagit(d)
	if d.has("gizli_kamp"):
		Kampanya.ordular.erase(d)

static func kamp_yikildi(no: int) -> void:
	var K := Kampanya
	var d := durum()
	d["kamp"][no] = {"yikildi": K.gun()}
	var ganimet := 60 + 10 * (no % 9)
	K.Maliye.kalem = "savas"
	K.altin += ganimet
	K.un += 2
	K.haber("Gün %d: Haydut kampı yakıldı. Zulalarından %d altın çıktı, yollar biraz daha güvenli." % [K.gun(), ganimet])
	var nadir: String = K.Demirci.bul(0.3)
	if nadir != "":
		K.haber("Gün %d: %s" % [K.gun(), nadir])
	var yadigar := Esyalar.yadigar_bul(0.04)
	if yadigar != "":
		K.haber("Gün %d: %s" % [K.gun(), yadigar])

# ---------------------------------------------------------------- kalıntı seçimleri

## tür -> [[metin, sonuç, etki]]; etki anahtarları yol olaylarıyla aynıdır, "mal" ek mal verir.
const SECIMLER := {
	"harabe": [["Mahzene in", "Mahzende kuru kalmış bir sandık vardı.", {"altin": 140, "saat": 3}, 65, "Merdiven çöktü, adamlarını çıkarmak saatler sürdü.", {"can": -10, "saat": 6}],
		["Avluda konakla", "Askerler eski duvarların dibinde rahat uyudu.", {"moral": 8, "saat": 8}]],
	"hoyuk": [["Höyüğü kaz", "Toprağın altından gümüş kaplar çıktı. Yaşlı askerler başını çevirdi.", {"altin": 220, "moral": -6, "saat": 8}],
		["Saygıyla geç", "Komutanlarının ölülere dokunmadığı dilden dile dolaştı.", {"moral": 5, "un": 2}]],
	"magara": [["Meşaleyle gir", "Mağaranın dibinde eski bir çetenin zulası vardı.", {"altin": 180, "saat": 3}, 55, "İçeride bir ayı vardı. Bir askerin öldü, sen de yaralandın.", {"can": -18, "asker": -1}],
		["Ağzında sığınak kur", "Kuru odun ve temiz su bulundu.", {"yiyecek": 10, "moral": 3, "saat": 4}]],
	"maden": [["Kalan cevheri topla", "Sekiz çuval demir arabalara yüklendi.", {"mal": {"demir": 8}, "saat": 6}],
		["Yerini krallığa bildir", "Ocak yeniden açılacak. Saray bunu unutmaz.", {"iliski": 8, "altin": 60}]],
	"kule": [["Onar ve nöbetçi bırak (150 altın)", "Kulede artık ateş yanıyor. Çevresinden geçen her orduyu göreceksin.", {"altin": -150, "un": 1}],
		["Taşlarını sök, sat", "Taşlar yakındaki köye iyi paraya gitti.", {"altin": 70, "saat": 5}]],
	"gemi": [["Ambarı boşalt", "Tuzlu balık fıçıları hâlâ sağlamdı.", {"mal": {"balik": 8}, "saat": 4}],
		["Kazazedeleri ara", "Kayalıkların ardında iki denizci hayattaydı, ordunla kaldılar.", {"asker": 2, "saat": 6, "yiyecek": -4}]],
	"koru": [["Ağaçları kestir", "Kereste arabaları doldu ama çevre köyler bunu iyi karşılamadı.", {"mal": {"kereste": 10}, "guven": -12, "saat": 6}],
		["Koruyu koru", "Köylüler bu ağaçların altında evlenir. Sana dua ettiler.", {"guven": 12, "moral": 3}]],
	"savas_alani": [["Paslı silahları topla", "Birkaç kılıç hâlâ iş görür.", {"mal": {"silah": 2}, "moral": -3, "saat": 4}],
		["Kemikleri göm", "Akşama kadar kürek sallandı. Kimse şikâyet etmedi.", {"moral": 7, "un": 2, "saat": 8}]],
	"kervansaray": [["Onart (200 altın)", "Kapısı açıldı, ocağı yandı. Kervanların artık burada güvenle geceler.", {"altin": -200, "un": 2}],
		["Kuyusundan yararlan", "Su tulumları doldu, atlar dinlendi.", {"yiyecek": 8, "moral": 4, "saat": 3}]],
}

static func nokta_secildi(n: Dictionary) -> bool:
	return durum()["nokta"].get(n["no"], {}).has("secim")

static func secim_engeli(etki: Dictionary) -> String:
	if int(etki.get("altin", 0)) < 0 and Kampanya.altin < -int(etki["altin"]):
		return "Yeterli altının yok."
	if int(etki.get("asker", 0)) < 0 and Kampanya.toplam(Kampanya.oyuncu()["birlik"]) <= -int(etki["asker"]):
		return "Yeterli askerin yok."
	if int(etki.get("asker", 0)) > 0 and Kampanya.toplam(Kampanya.oyuncu()["birlik"]) >= Kampanya.ordu_siniri():
		return "Ordun dolu, yeni asker alamazsın."
	return ""

## Döner: gösterilecek sonuç metni ("" ise yapılamadı).
static func nokta_sec(n: Dictionary, i: int) -> String:
	var l: Array = SECIMLER[n["tur"]]
	if nokta_secildi(n) or i < 0 or i >= l.size() or secim_engeli(l[i][2]) != "":
		return ""
	var s: Array = l[i]
	durum()["nokta"][n["no"]]["secim"] = i
	var iyi := s.size() < 6 or randi() % 100 < int(s[3])
	var etki: Dictionary = s[2] if iyi else s[5]
	var nadir: String = Kampanya.Demirci.bul(0.22) if iyi else ""
	var yadigar := Esyalar.yadigar_bul(0.08) if iyi else ""
	if yadigar != "":
		nadir += ("\n" if nadir != "" else "") + yadigar
	return String(s[1] if iyi else s[4]) + etki_uygula(etki, n["konum"]) + ("\n" + nadir if nadir != "" else "")

## Onarılan kervansaraylar kervan kârını kalıcı artırır (her biri %5, en çok %20).
static func kervan_carpani() -> float:
	var d := durum()
	var n := 0
	for x in noktalar():
		if x["tur"] == "kervansaray" and d["nokta"].get(x["no"], {}).get("secim", -1) == 0:
			n += 1
	return 1.0 + minf(0.2, n * 0.05)

# ---------------------------------------------------------------- yol olayları

static func _uygun(e: Dictionary, kervan: bool) -> bool:
	var K := Kampanya
	var k: Dictionary = e["kosul"]
	if bool(k.get("kervan", false)) != kervan:
		return false
	if bool(k.get("kamp", false)) != (not kervan and hal() == "kamp"):
		return false  # kamp olayları yalnız konaklarken, yol olayları yalnız yürürken
	# Kervan olaylarının yeri kervanın yeridir
	var p: Vector2 = K.kervanlar()[0]["konum"] if kervan and not K.kervanlar().is_empty() else K.oyuncu()["konum"]
	if k.has("biyom") and not K.biyom(p.x, p.y) in k["biyom"]:
		return false
	if k.has("mevsim") and not K.HavaProfili.Profil.mevsim(K.saat) in k["mevsim"]:
		return false
	if k.has("gece"):
		var s := fmod(K.saat, 24.0)
		if bool(k["gece"]) != (s < 5.5 or s > 20.0):
			return false
	if k.has("haydut") and bool(k["haydut"]) != (K.statu == "haydut"):
		return false
	if K.toplam(K.oyuncu()["birlik"]) < int(k.get("en_az_asker", 1)):
		return false
	if k.has("bayrak") and not K.kesif["bayrak"].has(k["bayrak"]):
		return false
	# En az bir seçenek karşılanabilir olmalı
	return e["secenekler"].any(func(s): return secim_engeli(s["etki"]) == "")

static func olay_sec(kervan: bool) -> Dictionary:
	var K := Kampanya
	var d := durum()
	var l: Array = Olaylar.LISTE.filter(func(e): return _uygun(e, kervan))
	if l.is_empty():
		return {}
	# Yarım kalan hikâye önce gelir; sonra en uzun süredir görülmeyenler
	var devam: Array = l.filter(func(e): return e["kosul"].has("bayrak"))
	if not devam.is_empty() and randf() < 0.6:
		return devam[randi() % devam.size()]
	l = l.filter(func(e): return not e["kosul"].has("bayrak"))
	if l.is_empty():
		return {}
	var yeni: Array = l.filter(func(e): return not d["gorulen"].has(e["id"]))
	if not yeni.is_empty():
		return yeni[randi() % yeni.size()]
	l.sort_custom(func(a, b): return int(d["gorulen"][a["id"]]) < int(d["gorulen"][b["id"]]))
	return l[randi() % mini(6, l.size())]

## Saat başı denetim. Olay varsa sözlüğü döner; gösteren taraf olay_uygula çağırır.
static func olay_denetle(yuruyor: bool) -> Dictionary:
	var K := Kampanya
	var d := durum()
	if not K.kervanlar().is_empty() and K.saat - float(d["kervan_saat"]) > KERVAN_ARA and randf() < KERVAN_SANS:
		d["kervan_saat"] = K.saat
		return olay_sec(true)
	if (yuruyor or hal() == "kamp") and K.saat - float(d["olay_saat"]) > OLAY_ARA and randf() < (OLAY_SANS if hal() != "kamp" else KAMP_OLAY_SANS):
		d["olay_saat"] = K.saat
		return olay_sec(false)
	return {}

static func olay_uygula(e: Dictionary, i: int) -> String:
	var K := Kampanya
	var d := durum()
	var s: Dictionary = e["secenekler"][i]
	if secim_engeli(s["etki"]) != "":
		return ""
	d["gorulen"][e["id"]] = K.gun()
	if e["kosul"].has("bayrak"):
		d["bayrak"].erase(e["kosul"]["bayrak"])
	var iyi: bool = not s.has("sans") or randi() % 100 < int(s["sans"])
	if s.has("bayrak") and iyi:
		d["bayrak"][s["bayrak"]] = K.gun()
	return String(s["sonuc"] if iyi else s["kotu_sonuc"]) + etki_uygula(s["etki"] if iyi else s["kotu_etki"], K.oyuncu()["konum"])

## Etkiyi uygular, oyuncuya gösterilecek dökümü döndürür.
static func etki_uygula(e: Dictionary, p: Vector2) -> String:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	var dokum: Array[String] = []
	var yaz := func(n: int, ad: String) -> void:
		if n != 0:
			dokum.append("%+d %s" % [n, ad])
	if e.has("altin"):
		var n := maxi(-K.altin, int(e["altin"]))
		K.altin += n
		yaz.call(n, "altın")
	if e.has("moral"):
		var once: float = K.moral
		K.moral = clampf(K.moral + float(e["moral"]), 0.0, 100.0)
		yaz.call(roundi(K.moral - once), "moral")
	if e.has("yiyecek"):
		var once: float = K.yiyecek
		K.yiyecek = maxf(0.0, K.yiyecek + float(e["yiyecek"]))
		yaz.call(roundi(K.yiyecek - once), "yiyecek")
	if e.has("un"):
		var once: int = K.un
		K.un = maxi(0, K.un + int(e["un"]))
		yaz.call(K.un - once, "ün")
	if e.has("can"):
		var once: float = K.can_yuzde
		K.can_yuzde = clampf(K.can_yuzde + float(e["can"]), 5.0, 100.0)
		yaz.call(roundi(K.can_yuzde - once), "can")
	if int(e.get("asker", 0)) > 0:
		var n := mini(int(e["asker"]), maxi(0, K.ordu_siniri() - K.toplam(o["birlik"])))
		o["birlik"]["piyade"] += n
		K.kademe_esitle(o)
		yaz.call(n, "asker")
	elif e.has("asker"):
		var n := mini(-int(e["asker"]), K.toplam(o["birlik"]) - 1)
		if n > 0:
			K._kayip(o, n)
			K.kademe_esitle(o)
			yaz.call(-n, "asker")
	if e.has("iliski"):
		var k: int = K.bolge(p.x, p.y)
		if K.yasiyor(k):
			K.iliski_degistir(k, int(e["iliski"]))
			yaz.call(int(e["iliski"]), "%s ilişkisi" % K.kr(k)["ad"])
	if e.has("guven"):
		var en := {}
		var ed := 45.0
		for y in K.yerlesimler:
			if y["tur"] == "koy" and p.distance_to(y["konum"]) < ed:
				ed = p.distance_to(y["konum"])
				en = y
		if not en.is_empty():
			K.KoyYasami.guven_ekle(en, float(e["guven"]))
			yaz.call(int(e["guven"]), "%s güveni" % en["ad"])
	if e.has("mal"):
		for m in e["mal"]:
			var yer := maxi(0, (K.kapasite(o) - K.yuk_agirligi(o)) / int(K.MALLAR[m][2]))
			var n := mini(int(e["mal"][m]), yer)
			if n > 0:
				K.yuk(o)[m] = int(K.yuk(o).get(m, 0)) + n
				yaz.call(n, String(K.MALLAR[m][0]).to_lower())
			if n < int(e["mal"][m]):
				dokum.append("yük dolu, kalanı bırakıldı")
	var kervanlar: Array = K.kervanlar()
	if not kervanlar.is_empty():
		var kv: Dictionary = kervanlar[0]
		if e.has("kervan_kar"):
			kv["olay_kar"] = {"yuzde": clampi(int(e["kervan_kar"]), -60, 60), "bitis": K.gun() + 20}
			dokum.append("%+d%% kervan kârı (20 gün)" % int(e["kervan_kar"]))
		if e.has("kervan_koruma"):
			var b: Dictionary = kv["birlik"]
			var n := clampi(int(b["piyade"]) + int(e["kervan_koruma"]), 1, 25) - int(b["piyade"])
			b["piyade"] += n
			yaz.call(n, "kervan koruması")
	if int(e.get("saat", 0)) > 0:
		K.saat_ekle(float(e["saat"]))
		dokum.append("%d saat geçti" % int(e["saat"]))
	return "\n\n" + " · ".join(dokum) if not dokum.is_empty() else ""

# ---------------------------------------------------------------- düşman komutanları

## Yenilen lordun nasıl savaştığı unutulmaz.
static func komutan_tanindi(d: Dictionary) -> void:
	if d.get("tur", "") != "lord":
		return
	if not durum().get("komutan") is Dictionary:
		durum()["komutan"] = {}
	durum()["komutan"][d["ad"]] = true

## Savaş penceresindeki satır: tanıdığın, gözcünün ya da izcinin izlediği komutanın huyu bilinir.
static func komutan_bilgisi(d: Dictionary) -> String:
	var K := Kampanya
	var tip: String = K.Komutan.kisilik(d)
	if tip == "":
		return ""
	var taninan = durum().get("komutan")
	var bilinir: bool = taninan is Dictionary and taninan.has(d["ad"])
	if not bilinir and (gozcu_kalan() > 0.0 or K.Yoldas.etki("izci") > 0.0) and gorunen_ordular().has(d["id"]):
		komutan_tanindi(d)  # gördüğün orduyu izleyen gözcünün raporu unutulmaz
		bilinir = true
	if bilinir:
		var k: Array = K.Komutan.KISILIK[tip]
		return "\n\nKomutanı %s. %s" % [String(k[0]).to_lower(), k[1]]
	return "\n\nKomutanının nasıl savaştığını bilmiyorsun. Gözcü ya da izci öğrenebilir."
