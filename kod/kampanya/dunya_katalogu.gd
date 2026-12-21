class_name DunyaKatalogu
extends RefCounted
## OC-0043: Dünya haritası için özgün kültürel yer/lord adları ve deterministik konum seçici.
## Saf veri + saf fonksiyon: sahne, global RNG, durum ve girdi değişikliği yok.
## Mevcut Kampanya.YER_ADLARI / LORDLAR değişmez; burada yalnız EK adlar vardır.
## Kültür sırası Kampanya.KRALLIKLAR ile aynıdır (0 Aldrenhal ... 7 Halvenia).

const SEHIR_HEDEF := 4
const KALE_HEDEF := 6
const KOY_HEDEF := 15
const LORD_HEDEF := 13
const BAGIMSIZ_HEDEF := 12

const SEHIRLER := [
	["Wenthorpe", "Kingsmarch"],
	["Vargholm", "Eldrakar"],
	["Dar Nuwas", "Qasr Alim"],
	["Kurultay Kalesi", "Boztepe"],
	["Aelindor", "Sylvanthe"],
	["Havnarvik", "Brimsholm"],
	["Ashenhold", "Pyrelith"],
	["Marcellia", "Augustara"],
]
const KALELER := [
	["Ironwatch", "Stonehelm", "Greyfort", "Blackmere Keep"],
	["Bjornvarth", "Steinkel", "Ulfsborg", "Valdrak"],
	["Hisn Rashid", "Burj Samar", "Qalat Zeyn", "Dhar Ilmun"],
	["Demirkurt", "Taşoba", "Kayabaşı", "Çelikyurt"],
	["Thalessar", "Vaelwatch", "Oakenspire", "Nimriel Keep"],
	["Skjoldvarn", "Tyrholm", "Grimnes", "Stalvik"],
	["Gorthakar", "Brimstead", "Obsidara", "Kragmaw"],
	["Castrum Aurum", "Fortis Nova", "Legiona", "Turris Alba"],
]
const KOYLER := [
	["Appleby", "Cobbleton", "Fernley", "Hollowby", "Marlow End", "Nettlecombe", "Oakhurst", "Pelham", "Quillby", "Rowanford", "Stanwick", "Tuddley"],
	["Aurvik", "Bergdal", "Dyrnes", "Eikvang", "Fjordal", "Gaupvik", "Hasselvik", "Isdal", "Jotnes", "Kvernvik", "Lunddal", "Myrvang"],
	["Ain Zahra", "Bir Nahal", "Dar Faris", "Hamra", "Jabal Noor", "Khalil", "Marj Aziz", "Nakhla", "Rimal", "Sidi Marwan", "Tayba", "Wadi Rum Kadim"],
	["Akyazı", "Bozkır", "Çayırlı", "Dumlupınar Obası", "Eşkıyalık", "Gökçeören", "Havuzlu", "Kumsarı", "Otlukbel", "Ayazlı", "Tatlıdere", "Yaylacık"],
	["Aelwyn", "Brightbough", "Cedarmoor", "Dewlinden", "Evenfall", "Faelorn", "Glimmerfen", "Hazelwyn", "Ivywood", "Larkspire", "Moonmeadow", "Windrill"],
	["Ålvik", "Bakkenes", "Dalsund", "Eyrarvik", "Fiskeby", "Gullsund", "Havgard", "Isnes", "Kelpvik", "Lofoten Ra", "Mjolnes", "Nordskjer"],
	["Ashfen", "Cindermoor", "Dusthollow", "Embersand", "Flarewick", "Gloamrift", "Hexvar", "Ironash", "Magmara", "Nethergrove", "Pitchmoor", "Soothwell"],
	["Agrippa Vicus", "Bellona", "Campania Minor", "Domitra", "Euphrona", "Florenta", "Gallinara", "Hortensia", "Illyria Nova", "Julianum", "Laurentia", "Minerva Vicus"],
]
## Mevcut üç lord (indeks 0-2) korunur; bunlar indeks 3'ten itibaren 10 yeni ad.
const LORD_EKLERI := [
	["Lord Aldwyn", "Leydi Maribel", "Sör Osric", "Lord Percival", "Leydi Isolde", "Sör Godwin", "Lord Harlan", "Leydi Edith", "Sör Tobias", "Lord Wystan"],
	["Jarl Ragnar Eldr", "Hild", "Gunnar", "Ingrith", "Sven Kolbein", "Thyra", "Orm", "Yrsa", "Bjorn Stalfast", "Eira"],
	["Emir Jamal", "Safiya", "Idris", "Layla Banu", "Yazid", "Mariam", "Tariq", "Zubayda", "Hakim", "Rasha"],
	["Alp Temür", "Börte Hatun", "Çağan Bey", "Aysel Hatun", "Bumin", "Gülsün", "Yağmur Bey", "Tuğrul", "Altan Bey", "Umay Hatun"],
	["Lord Faelar", "Mirael", "Sindarion", "Lethiel", "Aranwe", "Eluned", "Galadrim", "Nimue", "Taelor", "Ilvaren"],
	["Jarl Eirik Sjø", "Gudrun", "Halfdan", "Ragna", "Sigurd Skarv", "Thora", "Ulfar", "Vigdis", "Arnbjorn", "Solveig"],
	["Lord Zhaltar", "Ravenna Kor", "Malgoth", "Nyssara", "Dreven", "Skarleth", "Ixmorr", "Vessara", "Thaug", "Orlaith"],
	["Konsül Marcellus", "Valeria", "Lucius Fabian", "Aurelia", "Titus Gracchus", "Cornelia", "Decimus", "Octavia", "Flavian", "Portia"],
]
const BAGIMSIZ := [
	"Serbest Liman", "Gümüş Geçit", "Kervansaray Kuyusu", "Sisli Adacık", "Taş Köprü Pazarı", "Yedi Çınar",
	"Tuz Yolu Hanı", "Kızıl Kayalık", "Rüzgâr Dibi", "Altın Vadi", "Sazlık Kalesi", "Kurt Geçidi",
]

