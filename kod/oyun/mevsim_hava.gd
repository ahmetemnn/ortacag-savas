extends RefCounted
## Mevsimli kampanya havası: toplam kampanya saatinden deterministik, saf fonksiyonlar.
## Global RNG'ye dokunmaz, durum tutmaz, her çağrıda yeni sözlük döner.
## Mevcut Hava ile aynı mantık: 6 saatlik dilimler, 12 saatlik cephe (iki dilim).
## Kullanım: MevsimHava.durum(saat, biyom) ve MevsimHava.mevsim(saat).

const SAAT_GUN := 24.0
const MEVSIM_GUN := 30
const YIL_GUN := 120
const DILIM_SAAT := 6.0
const CEPHE_DILIM := 2
## float'ın tam sayıyı kesin tuttuğu sınır; üstü geçersiz sayılır.
const AZAMI_SAAT := 9.0e15

const MEVSIMLER := ["ilkbahar", "yaz", "sonbahar", "kis"]
const BIYOMLAR := ["ova", "orman", "kiyi", "kar", "dag", "bozkir", "col", "volkan"]
const TURLER := ["acik", "parcali", "bulutlu", "sis", "yagmur", "saganak", "kar", "tipi", "toz", "firtina"]

## Biyom → mevsim → TURLER sırasıyla ağırlıklar (her satırın toplamı 100).
## Çöl/volkan: kar, tipi, yağmur, sağanak ve fırtına yok (toz = kum/kül).
## Kar yalnız soğukta (kış ve kar/dağ biyomları); yazın hiçbir yerde kar yok.
## Sıcak mevsimde yağmur ve sağanak ağırlıkları eşit.
const AGIRLIK := {
	"ova": [
		[30, 20, 15, 8, 15, 7, 0, 0, 0, 5],
		[40, 22, 12, 2, 9, 9, 0, 0, 1, 5],
		[25, 18, 20, 15, 12, 6, 0, 0, 0, 4],
		[20, 15, 20, 10, 0, 0, 25, 8, 0, 2],
	],
	"orman": [
		[25, 15, 15, 15, 18, 8, 0, 0, 0, 4],
		[35, 20, 12, 5, 10, 10, 0, 0, 0, 8],
		[20, 15, 18, 20, 15, 8, 0, 0, 0, 4],
		[15, 12, 18, 12, 0, 0, 30, 10, 0, 3],
	],
	"kiyi": [
		[25, 18, 15, 15, 12, 10, 0, 0, 0, 5],
		[38, 20, 10, 6, 9, 9, 0, 0, 0, 8],
		[20, 15, 15, 15, 15, 12, 0, 0, 0, 8],
		[15, 12, 18, 15, 6, 6, 15, 5, 0, 8],
	],
	"kar": [
		[20, 15, 18, 10, 0, 0, 22, 12, 0, 3],
		[30, 20, 20, 8, 8, 6, 0, 0, 0, 8],
		[18, 14, 18, 12, 0, 0, 24, 12, 0, 2],
		[10, 8, 15, 10, 0, 0, 32, 22, 0, 3],
	],
	"dag": [
		[25, 18, 16, 12, 10, 5, 8, 3, 0, 3],
		[35, 22, 15, 5, 9, 9, 0, 0, 0, 5],
		[22, 17, 18, 15, 8, 4, 10, 4, 0, 2],
		[12, 10, 15, 12, 0, 0, 30, 18, 0, 3],
	],
	"bozkir": [
		[35, 20, 12, 5, 12, 6, 0, 0, 6, 4],
		[40, 18, 8, 2, 8, 8, 0, 0, 12, 4],
		[35, 20, 13, 5, 12, 5, 0, 0, 6, 4],
		[25, 15, 15, 6, 0, 0, 25, 7, 2, 5],
	],
	"col": [
		[55, 20, 5, 0, 0, 0, 0, 0, 20, 0],
		[55, 15, 3, 0, 0, 0, 0, 0, 27, 0],
		[55, 20, 5, 0, 0, 0, 0, 0, 20, 0],
		[60, 20, 8, 0, 0, 0, 0, 0, 12, 0],
	],
	"volkan": [
		[35, 20, 15, 10, 0, 0, 0, 0, 20, 0],
		[35, 20, 12, 6, 0, 0, 0, 0, 27, 0],
		[35, 20, 15, 10, 0, 0, 0, 0, 20, 0],
		[35, 20, 15, 10, 0, 0, 0, 0, 20, 0],
	],
}

