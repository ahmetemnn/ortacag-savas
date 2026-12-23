class_name Talim
extends RefCounted
## Rehberli eğitimin adımları. Her adım basılacak düğmeyi ekranda gösterir.
## [kimlik, gösterilecek düğme, dokunmatik metin, klavye metni]
const ADIMLAR := [
	["yuru", "joystick", "Parmağını halkaya koy, ileri sürükle ve yürü", "W A S D ile yürü"],
	["bak", "bakis", "Ekranın boş yerinde parmağını yana sürükle, etrafına bak", "Fareyi oynat, etrafına bak"],
	["blok", "blok", "BLOK düğmesini basılı tut, kalkanını kaldır", "Sağ tuşu basılı tut, kalkanını kaldır"],
	["vur", "saldiri", "SALDIR düğmesini tut, sonra bırak. Uzun tutarsan daha sert vurursun", "Sol tuşu tut, sonra bırak. Uzun tutarsan daha sert vurursun"],
	["yon", "saldiri", "SALDIR düğmesini tutarken yana kaydır, başka yönden vur", "Sol tuşu tutarken fareyi yana oynat, başka yönden vur"],
	["tekme", "tekme", "TEKME düğmesine bas. Kalkanının ardına saklanan rakibi sendeletir", "E ile tekme at. Kalkanının ardına saklanan rakibi sendeletir"],
	["isabet", "saldiri", "Rakip geliyor! Darbesini blokla, sonra vur", "Rakip geliyor! Darbesini blokla, sonra vur"],
]
const SON := 7
const BAKIS_ACISI := 0.8  # radyan

static func metin(adim: int, dokunmatik: bool) -> String:
	if adim >= SON:
		return "Talim tamam. Şimdi düelloyu kazan"
	return "%d/%d · %s" % [adim + 1, SON, ADIMLAR[adim][2 if dokunmatik else 3]]

static func kimlik(adim: int) -> String:
	return ADIMLAR[adim][0] if adim < SON else ""

static func dugme(adim: int) -> String:
	return ADIMLAR[adim][1] if adim < SON else ""
