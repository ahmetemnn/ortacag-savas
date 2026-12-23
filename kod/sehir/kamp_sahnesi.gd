class_name KampSahnesi
extends SehirSahnesi
## 0.84 gezilebilir ordu kampı: şehir gezisinin yürüyüş, kamera ve arayüzünü kullanır.
## Giriş: KampSahnesi.ac(ağaç). Kurallar kod/kampanya/kamp.gd içindedir.
const KampPlani := preload("res://kod/sehir/kamp_plani.gd")

static func ac(agac: SceneTree) -> String:
	var h: String = Kampanya.Kamp.engel()
	if h != "":
		return h
	Kampanya.kaydet()
	agac.change_scene_to_file("res://sahneler/kamp.tscn")
	return ""

func _uygun() -> String:
	return Kampanya.Kamp.engel()

func _ready() -> void:
	var K := Kampanya
	if not K.aktif or K.ordular.is_empty() or _uygun() != "":
		_cikiyor = true
		get_tree().change_scene_to_file.call_deferred(HARITA)
		return
	var o: Dictionary = K.oyuncu()
	y = {"ad": "Ordu kampı", "tur": "kamp", "krallik": -1, "konum": o["konum"]}
	Ayarlar.vitrin(false)
	plan = KampPlani.kur(K.toplam(o["birlik"]))
	plan["biyom"] = K.biyom(o["konum"].x, o["konum"].y)
	_ortam(o["konum"], _renkler())
	_gorsel_kur()
	_ates_kur()
	_tabelalar()
	_oyuncu_kur()
	_kisileri_kur(K.Birlikler.oyuncu_kulturu(), _renkler())
	var katman := CanvasLayer.new()
	add_child(katman)
	arayuz = SehirArayuz.new()
	arayuz.sahne = self
	arayuz.ortam = "kamp"
	katman.add_child(arayuz)
	Ses.ortam_muzik("kamp", "sakin")

func _renkler() -> Dictionary:
	return {"renk": Kampanya.renk(Kampanya.oyuncu()), "renk2": Kampanya.oyuncu_renk2}

func _gorsel_kur() -> void:
	var g := Gorsel.new()
	var r := _renkler()
	g.kur(self, plan, Kampanya.Birlikler.oyuncu_kulturu(), r["renk"], r["renk2"], 84)
	_yapi = g.kok

func _koy_yenile() -> void:
	pass

func _koy_zemini(biyom: String) -> void:
	var toprak: Color = {"col": Color(0.78, 0.66, 0.48), "volkan": Color(0.32, 0.29, 0.28), "kar": Color(0.74, 0.75, 0.79)}.get(biyom, Color(0.47, 0.41, 0.32))
	_zeminler([Rect2(-2.2, -11, 4.4, 34), Rect2(-7, -11, 14, 4), Rect2(-13, 4.4, 20, 4), Rect2(-6, -5, 12, 10), KampPlani.TALIM], 0.012, "arena_kumu", toprak, 0.3)

var _alev: MeshInstance3D
var _ates_isigi: OmniLight3D
var _t := 0.0

func _ates_kur() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	HaritaSahne.koni(st, Vector3.ZERO, 0.42, 1.25, Color(1.0, 0.5, 0.12), 7)
	HaritaSahne.koni(st, Vector3(0.18, 0, 0.1), 0.24, 0.85, Color(1.0, 0.82, 0.35), 6)
	_alev = MeshInstance3D.new()
	_alev.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_alev.material_override = m
	_alev.position = Vector3(0, 0.25, 0)
	_alev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_alev)
	_ates_isigi = OmniLight3D.new()
	_ates_isigi.light_color = Color("ffa04a")
	_ates_isigi.omni_range = 10.0
	_ates_isigi.position = Vector3(0, 1.3, 0)
	add_child(_ates_isigi)

