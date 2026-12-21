extends Node

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _gecerli(s: Dictionary) -> bool:
	for k in GorunumProfili.TAM_ALANLAR:
		var a: Array = GorunumProfili.TAM_ALANLAR[k]
		if typeof(s.get(k)) != TYPE_INT or s[k] < a[0] or s[k] > a[1]:
			return false
	for k in GorunumProfili.ONDALIK_ALANLAR:
		var a: Array = GorunumProfili.ONDALIK_ALANLAR[k]
		if typeof(s.get(k)) != TYPE_FLOAT or not is_finite(s[k]) or s[k] < a[0] or s[k] > a[1]:
			return false
	var c = s.get("renk3")
	return c is Color and c.r >= 0.0 and c.r <= 1.0 and c.g >= 0.0 and c.g <= 1.0 and c.b >= 0.0 and c.b <= 1.0

func _ready() -> void:
	# Eski/boş kayıt
	var bos := GorunumProfili.duzelt({}, "paladin")
	denetle(_gecerli(bos) and int(bos["ifade"]) == 0, "Boş kayıt varsayılan ifade")
	var eski := {"yas": 2, "boy": 1.04, "sac": 3, "bolum": 2, "klan": "Kurt", "arma_x": [1, 2], "renk3": Color("112233")}
	var e2 := GorunumProfili.duzelt(eski, "paladin")
	denetle(_gecerli(e2) and e2["yas"] == 2 and is_equal_approx(e2["boy"], 1.04) and e2["sac"] == 3, "Eski kayıt değerleri korunur")
	denetle(e2["klan"] == "Kurt" and e2["arma_x"] == [1, 2], "Bilinmeyen alanlar korunur")
	denetle(e2["renk3"] == Color("112233"), "renk3 korunur")
	denetle(e2.kas == 3 and e2.sakal_renk == 3, "Eski saç rengi kalıtımı")
	denetle(GorunumProfili.duzelt({"renk3": [0.5, "x", NAN]}).renk3 == GorunumProfili.VARSAYILAN_RENK3, "Bozuk renk dizisi")
	denetle(not eski.has("ifade") and eski.size() == 7, "Girdi değişmedi")
	e2["arma_x"].append(9)
	denetle(eski["arma_x"] == [1, 2], "Derin kopya")
	# Yanlış tür, NaN, INF
	var kotu := {"yas": "x", "boy": NAN, "irilik": INF, "omuz": -INF, "bas": null, "boyun": [1], "yara": true,
		"dovme": {}, "ten": NAN, "sac": INF, "kas": "2", "sakal_renk": "3.4", "goz": 99.7, "sac_tipi": -5,
		"sakal_tipi": 1e30, "bolum": -1e30, "ifade": NAN, "renk3": "zzz", "olcek": 50, "kayma": "abc", "cerceve": 7.6}
	var k2 := GorunumProfili.duzelt(kotu, "paladin")
	denetle(_gecerli(k2), "Bozuk veri güvenli")
	denetle(k2["yas"] == 1 and k2["boy"] == 1.0 and k2["irilik"] == 1.0 and k2["omuz"] == 1.0, "Bozuk varsayılan")
	denetle(k2["kas"] == 2 and k2["sakal_renk"] == 3 and k2["goz"] == 5 and k2["sac_tipi"] == 0 and k2["sakal_tipi"] == 6 and k2["bolum"] == 0, "Dize ve sınır")
	denetle(k2["olcek"] == 1.3 and k2["kayma"] == 0.0 and k2["cerceve"] == 2 and k2["renk3"] == GorunumProfili.VARSAYILAN_RENK3, "Ölçek, çerçeve, renk")
	for a in [Color(2, -1, NAN), [0.5, 0.2, 0.1], "#ff0000", Vector3.ONE]:
		var c := GorunumProfili.duzelt({"renk3": a}, "")["renk3"] as Color
		denetle(c.r >= 0.0 and c.r <= 1.0 and c.g >= 0.0 and c.g <= 1.0 and c.b >= 0.0 and c.b <= 1.0 and is_finite(c.b), "Renk türü")
	# Sınırlar
	var alt := {}
	var ust := {}
	for k in GorunumProfili.TAM_ALANLAR:
		alt[k] = -100
		ust[k] = 100
	for k in GorunumProfili.ONDALIK_ALANLAR:
		alt[k] = -100.0
		ust[k] = 100.0
	var a2 := GorunumProfili.duzelt(alt)
	var u2 := GorunumProfili.duzelt(ust)
	denetle(_gecerli(a2) and _gecerli(u2), "Sınır dışı")
	for k in GorunumProfili.TAM_ALANLAR:
		denetle(a2[k] == GorunumProfili.TAM_ALANLAR[k][0] and u2[k] == GorunumProfili.TAM_ALANLAR[k][1], "Tam sınır " + k)
	for k in GorunumProfili.ONDALIK_ALANLAR:
		denetle(a2[k] == GorunumProfili.ONDALIK_ALANLAR[k][0] and u2[k] == GorunumProfili.ONDALIK_ALANLAR[k][1], "Ondalık sınır " + k)
	denetle(GorunumProfili.duzelt(u2) == u2, "Kararlı (idempotent)")
	for i in 4:
		denetle(GorunumProfili.duzelt({"ifade": i})["ifade"] == i, "İfade geçerli")
	# Model ve kask
	for m in ["paladin", "sovalye", "", "ejderha"]:
		for kask in [false, true]:
			var g := {"sac_tipi": 5, "sakal_tipi": 3, "yara": 2, "ifade": 2}
			var kopya := g.duplicate(true)
			var u := GorunumProfili.uyum(m, g, kask)
			denetle(g == kopya, "Uyum girdiyi değiştirmez")
			for anahtar in ["yuz", "sac_bicim", "sakal_bicim", "yara", "ifade", "sac_gorunur", "sakal_gorunur"]:
				denetle(u.has(anahtar) and typeof(u[anahtar]) == TYPE_BOOL, "Bool alan " + anahtar)
			if m == "paladin":
				denetle(u["sac_bicim"] and u["sakal_bicim"] and u["yara"] and u["ifade"] and u["yuz"], "Paladin destek")
				denetle(u["sac_gorunur"] == (not kask) and u["sakal_gorunur"] == (not kask), "Paladin kask altı")
			elif m == "sovalye":
				denetle(u["yuz"] and not u["sac_bicim"] and not u["sakal_bicim"] and not u["yara"] and not u["ifade"], "Şövalye destek")
				denetle(not u["sac_gorunur"] and not u["sakal_gorunur"], "Şövalye saç/sakal yok")
			else:
				denetle(not u["yuz"] and not u["sac_bicim"] and not u["yara"] and not u["sakal_gorunur"], "Bilinmeyen model fallback")
	denetle(not GorunumProfili.uyum("paladin", {"sakal_tipi": 0}, false)["sakal_gorunur"], "Sakalsız görünmez")
	denetle(GorunumProfili.uyum("paladin", {"sakal_tipi": "bozuk"}, false)["sac_gorunur"], "Bozuk kayıtla uyum")
	# Hazır görünüm
	randomize()
	seed(4242)
	var once := [randi(), randi()]
	seed(4242)
	var modeller := {}
	var gorulen := {}
	for kultur in range(-1, 10):
		for rutbe in range(-1, 4):
			for tohum in [-5, 0, 1, 77, 123456789]:
				var h := GorunumProfili.hazir(kultur, rutbe, tohum)
				denetle(_gecerli(h), "Hazır aralıklar")
				denetle(h == GorunumProfili.hazir(kultur, rutbe, tohum), "Belirlenimli")
				denetle(GorunumProfili.MODELLER.has(h["model"]), "Model")
				denetle(h["ekipman_oneri"] == GorunumProfili.EKIPMAN_ONERI[clampi(rutbe, 0, 2)], "Rütbe ekipman anahtarı")
				denetle(not h.has("klan"), "Klan uydurulmaz")
				modeller[h["model"]] = true
	var sonra := [randi(), randi()]
	denetle(once == sonra, "Genel RNG akışı değişmedi")
	denetle(modeller.size() == 2, "İki model de üretilir")
	var tipler := {}
	var tenler := {}
	var yaslar := {}
	var ifadeler := {}
	var yaralar := {}
	var farkli := {}
	for t in 400:
		var h := GorunumProfili.hazir(2, 1, t)
		tipler[h["sac_tipi"]] = true
		tenler[h["ten"]] = true
		yaslar[h["yas"]] = true
		ifadeler[h["ifade"]] = true
		yaralar[h["yara"]] = true
		farkli[str(h)] = true
	denetle(tipler.size() >= 3 and tenler.size() == 4 and yaslar.size() == 3 and ifadeler.size() == 4 and yaralar.size() >= 2, "Tohum çeşitliliği")
	denetle(farkli.size() > 380, "Tohumlar farklı görünümler üretir")
	var ten_kultur := {}
	for kultur in 8:
		var s := {}
		for t in 200:
			s[GorunumProfili.hazir(kultur, 1, t)["ten"]] = true
		ten_kultur[kultur] = s.size()
	for kultur in 8:
		denetle(ten_kultur[kultur] == 4, "Kültür ten dağılımını kısıtlamaz")
	var set_kr := {}
	for kultur in 8:
		set_kr[str(GorunumProfili.hazir(kultur, 1, 5))] = true
	denetle(set_kr.size() >= 7, "Kültürler farklı")
	var yas_r := [0, 0, 0]
	for rutbe in 3:
		for t in 300:
			yas_r[rutbe] += int(GorunumProfili.hazir(3, rutbe, t)["yas"])
	denetle(yas_r[0] < yas_r[1] and yas_r[1] < yas_r[2], "Rütbe yaşı artırır")
	# Hazır görünümün uyum çıktısı
	var hz := GorunumProfili.hazir(4, 2, 9)
	denetle(GorunumProfili.uyum(hz["model"], hz, false).has("ifade"), "Hazır + uyum")
	print("GÖRÜNÜM PROFİLİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
