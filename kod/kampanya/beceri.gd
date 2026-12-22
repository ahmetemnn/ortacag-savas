extends RefCounted
## 0.71: dokuz yeni beceri (toplam 18), 48 yeni yetenek (toplam 120) ve becerilerin o anki etkisinin yazısı.
## Yeni beceriler 0'dan başlar; 0'ken hiçbir hesabı değiştirmez, eski kayıtlar aynı kalır.

const YENI := {
	"savunma": ["Savunma", "Savaşta daha çok can"],
	"atletizm": ["Atletizm", "Yolda daha az yorulma"],
	"levazim": ["Levazım", "Ordunun yiyecek tüketimi"],
	"gizlilik": ["Gizlilik", "Casusların ve pusuların başarısı"],
	"izcilik": ["İzcilik", "Haritada görüş menzili"],
	"kusatma": ["Kuşatma", "Düşman surlarının üstünlüğünü azaltma"],
	"soz": ["Söz ustalığı", "Lordları ikna etme şansı"],
	"idare": ["İdare", "Toprak ve haraç geliri"],
	"zanaat": ["Zanaat", "Teçhizat fiyatı ve işletme kârı"],
}
const PERKLER := {
	"savunma": [
		[["Kalkan omuzda", "Savaşta +10 can", "can", 10.0], ["Sıkı saf", "Savaşta asker kaybı -%5", "kayip", 0.05]],
		[["Demir irade", "Savaşta +14 can", "can", 14.0], ["Sarsılmaz", "Ordu morali +4", "moral", 4.0]],
		[["Yıkılmaz", "Savaşta +20 can", "can", 20.0], ["Can siperi", "Savaşta asker kaybı -%9", "kayip", 0.09]]],
	"atletizm": [
		[["Uzun soluk", "Yolda yorulma -%10", "yorgun", 0.1], ["Çevik adım", "Haritada hız +%2", "harita_hiz", 0.02]],
		[["Dağ keçisi", "Yolda yorulma -%15", "yorgun", 0.15], ["Demir ciğer", "Savaşta +12 can", "can", 12.0]],
		[["Yorulmaz", "Yolda yorulma -%20", "yorgun", 0.2], ["Yel ayak", "Haritada hız +%4", "harita_hiz", 0.04]]],
	"levazim": [
		[["Ölçülü kazan", "Yiyecek tüketimi -%6", "yemek", 0.06], ["Sıkı paket", "Yolda yorulma -%8", "yorgun", 0.08]],
		[["Ambar düzeni", "Yiyecek tüketimi -%8", "yemek", 0.08], ["Defterli ordu", "Asker maaşları -%5", "maas", 0.05]],
		[["Kıtlık görmüş", "Yiyecek tüketimi -%10", "yemek", 0.1], ["Büyük kamp", "Ordu sınırı +8", "ordu_siniri", 8.0]]],
	"gizlilik": [
		[["Gölgede yürüyen", "Casus başarısı +4 puan", "casus", 0.04], ["Kesik kese", "Savaş ganimeti +%8", "ganimet", 0.08]],
		[["Bin kulak", "Casus başarısı +6 puan", "casus", 0.06], ["Sessiz mevzi", "Otomatik savaşta güç +%4", "taktik_guc", 0.04]],
		[["Görünmeyen el", "Casus başarısı +8 puan", "casus", 0.08], ["Gece yürüyüşü", "Haritada hız +%4", "harita_hiz", 0.04]]],
	"izcilik": [
		[["Şahin göz", "Görüş menzili +%6", "gorus", 0.06], ["Patika bilir", "Haritada hız +%2", "harita_hiz", 0.02]],
		[["Tepeden bakan", "Görüş menzili +%8", "gorus", 0.08], ["Avlak bilir", "Yiyecek tüketimi -%6", "yemek", 0.06]],
		[["Ufkun ötesi", "Görüş menzili +%12", "gorus", 0.12], ["İzci komutan", "Otomatik savaşta güç +%6", "taktik_guc", 0.06]]],
	"kusatma": [
		[["Sur okuyan", "Düşman sur üstünlüğü -%5", "sur", 0.05], ["Lağımcı", "Savaş ganimeti +%8", "ganimet", 0.08]],
		[["Merdiven düzeni", "Düşman sur üstünlüğü -%7", "sur", 0.07], ["Kalkan çatısı", "Savaşta asker kaybı -%6", "kayip", 0.06]],
		[["Kale düşüren", "Düşman sur üstünlüğü -%10", "sur", 0.1], ["Adı surları aşan", "Savaşta kazanılan ün +%15", "un", 0.15]]],
	"soz": [
		[["Güler yüz", "Lordları ikna şansı +3 puan", "ikna", 3.0], ["Çağrıcı", "Asker toplama ücreti -%6", "asker_fiyat", 0.06]],
		[["Sözü senet", "Lordları ikna şansı +5 puan", "ikna", 5.0], ["Meydan konuşması", "Ordu morali +5", "moral", 5.0]]],
	"idare": [
		[["Doğru defter", "Toprak ve haraç geliri +%3", "vergi", 0.03], ["Yetkin kâhya", "Atölye kârı +%10", "atolye_kar", 0.1]],
		[["Usta yönetici", "Toprak ve haraç geliri +%5", "vergi", 0.05], ["Dolu kışla", "Ordu sınırı +6", "ordu_siniri", 6.0]]],
	"zanaat": [
		[["Demirci dostu", "Teçhizat alış fiyatı -%4", "esya", 0.04], ["Usta eli", "Atölye kârı +%10", "atolye_kar", 0.1]],
		[["Ocak sırrı", "Teçhizat alış fiyatı -%6", "esya", 0.06], ["Bilenmiş çelik", "Kademe yükseltme bedeli -%12", "yukseltme", 0.12]]],
}

