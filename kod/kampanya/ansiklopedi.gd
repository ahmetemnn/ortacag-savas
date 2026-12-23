class_name Ansiklopedi
## Ansiklopedi: krallıklar, lordlar, yerleşimler ve asker türleri.
## Solda liste, sağda seçilenin sayfası; sayfalardaki adlara dokununca o sayfaya gidilir.

static var sekme := "krallik"
static var secim: Variant = null
static var _liste_kaydirma := 0

const SEKMELER := [["krallik", "Krallıklar", "krallik"], ["lord", "Lordlar", "karakter"], ["yerlesim", "Yerleşimler", "sehir"], ["asker", "Askerler", "asker"], ["tarih", "Tarihçe", "haber"]]
const TUR_SIMGE := {"piyade": "kilic", "okcu": "yay", "suvari": "atli", "atli_okcu": "at"}
const TUR_TARIF := {
	"piyade": "Savaşın bel kemiği. Kalkan duvarı kurar, hattı tutar ve göğüs göğüse dövüşür. Krallığa göre kılıç, mızrak, balta ya da iki elli kılıç taşır.",
	"okcu": "Uzaktan ok yağdırır. Yakın dövüşte zayıftır; piyadenin arkasında ve kanatlarda korunmalıdır.",
	"suvari": "Ağır atlı. Hızlı gelir, hücumda piyadeyi dağıtır. Mızrak hattına ve okçu yağmuruna karşı dikkatli kullanılmalı.",
	"atli_okcu": "Bozkırın hafif atlısı. Düşmanın çevresinde dolaşıp at üstünden ok atar, yakalanmadan geri çekilir.",
}
const SILAH := {"topuz": ["Topuz ve kalkan", "Kısa menzilli. Zırhın bölgesel korumasının çoğunu aşar ve savunmayı yorar."],
	"kilic": ["Kılıç ve kalkan", "Dengeli; kalkanıyla okları ve darbeleri tutar."],
	"mizrak": ["Mızrak", "Uzun menzil; süvariye karşı en iyisi."],
	"balta": ["Balta", "Kalkan ve blok kırar, ağır vurur."],
	"iki_elli": ["İki elli kılıç", "Kalkansız ama en sert vuran silah."]}
const YER_TUR := {"sehir": "Şehir", "kale": "Kale", "koy": "Köy"}
const DURUM := {"gez": "Dolaşıyor", "bekle": "Bekliyor", "kovala": "Birini kovalıyor", "kac": "Kaçıyor", "kusat": "Kuşatma yapıyor", "yardim": "Kuşatılan yere yardıma gidiyor", "kurtar": "Kuşatmayı kırmaya gidiyor", "yenik": "Yenildi, toparlanıyor"}

static var _onceki: Array = []  # geri düğmesi: [sekme, seçim]

static func geri(a) -> void:
	if _onceki.is_empty():
		return
	var x: Array = _onceki.pop_back()
	sekme = x[0]
	secim = x[1]
	_liste_kaydirma = 0
	ac(a)

static func git(a, s: String, anahtar: Variant) -> void:
	if a._pencere != null and a._pencere.has_meta("ansiklopedi") and [sekme, secim] != [s, anahtar]:
		_onceki.append([sekme, secim])
		if _onceki.size() > 20:
			_onceki.pop_front()
	if s != sekme:
		_liste_kaydirma = 0
	sekme = s
	secim = anahtar
	ac(a)

