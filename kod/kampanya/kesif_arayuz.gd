extends RefCounted
## 0.54 keşif pencereleri: yol olayları, kalıntılar ve haydut kampları. Durum tutmaz; HaritaArayuz üzerinden çizer.

const Kesif := preload("res://kod/kampanya/kesif.gd")

static func _sonuc(a: HaritaArayuz, baslik: String, metin: String) -> void:
	Kampanya.kaydet()
	a._pencere_ac(baslik, metin, [["Devam et", a._pencere_kapat]], 11.0)

static func olay_ac(a: HaritaArayuz, e: Dictionary) -> void:
	var d: Array = []
	var not_ := ""
	for i in e["secenekler"].size():
		var s: Dictionary = e["secenekler"][i]
		var h := Kesif.secim_engeli(s["etki"])
		if h != "":
			not_ += "\n(%s: %s)" % [s["metin"], h]
			continue
		var no: int = i
		d.append([s["metin"] + (" · şans %%%d" % int(s["sans"]) if s.has("sans") else ""), func(): _sonuc(a, e["baslik"], Kesif.olay_uygula(e, no))])
	a._pencere_ac(e["baslik"], String(e["metin"]) + not_, d, 13.0)

static func nokta_ac(a: HaritaArayuz, n: Dictionary) -> void:
	var tur: Array = Kesif.TURLER[n["tur"]]
	if Kesif.nokta_secildi(n):
		a._pencere_ac(n["ad"], _gecmis(n), [["Ayrıl", a._pencere_kapat]], 10.0)
		return
	var d: Array = []
	var not_ := ""
	var l: Array = Kesif.SECIMLER[n["tur"]]
	for i in l.size():
		var h := Kesif.secim_engeli(l[i][2])
		if h != "":
			not_ += "\n(%s: %s)" % [l[i][0], h]
			continue
		var no: int = i
		d.append([l[i][0] + (" · şans %%%d" % int(l[i][3]) if l[i].size() >= 6 else ""), func(): _sonuc(a, n["ad"], Kesif.nokta_sec(n, no))])
	d.append(["Şimdilik ayrıl", a._pencere_kapat])
	a._pencere_ac(n["ad"], "%s\n\nBu yer hakkında yalnız bir kez karar verebilirsin.%s" % [TARIF[n["tur"]], not_], d, 13.0)

const TARIF := {
	"harabe": "Çatısı çökmüş, duvarları sarmaşığa teslim. Avlunun ortasında mahzene inen bir merdiven görünüyor.",
	"hoyuk": "Düzlüğün ortasında elle yığılmış gibi duran yuvarlak bir tepe. Yaşlı askerler başlıklarını çıkardı.",
	"magara": "Kayanın içinden soğuk bir nefes geliyor. Ağzında eski bir ateşin külü var.",
	"maden": "Kirişleri eğrilmiş bir ocak. Arabalar devrilmiş, cevherin bir kısmı hâlâ yerinde.",
	"kule": "Yarısı yıkılmış bir gözetleme kulesi. Tepesinden bütün yollar görünüyor.",
	"gemi": "Karnı yarılmış bir gemi kumsalda yan yatıyor. Dalgalar ambar kapağını dövüyor.",
	"koru": "Gövdeleri üç adamın saramayacağı ağaçlar. Dallarına soluk kumaş parçaları bağlanmış.",
	"savas_alani": "Otların arasında pas ve kemik. Burada kimin kazandığını bilen kalmamış.",
	"kervansaray": "Kapısı sökülmüş, kuyusu sağlam. Duvardaki yazıya göre bir zamanlar yüz deve ağırlarmış.",
}

static func _gecmis(n: Dictionary) -> String:
	var i := int(Kesif.durum()["nokta"][n["no"]]["secim"])
	if n["tur"] == "kule" and i == 0:
		return "Nöbetçilerin selam veriyor. Çevreden geçen ordular haritana işleniyor."
	if n["tur"] == "kervansaray" and i == 0:
		return "Ocağı yanıyor. Kervanların burada konaklıyor, kârları arttı."
	return "Burada yapacak bir şey kalmadı. Bir zamanlar şöyle karar vermiştin: %s." % String(Kesif.SECIMLER[n["tur"]][i][0]).to_lower()

static func kamp_ac(a: HaritaArayuz, k: Dictionary) -> void:
	var K := Kampanya
	if K.statu == "haydut":
		a._pencere_ac("Haydut kampı", "Ateşin başındakiler seni tanıyor. Bir tas çorba uzatıyorlar." + ("" if K.Kanun.yandas_engeli() == "" else "\n\n" + K.Kanun.yandas_engeli()), ([["Benimle gelin", func():
			var h: String = K.Kanun.yandas_al()
			K.kaydet()
			a._pencere_kapat()
			a.kisa_mesaj(h if h != "" else "Yedi kişi peşine takıldı", 3.0)]] if K.Kanun.yandas_engeli() == "" else []) + [["Ayrıl", a._pencere_kapat]], 10.0)
		return
	var n := Kesif.kamp_mevcudu(k)
	a._pencere_ac("Haydut kampı", "Kuytuda çadırlar, ortada tüten bir ateş. Yaklaşık %d haydut var, sen %d kişisin.\n\nKamp yıkılırsa çevreden çete çıkmaz. %d gün sonra başkaları yerleşebilir." % [n, K.toplam(K.oyuncu()["birlik"]), Kesif.KAMP_DONUS], [
		["Saldır", func():
			a._pencere_kapat()
			a.karsilasma_ac(Kesif.kamp_ordusu(k))],
		["Uzaklaş", a._pencere_kapat]], 12.0)

## Yoldaş öyküsü: sırası gelen bölüm
static func yoldas_ac(a: HaritaArayuz, sira: Dictionary) -> void:
	var x: Dictionary = sira["yoldas"]
	var b: Dictionary = sira["bolum"]
	var d: Array = []
	var not_ := ""
	for i in b["secenekler"].size():
		var s: Dictionary = b["secenekler"][i]
		var h := Kesif.secim_engeli(s["etki"])
		if h != "":
			not_ += "\n(%s: %s)" % [s["metin"], h]
			continue
		var no: int = i
		d.append([s["metin"], func(): _sonuc(a, b["baslik"], Kampanya.Yoldas.oyku_sec(x, no))])
	a._pencere_ac(b["baslik"], "%s\n\n%s" % [x["ad"], b["metin"]] + not_, d, 13.0)