## Becerinin puan başına etkisi: [kat sayı, azami]
const KAT := {"savunma": 0.2, "atletizm": 0.003, "levazim": 0.0012, "gizlilik": 0.001, "izcilik": 0.0016, "kusatma": 0.0012, "soz": 0.1, "idare": 0.0008, "zanaat": 0.0006}

static func deger(y: String) -> float:
	return Kampanya.yetenek_al(y) * float(KAT[y])

## Hesaplarda kullanılan çarpanlar (beceri ve yetenek birlikte)
static func yorgunluk() -> float:
	return clampf(1.0 - deger("atletizm") - Kampanya.perk("yorgun"), 0.3, 1.0)

static func yemek() -> float:
	return 1.0 - deger("levazim")

static func gorus() -> float:
	return 1.0 + deger("izcilik") + Kampanya.perk("gorus")

## Sur üstünlüğünün kalan payı; mühendisle birlikte uygulanır
static func sur() -> float:
	return clampf(1.0 - deger("kusatma") - Kampanya.perk("sur"), 0.4, 1.0)

static func ikna() -> float:
	return deger("soz") + Kampanya.perk("ikna")

static func casus() -> float:
	return deger("gizlilik") + Kampanya.perk("casus")

static func gelir() -> float:
	return 1.0 + deger("idare") + Kampanya.perk("vergi")

static func esya() -> float:
	return 1.0 - deger("zanaat") - Kampanya.perk("esya")

static func isletme() -> float:
	return 1.0 + deger("zanaat")

## Becerinin şu anki etkisi, sayı olarak (yetenek ağacı ayrı yazılır)
static func yazi(y: String) -> String:
	var l: float = Kampanya.yetenek_al(y)
	match y:
		"tek_el", "iki_el", "mizrak": return "hasar +%%%s" % _s(l * 0.4)
		"okculuk": return "ok hasarı +%%%s, sapma -%%%s" % [_s(l * 0.5), _s(l * 0.4)]
		"binicilik": return "at hızı +%%%s, at canı +%s" % [_s(l * 0.15), _s(l * 0.4)]
		"liderlik": return "ordu sınırı +%d, maaş -%%%s" % [int(l) / 4, _s(l * 0.2)]
		"ticaret": return "pazarda her iki yönde %s puan daha iyi fiyat" % _s(l * 0.06)
		"taktik": return "otomatik savaşta güç +%%%s" % _s(l * 0.4)
		"hekimlik": return "asker kaybı -%%%s, günde +%s iyileşme" % [_s(l * 0.3), _s(l * 0.1)]
		"savunma": return "savaşta +%s can" % _s(l * 0.2)
		"atletizm": return "yolda yorulma -%%%s" % _s(l * 0.3)
		"levazim": return "yiyecek tüketimi -%%%s" % _s(l * 0.12)
		"gizlilik": return "casus başarısı +%s puan, pusuya düşen düşmanın gücü -%%%s" % [_s(l * 0.1), _s(l * 0.06)]
		"izcilik": return "görüş menzili +%%%s" % _s(l * 0.16)
		"kusatma": return "düşman sur üstünlüğü -%%%s" % _s(l * 0.12)
		"soz": return "lordları ikna şansı +%s puan" % _s(l * 0.1)
		"idare": return "toprak ve haraç geliri +%%%s" % _s(l * 0.08)
		"zanaat": return "teçhizat %%%s ucuz, işletme kârı +%%%s" % [_s(l * 0.06), _s(l * 0.06)]
	return ""

static func _s(x: float) -> String:
	return ("%.1f" % x).replace(".", ",").trim_suffix(",0")

const NASIL := {
	"tek_el": "Kılıç, balta ya da topuzla vurdukça", "iki_el": "İki elli silahla vurdukça", "mizrak": "Mızrakla vurdukça", "okculuk": "Okla vurdukça",
	"binicilik": "At üstünde dövüştükçe", "liderlik": "Asker topladıkça ve ordunla kazandıkça", "ticaret": "Pazarda alıp sattıkça",
	"taktik": "Otomatik savaşlarda", "hekimlik": "Yaraların iyileştikçe", "savunma": "Meydan savaşlarında dövüştükçe",
	"atletizm": "Uzun yol yürüdükçe", "levazim": "Orduyu doyurdukça, büyük orduda daha hızlı", "gizlilik": "Casusların başardıkça ve pusu kurdukça",
	"izcilik": "Yol yürüdükçe, yeni yerler ve kalıntılar buldukça", "kusatma": "Kale ve şehir kuşattıkça, kazanınca daha çok", "soz": "Elçi yolladıkça, ikna ettikçe, anlaşma yaptıkça",
	"idare": "Toprağın oldukça ve yapı yaptırdıkça", "zanaat": "İşletmelerin çalıştıkça ve teçhizat aldıkça",
}

## Her gün: yol, sofra ve toprakla gelişenler
static func gunluk() -> void:
	var K := Kampanya
	var o: Dictionary = K.oyuncu()
	K.yetenek_kazan("levazim", minf(4.0, K.toplam(o["birlik"]) * 0.03))
	var yer: int = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size()
	K.yetenek_kazan("idare", minf(5.0, yer * 0.8))
