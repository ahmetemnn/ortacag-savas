extends RefCounted
## 0.89 zaferler: altı yol, hepsi isteğe bağlı. Kazanan oyun bitmez; aynı dünyada sürer, istenirse Fırtına Çağı başlar.
## Durum Kampanya.zafer: {"kazanildi": {yol: gün}, "bekleyen": [yol], "lord": sayı, "baris": gün, "cag": "", "cag_gun": gün}

const YOLLAR := {
	"fetih": {"ad": "Fetih zaferi", "unvan": "Kıtanın Efendisi", "simge": "kilic", "ozet": "Haritanın üçte birini tek sancağın altında topla.",
		"metin": "Sınır taşlarını söktürdün; yerlerini soran olmadı. Eski kralların mühürleri aynı sandıkta, senin mührünün altında duruyor.", "odul": "ordu sınırın kalıcı olarak 10 artar", "etki": {"ordu_siniri": 10.0}},
	"ekonomi": {"ad": "Ticaret zaferi", "unvan": "Altın Yolun Efendisi", "simge": "altin", "ozet": "Kervanların ve işletmelerinle pazarlara hükmet.",
		"metin": "Tüccarlar artık yol sormuyor, senin adını soruyor. En uzak hanın defterinde bile ilk satır sana ait.", "odul": "günlük imtiyaz gelirin yarı yarıya artar", "etki": {}},
	"diplomasi": {"ad": "Barış zaferi", "unvan": "Sekiz Tahtın Hakemi", "simge": "el", "ozet": "Sarayları kılıçla değil sözle bağla.",
		"metin": "Elçiler aynı masaya oturdu ve kimse kapıya nöbetçi dikmedi. Kışın ortasında sınır köyleri ilk kez kapısını sürgülemedi.", "odul": "ikna şansın kalıcı olarak 5 puan artar", "etki": {"ikna": 5.0}},
	"hanedan": {"ad": "Hanedan zaferi", "unvan": "Soyların Kökü", "simge": "klan", "ozet": "Adını kuşaktan kuşağa ve saraydan saraya taşı.",
		"metin": "Sofranın öteki ucunu artık görmüyorsun. Çocuklar atalarının adlarını tekerleme gibi sayıyor; listenin sonunda sen varsın.", "odul": "yetenek tecrüben kalıcı olarak %5 artar", "etki": {"ogrenme": 0.05}},
	"sohret": {"ad": "Şöhret zaferi", "unvan": "Türkülerin Kahramanı", "simge": "kupa", "ozet": "Meydanlarda, seferlerde ve köylerde anılacak bir ad bırak.",
		"metin": "Bir handa kendi hikâyeni dinledin. Ejderha kısmı doğru değildi. Düzeltmedin.", "odul": "savaşta 15 fazla can", "etki": {"can": 15.0}},
	"hikaye": {"ad": "Hikâye zaferi", "unvan": "Kırık Tahtın Son Tanığı", "simge": "ansiklopedi", "ozet": "Kırık Tahtın Varisleri hikâyesini sonuna getir.",
		"metin": "Mühür yerini buldu, sırlar sahiplerini. Geriye anlatacak birinin kalması gerekiyordu; o sensin.", "odul": "ordu moralin kalıcı olarak 4 artar", "etki": {"moral": 4.0}},
}
const FIRTINA_ARA := 35
const FIRTINA_GANIMET := 1.25

static func durum() -> Dictionary:
	if Kampanya.zafer.is_empty():
		Kampanya.zafer = {"kazanildi": {}, "bekleyen": [], "lord": 0, "sampiyon": 0, "akraba": [], "baris": Kampanya.gun(), "cag": "", "cag_gun": 0}
	return Kampanya.zafer

static func kazandi(yol: String) -> bool:
	return Kampanya.zafer.get("kazanildi", {}).has(yol)

## Kalıcı ödül; Kampanya.perk() toplamına girer.
static func etki(ad: String) -> float:
	var t := 0.0
	for y in Kampanya.zafer.get("kazanildi", {}):
		t += float(YOLLAR[y]["etki"].get(ad, 0.0))
	return t

static func _savasta() -> bool:
	var K := Kampanya
	if K.oyuncu_krallik >= 0:
		return K.krallik_savasta(K.oyuncu_krallik)
	return not K.kisisel_dusman.is_empty() or K.statu == "haydut"

static func akrabalar() -> Array:
	var K := Kampanya
	var s := {}
	for k in Kampanya.zafer.get("akraba", []):
		s[int(k)] = true
	for k in K.aile.get("dugun", {}):
		s[int(k)] = true
	if int(K.es.get("krallik", -1)) >= 0:
		s[int(K.es["krallik"])] = true
	return s.keys()

## Evlilik bağı reis değişince de sayılır; aile.dugun'a yazılmaz, orada düğün beklemesi başlatır.
static func evlendi(k: int) -> void:
	if k >= 0 and k < 8 and not durum()["akraba"].has(k):
		durum()["akraba"].append(k)

