extends RefCounted
## Kampanya havası: toplam kampanya saatinden altı saatlik deterministik dilimler.
## Saf fonksiyon; global RNG'ye dokunmaz, durum tutmaz, her çağrıda yeni sözlük döner.
## Kullanım: const Hava := preload("res://kod/oyun/hava.gd") → Hava.durum(saat, biyom)
## Dönüş: {"tur": "acik"|"sis"|"yagmur"|"kar", "yogunluk": 0.0 (açık) veya 0.4..1.0}

const DILIM_SAAT := 6.0
## Hava cephesi iki dilim (12 saat) sürer; yoğunluk dilim başına değişir.
const CEPHE_DILIM := 2
## float'ın tam sayıyı kesin tuttuğu sınır; üstü geçersiz sayılır.
const AZAMI_SAAT := 9.0e15
const YOGUNLUK_MIN := 0.4
const YOGUNLUK_MAX := 1.0

## Biyom → [acik, sis, yagmur, kar] ağırlıkları (toplam 100).
## Kar yalnız kar ve dağda; çöl ve volkan yağışsız (sis = toz/kül pusu).
const AGIRLIK := {
	"ova": [60, 15, 25, 0],
	"orman": [45, 30, 25, 0],
	"kiyi": [40, 30, 30, 0],
	"kar": [35, 20, 0, 45],
	"dag": [45, 25, 10, 20],
	"bozkir": [70, 10, 20, 0],
	"col": [85, 15, 0, 0],
	"volkan": [55, 45, 0, 0],
}
const TURLER := ["acik", "sis", "yagmur", "kar"]
const BIYOMLAR := ["ova", "orman", "kiyi", "kar", "dag", "bozkir", "col", "volkan"]

static func durum(saat: float, biyom: String) -> Dictionary:
	if is_nan(saat) or is_inf(saat) or saat < 0.0 or saat >= AZAMI_SAAT or not AGIRLIK.has(biyom):
		return {"tur": "acik", "yogunluk": 0.0}
	var b: int = BIYOMLAR.find(biyom)
	var dilim := int(floor(saat / DILIM_SAAT))
	# Biyomlar aynı anda değil, kendi fazıyla cephe değiştirir.
	var cephe := int(floor(float(dilim + (b % CEPHE_DILIM)) / CEPHE_DILIM))
	var zar := _karistir(cephe, b * 2 + 1) % 100
	var w: Array = AGIRLIK[biyom]
	var tur := "acik"
	var esik := 0
	for i in TURLER.size():
		esik += int(w[i])
		if zar < esik:
			tur = TURLER[i]
			break
	if tur == "acik":
		return {"tur": tur, "yogunluk": 0.0}
	var oran := float(_karistir(dilim, b * 2 + 2) % 1001) / 1000.0
	return {"tur": tur, "yogunluk": lerpf(YOGUNLUK_MIN, YOGUNLUK_MAX, oran)}

## 32 bit tam sayı karıştırma (global RNG yerine); aynı girdi her platformda aynı sonucu verir.
static func _karistir(n: int, tuz: int) -> int:
	var x := (n ^ (tuz * 0x9E3779B1)) & 0xFFFFFFFF
	x ^= (n >> 32) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	x ^= x >> 16
	return x
