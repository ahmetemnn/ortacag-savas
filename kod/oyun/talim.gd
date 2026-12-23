class_name Talim
extends RefCounted
## Rehberli eğitimin adımları. Her adım basılacak düğmeyi ekranda gösterir.
## [kimlik, gösterilecek düğme, dokunmatik metin, klavye metni]
const ADIMLAR := [
	["yuru", "joystick", "Parmağını halkaya koy, ileri sürükle ve yürü", "W A S D ile yürü"],
	["bak", "bakis", "Ekranın boş yerinde parmağını yana sürükle, etrafına bak", "Fareyi oynat, etrafına bak"],
	["blok", "blok", "BLOK düğmesini basılı tut, kalkanını kaldır", "Sağ tuşu basılı tut, kalkanını kaldır"],
	["vur", "saldiri", "SALDIR düğmesini tut, sonra bırak. Uzun tutarsan daha sert vurursun", "Sol tuşu tut, sonra bırak. Uzun tutarsan daha sert vurursun"],
	["yon", "saldiri", "SALDIR düğmesine basar basmaz yana kaydır, vuruşun yönünü sen seç", "Sol tuşa basar basmaz fareyi yana oynat, vuruşun yönünü sen seç"],
	["tekme", "tekme", "TEKME düğmesine bas. Kalkanının ardına saklanan rakibi sendeletir", "E ile tekme at. Kalkanının ardına saklanan rakibi sendeletir"],
	["sahte", "blok", "SALDIR düğmesini basılı tut, bırakmadan BLOK düğmesine dokun: rakip boşa gard alır", "Sol tuşu basılı tut, bırakmadan sağ tuşa bas: rakip boşa gard alır"],
	["isabet", "saldiri", "Rakip geliyor! Darbesini blokla, sonra vur", "Rakip geliyor! Darbesini blokla, sonra vur"],
	["karsi", "saldiri", "Darbe inmeden hemen önce BLOK'a bas. SALDIR parlayınca hemen vur", "Darbe inmeden hemen önce sağ tuşa bas, sonra hemen vur"],
]
const SON := 9
const BAKIS_ACISI := 0.8  # radyan

static func metin(adim: int, dokunmatik: bool) -> String:
	if adim >= SON:
		return "Talim tamam. Şimdi düelloyu kazan"
	var m: String = ADIMLAR[adim][2 if dokunmatik else 3]
	if dokunmatik and Ayarlar.blok_kilit and ADIMLAR[adim][0] == "blok":
		m = "BLOK düğmesine dokun, kalkanını kaldır"
	return "%d/%d · %s" % [adim + 1, SON, m]

static func kimlik(adim: int) -> String:
	return ADIMLAR[adim][0] if adim < SON else ""

static func dugme(adim: int) -> String:
	return ADIMLAR[adim][1] if adim < SON else ""
