extends RefCounted
## OC-0014 · Serbest lordun kuşatma hedefi: saf ve deterministik seçim.
## Kampanya verisini yalnız okur. Yerleşimlere, ordulara, kayda dokunmaz
## (eksik garnizon/refah alanları geçici kopyada hesaplanır).
##
## sec(d) -> Dictionary
##  - d: yapay zekâ lordu sözlüğü (Kampanya.ordular içinden).
##  - Döner: Kampanya.yerlesimler içindeki hedef yerleşimin kendisi, yoksa {}.
##
## Temel güvenlik koşulları (eski harita._kusatma_hedefi ile aynı):
##  lord, en az EN_AZ_ASKER asker, köy değil, krallıklar savaşta, MENZIL içinde,
##  garnizon gücü * SUR_CARPANI * GUVENLIK < lord gücü.
## Eklenenler:
##  - Oyuncu emri (takip / koru: / kusat:) olan veya yenik lord seçim yapmaz.
##  - Hedefin yakınındaki savunucu lordlar savunmaya eklenir.
##  - Aynı krallıktan başka bir lord zaten kuşatıyorsa hedef cezalandırılır,
##    o lord tek başına yeterliyse hedef atlanır.
##  - Puan: hedef değeri (gelir × refah) × güç üstünlüğü × savaş durumu / mesafe.
##  - Eşitlikte ad sırası belirler; rastgelelik yoktur.

const EN_AZ_ASKER := 30
const MENZIL := 55.0
const GUVENLIK := 1.3            # eski koşuldaki pay
const YARDIM_MESAFE := 12.0      # hedefe bu kadar yakın savunucu lordlar yardıma gelir
const YARDIM_PAYI := 0.6         # sahradaki savunucu gücünün hesaba katılan kısmı
const MESAFE_OLCEK := 20.0       # puan / (1 + mesafe / MESAFE_OLCEK)
const USTUNLUK_TAVAN := 3.0      # aşırı güç üstünlüğü puanı sınırsız artırmasın
const ORTAK_CEZA := 0.35         # her müttefik kuşatmacı için puan çarpanı
const YORGUNLUK_OLCEK := 20.0    # kendi yorgunluğu bu kadar olunca puan yarıya iner
const YORGUNLUK_TABAN := 0.4     # yorgunluk puanı en fazla bu orana düşürür
const DUSMAN_YORGUN_BONUS := 0.03  # düşmanın her yorgunluk puanı için +%3 (en fazla +%60)
const DEGER := {"sehir": 80.0, "kale": 45.0}   # Kampanya.GELIR ile uyumlu
const REFAH_TABAN := {"sehir": 4000.0, "kale": 1400.0}

static func sec(d: Dictionary) -> Dictionary:
	var K = Kampanya
	if not _serbest(d) or Kampanya.toplam(d.get("birlik", {})) < EN_AZ_ASKER:
		return {}
	var k: int = d.get("krallik", -1)
	if k < 0:
		return {}
	var menzil: float = K.Sefer.KUSATMA if K.olcek > 1.0 else MENZIL
	var konum: Vector2 = d.get("konum", Vector2.ZERO)
	var g := _guc(d)
	if g <= 0.0:
		return {}
	# Orduları bir kez süz: sahradaki savunucular ve aynı krallığın kuşatmacıları
	var savunucular: Array = []
	var kusatanlar := {}  # yerleşim adı -> [güç, ...]
	for o in K.ordular:
		if o == d or o.get("tur", "") != "lord" or o.get("durum", "") == "yenik" or o.get("esir", false):
			continue
		var ok: int = o.get("krallik", -1)
		if ok == k:
			if o.get("durum", "") == "kusat" and o.get("id", -1) != d.get("id", -2):
				var ad: String = o.get("hedef_yer", "")
				if ad != "":
					if not kusatanlar.has(ad):
						kusatanlar[ad] = []
					kusatanlar[ad].append(_guc(o))
		elif ok >= 0 and K.savasta(k, ok):
			savunucular.append(o)
	var en_iyi := {}
	var en_puan := 0.0
	for y in K.yerlesimler:
		var tur: String = y.get("tur", "koy")
		if not DEGER.has(tur):
			continue
		var yk: int = K.yer_krallik(y) if y.has("krallik") else -1
		if yk == k or not K.savasta(k, yk):
			continue
		var mesafe := (y["konum"] as Vector2).distance_to(konum)
		if mesafe > menzil:
			continue
		var garnizon: float = K.guc(K.garnizon_ordusu(y.duplicate())) * K.Yapi.sur_carpani(y)
		if garnizon * GUVENLIK >= g:
			continue
		var savunma := garnizon
		for o in savunucular:
			if o["krallik"] == yk and (o["konum"] as Vector2).distance_to(y["konum"]) <= YARDIM_MESAFE:
				savunma += _guc(o) * YARDIM_PAYI
		if savunma * GUVENLIK >= g:
			continue
		var ortak := 1.0
		for og in kusatanlar.get(y["ad"], []):
			if og > savunma * GUVENLIK:
				ortak = 0.0  # müttefik lord tek başına alabilir
				break
			ortak *= ORTAK_CEZA
		if ortak <= 0.0:
			continue
		if K.olcek > 1.0:
			mesafe = K.sefer.mesafe(konum, y.konum, false)
			if mesafe > menzil:
				continue
			mesafe *= MENZIL / menzil
		var ustunluk := clampf(g / maxf(savunma * GUVENLIK, 1.0), 1.0, USTUNLUK_TAVAN)
		var puan := _deger(y) * ustunluk * ortak * _savas_carpani(k, yk) / (1.0 + mesafe / MESAFE_OLCEK)
		if puan > en_puan or (puan == en_puan and not en_iyi.is_empty() and String(y["ad"]) < String(en_iyi["ad"])):
			en_puan = puan
			en_iyi = y
	return en_iyi

## Oyuncu emri yoksa ve lord ayaktaysa serbesttir.
static func _serbest(d: Dictionary) -> bool:
	if d.get("tur", "") != "lord" or d.get("durum", "") == "yenik" or d.get("esir", false):
		return false
	return String(d.get("emir", "serbest")) == "serbest"

## Kampanya.guc, kademe eşitlemesi gerekirse kopya üzerinde çalışır.
static func _guc(o: Dictionary) -> float:
	return Kampanya.guc(o.duplicate(true) if o.has("kademe") else o)

## Gelir × refah oranı (refah eksikse kopyada hesaplanır).
static func _deger(y: Dictionary) -> float:
	var tur: String = y["tur"]
	var refah: float = Kampanya.refah(y if y.has("refah") else y.duplicate())
	return DEGER[tur] * clampf(refah / REFAH_TABAN[tur], 0.3, 1.6)

## Kendi yorgunluğu saldırganlığı düşürür, düşmanınki artırır.
static func _savas_carpani(k: int, yk: int) -> float:
	var s: Array = Kampanya._savas_kaydi(k, yk)
	if s.size() < 5:
		return 1.0
	var kendi: float = maxf(float(s[3] if s[0] == k else s[4]), 0.0)
	var dusman: float = maxf(float(s[4] if s[0] == k else s[3]), 0.0)
	var c := maxf(YORGUNLUK_TABAN, 1.0 / (1.0 + kendi / YORGUNLUK_OLCEK))
	return c * (1.0 + minf(dusman * DUSMAN_YORGUN_BONUS, 0.6))