static func ac(a) -> void:
	var K = Kampanya
	var u: float = a.u
	if a._pencere == null or not a._pencere.has_meta("ansiklopedi"):
		_onceki.clear()
	var v: VBoxContainer = a._pencere_ac("Ansiklopedi", "", [], 16.0, true, "")
	a._pencere.set_meta("ansiklopedi", true)
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", int(u * 0.1))
	v.add_child(sh)
	if not _onceki.is_empty():
		var gb := Button.new()
		gb.text = "Geri"
		gb.focus_mode = Control.FOCUS_NONE
		gb.custom_minimum_size = Vector2(u * 1.3, u * 0.62)
		gb.pressed.connect(func(): geri(a))
		sh.add_child(gb)
	for t in SEKMELER:
		var b := Button.new()
		b.text = t[1]
		b.icon = Ikon.doku(t[2])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(u * 0.36))
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = t[0] == sekme
		b.custom_minimum_size = Vector2(u * 2.3, u * 0.62)
		b.pressed.connect(func(): git(a, t[0], null))
		sh.add_child(b)
	var iki := HBoxContainer.new()
	iki.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iki.add_theme_constant_override("separation", int(u * 0.2))
	v.add_child(iki)
	# Sol liste
	var solp := PanelContainer.new()
	solp.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, false, 0.6))
	solp.custom_minimum_size.x = u * 4.6
	iki.add_child(solp)
	var sk := ScrollContainer.new()
	sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	solp.add_child(sk)
	var liste := VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_theme_constant_override("separation", int(u * 0.05))
	sk.add_child(liste)
	HaritaArayuz.kaydirma_koru(sk, _liste_kaydirma, func(d): _liste_kaydirma = int(d))
	# Sağ sayfa
	var sagp := PanelContainer.new()
	sagp.add_theme_stylebox_override("panel", Tema.panel(u * 0.7, false, 0.6))
	sagp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iki.add_child(sagp)
	var sk2 := ScrollContainer.new()
	sk2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sagp.add_child(sk2)
	var sayfa := VBoxContainer.new()
	sayfa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sayfa.add_theme_constant_override("separation", int(u * 0.08))
	sk2.add_child(sayfa)
	match sekme:
		"krallik":
			var kl: Array = []
			for k in K.krallik_listesi():
				kl.append(k)
			if not secim is int or not kl.has(secim):  # biten iç savaşın sayfası açık kalmasın
				secim = K.oyuncu_krallik if kl.has(K.oyuncu_krallik) else 0
			for k in kl:
				_oge(a, liste, Arma.yeni(k, u * 0.42), K.kr(k)["ad"], "Yıkıldı" if not K.yasiyor(k) else "%d toprak" % _topraklar(k).size(), k == secim, "krallik", k)
			_krallik_sayfasi(a, sayfa, int(secim))
			_gecmis_bolumu(a, sayfa, K.kr(int(secim))["ad"], "krallik")
		"lord":
			var lordlar: Array = K.ordular.filter(func(o): return o["tur"] == "lord")
			lordlar.sort_custom(func(x, y): return x["krallik"] < y["krallik"] or (x["krallik"] == y["krallik"] and x["lord_no"] < y["lord_no"]))
			if secim == null and not lordlar.is_empty():
				secim = lordlar[0]["ad"]
			var son := -2
			for o in lordlar:
				if o["krallik"] != son:
					son = o["krallik"]
					_grup(liste, K.kr(son)["ad"], u)
				var alt: String = "Esir" if o.get("esir", false) else "%d asker" % Kampanya.toplam(o["birlik"])
				_oge(a, liste, Arma.yeni(o["krallik"], u * 0.36), o["ad"], alt, o["ad"] == secim, "lord", o["ad"])
			_lord_sayfasi(a, sayfa, String(secim) if secim != null else "")
			if secim != null:
				_gecmis_bolumu(a, sayfa, String(secim), "lord")
		"yerlesim":
			var yl: Array = K.yerlesimler.duplicate()
			var sira := {"sehir": 0, "kale": 1, "koy": 2}
			yl.sort_custom(func(x, y): return K.yer_krallik(x) < K.yer_krallik(y) or (K.yer_krallik(x) == K.yer_krallik(y) and (sira[x["tur"]] < sira[y["tur"]] or (x["tur"] == y["tur"] and x["ad"] < y["ad"]))))
			if secim == null:
				secim = yl[0]["ad"]
			var son := -2
			for y in yl:
				if K.yer_krallik(y) != son:
					son = K.yer_krallik(y)
					_grup(liste, K.kr(son)["ad"] if son >= 0 else "Bağımsız", u)
				var simge: String = {"sehir": "sehir", "kale": "kale", "koy": "koy"}[y["tur"]]
				_oge(a, liste, Ikon.kutu(simge, u * 0.36), y["ad"], YER_TUR[y["tur"]], y["ad"] == secim, "yerlesim", y["ad"])
			_yerlesim_sayfasi(a, sayfa, String(secim))
			_gecmis_bolumu(a, sayfa, String(secim), "yerlesim")
		"asker":
			if secim == null:
				secim = "piyade"
			for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
				_oge(a, liste, Ikon.kutu(TUR_SIMGE[t], u * 0.36), K.TUR_ADI[t], "%d altın" % K.FIYAT[t], t == secim, "asker", t)
			for k in 8:
				_grup(liste, K.KRALLIKLAR[k]["ad"], u)
				for id in K.Birlikler.kulturun(k):
					_oge(a, liste, Ikon.kutu(TUR_SIMGE[K.Birlikler.tur(id)], u * 0.36), K.Birlikler.ad(id), "Komutan" if K.Birlikler.komutan_mi(id) else K.KADEME_ADI[K.Birlikler.kademe(id)], id == secim, "asker", id)
			if K.Birlikler.var_mi(String(secim)):
				_birlik_sayfasi(a, sayfa, String(secim))
			else:
				_asker_sayfasi(a, sayfa, String(secim))
		"tarih":
			var yillar: Array = []
			for x in K.tarih:
				var yl := maxi(0, int(x[0]) - 1) / 120
				if not yillar.has(yl):
					yillar.append(yl)
			if not yillar.has(secim):
				secim = yillar[0] if not yillar.is_empty() else null
			for yl in yillar:
				_oge(a, liste, Ikon.kutu("haber", u * 0.36), "%d. yıl" % (yl + 1), "%d olay" % K.tarih.filter(func(x): return maxi(0, int(x[0]) - 1) / 120 == yl).size(), yl == secim, "tarih", yl)
			_tarih_sayfasi(a, sayfa, secim)
	a._kaydirilir(liste)
	a._kaydirilir(sayfa)

