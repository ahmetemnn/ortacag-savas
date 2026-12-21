class_name Kultur
extends RefCounted
## 0.51 kültür uzmanlığı: her krallığın uzman birliği ve onu besleyen stratejik malı.
## Özgün kural "kaynak bağı": uzman birliğin gücü, krallığın kendi pazarlarındaki stratejik mal
## doygunluğuyla artar (en çok +%15). Ambargo, savaş veya yağma malı tüketirse üstünlük söner.
## Merkez (Halvenia) karma ordudur: tüm türlere küçük bonus ve ticaretten beslenir.
## Saf veri ve hesap; durum tutmaz. Kampanya doygunluğu günde bir önbelleğe alır.

const AZAMI_BONUS := 0.15
const KARMA_BONUS := 0.06

## krallık dizini sırasıyla (Kampanya.KRALLIKLAR)
const UZMANLIK := [
	{"birlik": "suvari", "mal": "demir", "ad": "Ağır süvari", "tarif": "Demirle beslenen zırhlı şövalyeler"},
	{"birlik": "piyade", "mal": "demir", "ad": "Baltalı klanlar", "tarif": "Dağ madenlerinden çıkan balta ağızları"},
	{"birlik": "suvari", "mal": "baharat", "ad": "Hafif süvari", "tarif": "Baharat kervanlarının hızlı muhafızları"},
	{"birlik": "atli_okcu", "mal": "deri", "ad": "Atlı okçular", "tarif": "Eyer ve sadak derisiyle yaşayan boylar"},
	{"birlik": "okcu", "mal": "kereste", "ad": "Uzun yaylılar", "tarif": "Göl ormanlarının yay ağacı"},
	{"birlik": "piyade", "mal": "balik", "ad": "Kalkan duvarı", "tarif": "Tuzlu balıkla kış geçiren kıyı savaşçıları"},
	{"birlik": "piyade", "mal": "silah", "ad": "Ağır piyade", "tarif": "Volkan demircilerinin iki elli kılıçları"},
	{"birlik": "", "mal": "kumas", "ad": "Karma ordu", "tarif": "Ticaret yollarıyla beslenen disiplinli lejyonlar"},
]

static func uzmanlik(k: int) -> Dictionary:
	if k < 0 or k >= UZMANLIK.size():
		return {}
	return UZMANLIK[k]

## doygunluk: 0..1 (krallık pazarlarında stratejik malın hedef stoka oranı, 1'de kırpılır)
static func bonus(k: int, tur: String, doygunluk: float) -> float:
	var u := uzmanlik(k)
	if u.is_empty() or not is_finite(doygunluk):
		return 0.0
	var d := clampf(doygunluk, 0.0, 1.0)
	if u["birlik"] == "":
		return KARMA_BONUS * d
	return AZAMI_BONUS * d if u["birlik"] == tur else 0.0
