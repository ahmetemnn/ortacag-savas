extends Node
## 0.94: büyük yazı (pencereler taşmaz), renk paletleri, blok kilidi, harita rehberi, eski ayar dosyası.
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var eski := {}
	for a in Ayarlar.ALANLAR:
		eski[a] = Ayarlar.get(a)
	Ayarlar.rehber_adim = 0
	GuvenliAlan.deneme = Vector3(90, 0, 40)  # iPhone çentiği
	# Yazı boyu: küçük yazı büyür, başlık büyümez, 1.0'da hiçbir şey değişmez
	Tema.olustur(72)
	denetle(Tema.boy(72 * 0.3) == int(72 * 0.3) and Tema.boy(72 * 0.1) == int(72 * Tema.EN_KUCUK), "olağan yazı aynı, çok küçük yazı tabana çıkar")
	Ayarlar.ata("yazi_boyu", 1.3)
	Tema.olustur(72)
	denetle(Tema.boy(72 * 0.25) == int(72 * 0.25 * 1.3) and Tema.boy(72 * 0.6) == int(72 * 0.6), "küçük yazı büyür, başlık kalır")
	var once := 0
	for i in range(8, 60):
		denetle(Tema.boy(i) >= once, "sıra bozulmaz")
		once = Tema.boy(i)
	# Paletler: iyi/kötü ve dost/düşman parlaklıkta ya da mavi-sarı ekseninde ayrılır
	for p in 3:
		Ayarlar.ata("renk_paleti", p)
		for c in [[Tema.YESIL, Tema.KIRMIZI], [Tema.taraf_rengi(true), Tema.taraf_rengi(false)], [Tema.harita_rengi(true), Tema.harita_rengi(false)], [Tema.can_rengi(1.0), Tema.can_rengi(0.0)]]:
			if p == 1:
				denetle(absf(c[0].b - c[1].b) > 0.35, "kırmızı-yeşil körlüğünde mavi farkı")
			elif p == 2:
				denetle(absf(c[0].r - c[1].r) > 0.3 and absf(c[0].g - c[1].g) > 0.2, "mavi-sarı körlüğünde kırmızı-yeşil farkı")
	Ayarlar.ata("renk_paleti", 0)
	# Blok kilidi
	var g := Dokunmatik.new()
	add_child(g)
	for kilit in [false, true]:
		Ayarlar.blok_kilit = kilit
		var durum := []
		for bas in [true, false, true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 1
			e.position = g.blok_alani().get_center()
			e.pressed = bas
			g._dokunus(e)
			durum.append(g.blok_tutuluyor)
		denetle(durum == ([true, true, true, false] if kilit else [true, false, true, false]), "blok kilidi %s: %s" % [kilit, durum])
	Ayarlar.blok_kilit = true
	g.blok_birak()
	for adim in [Vector2.ZERO, Vector2(80, 0)]:  # ikinci basışta kaydırmak yönü değiştirir, gardı indirmez
		var e := InputEventScreenTouch.new()
		e.index = 1
		e.position = g.blok_alani().get_center()
		e.pressed = true
		g._dokunus(e)
		var s := InputEventScreenDrag.new()
		s.index = 1
		s.position = e.position + adim
		g._surukleme(s)
		e.pressed = false
		g._dokunus(e)
	denetle(g.blok_tutuluyor and g.blok_kaydirma.x > 70, "kilitliyken yön değişir")
	Ayarlar.blok_kilit = false
	g.free()
	# Rehber
	K.yuva = 902171
	K.yeni_oyun("lord", 0, false)
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	var r := Rehber.ornek
	await get_tree().process_frame
	denetle(r.mouse_filter == Control.MOUSE_FILTER_IGNORE, "rehber dokunmayı yutmaz")
	K.statu = "haydut"
	denetle(not "haydut" in Rehber.metin(5), "haydutun hedefi çete değil")
	K.statu = "vasal"
	Rehber.oldu("ordu")
	denetle(Ayarlar.rehber_adim == 0, "sıra atlanmaz")
	K.oyuncu()["konum"] += Vector2(5, 0)
	r._process(0.0)
	denetle(Ayarlar.rehber_adim == 1, "yürüyünce ilerler")
	Rehber.oldu("yerlesim")
	r._process(0.0)
	K.oyuncu()["birlik"]["piyade"] -= 2
	r._process(0.0)
	denetle(Ayarlar.rehber_adim == 2, "kayıp ilerletmez")
	K.oyuncu()["birlik"]["piyade"] += 1
	r._process(0.0)
	denetle(Ayarlar.rehber_adim == 3, "asker toplayınca ilerler")
	denetle(r.get_global_rect().position.x >= 90 and r._metin.text == Rehber.ADIMLAR[3][1], "rehber metni ve yeri")
	ui._ordu_penceresi()
	ui._pencere_kapat()
	denetle(Ayarlar.rehber_adim == 4, "ordu penceresi")
	Ayarlar.rehber_adim = 5
	K.oyuncu_yendi(K._ordu("haydut", "Çete", -1, Vector2.ZERO, {"piyade": 5}))
	denetle(Ayarlar.rehber_adim == Rehber.BITTI and not Rehber.acik(), "zaferle biter")
	Rehber.oldu("yuru")
	denetle(Ayarlar.rehber_adim == Rehber.BITTI, "bitince kıpırdamaz")
	# Eski ayar dosyası: rehber eski oyuncuya açılmaz
	var c := ConfigFile.new()
	c.set_value("ayar", "ses", 0.5)
	c.save(Ayarlar.DOSYA)
	var ay: Node = load("res://kod/ayarlar.gd").new()
	add_child(ay)
	denetle(ay.rehber_adim == 99 and ay.yazi_boyu == 1.0, "eski oyuncu")
	ay.free()
	# Büyük yazıda bütün pencereler ekranda kalır (iPhone ve 16:9, çentikli)
	var o := K.oyuncu()
	K.altin = 123456
	for boyut in [Vector2i(1600, 738), Vector2i(1600, 900)]:
		get_window().size = boyut
		await get_tree().process_frame
		for yazi in [1.0, 1.3]:
			Ayarlar.ata("yazi_boyu", yazi)
			ui._pencere_kapat()
			ui._olcu = Vector2.ONE
			ui._olcu_denetle()
			await get_tree().process_frame
			await get_tree().process_frame
			var ek := get_viewport().get_visible_rect().size
			var alt := ui._durum_panel.get_global_rect()
			denetle(alt.end.x <= ek.x + 1 and alt.end.y <= ek.y + 1, "alt çubuk %s %.1f: %s" % [boyut, yazi, alt])
			var acilan := 0
			for m in ui.get_method_list():
				if not String(m["name"]).ends_with("_penceresi") or m["args"].size() > m["default_args"].size():
					continue
				ui.call(m["name"])
				await get_tree().process_frame
				await get_tree().process_frame
				if ui._pencere != null and is_instance_valid(ui._pencere):
					acilan += 1
					var p: Control = ui._pencere.get_child(0)
					if p is CenterContainer:
						p = p.get_child(0)
					var pr := p.get_global_rect()
					denetle(pr.position.x >= -1 and pr.end.x <= ek.x + 1 and pr.position.y >= -1 and pr.end.y <= ek.y + 1, "%s %s yazı %.1f taşmaz: %s" % [m["name"], boyut, yazi, pr])
				ui._pencere_kapat()
			for y in [K.yerlesimler.filter(func(v): return v["tur"] == "sehir")[0], K.yerlesimler.filter(func(v): return v["tur"] == "koy")[0]]:
				o["konum"] = y["konum"]
				ui.yerlesim_ac(y)
				await get_tree().process_frame
				await get_tree().process_frame
				var p: Control = ui._pencere.get_child(0)
				if p is CenterContainer:
					p = p.get_child(0)
				var pr := p.get_global_rect()
				denetle(pr.position.y >= -1 and pr.end.y <= ek.y + 1 and pr.end.x <= ek.x + 1, "%s %s yazı %.1f taşmaz: %s" % [y["tur"], boyut, yazi, pr])
				ui._pencere_kapat()
			if boyut.y == 900 and yazi == 1.0:  # pencere açıkken ekran küçülür (Safari çubuğu)
				ui.yerlesim_ac(K.yerlesimler.filter(func(v): return v["tur"] == "sehir")[0])
				await get_tree().process_frame
				get_window().size = Vector2i(1600, 738)
				for i in 3:
					await get_tree().process_frame
				var kucuk: Rect2 = ui._pencere.get_child(0).get_child(0).get_global_rect()
				denetle(kucuk.position.y >= -1 and kucuk.end.y <= 739, "açık pencere küçülen ekrana sığar: %s" % kucuk)
				ui._pencere_kapat()
				get_window().size = boyut
				await get_tree().process_frame
			print("PENCERE %s %.1f · %d" % [boyut, yazi, acilan])
	GuvenliAlan.deneme = Vector3(-1, 0, 0)
	for a in eski:
		Ayarlar.set(a, eski[a])
	Ayarlar.uygula()
	Ayarlar.kaydet()
	K.kayit_sil(902171)
	print("ERİŞİM · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
