extends RefCounted
## 0.81: yerleşimdeki iş ilanları, teslim ve karar pencereleri.
const I := preload("res://kod/kampanya/isler.gd")

static func ac(a: HaritaArayuz, y: Dictionary, kaydirma := 0) -> void:
	var p: Array = a._kayan_pencere("%s · İşler" % y["ad"], 13.0, kaydirma)
	var ic: VBoxContainer = p[1]
	var sc: ScrollContainer = p[2]
	var tazele := func(m: String) -> void:
		Kampanya.kaydet()
		ac(a, y, sc.scroll_vertical)
		if m != "":
			a.kisa_mesaj(m, 4.0)
	for t in I.teslimler(y):
		var h: HBoxContainer = a._kart_kutusu(ic)
		a._isletme_yazisi(h, "%s\n%s" % [t[0]["ad"], t[2] if t[2] != "" else "Hazır."])
		a._dugme(h, t[1], func(): tazele.call(I.teslim(t[0], y))).disabled = t[2] != ""
	var n := 0
	for k in I.ilanlar(y):
		var g := I.hazirla(y, k)
		if g.is_empty():
			continue
		n += 1
		var e := I.al_engeli(g)
		var h: HBoxContainer = a._kart_kutusu(ic)
		a._isletme_yazisi(h, "%s\n%s\nSüre %d gün · Ödül %d altın, %d ün%s" % [g["ad"], g["metin"], int(g["gun"]), int(g["odul"]), int(g["un"]),
			(" · Güvence %d altın" % int(g["guvence"]) if int(g["guvence"]) > 0 else "") + ("\n" + e if e != "" else "")])
		a._dugme(h, "Kabul et", func():
			var hata := I.al(g)
			tazele.call(hata if hata != "" else "Yeni iş: " + I.adim_metni(g))).disabled = e != ""
	if n == 0:
		a._bos_satir(ic, "Şu an yeni iş yok. İlanlar birkaç günde bir değişir.")
	if not I.etkin().is_empty():
		a._bos_satir(ic, "Üstündeki işler (%d/%d)" % [I.etkin().size(), I.AZAMI])
	for g in I.etkin():
		var h: HBoxContainer = a._kart_kutusu(ic)
		a._isletme_yazisi(h, "%s\n%s" % [g["ad"], I.ipucu(g)])
		a._dugme(h, "Bırak (-2 ün)", func():
			I.birak(g)
			tazele.call("İşi bıraktın"))
	a._dugme(p[3], "Geri", func(): a.yerlesim_ac(y))
	a._kaydirilir(ic)

static func karar(a: HaritaArayuz, g: Dictionary) -> void:
	var k := I.karar(g)
	var d: Array = []
	var not_ := ""
	for i in k[1].size():
		var e: String = Kampanya.Kesif.secim_engeli({"altin": int(k[1][i][2].get("altin", 0))})
		if e != "":
			not_ += "\n(%s: %s)" % [k[1][i][0], e]
			continue
		var no: int = i
		d.append([k[1][i][0], func():
			var m := I.karar_ver(g, no)
			Kampanya.kaydet()
			a._pencere_ac(g["ad"], m, [["Devam et", a._pencere_kapat]], 12.0)])
	a._pencere_ac(g["ad"], String(k[0]) + not_, d, 13.0)
