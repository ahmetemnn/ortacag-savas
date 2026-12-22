extends RefCounted
## 0.68 casusluk: casus tutma, görevler, yakalanma, karşı istihbarat, yabancı casuslar ve saray komploları.
## Durum Kampanya.casusluk sözlüğünde. Casus tutulmadıkça ve toprağın olmadıkça hiçbir şey olmaz.

const ADLAR := ["Gölge Ayten", "Sessiz Rıfkı", "Yelve", "Tilki Nuri", "Karga", "Dilsiz Ömer", "Safran Hatun", "Mumcu İdris", "Ayna", "Kırk Kapı", "Usta Tebdil", "Çıngırak", "İnce Mara", "Pusula", "Külhan"]
const KILIKLAR := ["sepetçi", "gezgin ozan", "at tüccarı", "hekim çırağı", "mumcu", "değirmen işçisi", "falcı", "kâtip"]
const AZAMI := 3
const HAFTALIK := 12         # beceri başına haftalık ücret
const RAPOR_SURE := 12
const PLAN_SURE := 25
const NIFAK_SURE := 20
const YANGIN_ARA := 15        # yanan ambar bu kadar gün yeniden yakılamaz
## görev: ad, açıklama, süre, bedel, zorluk, hedef türü
const GOREVLER := {
	"rapor": ["Haber topla", "Gücünü, savaş niyetini ve ordularının yerini on iki gün boyunca öğrenirsin.", 4, 40, 0.0, "krallik"],
	"plan": ["Kapı planını çal", "O şehir ya da kaleyi yirmi beş gün içinde kuşatırsan surlar dörtte bir daha zayıf sayılır.", 6, 90, 0.12, "yer"],
	"ambar": ["Ambarı yak", "Refahı yüzde 10, garnizonu beşte bir azalır.", 5, 120, 0.2, "yer"],
	"nifak": ["Lordun gönlünü bulandır", "Lord yirmi gün boyunca sana 20 puan daha kolay katılır.", 6, 110, 0.14, "lord"],
	"soylenti": ["İki sarayın arasını aç", "Hedef krallık başka bir komşusuyla savaşa tutuşabilir.", 8, 180, 0.24, "krallik"],
}
const KARSI := [["Yok", 0], ["Birkaç göz", 25], ["Sıkı kulak", 60], ["Her kapıda adam", 110]]
const YABANCI_ARA := 13
const KOMPLO_SURE := 16
const KOMPLOLAR := {
	"kasa": ["hazineyi boşaltmak", "Kasadaki paranın üçte biri bir gecede kayboldu."],
	"halk": ["halkı sana karşı kışkırtmak", "Çarşıda aynı yalan yüz ağızdan söylendi. Halk desteğin 14 azaldı."],
	"kacis": ["yeminini bozup toprağıyla gitmek", "Sabah sarayda bir sandalye boştu."],
}

static func varsayilan() -> Dictionary:
	return {"casuslar": [], "no": 1, "karsi": 0, "rapor": {}, "plan": {}, "nifak": {}, "yangin": {}, "yabanci": {}, "yabanci_gun": 0, "komplo": {}, "komplo_gun": 0, "pazar": {}}

static func durum() -> Dictionary:
	if Kampanya.casusluk.is_empty():
		Kampanya.casusluk = varsayilan()
		Kampanya.casusluk["yabanci_gun"] = Kampanya.gun() + YABANCI_ARA
		Kampanya.casusluk["komplo_gun"] = Kampanya.gun() + 20
	return Kampanya.casusluk

static func _s(v, az: float, cok: float, yoksa: float) -> float:
	return clampf(float(v), az, cok) if (v is int or v is float) and is_finite(float(v)) else yoksa

static func _k(v) -> int:
	return int(v) if (v is int or v is float) and is_finite(float(v)) and int(v) >= 0 and int(v) < Kampanya.KRALLIKLAR.size() else -1