func _process(delta: float) -> void:
	super(delta)
	if _alev == null:
		return
	_t += delta
	var gece: bool = Kampanya.Kamp.gece()
	_alev.scale = Vector3.ONE * (1.0 if gece else 0.55) * Vector3(1, 1.0 + 0.14 * sin(_t * 11.0), 1)
	_alev.rotation.y = _t * 1.7
	_ates_isigi.light_energy = (1.9 if gece else 0.5) + 0.25 * sin(_t * 9.0)

func _kisileri_kur(kultur: int, kd: Dictionary) -> void:
	if _model_onbellek.is_empty():
		_model_onbellek = [load(AskerGorsel.MODELLER["sovalye"]), load(AskerGorsel.MODELLER["paladin"])]
	var no := 0
	for x in [["kapi", Vector2(2.6, 21), Vector2(0, -1)], ["sifaci", Vector2(-11.6, -7.2), Vector2(1, 0)], ["talimci", Vector2(6.4, 0.4), Vector2(-1, 0)], ["ambarci", Vector2(-12.4, 5.6), Vector2(1, 0)], ["nobetci", Vector2(12.4, 13.8), Vector2(-1, 0)]]:
		_yerlestir(x[0], no, kultur, kd, x[1], x[2])
		no += 1
	# Yoldaşlar otağın önünde
	var yl: Array = Kampanya.yoldaslar
	for i in mini(3, yl.size()):
		var k := _yerlestir("yoldas", i, kultur, kd, Vector2([-2.4, 2.4, -4.2][i], -9.4), Vector2(0, 1))
		k.set_meta("yoldas", yl[i]["ad"])
	# Askerler: talim yapan çift, ateş başındakiler, gezenler. Ordu küçükse kamp da tenha.
	var asker: int = Kampanya.toplam(Kampanya.oyuncu()["birlik"])
	if asker >= 4:
		for i in 2:
			var k := _yerlestir("asker", 20 + i, kultur, kd, Vector2(13.0, -4.2 + i * 1.7), Vector2(0, 1 - 2 * i))
			k.ezgi = [["atak_sag", "bekle", "blok", "blok_darbe"], ["blok", "blok_darbe", "atak_tepe", "bekle"]][i]
	for i in clampi(asker / 5, 0, 3):
		var a := 0.4 + i * 1.1
		_yerlestir("asker", 30 + i, kultur, kd, Vector2(-cos(a), -sin(a)) * 3.0, Vector2(cos(a), sin(a)))
	var ag := KampPlani.yol_agi()
	for i in clampi(asker / 8, 0, 4):
		var k := _kisi("asker", 40 + i, kultur, kd)
		k.serit = Vector2(0.3, 0.9)
		k.gez(ag, i)
	for i in 2:
		_modelleri_sec()

func _yerlestir(rol: String, no: int, kultur: int, kd: Dictionary, p: Vector2, bak: Vector2) -> Node3D:
	var k := _kisi(rol, no, kultur, kd)
	k.position = Vector3(p.x, 0, p.y)
	k.bakis = atan2(-bak.x, -bak.y)
	k.rotation.y = k.bakis
	return k

func konus(k: Node3D) -> void:
	_birak()
	var K := Kampanya
	if k.rol == "yoldas":
		var ad: String = k.get_meta("yoldas")
		var x: Dictionary = K.Yoldas.bul(ad)
		if not x.is_empty():
			arayuz._pencere_ac(ad, "\"%s\"" % _yoldas_sozu(x), [["Hoşça kal", _kapat]], 11.0)
		return
	arayuz._pencere_ac(Sohbet.unvan(k.rol), "\"%s\"" % _asker_sozu(k.no), [["Hoşça kal", _kapat]], 11.0)

func _yoldas_sozu(x: Dictionary) -> String:
	var g: String = x.get("gorev", "")
	for s in Kampanya.Kamp.konsey():
		if s[0] == x["ad"]:
			return s[1]
	return "Bana bir görev verirsen işe yararım. Boş oturmak bana göre değil." if g == "" else "%s olarak işimin başındayım." % Kampanya.Yoldas.GOREVLER[g][0]

