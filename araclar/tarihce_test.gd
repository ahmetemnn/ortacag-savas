extends Node
## 0.83: haber sınıfları, kalıcı tarihçe, ad bağlantıları, günlük süzgeci ve ansiklopedi sayfaları.
const YUVA := 902086
const T := preload("res://kod/kampanya/tarihce.gd")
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
	K.yeni_oyun("lord", 0, false)
	seed(83)
	_sinif()
	_baglar()
	_sinir()
	_kayit()
	await _pencere()
	K.kayit_sil(YUVA)
	print("TARİHÇE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sinif() -> void:
	for x in [["Gün 4: Velmira, Aldrenor'e savaş ilan etti!", "savas", true], ["Gün 4: Velmira ile Aldrenor barış yaptı.", "savas", true],
		["Gün 9: Tolun Bey, Ilwen'i ele geçirdi.", "toprak", true], ["Gün 9: Velmira krallığı yıkıldı! Lordları başka krallıklara geçti.", "krallik", true],
		["Gün 9: Tuvra Orda yabancı sancağı indirdi! Tuvrak krallığı yeniden doğdu.", "krallik", true], ["Gün 3: İÇ SAVAŞ! Nasira sancağını kaldırdı, 3 lord ona katıldı.", "krallik", true],
		["Gün 9: Tolun Bey ordusunu yendin.", "sen", true], ["Gün 9: TİCARET ZAFERİ! Bütün yollar senin kapına çıkıyor.", "sen", true],
		["Gün 9: Tolun Bey, Sigurd ordusunu yendi.", "savas", false], ["Gün 9: Haftalık defter: 5 gelir, 3 gider, net +2 altın.", "ekonomi", false],
		["Gün 9: Yeni iş: Boş ambar (Brunvale)", "sen", false], ["Gün 9: Güneş battı.", "", false],
		["Ali 63 yaşında yaşlılıktan öldü. Klanın başına Veli geçti.", "sen", true], ["Veli klan reisliğini ve tüm mülkleri devraldı.", "sen", true],
		["Gün 9: Ali, Birlik adına taç giydi. Çanlar akşama kadar susmadı.", "krallik", true], ["Gün 9: Velmira ikiye bölündü.", "krallik", true],
		["Gün 9: Asileri affettin. Krallık yeniden tek sancak altında.", "krallik", true], ["Gün 9: Nasira sürgüne gönderildi, ötekiler yeniden yemin etti.", "krallik", true]]:
		denetle(T.sinif(x[0]) == [x[1], x[2]], "sınıf: %s %s" % [x[0], T.sinif(x[0])])
	var n: int = K.tarih.size()
	K.haber("Gün 1: Güneş battı.")
	K.haber("Gün 1: Velmira ile Aldrenor barış yaptı.")
	denetle(K.tarih.size() == n + 1 and K.tarih[0] == [1, "savas", "Velmira ile Aldrenor barış yaptı."], "yalnız önemli haber tarihe geçer")

	denetle(T.topla(["Gün 3: Yiyecek bitti!", "Gün 3: B", "Gün 2: Yiyecek bitti!", "Gün 1: Yiyecek bitti!"]) == ["Gün 3: Yiyecek bitti! (×3)", "Gün 3: B"], "yinelenenler toplanır")

	denetle(not T.sinif("Gün 5: Krallığın var, tahtın yok. Klan ekranının Krallık sayfasından başkentini ve yönetimini seç.")[1], "hatırlatma kalıcı değil")
	var lord: String = K.ordular.filter(func(o): return o["tur"] == "lord")[0]["ad"]
	denetle(T.kalici_tur("Gün 1: Haydutlar ordusunu yendin.") == "" and T.kalici_tur("Gün 1: %s ordusunu yendin." % lord) == "cenk", "yalnız lordla savaş tarihe geçer")

func _baglar() -> void:
	var l := T.adlar()
	var y: Dictionary = K.yerlesimler[0]
	var lord: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 3)[0]
	var b := T.baglar("Gün 2: %s, %s'i ele geçirdi." % [lord["ad"], y["ad"]], l)
	denetle(b.size() == 2 and b[0][3] == lord["ad"] and b[1][2] == "yerlesim" and b[1][3] == y["ad"], "adlar sırayla bulunur %s" % str(b))
	denetle(T.yeri("Ilwenli bir adam", "Ilwen") == -1 and T.yeri("Ilwen'de bir adam", "Ilwen") == 0, "ad sözcük içinde aranmaz")
	denetle(T.konum("yerlesim", y["ad"]) == y["konum"] and T.konum("lord", lord["ad"]) == Vector2.INF, "lordun gizli yeri verilmez")
	for x in K.yerlesimler:
		if T.baglar("%s'de turnuva" % x["ad"], l).is_empty():
			denetle(false, "her yer bağlanır: " + x["ad"])

	# Hem krallık hem şehir olan adlar
	for x in [["Drakmor, Ostgard'e savaş ilan etti!", "krallik"], ["Titus Gracchus, Ostgard'i ele geçirdi.", "yerlesim"], ["Ostgard krallığı yıkıldı!", "krallik"]]:
		var os := T.baglar(x[0], l).filter(func(z): return z[0] == "Ostgard")
		denetle(os.size() == 1 and os[0][2] == x[1], "Ostgard: " + x[0])
	K.tarih = [[1, "savas", "Drakmor, Ostgard'e savaş ilan etti!"], [1, "toprak", "Titus Gracchus, Ostgard'i ele geçirdi."], [1, "toprak", "Tolun Bey, Sereth-Ka'i ele geçirdi."]]
	denetle(T.gecmis("Ostgard", "krallik").size() == 1 and T.gecmis("Ostgard", "yerlesim")[0][1] == "toprak", "şehir ve krallık geçmişi ayrı")
	denetle(T.gecmis("Sereth", "krallik").is_empty() and T.gecmis("Sereth-Ka", "yerlesim").size() == 1, "uzun ad kısasına karışmaz")