static func yer_adlari(k: int, tur: String) -> Array[String]:
	var kaynak: Array
	match tur:
		"sehir": kaynak = SEHIRLER
		"kale": kaynak = KALELER
		"koy": kaynak = KOYLER
		_: return _bos()
	if k < 0 or k >= kaynak.size():
		return _bos()
	var s: Array[String] = []
	for a in kaynak[k]:
		s.append(a)
	return s

static func lord_adlari(k: int) -> Array[String]:
	if k < 0 or k >= LORD_EKLERI.size():
		return _bos()
	var s: Array[String] = []
	for a in LORD_EKLERI[k]:
		s.append(a)
	return s

static func bagimsiz_adlari() -> Array[String]:
	var s: Array[String] = []
	for a in BAGIMSIZ:
		s.append(a)
	return s

## Adaylardan geçerli olanları merkeze yakınlığa göre (eşitlikte x, sonra y) sıralar ve
## aç gözlü seçer: her seçilen, önceki seçilenlere ve mevcutlara >= min_mesafe uzakta olur.
## Geçersiz (NaN/sonsuz) aday-mevcut-merkez, negatif/NaN/sonsuz min_mesafe veya boş girdide [] döner.
static func konum_sec(adaylar: Array[Vector2], mevcut: Array[Vector2], merkez: Vector2, min_mesafe: float) -> Array[Vector2]:
	var sonuc: Array[Vector2] = []
	if adaylar.is_empty() or not _sonlu(merkez) or not is_finite(min_mesafe) or min_mesafe < 0.0:
		return sonuc
	var yerler: Array[Vector2] = []
	for m in mevcut:
		if _sonlu(m):
			yerler.append(m)
	var gecerli: Array[Vector2] = []
	for a in adaylar:
		if _sonlu(a):
			gecerli.append(a)
	gecerli.sort_custom(func(p: Vector2, q: Vector2) -> bool:
		var dp := p.distance_squared_to(merkez)
		var dq := q.distance_squared_to(merkez)
		if dp != dq:
			return dp < dq
		if p.x != q.x:
			return p.x < q.x
		return p.y < q.y)
	for a in gecerli:
		var uygun := true
		for y in yerler:
			if a.distance_to(y) < min_mesafe:
				uygun = false
				break
		if uygun:
			sonuc.append(a)
			yerler.append(a)
	return sonuc

static func _sonlu(v: Vector2) -> bool:
	return is_finite(v.x) and is_finite(v.y)

static func _bos() -> Array[String]:
	var s: Array[String] = []
	return s
