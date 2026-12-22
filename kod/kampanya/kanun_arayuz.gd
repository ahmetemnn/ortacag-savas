extends RefCounted
## 0.87 kanun pencereleri: namın, kapı nöbetçisi, köyü sıkıştırma, kervan pususu, kelle ilanı ve sığınak.

const N := preload("res://kod/kampanya/kanun.gd")

static func _yenile() -> void:
	Kampanya.kaydet()
	if is_instance_valid(HaritaSahne.ornek):
		HaritaSahne.ornek._yerlesimleri_yenile()

static func ac(a: HaritaArayuz, kaydirma := 0) -> void:
	var K := Kampanya
	var p: Array = a._kayan_pencere("Kanun ve namın", 14.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(h: String, iyi := ""):
		_yenile()
		ac(a, sc.scroll_vertical)
		if h != "" or iyi != "":
			a.kisa_mesaj(h if h != "" else iyi, 3.5)
	var s: HBoxContainer = a._kart_kutusu(ic)
	var o := N.odul()
	a._isletme_yazisi(s, ("Başındaki ödül: %d altın.%s" % [o, " Ödül avcıları peşine düşebilir." if o >= N.AVCI_ODUL else ""]) if o > 0 else "Başında ödül yok.")
	if K.statu == "haydut":
		s = a._kart_kutusu(ic)
		a._isletme_yazisi(s, "Haydut reisisin: bütün krallıklar düşman. Bir saray kan parası alıp seni affedebilir (%d altın). Affeden saray suçunu siler, ötekiler seni aramayı sürdürür." % N.af_bedeli())
		var g := GridContainer.new()
		g.columns = 4
		ic.add_child(g)
		for k in N.N:
			if K.yasiyor(k):
				a._dugme(g, K.kr(k)["ad"], func(): tazele.call(N.genel_af(k), "Affedildin. Artık bağımsızsın.")).disabled = K.altin < N.af_bedeli()
	var f: Dictionary = N.durum()["kefaret"]
	if not f.is_empty():
		s = a._kart_kutusu(ic)
		a._isletme_yazisi(s, "%s kefareti: %d çete daha dağıt · %d gün kaldı" % [K.kr(f["krallik"])["ad"], int(f["kalan"]), maxi(0, int(f["bitis"]) - K.gun())])
	var kl: Dictionary = N.durum()["kelle"]
	if not kl.is_empty():
		s = a._kart_kutusu(ic)
		a._isletme_yazisi(s, "Kelle ilanı: %s · %d altın · %d gün kaldı" % [kl["ad"], int(kl["odul"]), maxi(0, int(kl["bitis"]) - K.gun())])
		var ko: Dictionary = K.ordu_bul(int(kl["id"]))
		if not ko.is_empty():
			a._dugme(s, "Haritada göster", func(): a.haritada_goster(ko["konum"]))
	var sz := N.sozlesme()
	if not sz.is_empty():
		s = a._kart_kutusu(ic)
		a._isletme_yazisi(s, "%s sözleşmesi: %d gün kaldı · %d zafer · süre sonu primi %d altın\nBölük itibarın %d/%d: günlük ücret +%%%d" % [K.kr(sz["krallik"])["ad"], maxi(0, int(sz["bitis"]) - K.gun()), int(sz["zafer"]), N.sozlesme_primi(sz), int(N.durum()["itibar"]), N.AZAMI_ITIBAR, int(N.durum()["itibar"]) * 10])
	s = a._kart_kutusu(ic)
	var sg := N.siginak()
	if sg.is_empty():
		var h := N.siginak_engeli()
		a._isletme_yazisi(s, "Sığınak: gizli kasa, saklanacak yer ve sana katılacak adamlar. Ormanda ya da dağda, yerleşimlerden uzakta kurulur.%s" % ("\n" + h if h != "" else ""))
		a._dugme(s, "Burada kur · %d" % int(N.SIGINAK[1][1]), func(): tazele.call(N.siginak_kur(), "Sığınağın kuruldu")).disabled = h != ""
	else:
		a._isletme_yazisi(s, "Sığınağın: %s · kasada %d altın · %d adam bekliyor%s" % [N.SIGINAK[int(sg["seviye"])][0], int(sg["kasa"]), int(sg["adam"]), "\nKır bekçileri kapıda!" if int(sg["baskin"]) > 0 else ""])
		if N.siginakta():
			a._dugme(s, "Gir", func(): siginak_ac(a))
		else:
			a._dugme(s, "Haritada göster", func(): a.haritada_goster(sg["konum"]))
	for k in N.N:
		if not K.yasiyor(k):
			continue
		var ar := N.aranma(k)
		s = a._kart_kutusu(ic)
		a._isletme_yazisi(s, "%s · %s%s" % [K.kr(k)["ad"], N.SEVIYE_ADI[N.seviye(k)], " (%d/100)" % int(ar) if ar >= 1.0 else ""])
		if ar >= 1.0 and K.statu != "haydut":
			a._dugme(s, "Cezanı öde · %d" % N.ceza(k), func(): tazele.call(N.ceza_ode(k), "Adın listeden silindi")).disabled = N.ceza_engeli(k) != ""
			if N.seviye(k) >= 1:
				a._dugme(s, "Kefaret iste", func(): tazele.call(N.kefaret_al(k), "%d gün içinde %d haydut çetesi dağıt" % [N.KEFARET_SURE, N.KEFARET_CETE])).disabled = N.kefaret_engeli(k) != ""
	a._bos_satir(ic, "Suç zamanla unutulur, sığınakta daha çabuk. Aranırken şehir ve kale kapıları kapanır. " + String({"bagimsiz": "Azılı sayılırsan o ülkenin orduları peşine düşer; üç ülkede azılı olan haydut ilan edilir.", "haydut": "Haydut reisinin suçu genel af olmadan bütünüyle silinmez."}.get(K.statu, "Bağlı olduğun taç seni ordulardan korur, ama ödül avcılarından korumaz.")))
	a._dugme(p[3], "Kapat", a._pencere_kapat)
	a._kaydirilir(ic)

## Kapıdaki nöbetçinin seçenekleri: yerleşim penceresine eklenir.
static func kapi(a: HaritaArayuz, y: Dictionary) -> Array:
	var k: int = Kampanya.yer_krallik(y)
	return [
		["Cezanı öde · %d altın" % N.ceza(k), func():
			var h := N.ceza_ode(k)
			_yenile()
			a.yerlesim_ac(y)
			a.kisa_mesaj(h if h != "" else "Adın listeden silindi"), "altin"],
		["Rüşvet ver · %d altın · şans %%%d" % [N.rusvet(y), int(N.rusvet_sansi() * 100.0)], func():
			var r := N.rusvet_ver(y)
			_yenile()
			if r[1]:
				a.yerlesim_ac(y)
			else:
				a._pencere_kapat()
			a.kisa_mesaj(r[0], 4.0), "el"]]

static func koy(a: HaritaArayuz, y: Dictionary) -> void:
	var h := N.koy_engeli(y)
	if h != "":
		a.kisa_mesaj(h, 3.0)
		return
	a._pencere_ac("%s sıkıştırılsın mı?" % y["ad"], "Haraç istersen köylü direnebilir. Yağma için önce %d kişilik milisi dağıtman gerekir; köy bunu kolay unutmaz.\n\nİkisi de suçtur ve bu ülkede aranmanı artırır. Köyde %d gün bir daha alınacak şey kalmaz." % [N.milis(y), N.HARAC_ARA], [
		["Haraç iste · şans %%%d" % int(N.harac_sansi(y) * 100.0), func():
			var r := N.harac_iste(y)
			_yenile()
			a._pencere_ac(y["ad"], r[0] if r[0] != "" else r[1], [["Devam et", a._pencere_kapat]], 11.0)],
		["Yağmala (savaş)", func():
			var o := N.yagma_ordusu(y)
			a._pencere_kapat()
			if not o.is_empty():
				a.karsilasma_ac(o)],
		["Vazgeç", func(): a.yerlesim_ac(y)]], 12.0)

static func kervan(a: HaritaArayuz, t: Dictionary) -> void:
	a._pencere_ac("Yoldan kervan geçiyor", "Çıngırak sesleri yaklaşıyor. %s tüccarları, yanlarında %d koruma var. Seni henüz görmediler.\n\nYol kesmek de, saldırmak da suçtur." % [Kampanya.kr(t["krallik"])["ad"], int(t["koruma"])], [
		["Baskın yap", func():
			var o := N.kervan_ordusu(t)
			a._pencere_kapat()
			a.karsilasma_ac(o)],
		["Yol parası iste · %d altın" % N.yol_parasi(t), func():
			N.yol_parasi_al(t)
			_yenile()
			a._pencere_kapat()
			a.kisa_mesaj("Kervanbaşı parayı saydı, arkasına bakmadan gitti", 3.0)],
		["Bırak geçsinler", a._pencere_kapat]], 12.0)

static func kelle(a: HaritaArayuz, y: Dictionary) -> void:
	var t := N.kelle_ilani(y)
	if t.is_empty():
		a.yerlesim_ac(y)
		return
	a._pencere_ac("Duvardaki ilan", "%s. Yaklaşık %d adamıyla bu çevrede saklanıyor. Getirene %d altın.\n\nKabul edersen yeri haritana işlenir, %d günün olur." % [t["ad"], int(t["sayi"]), int(t["odul"]), N.KELLE_SURE], [
		["Peşine düş", func():
			var h := N.kelle_al(y)
			_yenile()
			a.yerlesim_ac(y)
			a.kisa_mesaj(h if h != "" else "%s haritana işlendi" % t["ad"], 3.0)],
		["Geri", func(): a.yerlesim_ac(y)]], 11.0)

static func siginak_ac(a: HaritaArayuz) -> void:
	var K := Kampanya
	var s := N.siginak()
	if s.is_empty():
		a._pencere_kapat()
		return
	if int(s["baskin"]) > 0 and not N._baskin_ordusu().is_empty():
		var o := N._baskin_ordusu()
		a._pencere_ac("Sığınak kuşatıldı", "Kır bekçileri yolları tuttu. %d kişiler. Dağıtmazsan %d. günden sonra burayı yakacaklar." % [K.toplam(o["birlik"]), int(s["baskin"])], [
			["Saldır", func():
				a._pencere_kapat()
				a.karsilasma_ac(o)],
			["Uzaklaş", a._pencere_kapat]], 11.0)
		return
	var sv: Array = N.SIGINAK[int(s["seviye"])]
	var yap := func(h: String, iyi: String):
		_yenile()
		siginak_ac(a)
		a.kisa_mesaj(h if h != "" else iyi, 2.5)
	var d := [
		["Kasaya koy · 500", func(): yap.call(N.kasa(500), "Altın gömüldü")],
		["Kasadan al · 500", func(): yap.call(N.kasa(-500), "Altın çıkarıldı")],
		["5 adam al · kişi başı %d" % N.ADAM_BEDEL, func(): yap.call(N.adam_al(5), "Yeni adamlar katıldı")],
		["Malları aracıya sat · %d altın" % N.calinti_degeri(), func(): yap.call(N.calinti_sat(), "Aracı malları götürdü")],
		["Bir gün saklan", func():
			K.moral = minf(100.0, K.moral + 3.0)
			K.saat_ekle(24.0)
			yap.call("", "Bir gün geçti, izin soğuyor")]]
	if int(s["seviye"]) < N.SIGINAK.size() - 1:
		var yeni: Array = N.SIGINAK[int(s["seviye"]) + 1]
		d.append(["%s yap · %d altın" % [yeni[0], int(yeni[1])], func(): yap.call(N.siginak_buyut(), "Sığınak büyüdü")])
	d.append(["Ayrıl", a._pencere_kapat])
	a._pencere_ac("Sığınak · %s" % sv[0], "Kasa: %d / %d altın (yenilgide kaybolmaz)\nBekleyen adam: %d / %d\nKesende: %d altın\n\nAracı malları değerinin yarısına alır, soru sormaz." % [int(s["kasa"]), int(sv[2]), int(s["adam"]), int(sv[3]), K.altin], d, 13.0)