static func dogrula(v) -> Dictionary:
	var d := varsayilan()
	if not v is Dictionary:
		return d
	var g: int = Kampanya.gun()
	if v.get("casuslar") is Array:
		for c in v["casuslar"].slice(0, AZAMI + 2):
			if not c is Dictionary or not c.get("ad") is String:
				continue
			var t := {"no": int(_s(c.get("no"), 1, 1e9, 1)), "ad": c["ad"], "kilik": c.get("kilik") if c.get("kilik") is String else KILIKLAR[0],
				"beceri": int(_s(c.get("beceri"), 1, 5, 1)), "tecrube": int(_s(c.get("tecrube"), 0, 99, 0)), "gorev": "", "k": -1, "hedef": "", "bitis": 0, "esir": -1}
			if GOREVLER.has(c.get("gorev")) and _k(c.get("k")) >= 0:
				t["gorev"] = c["gorev"]
				t["k"] = _k(c["k"])
				t["hedef"] = c.get("hedef") if c.get("hedef") is String else ""
				t["bitis"] = int(_s(c.get("bitis"), 0, g + 30, g))
			t["esir"] = _k(c.get("esir"))
			d["casuslar"].append(t)
	d["no"] = int(_s(v.get("no"), 1, 1e9, 1))
	d["karsi"] = int(_s(v.get("karsi"), 0, 3, 0))
	d["yabanci_gun"] = int(_s(v.get("yabanci_gun"), 0, g + 60, g + YABANCI_ARA))
	d["komplo_gun"] = int(_s(v.get("komplo_gun"), 0, g + 60, g + 20))
	if v.get("rapor") is Dictionary:
		for k in v["rapor"]:
			if _k(k) >= 0:
				d["rapor"][_k(k)] = int(_s(v["rapor"][k], 0, g + 60, 0))
	for ad in ["plan", "nifak", "yangin"]:
		if v.get(ad) is Dictionary:
			for x in v[ad]:
				if x is String:
					d[ad][x] = int(_s(v[ad][x], 0, g + 60, 0))
	var y = v.get("yabanci")
	if y is Dictionary and _k(y.get("k")) >= 0 and y.get("ad") is String:
		d["yabanci"] = {"k": _k(y["k"]), "ad": y["ad"], "gun": int(_s(y.get("gun"), 0, g, g))}
	var p = v.get("komplo")
	if p is Dictionary and p.get("lord") is String and KOMPLOLAR.has(p.get("tur")) and p.get("supheli") is Array:
		d["komplo"] = {"lord": p["lord"], "tur": p["tur"], "gun": int(_s(p.get("gun"), 0, g, g)), "supheli": p["supheli"].filter(func(x): return x is String), "ipucu": int(_s(p.get("ipucu"), 0, 9, 0)), "esik": _s(p.get("esik"), 0, 100, 55)}
		if not d["komplo"]["supheli"].has(p["lord"]):
			d["komplo"] = {}
	return d

# ---------------------------------------------------------------- casuslar

static func azami() -> int:
	return AZAMI + (1 if Kampanya.ozellik_al("kurnazlik") >= 6 else 0)

## Her şehir hanında on günde bir değişen bir aday: [ad, kılık, beceri, bedel]
static func aday(y: Dictionary) -> Dictionary:
	if y.get("tur") != "sehir":
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([y["ad"], Kampanya.gun() / 10, "casus"])
	if r.randf() < 0.35:
		return {}
	var b := 1 + int(r.randf() * r.randf() * 4.99)
	var ad: String = ADLAR[r.randi() % ADLAR.size()]
	if Kampanya.casusluk.get("casuslar", []).any(func(c): return c["ad"] == ad):
		return {}
	return {"ad": ad, "kilik": KILIKLAR[r.randi() % KILIKLAR.size()], "beceri": b, "bedel": 80 + b * 70}

