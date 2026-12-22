extends RefCounted
## 0.73 lordların hafızası: saygı, korku, güven, anılar, rakiplik, verilen sözler ve konuşmalar.
## Durum Kampanya.hafiza sözlüğünde, lord adına göre. Hiç karşılaşılmamış lordun kaydı yoktur ve
## hiçbir hesabı değiştirmez; eski kayıtlar boş hafızayla açılır.

const SOZ_AZAMI := 3
const SOZ_ARA := 25          # aynı lorda yeni söz için
const LAF_TAVAN := 25.0      # bedava konuşma saygı ve güveni bundan öteye taşımaz
const KONUS_ARA := 3
const RAKIP_YENGI := 3
const ANI_AZAMI := 5

## Olay: [saygı, korku, güven, lordun ağzından]
const OLAYLAR := {
	"yendin": [5, 10, 0, "Ordumu dağıttığın günü unutmadım."],
	"yendi": [-5, -10, 0, "Son karşılaşmamızda sırtını gördüm."],
	"esir": [0, 8, -2, "Zincirlerinin soğuğunu hâlâ bileklerimde duyarım."],
	"saldin": [14, -4, 14, "Beni karşılıksız serbest bıraktın. Bu borç bende yazılı."],
	"agirladin": [18, -6, 18, "Sofranda düşmanın değil konuğun gibi oturdum."],
	"fidye": [-2, 0, 2, "Özgürlüğümün fiyatını kuruşuna kadar ödedim."],
	"toprak": [-8, 10, -8, "Evimin kapısında senin sancağın duruyor."],
	"yagma": [-12, 6, -8, "Köylülerimin yaktığın ambarını gördüm."],
	"soz_tuttun": [10, 0, 18, "Sözünü tuttun. Bunu herkes yapmaz."],
	"soz_bozdun": [-15, 0, -30, "Verdiğin sözü bir kez duydum, bir daha inanmam."],
	"armagan": [4, 0, 5, "Yolladığın armağan hâlâ masamda duruyor."],
	"tehdit": [-5, 8, -4, "Beni korkutmaya çalıştığın gün aklımda."],
}

## Söz: [ad, açıklama, süre, sonuç]
const SOZLER := {
	"dokunma": ["Toprağına dokunmam", "Yirmi beş gün boyunca ona ve kalelerine saldırmazsın.", 25],
	"altin": ["Altın yollarım", "On beş gün içinde yüz elli altın ödersin.", 15],
	"dusman": ["Düşmanını yenerim", "Yirmi beş gün içinde onun savaştığı bir krallığın ordusunu yenersin.", 25],
}
const SOZ_ALTIN := 150

static func durum() -> Dictionary:
	return Kampanya.hafiza