const MEVSIM := ["İlkbahar", "Yaz", "Sonbahar", "Kış"]

## Bir yılın olayları, mevsimlere ayrılmış; adlara dokununca sayfaları açılır.
static func _tarih_sayfasi(a, sayfa: VBoxContainer, yl) -> void:
	var K = Kampanya
	if yl == null:
		_metin(a, sayfa, "Tarihçe henüz boş. Savaşlar, fetihler, yıkılan krallıklar ve senin zaferlerin burada kalır.")
		return
	var olaylar: Array = K.tarih.filter(func(x): return maxi(0, int(x[0]) - 1) / 120 == int(yl))
	_ust(a, sayfa, Ikon.kutu("haber", a.u * 1.1), "%d. yıl" % (int(yl) + 1), "Gün %d – %d · %d olay" % [int(yl) * 120 + 1, int(yl) * 120 + 120, olaylar.size()], Tema.YAZI)
	var adlar: Array = K.Tarihce.adlar()
	var son := -1
	if _tarih_yili != int(yl):
		_tarih_yili = int(yl)
		_tarih_siniri = 80
	for x in olaylar.slice(0, _tarih_siniri):
		var m := (maxi(0, int(x[0]) - 1) % 120) / 30
		if m != son:
			son = m
			_bolum(a, sayfa, MEVSIM[m])
		a._haber_satiri(sayfa, "%d. gün: %s" % [x[0], x[2]], K.Tarihce.SIMGE[x[1]], adlar)
	if olaylar.size() > _tarih_siniri:
		var b: Button = a._dugme(sayfa, "Daha eski olaylar (%d)" % (olaylar.size() - _tarih_siniri), func():
			_tarih_siniri += 80
			ac(a))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

static var _tarih_yili := -1
static var _tarih_siniri := 80

static func _gecmis_bolumu(a, sayfa: VBoxContainer, ad: String, s: String) -> void:
	var l: Array = Kampanya.Tarihce.gecmis(ad, s)
	if l.is_empty():
		return
	_bolum(a, sayfa, "Tarihçesi")
	var adlar: Array = Kampanya.Tarihce.adlar().filter(func(x): return x[0] != ad)
	for x in l:
		a._haber_satiri(sayfa, "%d. gün: %s" % [x[0], x[2]], Kampanya.Tarihce.SIMGE[x[1]], adlar)

static func _topraklar(k: int) -> Array:
	return Kampanya.yerlesimler.filter(func(y): return Kampanya.yer_krallik(y) == k)

static func _grup(liste: VBoxContainer, metin: String, u: float) -> void:
	var l := Label.new()
	l.text = Turkce.buyuk(metin)
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.24))
	l.add_theme_color_override("font_color", Tema.ALTIN)
	liste.add_child(l)

static func _oge(a, liste: VBoxContainer, simge: Control, ad: String, alt: String, secili: bool, s: String, anahtar: Variant) -> void:
	var u: float = a.u
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = secili
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, u * 0.62)
	b.pressed.connect(func(): git(a, s, anahtar))
	liste.add_child(b)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = u * 0.12
	h.offset_right = -u * 0.12
	h.add_theme_constant_override("separation", int(u * 0.12))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var sm := CenterContainer.new()
	sm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	simge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sm.add_child(simge)
	h.add_child(sm)
	var l := Label.new()
	l.text = ad
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	l.add_theme_color_override("font_color", Tema.ALTIN_ACIK if secili else Tema.YAZI)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	var l2 := Label.new()
	l2.text = alt
	l2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", Tema.boy(u * 0.21))
	l2.add_theme_color_override("font_color", Tema.SOLUK)
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l2)