static func tut(y: Dictionary) -> String:
	var K := Kampanya
	var a := aday(y)
	var d := durum()
	if a.is_empty():
		return "Bu handa iş arayan casus yok."
	if d["casuslar"].size() >= azami():
		return "En fazla %d casus besleyebilirsin." % azami()
	if K.altin < a["bedel"]:
		return "%d altın gerekli." % a["bedel"]
	K.Maliye.isle("casus", -int(a["bedel"]))
	d["casuslar"].append({"no": d["no"], "ad": a["ad"], "kilik": a["kilik"], "beceri": a["beceri"], "tecrube": 0, "gorev": "", "k": -1, "hedef": "", "bitis": 0, "esir": -1})
	d["no"] = int(d["no"]) + 1
	return ""

static func bul(no: int) -> Dictionary:
	for c in Kampanya.casusluk.get("casuslar", []):
		if c["no"] == no:
			return c
	return {}

static func birak(no: int) -> String:
	var c := bul(no)
	if c.is_empty():
		return "Böyle bir casusun yok."
	durum()["casuslar"].erase(c)
	return ""

static func bosta(c: Dictionary) -> bool:
	return c["gorev"] == "" and int(c["esir"]) < 0

static func haftalik() -> int:
	var t: int = KARSI[int(Kampanya.casusluk.get("karsi", 0))][1]
	for c in Kampanya.casusluk.get("casuslar", []):
		if int(c["esir"]) < 0:
			t += int(c["beceri"]) * HAFTALIK
	return t

# ---------------------------------------------------------------- görevler

static func hedef_krallik(k: int) -> bool:
	return _k(k) >= 0 and Kampanya.yasiyor(k) and k != Kampanya.oyuncu_krallik

## Göreve uygun hedefler: [[k, ad, görünen]]
static func hedefler(gorev: String, k: int) -> Array:
	var K := Kampanya
	match GOREVLER[gorev][5]:
		"krallik": return [[k, "", K.kr(k)["ad"]]]
		"yer":
			var l: Array = K.yerlesimler.filter(func(y): return K.yer_krallik(y) == k and y["tur"] != "koy")
			var o: Vector2 = K.oyuncu()["konum"]
			l.sort_custom(func(a, b): return (a["konum"] as Vector2).distance_squared_to(o) < (b["konum"] as Vector2).distance_squared_to(o))
			return l.slice(0, 6).map(func(y): return [k, y["ad"], "%s (%s, %d asker)" % [y["ad"], "şehir" if y["tur"] == "sehir" else "kale", K.toplam(K.garnizon(y))] if raporlu(k) else y["ad"]])
		"lord":
			return K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == k and o.get("lord_no", -1) != 0 and not o.get("esir", false)).map(func(o): return [k, o["ad"], o["ad"]])
	return []

static func sans(c: Dictionary, gorev: String, k: int) -> float:
	var K := Kampanya
	var s := 0.46 + int(c["beceri"]) * 0.09 + mini(5, int(c["tecrube"])) * 0.02 - float(GOREVLER[gorev][4])
	s += K.Beceri.casus() + K.ozellik_al("kurnazlik") * 0.012 + (0.06 if raporlu(k) else 0.0)
	s -= 0.08 if K.oyuncuya_dusman(k) else 0.0  # savaşta kapılar sıkı tutulur
	return clampf(s, 0.1, 0.95)

static func yolla_engeli(c: Dictionary, gorev: String, k: int, hedef: String) -> String:
	var K := Kampanya
	if c.is_empty() or not bosta(c):
		return "Bu casus meşgul."
	if not GOREVLER.has(gorev) or not hedef_krallik(k):
		return "Hedef geçersiz."
	if not hedefler(gorev, k).any(func(h): return h[1] == hedef):
		return "Hedef artık orada değil."
	if gorev == "nifak" and K.statu != "kral":
		return "Lordlar ancak kendi krallığın varsa sana katılır."
	if gorev == "ambar" and _yangin_var(hedef):
		return "O ambara kısa süre önce el atıldı, nöbetçiler tetikte."
	if gorev == "soylenti" and _kavga_adayi(k) < 0:
		return "Araları açılacak uygun bir komşu yok."
	if K.altin < int(GOREVLER[gorev][3]):
		return "%d altın gerekli." % int(GOREVLER[gorev][3])
	return ""