static func bizim_yerler() -> Array:
	var K := Kampanya
	return K.yerlesimler.filter(func(y): return y["krallik"] == K.OYUNCU_K) if K.Yonetim.kral() else []

## [ad, şimdi, hedef]
static func sartlar(yol: String) -> Array:
	var K := Kampanya
	match yol:
		"fetih":
			var l := bizim_yerler()
			return [["Surlu yer (şehir ve kale)", l.filter(func(y): return y["tur"] != "koy").size(), 27], ["Şehir", l.filter(func(y): return y["tur"] == "sehir").size(), 11], ["İmparatorluk ilanı", 1 if K.Imparatorluk.imparator() else 0, 1]]
		"ekonomi":
			return K.Maliye.zafer_sartlari()
		"diplomasi":
			var saray: Array = range(8).filter(func(k): return K.yasiyor(k))
			return [["Kendi tahtın", 1 if K.Yonetim.kral() else 0, 1], ["Dost saray (ilişki 50 ve üstü)", saray.filter(func(k): return int(K.iliski[k]) >= 50).size(), mini(4, maxi(1, saray.size()))],
				["Saldırmazlık ya da ittifak", saray.filter(func(k): return K.Diplomasi.pakt_kalan(k) > 0 or K._ortak(K.OYUNCU_K, k)).size(), mini(3, maxi(1, saray.size()))], ["Savaşsız geçen gün", 0 if _savasta() else K.gun() - int(durum()["baris"]), 40]]
		"hanedan":
			var ak := akrabalar()
			var acik := range(8).filter(func(k): return K.yasiyor(k) and not ak.has(k)).size()
			return [["Senden önceki reis", K.soy.size(), 2], ["Çocuk ve kardeş", K.aile.get("cocuklar", []).size(), 3], ["Akraba saray", ak.size(), mini(3, maxi(1, ak.size() + acik))],
				["Klanının toprağı", K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size(), 5]]
		"sohret":
			return [["Ün", K.un, 700], ["Büyük şampiyonluk", int(durum()["sampiyon"]), 1], ["Yendiğin lord ordusu", int(durum()["lord"]), 30],
				["Seviye", int(K.seviye), 20]]
		"hikaye":
			return [["Bitirilen bölüm", K.Hikaye.B.BOLUMLER.size() if String(K.hikaye.get("son", "")) != "" else int(K.hikaye.get("bolum", 0)), K.Hikaye.B.BOLUMLER.size()]]
	return []

static func oran(yol: String) -> float:
	var l := sartlar(yol)
	var t := 0.0
	for s in l:
		t += clampf(float(s[1]) / float(s[2]), 0.0, 1.0)
	return t / maxf(1.0, l.size())

static func _kazan(yol: String, gun: int, sessiz := false) -> void:
	var K := Kampanya
	var y: Dictionary = YOLLAR[yol]
	durum()["kazanildi"][yol] = gun
	if sessiz:
		return
	durum()["bekleyen"].append(yol)
	if yol != "ekonomi":  # ticaret zaferinin haberini ve ününü Maliye verir
		K.un += 60
		K.haber("Gün %d: %s! Sana artık %s diyorlar." % [gun, String(y["ad"]).to_upper(), y["unvan"]])

static func gunluk() -> void:
	var K := Kampanya
	var d := durum()
	if _savasta():
		d["baris"] = K.gun()
	for yol in YOLLAR:
		if kazandi(yol):
			continue
		if yol == "ekonomi":
			if int(K.Maliye.durum()["zafer"]) > 0:
				_kazan(yol, int(K.Maliye.durum()["zafer"]))
		elif sartlar(yol).all(func(s): return s[1] >= s[2]):
			_kazan(yol, K.gun())
	_firtina_gunu()

static func yendin(d: Dictionary) -> void:
	if d.get("tur", "") == "lord":
		durum()["lord"] = int(durum()["lord"]) + 1

## Kutlama penceresi bekleyen ilk zafer; "" yoksa.
static func bekleyen() -> String:
	return String(Kampanya.zafer["bekleyen"][0]) if not Kampanya.zafer.get("bekleyen", []).is_empty() else ""

static func goruldu() -> void:
	durum()["bekleyen"].pop_front()

## Oyunun özeti: puan yalnız gösterilir, hiçbir şeyi açmaz.
static func puan() -> int:
	var K := Kampanya
	var t: int = K.un * 2 + int(K.seviye) * 20 + int(Kampanya.zafer.get("lord", 0)) * 15 + Kampanya.zafer.get("kazanildi", {}).size() * 1000
	for y in K.yerlesimler:
		if y["sahip"] == "Sen" or (K.Yonetim.kral() and y["krallik"] == K.OYUNCU_K):
			t += {"sehir": 120, "kale": 70, "koy": 30}[y["tur"]]
	return t + mini(2000, K.altin / 50) + K.soy.size() * 200