# ---------------------------------------------------------------- sayfa parçaları

static func _ust(a, sayfa: VBoxContainer, simge: Control, baslik: String, alt: String, alt_renk: Color) -> void:
	var u: float = a.u
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.25))
	sayfa.add_child(h)
	h.add_child(simge)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var t := Tema.baslik(baslik, u, 0.5)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(t)
	var l := Label.new()
	l.text = alt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	l.add_theme_color_override("font_color", alt_renk)
	v.add_child(l)
	var ay := Tema.ayrac(u)
	sayfa.add_child(ay)

static func _bolum(a, sayfa: VBoxContainer, metin: String) -> void:
	var u: float = a.u
	var l := Label.new()
	l.text = Turkce.buyuk(metin)
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	l.add_theme_color_override("font_color", Tema.ALTIN)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", int(u * 0.15))
	m.add_child(l)
	sayfa.add_child(m)

## Bilgi satırı; git_sekme verilirse değer dokunulabilir bağlantı olur.
static func _satir(a, sayfa: Control, simge: String, ad: String, deger: String, renk := Tema.YAZI, git_sekme := "", anahtar: Variant = null) -> void:
	var u: float = a.u
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.12))
	sayfa.add_child(h)
	if simge != "":
		h.add_child(Ikon.kutu(simge, u * 0.36))
	var l := Label.new()
	l.text = ad
	l.custom_minimum_size.x = u * 3.0
	l.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	l.add_theme_color_override("font_color", Tema.SOLUK)
	h.add_child(l)
	if git_sekme != "":
		var b := Button.new()
		b.text = deger
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", Tema.kalin_font())
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
		b.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.pressed.connect(func(): git(a, git_sekme, anahtar))
		h.add_child(b)
	else:
		var d := Label.new()
		d.text = deger
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", Tema.boy(u * 0.28))
		d.add_theme_color_override("font_color", renk)
		h.add_child(d)

## Bağlantı kutucukları (lordlar, yerleşimler...) yan yana akan düğmeler halinde.
static func _baglantilar(a, sayfa: VBoxContainer, ogeler: Array) -> void:
	var u: float = a.u
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", int(u * 0.1))
	f.add_theme_constant_override("v_separation", int(u * 0.08))
	sayfa.add_child(f)
	if ogeler.is_empty():
		var l := Label.new()
		l.text = "—"
		l.add_theme_color_override("font_color", Tema.SOLUK)
		f.add_child(l)
	for o in ogeler:  # [metin, simge, sekme, anahtar]
		var b := Button.new()
		b.text = o[0]
		b.icon = Ikon.doku(o[1])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(u * 0.32))
		b.add_theme_font_override("font", Tema.govde_fontu())
		b.add_theme_font_size_override("font_size", Tema.boy(u * 0.25))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = u * 0.55
		b.pressed.connect(func(): git(a, o[2], o[3]))
		f.add_child(b)

static func _metin(a, sayfa: VBoxContainer, m: String) -> void:
	var l := Label.new()
	l.text = m
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", Tema.boy(a.u * 0.27))
	l.add_theme_color_override("font_color", Tema.YAZI)
	sayfa.add_child(l)

static func _haritada_goster(a, sayfa: VBoxContainer, konum: Vector2) -> void:
	var u: float = a.u
	var b := Button.new()
	b.text = "Haritada göster"
	b.icon = Ikon.doku("hedef")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", int(u * 0.36))
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(u * 3.4, u * 0.62)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		a._pencere_kapat()
		var hs = HaritaSahne.ornek
		if hs:
			hs.takip_et = false
			hs.odak = hs._v3(konum))
	sayfa.add_child(b)

static func _yakin_yer(konum: Vector2) -> String:
	var en := ""
	var ed := INF
	for y in Kampanya.yerlesimler:
		var d: float = konum.distance_to(y["konum"])
		if d < ed:
			ed = d
			en = y["ad"]
	return en

# ---------------------------------------------------------------- sayfalar