## Ambarı yeni yanmış ya da başka casusun yolda olduğu yer
static func _yangin_var(ad: String) -> bool:
	var d := Kampanya.casusluk
	return int(d.get("yangin", {}).get(ad, 0)) > Kampanya.gun() or d.get("casuslar", []).any(func(c): return c["gorev"] == "ambar" and c["hedef"] == ad)

static func yolla(no: int, gorev: String, k: int, hedef := "") -> String:
	var c := bul(no)
	var h := yolla_engeli(c, gorev, k, hedef)
	if h != "":
		return h
	Kampanya.Maliye.isle("casus", -int(GOREVLER[gorev][3]))
	c.merge({"gorev": gorev, "k": k, "hedef": hedef, "bitis": Kampanya.gun() + int(GOREVLER[gorev][2])}, true)
	return ""

static func geri_cagir(no: int) -> String:
	var c := bul(no)
	if c.is_empty() or c["gorev"] == "":
		return "Görevde değil."
	c["gorev"] = ""
	return ""

static func raporlu(k: int) -> bool:
	return int(Kampanya.casusluk.get("rapor", {}).get(k, 0)) > Kampanya.gun()

## Kuşatılacak yerin planı elde mi: sur çarpanına uygulanır.
static func plan_carpani(y: Dictionary) -> float:
	return 0.75 if int(Kampanya.casusluk.get("plan", {}).get(y.get("ad", ""), 0)) > Kampanya.gun() else 1.0

static func nifak_payi(ad: String) -> float:
	return 0.2 if int(Kampanya.casusluk.get("nifak", {}).get(ad, 0)) > Kampanya.gun() else 0.0

## Raporda savaş niyeti: en yakın ve zayıf komşu
static func niyet(k: int) -> int:
	var K := Kampanya
	var en := -1
	var en_d := INF
	for h in K.krallik_sayisi():
		if h == k or not K.yasiyor(h) or K.savasta(k, h) or K._ortak(k, h) or K.Diplomasi.saldirmaz(k, h):
			continue
		var d: float = K._merkez_uzaklik(k, h) * clampf(K.krallik_gucu(h) / maxf(1.0, K.krallik_gucu(k)), 0.5, 2.0)
		if d < en_d:
			en_d = d
			en = h
	return en if en_d < 260.0 else -1

static func _kavga_adayi(k: int) -> int:
	var K := Kampanya
	var en := -1
	var en_d := INF
	for h in K.KRALLIKLAR.size():
		if h == k or not K.yasiyor(h) or h == K.oyuncu_krallik or K._ortak(h, K.OYUNCU_K) or K.savasta(k, h) or K.savas_sayisi(h) >= 2 or K.savas_sayisi(k) >= 2:
			continue
		if K._merkez_uzaklik(k, h) < en_d:
			en_d = K._merkez_uzaklik(k, h)
			en = h
	return en