## Askerin sözü ordunun gerçek hâlinden gelir.
func _asker_sozu(no: int) -> String:
	var K := Kampanya
	var l: Array[String] = []
	if K.yiyecek_gunu() < 2:
		l.append("Kazan boş dönüyor. Aç asker uzun yürümez.")
	if K.moral < 40.0:
		l.append("Çocuklar geceleri köylerinden söz ediyor. Bu iyi değil.")
	elif K.moral > 75.0:
		l.append("Bu orduyla dünyanın öbür ucuna giderim.")
	if float(K.Ikmal.durum()["yorgun"]) > 50.0:
		l.append("Ayaklarım kendi başına bir ordu olmuş, ikisi de isyanda.")
	if int(K.Ikmal.durum()["maas"]) == 0:
		l.append("Yarım maaşla yarım kılıç sallanır, haberin olsun.")
	if K.Sifa.yatan() > 0:
		l.append("Şifa çadırındaki arkadaşım seni sordu.")
	if K.Kusatma.etkin():
		l.append("Surlara baka baka ezberledim. Şu üçüncü taş gevşek.")
	l.append("Çadırım su almıyor, karnım tok. Daha ne isterim?")
	l.append("Nöbet bende değil. Bu gece dünyanın en zengin adamı benim.")
	return l[absi(hash([K.gun(), no])) % l.size()]

func mekan_ac(tur: String, soz := "", ek := "") -> void:
	_birak()
	var K := Kampanya
	var C := K.Kamp
	var d: Array = []
	var metin := soz
	var nedenler: Array[String] = []  # lambda dış dizgeyi değiştiremez, diziye ekler
	var yap := func(ad: String, engel_: String, f: Callable, basari: String) -> void:
		if engel_ != "":
			nedenler.append("(%s: %s)" % [ad, engel_])
		else:
			d.append([ad, _is.bind(tur, f, basari)])
	match tur:
		"kapi":
			arayuz._pencere_ac("Kamp kapısı", "Yol dışarıda bekliyor.", [["Haritaya dön", cik], ["Kal", _kapat]], 10.0)
			return
		"otag":
			if metin == "":
				metin = "\n\n".join(C.konsey().map(func(s): return "%s: \"%s\"" % s))
			var b: String = C.buyruk()
			if b != "":
				metin += "\n\nBugünün buyruğu: %s. %s" % C.BUYRUKLAR[b]
			else:
				d.append(["Günün buyruğu", _buyruklar])
			d.append(["Ordu", arayuz._ordu_penceresi])
		"sifa":
			metin = (metin + "\n\n" if metin != "" else "") + "Yatan yaralı: %d · Sargı: %d · %s" % [K.Sifa.yatan(), int(K.Sifa.durum()["bez"]), "Hekim var" if K.Sifa.hekim_var() else "Hekim yok"]
			yap.call("Yaralılarla otur", C.ziyaret_engeli(false), C.ziyaret.bind(false), "Kiminin elini tuttun, kiminin sargısını değiştirdin. Hepsi biraz daha dik oturuyor.")
			if K.Sifa.yatan() > 0 and not C.yapildi("ziyaret"):
				yap.call("Şifalı otla bak (1 yük)", C.ziyaret_engeli(true), C.ziyaret.bind(true), "Otlar kaynadı, koku çadırı doldurdu. Yaralar daha çabuk kapanacak.")
			d.append(["Yaralılar ve hekim", arayuz._sifa_penceresi])
		"talim":
			metin = (metin + "\n\n" if metin != "" else "") + "Ordu %s." % String(K.Ikmal.yorgunluk_adi()).to_lower()
			yap.call("Askeri çalıştır (4 saat)", C.talim_engeli(), C.talim, "Toz kalktı, kalkanlar inledi. Askerlerin tecrübe kazandı, biraz da yoruldu.")
			yap.call("Kendin talim yap (2 saat)", C.kendin_engeli(), C.kendin.bind(Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()]), "Çavuş seni üç kez yere serdi, dördüncüde kendisi oturdu.")
		"ates":
			if metin == "":
				metin = "Kütüklerin üstünde yer açıyorlar." if C.gece() else "Közler uyuyor. Akşam yeniden yakılacak."
			if C.ates_engeli() == "":
				d.append(["Askerlerle otur", _ates_basi.bind(false)])
				if C.icki_var() != "":
					d.append(["Bir yük %s aç" % String(K.MALLAR[C.icki_var()][0]).to_lower(), _ates_basi.bind(true)])
			else:
				metin += "\n(%s)" % C.ates_engeli()
			if not C.gece():
				d.append(["Akşama kadar dinlen", _aksami_bekle])
		"ambar":
			metin = "%d günlük azık · yük %d / %d · %d demet ok" % [K.yiyecek_gunu(), K.yuk_agirligi(K.oyuncu()), K.kapasite(K.oyuncu()), int(K.Ikmal.durum()["ok"])]
			d.append(["İkmal ve sofra", arayuz._ikmal_penceresi])
			d.append(["Envanter", func(): arayuz.envanter_penceresi()])
		"nobet":
			if metin == "":
				metin = C.konsey()[1][1]
			if K.Kesif.gozcu_kalan() > 0.0:
				metin += "\n\nGözcülerin yolda, %d saat daha uzağı görecekler." % ceili(K.Kesif.gozcu_kalan())
			else:
				d.append(["Gözcü yolla", _is.bind(tur, _gozcu_yolla, "Gözcüler karanlığa karıştı.")])
	if not nedenler.is_empty():
		metin += ("\n" if metin != "" else "") + "\n".join(nedenler)
	if ek != "":
		metin += "\n\n" + ek
	d.append(["Çık", _kapat])
	arayuz._pencere_ac(plan["mekanlar"][tur][0], metin, d, 13.0)