static func _krallik_sayfasi(a, sayfa: VBoxContainer, k: int) -> void:
	var K = Kampanya
	var u: float = a.u
	var kd: Dictionary = K.kr(k)
	_ust(a, sayfa, Arma.yeni(k, u * 1.4), kd["ad"], kd["tarif"], kd["renk"].lightened(0.45))
	var yasiyor: bool = K.yasiyor(k)
	var topr := _topraklar(k)
	var lordlar: Array = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == k)
	var hukumdar := ""
	if k < K.LORDLAR.size() or k == K.IcSavas.ASI:
		hukumdar = K.IcSavas.hukumdar(k)
	elif k == K.OYUNCU_K:
		hukumdar = "Sen"
	_satir(a, sayfa, "taktik", "Durum", "Ayakta" if yasiyor else "Yıkıldı", Tema.YESIL if yasiyor else Tema.KIRMIZI)
	if hukumdar == "Sen" or not K.ordular.any(func(o): return o["tur"] == "lord" and o["ad"] == hukumdar):
		_satir(a, sayfa, "karakter", "Hükümdar", hukumdar)
	else:
		_satir(a, sayfa, "karakter", "Hükümdar", hukumdar, Tema.YAZI, "lord", hukumdar)
	var ns := topr.filter(func(y): return y["tur"] == "sehir").size()
	var nk := topr.filter(func(y): return y["tur"] == "kale").size()
	var nv := topr.filter(func(y): return y["tur"] == "koy").size()
	_satir(a, sayfa, "sehir", "Topraklar", "%d şehir · %d kale · %d köy" % [ns, nk, nv])
	var asker := 0
	for o in lordlar:
		if not o.get("esir", false):
			asker += Kampanya.toplam(o["birlik"])
	_satir(a, sayfa, "ordu", "Lord orduları", "%d lord · %d asker" % [lordlar.size(), asker])
	_satir(a, sayfa, "kalkan", "Toplam güç", str(int(K.krallik_gucu(k))))
	if k < K.iliski.size():
		var il: int = int(K.iliski[k])
		_satir(a, sayfa, "el", "Seninle ilişkisi", "%+d" % il, Tema.YESIL if il >= 0 else Tema.KIRMIZI)
	if k != K.OYUNCU_K and K.oyuncuya_dusman(k):
		_satir(a, sayfa, "", "Sana karşı", "Düşman", Tema.KIRMIZI)
	_bolum(a, sayfa, "Savaşta olduğu krallıklar")
	var dus: Array = []
	var bar: Array = []
	for j in K.krallik_listesi():
		if j == k or not K.yasiyor(j):
			continue
		var s: String = K.kr(j)["ad"]
		if K.savasta(k, j):
			dus.append([s, "kilic", "krallik", j])
		else:
			bar.append([s, "bayrak", "krallik", j])
	_baglantilar(a, sayfa, dus)
	_bolum(a, sayfa, "Barışta olduğu krallıklar")
	_baglantilar(a, sayfa, bar)
	_bolum(a, sayfa, "Lordlar")
	_baglantilar(a, sayfa, lordlar.map(func(o): return [o["ad"], "karakter", "lord", o["ad"]]))
	_bolum(a, sayfa, "Yerleşimler")
	_baglantilar(a, sayfa, topr.map(func(y): return [y["ad"], {"sehir": "sehir", "kale": "kale", "koy": "koy"}[y["tur"]], "yerlesim", y["ad"]]))
	_bolum(a, sayfa, "Ordu yapısı")
	var oran: Array = kd["oran"]
	var turler := ["piyade", "okcu", "suvari", "atli_okcu"]
	for i in 4:
		if float(oran[i]) > 0.0:
			_satir(a, sayfa, TUR_SIMGE[turler[i]], K.TUR_ADI[turler[i]], "%%%d" % int(round(float(oran[i]) * 100.0)), Tema.YAZI, "asker", turler[i])
	var silahlar: Array = []
	for p in kd["piyade"]:
		silahlar.append("%s %%%d" % [SILAH[p[0]][0], int(round(float(p[1]) * 100.0))])
	_satir(a, sayfa, "kilic", "Piyade silahları", ", ".join(silahlar))
	_satir(a, sayfa, "yetenek", "Asker becerisi", "%d / 100" % int(float(kd["beceri"]) * 100.0))