static func _basari(c: Dictionary) -> String:
	var K := Kampanya
	var g: int = K.gun()
	var d := durum()
	var k: int = c["k"]
	match c["gorev"]:
		"rapor":
			d["rapor"][k] = g + RAPOR_SURE
			var n := niyet(k)
			return "%s üstüne haber getirdi: gücü %d, %s. Orduları on iki gün haritada görünecek." % [K.kr(k)["ad"], int(K.krallik_gucu(k)), "gözü %s üstünde" % K.kr(n)["ad"] if n >= 0 else "şimdilik savaş düşünmüyor"]
		"plan":
			d["plan"][c["hedef"]] = g + PLAN_SURE
			return "%s kapı planını getirdi. Yirmi beş gün içinde kuşatırsan surlar daha zayıf." % c["hedef"]
		"ambar":
			var y: Dictionary = K.yerlesim_bul(c["hedef"])
			if K.yer_krallik(y) != k:
				return "%s artık başka ellerde, ambara dokunmadan döndü." % c["hedef"]
			y["refah"] = K.refah(y) * 0.9
			var gz: Dictionary = K.garnizon(y)
			for t in gz:
				gz[t] = int(gz[t]) - roundi(int(gz[t]) * 0.2)
			d["yangin"][c["hedef"]] = g + YANGIN_ARA
			return "%s ambarı bir gecede kül oldu." % c["hedef"]
		"nifak":
			d["nifak"][c["hedef"]] = g + NIFAK_SURE
			return "%s artık hükümdarının her sözünde bir kusur arıyor." % c["hedef"]
		"soylenti":
			var h := _kavga_adayi(k)
			if h < 0:
				return "Söylenti yayıldı ama kavga edecek komşu kalmamıştı."
			if randf() < 0.55:
				K.savas_ilan(k, h)
				return "Sahte mektup yerini buldu: %s ile %s birbirine girdi." % [K.kr(k)["ad"], K.kr(h)["ad"]]
			return "Mektup %s sarayında okundu, ama kılıçlar kında kaldı." % K.kr(k)["ad"]
	return ""

static func _sonuc(c: Dictionary) -> void:
	var K := Kampanya
	var k: int = c["k"]
	if not hedef_krallik(k) or (c["hedef"] != "" and GOREVLER[c["gorev"]][5] == "lord" and not hedefler("nifak", k).any(func(h): return h[1] == c["hedef"])):
		c["gorev"] = ""
		K.haber("Gün %d: %s eli boş döndü, hedefi ortada yoktu." % [K.gun(), c["ad"]])
		return
	if randf() < sans(c, c["gorev"], k):
		K.haber("Gün %d: Casusun %s: %s" % [K.gun(), c["ad"], _basari(c)])
		c["tecrube"] = int(c["tecrube"]) + 1
		K.yetenek_kazan("gizlilik", 8.0)
		if int(c["tecrube"]) % 4 == 0 and int(c["beceri"]) < 5:
			c["beceri"] = int(c["beceri"]) + 1
		c["gorev"] = ""
		return
	var g: String = c["gorev"]
	c["gorev"] = ""
	if randf() < 0.5:
		K.haber("Gün %d: %s görevi başaramadı ama izini belli etmeden döndü." % [K.gun(), c["ad"]])
		return
	c["esir"] = k
	K.iliski_degistir(k, -6 if g == "rapor" else -12)
	if K.Yonetim.kral():
		K.Diplomasi.guven_ekle(k, -10.0)
	K.haber("Gün %d: %s yakalandı! %s sarayı bunu unutmayacak. Casusluk sayfasından kurtarabilirsin." % [K.gun(), c["ad"], K.kr(k)["ad"]])

static func kurtarma_bedeli(c: Dictionary) -> int:
	return 100 + int(c["beceri"]) * 80

static func kurtar(no: int) -> String:
	var K := Kampanya
	var c := bul(no)
	if c.is_empty() or int(c["esir"]) < 0:
		return "Zindanda değil."
	if K.altin < kurtarma_bedeli(c):
		return "%d altın gerekli." % kurtarma_bedeli(c)
	K.Maliye.isle("casus", -kurtarma_bedeli(c))
	c["esir"] = -1
	return ""

# ---------------------------------------------------------------- karşı istihbarat

static func karsi_sec(i: int) -> String:
	if i < 0 or i >= KARSI.size():
		return "Geçersiz."
	durum()["karsi"] = i
	return ""

static func _hedefim() -> Array:
	return Kampanya.yerlesimler.filter(func(y): return y["sahip"] == "Sen")

