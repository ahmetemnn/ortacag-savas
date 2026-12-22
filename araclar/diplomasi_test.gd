extends Node
## 0.67: güven, saldırmazlık, haraç, savaş nedeni, pazarlık masası, elçi teklifleri, kayıt.
const YUVA := 902067
const D := preload("res://kod/kampanya/diplomasi.gd")
var K := Kampanya
var sayac := 0
var hata := 0
var ben: int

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
	K.yeni_oyun("lord", 0, false)
	seed(67)
	ben = K.OYUNCU_K
	K.savaslar.clear()
	denetle(D.engel(1) != "" and D.pakt_kalan(1) == 0 and D.haftalik_net() == 0, "kral değilken masa yok")
	K.krallik_kur("Hisar")
	var s: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir" and a.krallik == 0)
	for q in s:
		q.sahip = "Sen"
		q.krallik = ben
	K.Yonetim.kur("Hisar", s[0].ad, "feodal")
	_guven()
	_pakt()
	_neden()
	_harac()
	_masa(s)
	_teklif()
	_kayit()
	_uzun()
	_pencere()
	K.kayit_sil(YUVA)
	print("DİPLOMASİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _guven() -> void:
	denetle(D.guven(3) == 50.0, "güven ellide başlar")
	D.soz_bozdu(3)
	denetle(D.guven(3) == 25.0 and D.guven(4) == 42.0, "bozulan söz her sarayda duyulur")
	denetle(D.al_engeli(3, "pakt") != "", "güvenmeyen anlaşma yapmaz")
	K.diplomasi = {}

func _pakt() -> void:
	D.pakt_yap(2)
	denetle(D.pakt_kalan(2) == D.PAKT_GUN and D.saldirmaz(2, ben) and D.saldirmaz(ben, 2) and not D.saldirmaz(2, 3), "saldırmazlık")
	K.savas_ilan(2, ben)
	denetle(not K.savasta(2, ben), "pakt sürerken saldırmazlar")
	K.muttefik = 4
	K.ittifak_sonu = K.gun() + 20
	K.savas_ilan(2, 4)
	denetle(K.savasta(2, 4) and not K.savasta(2, ben), "pakt otomatik katılımı da durdurur")
	K._ittifak_sil()
	D.durum().neden.clear()
	K.destek = 60
	var m: float = K.taht.mesruiyet
	denetle(D.savas_bedeli(2) != "" and K.savas_ilan_et(2) == "" and K.savasta(2, ben), "oyuncu sözünü bozabilir")
	denetle(D.guven(2) == 25.0 and D.guven(5) == 42.0 and K.destek == 52 and K.taht.mesruiyet == m - 8.0 and D.pakt_kalan(2) == 0, "bedeli var")
	K.savaslar.clear()
	K.diplomasi = {}
	D.pakt_yap(2, 1)
	K.saat += 24.0
	D.gunluk()
	denetle(D.guven(2) > 59.0 and D.pakt_kalan(2) == 0, "tutulan söz güven getirir")

func _neden() -> void:
	K.savaslar.clear()
	K.savas_ilan(3, ben)
	denetle(D.nedenler(3) == ["saldiri"], "saldırıya uğrayanın nedeni olur")
	K.savaslar.clear()
	K.destek = 60
	denetle(D.savas_bedeli(3) == "" and K.savas_ilan_et(3) == "" and K.destek == 60, "haklı savaş bedelsiz")
	K.savaslar.clear()
	K.altin = 100
	denetle(D.uydur(5) != "", "parasız senet olmaz")
	K.altin = 1000
	denetle(D.uydur(5) == "" and K.altin == 750 and D.uydur(5) != "", "senet işe konur")
	D.durum().uydurma[5] = K.gun()
	D.gunluk()
	denetle(D.nedenler(5) == ["uydurma"], "senet hazır")
	D.durum().neden[5].uydurma = K.gun() - 61
	denetle(D.nedenler(5).is_empty(), "neden eskir")

func _harac() -> void:
	K.diplomasi = {}
	K.savaslar.clear()
	# Borçluyken savaş açmak bedelsiz değil
	D.harac_ekle(3, -100)
	D.neden_ekle(3, "toprak")
	D.durum().teklif = {"k": 3, "tur": "tehdit", "gun": K.gun(), "tutar": 50, "ad": ""}
	denetle("haraç" in D.savas_bedeli(3), "bedel uyarısı")
	K.savas_ilan_et(3)
	denetle(D.guven(3) == 25.0 and D.durum().harac.is_empty() and D.durum().teklif.is_empty(), "borçluyken savaş güveni yıkar, teklif düşer")
	K.savaslar.clear()
	K.diplomasi = {}
	# Güvenilmeyen hükümdar sözle bir şey alamaz
	D.durum().guven[4] = 10.0
	var gm := D.bos_masa()
	gm.ver.hafta = 100
	gm.al.pakt = true
	denetle(D.masa_engeli(4, gm) != "", "güvensizken söz geçmez")
	K.savas_ilan(4, ben)
	gm.al.baris = true
	gm.ver.hafta = 0
	gm.ver.altin = 100
	K.altin = 500
	denetle("güven" in D.masa_engeli(4, gm).to_lower(), "barış masası güven koşulunu aşmaz")
	K.savaslar.clear()
	K.diplomasi = {}
	# Müttefik için girilen savaşta haraç kesilir
	D.harac_ekle(5, 60)
	K.muttefik = 2
	K.ittifak_sonu = K.gun() + 20
	K.savas_ilan(5, 2)
	denetle(K.savasta(5, ben) and D.durum().harac.is_empty(), "savaşta haraç kalmaz")
	K._ittifak_sil()
	K.savaslar.clear()
	K.diplomasi = {}
	D.durum().istek[1] = K.gun()
	denetle(D.harac_istenebilir(1) != "", "haraç art arda istenmez")
	K.altin = 1000
	D.harac_ekle(4, 50, 2)
	D.harac_ekle(5, -40, 2)
	denetle(D.haftalik_net() == 10 and K.Maliye.tahmin().taksit >= 0, "haraç hesabı")
	var a: int = K.altin
	var g: float = D.guven(5)
	seed(1)
	D._harac_gunu()
	denetle(K.altin == a + 10 or K.altin == a - 40, "haftalık haraç işler")
	D.durum().harac = [{"k": 5, "tutar": -40, "hafta": 1}]
	D._harac_gunu()
	denetle(D.durum().harac.is_empty() and D.guven(5) > g + 6.0, "haracını ödeyen güven kazanır")
	D.durum().harac = [{"k": 5, "tutar": -400, "hafta": 3}]
	D.pakt_yap(5)
	K.altin = 10
	K.Maliye.durum().kasa = 0
	D._harac_gunu()
	denetle(D.durum().harac.is_empty() and D.pakt_kalan(5) == 0 and D.guven(5) < 50.0 and K.altin == 10, "ödeyemeyen sözünü bozar")
	for k in 8:
		denetle(D.harac_sansi(k) >= 0.05 and D.harac_sansi(k) <= 0.9 and D.harac_tutari(k) >= 30, "haraç olasılığı %d" % k)

func _masa(s: Array) -> void:
	K.diplomasi = {}
	K.savaslar.clear()
	K.altin = 5000
	K.iliski[2] = 0
	var m := D.bos_masa()
	denetle(D.masa_engeli(2, m) != "", "boş masa")
	m.al.pakt = true
	denetle(D.masa_engeli(2, m) == "" and D.masa_orani(2, m) < 1.0 and D.masa_kabul(2, m) != "", "karşılıksız anlaşma istenmez")
	for a in [100, 250, 500, 1000, 2000]:
		m.ver.altin = a
		if D.masa_orani(2, m) >= 1.0:
			break
	var ucuz: float = D.istenen_deger(2, m)
	D.pakt_yap(6)
	denetle(D.istenen_deger(2, m) > ucuz * 1.4, "her yeni pakt pahalanır")
	D.durum().pakt.clear()
	var once: int = K.altin
	denetle(D.masa_kabul(2, m) == "" and D.pakt_kalan(2) == D.PAKT_GUN and K.altin == once - m.ver.altin and m.ver.altin <= 2000, "altınla saldırmazlık (%d)" % m.ver.altin)
	# Armağan ilişkiyi artırır, istismar edilemez
	m = D.bos_masa()
	m.ver.altin = 250
	denetle(D.masa_kabul(2, m) == "" and K.iliski[2] == 4, "armağan (%d)" % K.iliski[2])
	# Altın alıp vermek kazanç getirmez
	m = D.bos_masa()
	m.ver.altin = 500
	m.al.altin = 500
	denetle(D.masa_engeli(2, m) != "", "altınla altın değişilmez")
	m = D.bos_masa()
	m.al.altin = 100
	m.ver.hafta = 30
	denetle(D.masa_engeli(2, m) != "", "haraç sözüyle peşin altın alınmaz")
	# Esir takası
	var e: Dictionary = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik == 2 and o.get("lord_no", 0) > 0)[0]
	e.esir = true
	m = D.bos_masa()
	m.ver.esir = [e.ad]
	m.al.altin = 100
	denetle(D.verilen_deger(2, m) > 0.0 and D.masa_orani(2, m) >= 1.0 and D.masa_kabul(2, m) == "" and not e.get("esir", false), "esir karşılığı altın")
	# Toprak
	m = D.bos_masa()
	m.ver.yer = [s[0].ad]
	denetle(D.masa_engeli(2, m) != "", "başkent satılmaz")
	m.ver.yer = [s[1].ad]
	m.al.altin = 2000
	denetle(D.masa_kabul(2, m) == "" and s[1].krallik == 2 and s[1].sahip != "Sen" and not s[1].has("kent") and K.toplam(s[1].garnizon) > 20, "toprak satışı dolu garnizonla")
	D.durum().pakt.clear()
	denetle("satış" in D.savas_bedeli(2), "satılan toprağa savaş söz bozar")
	var sat: Array = []
	for k in 8:
		sat = D.satilik(k)
		if not sat.is_empty():
			m = D.bos_masa()
			m.al.yer = [sat[0].ad]
			m.ver.altin = 4000
			K.altin = 9000
			K.iliski[k] = 40
			denetle(D.masa_engeli(k, m) == "" and (D.masa_orani(k, m) < 1.0 or D.masa_kabul(k, m) == "" and sat[0].krallik == ben and sat[0].sahip == "Sen"), "toprak alımı %s" % sat[0].ad)
			break
	# Barış ve savaşa çağrı
	K.savas_ilan(6, ben)
	m = D.bos_masa()
	m.al.pakt = true
	denetle(D.masa_engeli(6, m) != "", "savaşta önce barış")
	m.al.baris = true
	m.ver.altin = 4000
	K.altin = 5000
	denetle(D.masa_engeli(6, m) == "" and D.masa_orani(6, m) > 0.5, "barış ve saldırmazlık bir arada")
	m = D.bos_masa()
	m.al.savas = 6
	K.savaslar = K.savaslar.filter(func(x): return x[0] != 3 and x[1] != 3)
	m.ver.altin = 4000
	denetle(D.masa_engeli(3, m) == "", "savaşa çağrı konuşulur (%s)" % D.masa_engeli(3, m))
	if D.masa_orani(3, m) >= 1.0:
		denetle(D.masa_kabul(3, m) == "" and K.savasta(3, 6), "savaşa girdiler")
	m.al.savas = 3
	denetle(D.masa_engeli(3, m) != "", "kendisiyle savaşmaz")
	K.savaslar.clear()