static func _lord_sayfasi(a, sayfa: VBoxContainer, ad: String) -> void:
	var K = Kampanya
	var u: float = a.u
	var bul: Array = K.ordular.filter(func(o): return o["tur"] == "lord" and o["ad"] == ad)
	if bul.is_empty():
		_metin(a, sayfa, "Bu lord artık yok.")
		return
	var o: Dictionary = bul[0]
	var k: int = o["krallik"]
	var kd: Dictionary = K.kr(k)
	var hukumdar: bool = K.IcSavas.hukumdar(k) == ad
	var rol := "Hükümdar" if hukumdar else ("Senin lordun" if k == K.OYUNCU_K else "Lord")
	var hane_armasi: Arma = K.Aileler.arma(ad, u * 1.4)
	_ust(a, sayfa, hane_armasi if hane_armasi != null else Arma.yeni(k, u * 1.4), ad, "%s · %s" % [rol, kd["ad"]], kd["renk"].lightened(0.45))
	_satir(a, sayfa, "krallik", "Krallığı", kd["ad"], Tema.YAZI, "krallik", k)
	var aile: Dictionary = K.Aileler.bul(ad)
	if not aile.is_empty():
		_satir(a, sayfa, "krallik", "Hanesi", "%s%s" % [aile["ad"], " · hükümdar hanesi" if aile["hane"] == 0 else ""])
	if k != K.OYUNCU_K:
		var bilgi: String = K.Kesif.komutan_bilgisi(o).strip_edges()
		_satir(a, sayfa, "taktik", "Savaşta", K.Komutan.KISILIK[K.Komutan.kisilik(o)][0] if bilgi.begins_with("Komutanı ") else "Bilinmiyor")
	if K.Hafiza.tanir(ad):
		var hx: Dictionary = K.Hafiza.bak(ad)
		_satir(a, sayfa, "el", "Gözünde", "%s · saygı %+d, korku %d, güven %+d" % [K.Hafiza.RUHLAR[K.Hafiza.ruh(ad)], int(hx["saygi"]), int(hx["korku"]), int(hx["guven"])])
		if not hx["ani"].is_empty():
			_metin(a, sayfa, K.Hafiza.ani_sozu(ad))
	var esir: bool = o.get("esir", false)
	var durum: String = "Senin esirin" if esir else DURUM.get(o.get("durum", ""), "—")
	_satir(a, sayfa, "hedef", "Ne yapıyor", durum, Tema.KIRMIZI if esir else Tema.YAZI)
	var goruluyor: bool = k == K.OYUNCU_K or k == K.oyuncu_krallik or K.Kesif.gorunen_ordular().has(o["id"])
	if not esir and not goruluyor:
		_satir(a, sayfa, "harita", "Nerede", "Bilinmiyor · gözcü ya da iz gerek", Tema.SOLUK)
	elif not esir:
		var yy := _yakin_yer(o["konum"])
		_satir(a, sayfa, "harita", "Nerede", yy + " yakınlarında", Tema.YAZI, "yerlesim", yy)
	if k < K.iliski.size():
		var il: int = int(K.iliski[k])
		_satir(a, sayfa, "el", "Krallıkla ilişkin", "%+d" % il, Tema.YESIL if il >= 0 else Tema.KIRMIZI)
	if not esir:
		_bolum(a, sayfa, "Ordusu")
		var b: Dictionary = o["birlik"]
		_satir(a, sayfa, "asker", "Toplam", "%d asker" % Kampanya.toplam(b))
		for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
			if int(b[t]) > 0:
				_satir(a, sayfa, TUR_SIMGE[t], "   " + K.TUR_ADI[t], str(b[t]), Tema.YAZI)
		var gm: String = a._guc_metni(K.oyuncu(), o)
		_satir(a, sayfa, "taktik", "Güç", gm.trim_prefix("Onlar ").trim_suffix("."), Tema.KIRMIZI if "güçlü" in gm else Tema.YESIL)
	var akraba: Array = K.Aileler.akrabalar(ad)
	if not akraba.is_empty():
		_bolum(a, sayfa, "Akrabaları")
		_baglantilar(a, sayfa, akraba.map(func(x): return [x["ad"], "karakter", "lord", x["ad"]]))
		if K.statu == "kral" and k != K.OYUNCU_K:
			var pay := roundi(K.Aileler.ikna_etkisi(ad) * 100.0)
			if pay != 0:
				_metin(a, sayfa, "Aile bağının ikna şansına etkisi: %+d puan." % pay)
	_bolum(a, sayfa, "Toprakları")
	var tp: Array = K.yerlesimler.filter(func(y): return y["sahip"] == ad)
	_baglantilar(a, sayfa, tp.map(func(y): return [y["ad"], {"sehir": "sehir", "kale": "kale", "koy": "koy"}[y["tur"]], "yerlesim", y["ad"]]))
	if not esir and goruluyor:
		_haritada_goster(a, sayfa, o["konum"])