static func _yabanci_gunu() -> void:
	var K := Kampanya
	var d := durum()
	if not d["yabanci"].is_empty():
		if K.gun() - int(d["yabanci"]["gun"]) >= 8:
			K.haber("Gün %d: Zindandaki %s bir gece kaçtı." % [K.gun(), d["yabanci"]["ad"]])
			d["yabanci"] = {}
		return
	var benim := _hedefim()
	if benim.is_empty():  # ilk toprağın alınınca bir süre rahatsın
		d["yabanci_gun"] = K.gun() + YABANCI_ARA
		return
	if K.gun() < int(d["yabanci_gun"]):
		return
	d["yabanci_gun"] = K.gun() + YABANCI_ARA + randi() % 8
	var ks: Array = range(K.KRALLIKLAR.size()).filter(func(k): return hedef_krallik(k) and (K.oyuncuya_dusman(k) or int(K.iliski[k]) < 10))
	if ks.is_empty():
		return
	var k: int = ks[randi() % ks.size()]
	if randf() < [0.1, 0.35, 0.6, 0.82][int(d["karsi"])]:
		d["yabanci"] = {"k": k, "ad": ADLAR[randi() % ADLAR.size()], "gun": K.gun()}
		K.haber("Gün %d: %s sarayının casusu yakalandı: %s. Casusluk sayfasında kaderini sen belirle." % [K.gun(), K.kr(k)["ad"], d["yabanci"]["ad"]])
		return
	var y: Dictionary = benim[randi() % benim.size()]
	match randi() % 3:
		0:
			y["refah"] = K.refah(y) * 0.95
			K.haber("Gün %d: %s ambarında gece yangın çıktı. Kimin yaptığı bilinmiyor." % [K.gun(), y["ad"]])
		1:
			var n := mini(int(K.altin * 0.06), 150)
			if n > 0:
				K.Maliye.isle("casus", -n)
				K.haber("Gün %d: Defterin karıştırılmış, %d altın eksik. Bir yabancı casustan kuşkulanılıyor." % [K.gun(), n])
		2:
			var l: Array = K.Soylular.lordlar() if K.Yonetim.kral() else []
			if not l.is_empty():
				var ad: String = l[randi() % l.size()]["ad"]
				K.Soylular.hatir(ad, -10.0)
				K.haber("Gün %d: Birisi senin hakkında kötü sözler fısıldamış. Dinleyen: %s." % [K.gun(), ad])

## Yakalanan yabancı casus: cevir (bilgi), fidye (altın), gonder (güven), sus (ilişki bozulur, bir süre uğramazlar)
static func yabanci_karar(ne: String) -> String:
	var K := Kampanya
	var d := durum()
	var y: Dictionary = d["yabanci"]
	if y.is_empty():
		return "Zindanda yabancı casus yok."
	var k: int = y["k"]
	match ne:
		"cevir": d["rapor"][k] = K.gun() + RAPOR_SURE
		"fidye":
			K.Maliye.isle("casus", 160)
			K.iliski_degistir(k, -3)
		"gonder":
			K.iliski_degistir(k, 6)
			if K.Yonetim.kral():
				K.Diplomasi.guven_ekle(k, 8.0)
		"sus":
			K.iliski_degistir(k, -8)
			d["yabanci_gun"] = K.gun() + 40
		_: return "Geçersiz karar."
	d["yabanci"] = {}
	return ""

# ---------------------------------------------------------------- saray komplosu

