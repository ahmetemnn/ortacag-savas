extends RefCounted
## Hanedan evliliği: saf ve deterministik eş adayı teklifi.
## Durum değiştirmez, kayıt yazmaz, rastgele sayı üretecine dokunmaz.
## Kampanya teklifi gösterir; `hata` boşsa ve altın yetiyorsa düğünü kendisi yapar.
##
## teklif(k, nesil, iliski, un) -> {ad: String, yas: int, altin: int, hata: String}
##  - k: 0..7 krallık dizini, nesil: 1'den başlar (hanedanın kaçıncı kuşağı).
##  - iliski: -100..100 (dışı kırpılır), un: >= 0.
##  - Aynı (k, nesil) için ad ve yaş her zaman aynıdır; iliski ve un yalnız
##    altını ve uygunluğu etkiler.
##  - Geçersiz k/nesil: ad "", yas 0, altin 0 ve hata dolu.
##  - Şart sağlanmazsa aday yine gösterilir (ad, yas, altin) ama hata dolu olur.

const KRALLIK_SAYISI := 8
const ILISKI_GEREK := 10
const UN_GEREK := 25
const YAS_EN_AZ := 22
const YAS_EN_FAZLA := 45
const ILISKI_EN_AZ := -100
const ILISKI_EN_FAZLA := 100
const ALTIN_TABAN := 300
const ALTIN_NESIL := 50          # her yeni kuşakta daha görkemli düğün
const NESIL_TAVAN := 10          # ... en fazla 10 kuşak boyunca
const INDIRIM_ILISKI := 5        # şartın üstündeki her 5 ilişki %1 indirim
const INDIRIM_ILISKI_EN_FAZLA := 18
const INDIRIM_UN := 10           # her 10 ün %1 indirim
const INDIRIM_UN_EN_FAZLA := 20

## Krallık başına soylu hane adları (her krallığın kendi soy dizisi).
const HANELER := [
	["Varnel", "Edric", "Solmar", "Brevin"],     # Aldrenor
	["Durgath", "Holmvar", "Krest", "Tarnok"],   # Karvhal
	["Azhur", "Selim", "Qadra", "Nurem"],        # Sereth
	["Bayrak", "Ulgen", "Tursan", "Kaygan"],     # Tuvrak
	["Fernwyn", "Lirael", "Mossan", "Ethel"],    # Velmira
	["Skarre", "Halvik", "Torsund", "Brenna"],   # Ostgard
	["Morvath", "Kael", "Ashgrim", "Vorr"],      # Drakmor
	["Orsini", "Valcar", "Belmonte", "Rosel"],   # Halvenia
]
const ON_HECE := ["Al", "Be", "Ce", "Da", "El", "Fa", "Ga", "Il", "Ka", "Le",
	"Mi", "Na", "Or", "Ri", "Sa", "Te", "Ul", "Ve", "Ya", "Zo"]
const ORTA_HECE := ["", "ri", "la", "ne", "va", "ro", "mi", "de"]
const SON_HECE := ["ra", "nor", "dis", "wen", "lin", "mar", "sa", "ven", "da", "rik"]

## 31 bitlik deterministik karıştırma; platformdan bağımsız, taşma yok.
static func _karistir(a: int, b: int, tuz: int) -> int:
	var h := (a * 374761393 + b * 668265263 + tuz * 2246822519) & 0x7fffffff
	h = ((h ^ (h >> 15)) * 2654435761) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)

static func _ad(k: int, nesil: int) -> String:
	# nesil'i 31 bite indir: çok büyük değerlerde de belirlenimci ve pozitif.
	var n := nesil & 0x7fffffff
	var on: String = ON_HECE[_karistir(k, n, 1) % ON_HECE.size()]
	var orta: String = ORTA_HECE[_karistir(k, n, 2) % ORTA_HECE.size()]
	var son: String = SON_HECE[_karistir(k, n, 3) % SON_HECE.size()]
	var haneler: Array = HANELER[k]
	var hane: String = haneler[_karistir(k, n, 4) % haneler.size()]
	return "%s%s%s %s" % [on, orta, son, hane]

static func _yas(k: int, nesil: int) -> int:
	var aralik := YAS_EN_FAZLA - YAS_EN_AZ + 1
	return YAS_EN_AZ + _karistir(k, nesil & 0x7fffffff, 5) % aralik

@warning_ignore("integer_division")
static func teklif(k: int, nesil: int, iliski: int, un: int) -> Dictionary:
	var sonuc := {"ad": "", "yas": 0, "altin": 0, "hata": ""}
	if k < 0 or k >= KRALLIK_SAYISI:
		sonuc.hata = "Geçersiz krallık."
		return sonuc
	if nesil < 1:
		sonuc.hata = "Geçersiz nesil; hanedan 1. nesilden başlar."
		return sonuc
	var i := clampi(iliski, ILISKI_EN_AZ, ILISKI_EN_FAZLA)
	var u := maxi(un, 0)
	sonuc.ad = _ad(k, nesil)
	sonuc.yas = _yas(k, nesil)
	var ham := ALTIN_TABAN + mini(nesil - 1, NESIL_TAVAN) * ALTIN_NESIL
	var indirim := clampi((i - ILISKI_GEREK) / INDIRIM_ILISKI, 0, INDIRIM_ILISKI_EN_FAZLA) \
		+ mini(u / INDIRIM_UN, INDIRIM_UN_EN_FAZLA)
	sonuc.altin = maxi(1, ham * (100 - indirim) / 100)
	var eksik := PackedStringArray()
	if i < ILISKI_GEREK:
		eksik.append("en az %d ilişki (şu an %d)" % [ILISKI_GEREK, i])
	if u < UN_GEREK:
		eksik.append("en az %d ün (şu an %d)" % [UN_GEREK, u])
	if not eksik.is_empty():
		sonuc.hata = "Evlilik için %s gerekir." % " ve ".join(eksik)
	return sonuc