static func _yerlesim_sayfasi(a, sayfa: VBoxContainer, ad: String) -> void:
	var K = Kampanya
	var u: float = a.u
	var bul: Array = K.yerlesimler.filter(func(y): return y["ad"] == ad)
	if bul.is_empty():
		return
	var y: Dictionary = bul[0]
	var kd: Dictionary = K.kr(y["krallik"])
	var resim := YerlesimResmi.new()
	resim.custom_minimum_size = Vector2(u * 2.2, u * 1.7)
	resim.tur = y["tur"]
	resim.renk = kd["renk"]
	resim.biyom = K.biyom(y["konum"].x, y["konum"].y)
	resim.tohum = hash(y["ad"])
	var bagimsiz: bool = K.yer_krallik(y) < 0
	_ust(a, sayfa, resim, y["ad"], "%s · %s" % [YER_TUR[y["tur"]], "Bağımsız" if bagimsiz else kd["ad"]], Tema.YAZI if bagimsiz else kd["renk"].lightened(0.45))
	if bagimsiz:
		_satir(a, sayfa, "krallik", "Krallığı", "Bağımsız")
	else:
		_satir(a, sayfa, "krallik", "Krallığı", kd["ad"], Tema.YAZI, "krallik", y["krallik"])
	_satir(a, sayfa, "kale", "Mimarisi", HaritaSahne.Mimari.bicim(K.bolge(y["konum"].x, y["konum"].y))["ad"])
	var sahip: String = y["sahip"]
	if K.ordular.any(func(o): return o["tur"] == "lord" and o["ad"] == sahip):
		_satir(a, sayfa, "karakter", "Sahibi", sahip, Tema.YAZI, "lord", sahip)
	else:
		_satir(a, sayfa, "karakter", "Sahibi", sahip)
	_satir(a, sayfa, "altin", "Refah", "%d · %s" % [int(K.refah(y)), K.refah_adi(y)])
	_satir(a, sayfa, "asker", "Milis", str(K.milis(y)))
	if y["tur"] != "koy":
		_satir(a, sayfa, "kalkan", "Garnizon", "%d asker" % Kampanya.toplam(K.garnizon(y)))
	if y.has("gonullu") and not K.oyuncuya_dusman(K.yer_krallik(y)):
		_satir(a, sayfa, "moral", "Gönüllüler", str(Kampanya.toplam(y["gonullu"])))
	if bagimsiz:
		_satir(a, sayfa, "altin", "Himaye haracı", "günde %d altın%s" % [K.himaye_geliri(y), " · himayende" if K.himayede(y) else ""])
	else:
		_satir(a, sayfa, "altin", "Vergi geliri", "günde ~%d altın" % int(K.vergi_geliri(y)))
	K.pazar_hazirla(y)
	var ur: Array = []
	for m in y.get("uretim", []):
		ur.append(K.MALLAR[m][0])
	_satir(a, sayfa, "pazar", "Ürettikleri", ", ".join(ur) if not ur.is_empty() else "—")
	_satir(a, sayfa, "harita", "Arazi", {"ova": "Ova", "orman": "Orman", "dag": "Dağlık", "kar": "Karlı dağ", "col": "Çöl", "bozkir": "Bozkır", "kiyi": "Kıyı", "volkan": "Volkanik"}.get(resim.biyom, resim.biyom))
	if K.turnuva_var_mi(y):
		_satir(a, sayfa, "kupa", "Turnuva", "%d. güne kadar" % K.Turnuva.bitis(y), Tema.ALTIN_ACIK)
	_satir(a, sayfa, "krallik", "Durum", "Tarafsız" if bagimsiz else ("Savaşta" if K.krallik_savasta(y["krallik"]) else "Barışta"),
		Tema.KIRMIZI if not bagimsiz and K.krallik_savasta(y["krallik"]) else Tema.YESIL)
	_bolum(a, sayfa, "Yakındaki yerleşimler")
	var yakin: Array = K.yerlesimler.filter(func(z): return z != y and z["konum"].distance_to(y["konum"]) < 32.0)
	yakin.sort_custom(func(p, q): return p["konum"].distance_to(y["konum"]) < q["konum"].distance_to(y["konum"]))
	_baglantilar(a, sayfa, yakin.slice(0, 6).map(func(z): return [z["ad"], {"sehir": "sehir", "kale": "kale", "koy": "koy"}[z["tur"]], "yerlesim", z["ad"]]))
	_haritada_goster(a, sayfa, y["konum"])

