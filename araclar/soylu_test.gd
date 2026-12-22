extends Node
## 0.66: lord bağlılığı, saray koltukları, istekler, tımar, krallık vergisi, meclis oyu, veraset, kopuş, kayıt.
const YUVA := 902066
const S := preload("res://kod/kampanya/soylular.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _lord_yap(n: int) -> Array:
	var l: Array = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik != K.OYUNCU_K and o.get("lord_no", 0) > 2).slice(0, n)
	for o in l:
		o.krallik = K.OYUNCU_K
		for y in K.yerlesimler:
			if y.sahip == o.ad:
				y.sahip = "Biri"
	return l

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("lord", 0, false)
	seed(66)
	K.savaslar.clear()
	denetle(S.etki("vergi") == 0.0 and S.krallik_vergisi() == 0 and S.vergi_sec(1) != "", "kral değilken soylu düzeni yok")
	K.krallik_kur("Hisar")
	var s: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir").slice(0, 3) + K.yerlesimler.filter(func(a): return a.tur == "koy" and not a.get("bagimsiz", false)).slice(0, 3)
	for q in s:
		q.sahip = "Sen"
		q.krallik = K.OYUNCU_K
		if q.tur == "sehir":
			q.garnizon = {"piyade": 20, "okcu": 12, "suvari": 0, "atli_okcu": 0}
	var g: int = K.gunluk_gelir()
	var o: int = K.ordu_siniri()
	S.durum()
	denetle(K.gunluk_gelir() == g and K.ordu_siniri() == o, "boş saray nötr")
	K.Yonetim.kur("Hisar", s[0].ad, "feodal")
	var l := _lord_yap(4)
	_baglilik(l)
	_koltuk(l)
	_timar(l, s)
	_vergi(l, s)
	_istek(l, s)
	_meclis(l)
	_kopus(l, s)
	_veraset()
	_kayit()
	_pencere()
	_dusus()
	K.kayit_sil(YUVA)
	print("SOYLU · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _baglilik(l: Array) -> void:
	denetle(S.lordlar().size() >= 4 and S.bag(l[0].ad) == 50.0, "yeni lord ellide başlar")
	for o in K.ordular.filter(func(x): return x.tur == "lord"):
		denetle(S.HUYLAR.has(S.huy(o.ad)) and S.huy(o.ad) == S.huy(o.ad), "huy sabit")
	var b0: float = S.bag_hedefi(l[0].ad)
	K.altin = 1000
	denetle(S.hediye(l[0].ad) == "" and K.altin == 900 and S.bag(l[0].ad) > 50.0 and S.bag_hedefi(l[0].ad) > b0, "armağan")
	S.hediye(l[0].ad)
	S.hediye(l[0].ad)
	denetle(S.hediye(l[0].ad) != "", "armağan sınırı")
	for i in 90:
		S.kayit(l[0].ad).ihsan = move_toward(S.kayit(l[0].ad).ihsan, 0.0, 0.5)
	denetle(is_equal_approx(S.bag_hedefi(l[0].ad), b0), "hatır söner")
	for o in l:
		denetle(S.bag_hedefi(o.ad) > S.KOPUS + 5.0, "topraksız lord hemen kopmaz (%s %.0f)" % [S.huy(o.ad), S.bag_hedefi(o.ad)])

func _koltuk(l: Array) -> void:
	var v: float = K.Yonetim.etki("vergi")
	denetle(S.koltuk_ver("defterdar", l[0].ad) == "" and K.Yonetim.etki("vergi") > v and S.koltugu(l[0].ad) == "defterdar", "koltuk etkisi")
	denetle(S.koltuk_ver("komutan", l[0].ad) != "" and S.koltuk_ver("defterdar", l[1].ad) != "" and S.koltuk_ver("yok", l[1].ad) != "" and S.koltuk_ver("komutan", "Hiç Kimse") != "", "geçersiz atamalar")
	S.durum().koltuk_gun.defterdar = K.gun() - 20
	var b: float = S.kayit(l[0].ad).ihsan
	denetle(S.koltuk_ver("defterdar", l[1].ad) == "" and S.kayit(l[0].ad).ihsan < b, "koltuktan inen kırılır")
	for ad in ["Corvin Gri", "Lysa Dikendil"]:
		denetle(S.yetenek(ad, {"Corvin Gri": "defterdar", "Lysa Dikendil": "sansolye"}[ad]) == 3, "işin ehli yoldaş " + ad)
	K.yoldaslar.append(K.Yoldas.yeni("Lysa Dikendil", 0.6))
	denetle(S.koltuk_adaylari("sansolye")[0] == "Lysa Dikendil" or S.yetenek(S.koltuk_adaylari("sansolye")[0], "sansolye") == 3, "ehil önde")
	denetle(S.koltuk_ver("sansolye", "Lysa Dikendil") == "" and K.Yonetim.etki("ikna") >= 10.0, "yoldaş koltukta")
	K.yoldaslar.clear()
	S.gunluk()
	denetle(not S.durum().koltuk.has("sansolye"), "giden yoldaşın koltuğu boşalır")

func _timar(l: Array, s: Array) -> void:
	var ad: String = l[2].ad
	var b: float = S.bag_hedefi(ad)
	denetle(S.toprak_ver(ad, s[0]) != "" , "başkent verilmez")
	denetle(S.toprak_ver(ad, s[4]) == "" and s[4].sahip == ad and S.bag_hedefi(ad) > b, "tımar bağlar")
	denetle(S.toprak_ver(ad, s[4]) != "", "başkasının toprağı verilmez")
	var b2: float = S.kayit(l[3].ad).ihsan
	denetle(S.toprak_al(s[4]) != "", "yeni tımar hemen geri alınmaz")
	s[4].timar.gun = -50
	denetle(S.toprak_al(s[4]) == "" and s[4].sahip == "Sen" and S.kayit(ad).ihsan < 0.0 and S.kayit(l[3].ad).ihsan < b2, "geri almak herkesi kırar")
	denetle(S.toprak_al(s[4]) != "", "kendi toprağın geri alınmaz")
	S.kayit(ad).ihsan = 0.0

func _vergi(l: Array, s: Array) -> void:
	S.toprak_ver(l[2].ad, s[1])
	var g: int = K.gunluk_gelir()
	var h: float = S.bag_hedefi(l[2].ad)
	denetle(S.krallik_vergisi() == 0 and S.vergi_sec(2) == "" and S.krallik_vergisi() > 0 and K.gunluk_gelir() > g and S.bag_hedefi(l[2].ad) < h, "krallık vergisi (%d)" % S.krallik_vergisi())
	S.vergi_sec(0)
	denetle(S.vergi_sec(1) != "", "indirilen vergi hemen artmaz")
	s[2].sahip = l[1].ad
	denetle(S.toprak_al(s[2]) != "", "lordun kendi mülkü alınmaz")
	s[2].sahip = "Sen"

func _istek(l: Array, s: Array) -> void:
	var d: Dictionary = S.durum()
	K.altin = 2000
	d.istek_gun = 0
	S._istek_gunu()
	denetle(not d.istek.is_empty() and S.istek_metni(d.istek) != "", "istek gelir")
	for t in [["altin", ""], ["toprak", s[5].ad], ["koltuk", "kahya"], ["vergi", ""]]:
		d.vergi = 1
		d.istek = {"lord": l[3].ad, "tur": t[0], "yer": t[1], "gun": K.gun()}
		S.kayit(l[3].ad).ihsan = 0.0
		denetle("%" + "s" not in S.istek_metni(d.istek) and S.istek_yanitla(true) == "" and S.kayit(l[3].ad).ihsan > 0.0 and d.istek.is_empty(), "istek kabul " + t[0])
	denetle(s[5].sahip == l[3].ad and S.koltugu(l[3].ad) == "kahya" and d.vergi == 0, "istekler yerine geldi")
	d.istek = {"lord": l[3].ad, "tur": "altin", "yer": "", "gun": K.gun()}
	S.kayit(l[3].ad).ihsan = 0.0
	K.altin = 0
	denetle(S.istek_yanitla(true) != "" and not d.istek.is_empty(), "parasız kabul olmaz")
	denetle(S.istek_yanitla(false) == "" and S.kayit(l[3].ad).ihsan < 0.0, "ret kırar")
	d.istek = {"lord": l[3].ad, "tur": "altin", "yer": "", "gun": K.gun() - 10}
	S._istek_gunu()
	denetle(d.istek.is_empty() and S.kayit(l[3].ad).ihsan <= -20.0, "yanıtsız istek")
	S.kayit(l[3].ad).ihsan = 0.0
	# Başka yoldan karşılanan ve konusu kalmayan istek
	S.durum().koltuk.clear()
	d.istek = {"lord": l[1].ad, "tur": "koltuk", "yer": "yargic", "gun": K.gun()}
	S.durum().koltuk.yargic = l[1].ad
	S.istek_tazele()
	denetle(d.istek.is_empty() and S.kayit(l[1].ad).ihsan > 0.0, "elle verilen koltuk isteği kapatır")
	var ih: float = S.kayit(l[1].ad).ihsan
	d.istek = {"lord": l[1].ad, "tur": "esir", "yer": "Yok Biri", "gun": K.gun()}
	S.istek_tazele()
	denetle(d.istek.is_empty() and S.kayit(l[1].ad).ihsan == ih, "konusu kalmayan istek cezasız düşer")

func _meclis(l: Array) -> void:
	var T := K.Yonetim
	T.durum().bicim = "feodal"
	var m: Array = T.meclis("toprak", 0)
	denetle(m.size() == 3 + S.lordlar().size(), "lordlar oy verir")
	var hayir: Array = T.meclis("toprak", 0).filter(func(o): return o[2])
	denetle(hayir.size() > 0, "köylüden yana kanuna lordlar direnir")
	K.altin = 1000
	S.kayit(hayir[0][0]).bag = 50.0
	denetle(S.kulis(hayir[0][0]) == "" and K.altin == 940 and T.meclis("toprak", 0).filter(func(o): return o[0] == hayir[0][0])[0][1], "kulis")
	S.kayit(hayir[0][0]).bag = 10.0
	denetle(S.kulis(hayir[0][0]) != "", "küskünle kulis olmaz")
	S.kayit(hayir[0][0]).bag = 50.0
	T.durum().kanun_gun = -999
	T.durum().bicim = "mutlak"
	T.kanun_cikar("soz", 0)
	denetle(not K.taht.has("kulis"), "kulis bir oylamalık")
	T.durum().bicim = "feodal"
	T.durum().kanun.soz = 1

func _kopus(l: Array, s: Array) -> void:
	var o: Dictionary = l[2]
	S.kayit(o.ad).bag = 20.0
	denetle(S.emir_engeli(o.ad) != "" and S.emir_engeli(l[1].ad) == "", "küskün lord emir dinlemez")
	var m: float = K.taht.mesruiyet
	S._kop(o)
	denetle(o.krallik != K.OYUNCU_K and s[1].krallik == o.krallik and K.taht.mesruiyet < m and not S.durum().lord.has(o.ad), "kopan lord toprağını götürür")
	s[1].krallik = K.OYUNCU_K
	s[1].sahip = "Sen"

func _veraset() -> void:
	denetle(S.varisler().is_empty(), "evlenmeden varis yok")
	K.es = {"ad": "Ay", "varis": "Ekin 2", "gun": K.gun() - 15}
	var v := S.varisler()
	denetle(v.size() == 3 and v[0][0] == "Ekin 2" and v[1][0] != v[2][0] and v == S.varisler(), "üç aday")
	denetle(S.varis_sec(1) != "", "en büyük kanda seçim yok")
	denetle(S.veraset_sec("secilen") == "" and S.varis_sec(2) == "" and K.es.varis == v[2][0] and S.varisler() == v and S.secili_varis() == 2, "hükümdar seçer")
	denetle(S.veraset_sec("meclis") == "" and v.any(func(x): return x[0] == K.es.varis), "meclis seçer")
	denetle(S.veraset_sec("buyuk") == "" and K.es.varis == "Ekin 2", "en büyük kana dönüş")
	for d in S.VERASET:
		for h in S.VARIS_HUYU:
			S.durum().veraset = d
			K.altin = 100
			denetle(S.devral() != "" and K.altin >= 0, "devir %s" % d)
	S.durum().veraset = "secilen"
	S.varis_sec(1)
	K.destek = 80
	denetle(S.veraset_sec("meclis") == "", "meclis")
	K.es.varis = "Ekin 2"
	S.varis_tazele()
	var gosterilen: String = K.es.varis
	S.devral()
	denetle(K.es.varis == gosterilen, "gösterilen varis geçer")
	S.durum().veraset = "secilen"
	S.varis_sec(1)
	K.destek = 80
	denetle(K.miras_devret() == "" and K.oyuncu_adi == v[1][0] and K.taht.tac == 0, "seçilen varis tahta geçer")

func _kayit() -> void:
	S.durum().vergi = 1
	S.durum().veraset = "meclis"
	S.durum().istek = {"lord": S.lordlar()[0].ad, "tur": "altin", "yer": "", "gun": K.gun()}
	var once: Dictionary = K.soylular.duplicate(true)
	denetle(K.kaydet() and K.yukle(), "kayıt")
	denetle(K.soylular.vergi == 1 and K.soylular.veraset == "meclis" and K.soylular.istek == once.istek and K.soylular.koltuk == once.koltuk and K.soylular.lord == once.lord, "geri yüklendi")
	for bozuk in [null, 1, {"lord": {"A": 3, "B": {"bag": NAN}}, "koltuk": {"komutan": 5, "yok": "x"}, "vergi": 9.5, "veraset": 3, "istek": {"lord": "A", "tur": "yok"}}, {"lord": [], "koltuk": []}]:
		var t := S.dogrula(bozuk)
		denetle(t.vergi in [0, 1, 2] and t.veraset == "buyuk" and t.istek.is_empty() and t.koltuk.is_empty() and t.lord.values().all(func(x): return x.bag == 50.0), "bozuk %s" % [bozuk])

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	var ui := HaritaArayuz.new()
	add_child(ui)
	K.altin = 3000
	K.es = {"ad": "Ay", "varis": "Ekin 3", "gun": K.gun()}
	Klan.ac(ui, "krallik")
	denetle(_bas(ui, "Soylular"), "klandan soylular")
	denetle(_bas(ui, "Reddet") and S.durum().istek.is_empty(), "pencereden yanıt")
	var a: int = K.altin
	for q in S.durum().lord:
		S.kayit(q).ihsan = 0.0
	denetle(_bas(ui, "Armağan") and K.altin == a - 100, "pencereden armağan")
	S.durum().koltuk.clear()
	ui._soylular_penceresi()
	denetle(_bas(ui, "Ata") and _bas(ui, "Ata") and S.durum().koltuk.size() == 1, "pencereden koltuk")
	denetle(_bas(ui, "Tımar") and _bas(ui, "Ver") and _bas(ui, "Vazgeç") and ui.pencere_acik(), "tımar onay ister")
	ui._soylular_penceresi()
	S.durum().veraset = "secilen"
	ui._soylular_penceresi()
	denetle(_bas(ui, "Varis yap") and K.es.varis != "Ekin 3", "pencereden varis")
	for i in [0, 2]:
		ui._kanun_onay("asker", i, 0)
	denetle(ui.pencere_acik(), "oy penceresi")
	S.kayit(S.lordlar()[0].ad).bag = 5.0
	ui._lord_emir_penceresi(S.lordlar()[0])
	denetle(not _bas(ui, "Beni takip et"), "küskün lorda emir verilmez")
	ui.free()

func _dusus() -> void:
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1
	S.gunluk()
	denetle(K.soylular.is_empty(), "taç düşünce saray dağılır")
