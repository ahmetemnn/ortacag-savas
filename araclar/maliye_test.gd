extends Node
## 0.64: haftalık defter, banker kasası, borç, haciz, krallık hazinesi, kervan muhasebesi, ticaret zaferi, kayıt.
const YUVA := 902064
var K := Kampanya
const M := preload("res://kod/kampanya/maliye.gd")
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
	K.yeni_oyun("tuccar", 0, false)
	seed(64)
	K.savaslar.clear()
	var y: Dictionary = K.yerlesimler.filter(func(a): return a.tur == "sehir")[0]
	_defter(y)
	_kasa(y)
	_borc(y)
	_haciz(y)
	_hazine(y)
	_kervan(y)
	_zafer()
	_kayit()
	_pencere(y.ad)
	K.kayit_sil(YUVA)
	print("MALİYE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _defter(y: Dictionary) -> void:
	denetle(M.durum().hafta.is_empty() and M.durum().ticari == 0, "yeni oyunda defter boş")
	K.maliye = {}
	K.altin = 1000
	K.maliye = {}
	M.isle("vergi", 120)
	M.isle("maas", -50)
	K.altin -= 10
	var h: Dictionary = M.durum().hafta
	denetle(h.vergi == [120, 0] and h.maas == [0, 50] and h.diger == [0, 10] and M.net(h) == 60, "kalemler")
	K.pazar_hazirla(y)
	K.mal_al(y, "tahil", 1) if K.has_method("mal_al") else null
	# Bir gün gerçek akış: defter keseyle tutar
	K.maliye = {}
	var once: int = K.altin
	K._gun_gecti()
	denetle(M.net(M.durum().hafta) == K.altin - once, "gün sonunda defter keseyi tutar (%d, %d)" % [M.net(M.durum().hafta), K.altin - once])
	denetle(int(M.durum().hafta.get("maas", [0, 0])[1]) == mini(K.gunluk_maas(), 99999) or M.durum().hafta.has("maas"), "maaş kalemi")
	K.maliye = {}
	M.isle("vergi", 70)
	M._hafta_sonu()
	denetle(M.durum().hafta.is_empty() and M.durum().gecmis.size() == 1 and M.net(M.durum().gecmis[0].kalem) == 70, "hafta kapanır")
	for i in 12:
		M.isle("vergi", 1)
		M._hafta_sonu()
	denetle(M.durum().gecmis.size() == M.GECMIS, "geçmiş sınırlı")

func _kasa(y: Dictionary) -> void:
	K.maliye = {}
	K.altin = 1000
	K.maliye = {}
	denetle(M.yatir(y, 500) == "" and K.altin == 500 and M.durum().kasa == 490, "yabancı şehirde yüzde iki kesinti")
	y.sahip = "Sen"
	denetle(M.yatir(y, 9999) == "" and K.altin == 0 and M.durum().kasa == 990, "kendi şehrinde kesinti yok")
	denetle(M.yatir(y, 100) != "" and M.net(M.durum().hafta) == 0, "boş kese ve aktarım kazanç sayılmaz")
	denetle(M.cek(y, 90) == "" and K.altin == 90 and M.durum().kasa == 900, "çekme")
	# Maaş farkı kasadan
	M.maasi_tamamla(200)
	denetle(K.altin == 200 and M.durum().kasa == 790, "maaş farkı kasadan")
	M.durum().kasadan = false
	M.maasi_tamamla(900)
	denetle(K.altin == 200, "kapalıysa kasaya dokunulmaz")
	# Bozgun yalnız keseyi vurur
	var k0: int = M.durum().kasa
	K.yenilgi_uygula(K.ordular.filter(func(o): return o.tur != "oyuncu")[0])
	denetle(M.durum().kasa == k0, "bozgunda kasa güvende")
	y.sahip = "Lord"
	var eski: String = K.statu
	K.statu = "haydut"
	denetle(M.banker_engeli(y) != "" and M.cek(y, 10) != "", "haydut bankere gidemez")
	K.statu = eski

func _borc(y: Dictionary) -> void:
	K.maliye = {}
	K.altin = 0
	K.maliye = {}
	var s: int = M.borc_siniri()
	denetle(s >= 500 and M.borc_secenekleri().size() >= 2, "borç sınırı (%d)" % s)
	denetle(M.borc_al(y, s + 100) != "" and M.borc_al(y, -5) != "", "sınır aşılmaz")
	denetle(M.borc_al(y, 800) == "" and K.altin == 800 and M.toplam_borc() == 800, "borç alındı")
	var b: Dictionary = M.durum().borclar[0]
	var f: float = M.faiz()
	b.gun = K.gun() - 7
	var hafta := 0
	K.altin = 5000
	var odenen: int = K.altin
	while not M.durum().borclar.is_empty() and hafta < 30:
		b.faiz_gun = K.gun() - 7
		M._taksit_gunu(b)
		hafta += 1
	denetle(hafta == 8 and K.altin < odenen - 800 and K.altin > odenen - 1200, "sekiz haftada biter (%d hafta, %d ödendi)" % [hafta, odenen - K.altin])
	denetle(M.durum().itibar > 60.0 and M.faiz() < f, "itibar artar, faiz düşer")
	var i0: float = M.durum().itibar
	M.borc_al(y, 500)
	M.durum().borclar[0].faiz_gun -= 7
	var a1: int = K.altin
	M.borc_kapat(M.durum().borclar[0])
	denetle(K.altin < a1 - 500, "erken kapatan işlemiş faizi öder")
	denetle(M.durum().itibar == i0 and M.durum().borclar.is_empty(), "al ver ile itibar kasılmaz")

func _haciz(y: Dictionary) -> void:
	K.altin = 0
	K.maliye = {}
	M.borc_al(y, 900)
	K.altin = 0
	var b: Dictionary = M.durum().borclar[0]
	b.gun = K.gun() - 9
	b.faiz_gun = K.gun() - 7
	y.atolye = "demirci" if K.ATOLYELER.has("demirci") else K.ATOLYELER.keys()[0]
	M._taksit_gunu(b)
	denetle(b.aksama == 1 and b.kalan > 900 and M.durum().itibar == 35.0 and y.has("atolye"), "ilk aksama uyarı")
	b.kalan = 100
	b.anapara = 900
	K.altin = 60
	M._taksit_gunu(b)
	denetle(not y.has("atolye") and M.toplam_borc() == 0 and K.altin > 300, "ikincide haciz, artan para oyuncunun (%d altın)" % K.altin)
	denetle(K.altin >= 0, "haciz keseyi eksiye düşürmez")
	M.durum().borclar = [{"no": 1, "anapara": 900, "kalan": 900, "faiz": 6.0, "gun": K.gun() - 9, "faiz_gun": K.gun() - 7, "odenen": 0, "aksama": 3}]
	K.altin = 0
	K.un = 40
	M.durum().kasa = 1
	M._taksit_gunu(M.durum().borclar[0])
	denetle(K.un == 30 and M.durum().kasa == 0 and M.toplam_borc() > 900, "alacak bir şey yoksa itibar gider")

func _hazine(y: Dictionary) -> void:
	K.maliye = {}
	denetle(M.pay_sec(1) != "" and M.hazine_payi(100) == 0, "hazine yalnız kralın")
	K.statu = "kral"
	K.oyuncu_krallik = K.OYUNCU_K
	y.sahip = "Sen"
	y.krallik = K.OYUNCU_K
	y.refah = 4000.0
	y.erase("kent")
	y.erase("halk")
	denetle(M.pay_sec(2) == "" and M.hazine_payi(100) == 40, "pay")
	K.altin = 3000
	K.maliye.hafta = {}
	var once: int = K.altin
	K._gun_gecti()
	denetle(M.durum().hazine > 0 and M.net(M.durum().hafta) == K.altin - once, "vergi payı hazineye (%d)" % M.durum().hazine)
	M.durum().hazine = 1000
	denetle(M.odenek_degistir("sur") == "" and M.odenek_var("sur") and M.durum().hazine == 1000 - M.ilk_odenek("sur"), "ödenek peşin başlar")
	y.garnizon = {"piyade": 1, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	M.gunluk()
	denetle(y.garnizon.piyade == 4, "garnizon ödeneği")
	M.durum().hazine = 0
	M._odenek_gunu()
	denetle(not M.odenek_var("sur"), "para bitince kesilir")
	M.durum().hazine = 300
	var d0: int = K.destek
	var a0: int = K.altin
	denetle(M.hazineden_al(500) == "" and K.altin == a0 + 300 and K.destek == maxi(0, d0 - 6), "zimmet")
	M.durum().hazine = 250
	K.statu = "bagimsiz"
	M.gunluk()
	denetle(M.durum().hazine == 0 and M.durum().kasa == 250, "taç düşerse hazine kasaya")

func _kervan(y: Dictionary) -> void:
	var k := {"kar": 60, "kurulus": K.gun(), "ad": "K"}
	for i in 9:
		M.sefer_yaz(k, y.ad, i)
	denetle(k.seferler.size() == 6 and k.seferler[-1][2] == 8, "son altı sefer")
	denetle(M.kervan_hesabi(k)[0] == 60.0 and M.kervan_hesabi(k)[1] == K.KERVAN_FIYATI - 60, "kervan hesabı")
	denetle(M.kervan_hesabi({"kar": 5})[0] < 0.0, "eski kervanda ortalama yok")

func _zafer() -> void:
	K.maliye = {}
	M._zafer_denetle()
	denetle(M.durum().zafer == 0, "şartsız zafer yok")
	M.durum().ticari = M.Z_KAZANC
	K.altin = M.Z_VARLIK
	var n := 0
	for s in K.yerlesimler:
		if s.tur == "sehir" and n < M.Z_ISLETME:
			s.atolye = K.ATOLYELER.keys()[0]
			n += 1
	for s in K.yerlesimler:
		if s.tur == "sehir" and K.Ticaret.durum().imtiyaz.size() < M.Z_IMTIYAZ:
			K.Ticaret.durum().imtiyaz[s.ad] = {"mal": "tahil", "bitis": K.gun() + 50}
	while K.kervanlar().size() < M.Z_KERVAN:
		var o: Dictionary = K._ordu("kervan", "Kervan", -1, Vector2.ZERO, {"piyade": 1, "okcu": 0, "suvari": 0, "atli_okcu": 0})
		o["sermaye"] = 1000
		o["yuk"] = {}
		K.ordular.append(o)
	var g: int = K.Ticaret.gunluk_gelir()
	var un0: int = K.un
	M._zafer_denetle()
	denetle(M.durum().zafer == K.gun() and K.un == un0 + 60 and absf(K.Ticaret.gunluk_gelir() - g * 1.5) <= 2.0, "ticaret zaferi")
	M._zafer_denetle()
	denetle(K.un == un0 + 60, "zafer bir kez")
	K.ordular = K.ordular.filter(func(o): return o.tur != "kervan")

func _kayit() -> void:
	M.durum().kasa = 777
	M.durum().borclar = [{"no": 3, "anapara": 400, "kalan": 350, "faiz": 5.5, "gun": 2, "aksama": 1, "faiz_gun": 2, "odenen": 1}]
	M.isle("pazar", 33)
	var m: Dictionary = K.maliye.duplicate(true)
	var a: int = K.altin
	denetle(K.kaydet() and K.yukle(), "kayıt")
	denetle(K.maliye == m and K.altin == a, "defter aynen döner")
	for bozuk in [null, 5, {"hafta": {"vergi": "x", "yok": [1, 1]}, "kasa": NAN, "borclar": [3, {"kalan": INF}, {"kalan": 50}], "gecmis": [1, {"kalem": 2}], "itibar": "a", "odenek": {"sur": 1}, "pay": 99}, {"borclar": {}, "gecmis": {}}]:
		K.maliye = M.dogrula(bozuk)
		denetle(M.durum().kasa == 0 and M.durum().itibar == 50.0 and M.durum().pay in [0, 1, 2] and M.durum().odenek.is_empty(), "bozuk %s" % [bozuk])
		M.tahmin()
		M._hafta_sonu()
	# Eski kayıtta maliye yok
	K.maliye = M.dogrula({})
	denetle(M.net(M.durum().hafta) == 0, "eski kayıt boş defterle açılır")

func _basilan(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere(ad: String) -> void:
	var y: Dictionary = K.yerlesim_bul(ad)
	K.maliye = {}
	K.altin = 1000
	K.statu = "bagimsiz"
	K.savaslar.clear()
	K.kisisel_dusman = []
	K.oyuncu().konum = y.konum
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui._banker_penceresi(y)
	denetle(_basilan(ui, "500") and K.altin == 500, "pencereden yatırma")
	denetle(M.durum().kasa > 0, "kasa doldu")
	var n: int = K.altin
	var l: Array = M.borc_secenekleri()
	denetle(_basilan(ui, "%d altın" % l[0]) and K.altin == n + l[0], "pencereden borç")
	Klan.ac(ui, "gelir")
	K.statu = "kral"
	Klan.ac(ui, "gelir")
	denetle(_basilan(ui, "%20 ayır") and M.durum().pay == 1, "pencereden hazine payı")
	denetle(_basilan(ui, "500 koy") and M.durum().hazine == 500, "pencereden hazine")
	for w in [["halk", "Aşevi"]]:
		M.durum().odenek[w[0]] = true
		K.yerlesim_bul(ad).sahip = "Sen"
		denetle(K.Halk.kalemler(K.yerlesim_bul(ad), "halk").any(func(x): return x[0] == w[1]), "aşevi hoşnutluğu hedefe katılır")
		M.durum().odenek.clear()
	Klan.ac(ui, "ordular")
	ui.free()
