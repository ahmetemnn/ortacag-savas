extends Node3D
## Oyunun giriş noktası: dünyayı, girdiyi, savaşı ve arayüzü kurar.
## Otomatik test: `godot -- --otomatik=klasor` ile çalıştırılırsa oyuncu kendi kendine
## dövüşür ve belirli anlarda ekran görüntüsü kaydedilir.

const SURUM := "0.17.6"
var _otomatik := ""
var _t_islem := 0.0
var _t_fizik := 0.0
var _t_kare := 0
var _t_en := 0.0
var _sure := 0.0
var _cekim := 0
var _sonraki_saldiri := 1.0
var _tutma := 0.0
var _savas: Savas
var _giris: Control
var _giris_kamera: Camera3D
const CEKIM_ANLARI := [2.0, 5.0, 7.0, 9.0, 12.0, 16.0, 24.0, 32.0, 40.0]

var _olcum := false
var _olcum_kare := 0
var _olcum_toplam := 0.0
var _olcum_n := 0
var _olcum_bas := 0

func _ready() -> void:
	_olcum = OS.get_cmdline_user_args().has("--olcum")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vitrin="):
			var v = load("res://kod/oyun/vitrin.gd").new()
			add_child(v)
			v.kur(a.get_slice("=", 1))
			return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--otomatik="):
			_otomatik = a.get_slice("=", 1)
	if _otomatik != "":
		DirAccess.make_dir_recursive_absolute(_otomatik)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ayar="):
			var kv := arg.substr(7).split(":")
			Ayarlar.set(kv[0], str_to_var(kv[1]))

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kampanya_savasi="):
			# Test: kampanyadan gelmiş gibi bir haydut savaşı
			Kampanya.yeni_oyun("lord", 3)
			var d: Dictionary = Kampanya.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 7)[0]
			var kur: Dictionary = Kampanya.savas_kurulumu(d)
			kur["biyom"] = arg.get_slice("=", 1)
			Kampanya.bekleyen_savas = {"dusman_id": d["id"], "kurulum": kur}
		if arg.begins_with("--turnuva_savasi"):
			Kampanya.yeni_oyun("lord", 3)
			var ty: Dictionary = Kampanya.yerlesimler.filter(func(x): return x["tur"] == "sehir")[0]
			Kampanya.altin = 5000
			Kampanya.turnuva_basla(ty, 0)
			Kampanya.bekleyen_savas = {"turnuva": true, "kurulum": Kampanya.turnuva_kurulumu()}
		if arg.begins_with("--kusatma_savasi="):
			Kampanya.yeni_oyun("lord", 3)
			var y: Dictionary = Kampanya.yerlesimler.filter(func(x): return x["krallik"] == 7 and x["tur"] == "sehir")[0]
			var kur: Dictionary = Kampanya.kusatma_kurulumu(y)
			kur["biyom"] = arg.get_slice("=", 1)
			Kampanya.bekleyen_savas = {"yerlesim": y["ad"], "kurulum": kur}
	var kampanya_savasi: bool = not Kampanya.bekleyen_savas.is_empty()
	Dunya.biyom = Kampanya.bekleyen_savas["kurulum"]["biyom"] if kampanya_savasi else "ova"
	Dunya.kusatma = Kampanya.bekleyen_savas["kurulum"].get("sur_turu", "") if kampanya_savasi else ""
	Dunya.arena = kampanya_savasi and Kampanya.bekleyen_savas["kurulum"].get("turnuva", false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--biyom="):
			Dunya.biyom = arg.substr(8)
	var dunya := Dunya.new()
	add_child(dunya)
	dunya.kur(7)

	var girdi := Dokunmatik.new()
	girdi.disaridan_surulur = _otomatik != ""
	if OS.get_cmdline_user_args().has("--dokunmatik"):
		girdi.set("_dokunma_var", true)
	add_child(girdi)
	_savas = Savas.new()
	if kampanya_savasi:
		_savas.kurulum = Kampanya.bekleyen_savas["kurulum"]
	add_child(_savas)
	var katman := CanvasLayer.new()
	add_child(katman)
	katman.add_child(Hud.new())
	if (OS.has_feature("web") or OS.get_cmdline_user_args().has("--giris")) and _otomatik == "" and not kampanya_savasi:
		# Tarayıcılar dokunuş olmadan ses açmaz: ilk dokunuşla başla.
		_giris_ekrani(katman)
	else:
		_savas.baslat()
	if _otomatik != "" and OS.get_cmdline_user_args().has("--menu"):
		_menu_testi(katman)
	if _otomatik != "":
		# Test sürücüsü tek başına dalıyor; çekimler bitene kadar ölmesin.
		Savas.ornek.oyuncu.savasci.azami_can = 5000.0
		Savas.ornek.oyuncu.savasci.can = 5000.0

func _giris_ekrani(katman: CanvasLayer) -> void:
	_giris_kamera = Camera3D.new()
	add_child(_giris_kamera)
	_giris_kamera.position = Vector3(7, 6.5, 25)
	_giris_kamera.look_at(Vector3(0, 1, 0))
	_giris_kamera.current = true
	_isit()
	_giris = Control.new()
	_giris.set_anchors_preset(Control.PRESET_FULL_RECT)
	_giris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_giris.theme = Tema.olustur(get_viewport().get_visible_rect().size.y / 10.0)
	katman.add_child(_giris)
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.45)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_giris.add_child(perde)
	var yuk := get_viewport().get_visible_rect().size.y
	for satir in [["ORTAÇAĞ SAVAŞ", 0.12, -0.2], ["Sürüm " + SURUM, 0.03, 0.42]]:
		var l := Label.new()
		l.text = satir[0]
		l.add_theme_font_size_override("font_size", int(yuk * satir[1]))
		l.add_theme_font_override("font", Tema.baslik_fontu())
		l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", int(yuk * 0.012))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.position.y = yuk * satir[2]
		_giris.add_child(l)
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", int(yuk * 0.03))
	kutu.set_anchors_preset(Control.PRESET_CENTER)
	kutu.custom_minimum_size = Vector2(yuk * 0.75, 0)
	kutu.position = Vector2(-yuk * 0.375, yuk * 0.02)
	_giris.add_child(kutu)
	var dugmeler := [["Kampanya", _kampanyaya_gec]]
	if Kampanya.kayit_var():
		dugmeler = [["Kampanyaya devam et", _kampanyaya_gec], ["Yeni kampanya", func():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Kampanya.KAYIT))
			Kampanya.aktif = false
			_kampanyaya_gec()]]
	dugmeler.append(["Hızlı savaş", _hizli_savas])
	for d in dugmeler:
		var b := Button.new()
		b.text = d[0]
		b.add_theme_font_size_override("font_size", int(yuk * 0.05))
		b.custom_minimum_size = Vector2(0, yuk * 0.1)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(d[1])
		kutu.add_child(b)