func _sinir() -> void:
	K.tarih = []
	K.haber("Gün 1: Velmira krallığı yıkıldı! Lordları başka krallıklara geçti.")
	var t0 := Time.get_ticks_usec()
	for i in 1500:
		K.haber("Gün 1: Tolun Bey, Ilwen'i ele geçirdi.")
	denetle((Time.get_ticks_usec() - t0) / 1500.0 < 400.0, "haber yazmak ucuz (%.0f µs)" % ((Time.get_ticks_usec() - t0) / 1500.0))
	denetle(K.tarih.size() <= 182 and K.tarih.any(func(x): return x[1] == "krallik"), "fetihler yıkılışı listeden atmaz (%d)" % K.tarih.size())

func _kayit() -> void:
	var once: Array = K.tarih.duplicate(true)
	K.kaydet()
	K.tarih = []
	denetle(K.yukle(YUVA) and K.tarih == once, "tarihçe kayıtta")
	denetle(T.dogrula(null, ["Gün 1: A ile B barış yaptı.", "Gün 1: Güneş battı.", 5]).size() == 1, "eski kayıt günlükten kurulur")
	K.saat = 24.0 * 300
	denetle(T.dogrula(null, ["Gün 250: Güneş battı.", "Ali ile Asta evlendi."])[0][0] == 250, "günsüz haber komşusunun gününde")
	K.saat = 8.0
	denetle(T.dogrula([[1, "yok", "x"], [1, "savas"], 4, [99999, "savas", "x"]], []) == [[K.gun(), "savas", "x"]], "bozuk satırlar düşer")

func _pencere() -> void:
	var y: Dictionary = K.yerlesimler.filter(func(z): return z["tur"] == "sehir")[0]
	var lord: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord" and o["krallik"] == 3)[0]
	K.tarih = []
	K.haber("Gün 1: %s, %s'i ele geçirdi." % [lord["ad"], y["ad"]])
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	await get_tree().process_frame
	ui.gunluk_penceresi()
	var dugme := func(ad: String) -> Array: return ui._pencere.find_children("*", "Button", true, false).filter(func(b): return b.text == ad and not b.is_queued_for_deletion())
	denetle(dugme.call(y["ad"]).size() >= 1 and dugme.call(lord["ad"]).size() >= 1, "haberde bağlantılar")
	dugme.call("Ekonomi")[0].pressed.emit()
	await get_tree().process_frame
	denetle(dugme.call(lord["ad"]).is_empty(), "süzgeç çalışır")
	dugme.call("Hepsi")[0].pressed.emit()
	await get_tree().process_frame
	dugme.call(lord["ad"])[0].pressed.emit()
	await get_tree().process_frame
	denetle(Ansiklopedi.sekme == "lord" and Ansiklopedi.secim == lord["ad"] and dugme.call("Geri").is_empty(), "ansiklopedi açılır")
	denetle(dugme.call(y["ad"]).size() >= 1, "lord sayfasında tarihçe")
	Ansiklopedi.git(ui, "yerlesim", y["ad"])
	await get_tree().process_frame
	dugme.call("Geri")[0].pressed.emit()
	await get_tree().process_frame
	denetle(Ansiklopedi.sekme == "lord" and Ansiklopedi.secim == lord["ad"], "geri düğmesi")
	Ansiklopedi.git(ui, "tarih", null)
	await get_tree().process_frame
	denetle(dugme.call(y["ad"]).size() >= 1, "tarihçe sayfası")
	K.tarih = []
	for i in 100:
		K.tarih.append([115 - i, "savas", "A ile B barış yaptı."])
	Ansiklopedi.git(ui, "tarih", 0)
	await get_tree().process_frame
	var ilkbahar := func() -> bool: return ui._pencere.find_children("*", "Label", true, false).any(func(b): return b.text == "İLKBAHAR" and not b.is_queued_for_deletion())
	denetle(not ilkbahar.call(), "uzun yıl kesilir")
	dugme.call("Daha eski olaylar (20)")[0].pressed.emit()
	await get_tree().process_frame
	denetle(ilkbahar.call(), "düğmeyle eskiler açılır")
	K.tarih = []
	Ansiklopedi.git(ui, "tarih", null)
	await get_tree().process_frame
	denetle(ui.pencere_acik(), "boş tarihçe")
	Ansiklopedi.sekme = "krallik"
	Ansiklopedi.secim = null
	ui.queue_free()
