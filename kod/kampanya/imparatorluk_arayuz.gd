extends RefCounted
## 0.88 eyaletler ve imparatorluk penceresi.

const I := preload("res://kod/kampanya/imparatorluk.gd")

static func ac(a: HaritaArayuz, kaydirma := 0) -> void:
	var K := Kampanya
	var p: Array = a._kayan_pencere("İmparatorluk" if I.imparator() else "Eyaletler", 16.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(h: String, iyi := ""):
		K.kaydet()
		ac(a, sc.scroll_vertical)
		if h != "" or iyi != "":
			a.kisa_mesaj(h if h != "" else iyi, 3.0)
	var s: HBoxContainer
	if I.imparator():
		var f := I.ferman()
		a._bos_satir(ic, "%d. günden beri imparatorsun: %s." % [int(I.durum()["ilan"]), K.Yonetim.etki_yazisi(I.UNVAN)])
		if not f.is_empty():
			a._bos_satir(ic, "Yürürlükteki ferman: %s · %d gün daha" % [f[0], int(I.durum()["ferman_gun"]) + int(f[3]) - K.gun()])
		for ad in I.FERMANLAR:
			var fr: Array = I.FERMANLAR[ad]
			var h := I.ferman_engeli(ad)
			s = a._kart_kutusu(ic)
			a._isletme_yazisi(s, "%s\n%s\n%s · istikrar %+d · %d gün%s" % [fr[0], fr[1], K.Yonetim.etki_yazisi(fr[4]), int(fr[5]), int(fr[3]), "\n" + h if h != "" else ""])
			a._dugme(s, "Yaz" + (" · %d" % int(fr[2]) if int(fr[2]) > 0 else ""), func(): tazele.call(I.ferman_yaz(ad), "Ferman okundu")).disabled = h != ""
	else:
		s = a._kart_kutusu(ic)
		var h := I.ilan_engeli()
		a._isletme_yazisi(s, "İmparatorluk ilanı\n%s\nKazandırdığı: %s. Bütün saraylarla ilişkin 12 azalır.%s" % [" · ".join(I.ilan_sartlari().map(func(x): return "%s %d/%d" % x)), K.Yonetim.etki_yazisi(I.UNVAN), "\n" + h if h != "" else ""])
		a._dugme(s, "İlan et", func(): tazele.call(I.ilan_et(), "Çanlar imparatorluk için çalıyor")).disabled = h != ""
	for e in I.eyaletler():
		_eyalet(a, ic, e, tazele)
	var baslik := false
	for e in I.N:
		if I.eyalet(e).is_empty() and not I.yerler(e).is_empty():
			if not baslik:
				baslik = true
				ic.add_child(Tema.baslik("Eyalet kurulabilecek ülkeler", a.u, 0.32))
			var h := I.kur_engeli(e)
			s = a._kart_kutusu(ic)
			a._isletme_yazisi(s, "%s · elinde %d yer%s" % [K.KRALLIKLAR[e]["ad"], I.yerler(e).size(), "\n" + h if h != "" else ""])
			a._dugme(s, "Eyalet kur · %d" % I.EYALET_BEDEL, func(): tazele.call(I.kur(e), "Eyalet kuruldu")).disabled = h != ""
	a._bos_satir(ic, "Eyalet vergiyi artırabilir, ama istikrar ister. İstikrar 25'in altında kalırsa ileri gelenler özerklik için kapına dayanır.")
	a._dugme(p[3], "Geri", func(): Klan.ac(a, "krallik"))
	a._kaydirilir(ic)

static func _eyalet(a: HaritaArayuz, ic: VBoxContainer, e: int, tazele: Callable) -> void:
	var K := Kampanya
	var x := I.eyalet(e)
	var l := I.yerler(e)
	var vergi := 0
	for y in l:
		vergi += K.vergi_geliri(y)
	ic.add_child(Tema.baslik(I.ad(e) + (" · özerk" if x["ozerk"] else ""), a.u, 0.32))
	if int(x["talep"]) > 0:
		var t: HBoxContainer = a._kart_kutusu(ic)
		a._isletme_yazisi(t, "\"Ya kendi yargıcımız olur ya da kapıyı başkasına açarız.\" Yanıt için %d gün." % maxi(0, int(x["talep"]) + I.TALEP_SURE - K.gun()))
		a._dugme(t, "Özerklik ver", func(): tazele.call(I.ozerklik_ver(e), "Eyalet yatıştı"))
		a._dugme(t, "İhsan dağıt · %d" % I.ihsan_bedeli(e), func(): tazele.call(I.ihsan_dagit(e), "Kalabalık dağıldı"))
		a._dugme(t, "Üstlerine yürü", func():
			var o := I.bastir(e)
			K.kaydet()
			a._pencere_kapat()
			if HaritaSahne.ornek != null and not o.is_empty():
				HaritaSahne.ornek.ordu_kovala(o))
	var s: HBoxContainer = a._kart_kutusu(ic)
	a._isletme_yazisi(s, "%d yer · günlük vergi %d · istikrar %d (%s), hedef %d\n%s" % [l.size(), vergi, roundi(x["istikrar"]), I.hal(x["istikrar"]), roundi(I.hedef(e)), ", ".join(I.kalemler(e).map(func(k): return "%s %+d" % [k[0].to_lower(), roundi(k[1])]))])
	s = a._kart_kutusu(ic)
	a._isletme_yazisi(s, "Siyaset: %s" % I.SIYASET[x["siyaset"]][0])
	for ad in I.SIYASET:
		if ad != x["siyaset"]:
			var si: Array = I.SIYASET[ad]
			a._dugme(s, "%s (vergi %+d%%, istikrar %+d)" % [si[0], int(si[1] * 100.0), int(si[2])], func(): tazele.call(I.siyaset_sec(e, ad)))
	s = a._kart_kutusu(ic)
	a._isletme_yazisi(s, "Vali: %s" % ("%s · yetenek %d/3" % [x["vali"], I.yetenek(x["vali"])] if x["vali"] != "" else "yok"))
	a._dugme(s, "Vali seç", func(): _vali(a, e))
	if x["ozerk"]:
		a._dugme(s, "Özerkliği kaldır", func(): tazele.call(I.ozerklik_kaldir(e), "Özerklik kalktı"))
	a._dugme(s, "Eyaleti kaldır", func(): a._pencere_ac("Eyalet kaldırılsın mı?", "%s doğrudan saraya bağlanır. Yeniden kurmak %d altın tutar." % [I.ad(e), I.EYALET_BEDEL], [
		["Kaldır", func(): tazele.call(I.dagit(e), "Eyalet kaldırıldı")], ["Vazgeç", func(): ac(a)]], 11.0))

static func _vali(a: HaritaArayuz, e: int) -> void:
	var p: Array = a._kayan_pencere("%s valisi" % I.ad(e), 12.0, 0)
	var ic: VBoxContainer = p[1]
	var l := I.adaylar()
	for ad in l:
		var s: HBoxContainer = a._kart_kutusu(ic)
		var y := I.yetenek(ad)
		a._isletme_yazisi(s, "%s · %s\nYetenek %d/3: istikrar %+d, vergi %+d%%" % [ad, "yoldaş" if not Kampanya.Yoldas.bul(ad).is_empty() else "lord", y, int(I.VALI_ISTIKRAR[y]), int(I.VALI_VERGI[y] * 100.0)])
		a._dugme(s, "Ata", func():
			var h := I.vali_ata(e, ad)
			Kampanya.kaydet()
			ac(a)
			a.kisa_mesaj(h if h != "" else "%s yola çıktı" % ad))
	if l.is_empty():
		a._bos_satir(ic, "Boşta kimse yok. Saray koltuğu, görevi ya da başka valiliği olmayan bir lordun ya da yoldaşın gerekir.")
	a._dugme(p[3], "Geri", func(): ac(a))
	a._kaydirilir(ic)