func _teklif() -> void:
	K.diplomasi = {}
	var d: Dictionary = D.durum()
	for t in [["pakt", 0, ""], ["ittifak", 0, ""], ["tehdit", 60, ""]]:
		K.iliski[3] = 40
		K._ittifak_sil()
		d.pakt.clear()
		d.harac.clear()
		d.teklif = {"k": 3, "tur": t[0], "gun": K.gun(), "tutar": t[1], "ad": t[2]}
		denetle(D.teklif_metni(d.teklif).length() > 30 and D.teklif_yanitla(true) == "" and d.teklif.is_empty(), "teklif kabul " + t[0])
	denetle(d.pakt.has(3) and d.harac.size() == 1 and d.harac[0].tutar == -60, "tehdide boyun eğen haraç öder, sınırı susar")
	d.teklif = {"k": 5, "tur": "pakt", "gun": K.gun() - 6, "tutar": 0, "ad": ""}
	d.teklif_gun = K.gun() + 99
	D.gunluk()
	denetle(d.teklif.is_empty(), "yanıtsız elçi döner")
	d.pakt.clear()
	d.harac.clear()
	K._ittifak_sil()
	for k in 8:
		K.iliski[k] = 30 if k % 2 == 0 else -10
	K.savaslar = [[0, 1, 1, 0, 0], [2, 3, 1, 0, 0]]
	K.ordular.filter(func(o): return o.tur == "lord" and o.krallik == 5)[0].esir = true
	var gelen := {}
	for i in 60:
		d.teklif = {}
		D._teklif_uret()
		if not d.teklif.is_empty():
			gelen[d.teklif.tur] = true
			denetle(D.teklif_metni(d.teklif) != "", "teklif metni")
	denetle(gelen.size() == 4, "dört tür teklif de gelir %s" % [gelen.keys()])
	K.savaslar.clear()