## Tür başına [yoğunluk alt, üst] (açıkta 0).
const YOGUNLUK := {
	"acik": [0.0, 0.0], "parcali": [0.2, 0.5], "bulutlu": [0.4, 0.8], "sis": [0.4, 1.0],
	"yagmur": [0.4, 0.9], "saganak": [0.6, 1.0], "kar": [0.4, 0.9], "tipi": [0.6, 1.0],
	"toz": [0.4, 1.0], "firtina": [0.7, 1.0],
}
## Tür başına görüş kaybı, rüzgâr artışı, çamur, iz katsayıları (yoğunlukla çarpılır).
const GORUS_KAYBI := {
	"acik": 0.0, "parcali": 0.03, "bulutlu": 0.08, "sis": 0.65, "yagmur": 0.25,
	"saganak": 0.4, "kar": 0.3, "tipi": 0.6, "toz": 0.55, "firtina": 0.45,
}
const RUZGAR_ARTISI := {
	"acik": 0.0, "parcali": 0.1, "bulutlu": 0.15, "sis": -0.25, "yagmur": 0.25,
	"saganak": 0.4, "kar": 0.1, "tipi": 0.9, "toz": 0.6, "firtina": 1.0,
}
const CAMUR := {"yagmur": 0.6, "saganak": 0.9, "firtina": 0.8, "sis": 0.1}
const IZ := {"yagmur": 0.5, "saganak": 0.7, "kar": 0.6, "tipi": 0.8, "firtina": 0.6}
## Üretim çarpanı: mevsim tabanı × tür etkisi (yoğunlukla harmanlanır), 0.75..1.25 ile sınırlı.
const URETIM_MEVSIM := [1.05, 1.1, 1.08, 0.85]
const URETIM_TUR := {
	"acik": 1.0, "parcali": 1.0, "bulutlu": 0.99, "sis": 0.97, "yagmur": 1.03,
	"saganak": 0.95, "kar": 0.92, "tipi": 0.85, "toz": 0.9, "firtina": 0.85,
}

static func _gecerli(saat: float) -> bool:
	return not (is_nan(saat) or is_inf(saat) or saat < 0.0 or saat >= AZAMI_SAAT)

static func _mevsim_no(saat: float) -> int:
	if not _gecerli(saat):
		return 0
	var gun := int(floor(saat / SAAT_GUN))
	return (gun % YIL_GUN) / MEVSIM_GUN

## Toplam kampanya saatinden mevsim: 30 gün ilkbahar, yaz, sonbahar, kış; 120 günde tekrar.
static func mevsim(saat: float) -> String:
	return MEVSIMLER[_mevsim_no(saat)]

static func _varsayilan(mev: String) -> Dictionary:
	return {"tur": "acik", "mevsim": mev, "yogunluk": 0.0, "gorus": 1.0, "camur": 0.0,
		"ruzgar": 1.0, "uretim": 1.0, "iz": 0.0, "simsek": 0.0}

static func durum(saat: float, biyom: String) -> Dictionary:
	var m := _mevsim_no(saat)
	if not _gecerli(saat) or not AGIRLIK.has(biyom):
		return _varsayilan(MEVSIMLER[m])
	var b: int = BIYOMLAR.find(biyom)
	var dilim := int(floor(saat / DILIM_SAAT))
	# Biyomlar aynı anda değil, kendi fazıyla cephe değiştirir.
	var cephe := int(floor(float(dilim + (b % CEPHE_DILIM)) / CEPHE_DILIM))
	var zar := _karistir(cephe, b * 2 + 1) % 100
	var w: Array = AGIRLIK[biyom][m]
	var tur := "acik"
	var esik := 0
	for i in TURLER.size():
		esik += int(w[i])
		if zar < esik:
			tur = TURLER[i]
			break
	var d := _varsayilan(MEVSIMLER[m])
	if tur == "acik":
		d["uretim"] = URETIM_MEVSIM[m]
		return d
	var aralik: Array = YOGUNLUK[tur]
	var oran := float(_karistir(dilim, b * 2 + 2) % 1001) / 1000.0
	var y := lerpf(float(aralik[0]), float(aralik[1]), oran)
	d["tur"] = tur
	d["yogunluk"] = clampf(y, 0.0, 1.0)
	d["gorus"] = clampf(1.0 - y * float(GORUS_KAYBI[tur]), 0.35, 1.0)
	d["camur"] = clampf(y * float(CAMUR.get(tur, 0.0)), 0.0, 1.0)
	d["ruzgar"] = clampf(1.0 + y * float(RUZGAR_ARTISI[tur]), 0.5, 2.0)
	d["uretim"] = clampf(float(URETIM_MEVSIM[m]) * (1.0 + (float(URETIM_TUR[tur]) - 1.0) * y), 0.75, 1.25)
	d["iz"] = clampf(y * float(IZ.get(tur, 0.0)), 0.0, 1.0)
	d["simsek"] = y if tur == "firtina" else 0.0
	return d

## 32 bit tam sayı karıştırma (global RNG yerine); aynı girdi her platformda aynı sonucu verir.
static func _karistir(n: int, tuz: int) -> int:
	var x := (n ^ (tuz * 0x9E3779B1)) & 0xFFFFFFFF
	x ^= (n >> 32) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	x ^= x >> 16
	return x