# ---------------------------------------------------------------- Fırtına Çağı

static func cag_engeli() -> String:
	if Kampanya.zafer.get("kazanildi", {}).is_empty():
		return "Önce bir zafer kazanmalısın."
	if Kampanya.zafer.get("cag", "") != "":
		return "Fırtına Çağı zaten sürüyor."
	var kalan := int(durum()["cag_gun"]) + FIRTINA_ARA - Kampanya.gun()
	if int(durum()["cag_gun"]) > 0 and kalan > 0:
		return "Fırtına yeni dindi. %d gün sonra yeniden başlatabilirsin." % kalan
	return "Haydut reisine bütün saraylar zaten düşman." if Kampanya.statu == "haydut" else ""

static func cag_baslat() -> String:
	var K := Kampanya
	var h := cag_engeli()
	if h != "":
		return h
	durum()["cag"] = "firtina"
	durum()["cag_gun"] = K.gun()
	for k in 8:
		if K.yasiyor(k) and k != K.oyuncu_krallik:
			K.iliski_degistir(k, -25)
	K.haber("Gün %d: Fırtına Çağı başladı. Saraylar senin gölgende büyümek istemiyor; eski dostluklar soğudu." % K.gun())
	return ""

static func cag_bitir() -> void:
	durum()["cag"] = ""
	durum()["cag_gun"] = Kampanya.gun()
	Kampanya.haber("Gün %d: Fırtına dindi. Yeni saldırı gelmeyecek; açık savaşları barış masası bitirir." % Kampanya.gun())

static func ganimet() -> float:
	return FIRTINA_GANIMET if Kampanya.zafer.get("cag", "") != "" and Kampanya.statu != "haydut" else 1.0

static func _firtina_gunu() -> void:
	var K := Kampanya
	var d := durum()
	if d["cag"] == "" or K.gun() - int(d["cag_gun"]) < FIRTINA_ARA:
		return
	d["cag_gun"] = K.gun()
	# Söz verilmiş saraylar fırtınada da sözünü tutar; sıra ötekilere geçer
	var l: Array = range(8).filter(func(k): return K.yasiyor(k) and k != K.oyuncu_krallik and not K.oyuncuya_dusman(k) and not (K.Yonetim.kral() and (K._ortak(K.OYUNCU_K, k) or K.Diplomasi.saldirmaz(k, K.OYUNCU_K))))
	if l.is_empty():
		return
	l.sort_custom(func(a, b): return int(K.iliski[a]) < int(K.iliski[b]))
	var k: int = l[0]
	if K.oyuncu_krallik >= 0:  # tahtın ya da bağlı olduğun taç
		K.savas_ilan(k, K.oyuncu_krallik)
	elif K.statu == "bagimsiz":
		K.kisisel_dusman.append(k)
		K.iliski_degistir(k, -20)
		K.haber("Gün %d: Fırtına Çağı: %s sana savaş açtı." % [K.gun(), K.kr(k)["ad"]])

# ---------------------------------------------------------------- kayıt

static func _t(v, az: int, cok: int, yoksa: int) -> int:
	return clampi(int(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

## Eski kayıtta daha önce kazanılmış ticaret ve hikâye zaferleri kutlama açmadan işlenir.
static func dogrula(v) -> Dictionary:
	var K := Kampanya
	var g: int = K.gun()
	var d := {"kazanildi": {}, "bekleyen": [], "lord": 0, "sampiyon": K.sampiyona.get("unvan", []).filter(func(u): return u[0] == "Sen").size(), "akraba": [], "baris": g, "cag": "", "cag_gun": 0}
	if v is Dictionary and v.get("kazanildi") is Dictionary:
		for y in v["kazanildi"]:
			if y is String and YOLLAR.has(y):
				d["kazanildi"][y] = _t(v["kazanildi"][y], 0, g, g)
		if v.get("bekleyen") is Array:
			d["bekleyen"] = v["bekleyen"].filter(func(y): return y is String and d["kazanildi"].has(y))
		d["lord"] = _t(v.get("lord"), 0, 1000000, 0)
		d["sampiyon"] = _t(v.get("sampiyon"), 0, 999, d["sampiyon"])
		if v.get("akraba") is Array:
			for k in v["akraba"]:
				if k is int and k >= 0 and k < 8 and not d["akraba"].has(k):
					d["akraba"].append(k)
		d["baris"] = _t(v.get("baris"), 0, g, g)
		d["cag"] = "firtina" if v.get("cag") is String and v["cag"] == "firtina" else ""
		d["cag_gun"] = _t(v.get("cag_gun"), 0, g, 0)
		return d
	if int(K.maliye.get("zafer", 0)) > 0:
		d["kazanildi"]["ekonomi"] = int(K.maliye["zafer"])
	if String(K.hikaye.get("son", "")) != "":
		d["kazanildi"]["hikaye"] = 0  # bitiş günü eski kayıtta yazmaz
	return d