static func _s(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func dogrula(v) -> Dictionary:
	var d := {}
	if not v is Dictionary:
		return d
	var g: int = Kampanya.gun()
	for ad in v:
		var x = v[ad]
		if not ad is String or not x is Dictionary or d.size() >= 160:
			continue
		var t := _bos()
		for a in ["saygi", "korku", "guven"]:
			t[a] = _s(x.get(a), -100, 100, 0)
		t["yengi"] = int(_s(x.get("yengi"), 0, 99, 0))
		t["konus"] = int(_s(x.get("konus"), -99, g, -99))
		t["soz_gun"] = int(_s(x.get("soz_gun"), -99, g, -99))
		if x.get("ani") is Array:
			for n in x["ani"].slice(0, ANI_AZAMI):
				if n is Array and n.size() == 2 and OLAYLAR.has(n[0]):
					t["ani"].append([n[0], int(_s(n[1], 0, g, 0))])
		var s = x.get("soz")
		if s is Dictionary and SOZLER.has(s.get("tur")):
			t["soz"] = {"tur": s["tur"], "bitis": int(_s(s.get("bitis"), 0, g + 60, g)), "tamam": s.get("tamam") is bool and s["tamam"]}
		d[ad] = t
	return d

static func _bos() -> Dictionary:
	return {"saygi": 0.0, "korku": 0.0, "guven": 0.0, "yengi": 0, "konus": -99, "soz_gun": -99, "ani": [], "soz": {}}

## Kaydı yoksa boş (salt okunur) değer
static func bak(ad: String) -> Dictionary:
	return Kampanya.hafiza.get(ad, _bos())

static func _kayit(ad: String) -> Dictionary:
	if not Kampanya.hafiza.has(ad):
		Kampanya.hafiza[ad] = _bos()
	return Kampanya.hafiza[ad]

static func tanir(ad: String) -> bool:
	return Kampanya.hafiza.has(ad)

# ---------------------------------------------------------------- anılar

static func oldu(ad: String, ne: String, kat := 1.0) -> void:
	if ad == "" or ad == "Sen" or not OLAYLAR.has(ne):
		return
	var x := _kayit(ad)
	var o: Array = OLAYLAR[ne]
	# Aynı olay üst üste yaşandıkça etkisi azalır
	var once: int = x["ani"].filter(func(n): return n[0] == ne and Kampanya.gun() - int(n[1]) < 30).size()
	var c := kat / (1.0 + once)
	var h: String = Kampanya.Soylular.huy(ad)
	x["saygi"] = clampf(float(x["saygi"]) + o[0] * c * (1.5 if h == "gururlu" else 1.0), -100, 100)
	x["korku"] = clampf(float(x["korku"]) + o[1] * c * (0.5 if h == "savasci" else 1.0), 0, 100)
	x["guven"] = clampf(float(x["guven"]) + o[2] * c * (1.3 if h == "sadik" else 1.0), -100, 100)
	x["ani"].push_front([ne, Kampanya.gun()])
	while x["ani"].size() > ANI_AZAMI:
		x["ani"].pop_back()
	if ne == "yendin":
		x["yengi"] = int(x["yengi"]) + 1
		if int(x["yengi"]) == RAKIP_YENGI and not _lord(ad).is_empty() and int(_lord(ad)["krallik"]) != Kampanya.OYUNCU_K:
			Kampanya.haber("Gün %d: %s seni rakibi ilan etti. Üç yenilgi bir yemine döndü." % [Kampanya.gun(), ad])

static func rakip(ad: String) -> bool:
	return int(bak(ad)["yengi"]) >= RAKIP_YENGI and float(bak(ad)["saygi"]) < 40.0

## Krallığına katılan lordun eski hesabı kapanır
static func katildi(ad: String) -> void:
	if tanir(ad):
		_kayit(ad)["yengi"] = 0

static func _lord(ad: String) -> Dictionary:
	for o in Kampanya.ordular:
		if o["tur"] == "lord" and o["ad"] == ad:
			return o
	return {}

# ---------------------------------------------------------------- etkiler

## Lordu krallığına katma şansına puan (0..1 ölçeğinde)
static func ikna(ad: String) -> float:
	if not tanir(ad):
		return 0.0
	var x := bak(ad)
	return clampf(float(x["guven"]) * 0.0015 + float(x["saygi"]) * 0.001, -0.2, 0.2) - (0.12 if rakip(ad) else 0.0)

## Korkan lord oyuncunun ordusunu olduğundan güçlü görür, rakip gözünü karartır.
static func gozunde(ad: String) -> float:
	if not tanir(ad):
		return 1.0
	return clampf(1.0 + float(bak(ad)["korku"]) * 0.004, 1.0, 1.35) * (0.85 if rakip(ad) else 1.0)

static func ruh(ad: String) -> String:
	var x := bak(ad)
	if rakip(ad): return "rakip"
	var bagli: bool = int(_lord(ad).get("krallik", -1)) == Kampanya.OYUNCU_K
	if float(x["guven"]) <= -20.0: return "kirgin"
	if float(x["korku"]) >= 30.0 and float(x["saygi"]) < 25.0: return "korku"
	if float(x["guven"]) >= 25.0: return "dost"
	if float(x["saygi"]) >= 10.0 or float(x["guven"]) >= 10.0: return "saygi"
	if bagli: return "bagli"
	return "tanidik" if not x["ani"].is_empty() else "yabanci"

const RUHLAR := {"rakip": "Rakibin", "kirgin": "Sana kırgın", "korku": "Senden çekiniyor", "dost": "Sana güveniyor", "saygi": "Sana saygı duyuyor", "yabanci": "Seni pek tanımıyor", "tanidik": "Seni tanıyor", "bagli": "Sana yeminli"}

# ---------------------------------------------------------------- konuşma

const SELAM := {
	"rakip": ["\"Sen ha? Kılıcımı bilettiğim her gece adını andım.\"", "\"Yolumuz yine kesişti. Birimiz için bir fazla.\"", "\"Gülümseme. Hesabımız daha kapanmadı.\""],
	"kirgin": ["\"Söyleyeceğini söyle, sonra yoluna git.\"", "\"Sana ayıracak sözüm az, sabrım daha az.\"", "\"Bir daha kapımı çalmazsın sanmıştım.\""],
	"korku": ["\"Buyur... ne istiyorsan konuşarak çözelim.\"", "\"Adamlarımı geri çektim. Kavga aramıyorum.\"", "\"Elin kabzada durmasa daha rahat konuşurduk.\""],
	"dost": ["\"Gel otur, atını benimkilerin yanına bağlasınlar!\"", "\"Seni görmek yol yorgunluğunu alıyor.\"", "\"Kapım sana her zaman açık, bilirsin.\""],
	"saygi": ["\"Adını duyduğum gibi buldum seni.\"", "\"Seninle konuşmak vakit kaybı sayılmaz.\"", "\"Bu yollarda senin gibisi az kaldı.\""],
	"tanidik": ["\"Yine sen. Dinliyorum.\"", "\"Yüzünü unutmadım.\"", "\"Karşılaşmak kısmetmiş, söyle bakalım.\""],
	"bagli": ["\"Emrindeyim, hükümdarım.\"", "\"Sancağın altında her şey yolunda.\"", "\"Bir buyruğun mu var?\""],
	"yabanci": ["\"Seni tanır mıyım? Tozundan uzun yoldan geldiğin belli.\"", "\"Kimsin, kimin adına konuşuyorsun?\"", "\"Kısa konuş, atlar soğuyor.\""],
}
const HUY_SOZU := {
	"hirsli": "\"Bir gün bu toprakların haritasını ben çizeceğim.\"", "sadik": "\"Yemin bir kez edilir. Gerisi laf.\"",
	"acgozlu": "\"Güzel sözün kesesi boşsa sesi de az çıkar.\"", "savasci": "\"Barış uzadı, kılıçlar paslanıyor.\"",
	"barisci": "\"Ekin biçilirken kimse kılıç kuşanmamalı.\"", "gururlu": "\"Atalarımın adı bu taşlara kazılı, unutma.\"",
}

static func selam(ad: String) -> String:
	var l: Array = SELAM[ruh(ad)]
	return l[absi(hash([ad, Kampanya.gun() / 4])) % l.size()]

static func ani_sozu(ad: String) -> String:
	var a: Array = bak(ad)["ani"]
	return "\"%s\"" % OLAYLAR[a[0][0]][3] if not a.is_empty() else ""

static func konus_kalan(ad: String) -> int:
	return maxi(0, int(bak(ad)["konus"]) + KONUS_ARA - Kampanya.gun())

## Hal hatır, övgü, gözdağı, armağan. Döner: [hata, lordun cevabı]
static func konus(ad: String, ne: String) -> Array:
	var K := Kampanya
	var o := _lord(ad)
	if o.is_empty():
		return ["Bu lord artık yok.", ""]
	if konus_kalan(ad) > 0:
		return ["%s ile %d gün sonra yeniden konuşabilirsin." % [ad, konus_kalan(ad)], ""]
	var h: String = K.Soylular.huy(ad)
	var cevap := ""
	var bagli: bool = int(o["krallik"]) == K.OYUNCU_K
	match ne:
		"hal":
			_laf(ad, 2.0, 2.0)
			var k: int = o["krallik"]
			var dus: Array = K.krallik_listesi().filter(func(i): return i != k and K.savasta(k, i))
			cevap = ("\"Kılıcım kınında ısınmaya vakit bulamıyor.\"" if h == "savasci" and not dus.is_empty() else HUY_SOZU[h]) + ("\n\"%s ile savaştayız, uykular kısa.\"" % K.kr(dus[0])["ad"] if not dus.is_empty() else "\n\"Sınırlar sakin. Bu beni daha çok düşündürüyor.\"")
		"ov":
			# Övgü gururluyu yumuşatır, sadıkla savaşçıya boş gelir
			var n: float = {"gururlu": 8.0, "hirsli": 6.0, "acgozlu": 2.0, "barisci": 3.0, "savasci": 0.0, "sadik": -2.0}[h]
			_laf(ad, n, n * 0.4)
			cevap = "\"Gözün iyi görüyor.\"" if n >= 6.0 else ("\"Laf güzel.\"" if n > 0.0 else "\"Övgüyü saray soytarılarına sakla.\"")
		"gozdagi":
			var oran: float = K.guc(K.oyuncu()) / maxf(1.0, K.guc(o))
			if bagli:
				_etki(ad, -4.0, 0.0, -6.0)
				K.Soylular.hatir(ad, -4.0)
				cevap = "\"Yeminim duruyor. Bunu hatırlatmana gerek yoktu.\""
			elif oran < 1.2:
				_etki(ad, -6.0, 0.0, -4.0)
				cevap = "\"Bununla mı? Arkandakileri say da öyle konuş.\""
			else:
				oldu(ad, "tehdit", 1.0 if h != "barisci" else 1.5)
				cevap = "\"Anladım. Bugün kılıç çekmeyeceğim.\"" if h != "savasci" else "\"Tehdidin hoşuma gitti. Yine de unutmam.\""
		"armagan":
			if K.altin < 60:
				return ["60 altın gerekli.", ""]
			K.Maliye.isle("diplomasi", -60)
			oldu(ad, "armagan", 1.6 if h == "acgozlu" else 1.0)
			cevap = "\"İnce düşünmüşsün.\"" if h != "acgozlu" else "\"Bunun tartısı yerinde. Aferin.\""
		_: return ["Geçersiz.", ""]
	_kayit(ad)["konus"] = K.gun()
	return ["", cevap]

## Bedava laf: kazandırırsa tavanda durur, kırarsa tam işler
static func _laf(ad: String, saygi: float, guven: float) -> void:
	var x := _kayit(ad)
	_etki(ad, saygi if saygi < 0.0 else clampf(LAF_TAVAN - float(x["saygi"]), 0.0, saygi), 0.0, guven if guven < 0.0 else clampf(LAF_TAVAN - float(x["guven"]), 0.0, guven))

static func _etki(ad: String, saygi: float, korku: float, guven: float) -> void:
	var x := _kayit(ad)
	x["saygi"] = clampf(float(x["saygi"]) + saygi, -100, 100)
	x["korku"] = clampf(float(x["korku"]) + korku, 0, 100)
	x["guven"] = clampf(float(x["guven"]) + guven, -100, 100)

# ---------------------------------------------------------------- sözler

static func sozler() -> Array:
	return Kampanya.hafiza.keys().filter(func(ad): return not Kampanya.hafiza[ad]["soz"].is_empty())

static func soz_engeli(ad: String, tur: String) -> String:
	var K := Kampanya
	var o := _lord(ad)
	if o.is_empty() or not SOZLER.has(tur):
		return "Geçersiz."
	if not bak(ad)["soz"].is_empty():
		return "Ona verilmiş bir sözün var."
	var kalan: int = int(bak(ad)["soz_gun"]) + SOZ_ARA - K.gun()
	if kalan > 0:
		return "Son sözünün üstünden az geçti, %d gün sonra yeniden söz verebilirsin." % kalan
	if tur == "altin" and int(o["krallik"]) == K.OYUNCU_K and float(K.Soylular.kayit(ad)["ihsan"]) >= 24.0:
		return "Armağana doymuş, altınla gönlü alınmaz."
	if sozler().size() >= SOZ_AZAMI:
		return "En fazla üç söz taşıyabilirsin."
	if float(bak(ad)["guven"]) <= -30.0:
		return "Sözüne inanmıyor."
	if tur == "dusman" and _dusmanlari(o).is_empty():
		return "Krallığı kimseyle savaşta değil."
	if tur == "dokunma" and int(o["krallik"]) == K.oyuncu_krallik:
		return "Zaten aynı saftasınız."
	return ""

static func _dusmanlari(o: Dictionary) -> Array:
	return Kampanya.krallik_listesi().filter(func(i): return i != int(o["krallik"]) and Kampanya.savasta(int(o["krallik"]), i))

static func soz_ver(ad: String, tur: String) -> String:
	var h := soz_engeli(ad, tur)
	if h != "":
		return h
	_kayit(ad)["soz"] = {"tur": tur, "bitis": Kampanya.gun() + int(SOZLER[tur][2]), "tamam": false}
	Kampanya.haber("Gün %d: Söz verdin. Kime: %s. Söz: %s." % [Kampanya.gun(), ad, SOZLER[tur][0].to_lower()])
	return ""

static func soz_ode(ad: String) -> String:
	var s: Dictionary = bak(ad)["soz"]
	if s.get("tur", "") != "altin":
		return "Ödenecek bir söz yok."
	if Kampanya.altin < SOZ_ALTIN:
		return "%d altın gerekli." % SOZ_ALTIN
	Kampanya.Maliye.isle("diplomasi", -SOZ_ALTIN)
	_tuttu(ad)
	return ""

static func _tuttu(ad: String) -> void:
	var tur: String = bak(ad)["soz"].get("tur", "")
	_kayit(ad)["soz"] = {}
	_kayit(ad)["soz_gun"] = Kampanya.gun()
	oldu(ad, "soz_tuttun")
	var o := _lord(ad)
	if not o.is_empty() and int(o["krallik"]) == Kampanya.OYUNCU_K:
		Kampanya.Soylular.hatir(ad, 15.0)
	elif not o.is_empty():
		Kampanya.iliski_degistir(int(o["krallik"]), 1 if tur == "dokunma" else 3)  # beklemek kolaydır
	Kampanya.haber("Gün %d: Sözünü tuttun. %s bunu yanındakilere anlattı." % [Kampanya.gun(), ad])

static func _bozdu(ad: String) -> void:
	_kayit(ad)["soz"] = {}
	_kayit(ad)["soz_gun"] = Kampanya.gun()
	oldu(ad, "soz_bozdun")
	var o := _lord(ad)
	if not o.is_empty() and int(o["krallik"]) == Kampanya.OYUNCU_K:
		Kampanya.Soylular.hatir(ad, -20.0)
	elif not o.is_empty():
		Kampanya.iliski_degistir(int(o["krallik"]), -6)
	Kampanya.haber("Gün %d: Sözünde durmadın. %s adını artık başka türlü anıyor." % [Kampanya.gun(), ad])

## Oyuncu lorda, kalesine saldırdı ya da kendi lorduna saldırttı: dokunmama sözü o an bozulur
static func saldirdin(ad: String) -> void:
	if tanir(ad) and bak(ad)["soz"].get("tur", "") == "dokunma":
		_bozdu(ad)

## Lord oyuncuya saldırdı: verilen söz karşılıksız düşer
static func saldirdi(ad: String) -> void:
	if tanir(ad) and bak(ad)["soz"].get("tur", "") == "dokunma":
		_dustu(ad, "%s sana saldırdı" % ad)

static func _dustu(ad: String, neden: String) -> void:
	_kayit(ad)["soz"] = {}
	Kampanya.haber("Gün %d: %s. Verdiğin söz düştü, kimse seni suçlamıyor." % [Kampanya.gun(), neden])

## Oyuncu bir orduyu yendi
static func yendin(d: Dictionary) -> void:
	if d["tur"] != "lord":
		return
	var ad: String = d["ad"]
	oldu(ad, "yendin")
	for x in sozler():
		var o := _lord(x)
		if bak(x)["soz"]["tur"] == "dusman" and x != ad and not o.is_empty() and Kampanya.savasta(int(o["krallik"]), int(d["krallik"])):
			_tuttu(x)

## Oyuncu bir yerleşimi aldı ya da yağmaladı (sahip: önceki sahibi)
static func toprak_dustu(sahip: String, ne := "toprak") -> void:
	if _lord(sahip).is_empty():
		return
	oldu(sahip, ne)
	if bak(sahip)["soz"].get("tur", "") == "dokunma":
		_bozdu(sahip)

# ---------------------------------------------------------------- gün

static func gunluk() -> void:
	var K := Kampanya
	for ad in K.hafiza.keys():
		var x: Dictionary = K.hafiza[ad]
		var o := _lord(ad)
		if o.is_empty():  # ölen, sürülen ya da yoldaş olan lord
			K.hafiza.erase(ad)
			continue
		x["korku"] = move_toward(float(x["korku"]), 0.0, 0.25)
		x["saygi"] = move_toward(float(x["saygi"]), 0.0, 0.08)
		x["guven"] = move_toward(float(x["guven"]), 0.0, 0.06)
		var s: Dictionary = x["soz"]
		if s.get("tur", "") == "dusman" and _dusmanlari(o).is_empty():
			_dustu(ad, "%s artık kimseyle savaşta değil" % K.kr(o["krallik"])["ad"])
			continue
		if s.get("tur", "") == "dokunma" and int(o["krallik"]) == K.oyuncu_krallik:
			_dustu(ad, "%s ile aynı saftasınız" % ad)
			continue
		if not s.is_empty() and K.gun() >= int(s["bitis"]):
			if s["tur"] == "dokunma":
				_tuttu(ad)
			else:
				_bozdu(ad)