func _kayit() -> void:
	K.diplomasi = {}
	D.pakt_yap(1)
	D.guven_ekle(4, 11.0)
	D.harac_ekle(6, 45)
	D.neden_ekle(2, "toprak")
	D.durum().teklif = {"k": 7, "tur": "tehdit", "gun": K.gun(), "tutar": 50, "ad": ""}
	var once: Dictionary = K.diplomasi.duplicate(true)
	K.es = {"ad": K.Evlilik.teklif(5, K.soy.size() + 1, 0, 0).ad, "varis": "X", "gun": 1}
	denetle(K.kaydet() and K.yukle() and K.diplomasi == once, "kayıt")
	denetle(D.hisim(5) and not D.hisim(4), "eski evliliğin sarayı bulunur")
	for bozuk in [null, 4, {"guven": {"x": 1, 99: 5, 2: NAN}, "pakt": {1: INF}, "harac": [3, {"k": 50}, {"k": 1, "hafta": 0}], "neden": {1: 5, 2: {"yok": 1}}, "teklif": {"k": 1, "tur": "yok"}}, {"harac": {}}]:
		var t := D.dogrula(bozuk)
		denetle(t.harac.is_empty() and t.teklif.is_empty() and t.guven.values().all(func(x): return x >= 0.0 and x <= 100.0) and t.pakt.values().all(func(x): return x is int), "bozuk %s" % [bozuk])

