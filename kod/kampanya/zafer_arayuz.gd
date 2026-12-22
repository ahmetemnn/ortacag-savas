extends RefCounted
## 0.89 zafer penceresi ve yolların durumu.

const Z := preload("res://kod/kampanya/zafer.gd")

static func ac(a: HaritaArayuz, kaydirma := 0) -> void:
	var K := Kampanya
	var p: Array = a._kayan_pencere("Zafer yolları", 15.0, kaydirma)
	var ic: VBoxContainer = p[1]
	a._bos_satir(ic, "Altı yol var, hiçbiri zorunlu değil. Kazanınca oyun bitmez. Destanın şu an %d puan." % Z.puan())
	for yol in Z.YOLLAR:
		var y: Dictionary = Z.YOLLAR[yol]
		var s: HBoxContainer = a._kart_kutusu(ic)
		s.add_child(Ikon.kutu(y["simge"], a.u * 0.6))
		if Z.kazandi(yol):
			a._isletme_yazisi(s, "%s · %skazanıldı\n%s. Ödülün: %s." % [y["ad"], "%d. günde " % int(Z.durum()["kazanildi"][yol]) if int(Z.durum()["kazanildi"][yol]) > 0 else "", y["unvan"], y["odul"]])
			continue
		a._isletme_yazisi(s, "%s · %%%d\n%s\n%s\nÖdül: %s." % [y["ad"], int(Z.oran(yol) * 100.0), y["ozet"], " · ".join(Z.sartlar(yol).map(func(x): return "%s %d/%d" % x)), y["odul"]])
	if not Z.durum()["kazanildi"].is_empty():
		var s: HBoxContainer = a._kart_kutusu(ic)
		if Z.durum()["cag"] != "":
			a._isletme_yazisi(s, "Fırtına Çağı sürüyor: saraylar sırayla sana cephe alıyor, savaş ganimetin %25 fazla.")
			a._dugme(s, "Fırtınayı dindir", func():
				Z.cag_bitir()
				K.kaydet()
				ac(a))
		else:
			var h := Z.cag_engeli()
			a._isletme_yazisi(s, _cag_metni() + ("\n" + h if h != "" else ""))
			a._dugme(s, "Başlat", func(): _cag(a)).disabled = h != ""
	a._dugme(p[3], "Kapat", a._pencere_kapat)
	a._kaydirilir(ic)

static func _cag_metni() -> String:
	return "Fırtına Çağı: daha çetin bir devam. Bütün saraylarla ilişkin 25 düşer ve %d günde bir biri sana ya da bağlı olduğun taca savaş açar. Savaş ganimetin %%25 artar. İstediğin gün bitirebilirsin; açılmış savaşlar ve düşen ilişkiler kendiliğinden düzelmez." % Z.FIRTINA_ARA

static func _cag(a: HaritaArayuz) -> void:
	a._pencere_ac("Fırtına Çağı başlasın mı?", _cag_metni(), [
		["Başlat", func():
			var h := Z.cag_baslat()
			Kampanya.kaydet()
			a._pencere_kapat()
			a.kisa_mesaj(h if h != "" else "Ufuk karardı", 3.0)],
		["Şimdi değil", func(): ac(a)]], 12.0)

## Kutlama: zafer kazanıldığı gün haritada açılır.
static func kutla(a: HaritaArayuz) -> void:
	var yol := Z.bekleyen()
	if yol == "":
		return
	var K := Kampanya
	var y: Dictionary = Z.YOLLAR[yol]
	Z.goruldu()
	K.kaydet()
	a._pencere_ac(y["ad"], "%s\n\n%s\n\n%d. gün · %d ün · %d yendiğin lord ordusu · destan puanı %d\nÖdülün: %s." % [y["unvan"], y["metin"], K.gun(), K.un, int(Z.durum()["lord"]), Z.puan(), y["odul"]], [
		["Aynı dünyada devam et", a._pencere_kapat],
		["Zafer yolları", func(): ac(a)]], 13.0)
