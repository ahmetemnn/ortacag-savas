extends RefCounted
## OC-0015 · Şehir inşaatı: saf ve deterministik hesap (0.27.0 şehir yönetimi).
## Yerleşim sözlüğünü yalnız okur; altın, kayıt, UI ve bina etkileri başka yerde.
##
## Yerleşim alanları (eksik/bozuk olabilir, eski kayıtlar):
##  binalar = {pazar:int, ambar:int, kisla:int}   eksik → 0, 0..AZAMI_SEVIYE
##  insaat  = {} veya {tur:String, kalan:int}      tek proje
##
## teklif(y, tur) -> {ad:String, altin:int, gun:int, hata:String}
##  Bir sonraki seviyenin bedeli. Başarıda hata boş; hatada altin = gun = 0.
## ilerlet(y) -> {binalar:Dictionary, insaat:Dictionary, tamamlanan:String}
##  Bir gün ilerletir. Girdiyi değiştirmez; yeni binalar/insaat döndürür.
##  tamamlanan: o gün biten binanın türü (pazar/ambar/kisla), yoksa "".
##
## Bozuk kayıt kuralları:
##  - Seviye sayı değilse / NaN ise 0, aralık dışıysa 0..3'e kırpılır.
##  - Proje türü bilinmiyorsa veya bina zaten en üst seviyedeyse proje düşer.
##  - kalan sayı değilse süre baştan sayılır (ödenmiş altın yanmasın);
##    süreden büyükse süreye, 0 ve altıysa 1'e çekilir (ertesi gün biter).

const AZAMI_SEVIYE := 3
const TURLER := ["pazar", "ambar", "kisla"]
## tur: [ad, [altin seviye1..3], [gun seviye1..3]]
const BINALAR := {
	"pazar": ["Pazar", [300, 700, 1400], [4, 6, 9]],
	"ambar": ["Ambar", [250, 600, 1200], [3, 5, 8]],
	"kisla": ["Kışla", [400, 900, 1800], [5, 7, 10]],
}

static func teklif(y: Dictionary, tur: String) -> Dictionary:
	var ad: String = BINALAR[tur][0] if BINALAR.has(tur) else ""
	var sonuc := {"ad": ad, "altin": 0, "gun": 0, "hata": ""}
	if y.get("tur") != "sehir":
		sonuc.hata = "Yalnız şehirlerde inşaat yapılır."
	elif not BINALAR.has(tur):
		sonuc.hata = "Bilinmeyen bina."
	elif not _proje(y, _binalar(y)).is_empty():
		sonuc.hata = "Şehirde süren bir inşaat var."
	else:
		var sv: int = _binalar(y)[tur]
		if sv >= AZAMI_SEVIYE:
			sonuc.hata = ad + " en yüksek seviyede."
		else:
			sonuc.altin = BINALAR[tur][1][sv]
			sonuc.gun = BINALAR[tur][2][sv]
	return sonuc

static func ilerlet(y: Dictionary) -> Dictionary:
	var b := _binalar(y)
	var sonuc := {"binalar": b, "insaat": {}, "tamamlanan": ""}
	if y.get("tur") != "sehir":
		return sonuc
	var p := _proje(y, b)
	if p.is_empty():
		return sonuc
	var kalan: int = p.kalan - 1
	if kalan <= 0:
		b[p.tur] += 1
		sonuc.tamamlanan = p.tur
	else:
		sonuc.insaat = {"tur": p.tur, "kalan": kalan}
	return sonuc

## Seviye sözlüğünün temiz kopyası: yalnız bilinen üç tür, 0..3.
static func _binalar(y: Dictionary) -> Dictionary:
	var ham = y.get("binalar")
	var b := {}
	for t in TURLER:
		var sv := 0
		if ham is Dictionary:
			sv = _sayi(ham.get(t), 0)
		b[t] = clampi(sv, 0, AZAMI_SEVIYE)
	return b

## Geçerli proje {tur, kalan} ya da {}. kalan 1..süre aralığındadır.
static func _proje(y: Dictionary, b: Dictionary) -> Dictionary:
	var ham = y.get("insaat")
	if not ham is Dictionary:
		return {}
	var tur = ham.get("tur")
	if not tur is String or not BINALAR.has(tur):
		return {}
	var sv: int = b[tur]
	if sv >= AZAMI_SEVIYE:
		return {}
	var sure: int = BINALAR[tur][2][sv]
	return {"tur": tur, "kalan": clampi(_sayi(ham.get("kalan"), sure), 1, sure)}

static func _sayi(d, varsayilan: int) -> int:
	if d is int:
		return d
	if d is float and is_finite(d):
		return int(clampf(d, -1e9, 1e9))
	return varsayilan
