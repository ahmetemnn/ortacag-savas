extends RefCounted
## Zorluk dengesi: beş zorluk seviyesinin saf çarpan profili. Durum, RNG ve sahne erişimi yok.
## Kullanım: const ZorlukDengesi := preload("res://kod/dovus/zorluk_dengesi.gd")
##   var p := ZorlukDengesi.profil("zor")   # her çağrıda bağımsız sözlük
## Bilinmeyen tür → boş sözlük. Normal seviyede tüm çarpanlar 1.0'dır.
##
## Alanlar (hepsi çarpan)
##   ad            görünen ad
##   tepki         bekleme süresi çarpanı (düşük = daha hızlı tepki)
##   blok          blok becerisi çarpanı
##   isabet        okçu becerisi çarpanı
##   saldirganlik  saldırganlık çarpanı
##   tehdit        algı yarıçapı çarpanı
##   moral         moral kaybı çarpanı (düşük = daha dirençli)

const KIMLIKLER: Array[String] = ["cok_kolay", "kolay", "normal", "zor", "cok_zor"]

const _VERI := {
	"cok_kolay": {"ad": "Çok Kolay", "tepki": 1.35, "blok": 0.75, "isabet": 0.75, "saldirganlik": 0.70, "tehdit": 0.80, "moral": 1.30},
	"kolay": {"ad": "Kolay", "tepki": 1.15, "blok": 0.90, "isabet": 0.90, "saldirganlik": 0.85, "tehdit": 0.90, "moral": 1.15},
	"normal": {"ad": "Normal", "tepki": 1.0, "blok": 1.0, "isabet": 1.0, "saldirganlik": 1.0, "tehdit": 1.0, "moral": 1.0},
	"zor": {"ad": "Zor", "tepki": 0.85, "blok": 1.10, "isabet": 1.10, "saldirganlik": 1.15, "tehdit": 1.10, "moral": 0.85},
	"cok_zor": {"ad": "Çok Zor", "tepki": 0.70, "blok": 1.20, "isabet": 1.20, "saldirganlik": 1.30, "tehdit": 1.20, "moral": 0.70},
}

static func profil(tur: String) -> Dictionary:
	if not _VERI.has(tur):
		return {}
	return (_VERI[tur] as Dictionary).duplicate(true)
