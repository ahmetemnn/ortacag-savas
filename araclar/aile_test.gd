extends Node
## 0.72: yaş, çocuk, eğitim, varis, evlendirme, ölüm, soy ağacı, eski kayıt, pencere.
const YUVA := 902072
const F := preload("res://kod/kampanya/aile.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	_yas()
	_cocuk()
	_miras()
	_olum()
	_kayit()
	_inceleme()
	_uzun()
	await _pencere()
	K.kayit_sil(YUVA)
	print("AİLE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni() -> void:
	K.oyuncu_gorunus = {"yas": 1}
	K.oyuncu_adi = "Aren"
	K.yeni_oyun("lord", 0, false)
	seed(72)
	K.altin = 5000
	K.un = 100

func _evlen() -> void:
	K.iliski[3] = 50
	denetle(K.evlen(3) == "", "evlilik")

func _yas() -> void:
	_yeni()
	denetle(F.yas() == 30 and F.durum().yaslan and not F.durum().olum and F.can() == 0.0 and F.ikna() == 0.0, "başlangıç yaşı")
	for g in 80:
		F.gunluk()
	denetle(F.yas() == 40, "seksen günde on yaş (%d)" % F.yas())
	F.durum().yas = 60.0
	denetle(F.can() == -15.0 and F.ikna() == 4.0 and F.olum_sansi() == 0.0, "yaşlılık")
	var c: float = K.oyuncu_gelisimi().can
	F.ayar("yaslan")
	denetle(K.oyuncu_gelisimi().can == c + 15.0, "kapatılınca can döner")
	F.gunluk()
	denetle(F.yas() == 60, "kapalıyken yaşlanmaz")

func _cocuk() -> void:
	_yeni()
	for g in 100:
		F._dogum_gunu()
	denetle(F.durum().cocuklar.is_empty(), "evlenmeden çocuk yok")
	_evlen()
	F._dogum_gunu()
	denetle(F.durum().cocuklar.is_empty(), "düğünün ertesi günü çocuk yok")
	K.es.yas = 25
	for g in 400:
		K.saat += 24.0
		F._dogum_gunu()
	denetle(F.durum().cocuklar.size() in range(1, F.COCUK_AZAMI + 1), "çocuklar (%d)" % F.durum().cocuklar.size())
	F.durum().cocuklar.clear()
	F.durum().cocuklar.append(F.uye("Umay"))
	var u := F.bul("Umay")
	denetle(F.egit("Umay", "kilic") != "", "bebek eğitilmez")
	u.yas = 5.0
	var a: int = K.altin
	denetle(F.egit("Umay", "kilic") == "" and K.altin == a - 80 and F.egit("Umay", "kilic") != "" and F.egit("Umay", "yok") != "", "hoca")
	for g in 40:
		F._buyut(1.0)
	denetle(absf(float(u.bilgi.kilic) - 52.0) < 0.1 and int(u.yas) == 10, "bilgi birikir %s" % [u])
	denetle(F.egit("Umay", "saray") == "", "hoca değişir")
	for g in 45:
		F._buyut(1.0)
	denetle(F.yetiskin(u) and u.egitim == "" and K.es.varis == "Umay" and u.bilgi.kilic > 50.0 and u.bilgi.saray > 40.0, "yetişkin varis olur")
	denetle(F.mirasi(u).tek_el == 6 and F.mirasi(u).has("liderlik"), "miras becerisi %s" % [F.mirasi(u)])
	denetle(F.ad_ver("Umay", " Kam[an] ") == "" and K.es.varis == "Kaman" and F.ad_ver("Kaman", "  ") != "", "ad değiştirme")
	# Evlendirme
	var il: int = K.iliski[5]
	denetle(F.evlendir("Kaman", 99) != "" and F.evlendir("Kaman", 5) == "" and K.iliski[5] == mini(100, il + 18) and F.bul("Kaman").is_empty() and K.es.varis != "Kaman", "başka saraya düğün")

func _cocuklu() -> void:
	_yeni()
	_evlen()
	for x in [["Tuna", 20.0, {"kilic": 100.0}], ["Nil", 16.0, {}], ["Alp", 4.0, {}]]:
		F.durum().cocuklar.append(F.uye(x[0], x[1], x[2]))
	F._varis_tazele()

func _miras() -> void:
	_cocuklu()
	denetle(K.es.varis == "Tuna" and F.yetiskinler().size() == 2, "en büyük çocuk varis")
	denetle(K.miras_devret() != "", "on dört gün dolmadan devir yok")
	K.saat += 24.0 * 14
	var t: int = K.yetenek_al("tek_el")
	var para: int = K.altin
	denetle(K.miras_devret() == "" and K.oyuncu_adi == "Tuna" and F.yas() == 20 and K.yetenek_al("tek_el") == t + 12 and K.altin == para, "çocuk başa geçer")
	denetle(F.durum().cocuklar.size() == 2 and K.es.is_empty() and F.durum().agac.size() == 1 and F.durum().agac[0].ad == "Aren" and F.durum().agac[0].son == "emekli", "soy ağacı")
	denetle(F.ogrenme() > 1.0, "nasihat")
	denetle(F.ozler().is_empty() and F.kardesler().size() == 2 and K.miras_engeli() != "", "kardeşler çocuk sayılmaz, devirler arasında beklenir")
	K.saat += 24.0 * 14
	# Bekâr reis yetişkin kardeşine devredebilir
	denetle(K.miras_engeli() == "" and K.miras_devret() == "" and K.oyuncu_adi == "Nil", "evlenmeden akrabaya devir")
	denetle(K.miras_devret() != "", "yetişkin yoksa devir yok")
	# Kral ve veraset düzeni
	_cocuklu()
	K.krallik_kur("Hisar")
	var s: Dictionary = K.yerlesimler.filter(func(y): return y.tur == "sehir")[0]
	s.sahip = "Sen"
	s.krallik = K.OYUNCU_K
	K.Yonetim.kur("Hisar", s.ad, "feodal")
	var v: Array = K.Soylular.varisler()
	denetle(v.size() == 5 and v[0][0] == "Tuna" and v[1][0] == "Nil" and v[2][0] == K.es.ilk_varis, "varis adayları %s" % [v])
	denetle(K.Soylular.veraset_sec("secilen") == "" and K.Soylular.varis_sec(1) == "" and K.es.varis == "Nil", "varis seçimi")
	K.saat += 24.0 * 14
	denetle(K.miras_devret() == "" and K.oyuncu_adi == "Nil" and K.statu == "kral", "seçilen varis hükümdar")

func _olum() -> void:
	_cocuklu()
	for i in 200:
		F.yenilgi()
	denetle(K.oyuncu_adi == "Aren", "kapalıyken ölüm yok")
	F.ayar("olum")
	F.durum().yas = 70.0
	denetle(F.olum_sansi() > 0.0 and F.olum_sansi() < 0.05, "yaşlı ölüm olasılığı")
	var n := 0
	while K.oyuncu_adi == "Aren" and n < 2000:
		F.yenilgi()
		n += 1
	denetle(K.oyuncu_adi == "Tuna" and n > 1 and F.durum().agac[-1].son == "öldü" and F.durum().has("duyuru") and F.yas() == 20, "savaşta ölüm (%d)" % n)
	# Çocuksuz ve bekâr reis ölünce de oyun sürer
	_yeni()
	F.ol("denendi")
	denetle(K.oyuncu_adi != "Aren" and K.oyuncu_adi != "" and F.yas() == 24 and K.ordular.size() > 0, "uzak akraba")
	denetle(K.kaydet() and K.yukle(), "ölümden sonra kayıt")

func _kayit() -> void:
	_cocuklu()
	F.durum().agac.append({"ad": "Dede", "es": "Nine", "yas": 70, "son": "öldü", "gun": 1, "un": 5, "cocuk": 2})
	var once: Dictionary = K.aile.duplicate(true)
	denetle(K.kaydet() and K.yukle(), "kayıt")
	for a in once:
		denetle(K.aile[a] == once[a], "geri geldi %s: %s | %s" % [a, once[a], K.aile[a]])
	K.aile = {}
	denetle(K.kaydet() and K.yukle() and not F.durum().yaslan and not F.durum().olum and F.yas() == 30, "eski kayıtta kapalı")
	for bozuk in [null, 5, {"yas": NAN, "cocuklar": [1, {"ad": 5}, {"ad": "A", "yas": INF, "egitim": 7, "bilgi": {"x": 1, "kilic": "z"}}], "agac": {}, "olum": 3}, {"cocuklar": 4, "agac": [{"ad": 1}]}]:
		var t := F.dogrula(bozuk)
		denetle(t.is_empty() or (t.yas == 30.0 and not t.olum and t.agac.is_empty() and t.cocuklar.all(func(c): return c.egitim == "" and is_finite(c.yas))), "bozuk %s" % [bozuk])

## İncelemede bulunan hatalar
func _inceleme() -> void:
	# Meclis: üçten çok aday, her huydan lord
	_cocuklu()
	for x in ["Sera", "Aral"]:
		F.durum().cocuklar.append(F.uye(x, 18.0))
	K.krallik_kur("Hisar")
	var s: Dictionary = K.yerlesimler.filter(func(y): return y.tur == "sehir")[0]
	s.sahip = "Sen"
	s.krallik = K.OYUNCU_K
	K.Yonetim.kur("Hisar", s.ad, "feodal")
	for o in K.ordular.filter(func(q): return q.tur == "lord" and q.lord_no > 2).slice(0, 12):
		o.krallik = K.OYUNCU_K
	var hepsi := {}
	for h in K.Soylular.VARIS_HUYU:
		for c in F.durum().cocuklar:
			c.huy = "tutumlu"
		F.durum().cocuklar[-1].huy = h
		K.es.varis = "?"
		denetle(K.Soylular.veraset_sec("meclis") == "" and K.Soylular.varisler().any(func(v): return v[0] == K.es.varis), "meclis seçer " + h)
		hepsi[K.es.varis] = true
	# Elle seçilen varis, çocuk büyüyünce değişmez
	K.Soylular.veraset_sec("secilen")
	var l: Array = K.Soylular.varisler()
	denetle(K.Soylular.varis_sec(l.size() - 1) == "", "kuzen seçimi")
	var sec: String = K.es.varis
	F.bul("Alp").yas = 14.95
	F._buyut(1.0)
	denetle(F.yetiskin(F.bul("Alp")) and K.es.varis == sec, "elle seçim korunur")
	# Eski evlilikte eşin yaşı
	_yeni()
	K.saat += 24.0 * 300
	K.es = {"ad": "Ay", "gun": 10, "varis": "Alp 2"}
	denetle(K.kaydet() and K.yukle() and absf(F.es_yasi() - 30.0) < 0.2, "eski eş otuz yaşında (%.1f)" % F.es_yasi())
	for g in 400:
		F._dogum_gunu()
	denetle(F.ozler().size() == 1, "eski evlilikte çocuk")
	# Ad çakışması ve değişmeyen huy
	var c0: Dictionary = F.ozler()[0]
	var h0: String = F.huy(c0.ad)
	denetle(F.ad_ver(c0.ad, "Alp 2") != "" and F.ad_ver(c0.ad, "Yepyeni") == "" and F.huy("Yepyeni") == h0, "ad çakışmaz, huy değişmez")
	# Düğün aralığı ve çeyiz
	_cocuklu()
	var p: int = K.altin
	denetle(F.evlendir("Tuna", 5) == "" and K.altin == p - F.CEYIZ and F.evlendir("Nil", 5) != "" and F.evlendir("Nil", 6) == "", "düğün aralığı")
	# Ölüm duyurusu kayıtta kalır
	F.ol("denendi")
	denetle(K.kaydet() and K.yukle() and K.aile.has("duyuru"), "duyuru kaydı")
	K.aile.erase("duyuru")

func _uzun() -> void:
	_yeni()
	F.ayar("olum")
	var devir := 0
	for g in 900:
		K.saat += 24.0
		F.gunluk()
		if K.es.is_empty() and g % 30 == 0:
			K.iliski[3] = 60
			K.un = 100
			K.altin = 5000
			K.evlen(3)
		devir = K.soy.size()
	denetle(devir >= 1 and devir < 8 and F.durum().agac.size() == mini(24, devir) and F.ozler().size() <= F.COCUK_AZAMI, "dokuz yüz günde %d kuşak" % devir)
	print("dokuz yüz günde kuşak: ", devir + 1)

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	_cocuklu()
	F.durum().cocuklar[2].yas = 6.0
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	ui._hanedan()
	denetle(_bas(ui, "Aile ve soy ağacı"), "hanedandan aile")
	denetle(_bas(ui, "Hoca tut"), "hoca penceresi")
	await get_tree().process_frame
	denetle(_bas(ui, "Tut") and F.bul("Alp").egitim != "", "pencereden eğitim")
	await get_tree().process_frame
	denetle(_bas(ui, "Evlendir"), "evlendir penceresi")
	await get_tree().process_frame
	var n: int = F.durum().cocuklar.size()
	_bas(ui, "Evlendir")
	await get_tree().process_frame
	denetle(F.durum().cocuklar.size() == n and _bas(ui, "Evlendir") and F.durum().cocuklar.size() == n - 1, "onayla düğün")
	await get_tree().process_frame
	denetle(_bas(ui, "Adı"), "ad penceresi")
	await get_tree().process_frame
	ui._pencere.find_children("*", "LineEdit", true, false)[0].text = "Yeni Ad"
	denetle(_bas(ui, "Tamam") and not F.bul("Yeni Ad").is_empty(), "pencereden ad")
	await get_tree().process_frame
	denetle(_bas(ui, "Aç") and F.durum().olum, "kalıcı ölüm açma")
	F.ol("denendi")
	ui._aile_penceresi()
	denetle(ui._pencere.find_children("*", "Label", true, false).any(func(l): return "Aren" in l.text), "soy ağacı görünür")
	# Bekâr reisin yetişkin kardeşine devir düğmesi
	F.kardesler()[0].yas = 17.0
	F.durum().devir = -99
	K.es = {}
	ui._hanedan()
	denetle(_bas(ui, "Mirası devret"), "bekâr reise devir düğmesi")
	ui.free()
