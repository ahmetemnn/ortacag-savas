extends RefCounted
## Keşif olayı: bir yerleşim ilk kez keşfedildiğinde yaşanan kısa, özgün olay.
## Saf fonksiyon; yerel RNG kullanır, global RNG'ye dokunmaz, durum tutmaz.
## Aynı (gün, bölge) çifti her zaman aynı olayı ve aynı miktarları verir.
## Kullanım: const KesifOlayi := preload("res://kod/kampanya/kesif_olayi.gd")
##           var o := KesifOlayi.sec(gun, bolge)
## Dönüş: {"metin": String, "altin": int 0..60, "moral": int 0..5}
##        altin ve moraldan en az biri pozitiftir. Negatif girişte {} döner.

const ALTIN_MIN := 0
const ALTIN_MAX := 60
const MORAL_MIN := 0
const MORAL_MAX := 5
const _MASKE := 0xFFFFFFFF

## Her olay: metin (miktarsız anlatım), altın aralığı [a, b], moral aralığı [a, b].
## Aralıklar ALTIN/MORAL sınırları içinde; her olayda en az bir alt sınır pozitif.
const OLAYLAR := [
	{"metin": "Terk edilmiş değirmenin taş ambarında unutulmuş bir kese bulundu.", "altin": [20, 45], "moral": [0, 1]},
	{"metin": "Köyün ihtiyarları askerleri sıcak çorba ve türkülerle karşıladı.", "altin": [0, 10], "moral": [3, 5]},
	{"metin": "Kuru bir dere yatağında toprağa gömülü eski sikkeler parladı.", "altin": [35, 60], "moral": [0, 2]},
	{"metin": "Yaşlı bir demirci kılıçları bileyip karşılığında yalnızca dua istedi.", "altin": [0, 5], "moral": [2, 4]},
	{"metin": "Pazar yerindeki gezgin tüccarlar orduya cömert bir bağış yaptı.", "altin": [15, 35], "moral": [1, 3]},
	{"metin": "Yıkık gözetleme kulesinde eski bir sancak bulundu, askerler göğüs kabarttı.", "altin": [0, 15], "moral": [3, 5]},
	{"metin": "Çobanlar kestirme bir geçidi gösterip yol azığı bıraktı.", "altin": [5, 20], "moral": [1, 3]},
	{"metin": "Yamaçtaki arıcıların bal küpleri satılıp gelir kasaya eklendi.", "altin": [10, 30], "moral": [1, 2]},
]

static func sec(gun: int, bolge: int) -> Dictionary:
	if gun < 0 or bolge < 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = _tohum(gun, bolge)
	var olay: Dictionary = OLAYLAR[rng.randi_range(0, OLAYLAR.size() - 1)]
	var aa: Array = olay["altin"]
	var ma: Array = olay["moral"]
	var altin := clampi(rng.randi_range(aa[0], aa[1]), ALTIN_MIN, ALTIN_MAX)
	var moral := clampi(rng.randi_range(ma[0], ma[1]), MORAL_MIN, MORAL_MAX)
	if altin == 0 and moral == 0:
		moral = 1
	return {"metin": String(olay["metin"]), "altin": altin, "moral": moral}

## 32 bit karıştırma; çarpımlar 2^60 altında kalır, taşma olmaz.
static func _kar(x: int) -> int:
	x &= _MASKE
	x = ((x ^ (x >> 16)) * 0x045d9f3b) & _MASKE
	x = ((x ^ (x >> 16)) * 0x045d9f3b) & _MASKE
	return x ^ (x >> 16)

static func _katla(v: int) -> int:
	return (v ^ (v >> 32)) & _MASKE

static func _tohum(gun: int, bolge: int) -> int:
	var h := _kar(_katla(gun) ^ 0x6b43a9b5)
	h = _kar(h ^ _kar(_katla(bolge) ^ 0x2c1b3c6d))
	return ((h & 0x7FFFFFFF) << 32) | _kar(h ^ 0x51ed270b)