static func _birlik_sayfasi(a, sayfa: VBoxContainer, id: String) -> void:
	var K := Kampanya
	var B := K.Birlikler
	var u: float = a.u
	var b: Array = B.LISTE[id]
	var t: String = b[2]
	_ust(a, sayfa, Ikon.kutu(TUR_SIMGE[t], u * 1.2), b[0], b[9], K.KRALLIKLAR[b[1]]["renk"].lightened(0.45))
	_satir(a, sayfa, "krallik", "Kültürü", K.KRALLIKLAR[b[1]]["ad"], Tema.YAZI, "krallik", b[1])
	_satir(a, sayfa, "yetenek", "Rütbesi", "Komutan · orduya +%%%d güç" % int(B.KOMUTAN_GUC * 100) if B.komutan_mi(id) else K.KADEME_ADI[b[3]])
	_satir(a, sayfa, "kalkan", "Savaş gücü", "%.2f (acemi piyade = 1)" % (K.GUC[t] * (1.0 + K.KADEME_GUC[b[3]]) * B.carpan(id)))
	if b[4] != "":
		_satir(a, sayfa, "kilic", "Silahı", SILAH[b[4]][0])
	if b[7] != "":
		_satir(a, sayfa, "pazar", "Teçhizatı", "%s · bir yük %d askeri donatır" % [K.MALLAR[b[7]][0], B.DONANIM])
	_satir(a, sayfa, "altin", "Maaşı", "günde %.1f altın" % B.er_maasi(id))
	_satir(a, sayfa, "asker", "Ordunda", str(B.adet(K.oyuncu(), id)))
	var onceki: Array = B.LISTE.keys().filter(func(x): return id in B.LISTE[x][8])
	if not onceki.is_empty():
		_bolum(a, sayfa, "Yetiştiği birlikler")
		_baglantilar(a, sayfa, onceki.map(func(x): return [B.ad(x), TUR_SIMGE[B.tur(x)], "asker", x]))
	if not b[8].is_empty():
		_bolum(a, sayfa, "Terfi yolları")
		_baglantilar(a, sayfa, b[8].map(func(x): return [B.ad(x), TUR_SIMGE[B.tur(x)], "asker", x]))

static func _asker_sayfasi(a, sayfa: VBoxContainer, t: String) -> void:
	var K = Kampanya
	var u: float = a.u
	_ust(a, sayfa, Ikon.kutu(TUR_SIMGE[t], u * 1.2), K.TUR_ADI[t], TUR_TARIF[t], Tema.YAZI)
	_satir(a, sayfa, "altin", "Toplama ücreti", "%d altın (acemi)" % K.FIYAT[t])
	_satir(a, sayfa, "kalkan", "Savaş gücü", "%.2f (piyade = 1)" % K.GUC[t])
	_bolum(a, sayfa, "Kademeler")
	for i in 3:
		var maas: float = K.MAAS[t] * K.KADEME_MAAS[i]
		var yuk := ""
		if i < 2:
			yuk = " · sonraki kademe: %d tecrübe, %d altın" % [int(K.YUKSELTME[i][0]), K.YUKSELTME[i][1]]
		_satir(a, sayfa, "yetenek", K.KADEME_ADI[i], "Güç +%%%d · maaş %.0f/gün%s" % [int(K.KADEME_GUC[i] * 100.0), maas, yuk])
	_bolum(a, sayfa, "Bu askeri yetiştiren krallıklar")
	var idx := ["piyade", "okcu", "suvari", "atli_okcu"].find(t)
	var kl: Array = []
	for k in K.krallik_listesi():
		var o: float = float(K.kr(k)["oran"][idx])
		if o > 0.0:
			kl.append(["%s %%%d" % [K.kr(k)["ad"], int(round(o * 100.0))], "krallik", "krallik", k])
	_baglantilar(a, sayfa, kl)
	if t == "piyade":
		_bolum(a, sayfa, "Piyade silahları")
		for s in SILAH:
			_satir(a, sayfa, {"kilic": "kilic", "mizrak": "mizrak", "balta": "e_balta", "iki_elli": "ikiel", "topuz": "kalkan"}[s], SILAH[s][0], SILAH[s][1])
