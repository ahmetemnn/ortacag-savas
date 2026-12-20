extends RefCounted
## Meslekler: her meslek iki beceride kademeli öğrenme çarpanı verir.
## Düşük seviyede hız artışı büyük, ustalaştıkça azalır (1.30 → 1.20 → 1.10).
## Yalnız saf veri/hesap; arayüz ve kampanya bağlantısı ayrıca yapılır.

const ADLAR := {
	"muhafiz": "Muhafız",
	"izci": "İzci",
	"tacir": "Tacir",
	"tabip": "Tabip",
}

const _BECERILER := {
	"muhafiz": ["tek_el", "mizrak"],
	"izci": ["okculuk", "binicilik"],
	"tacir": ["ticaret", "liderlik"],
	"tabip": ["hekimlik", "taktik"],
}

## Mesleğin iki becerisi (sırasıyla); geçersiz meslekte boş dizi.
static func beceriler(m: String) -> Array:
	if not _BECERILER.has(m):
		return []
	return (_BECERILER[m] as Array).duplicate()

## Meslek becerisine öğrenme çarpanı; geçersiz/ilgisiz girişte 1.0.
static func carpan(m: String, y: String, seviye: int) -> float:
	if seviye < 0 or not _BECERILER.has(m) or not (y in _BECERILER[m]):
		return 1.0
	if seviye < 25:
		return 1.30
	if seviye < 50:
		return 1.20
	return 1.10
