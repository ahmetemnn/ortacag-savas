extends RefCounted
## Yakın dövüş silah dengesi: silah ağırlığı, yakın mesafe ve yaklaşma hızının etkisi.
## Saf ve belirlenimci: RNG yok, durum yok, sahne erişimi yok.
## Kullanım: const SilahDengesi := preload("res://kod/dovus/silah_dengesi.gd")
##   var h := SilahDengesi.hareket_carpani("balta")          # 0.5 yürüme katsayısına ek
##   var d := SilahDengesi.hasar_carpani("mizrak", mesafe, menzil, yaklasma_hizi, true)
## Sınıflar: kilic, balta, mizrak, iki_elli, topuz. Bilinmeyen sınıf veya geçersiz girdi → 1.0.
## Kapsam dışı: savunma, atlı, tekme, dayanıklılık ve kritik hesabı (çarpanla birleştirilir).
##
## hasar_carpani = clamp(yakin × yaklasma, 0.65, 1.15)
##   yakin     oran = mesafe / menzil. oran ≥ esik → 1.0; altında doğrusal olarak
##             oran 0'da en_az değerine iner. Uzun silahın (mızrak, iki elli) eşiği
##             yüksek, en_az değeri düşüktür. Dürtüşte uzun silah daha çok kaybeder.
##   yaklasma  yaklasma_hizi (m/sn, + hedefe doğru, − geri çekilme).
##             0 → 1.0. 0..kontrollu arası doğrusal artış, kontrollu'de +bonus.
##             kontrollu..3×kontrollu arası bonus doğrusal olarak sıfıra iner (denetimsiz
##             koşu), üstünde 1.0 kalır. Geri çekilmede kontrollu hızda −GERI_CEZA'ya iner.

const NOTR := 1.0
const HAREKET_EN_AZ := 0.75
const HAREKET_EN_COK := 1.1
const HASAR_EN_AZ := 0.65
const HASAR_EN_COK := 1.15
## Kontrollü yaklaşmanın etkisini yitirdiği hız, kontrollu hızın katı.
const DENETIMSIZ_KAT := 3.0
## Kontrollü hızla geri çekilirken vuruşun kaybettiği pay.
const GERI_CEZA := 0.1

## hareket: saldırırken yürüme çarpanı.
## esik: menzil oranı; altında yakın mesafe cezası başlar.
## en_az_kes / en_az_durt: oran 0'daki yakın çarpanı (kesme / dürtme).
## kontrollu: en iyi yaklaşma hızı (m/sn).
## bonus_kes / bonus_durt: kontrollü yaklaşmada en çok ek pay.
const SINIFLAR := {
	"topuz": {"hareket": 0.88, "esik": 0.28, "en_az_kes": 0.9, "en_az_durt": 0.8,
		"kontrollu": 1.1, "bonus_kes": 0.07, "bonus_durt": 0.03},
	"kilic": {"hareket": 1.1, "esik": 0.3, "en_az_kes": 0.9, "en_az_durt": 0.92,
		"kontrollu": 1.4, "bonus_kes": 0.05, "bonus_durt": 0.06},
	"balta": {"hareket": 0.9, "esik": 0.35, "en_az_kes": 0.85, "en_az_durt": 0.8,
		"kontrollu": 1.2, "bonus_kes": 0.08, "bonus_durt": 0.04},
	"mizrak": {"hareket": 1.0, "esik": 0.65, "en_az_kes": 0.75, "en_az_durt": 0.65,
		"kontrollu": 1.6, "bonus_kes": 0.04, "bonus_durt": 0.15},
	"iki_elli": {"hareket": 0.75, "esik": 0.55, "en_az_kes": 0.8, "en_az_durt": 0.75,
		"kontrollu": 1.0, "bonus_kes": 0.12, "bonus_durt": 0.06},
}

## Kargı hücumu: at bu hızın altındayken mızrak saplanmaz.
const KARGI_HIZI := 6.5
const KARGI_ERIMI := 3.6
## Oyuncu dört nala tek vuruşta yayayı düşürebilir; yapay zekâ süvarisi kalabalık olduğundan daha hafiftir.
static func kargi_hasari(hiz: float, oyuncu: bool) -> float:
	if not is_finite(hiz) or hiz < KARGI_HIZI:
		return 0.0
	return 40.0 + hiz * 5.0 if oyuncu else 18.0 + hiz * 3.0

## Saldırı sırasında mevcut 0.5 yürüme katsayısına uygulanacak ek çarpan.
static func hareket_carpani(sinif: String) -> float:
	var s: Dictionary = SINIFLAR.get(sinif, {})
	if s.is_empty():
		return NOTR
	return clampf(s.hareket, HAREKET_EN_AZ, HAREKET_EN_COK)

## Vuruşun hasar çarpanı. Nötr hız (0) ve uygun mesafede (oran ≥ eşik) 1.0.
static func hasar_carpani(sinif: String, mesafe: float, menzil: float, yaklasma_hizi: float, durt: bool) -> float:
	var s: Dictionary = SINIFLAR.get(sinif, {})
	if s.is_empty():
		return NOTR
	# NaN karşılaştırmaları false döndüğünden önce sonluluk denetlenir.
	if not is_finite(mesafe) or not is_finite(menzil) or not is_finite(yaklasma_hizi):
		return NOTR
	if menzil <= 0.0 or mesafe < 0.0:
		return NOTR
	var c := _yakin(s, mesafe / menzil, durt) * _yaklasma(s, yaklasma_hizi, durt)
	return clampf(c, HASAR_EN_AZ, HASAR_EN_COK)

static func _yakin(s: Dictionary, oran: float, durt: bool) -> float:
	var esik: float = s.esik
	if oran >= esik:
		return NOTR
	var en_az: float = s.en_az_durt if durt else s.en_az_kes
	return lerpf(en_az, NOTR, oran / esik)

static func _yaklasma(s: Dictionary, hiz: float, durt: bool) -> float:
	var k: float = s.kontrollu
	if hiz < 0.0:
		return NOTR - GERI_CEZA * minf(-hiz / k, 1.0)
	var bonus: float = s.bonus_durt if durt else s.bonus_kes
	if hiz <= k:
		return NOTR + bonus * (hiz / k)
	var sinir := k * DENETIMSIZ_KAT
	if hiz >= sinir:
		return NOTR
	return NOTR + bonus * (sinir - hiz) / (sinir - k)