func _is(tur: String, f: Callable, basari: String) -> void:
	var gun: int = Kampanya.gun()
	var once: float = Kampanya.moral
	var h: String = f.call()
	Kampanya.kaydet()
	_saat_uygula()
	if _uygun() != "":
		cik()
		return
	mekan_ac(tur, h if h != "" else basari, _gun_ozeti(once) if Kampanya.gun() != gun else "")

## Gözcünün gördükleri hemen işlenir: kampta saat atlanırsa boşa gitmesin.
func _gozcu_yolla() -> String:
	var h: String = Kampanya.Kesif.gozcu_yolla()
	if h == "":
		Kampanya.Kesif.guncelle()
	return h

## Yol verilen yoldaş kampta durmaz.
func _pencere_izle() -> void:
	super()
	for k in kisiler.duplicate():
		if k.rol == "yoldas" and Kampanya.Yoldas.bul(k.get_meta("yoldas")).is_empty():
			kisiler.erase(k)
			k.queue_free()

func _ates_basi(ickili: bool) -> void:
	var s: Array = Kampanya.Kamp.ates(ickili)
	Kampanya.kaydet()
	mekan_ac("ates", s[0] if s[0] != "" else s[1])

func _aksami_bekle() -> void:
	var s := fmod(Kampanya.saat, 24.0)
	Kampanya.Kamp.gecir(maxf(0.1, 18.0 - s), 6.0)
	Kampanya.kaydet()
	_saat_uygula()
	if _uygun() != "":
		cik()
		return
	mekan_ac("ates", "Gün battı, ilk odun atıldı.")

func _buyruklar() -> void:
	var C: GDScript = Kampanya.Kamp
	var d: Array = []
	var metin := "Buyruk bir gün geçerlidir, günde bir kez verilir."
	for b: String in C.BUYRUKLAR:
		metin += "\n\n%s: %s" % C.BUYRUKLAR[b]
		d.append([C.BUYRUKLAR[b][0], _is.bind("otag", C.buyruk_ver.bind(b), "Borular çaldı, buyruk çadırdan çadıra dolaştı.")])
	d.append(["Geri", func(): mekan_ac("otag")])
	arayuz._pencere_ac("Günün buyruğu", metin, d, 13.0)
