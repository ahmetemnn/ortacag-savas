extends Node
## 0.96 İngilizce arayüz: motor birim denetimleri, bütün pencerelerin taranması, taşma ve eksik metin.
## -- dok: eksik metinleri yazar.
var K := Kampanya
var sayac := 0
var hata := 0
var _eksik := {}
var _toplam := {}

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _bekle(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

## Görünen her yazıyı motora sorar; İngilizcede Türkçe harf ya da çevrilmemiş parça kalanları toplar.
func _tara(kok: Node, yer: String) -> void:
	var c := Ceviri._tek
	for n in kok.find_children("*", "", true, false):
		if n is CanvasItem and not n.is_visible_in_tree():
			continue
		var m: Array = []
		if n is Label or n is Button:
			m = [n.text]
			if n.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED:
				continue
		if n is OptionButton:
			for i in n.item_count:
				m.append(n.get_item_text(i))
		for x: String in m:
			if x == "":
				continue
			_toplam[x] = true
			c.eksikler.clear()
			c._bellek.erase(x)
			c.cevir(x)
			for e in c.eksikler:
				if not _ozel_ad(e):
					_eksik[e] = "%s ← %s" % [yer, x.left(90).replace("\n", "⏎")]

var _adlar := {}
func _ozel_ad(e: String) -> bool:
	if _adlar.is_empty():
		for y in K.yerlesimler:
			_adlar[y["ad"]] = true
		for k in K.KRALLIKLAR.size():
			_adlar[K.kr(k)["ad"]] = true
		for o in K.ordular:
			_adlar[o["ad"]] = true
	if _adlar.has(e):
		return true
	if c_ad.search(e) != null:
		if "dok" in OS.get_cmdline_user_args() and e.unicode_at(0) > 64:
			print("AD\t", e)
		return true
	return false

var c_ad := RegEx.create_from_string("^[\\d\\s%+x×.,:→-]*(kg|m|cm|km/sa|fps|FPS)?$|^(tier|Durability|Turn|Light|Take|Write|Language|Normal|Ultra|Banker)\\b|^[IV]+$|^\\p{Lu}\\p{Ll}+( \\p{Lu}\\p{Ll}+)?$")

func _motor() -> void:
	var c := Ceviri.new()
	c.kur([["Kale", "Castle", ""], ["{1} — Pazar", "{1} — Market", "s"], ["{1} gün kaldı", "{1} days left", "d"], ["Demir", "Iron", ""],
		["Gün {1}: {2} seni yendi.", "Day {1}: {2} beat you.", "ds"], ["{1}, {2} şehrinde", "In {2}: {1}", "ss"], ["Kral Edric", "King Edric", ""],
		["Kayıt yok.", "No save.", ""], ["asker", "troops", ""], [" haydut kampı", " bandit camp", ""], ["{1} asker", "{1} troops", "d"], ["%{1} daha", "{1}% more", "d"], [", tekel kurdun", ", you hold a monopoly", ""]])
	for x in [["Kale", "Castle"], ["Aldrenhal — Pazar", "Aldrenhal — Market"], ["12 gün kaldı", "12 days left"], ["Gün 5: Kral Edric seni yendi.", "Day 5: King Edric beat you."],
			["Demir, Aldrenhal şehrinde", "In Aldrenhal: Iron"], ["Kale\n12 gün kaldı", "Castle\n12 days left"], ["Demir\nAldrenhal — Pazar", "Iron\nAldrenhal — Market"], ["1 gün kaldı", "1 day left"], ["21 gün kaldı", "21 days left"], ["Kale  ·  30 asker", "Castle  ·  30 troops"], ["KALE", "CASTLE"], ["demir", "iron"],
			["  Kale ", "  Castle "], ["Kale: Demir", "Castle: Iron"], ["%15 daha", "15% more"], ["Kral Edric'in", "King Edric"], ["12 gün kaldı, tekel kurdun", "12 days left, you hold a monopoly"],
			["123", "123"], ["%100", "100%"], ["Sazlı Geçit haydut kampı", "Sazlı Geçit bandit camp"], ["12 gün kaldı   30 asker", "12 days left   30 troops"], ["", ""], ["{1}", "{1}"], ["Bilinmeyen söz", "Bilinmeyen söz"], ["Kayıt yok. 3 gün kaldı", "No save. 3 days left"]]:
		denetle(c.cevir(x[0]) == x[1], "motor: %s → %s" % [x[0], c.cevir(x[0])])

## Bütün yer tutuculu kalıplar: örnek değerle doldurulan kaynak, beklenen İngilizceyi verir.
func _kaliplar() -> void:
	var v: Array = JSON.parse_string(FileAccess.get_file_as_string(Ceviri.DOSYA))
	var c := Ceviri.new()
	c.kur(v)
	var ad := ["Zorvek", "Qualdar", "Wixom", "Xandra", "Quorin", "Zephyx", "Wexley", "Xorath", "Quenby"]
	var kotu := 0
	var n := 0
	for x in v:
		if x[2] == "":
			continue
		n += 1
		var a: String = x[0]
		var b: String = x[1]
		for i in x[2].length():
			var d: String = ad[i % 9] if x[2][i] == "s" else str(20 + i * 7)
			a = a.replace("{%d}" % (i + 1), d)
			b = b.replace("{%d}" % (i + 1), d)
		var s := c.cevir(a)
		if s.strip_edges() != Ceviri._yuzde(b).strip_edges():
			kotu += 1
			if "dok" in OS.get_cmdline_user_args() or kotu < 6:
				print("KALIP\t", JSON.stringify(a), "\t", JSON.stringify(s), "\tbeklenen\t", JSON.stringify(b))
	print("KALIPLAR %d · uyuşmayan %d" % [n, kotu])
	denetle(kotu <= n / 100, "kalıplar doğru dolar (%d uyuşmadı)" % kotu)

func _ready() -> void:
	get_window().size = Vector2i(1600, 738)
	await _bekle()
	var eski: String = Ayarlar.dil
	_motor()
	_kaliplar()
	denetle(Ayarlar.dil == "tr" and tr("Pazar") == "Pazar", "başta Türkçe")
	Ayarlar.ata("dil", "en")
	denetle(Ceviri.ingilizce(), "İngilizceye geçer")
	# Hız: yükleme ve önbellekte olmayan yeni metin (sunucu; telefonda birkaç kat sürer)
	var t0 := Time.get_ticks_usec()
	Ceviri.new()._yukle()
	var yuk := (Time.get_ticks_usec() - t0) / 1000.0
	Ceviri._tek.cevir("Gün 1: Lord Aldwyn, Çöl akıncıları ordusunu yendi.")
	t0 = Time.get_ticks_usec()
	for i in 200:
		Ceviri._tek.cevir("Gün %d: Lord Aldwyn, Çöl akıncıları ordusunu yendi." % (i + 100))
	var tek := (Time.get_ticks_usec() - t0) / 200000.0
	print("HIZ yükleme %.0f ms · yeni metin %.2f ms" % [yuk, tek])
	denetle(yuk < 1500.0 and tek < 4.0, "çeviri hızı")
	K.yuva = 902182
	K.yeni_oyun("lord", 0, false)
	K.altin = 50000
	# İncelemede yarı Türkçe ya da bozuk çıkan gerçek metinler
	var lord: String = K.ordular.filter(func(o): return o["tur"] == "lord" and " " in o["ad"])[0]["ad"]
	var yerler: Array = K.yerlesimler.filter(func(v): return " " in v["ad"])
	var yer: String = yerler[0]["ad"]
	for x in [["BÜYÜK ŞAMPİYON!\n%s turnuvasını kazandın.\nÖdül: 2000 altın · +40 ün" % yer, "GRAND CHAMPION!\nYou won the %s tournament.\nPrize: 2000 gold · +40 renown" % yer],
			["Gün 4: %s'in %s kuşatması başarısız oldu." % [lord, yer], "Day 4: %s failed in the siege of %s." % [Ceviri.y(lord), yer]],
			["» +1500 altın şimdi · Görev: 40 günde 2000 altın öde", "» +1500 gold now · Quest: repay 2000 gold in 40 days"],
			["[color=#94c270]Tek elli 10 (+10)[/color] · İki elli 5", "[color=#94c270]One-handed 10 (+10)[/color] · Two-handed 5"],
			["+%10 sur savunması", "+10% wall defense"], ["Zırh 15,6", "Armor 15.6"], ["Aldrenor ile Karvhal", "Aldrenor and Karvhal"]]:
		denetle(Ceviri.y(x[0]) == x[1], "%s → %s" % [x[0], Ceviri.y(x[0])])
	var teklif := Ceviri.y("%s elçisi: \"Sınırımızda ikimizin de işi çok. 20 gün birbirimize kılıç çekmeyelim.\"" % "Aldrenor")
	denetle(teklif.begins_with("Envoy of Aldrenor: \"") and not "kılıç" in teklif and teklif.ends_with("\""), "elçi teklifi: %s" % teklif)
	for h in ["Gün 47: Marcellia sarayında düğün var, gümüş aranıyor."]:
		denetle(Ceviri.y(h).begins_with("Day 47: "), "tarih başta: %s" % Ceviri.y(h))
	var ad_ := K.oyuncu_adi
	K.oyuncu_adi = "Demir"
	Ceviri._tek._ad_an = -100000
	denetle(Ceviri.y("Gün 3: Demir sana yemin etti.").contains("Demir") and Ceviri.y("Demir klanı") == "Demir clan", "oyuncunun adı çevrilmez: %s" % Ceviri.y("Demir klanı"))
	K.oyuncu_adi = ad_
	Ceviri._tek._ad_an = -100000
	Ceviri._tek.denetim = true
	var ui := HaritaArayuz.new()
	add_child(ui)
	await _bekle(3)
	ui._process(0.1)
	_tara(ui, "harita")
	ui.set_process(false)
	var ek := get_viewport().get_visible_rect().size
	for m in ui.get_method_list():
		if not String(m["name"]).ends_with("_penceresi") or m["args"].size() > m["default_args"].size():
			continue
		ui.call(m["name"])
		await _bekle()
		if ui._pencere != null and is_instance_valid(ui._pencere):
			_tara(ui._pencere, m["name"])
			_sigar(ui, String(m["name"]), ek)
		ui._pencere_kapat()
	for a in [["Ansiklopedi", func(): Ansiklopedi.ac(ui)], ["Klan", func(): Klan.ac(ui)]]:
		a[1].call()
		await _bekle()
		_tara(ui._pencere, a[0])
		_sigar(ui, a[0], ek)
		ui._pencere_kapat()
	for tur in ["sehir", "kale", "koy"]:
		for y in K.yerlesimler.filter(func(v): return v["tur"] == tur).slice(0, 2):
			K.oyuncu()["konum"] = y["konum"]
			ui.yerlesim_ac(y)
			await _bekle()
			_tara(ui._pencere, tur)
			_sigar(ui, tur, ek)
			# Yerleşimin bütün düğmeleri bir kez açılır
			var dugmeler: Array = ui._pencere.find_children("*", "Button", true, false).filter(func(b): return not b.disabled)
			for i in dugmeler.size():
				ui.yerlesim_ac(y)
				await _bekle(1)
				var b: Array = ui._pencere.find_children("*", "Button", true, false).filter(func(q): return not q.disabled)
				if i >= b.size() or "dolaş" in b[i].text:
					continue
				var ad: String = b[i].text
				b[i].pressed.emit()
				await _bekle()
				if ui._pencere != null and is_instance_valid(ui._pencere):
					_tara(ui._pencere, tur + "/" + ad)
					_sigar(ui, tur + "/" + ad, ek)
				if AyarMenusu.acik:
					break
	ui.free()
	AyarMenusu.ac(self)
	await _bekle()
	_tara(self, "ayarlar")
	for n in find_children("*", "AyarMenusu", true, false):
		n._kapat()
	await _bekle()
	if "dok" in OS.get_cmdline_user_args():
		for e in _eksik:
			print("EKSİK\t", JSON.stringify(e), "\t", _eksik[e])
	if "dok" in OS.get_cmdline_user_args():
		for x in _toplam:
			if not Ceviri._tek._tam.has(x) and Ceviri.y(x) != x:
				print("ÇİFT\t", JSON.stringify(x), "\t", JSON.stringify(Ceviri.y(x)))
	var oran := 1.0 - float(_eksik.size()) / maxf(1.0, _toplam.size())
	print("KAPSAM %d metin · eksik parça %d · %%%.1f" % [_toplam.size(), _eksik.size(), oran * 100.0])
	denetle(oran > 0.97, "çeviri kapsamı %%%.1f" % (oran * 100.0))
	Ayarlar.ata("dil", "tr")
	denetle(not Ceviri.ingilizce() and tr("Pazar") == "Pazar" and TranslationServer.get_locale() == "tr", "Türkçeye döner")
	Ayarlar.ata("dil", eski)
	K.kayit_sil(902182)
	print("ÇEVİRİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _sigar(ui: HaritaArayuz, ad: String, ek: Vector2) -> void:
	var p: Control = ui._pencere.get_child(0)
	if p is CenterContainer:
		p = p.get_child(0)
	var r := p.get_global_rect()
	denetle(r.position.x >= -1 and r.position.y >= -1 and r.end.x <= ek.x + 1 and r.end.y <= ek.y + 1, "%s taşmaz: %s" % [ad, r])
