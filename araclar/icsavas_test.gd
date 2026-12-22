extends Node
## 0.69: hizip, ültimatom, iç savaş, kopuş, birleşme, taht değişimi, sürgün, kayıt, pencere.
const YUVA := 902069
const I := preload("res://kod/kampanya/icsavas.gd")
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
	seed(69)
	_yabanci()
	_vasal()
	_hizip()
	_oyuncu_savasi()
	_kopus_birlesme()
	_surgun()
	_kayit()
	_inceleme()
	_uzun()
	await _pencere()
	K.kayit_sil(YUVA)
	print("İÇ SAVAŞ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _asi_kalmadi(ad: String) -> void:
	denetle(not K.yerlesimler.any(func(y): return y.krallik == I.ASI) and not K.ordular.any(func(o): return o.krallik == I.ASI)
		and not K.savaslar.any(func(s): return I.ic(s)) and not I.var_mi() and K.oyuncu_krallik != I.ASI, "asi izi kalmadı: " + ad)

func _yeni() -> void:
	K.yeni_oyun("lord", 0, false)
	K.savaslar.clear()

func _yabanci() -> void:
	_yeni()
	I.gunluk()
	denetle(not I.var_mi() and K.iliski.size() == 10, "erken günde iç savaş yok")
	var once: int = I.kaleler(3).size()
	denetle(I.yz_ayaklan(3), "yabancı krallıkta ayaklanma")
	var n: int = I.kaleler(I.ASI).size()
	denetle(n >= 2 and n + I.kaleler(3).size() == once and I.kaleler(3).size() >= n, "topraklar bölündü (%d/%d)" % [n, once])
	denetle(K.savasta(3, I.ASI) and I.lordlar(I.ASI).size() >= 1 and not I.lordlar(I.ASI).any(func(o): return o.ad == I.hukumdar(3)), "hükümdar asi olmaz")
	denetle(not I.yz_ayaklan(4) and not I.yz_ayaklan(3), "aynı anda tek iç savaş")
	denetle(K.krallik_listesi() == [0, 1, 2, 3, 4, 5, 6, 7, 9] and K.yasiyor(9), "krallık listesi")
	denetle(K.kr(9).ad.begins_with("Asi ") and K.kr(9).renk != K.kr(3).renk and K.toplam(K.krallik_birligi(9, 10)) >= 8, "asi krallık kaydı")
	var a: Dictionary = I.lordlar(I.ASI)[0]
	var b: Dictionary = I.lordlar(3)[0]
	denetle(K.dusman_mi(a, b) and not K.oyuncuya_dusman(9), "düşmanlık")
	for i in 40:
		K._diplomasi_gunu()
	denetle(K.savasta(3, I.ASI), "iç savaş kendiliğinden barışmaz")
	# Yardım
	K.altin = 1000
	var g: int = K.toplam(I.lordlar(I.ASI).filter(func(o): return o.durum != "yenik")[0].birlik)
	denetle(I.yardim_et("asi") == "" and K.altin == 750 and K.toplam(I.lordlar(I.ASI).filter(func(o): return o.durum != "yenik")[0].birlik) > g, "yardım")
	denetle(I.yardim_et("asi") != "" and K.altin == 750 and I.yardim_et("yok") != "", "yardım aralığı")
	# Taht değişir
	var lider: String = I.taraf().lider
	var eski: String = I.hukumdar(3)
	var il: int = K.iliski[3]
	I._taht_degisti()
	_asi_kalmadi("taht değişti")
	denetle(I.hukumdar(3) == lider and I._lord(lider).lord_no == 0 and I._lord(eski).is_empty() and I.surgun_bul(eski).k == 3 and K.iliski[3] > il, "yeni hükümdar")
	denetle(I.kaleler(3).size() == once and not K.yerlesimler.any(func(y): return y.sahip == eski), "toprak birleşti")
	# Bastırılır
	denetle(I.yz_ayaklan(4), "ikinci ayaklanma")
	lider = I.taraf().lider
	I._bastirildi()
	_asi_kalmadi("bastırıldı")
	denetle(I._lord(lider).is_empty() and I.surgun_bul(lider).k == 4, "önder sürgünde")
	# Kopuş, sonra birleşme
	denetle(I.yz_ayaklan(5), "üçüncü ayaklanma")
	I._kopus()
	denetle(not K.savasta(5, I.ASI) and I.taraf().hal == "kopuk" and K.kr(9).ad.ends_with("Beyliği"), "beylik")
	for y in K.yerlesimler:
		if K.yer_krallik(y) == 5:
			y.krallik = 6
	K._diplomasi_gunu()
	denetle(K.yikik.has(5), "kök krallık yıkıldı")
	I.taraf().gun = K.gun() - 41
	I._taraf_gunu()
	denetle(not K.yikik.has(5) and I.kaleler(5).size() >= 2, "ayrılan beylik krallığı diriltti")
	_asi_kalmadi("diriliş")
	# Kalesiz krallık ayaklanmaz, bütün kaleleri düşen asi biter
	denetle(I.yz_ayaklan(7), "son ayaklanma")
	for y in I.kaleler(I.ASI):
		y.krallik = 7
	I._taraf_gunu()
	_asi_kalmadi("kaleleri düştü")

func _vasal() -> void:
	_yeni()
	K.statu = "vasal"
	K.oyuncu_krallik = 2
	var y: Dictionary = I.kaleler(2)[0]
	y.sahip = "Sen"
	denetle(I.yz_ayaklan(2) and y.krallik == 2, "vasalın toprağı elinden alınmaz")
	denetle(K.oyuncuya_dusman(9) and I.saf_degistir() == "" and K.oyuncu_krallik == 9 and y.krallik == 9 and K.oyuncuya_dusman(2), "saf değiştirme")
	denetle(I.saf_degistir() != "", "ikinci kez olmaz")
	denetle(K.kaydet() and K.yukle() and K.oyuncu_krallik == 9 and I.var_mi() and I.saf_degistir() != "", "asi safta kayıt")
	I._taht_degisti()
	denetle(K.oyuncu_krallik == 2 and K.iliski[2] >= 25, "kazanan safın ödülü")
	_asi_kalmadi("vasal")

func _saray(kale := true) -> Array:
	_yeni()
	K.krallik_kur("Hisar")
	var s: Array = K.yerlesimler.filter(func(a): return a.tur == "sehir").slice(0, 4)
	for q in s:
		q.sahip = "Sen"
		q.krallik = K.OYUNCU_K
	K.Yonetim.kur("Hisar", s[0].ad, "feodal")
	K.taht.mesruiyet = 60.0
	K.savaslar.clear()
	var l: Array = K.ordular.filter(func(o): return o.tur == "lord" and o.krallik != K.OYUNCU_K and o.get("lord_no", 0) > 2).slice(0, 5)
	for o in l:
		for y in K.yerlesimler:
			if y.sahip == o.ad:
				y.sahip = "Biri"
		o.krallik = K.OYUNCU_K
		o.oyuncu_lordu = true
		K.Soylular.kayit(o.ad).bag = 50.0
	if kale:
		s[1].sahip = l[0].ad
		s[2].sahip = l[1].ad
	return l

func _kustur(l: Array, n: int) -> void:
	for i in n:
		K.Soylular.kayit(l[i].ad).bag = 20.0
	I.durum().hizip_gun = 0
	for i in 400:
		if I.durum().hizip.is_empty():
			I._hizip_gunu()

func _hizip() -> void:
	var l := _saray()
	I.durum().hizip_gun = 0
	for i in 200:
		I._hizip_gunu()
	denetle(I.durum().hizip.is_empty(), "küskün yoksa hizip yok")
	_kustur(l, 3)
	var h: Dictionary = I.durum().hizip
	denetle(h.get("uyeler", []).size() == 3 and h.lider in [l[0].ad, l[1].ad], "hizip kuruldu")
	denetle(I.cevapla(true) != "" and I.hizip_uyesi(l[0].ad), "istek gelmeden cevap yok")
	# Üye koparma
	K.altin = 0
	denetle(I.ayart(l[2].ad) != "", "parasız koparma")
	K.altin = 3000
	denetle(I.ayart(l[2].ad) == "" and not I.hizip_uyesi(l[2].ad) and I.ayart(l[1].ad) != "", "koparma ve bekleme")
	for i in 5:
		I._hizip_gunu()
	denetle(not I.hizip_uyesi(l[2].ad), "koparılan hemen dönmez")
	# İstek ve kabul
	h.gun = K.gun() - I.HIZIP_SURE
	I._hizip_gunu()
	denetle(int(h.son) == K.gun() + I.CEVAP_SURE and h.istek == "altin", "istek geldi")
	K.altin = 10
	denetle(I.cevapla(true) != "" and not I.durum().hizip.is_empty(), "parasız kabul olmaz")
	K.altin = 1000
	var b: float = K.Soylular.bag(l[0].ad)
	denetle(I.cevapla(true) == "" and K.altin == 760 and K.Soylular.bag(l[0].ad) > b and K.taht.mesruiyet < 60.0, "kabul")
	# Vergi ve toprak istekleri
	l = _saray()
	K.Soylular.durum().vergi = 2
	_kustur(l, 2)
	I.durum().hizip.son = K.gun() + 2
	denetle(I.durum().hizip.istek == "vergi" and I.cevapla(true) == "" and K.Soylular.durum().vergi == 1, "vergi isteği")
	l = _saray(false)
	_kustur(l, 2)
	I.durum().hizip.son = K.gun() + 2
	var lider: String = I.durum().hizip.lider
	denetle(I.durum().hizip.istek == "toprak" and I.cevapla(true) == "" and K.Soylular.toprak(lider).size() == 1, "toprak isteği")
	# Kalesiz hizip reddedilince önder sürgüne gider
	l = _saray(false)
	_kustur(l, 2)
	I.durum().hizip.son = K.gun()
	lider = I.durum().hizip.lider
	I._hizip_gunu()
	denetle(not I.var_mi() and I._lord(lider).is_empty() and not I.surgun_bul(lider).is_empty(), "kalesiz hizip")

func _ayaklandir() -> Array:
	var l := _saray()
	_kustur(l, 3)
	I.durum().hizip.son = K.gun() + 1
	I.cevapla(false)
	return l

func _oyuncu_savasi() -> void:
	var l := _ayaklandir()
	denetle(I.var_mi() and K.savasta(8, 9) and I.kaleler(9).size() == 2 and K.lordlarim().size() == 2 and K.oyuncuya_dusman(9), "oyuncunun iç savaşı")
	denetle(I.karar("affet") != "" and I.tani() != "" and I.yardim_et("asi") != "", "erken karar yok")
	for ne in ["affet", "surgun", "musadere"]:
		if ne != "affet":
			l = _ayaklandir()
		var lider: String = I.taraf().lider
		K.esir_al(I._lord(lider))
		denetle(I._lord(lider).get("esir", false), "asi önder esir alınabilir")
		var m: float = K.taht.mesruiyet
		denetle(I.taraf().get("hal", "") == "karar", "ayaklanma çöktü")
		denetle(I.karar("yok") != "" and I.karar(ne) == "" and K.taht.mesruiyet > m, "karar " + ne)
		_asi_kalmadi(ne)
		denetle((ne == "affet") == I.surgun_bul(lider).is_empty() and (ne == "affet") == not I._lord(lider).is_empty(), "önder " + ne)
		denetle(not K.lordlarim().any(func(o): return o.get("esir", false)), "lordum esir kalmaz")
		denetle(K.lordlarim().size() == (5 if ne == "affet" else 4), "lord sayısı " + ne)
		denetle(K.yerlesimler.filter(func(y): return y.krallik == 8 and y.sahip != "Sen").size() == {"affet": 2, "surgun": 1, "musadere": 0}[ne], "toprak " + ne)

func _kopus_birlesme() -> void:
	_ayaklandir()
	I.taraf().teklif = K.gun()
	denetle(I.tani() == "" and not K.savasta(8, 9) and I.taraf().hal == "kopuk", "ayrılığı tanıma")
	K.altin = 5000
	K.taht.mesruiyet = 100.0
	I.taraf().teklif = 0
	var red := 0
	while I.var_mi() and red < 60:
		var a: int = K.altin
		I.taraf().teklif = 0
		if I.birles() != "":
			red += 1
			denetle(K.altin == a and I.taraf().teklif > K.gun(), "ret bedelsiz, bekletir")
	denetle(red < 60 and K.altin < 5000 and K.lordlarim().size() == 5, "sözle birleşme (%d ret)" % red)
	_asi_kalmadi("birleşme")
	# Kılıçla
	_ayaklandir()
	I.taraf().teklif = K.gun()
	I.tani()
	denetle(I.geri_al() == "" and K.savasta(8, 9) and I.geri_al() != "", "kılıçla geri alma")
	# Başkent düşerse kopuş kesinleşir
	K.yerlesim_bul(K.Yonetim.durum().baskent).krallik = 9
	I._taraf_gunu()
	denetle(I.taraf().hal == "kopuk" and not K.savasta(8, 9), "başkent düştü")
	# Oyuncunun krallığı dağılırsa beylik komşuya bağlanır
	K.oyuncu_krallik = -1
	K.statu = "bagimsiz"
	I.gunluk()
	_asi_kalmadi("krallık dağıldı")

func _surgun() -> void:
	_saray()
	var o: Dictionary = I.lordlar(3).filter(func(x): return x.lord_no > 2)[0]
	I._surgune(o, 3)
	K.altin = 5000
	I.durum().gun = 0
	denetle(I.kiskirt(o.ad) != "" and I.surgun_al(o.ad) == "" and I.surgun_bul(o.ad).sarayda and K.altin == 4900 and I.surgun_al(o.ad) != "", "iddiacı sarayda")
	denetle(K.Diplomasi.nedenler(3).has("iddia"), "savaş nedeni")
	denetle(I.kiskirt(o.ad) == "" and I.taraf().get("lider", "") == o.ad and I.taraf().get("ana", -1) == 3 and I.surgun_bul(o.ad).is_empty() and K.altin == 4500, "iddiacı ayaklandı")
	denetle(K.ordular.filter(func(x): return x.ad == o.ad).size() == 1, "iddiacı tek kişi")
	I._bastirildi()
	# Kendi sürgününü affetme
	var l: Dictionary = K.lordlarim()[0]
	I._surgune(l, 8)
	var n: int = K.lordlarim().size()
	denetle(I.surgun_al(l.ad) != "" and K.lordlarim().size() == n, "hemen affedilmez")
	I.surgun_bul(l.ad).gun = K.gun() - I.AF_BEKLEME
	denetle(I.surgun_al(l.ad) == "" and K.lordlarim().size() == n + 1 and I.surgun_bul(l.ad).is_empty(), "sürgün affı")
	for i in 14:
		I.durum().surgun.append({"ad": "X%d" % i, "k": 1, "gun": 1, "lord_no": 4, "sarayda": false})
	I._surgune(K.lordlarim()[0], 8)
	denetle(I.durum().surgun.size() == I.SURGUN_AZAMI, "sürgün sınırı")

func _kayit() -> void:
	_ayaklandir()
	I.durum().surgun.append({"ad": "Eski Bey", "k": 2, "gun": 1, "lord_no": 5, "sarayda": true})
	I.durum().hukumdar[4] = "Yeni Bey"
	var once: Dictionary = K.icsavas.duplicate(true)
	denetle(K.kaydet() and K.yukle() and K.icsavas == once, "kayıt birebir")
	denetle(K.savasta(8, 9) and I.kaleler(9).size() == 2, "savaş kayıttan döndü")
	# Eski ya da bozuk kayıt
	K.icsavas = {}
	K.iliski.resize(9)
	I.onar()
	_asi_kalmadi("onarım")
	denetle(K.iliski.size() == 10, "eski ilişki dizisi genişler")
	for bozuk in [null, 5, {"taraf": {"hal": "savas", "ana": 9, "lider": "A"}, "hizip": {"lider": "A", "uyeler": ["B"], "istek": "altin"}, "surgun": [1, {"ad": "A", "k": NAN}], "hukumdar": {"x": 1, 9: "A"}, "gun": INF}, {"taraf": {"hal": "yok", "ana": 1, "lider": "A"}, "surgun": {}}]:
		var t := I.dogrula(bozuk)
		denetle(t.is_empty() or (t.taraf.is_empty() and t.hizip.is_empty() and t.surgun.is_empty() and t.hukumdar.is_empty()), "bozuk %s" % [bozuk])

## İncelemede bulunan hatalar
func _inceleme() -> void:
	# Yabancı iç savaş hizbi silmez, ret bekler
	var l := _saray()
	_kustur(l, 3)
	I.durum().hizip.son = K.gun()
	denetle(I.yz_ayaklan(3), "yabancı ayaklanma")
	denetle(K.kultur(I.lordlar(9)[0]) == 3 and K.kultur_carpani(9, "piyade") == K.kultur_carpani(3, "piyade"), "asi kültürü")
	I._hizip_gunu()
	denetle(I.durum().hizip.get("uyeler", []).size() == 3 and I.cevapla(false) != "" and I.durum().hizip.son == K.gun() + 1, "hizip korunur, ret ertelenir")
	# Yabancı önder esir düşerse bastırılır; zindandaki kişi sürgün sayılmaz
	var lider: String = I.taraf().lider
	K.esir_al(I._lord(lider))
	I._taraf_gunu()
	denetle(not I.var_mi() and I.surgun_bul(lider).is_empty() and I._lord(lider).krallik == 3, "yabancı önder esir")
	# Önder oyuncuya katılırsa yerine başkası geçer, sadık lord sürülmez
	l = _ayaklandir()
	lider = I.taraf().lider
	var o: Dictionary = I._lord(lider)
	I._lord_tasi(o, 8)
	I._taraf_gunu()
	denetle(I.taraf().lider != lider and I.taraf().hal == "savas", "yeni önder")
	for y in I.kaleler(9):
		y.krallik = 8
	I._taraf_gunu()
	denetle(I.karar("musadere") == "" and not I._lord(lider).is_empty(), "sadık lord kalır")
	# Tanınan beylik sonsuza kadar kalmaz
	_ayaklandir()
	I.taraf().teklif = 0
	I.tani()
	I.taraf().gun = K.gun() - I.BEYLIK_SURE
	for i in 900:
		if I.var_mi():
			I._taraf_gunu()
	denetle(not I.var_mi(), "beylik komşuya bağlandı")
	_asi_kalmadi("beylik")
	# Kışkırtma arası, yolcu etme, yıkık krallık
	_saray()
	K.altin = 5000
	for k in [3, 4]:
		I._surgune(I.lordlar(k).filter(func(x): return x.lord_no > 2)[0], k)
	var a: String = I.durum().surgun[0].ad
	var b: String = I.durum().surgun[1].ad
	I.surgun_al(a)
	I.durum().gun = K.gun() + 10
	denetle(I.kiskirt(a) != "" and K.altin == 4900, "kışkırtma arası")
	denetle(I.surgun_al(b) != "" and I.yolcu_et(a) == "" and I.surgun_al(b) == "", "saray yeri boşalır")
	K.yikik.append(3)
	denetle(I.surgun_al(a) != "", "yıkık krallığın iddiacısı")
	I.gunluk()
	denetle(I.surgun_bul(a).is_empty(), "yıkık krallığın sürgünü silinir")
	denetle(not K.Yoldas.bosta(b), "sürgün tavernada çıkmaz")
	# Asi beyliğe bağlı oyuncu ayrılabilir
	_yeni()
	K.statu = "vasal"
	K.oyuncu_krallik = 2
	for y in K.yerlesimler:
		if y.sahip == "Sen":
			y.sahip = "Biri"
	I.yz_ayaklan(2)
	I.saf_degistir()
	I._kopus()
	denetle(I.ulke(9).ends_with("Beyliği") and I.ulke(2).ends_with("krallığı"), "ülke adı")
	denetle(K.ayril() == "" and K.oyuncu_krallik == -1, "beylikten ayrılma")
	K.savas_ilan_et(9)
	denetle(K.oyuncuya_dusman(9) and K.baris_teklif(9, true) == "" and not K.oyuncuya_dusman(9), "beylikle barış")

## Uzun koşu: olaylar çökmeden ilerler, iz bırakmaz
func _uzun() -> void:
	_yeni()
	seed(690)
	K.saat += 24.0 * 50
	var cikan := 0
	var once := false
	for g in 1500:
		K.saat += 24.0
		I.gunluk()
		K._diplomasi_gunu()
		var v := I.var_mi()
		cikan += int(v and not once)
		if once and not v:
			_asi_kalmadi("uzun koşu gün %d" % g)
		once = v
	denetle(cikan >= 4 and cikan <= 24, "bin beş yüz günde %d iç savaş" % cikan)
	print("bin beş yüz günde iç savaş: ", cikan, " · yıkık ", K.yikik.size())
	var adlar := {}
	for o in K.ordular:
		if o.tur == "lord":
			denetle(not adlar.has(o.ad), "çift lord " + o.ad)
			adlar[o.ad] = true
	for s in I.durum().surgun:
		denetle(not adlar.has(s.ad), "sürgün haritada değil " + s.ad)

func _bas(ui: HaritaArayuz, ara: String) -> bool:
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ara) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _pencere() -> void:
	var l := _saray()
	K.altin = 9000
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	ui._krallik_penceresi()
	denetle(_bas(ui, "Hizip ve sürgün"), "krallıklardan açılır")
	_kustur(l, 4)
	Klan.ac(ui, "uyeler")
	# Üyeler sayfasında birden çok "Aç" var: iç savaş kartı en sonda
	var aclar := ui._pencere.find_children("*", "Button", true, false).filter(func(b): return b.text == "Aç")
	aclar[-1].pressed.emit()
	denetle(_bas(ui, "Hizipten kopar") and I.durum().hizip.uyeler.size() == 3, "pencereden koparma")
	I.durum().hizip.son = K.gun() + 3
	ui._icsavas_penceresi()
	denetle(_bas(ui, "Reddet"), "reddet")
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(_bas(ui, "Reddet") and I.var_mi(), "ret onayı iç savaş çıkarır")
	await get_tree().process_frame
	ui._krallik_penceresi()
	denetle(_bas(ui, "İç savaş"), "iç savaş düğmesi")
	I.taraf().teklif = 0
	ui._krallik_gorusme(9, {})
	denetle(_bas(ui, "Tanı"), "tanı")
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(_bas(ui, "Ayrılığı tanı") and I.taraf().hal == "kopuk", "tanıma onayı")
	await get_tree().process_frame
	denetle(_bas(ui, "Savaş aç") and K.savasta(8, 9), "pencereden savaş")
	I.taraf().hal = "karar"
	ui._icsavas_penceresi()
	denetle(_bas(ui, "Buyur") and not I.var_mi(), "pencereden af")
	I._surgune(I.lordlar(4).filter(func(x): return x.lord_no > 2)[0], 4)
	ui._icsavas_penceresi()
	denetle(_bas(ui, "Saraya al"), "saraya al")
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(_bas(ui, "Saraya al"), "saray onayı")
	await get_tree().process_frame
	I.durum().gun = 0
	ui._icsavas_penceresi()
	denetle(_bas(ui, "Tahtına yolla"), "yolla")
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(_bas(ui, "Tahtına yolla") and I.taraf().get("ana", -1) == 4, "iddiacı pencereden")
	await get_tree().process_frame
	denetle(_bas(ui, "Yolla") and I.taraf().yardim.tac == 1, "pencereden yardım")
	Ansiklopedi.git(ui, "krallik", 9)
	denetle(ui._pencere != null, "ansiklopedide asi taraf")
	ui.free()