static func _komplo_gunu() -> void:
	var K := Kampanya
	var d := durum()
	var p: Dictionary = d["komplo"]
	if not K.Yonetim.kral() or not K.taht.get("kuruldu", false):
		d["komplo"] = {}
		d["komplo_gun"] = maxi(int(d["komplo_gun"]), K.gun() + 20)
		return
	var l: Array = K.Soylular.lordlar()
	if p.is_empty():
		if K.gun() < int(d["komplo_gun"]) or l.size() < 3:
			return
		if not l.any(func(o): return K.Soylular.bag(o["ad"]) < 38.0) or randf() > 0.08:
			return
		var ad := _hain_sec(l.map(func(o): return o["ad"]))
		d["komplo"] = {"lord": ad, "tur": KOMPLOLAR.keys()[randi() % KOMPLOLAR.size()], "gun": K.gun(), "supheli": l.map(func(o): return o["ad"]), "ipucu": 0, "esik": maxf(55.0, K.Soylular.bag(ad) + 12.0)}
		K.haber("Gün %d: Mutfaktan bir çocuk geldi: \"Lordlardan biri senin için iyi şeyler konuşmuyor.\" Sarayda komplo var. Casusluk sayfasından izle." % K.gun())
		return
	if K.Soylular.lord(p["lord"]).is_empty():
		d["komplo"] = {}
		d["komplo_gun"] = K.gun() + 25
		return
	p["supheli"] = p["supheli"].filter(func(x): return not K.Soylular.lord(x).is_empty())
	# Bağlılığı düzelen lord vazgeçer
	if K.Soylular.bag(p["lord"]) >= float(p.get("esik", 55.0)):
		K.haber("Gün %d: Saraydaki fısıltılar kesildi. Birinin gönlünü almış olmalısın." % K.gun())
		d["komplo"] = {}
		d["komplo_gun"] = K.gun() + 30
		return
	if randf() < 0.1 + 0.11 * int(d["karsi"]):
		_ipucu(p)
	if K.gun() - int(p["gun"]) >= KOMPLO_SURE:
		_komplo_oldu(p)

## Komployu bir küskün başlatır ama elebaşı en küskün olan değildir her zaman: gülümseyen de olabilir.
static func _hain_sec(adlar: Array) -> String:
	var a := adlar.duplicate()
	a.sort_custom(func(x, y): return Kampanya.Soylular.bag(x) < Kampanya.Soylular.bag(y))
	a = a.slice(0, maxi(3, a.filter(func(x): return Kampanya.Soylular.bag(x) < 60.0).size()))
	var t := 0.0
	for x in a:
		t += 110.0 - Kampanya.Soylular.bag(x)
	var z := randf() * t
	for x in a:
		z -= 110.0 - Kampanya.Soylular.bag(x)
		if z <= 0.0:
			return x
	return a[-1]

static func _ipucu(p: Dictionary) -> void:
	var K := Kampanya
	p["ipucu"] = int(p["ipucu"]) + 1
	var masum: Array = p["supheli"].filter(func(x): return x != p["lord"])
	if masum.is_empty():
		return
	masum.shuffle()
	var cik := masum.slice(0, maxi(1, masum.size() / 2))
	for x in cik:
		p["supheli"].erase(x)
	K.haber("Gün %d: Bir ipucu bulundu. Şüpheli %d lord kaldı." % [K.gun(), p["supheli"].size()])

## Parayla sorgu: anında bir ipucu
const SORGU_BEDELI := 120

static func sorgu() -> String:
	var K := Kampanya
	var p: Dictionary = durum()["komplo"]
	if p.is_empty():
		return "Ortada bilinen bir komplo yok."
	if p["supheli"].size() <= 1:
		return "Geriye tek şüpheli kaldı."
	if K.altin < SORGU_BEDELI:
		return "%d altın gerekli." % SORGU_BEDELI
	K.Maliye.isle("casus", -SORGU_BEDELI)
	_ipucu(p)
	return ""

