extends RefCounted
## Oylama: konseyin üç üyesinin (halk temsilcisi, komutan, hazinedar) bir
## yasaya verdiği evet/hayır oyları. Saf fonksiyonlar; durum tutmaz.
## Kullanım: const Oylama := preload("res://kod/kampanya/oylama.gd")
##           var o := Oylama.oylar("sefer", destek, savasta, varis)
##           # o == [halk_temsilcisi, komutan, hazinedar] (bool)
## Yasayı öneren üye (halk -> halk temsilcisi, sefer -> komutan,
## hazine -> hazinedar) her zaman evet der. Diğer ikisi halk desteği
## kendi eşiğine ulaşınca ikna olur; eşik savaşa ve varis durumuna göre
## kayar. Eşikler destekten bağımsız olduğundan destek artınca oy kaybı
## olmaz. Her yasada en az bir üyenin eşiği 80 ve altında olduğundan
## 80 destekte yasa çoğunlukla geçer; tüm eşikler 0'ın üstündedir.

const HALK_TEMSILCISI := 0
const KOMUTAN := 1
const HAZINEDAR := 2

## Yasa -> öneren üye.
const ONEREN := {"halk": HALK_TEMSILCISI, "sefer": KOMUTAN, "hazine": HAZINEDAR}

## Yasa -> üye -> [taban eşik, savaştayken kayma, varis varken kayma].
## Halk yasası: komutan savaşta askerden kısılacak diye direnir, hazinedar
##   varis varken uzun vadeli harcamaya biraz daha temkinlidir.
## Sefer yasası: savaş halkı da hazineyi de seferberliğe yatkın kılar;
##   varis varken halk hanedanı tehlikeye atmaktan çekinir, hazinedar ise
##   veraset güvencesiyle borçlanmaya daha yatkındır.
## Hazine yasası: savaşta herkes kesenin dolmasını ister; varis varken
##   halk istikrara güvenir, komutan ise ordunun payından korkar.
const ESIKLER := {
	"halk": {
		KOMUTAN: [70, 20, -5],
		HAZINEDAR: [60, 10, 5],
	},
	"sefer": {
		HALK_TEMSILCISI: [75, -25, 10],
		HAZINEDAR: [80, -10, -15],
	},
	"hazine": {
		HALK_TEMSILCISI: [85, -10, -10],
		KOMUTAN: [65, -20, 10],
	},
}

## Üç üyenin oyları sırayla [halk temsilcisi, komutan, hazinedar].
## destek 0..100 aralığına sıkıştırılır. Bilinmeyen yasada üç false.
static func oylar(yasa: String, destek: int, savasta: bool, varis: bool) -> Array:
	var sonuc := [false, false, false]
	if not ONEREN.has(yasa):
		return sonuc
	var d := clampi(destek, 0, 100)
	sonuc[ONEREN[yasa]] = true
	var tablo: Dictionary = ESIKLER[yasa]
	for uye in tablo:
		var e: Array = tablo[uye]
		var esik: int = e[0] + (e[1] if savasta else 0) + (e[2] if varis else 0)
		sonuc[uye] = d >= esik
	return sonuc