## 120 gün: hiçbir adım hata vermez, oyuncunun krallığı anlaşmalarla ayakta kalır.
func _uzun() -> void:
	K.diplomasi = {}
	var teklif := 0
	for i in 120:
		var v: bool = not K.diplomasi.get("teklif", {}).is_empty()
		K.saat += 24.0
		D.gunluk()
		K._diplomasi_gunu()
		if not v and not K.diplomasi.get("teklif", {}).is_empty():
			teklif += 1
	denetle(teklif >= 3 and teklif <= 12, "120 günde makul sayıda elçi (%d)" % teklif)

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	K.diplomasi = {}
	K.savaslar.clear()
	K.altin = 9000
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui._krallik_gorusme(2, {})
	denetle(ui._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "Kapat" and not (b.get_parent() is HFlowContainer)), "Kapat hep altta")
	denetle(_bas(ui, "Pazarlık masası"), "masa açılır")
	var a: int = K.iliski[2]
	denetle(_bas(ui, "Artır") and _bas(ui, "Artır") and _bas(ui, "Mühür bas") and K.altin == 8750 and K.iliski[2] > a, "pencereden armağan")
	denetle(_bas(ui, "Haraç ve savaş nedeni") and _bas(ui, "Eski senet") and K.altin == 8500, "pencereden senet")
	ui._krallik_gorusme(2, {})
	denetle(_bas(ui, "Savaş ilan et") and not K.savasta(ben, 2) and _bas(ui, "Yine de") and K.savasta(ben, 2), "nedensiz savaş onay ister")
	D.durum().teklif = {"k": 3, "tur": "tehdit", "gun": K.gun(), "tutar": 50, "ad": ""}
	Klan.ac(ui, "krallik")
	denetle(_bas(ui, "Dinle") and _bas(ui, "Kabul et") and D.durum().harac.size() == 1, "pencereden elçi")
	ui.free()
