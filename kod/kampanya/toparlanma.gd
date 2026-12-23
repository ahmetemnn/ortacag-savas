extends RefCounted
## 1.1: dibe vuran oyuncunun kalkışı. Asker, para ve toprak birlikte tükenince eski yoldaşlar döner;
## toprağı bir yere inen kralın düşmanları savaşı bırakır. Son gün Kampanya.denge["toparlan"] içinde durur.
const ARA := 30
const ILK_GUN := 12
const ASKER := 8
const ALTIN := 250
const YEMEK_GUNU := 8

## Yenilgiyle geçen gün içindeysek haber ayrı pencere açmaz, yenilgi raporunun sonuna eklenir
static var yenilgide := false
static var mesaj := ""

static func dipte() -> bool:
	var K := Kampanya
	return K.gun() >= ILK_GUN and _asker() < ASKER and _para() < ALTIN \
		and not K.Kusatma.etkin() and K.bekleyen_savas.is_empty() and K.turnuva.is_empty()

## Garnizona bırakılan asker ile kasa ve hazinedeki para da sayılır: saklayana yardım gelmez
static func _asker() -> int:
	var K := Kampanya
	var n: int = K.toplam(K.oyuncu()["birlik"])
	for y in K.yerlesimler:
		if y["sahip"] == "Sen" and y.get("garnizon_kadro") is Dictionary:
			var kd: Dictionary = K.Birlikler.garnizon_kadrosu(y)
			for id in kd:
				n += int(kd[id][0])
	return n

static func _para() -> int:
	var d: Dictionary = Kampanya.Maliye.durum()
	return Kampanya.altin + int(d["kasa"]) + int(d["hazine"])

static func son_gun() -> int:
	return int(Kampanya.DunyaDengesi.durum().get("toparlan", -ARA))

## Kaç adam döner: ün arttıkça çoğalır, asla ordu yerine geçmez
static func donecek() -> int:
	return mini(12 + Kampanya.un / 15, 24)

static func gunluk() -> void:
	var K := Kampanya
	if not dipte() or K.gun() - son_gun() < ARA:
		return
	K.DunyaDengesi.durum()["toparlan"] = K.gun()
	var o: Dictionary = K.oyuncu()
	var n := mini(donecek(), maxi(0, K.ordu_siniri() - K.toplam(o["birlik"])))
	K.asker_ekle(o, "piyade", n - n / 3, 0)
	K.asker_ekle(o, "okcu", n / 3, 0)
	K.kademe_esitle(o)
	K.Maliye.kalem = "savas"
	K.altin += 300
	K.moral = maxf(K.moral, 60.0)
	K.yiyecek = maxf(K.yiyecek, K.gunluk_yemek() * YEMEK_GUNU)
	var metin := "Haberin yayıldı: düştüğünü duyan eski askerlerin birer ikişer geri geliyor. %d kişi, yanlarında biraz azık ve 300 altın var. \"Yeniden başlarız\" diyorlar." % n
	K.haber("Gün %d: %d eski askerin sancağına döndü." % [K.gun(), n])
	var baris := _ates_kes()
	if not baris.is_empty():
		metin += "\n\nDüşmanların seni bitmiş sayıp savaşı bıraktı: %s." % ", ".join(baris)
	if yenilgide:
		mesaj = metin
	elif is_instance_valid(HaritaSahne.ornek):
		HaritaSahne.ornek.toparlanma_goster(metin)

static func _ates_kes() -> Array[String]:
	var K := Kampanya
	var l: Array[String] = []
	if K.statu != "kral" or K.yerlesimler.filter(func(y): return y["krallik"] == K.OYUNCU_K and not y.get("bagimsiz", false)).size() > 1:
		return l
	for s in K.savaslar.duplicate():
		if K.OYUNCU_K in [s[0], s[1]]:
			var k: int = s[1] if s[0] == K.OYUNCU_K else s[0]
			if k < K.KRALLIKLAR.size():
				K.baris_yap(k, K.OYUNCU_K)
				l.append(K.kr(k)["ad"])
	return l
