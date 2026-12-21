extends RefCounted
## 0.51 soylu aileler: her krallıkta üç hane. Hane, lordun adından bulunur (köken değişmez):
## lord taraf değiştirse de ailesi aynıdır ve eski kayıtlar yeni alan gerektirmez.
## Özgün kural "kan bağı": ailesinden biri senin hizmetindeyse akrabaları daha kolay katılır.
## Hükümdar hanesi ise tahta sadıktır, daha zor ikna olur.

const HANE := 3
const KAN_BAGI := 0.08
const KAN_BAGI_AZAMI := 0.24
const TAHT_SADAKATI := 0.10

## [ad, Arma.SIMGELER adı, zemin bölünmesi]; ilk hane hükümdarındır.
const AILELER := [
	[["Aldermoor", "aslan", 0], ["Stonevale", "kule", 1], ["Hartwin", "geyik", 4]],
	[["Skarnulf", "kurt", 0], ["Bryndal", "ayi", 2], ["Hravnsen", "kuzgun", 1]],
	[["Banu Kaltar", "gunes", 0], ["Banu Sahar", "yilan", 4], ["Banu Rimah", "hilal", 2]],
	[["Arslanoğlu", "atkafa", 0], ["Karatuğ", "ok", 1], ["Bozdoğan", "kartal", 3]],
	[["Elowyr", "mese", 0], ["Silmarwen", "tekboynuz", 4], ["Thornleaf", "gul", 1]],
	[["Ragnvaldar", "capa", 0], ["Stormhand", "balta", 3], ["Selkir", "baykus", 2]],
	[["Vorgathar", "ejder", 0], ["Ashkarn", "kafatasi", 1], ["Morduun", "boga", 4]],
	[["Cassiana", "tac", 0], ["Severiana", "grifon", 3], ["Liviana", "zambak", 2]],
]

## {"krallik", "hane", "ad", "simge", "bolum"} ya da kökeni bilinmeyen lord için {}.
static func bul(lord: String) -> Dictionary:
	for k in AILELER.size():
		var no: int = Kampanya.LORDLAR[k].find(lord)
		if no < 0:
			no = DunyaKatalogu.LORD_EKLERI[k].find(lord)
			if no >= 0:
				no += Kampanya.LORDLAR[k].size()
		if no >= 0:
			var h: Array = AILELER[k][no % HANE]
			return {"krallik": k, "hane": no % HANE, "ad": h[0], "simge": Arma.SIMGELER.find(h[1]) + 10, "bolum": h[2]}
	return {}

## Dünyada yaşayan diğer hane üyeleri (ordu sözlükleri).
static func akrabalar(lord: String) -> Array:
	var a := bul(lord)
	if a.is_empty():
		return []
	return Kampanya.ordular.filter(func(o):
		return o["tur"] == "lord" and o["ad"] != lord and bul(o["ad"]).get("ad", "") == a["ad"])

## İkna şansına eklenecek pay.
static func ikna_etkisi(lord: String) -> float:
	var a := bul(lord)
	if a.is_empty():
		return 0.0
	var yanimda := akrabalar(lord).filter(func(o): return o["krallik"] == Kampanya.OYUNCU_K).size()
	return minf(yanimda * KAN_BAGI, KAN_BAGI_AZAMI) - (TAHT_SADAKATI if a["hane"] == 0 else 0.0)

## Hane arması: köken krallığın renkleri, hanenin simgesi.
static func arma(lord: String, boyut: float) -> Arma:
	var a := bul(lord)
	if a.is_empty():
		return null
	var n := Arma.yeni(a["krallik"], boyut)
	n.desen = a["simge"]
	n.bolum = a["bolum"]
	n.olcek = 0.85
	return n
