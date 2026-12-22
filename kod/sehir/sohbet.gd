extends RefCounted
## 0.52 şehir halkının sözleri. Özgün kural: söylentiler gerçektir. Fiyat farkı, haydut yeri, savaş,
## turnuva ve stratejik mal darlığı oyunun o anki verisinden üretilir; oyuncu duyduğuna göre davranabilir.
## Aynı gün aynı kişi aynı sözü söyler. Yerleşim ve ordulara dokunmaz (yalnız pazarlar ilk kez açılabilir).

const MENZIL := 130.0

## rol -> [unvan, selamlar]
const ROLLER := {
	"kapi": ["Kapı muhafızı", ["Kılıcın kınında kaldığı sürece hoş geldin.", "Kapı gün batımında kapanmaz ama gözümüz açık olur."]],
	"pazar": ["Pazarcı", ["Taze mal, dürüst terazi!", "Bugünün fiyatı yarına kalmaz, haberin olsun."]],
	"silahci": ["Silahçı ustası", ["Dengesi iyi bir kılıç, iki kötü kılıçtan ucuzdur.", "Eline yakışanı bul, gerisi alışkanlık."]],
	"zirhci": ["Zırhçı ustası", ["Zırhın ağırlığından yakınanlar bir daha gelmez. Ya alışırlar ya da...", "Halkaları kendim örerim, tek tek."]],
	"demirci": ["Demirci ustası", ["Ocak sönmeden konuşalım.", "Demir ne kadar dövülürse o kadar dürüst olur."]],
	"han": ["Hancı", ["Çorba sıcak, yatak kuru, laf bedava.", "Yol yorgunu yüzden belli olur. Otur bakalım."]],
	"ahir": ["Seyis", ["Atın gözüne bak, dişine sonra bakarsın.", "Katır inatçıdır ama yükü yarı yolda bırakmaz."]],
	"arena": ["Arena ustası", ["Kum her kanı içer, kimin olduğuna bakmaz.", "Seyirci cesareti sever, ama kazananı hatırlar."]],
	"saray": ["Teşrifatçı", ["Çizmelerini sil, sesini alçalt.", "Huzura çıkacaksan kısa ve açık konuş."]],
	"kisla": ["Çavuş", ["Gönüllü çok, dayanan az.", "Talim meydanında ter, savaşta kan demektir."]],
	"liman": ["Liman reisi", ["Rüzgâr dönmeden yüklemek lazım.", "Deniz borç tanımaz."]],
	"yoksul": ["Mahalle büyüğü", ["Buraya pek uğrayan olmaz.", "Surun içindeyiz ama sofranın dışındayız."]],
	"zindan": ["Zindancı", ["Anahtarlar bende, umut kapıda kalır.", "Bağıran çok olur, dinleyen olmaz."]],
	"koy_kapi": ["Köy yolu", ["Yolun açık olsun yolcu.", "Köyün kapısı yok, gönlü var."]],
	"muhtar": ["Muhtar", ["Köy küçük, derdi büyük. Gel otur.", "Ben kırk yıldır bu çeşmenin başındayım."]],
	"tarla": ["Çiftçi", ["Toprak yalan söylemez, ne verirsen onu verir.", "Göğe bakmadan söz vermem."]],
	"agil": ["Çoban", ["Kurt dumanlı havayı sever, çeteler de.", "Her birinin adını bilirim."]],
	"degirmen": ["Değirmenci", ["Taş döndükçe ekmek var.", "Rüzgâr bedava, un değil."]],
	"koylu": ["Köylü", ["Yolcunun duası kabul olur derler.", "Tarladan geliyorum, hâlim yok ama buyur.", "Hayırlı günler."]],
	"yoldas": ["Yoldaşın", ["Buradayım."]],
	"asker": ["Asker", ["Buyur komutanım."]],
	"sifaci": ["Sargıcı", ["Sessiz konuş, uyuyanlar var."]],
	"talimci": ["Talim çavuşu", ["Kalkanı yukarı! Sana demedim komutanım."]],
	"ambarci": ["Aşçıbaşı", ["Kepçe benim, söz de benim."]],
	"nobetci": ["Nöbetçi", ["Karanlıkta her çalı düşmandır."]],
	"halk": ["Kasabalı", ["Acelem var ama söyle.", "Hayırlı günler yolcu.", "Seni daha önce gördüm mü?"]],
}

static func unvan(rol: String) -> String:
	return ROLLER.get(rol, ROLLER["halk"])[0]

static func selam(y: Dictionary, rol: String, kisi: int) -> String:
	var l: Array = ROLLER.get(rol, ROLLER["halk"])[1]
	return l[_sayi(y, kisi, 1) % l.size()]

static func _sayi(y: Dictionary, kisi: int, tuz: int) -> int:
	return absi(hash([y["ad"], Kampanya.gun(), kisi, tuz]))

