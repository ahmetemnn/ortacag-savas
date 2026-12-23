extends RefCounted
## 0.80 ana hikâye pencereleri ve Günlük'teki hikâye sayfası.
const H := preload("res://kod/kampanya/hikaye.gd")

static func ac(a: HaritaArayuz, ne: String) -> void:
	match ne:
		"davet": davet(a)
		"giris": giris(a)
		"karar": karar(a)
		"adim": a.kisa_mesaj("Hikâye: " + H.adim_metni(), 5.0)

static func davet(a: HaritaArayuz) -> void:
	H.reddet()  # davet bir kez kendiliğinden gelir; sonra Günlük'ten başlatılır
	a._pencere_ac("Kırık Tahtın Varisleri", H.B.DAVET + "\n\nBu, isteğe bağlı bir hikâye. Şimdi başlamazsan Günlük'teki Hikâye sayfasında seni bekler.", [
		["Mihra'yı dinle", func(): H.basla(); giris(a)],
		["Şimdi değil", func(): Kampanya.kaydet(); a._pencere_kapat()]], 13.0)

static func _baslik() -> String:
	return "%d. Bölüm · %s" % [int(H.durum()["bolum"]) + 1, H.bolum()["ad"]]

static func giris(a: HaritaArayuz) -> void:
	a._pencere_ac(_baslik(), H.bolum()["giris"], [["Yola çık", func():
		H.yola_cik()
		Kampanya.kaydet()
		a._pencere_kapat()
		a.kisa_mesaj("Hikâye: " + H.adim_metni(), 5.0)]], 13.0)

static func karar(a: HaritaArayuz) -> void:
	var d: Array = []
	var not_ := ""
	if H.son_bolumde():
		for id: String in H.B.SONLAR:
			var s: Dictionary = H.B.SONLAR[id]
			if H.son_acik(id):
				d.append([s["secim"], func(): _son(a, id)])
			else:
				not_ += "\n(%s: %s)" % [s["ad"], s["ipucu"]]
		d.append(["Biraz daha düşün", func(): _ertele(a)])
		a._pencere_ac(_baslik(), "Boş sandalyenin önündesin. Bu karardan dönüş yok, ama yolculuğun sürecek." + ("\n" + not_ if not_ != "" else ""), d, 13.0)
		return
	var l: Array = H.bolum()["secenekler"]
	for i in l.size():
		var e := H.engel(l[i])
		if e != "":
			not_ += "\n(%s: %s)" % [l[i]["metin"], e]
			continue
		var no: int = i
		d.append([l[i]["metin"], func(): _sonuc(a, H.bolum()["ad"], H.karar_ver(no))])
	d.append(["Biraz daha düşün", func(): _ertele(a)])
	a._pencere_ac(_baslik(), String(H.bolum()["karar"]) + not_, d, 13.0)

static func _ertele(a: HaritaArayuz) -> void:
	H.ertele()
	a._pencere_kapat()

static func _sonuc(a: HaritaArayuz, baslik: String, metin: String) -> void:
	if metin == "":
		a._pencere_kapat()
		return
	Kampanya.kaydet()
	a._pencere_ac(baslik, metin, [["Devam et", a._pencere_kapat]], 12.0)

static func _son(a: HaritaArayuz, id: String) -> void:
	_sonuc(a, H.B.SONLAR[id]["ad"], H.son_sec(id))

static func _yazi(a: HaritaArayuz, liste: Control, metin: String, boy: float, renk: Color, baslik := false) -> void:
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if baslik:
		l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(a.u * boy))
	l.add_theme_color_override("font_color", renk)
	liste.add_child(l)

static func sayfa(a: HaritaArayuz, liste: Control) -> void:
	var d := H.durum()
	_yazi(a, liste, "Kırık Tahtın Varisleri", 0.34, Tema.ALTIN_ACIK, true)
	if d.is_empty() or d["asama"] == "davet":
		_yazi(a, liste, "Kırk yıl önce yanan bir saray, üçe bölünmüş bir mühür ve boş bir taht. On bölümlük, isteğe bağlı bir hikâye.", 0.24, Color(0.85, 0.8, 0.7))
		_dugme(a, liste, "Hikâyeye başla", func(): davet(a))
		return
	if d["asama"] == "bitti":
		var s: Dictionary = H.B.SONLAR[d["son"]]
		_yazi(a, liste, "Son: " + String(s["ad"]), 0.28, Tema.ALTIN_ACIK, true)
		_yazi(a, liste, s["metin"], 0.24, Color(0.85, 0.8, 0.7))
	else:
		_yazi(a, liste, _baslik(), 0.28, Tema.ALTIN_ACIK, true)
		match d["asama"]:
			"adim":
				_yazi(a, liste, H.adim_metni() + "\n" + H.ipucu(), 0.26, Color(0.95, 0.9, 0.8))
				_yazi(a, liste, H.bolum()["giris"], 0.22, Color(0.85, 0.8, 0.7))
			"giris": _dugme(a, liste, "Bölümü aç", func(): giris(a))
			"karar": _dugme(a, liste, "Kararını ver", func(): karar(a))
	for i in range(mini(d["secim"].size(), H.B.BOLUMLER.size() - 1) - 1, -1, -1):
		var b: Dictionary = H.B.BOLUMLER[i]
		_yazi(a, liste, "%d. %s: %s" % [i + 1, b["ad"], b["secenekler"][d["secim"][i]]["metin"]], 0.22, Tema.SOLUK)

static func _dugme(a: HaritaArayuz, liste: Control, metin: String, is_: Callable) -> void:
	var b := Button.new()
	b.text = metin
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(a.u * 4.0, a.u * 0.75)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(is_)
	liste.add_child(b)