func _kampanyaya_gec() -> void:
	get_tree().change_scene_to_file("res://sahneler/harita.tscn")

func _hizli_savas() -> void:
	if _giris != null:
		_giris.queue_free()
		_giris = null
		if _isitma != null:
			_isitma.queue_free()
		_giris_kamera.queue_free()
		_savas.baslat()

func _process(delta: float) -> void:
	if _olcum:
		_olcum_kare += 1
		if _olcum_kare > 120 and Savas.ornek.savasiyor():
			if _olcum_n == 0:
				_olcum_bas = Time.get_ticks_usec()
			_olcum_n += 1
			_olcum_toplam = (Time.get_ticks_usec() - _olcum_bas) / 1000000.0
		if _olcum_n >= 400 or _olcum_kare > 3000:
			print("OLCUM savasci=", Savasci.hepsi.size(), " canli=", Savas.ornek.muttefik_canli + Savas.ornek.dusman_canli, " ms/kare=", snappedf(_olcum_toplam / maxf(1, _olcum_n) * 1000.0, 0.01))
			get_tree().quit()
		return
	if _otomatik == "":
		return
	_sure += delta
	var ti := Performance.get_monitor(Performance.TIME_PROCESS)
	if ti < 5.0:  # çekim karesini sayma
		_t_islem += ti; _t_fizik += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); _t_kare += 1
		_t_en = maxf(_t_en, ti)
	_otomatik_oyna(delta)
	if _cekim < CEKIM_ANLARI.size() and _sure >= CEKIM_ANLARI[_cekim]:
		_cekim += 1
		if _cekim == 2 and not OS.get_cmdline_user_args().has("--yay"):
			Dokunmatik.ornek.kamera_degisti = true  # 3. şahsa geç
		if _cekim == 1 and OS.get_cmdline_user_args().has("--genel_kamera"):
			# Ordunun arkasından, yukarıdan genel bakış (saflar ve emirler için)
			var gk := Camera3D.new()
			add_child(gk)
			gk.position = Vector3(10, 15, 36)
			gk.look_at(Vector3(0, 0, -2))
			gk.fov = 62
			gk.current = true
		for arg in OS.get_cmdline_user_args():
			if _cekim == 1 and arg.begins_with("--kamera="):
				var v := arg.substr(9).split_floats(",")
				var kk := Camera3D.new()
				add_child(kk)
				kk.position = Vector3(v[0], v[1], v[2])
				kk.look_at(Vector3(v[3], v[4], v[5]))
				kk.fov = 55
				kk.current = true
		if _cekim == 3 and OS.get_cmdline_user_args().has("--okcu_kamerasi"):
			# Müttefik okçu hattının yanından, düşmana doğru bakan sabit kamera
			var k := Camera3D.new()
			add_child(k)
			k.position = Vector3(9, 2.2, 23)
			k.look_at(Vector3(-2, 2.5, 0))
			k.fov = 60
			k.current = true
		if OS.get_cmdline_user_args().has("--yakin"):
			# Bir düşman piyadenin önüne yakın kamera (kalkan, kılıç ve yürüyüş pozu için)
			var adaylar := Savasci.hepsi.filter(func(x): return x.takim == 1 and x.canli() and x.govde is Asker)
			if not adaylar.is_empty():
				var hs: Savasci = adaylar[_cekim % adaylar.size()]
				var yk2 := Camera3D.new()
				add_child(yk2)
				var gv: Node3D = hs.govde
				var on := -gv.global_transform.basis.z
				var yan2 := gv.global_transform.basis.x
				yk2.global_position = gv.global_position + on * 2.4 + yan2 * (1.2 if _cekim % 2 == 0 else -1.2) + Vector3(0, 1.3, 0)
				yk2.look_at(gv.global_position + Vector3(0, 1.0, 0))
				yk2.fov = 45
				yk2.current = true
				print("  yakin: ", hs.tur_adi, " durum=", hs.durum, " anim=", gv.gorsel._anim)
		if OS.get_cmdline_user_args().has("--yan_kamera"):
			# Oyuncunun yanından, yer hizasından bakan kamera (at adımı, zemine basma)
			var o: Oyuncu = Savas.ornek.oyuncu
			var yk := Camera3D.new()
			add_child(yk)
			var yan := o.global_transform.basis.x if not o.atta else Vector3(cos(o.at_yon), 0, -sin(o.at_yon))
			yk.global_position = o.global_position + yan * 6.0 + Vector3(0, 1.2, 0)
			yk.look_at(o.global_position + Vector3(0, 1.0, 0))
			yk.fov = 50
			yk.current = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_otomatik, _cekim])
		print("  ort islem_ms=", snappedf(_t_islem / maxf(1, _t_kare) * 1000.0, 0.1), " fizik_ms=", snappedf(_t_fizik / maxf(1, _t_kare) * 1000.0, 0.1), " en_kotu=", snappedf(_t_en * 1000.0, 0.1))
		_t_islem = 0.0; _t_fizik = 0.0; _t_kare = 0; _t_en = 0.0
		print("  fps=", Engine.get_frames_per_second(), " perf: cizim=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " nesne=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		if Dunya.kusatma != "":
			var tr := [0, 0, 0]
			for x in Savasci.hepsi:
				if x.takim == 0 and x.canli(): tr[Dunya.taraf(x.govde.global_position)] += 1
			print("  kusatma: kapi=", Dunya.kapi_can, " koc_z=", Dunya.koc.position.z if Dunya.koc else 0.0, " muttefik taraf(on/sur/ic)=", tr)
		print("oyuncu isabet=", Savas.ornek.oyuncu.isabet_sayisi, " ok=", Savas.ornek.oyuncu.ok_sayisi)
		print("cekim ", _cekim, " t=", snappedf(_sure, 0.1), " muttefik=", Savas.ornek.muttefik_canli, " dusman=", Savas.ornek.dusman_canli, " kacan(m/d)=", Savas.ornek.muttefik_kacan, "/", Savas.ornek.dusman_kacan,
			" kaciyor=", Savasci.hepsi.filter(func(x): return x.kaciyor and x.canli()).size(), " duyuru=", Savas.ornek.duyuru, " bitti=", Savas.ornek.bitti(), " zafer_anim=", get_tree().root.find_children("*", "AskerGorsel", true, false).filter(func(x): return x.get("_anim").ends_with("zafer")).size())
		if _cekim == CEKIM_ANLARI.size() or (_cekim == 6 and OS.get_cmdline_user_args().has("--kisa")):
			get_tree().quit()

## Test için basit oyuncu taklidi: en yakın düşmana yürü ve saldır.
var _emir_verildi := false
var _duzen_verildi := false

func _otomatik_oyna(delta: float) -> void:
	var g := Dokunmatik.ornek
	if OS.get_cmdline_user_args().has("--nara") and _sure > 10.0 and _sure < 10.3:
		g.nara_istendi = true
	if OS.get_cmdline_user_args().has("--devral"):
		var oy: Oyuncu = Savas.ornek.oyuncu
		if _sure > 8.0 and _sure < 8.5 and oy.savasci.canli():
			oy.savasci.darbe_al(null, 99999.0)
		if _sure > 11.5 and not oy.savasci.canli():
			g.devral_istendi = true
	if OS.get_cmdline_user_args().has("--duzen") and not _duzen_verildi and _sure > 2.5:
		_duzen_verildi = true
		Savas.ornek.grup_sec(1)
		Savas.ornek.duzen_degistir()  # piyade: kalkan duvarı
		Savas.ornek.grup_sec(2)
		Savas.ornek.emir_ver(Birlik.Emir.ILERLE)
	if not _emir_verildi and _sure > 9.0:
		_emir_verildi = true
		g.emir_secimi = Birlik.Emir.SALDIR
	if OS.get_cmdline_user_args().has("--komut"):
		# Gerçek dokunuşla dene: 3. sn Komutlar'a bas (panel açılır), 6. sn Okçu grubunu seç,
		# 8. sn "İlerle"ye bas (emir verilir, panel kapanır).
		for adim in [[3.0, "k1", g.komut_alani()], [6.0, "k2", g.grup_alani(2)], [8.0, "k3", g.emir_alani(1)]]:
			if _sure > adim[0] and not has_meta(adim[1]):
				set_meta(adim[1], true)
				for basili in [true, false]:
					var ev := InputEventScreenTouch.new()
					ev.index = 5
					ev.position = get_viewport().get_final_transform() * (adim[2] as Rect2).get_center()
					ev.pressed = basili
					Input.parse_input_event(ev)
				print("komut ", adim[1], " acik=", g.komut_acik, " grup=", Savas.ornek.secili_grup, " okcu_emri=", Savas.ornek.grup_emri(2))
		for t in [4.0, 7.0, 8.6]:
			if _sure > t and not has_meta("p%d" % int(t * 10)):
				set_meta("p%d" % int(t * 10), true)
				print("durum t=", t, " acik=", g.komut_acik, " grup=", Savas.ornek.secili_grup, " emirler=", [Savas.ornek.grup_emri(0), Savas.ornek.grup_emri(1), Savas.ornek.grup_emri(2), Savas.ornek.grup_emri(3)])
	if OS.get_cmdline_user_args().has("--at_olum"):
		# At ölüm testi: 4. sn'de bütün atlıların atı, 7. sn'de oyuncunun atı ölür.
		if _sure > 4.0 and not has_meta("at_ol"):
			set_meta("at_ol", true)
			for s in Savasci.hepsi.duplicate():
				if s.govde is Atli and s.binek_canli():
					s.binek.darbe_al(9999.0)
			print("at_olum: atlilar yaya oldu, savasci=", Savasci.hepsi.size())
		if _sure > 6.0 and not has_meta("at_kam"):
			set_meta("at_kam", true)
			# Ölen bir atın yanına yakın çekim kamerası
			for n in Savas.ornek.get_parent().find_children("*", "CharacterBody3D", true, false):
				if n is Atli and n.at.olu:
					var kk := Camera3D.new()
					add_child(kk)
					kk.global_position = n.global_position + Vector3(3.2, 1.8, 3.2)
					kk.look_at(n.global_position + Vector3.UP * 0.6)
					kk.current = true
					break
		var oy2: Oyuncu = Savas.ornek.oyuncu
		if _sure > 7.0 and oy2.atta and oy2.at.canli():
			oy2.at.darbe_al(9999.0)
			print("at_olum: oyuncunun ati oldu, atta=", oy2.atta, " can=", oy2.savasci.can)
	if OS.get_cmdline_user_args().has("--at_kos"):
		Savas.ornek.oyuncu.savasci.can = Savas.ornek.oyuncu.savasci.azami_can
		# At testi: ata bin, savaştan uzakta dörtnala koş ve dönüş yap
		var oy: Oyuncu = Savas.ornek.oyuncu
		if not oy.atta and oy.ata_yakin():
			oy.rotation.y = -PI * 0.5
			g.binek_degisti = true
		g.hareket = Vector2(0.6 * sin(_sure * 0.8) if _sure > 7.0 else 0.0, -1.0)
		return
	if OS.get_cmdline_user_args().has("--seyirci"):
		# Denge testi: oyuncu savaşa karışmaz, ordular kendi başına çarpışır
		Savas.ornek.oyuncu.global_position = Vector3(0, 0.1, 60)
		g.hareket = Vector2.ZERO
		return
	var o := Savas.ornek.oyuncu
	if o == null or not o.savasci.canli():
		return
	var en_yakin: Savasci = null
	var d := INF
	for s in Savasci.hepsi:
		if s.takim != 0 and s.canli():
			var m := o.global_position.distance_to(s.govde.global_position)
			if m < d:
				d = m
				en_yakin = s
	if en_yakin == null:
		g.hareket = Vector2.ZERO
		return
	var ara := en_yakin.govde.global_position - o.global_position
	var isaretli := (-o.global_transform.basis.z).signed_angle_to(Vector3(ara.x, 0, ara.z), Vector3.UP)
	g.bakis.x = clampf(-rad_to_deg(isaretli), -6, 6)
	g.hareket = Vector2(0, 0 if o.yay_elde else (-1 if d > 1.7 else 0))
	var at_modu := OS.get_cmdline_user_args().has("--at")
	if at_modu and not o.atta and _sure > 0.4 and o.ata_yakin():
		g.binek_degisti = true
	if o.atta:
		g.hareket = Vector2(0, -1.0 if (d > 6.0 or _sure < 14.0) else -0.6)
	if OS.get_cmdline_user_args().has("--yay") and not o.yay_elde and _sure > 0.5:
		g.silah_degisti = true
	_sonraki_saldiri -= delta
	if g.saldiri_tutuluyor:
		_tutma -= delta
		if _tutma <= 0:
			g.saldiri_tutuluyor = false
			g.saldiri_birakildi = true
	elif o.yay_elde and _sonraki_saldiri <= 0 and d < 40.0:
		g.saldiri_basildi = true
		g.saldiri_tutuluyor = true
		_tutma = 1.2
		_sonraki_saldiri = 1.7
		# yükseklik: hedefe göre hafif yukarı nişan
		g.bakis.y = 0.0
	elif _sonraki_saldiri <= 0 and d < (3.4 if o.atta else 2.4):
		if randf() < 0.25 and not o.atta:
			g.tekme_basildi = true
			_sonraki_saldiri = 1.4
			return
		var yonler := [Vector2(0, -100), Vector2(-100, 0), Vector2(100, 0), Vector2(0, 100)]
		g.saldiri_kaydirma = yonler[randi() % 4]
		g.saldiri_basildi = true
		g.saldiri_tutuluyor = true
		_tutma = 0.5
		_sonraki_saldiri = 1.6

## Test: ayarlar menüsünü açıp ekran görüntüsü al.
func _menu_testi(katman: CanvasLayer) -> void:
	await get_tree().create_timer(1.5).timeout
	AyarMenusu.ac(katman)
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/menu.png" % _otomatik)
	get_tree().quit()

## Giriş ekranında, savaşta kullanılacak her şeyden birer örnek göster: telefon
## gölgelendiricileri ilk çizimde derlediği için savaş başında takılma olmasın.
var _isitma: Node3D

func _isit() -> void:
	_isitma = Node3D.new()
	add_child(_isitma)
	var merkez := Vector3(1.5, 0, 14)
	var i := 0
	for m in [["paladin", Savas.MAVI, "kilic"], ["sovalye", Savas.KIRMIZI, "balta"], ["sovalye", Savas.KIRMIZI, "iki_elli"], ["paladin", Savas.MAVI, "mizrak"], ["okcu", Savas.KIRMIZI, "kilic"]]:
		var g := AskerGorsel.new()
		g.savasci = Savasci.new()  # ağaca eklenmez: savaşçı listesine girmesin
		_isitma.tree_exiting.connect(g.savasci.free)
		_isitma.add_child(g)
		g.kur(m[0], m[1], 0.3 if m[0] == "sovalye" else 0.15, false, m[2])
		g.position = merkez + Vector3(i * 1.3 - 2.6, 0, 0)
		g.rotation.y = 0.35
		i += 1
	var at := AtModeli.olustur(Savas.MAVI)
	_isitma.add_child(at)
	at.position = merkez + Vector3(4.5, 0, -1.5)
	at.rotation.y = 1.2
	var ok := Silahlar.ok()
	_isitma.add_child(ok)
	ok.position = merkez + Vector3(0, 1, 1)
	var eski := Efekt.kok
	Efekt.kok = _isitma
	Efekt.kan(merkez + Vector3(0, 1, 0), Vector3.FORWARD, 0.2)
	Efekt.kivilcim(merkez + Vector3(0, 1, 0), 0.2)
	Efekt.kan_golu(merkez + Vector3(-1, 0, 0.5))
	var toz := Efekt.toz_bulutu(at)
	toz.emitting = true
	Efekt.kok = eski