static func soylenti(y: Dictionary, kisi: int) -> String:
	var l := soylentiler(y)
	return l[_sayi(y, kisi, 2) % l.size()]

## O gün bu şehirde dolaşan bütün gerçek haberler (en az bir).
static func soylentiler(y: Dictionary) -> Array[String]:
	var K := Kampanya
	var s: Array[String] = []
	var p: Vector2 = y["konum"]
	var k: int = K.yer_krallik(y)
	# En kârlı mal
	var en := {}
	for z in K.yerlesimler:
		if is_same(z, y) or z["tur"] != "sehir" or p.distance_to(z["konum"]) > MENZIL or K.oyuncuya_dusman(K.yer_krallik(z)) or K.Ticaret.pazar_engeli(z) != "":
			continue
		for m in K.MALLAR:
			if y["tur"] == "koy" and not K.alinabilir(y, m):
				continue
			var kar: int = K.satis_fiyati(z, m) - K.alis_fiyati(y, m)
			if kar > 0 and kar > int(en.get("kar", 0)):
				en = {"kar": kar, "mal": K.MALLAR[m][0], "yer": z["ad"]}
	if not en.is_empty():
		s.append("%s buradan alınıp %s pazarında satılsa birim başına %d altın bırakıyormuş." % [en["mal"], en["yer"], en["kar"]])
	if y["tur"] == "koy":
		s.append_array(_koy_haberi(y))
	# En yakın haydut
	var hd := {}
	var hm := 45.0
	for o in K.ordular:
		if o["tur"] == "haydut" and (o["konum"] as Vector2).distance_to(p) < hm:
			hm = (o["konum"] as Vector2).distance_to(p)
			hd = o
	if not hd.is_empty():
		s.append("%s yönünde %d kişilik bir çete görülmüş: %s." % [yon(hd["konum"] - p), K.toplam(hd["birlik"]), hd["ad"]])
	else:
		s.append("Çevredeki yollar şu sıra sakin, çeteden söz eden yok.")
	# Savaş
	var dus: Array = []
	for j in K.krallik_listesi():
		if j != k and k >= 0 and K.savasta(k, j):
			dus.append(K.kr(j)["ad"])
	if dus.is_empty():
		s.append("Savaş yok, herkesin yüzü gülüyor.")
	else:
		s.append("%s ile savaş sürüyor. Analar oğullarını saklıyor." % " ve ".join(dus))
	# Turnuva
	for z in K.yerlesimler:
		if z["tur"] == "sehir" and p.distance_to(z["konum"]) < MENZIL and K.turnuva_var_mi(z):
			s.append("%s turnuva düzenliyormuş." % ("Bizim arena" if is_same(z, y) else z["ad"] + " şehri"))
			break
	# Kaynak bağı
	if k >= 0 and k < K.KRALLIKLAR.size():
		var u: Dictionary = Kultur.uzmanlik(k)
		var d := K.kultur_doygunlugu(k)
		var mal: String = K.MALLAR[u["mal"]][0]
		if d < 0.6:
			s.append("Ambarlarda %s azalmış. %s eski gücünde değil diyorlar." % [mal.to_lower(), u["ad"]])
		elif d > 0.9:
			s.append("Ambarlar %s dolu. %s hiç bu kadar hazırlıklı olmamıştı." % [mal.to_lower(), u["ad"]])
	return s

## Köyün kendi derdi: ekin, kuraklık, baskın, sürü ve oyuncuya bakışı.
static func _koy_haberi(y: Dictionary) -> Array[String]:
	var K := Kampanya
	var Koy := K.KoyYasami
	var k: Dictionary = Koy.hazirla(y)
	var s: Array[String] = []
	if Koy.kurak_mi(y["konum"], K.gun()):
		s.append("Kuyular çekildi. %s" % ("Neyse ki yeni kuyu tuttu." if Koy.kuyu_var(y) else "Bir kuyu açtıran olsa köy kurtulur."))
	elif float(k["ekin"]) >= Koy.HASAT_ESIK:
		s.append("Başaklar altın gibi. Hasat eli bekliyor.")
	if float(k["hasar"]) >= 5.0:
		s.append("Çete geldi, evleri yaktı. Damı olmayan komşularımız ahırda yatıyor.")
	if Koy.guven(y) >= Koy.GUVEN_DOST:
		s.append("Senin için burada kapı çalmaya gerek yok, içeri gir.")
	elif Koy.guven(y) < 15.0:
		s.append("Muhtar adını duyunca yüzünü ekşitiyor.")
	return s

static func yon(v: Vector2) -> String:
	if v.length_squared() < 0.0001:
		return "Yakın"
	return ["Doğu", "Güneydoğu", "Güney", "Güneybatı", "Batı", "Kuzeybatı", "Kuzey", "Kuzeydoğu"][posmod(roundi(v.angle() / (PI / 4)), 8)]