static func sucla(ad: String) -> String:
	var K := Kampanya
	var d := durum()
	var p: Dictionary = d["komplo"]
	if p.is_empty() or not p["supheli"].has(ad) or K.Soylular.lord(ad).is_empty():
		return "Suçlanacak kimse yok."
	d["komplo"] = {}
	d["komplo_gun"] = K.gun() + 30
	if ad != p["lord"]:
		K.Soylular.hatir(ad, -35.0)
		for o in K.Soylular.lordlar():
			if o["ad"] != ad:
				K.Soylular.hatir(o["ad"], -6.0)
		K.taht["mesruiyet"] = maxf(0.0, float(K.taht["mesruiyet"]) - 6.0)
		K.haber("Gün %d: %s suçsuz çıktı. Bütün sofra sustu. Asıl hain ise izini kaybettirdi." % [K.gun(), ad])
		return "Yanıldın. %s suçsuzdu." % ad
	for y in K.Soylular.toprak(ad):
		y["sahip"] = "Sen"
		y.erase("timar")
	var o: Dictionary = K.Soylular.lord(ad)
	K.Soylular.durum()["lord"].erase(ad)
	K.ordular.erase(o)
	if K.Yoldas.adlar().has(ad):  # eski yoldaşsa hanlarda hemen yeniden görünmesin
		K.Yoldas._ayrilanlar()[ad] = [K.gun(), 0, 0.6]
	K.taht["mesruiyet"] = minf(100.0, float(K.taht["mesruiyet"]) + 5.0)
	K.haber("Gün %d: %s suçunu itiraf etti: amacı %s idi. Toprakları sana kaldı, kendisi sürgüne gitti." % [K.gun(), ad, KOMPLOLAR[p["tur"]][0]])
	return ""

static func _komplo_oldu(p: Dictionary) -> void:
	var K := Kampanya
	var d := durum()
	d["komplo"] = {}
	d["komplo_gun"] = K.gun() + 30
	var tur: String = p["tur"]
	var m: Dictionary = K.Maliye.durum()
	if tur == "kasa" and int(m["kasa"]) + int(m["hazine"]) < 60:
		tur = "halk"
	K.haber("Gün %d: Komplo gerçekleşti. %s" % [K.gun(), KOMPLOLAR[tur][1]])
	match tur:
		"kasa":
			m["kasa"] = int(int(m["kasa"]) * 0.67)
			m["hazine"] = int(int(m["hazine"]) * 0.67)
		"halk": K.destek = maxi(0, K.destek - 14)
		"kacis": K.Soylular._kop(K.Soylular.lord(p["lord"]))

# ---------------------------------------------------------------- gün

static func gunluk() -> void:
	var K := Kampanya
	if K.casusluk.is_empty() and _hedefim().is_empty():
		return
	var d := durum()
	for c in d["casuslar"].duplicate():
		if c["gorev"] != "" and K.gun() >= int(c["bitis"]):
			_sonuc(c)
		if int(c["esir"]) >= 0 and not K.yasiyor(int(c["esir"])):
			c["esir"] = -1
	# Karşı istihbarat günlüğü (haftalığın yedide biri): hafta sonunda kapatıp açmak bedava olmasın
	var h: int = KARSI[int(d["karsi"])][1]
	var bugun := h * (K.gun() % 7 + 1) / 7 - h * (K.gun() % 7) / 7
	if bugun > 0:
		K.Maliye.maasi_tamamla(bugun)
		if K.altin >= bugun:
			K.Maliye.isle("casus", -bugun)
		else:
			d["karsi"] = 0
			K.haber("Gün %d: Ücretini alamayan karşı istihbarat adamların dağıldı." % K.gun())
	var ucret := haftalik() - int(KARSI[int(d["karsi"])][1])
	if K.gun() % 7 == 0 and ucret > 0:
		K.Maliye.maasi_tamamla(ucret)
		if K.altin >= ucret:
			K.Maliye.isle("casus", -ucret)
		else:
			var bos: Array = d["casuslar"].filter(func(c): return int(c["esir"]) < 0)
			if not bos.is_empty():
				d["casuslar"].erase(bos[0])
				K.haber("Gün %d: Parasını alamayan %s defterini kapatıp gitti." % [K.gun(), bos[0]["ad"]])
	for ad in ["rapor", "plan", "nifak", "yangin"]:
		for x in d[ad].keys():
			if int(d[ad][x]) <= K.gun():
				d[ad].erase(x)
	_yabanci_gunu()
	_komplo_gunu()
