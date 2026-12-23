extends Node
## 0.93 ekran düzeni: çentik, solak, tablet, düğme boyu, sürüklenen düğmeler, mini harita.
## Yatay ve gerçek dokunuş yoluyla; Ayarlar dosyası test sonunda eski hâline döner.
var sayac := 0
var hata := 0
const EKRANLAR := {"iPhone": Vector2(1600, 739), "SE": Vector2(1600, 900), "geniş": Vector2(1710, 720), "iPad": Vector2(1600, 1200), "android tablet": Vector2(1600, 1000)}

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _dokun(g: Dokunmatik, i: int, p: Vector2, bas: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = bas
	g._dokunus(e)

func _ready() -> void:
	get_window().size = Vector2i(1600, 720)  # telefon oranı; başsız pencere kare açılır
	await get_tree().process_frame
	var eski := {}
	for a in Ayarlar.ALANLAR:
		eski[a] = Ayarlar.get(a)
	Ayarlar.dugme_yerleri = {}
	Ayarlar.kenar_payi = 0.0
	# Hiçbir ekranda, elde, boyda ve çentikte düğmeler üst üste binmez, ekrandan ve güvenli alandan taşmaz
	for ad in EKRANLAR:
		var b: Vector2 = EKRANLAR[ad]
		for pay in [Vector3.ZERO, Vector3(b.x * 0.056, 0, b.y * 0.054), Vector3(b.x * 0.07, b.y * 0.03, b.y * 0.054)]:
			GuvenliAlan.deneme = pay
			for solak in [false, true]:
				Ayarlar.solak = solak
				for boy in [0.8, 1.0, 1.2]:
					Ayarlar.dugme_boyu = boy
					for mini in 3:
						Ayarlar.mini_harita = mini
						var not_ := "%s pay %.0f solak %s boy %.1f mini %d" % [ad, pay.x, solak, boy, mini]
						var guvenli := Rect2(pay.x, pay.y, b.x - pay.x * 2.0, b.y - pay.y - pay.z)
						for id in DugmeDuzeni.ADLAR:
							if not DugmeDuzeni.gorunur(id):
								continue
							var r := DugmeDuzeni.alan(id, b)
							denetle(guvenli.encloses(r), "%s: %s taşmaz" % [not_, id])
							var o := DugmeDuzeni.binen(id, r, b)
							denetle(o == "", "%s: %s ile %s binmez" % [not_, id, o])
	# Varsayılan yerler eski sürümle aynı
	GuvenliAlan.deneme = Vector3.ZERO
	Ayarlar.solak = false
	Ayarlar.dugme_boyu = 1.0
	Ayarlar.mini_harita = 1
	var b := Vector2(1600, 720)
	var u := DugmeDuzeni.birim(b)
	denetle(is_equal_approx(u, 720 / 6.5), "telefonda birim değişmedi")
	denetle(DugmeDuzeni.alan("saldiri", b).is_equal_approx(Rect2(b.x - u * 1.95, b.y - u * 1.95, u * 1.6, u * 1.6)), "saldırı eski yerinde")
	denetle(DugmeDuzeni.alan("komut", b).is_equal_approx(Rect2(u * 0.3, u * 1.05, u * 1.75, u * 0.58)), "komutlar eski yerinde")
	denetle(DugmeDuzeni.alan("binek", b).is_equal_approx(Rect2(b.x - u * 1.1, u * 2.395, u * 0.8, u * 0.605)), "binek eski yerinde")
	denetle(DugmeDuzeni.birim(Vector2(1600, 1200)) < 1200 / 6.5 * 0.7, "tablette düğme küçülür")
	# Solak: tam ayna
	var sag := DugmeDuzeni.alan("saldiri", b)
	Ayarlar.solak = true
	denetle(DugmeDuzeni.alan("saldiri", b).is_equal_approx(DugmeDuzeni.ayna(sag, b)), "solakta saldırı solda")
	# Dokunma: joystick karşı yarıda, saldırı düğmesi yerinde çalışır
	var g := Dokunmatik.new()
	add_child(g)
	var ek := get_viewport().get_visible_rect().size
	print("EKRAN ", ek)
	_dokun(g, 0, Vector2(ek.x * 0.8, ek.y * 0.75), true)
	denetle(g.joy_aktif, "solakta joystick sağda")
	_dokun(g, 1, g.saldiri_alani().get_center(), true)
	denetle(g.saldiri_tutuluyor and g.saldiri_alani().get_center().x < ek.x * 0.3, "solakta saldırı solda basılır")
	_dokun(g, 0, Vector2.ZERO, false)
	_dokun(g, 1, Vector2.ZERO, false)
	_dokun(g, 2, Vector2(ek.x * 0.45, ek.y * 0.5), true)
	denetle(not g.joy_aktif, "ortadan bakılır")
	_dokun(g, 2, Vector2.ZERO, false)
	# Komut paneli solakta ekranda kalır, düğme sırası aynıdır
	for pay in [Vector3.ZERO, Vector3(ek.x * 0.06, 0, 0)]:
		GuvenliAlan.deneme = pay
		var p := g.komut_paneli()
		denetle(p.position.x > ek.x * 0.5 and p.end.x <= ek.x - pay.x, "panel sağda ve ekranda")
		for r in [g.grup_alani(0), g.grup_alani(3), g.emir_alani(3), g.taktik_alani(2), g.duzen_alani(), g.nara_alani(), g.emir_sayfa_alani()]:
			denetle(p.encloses(r), "panel düğmeleri panelin içinde")
		denetle(g.grup_alani(0).position.x < g.grup_alani(3).position.x, "grup sırası bozulmaz")
	GuvenliAlan.deneme = Vector3.ZERO
	# Sürükleyerek yerleştirme
	for solak in [false, true]:
		Ayarlar.solak = solak
		Ayarlar.dugme_yerleri = {}
		var y := DugmeYerlesimi.new()
		add_child(y)
		var ilk := DugmeDuzeni.alan("tekme", ek)
		var hedef := Vector2(ek.x * 0.5, ek.y * 0.8)
		y.tut(ilk.get_center())
		y.surukle(hedef)
		y.birak()
		denetle(DugmeDuzeni.alan("tekme", ek).get_center().distance_to(hedef) < 1.0, "tekme bırakılan yerde")
		_dokun(g, 3, hedef, true)
		denetle(g.tekme_basildi, "yeni yerinde basılır")
		_dokun(g, 3, hedef, false)
		g.kare_sonu()
		y.tut(DugmeDuzeni.alan("blok", ek).get_center())
		y.surukle(DugmeDuzeni.alan("saldiri", ek).get_center())
		y.birak()
		denetle(not Ayarlar.dugme_yerleri.has("blok"), "dolu yere bırakılamaz")
		y.tut(DugmeDuzeni.alan("ayar", ek).get_center())
		y.surukle(Vector2(-500, ek.y * 3))
		y.birak()
		denetle(Rect2(Vector2.ZERO, ek).encloses(DugmeDuzeni.alan("ayar", ek)), "düğme ekran dışına çıkamaz")
		Ayarlar.solak = not solak
		denetle(absf(DugmeDuzeni.alan("tekme", ek).get_center().x - (ek.x - hedef.x)) < 1.0, "el değişince yerler aynalanır")
		Ayarlar.solak = solak
		# Kayıt ve yükleme
		Ayarlar.kaydet()
		var c := ConfigFile.new()
		c.load(Ayarlar.DOSYA)
		denetle(c.get_value("ayar", "dugme_yerleri", {}) == Ayarlar.dugme_yerleri and c.get_value("ayar", "solak") == solak, "düzen ayarlara yazılır")
		y.sifirla()
		denetle(Ayarlar.dugme_yerleri.is_empty(), "baştaki yerler")
		y.free()
	Ayarlar.solak = false
	# Boy büyüyünce binen düzen onarılır
	Ayarlar.dugme_yerleri = {"blok": Vector2(0.4, 0)}
	denetle(DugmeDuzeni.onar(ek) and Ayarlar.dugme_yerleri.is_empty(), "binen yerleşim sıfırlanır")
	denetle(not DugmeDuzeni.onar(ek), "sağlam yerleşime dokunulmaz")
	# Bozuk ayar dosyası
	Ayarlar.dugme_yerleri = {"blok": "x", "tekme": Vector2(NAN, 0), "can": Vector2(1, 1)}
	Ayarlar.dugme_boyu = 9.0
	Ayarlar.mini_harita = -4
	Ayarlar.kenar_payi = INF
	Ayarlar._duzen_onar()
	denetle(Ayarlar.dugme_yerleri.keys() == ["can"] and Ayarlar.dugme_boyu == 1.2 and Ayarlar.mini_harita == 0 and Ayarlar.kenar_payi == 0.0, "bozuk ayar düzelir")
	denetle(GuvenliAlan.sinirla(Vector4(NAN, 0, 0, 0)) == Vector3.ZERO and GuvenliAlan.sinirla(Vector4(0.9, 0, 0.02, 0)).x < 0.101, "bozuk çentik bilgisi")
	Ayarlar.dugme_yerleri = {}
	Ayarlar.dugme_boyu = 1.0
	Ayarlar.mini_harita = 1
	# Harita arayüzü çentiğin dışında başlar
	Kampanya.yuva = 902171
	Kampanya.yeni_oyun("lord", 0, false)
	GuvenliAlan.deneme = Vector3(90, 0, 40)
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(ui._ust.position.x >= 90, "üst yazı çentiğin dışında")
	for d in ui._durum_panel.find_children("*", "Button", true, false):
		var r: Rect2 = d.get_global_rect()
		denetle(r.position.x >= 89 and r.end.x <= ek.x - 89 and r.end.y <= ek.y - 39, "alt çubuk düğmesi güvenli alanda: %s" % r)
	denetle(ui._harita_kontrol.get_global_rect().end.x <= ek.x - 89, "yakınlaştırma çentiğin dışında")
	GuvenliAlan.deneme = Vector3(-1, 0, 0)
	for a in eski:
		Ayarlar.set(a, eski[a])
	Ayarlar.kaydet()
	print("DÜZEN · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
