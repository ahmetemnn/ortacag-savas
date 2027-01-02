class_name SehirSahnesi
extends Node3D
## 0.52 gezilebilir şehir. Kampanyadaki bir şehrin içinde üçüncü şahıs yürüyüş: mekânların kapısında
## görevlilerle konuşulur, işlemler kampanya pencereleriyle yapılır. Şehirde zaman akmaz (handa gece geçer).
## Giriş: SehirSahnesi.gir(yerlesim). Test: godot res://sahneler/sehir.tscn -- --sehir=Aldrenhal

const Plan := preload("res://kod/sehir/sehir_plani.gd")
const KoyPlani := preload("res://kod/sehir/koy_plani.gd")
const KoyYasami := preload("res://kod/kampanya/koy_yasami.gd")
const Gorsel := preload("res://kod/sehir/sehir_gorsel.gd")
const Kisi := preload("res://kod/sehir/sehir_kisi.gd")
const Sohbet := preload("res://kod/sehir/sohbet.gd")
const Cubuk := preload("res://kod/oyuncu/joystick.gd")
const Atmosfer := preload("res://kod/oyun/atmosfer.gd")
const GunIsigi := preload("res://kod/oyun/gun_isigi.gd")
const Hava := preload("res://kod/oyun/hava.gd")

const HARITA := "res://sahneler/harita.tscn"
const YURU := 2.0
const KOS := 4.6
const HALK := 9
const AZAMI_MODEL := 7       # aynı anda açık kişi modeli (mobil sınır)
const MODEL_MENZIL := 30.0
const KONUS_MENZIL := 2.6
const SADAKA := 50
const SADAKA_ILISKI_SINIRI := 15  # hayır işiyle kazanılan yakınlığın üst sınırı

static var hedef_sehir := ""

var y: Dictionary = {}
var plan: Dictionary
var arayuz: SehirArayuz
var oyuncu: CharacterBody3D
var gorsel: AskerGorsel
var kisiler: Array[Node3D] = []
var _kol: SpringArm3D
var _kamera: Camera3D
var _aci := 0.0
var _egim := -0.22
var _joy := -1
var _bak := -1
var _bak_son := Vector2.ZERO
var _girdi := Vector2.ZERO
var _anim := ""
var _yakin: Node3D
var _mekan := ""
var _sayac := 0.0
var _isik: GunIsigi
var _cikiyor := false

## Oyuncunun içinde durduğu dost şehir gezilebilir. Boş dizge: uygun.
static func engel(yer: Dictionary) -> String:
	if not yer.get("tur") in ["sehir", "koy"]:
		return "Yalnız şehir ve köyler gezilebilir."
	if Kampanya.statu == "haydut" or Kampanya.oyuncuya_dusman(Kampanya.yer_krallik(yer)):
		return "Burası sana düşman, kapılar kapalı."
	return Kampanya.Kanun.kapi_engeli(yer)

static func gir(agac: SceneTree, yer: Dictionary) -> String:
	var h := engel(yer)
	if h != "":
		return h
	hedef_sehir = yer["ad"]
	Kampanya.kaydet()
	agac.change_scene_to_file("res://sahneler/sehir.tscn")
	return ""

## Kamp gibi alt sahneler kendi koşulunu verir.
func _uygun() -> String:
	return engel(y)

func _ready() -> void:
	var K := Kampanya
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sehir=") and not K.aktif:
			K.yeni_oyun("tuccar", 0, false)
			hedef_sehir = a.get_slice("=", 1)
	y = K.yerlesim_bul(hedef_sehir)
	if y.is_empty() or _uygun() != "":
		y = {}
		_cikiyor = true
		get_tree().change_scene_to_file.call_deferred(HARITA)
		return
	Ayarlar.vitrin(false)
	var p: Vector2 = y["konum"]
	var kultur := K.bolge(p.x, p.y)
	plan = _koy_plani() if y["tur"] == "koy" else _sehir_plani()
	var kd: Dictionary = K.kr(y["krallik"])
	_ortam(p, kd)
	_gorsel_kur()
	_tabelalar()
	_oyuncu_kur()
	_kisileri_kur(kultur, kd)
	var katman := CanvasLayer.new()
	add_child(katman)
	arayuz = SehirArayuz.new()
	arayuz.sahne = self
	katman.add_child(arayuz)
	Ses.sehirde = true
	Ses.ortam_muzik("sehir", "sakin")
	K.pazar_hazirla(y)

var _yapi: Node3D
var _yapi_imza := 0

func _gorsel_kur() -> void:
	var p: Vector2 = y["konum"]
	var kd: Dictionary = Kampanya.kr(y["krallik"])
	if not has_node("TemasGolgesi"):
		add_child(preload("res://kod/oyun/temas_golgesi.gd").new())
	var g := Gorsel.new()
	g.kur(self, plan, Kampanya.bolge(p.x, p.y), kd["renk"], kd.get("renk2", Tema.ALTIN), hash(y["ad"]))
	if _yapi != null:
		_yapi.queue_free()
	_yapi = g.kok
	_yapi_imza = _koy_imzasi()
	for b in plan["binalar"]:
		if b["tur"] == "yapi":
			var on: Vector2 = b["merkez"] + b["yon"] * (absf((b["boyut"] as Vector2).dot(b["yon"])) * 0.5 + 1.3)
			_yapi_etiketi(Kampanya.Insaat.BINALAR[b["yapi"]][0] + (" (yapılıyor)" if b["insaat"] else ""), Vector3(on.x, 2.9, on.y))
	# Zaten şehirde olan yerlerde iş sürüyorsa kapısında yazar
	var suren: String = {"pazar": "pazar", "kisla": "kisla", "han": "han", "liman": "liman", "sur": "kapi"}.get(plan.get("insaat", ""), "")
	if plan["kapilar"].has(suren):
		var k: Vector2 = plan["kapilar"][suren]
		_yapi_etiketi("%s yapılıyor" % Kampanya.Insaat.BINALAR[plan["insaat"]][0], Vector3(k.x, 2.3, k.y))

func _yapi_etiketi(metin: String, yer: Vector3) -> void:
	var l := Label3D.new()
	l.name = "YapiEtiketi"
	l.text = metin
	l.font = Tema.baslik_fontu()
	l.font_size = 48
	l.outline_size = 14
	l.pixel_size = 0.0068
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Tema.ALTIN_ACIK
	l.position = yer
	l.visibility_range_end = 26.0
	_yapi.add_child(l)

## Şehir planına oyuncunun yapıları eklenir.
func _sehir_plani() -> Dictionary:
	var pl := Plan.kur(y["ad"], kiyi_yonu(y["konum"]))
	var b := Kampanya.Insaat._binalar(y)
	Plan.yapilari_isle(pl, b, Kampanya.Insaat._proje(y, b))
	return pl

func _koy_imzasi() -> int:
	return hash([plan.get("seviyeler", {}), plan.get("insaat", ""), roundi(float(plan.get("ekin", 0.0)) * 20.0), plan.get("suru", 0), plan["binalar"].filter(func(b): return b.get("harap", false)).size()])

## Hasat, onarım, koyun alımı ya da inşaattan sonra yerleşim yeni haliyle çizilir.
func _koy_yenile() -> void:
	plan = _koy_plani() if plan["koy"] else _sehir_plani()
	if _koy_imzasi() != _yapi_imza:
		_gorsel_kur()

## Köy planına yaşayan durum eklenir: ekin boyu, sürü, yanmış evler.
func _koy_plani() -> Dictionary:
	var pl := KoyPlani.kur(y["ad"])
	var k := KoyYasami.hazirla(y)
	pl["ekin"] = float(k["ekin"])
	pl["suru"] = int(k["suru"])
	pl["biyom"] = Kampanya.biyom(y["konum"].x, y["konum"].y)
	var evler: Array = pl["binalar"].filter(func(x): return x["tur"] == "ev")
	var harap := ceili(evler.size() * float(k["hasar"]) / 100.0 * 0.7) if float(k["hasar"]) >= 5.0 else 0
	for i in mini(harap, evler.size()):
		evler[i]["harap"] = true
	return pl

## Haritada şehrin doğusunda ya da batısında yakın deniz varsa liman o yana kurulur.
static func kiyi_yonu(p: Vector2) -> int:
	return Kampanya.Yapi.kiyi(p)

func _ortam(p: Vector2, kd: Dictionary) -> void:
	var we := WorldEnvironment.new()
	var tur: String = "koy" if plan["koy"] else "sehir"
	var e := Atmosfer.ortam(tur)
	e.glow_enabled = Ayarlar.kalite > 0 and not Ayarlar.telefon()  # tam ekran efekt: telefonda pahalı
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	Atmosfer.gunes(tur, g, -35.0)
	g.directional_shadow_max_distance = 36.0 if Ayarlar.kalite == 0 else 60.0
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if Ayarlar.kalite < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(g)
	_isik = GunIsigi.new(e, g)
	_isik.gece_poz = Atmosfer.GECE_POZ
	_saat_uygula()
	var biyom: String = Kampanya.biyom(p.x, p.y)
	var cim: Color = HaritaSahne.BIYOM_RENK.get(biyom, HaritaSahne.BIYOM_RENK["ova"])
	# Dış arazi
	_zemin(Vector3(0, -0.06, 0), Vector2(320, 320), "cimen", cim.darkened(0.12).lerp(Color(0.36, 0.36, 0.24), 0.35), 0.25)
	if plan["koy"]:
		_koy_zemini(biyom)
	else:
		_sehir_zemini(biyom)
	if plan["kiyi"] != 0:
		var su := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(110, 300)
		su.mesh = pm
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shader/deniz.gdshader")
		su.material_override = sm
		su.position = Vector3(plan["kiyi"] * (Plan.YARI + 56.0), -0.02, 0)
		add_child(su)
	var taban := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	taban.add_child(cs)
	add_child(taban)

const Kaplama := preload("res://kod/oyun/kaplama.gd")
func _sehir_zemini(biyom: String) -> void:
	_zemin(Vector3.ZERO, Vector2(Plan.YARI * 2, Plan.YARI * 2), "parke", {"col": Color(0.78, 0.68, 0.52), "volkan": Color(0.36, 0.34, 0.33), "kar": Color(0.72, 0.75, 0.8)}.get(biyom, Color(0.56, 0.53, 0.47)), 0.35)
	# Avlular: sokaklar parke, bina araları çiğnenmiş toprak; kenarında taş bordür
	var avlu: Color = {"col": Color(0.74, 0.61, 0.43), "volkan": Color(0.27, 0.24, 0.23), "kar": Color(0.76, 0.79, 0.83)}.get(biyom, Color(0.42, 0.36, 0.25))
	var alanlar: Array[Rect2] = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in Plan.HUCRE:
		for sz in Plan.HUCRE:
			var r := Rect2(sx.x, sz.x, sx.y - sx.x, sz.y - sz.x)
			if r.intersects(Plan.MEYDAN):  # meydana bakan kısmı taş kalsın
				r = Rect2(r.position.x, r.position.y if r.get_center().y < 0.0 else 10.0, r.size.x, r.size.y - 6.0)
			var o := r.get_center()
			alanlar.append(r)
			for i in [-1.0, 1.0]:
				HaritaSahne.kutu(st, Vector3(o.x, 0.03, o.y + i * r.size.y * 0.5), Vector3(r.size.x + 0.3, 0.1, 0.3), Color(0.55, 0.53, 0.49))
				HaritaSahne.kutu(st, Vector3(o.x + i * r.size.x * 0.5, 0.03, o.y), Vector3(0.3, 0.1, r.size.y), Color(0.55, 0.53, 0.49))
	_zeminler(alanlar, 0.015, "camur", avlu, 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kaplama.malzeme("tas_duvar")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Toprak yollar, meydan ve sürülmüş tarlalar.
func _koy_zemini(biyom: String) -> void:
	var yol: Color = {"col": Color(0.78, 0.66, 0.48), "volkan": Color(0.32, 0.29, 0.28), "kar": Color(0.74, 0.75, 0.79)}.get(biyom, Color(0.47, 0.41, 0.32))
	_zeminler([Rect2(-2.6, -23, 5.2, 72), Rect2(-11, -10, 22, 22), Rect2(-21, -21.4, 42, 4.8), Rect2(-21, 16, 42, 5), Rect2(-21, -21.4, 5, 42), Rect2(16, -21.4, 5, 42)], 0.012, "arena_kumu", yol, 0.3)
	var kuru := KoyYasami.kurak_mi(y["konum"], Kampanya.gun())
	_zeminler(plan["tarlalar"], 0.03, "camur", Color(0.52, 0.42, 0.3) if kuru else Color(0.33, 0.25, 0.17), 0.4)

## Aynı malzemeli zemin parçaları tek örgü, tek çizim çağrısı
func _zeminler(alanlar: Array, h: float, doku: String, renk: Color, olcek: float) -> void:
	if alanlar.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i := 0
	for a: Rect2 in alanlar:
		var pm := PlaneMesh.new()
		pm.size = a.size
		# Örtüşen yollar titremesin diye kıl payı kademe
		st.append_from(pm, 0, Transform3D(Basis.IDENTITY, Vector3(a.get_center().x, h + (i % 6) * 0.002, a.get_center().y)))
		i += 1
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kaplama.zemin(doku, renk, olcek)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _zemin(p: Vector3, boyut: Vector2, doku: String, renk: Color, olcek: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = boyut
	mi.mesh = pm
	mi.material_override = Kaplama.zemin(doku, renk, olcek)
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _saat_uygula() -> void:
	var p: Vector2 = y["konum"]
	_isik.uygula(Kampanya.saat, Hava.durum(Kampanya.saat, Kampanya.biyom(p.x, p.y)), Ayarlar.golgeler)

func _tabelalar() -> void:
	for tur in plan["kapilar"]:
		if tur == "ates":
			continue  # ateş kendini belli eder, yazısı otağınkine biniyordu
		var k: Vector2 = plan["kapilar"][tur]
		# Kapı noktasından cepheye çekik ve alçak: önünde dururken de okunur
		var h := 2.95
		if not plan["bakis"].has(tur) and tur != "yoksul":
			k -= _yonu(tur) * (0.5 if plan["koy"] else 1.3)  # alçak köy çatısı tabelayı örtmesin
		var s := Sprite3D.new()
		s.texture = Ikon.doku(plan["mekanlar"][tur][1])
		s.pixel_size = 0.7 / maxf(1.0, s.texture.get_width())
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.modulate = Tema.ALTIN_ACIK
		s.position = Vector3(k.x, h + 0.62, k.y)
		s.visibility_range_end = 45.0
		add_child(s)
		var l := Label3D.new()
		l.text = plan["mekanlar"][tur][0]
		l.font = Tema.baslik_fontu()
		l.font_size = 56
		l.outline_size = 16
		l.pixel_size = 0.0075
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = Tema.ALTIN_ACIK
		l.position = Vector3(k.x, h, k.y)
		l.visibility_range_end = 45.0
		add_child(l)

var _gorunum_imza := 0

## Zırh tonları üst üste binmesin diye görünüm değişince model baştan kurulur.
func _gorunum_yenile() -> void:
	var K := Kampanya
	var gel: Dictionary = K.oyuncu_gelisimi()
	var imza := hash([int(gel["zirh"]), int(gel["migfer"]), K.oyuncu_gorunus, K.oyuncu_model, K.renk(K.oyuncu())])
	if imza == _gorunum_imza:
		return
	_gorunum_imza = imza
	if gorsel != null:
		gorsel.queue_free()
	gorsel = AskerGorsel.new()
	oyuncu.add_child(gorsel)
	gorsel.kur(K.oyuncu_model, K.renk(K.oyuncu()), 0.15, false, Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()])
	gorsel.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	Kisi.silahsiz(gorsel)
	gorsel.ekipman_gorunumu(int(gel["zirh"]), int(gel["migfer"]))
	gorsel.beden_uygula(K.oyuncu_gorunus)
	_anim = ""
	_oynat("serbest")

func _oyuncu_kur() -> void:
	oyuncu = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.35
	kap.height = 1.8
	cs.shape = kap
	cs.position.y = 0.9
	oyuncu.add_child(cs)
	add_child(oyuncu)
	oyuncu.position = Vector3(plan["giris"].x, 0.05, plan["giris"].y)
	_gorunum_yenile()
	_kol = SpringArm3D.new()
	_kol.spring_length = 4.4
	_kol.margin = 0.25
	var kure := SphereShape3D.new()
	kure.radius = 0.2
	_kol.shape = kure
	_kol.add_excluded_object(oyuncu.get_rid())
	add_child(_kol)
	_kamera = Camera3D.new()
	_kamera.fov = 62.0
	_kamera.near = 0.1
	_kamera.far = 260.0
	_kol.add_child(_kamera)
	_kamera.current = true
	_kamera_guncelle(1.0)

static var _model_onbellek: Array = []

func _kisileri_kur(kultur: int, kd: Dictionary) -> void:
	# Kişi modelleri sahne açılırken bellekte olsun; yürürken ilk yükleme takılması yaşanmasın
	if _model_onbellek.is_empty():
		_model_onbellek = [load(AskerGorsel.MODELLER["sovalye"]), load(AskerGorsel.MODELLER["paladin"])]
	var no := 0
	for tur in plan["kapilar"]:
		if plan["koy"] and tur == "kapi":
			continue  # köy yolunda nöbetçi yok
		var k := _kisi(tur, no, kultur, kd)
		var p: Vector2 = plan["kapilar"][tur]
		var bak := _yonu(tur)
		# Kapıyı kapatmasın: bir adım yanda dursun
		# Dükkânların sergisi sağda, görevli solda; seyis çitin önünde
		var yan := Vector2(-bak.y, bak.x) * (2.6 if tur == "kapi" else (-1.6 if tur in ["silahci", "zirhci", "demirci"] else 1.5))
		if tur == "ahir":
			yan += bak * 1.2
		k.position = Vector3(p.x + yan.x, 0, p.y + yan.y)
		k.bakis = atan2(-bak.x, -bak.y)
		k.rotation.y = k.bakis
		no += 1
	var ag: Dictionary = KoyPlani.sokak_agi() if plan["koy"] else Plan.sokak_agi()
	var baslar: Array = range(ag["dugum"].size()).filter(func(i): return plan["koy"] or i != 4)  # şehirde 4: çeşme
	for i in (6 if plan["koy"] else HALK):
		var k := _kisi("halk", no, kultur, kd)
		k.serit = Vector2(1.5, 2.1) if plan["koy"] else Vector2(1.9, 2.9)
		k.gez(ag, baslar[i % baslar.size()])
		no += 1
	# En yakın iki kişi hazır gelsin
	for i in 2:
		_modelleri_sec()

func _yonu(tur: String) -> Vector2:
	if plan["bakis"].has(tur):
		return plan["bakis"][tur]
	for b in plan["binalar"]:
		if b["tur"] == tur and b["ana"]:
			return b["yon"]
	return Vector2(0, 1)

func _kisi(rol: String, no: int, kultur: int, kd: Dictionary) -> Node3D:
	var k := Kisi.new()
	k.kultur = kultur
	k.renk = kd["renk"]
	k.renk2 = kd.get("renk2", Tema.ALTIN)
	add_child(k)
	k.kur(rol, no, hash(y["ad"]))
	kisiler.append(k)
	return k

# ---------------------------------------------------------------- döngü

## Uygulama arka plana atılır ya da kapatılırsa şehirde yapılanlar kaybolmasın.
func _notification(o: int) -> void:
	if o in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST] and not _cikiyor and not y.is_empty():
		Kampanya.kaydet()

var _pencere_vardi := false

## Pencere kapanınca: işlemler kaydedilir, yeni kuşanılan zırh karakterde görünür.
func _pencere_izle() -> void:
	var acik := arayuz.pencere_acik()
	if _pencere_vardi and not acik:
		Kampanya.kaydet()
		_saat_uygula()
		_koy_yenile()
		_gorunum_yenile()
	_pencere_vardi = acik

func _process(delta: float) -> void:
	if _cikiyor:
		return
	var konum := oyuncu.position
	for k in kisiler:
		k.ilerle(delta if not arayuz.pencere_acik() else 0.0, konum)
	_sayac -= delta
	if _sayac <= 0.0:
		_sayac = 0.25
		_pencere_izle()
		if not arayuz.pencere_acik() and _uygun() != "":
			cik()  # saraydaki görüşme savaşla bitti
			return
		_modelleri_sec()
		_yakini_bul()
	_kamera_guncelle(delta)

## Yalnız en yakın birkaç kişi modelli ve canlı; bir turda en çok bir yeni model kurulur (takılmasın).
func _modelleri_sec() -> void:
	var p := oyuncu.position
	var sirali := kisiler.duplicate()
	sirali.sort_custom(func(a, b): return a.position.distance_squared_to(p) < b.position.distance_squared_to(p))
	var yeni := 1
	for i in sirali.size():
		var k: Node3D = sirali[i]
		var ac: bool = i < AZAMI_MODEL and k.position.distance_to(p) < MODEL_MENZIL
		if ac and k.gorsel == null:
			if yeni <= 0:
				continue
			yeni -= 1
		k.model_ac(ac)

func _yakini_bul() -> void:
	var p := oyuncu.position
	_yakin = null
	var en := KONUS_MENZIL
	for k in kisiler:
		var d: float = k.position.distance_to(p)
		# Görevliler halktan önce gelsin
		if k.rol != "halk":
			d -= 0.8
		if d < en:
			en = d
			_yakin = k
	_mekan = ""
	var em := 3.0
	for tur in plan["kapilar"]:
		var d := Vector2(p.x, p.z).distance_to(plan["kapilar"][tur])
		if d < em:
			em = d
			_mekan = tur
	if _mekan != "":
		arayuz.etkilesim_goster("%s · gir" % plan["mekanlar"][_mekan][0])
	elif _yakin != null:
		arayuz.etkilesim_goster("%s ile konuş" % Sohbet.unvan(_rol(_yakin.rol)))
	else:
		arayuz.etkilesim_goster("")

func _physics_process(delta: float) -> void:
	if _cikiyor or oyuncu == null:
		return
	var g := Vector2.ZERO if arayuz.pencere_acik() else _hareket()
	var yon := Vector3(g.x, 0, g.y).rotated(Vector3.UP, _aci)
	var hiz := 0.0 if g.length() < 0.05 else lerpf(YURU, KOS, smoothstep(0.45, 0.95, g.length()))
	var hedef := yon.normalized() * hiz if hiz > 0.0 else Vector3.ZERO
	var v := oyuncu.velocity
	var dikey := v.y - 18.0 * delta if not oyuncu.is_on_floor() else 0.0
	v = Vector3(v.x, 0, v.z).lerp(hedef, minf(1.0, delta * 10.0))
	v.y = dikey
	oyuncu.velocity = v
	oyuncu.move_and_slide()
	var yatay := Vector2(oyuncu.velocity.x, oyuncu.velocity.z).length()
	if hiz > 0.0:
		oyuncu.rotation.y = lerp_angle(oyuncu.rotation.y, atan2(-yon.x, -yon.z), minf(1.0, delta * 10.0))
	_oynat("serbest" if yatay < 0.3 else ("kos" if yatay > 3.0 else "ik_yuru"))
	if yatay >= 0.3:
		gorsel.oynatici.speed_scale = clampf(yatay / maxf(0.5, float(Anims.dogal_hiz.get(_anim, yatay))), 0.6, 1.8)

func _oynat(ad: String) -> void:
	if ad == _anim:
		return
	_anim = ad
	gorsel.oynatici.play("a/" + ad, 0.2)
	gorsel.oynatici.speed_scale = 1.0

func _kamera_guncelle(delta: float) -> void:
	var h := oyuncu.position + Vector3(0, 1.65, 0)
	_kol.position = _kol.position.lerp(h, minf(1.0, delta * 14.0))
	_kol.rotation = Vector3(_egim, _aci, 0)

# ---------------------------------------------------------------- girdi

func _hareket() -> Vector2:
	if _girdi != Vector2.ZERO:
		return _girdi
	var g := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	return g.normalized() * (0.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)

func _birak() -> void:
	_joy = -1
	_bak = -1
	_girdi = Vector2.ZERO
	arayuz.joy_aktif = false

func _unhandled_input(e: InputEvent) -> void:
	if _cikiyor or arayuz == null:
		return
	if arayuz.pencere_acik():
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			arayuz._pencere_kapat()
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			if arayuz.joy_bolgesinde(e.position) and _joy < 0:
				_joy = e.index
				arayuz.joy_aktif = true
				arayuz.joy_merkez = e.position
				arayuz.joy_topuz = e.position
			elif _bak < 0:
				_bak = e.index
		elif e.index == _joy:
			_joy = -1
			_girdi = Vector2.ZERO
			arayuz.joy_aktif = false
		elif e.index == _bak:
			_bak = -1
	elif e is InputEventScreenDrag:
		if e.index == _joy:
			var fark: Vector2 = e.position - arayuz.joy_merkez
			_girdi = Cubuk.hareket(fark, arayuz.joy_yaricap())
			arayuz.joy_topuz = arayuz.joy_merkez + fark.limit_length(arayuz.joy_yaricap())
		elif e.index == _bak:
			_cevir(e.relative)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		_cevir(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E:
			etkiles()

func _cevir(fark: Vector2) -> void:
	var o := 3.2 / get_viewport().get_visible_rect().size.y
	_aci = wrapf(_aci - fark.x * o, -PI, PI)
	_egim = clampf(_egim - fark.y * o * 0.7, -1.1, 0.35)

# ---------------------------------------------------------------- etkileşim

func etkiles() -> void:
	if arayuz.pencere_acik() or _cikiyor:
		return
	if _mekan != "":
		mekan_ac(_mekan)
	elif _yakin != null:
		konus(_yakin)

func _rol(r: String) -> String:
	return "koylu" if r == "halk" and plan["koy"] else r

func konus(k: Node3D) -> void:
	_birak()
	arayuz._pencere_ac(Sohbet.unvan(_rol(k.rol)), "\"%s\"\n\n\"%s\"" % [Sohbet.selam(y, _rol(k.rol), k.no), Sohbet.soylenti(y, k.no)],
		[["Hoşça kal", _kapat]], 11.0)

## Pencere kapandıktan sonra durum değişmiş olabilir (savaş ilanı, geçen gün).
func _kapat() -> void:
	arayuz._pencere_kapat()
	_durum_denetle()

func _durum_denetle() -> void:
	if _uygun() != "":
		cik()

func mekan_listesi() -> void:
	_birak()
	var d: Array = []
	for tur in plan["mekanlar"]:
		if plan["kapilar"].has(tur) and tur != "kapi":
			var t: String = tur
			d.append([plan["mekanlar"][tur][0], func(): _isinla(t)])
	d.append(["Kapat", _kapat])
	arayuz._pencere_ac("Mekânlar", "Gitmek istediğin yeri seç.", d, 13.0)

func _isinla(tur: String) -> void:
	arayuz._pencere_kapat()
	var k: Vector2 = plan["kapilar"][tur]
	oyuncu.position = Vector3(k.x, 0.05, k.y)
	oyuncu.velocity = Vector3.ZERO
	var bak := -_yonu(tur)
	oyuncu.rotation.y = atan2(-bak.x, -bak.y)
	_aci = oyuncu.rotation.y
	_kamera_guncelle(1.0)
	oyuncu.reset_physics_interpolation()
	_kol.reset_physics_interpolation()
	_sayac = 0.0

## Mekân menüsü: görevlinin sözü, o yerin gerçek işlemleri ve haber sorma.
func mekan_ac(tur: String, soz := "", ek := "") -> void:
	_birak()
	var K := Kampanya
	if tur == "kapi":
		arayuz._pencere_ac(plan["mekanlar"][tur][0], "\"%s\"" % Sohbet.selam(y, "koy_kapi" if plan["koy"] else tur, 0), [["Haritaya dön", cik], ["Kal", _kapat]], 10.0)
		return
	var metin := "\"%s\"" % (soz if soz != "" else Sohbet.selam(y, tur, 0))
	var ng: Dictionary = K.gorev("nakliye")
	if ek != "":
		metin += "\n\n" + ek
	var d: Array = []
	# Haritadaki kural: haydut reisi ticaret yapamaz
	var ticaret: bool = K.statu != "haydut"
	if not ticaret and tur in ["pazar", "demirci", "ahir"]:
		metin += "\n\nBir haydutla ticaret yapmıyorlar."
	if tur == "pazar" and not ng.is_empty() and ng["hedef"] == y["ad"]:
		d.append(["Köyün yükünü teslim et (+%d altın)" % int(ng["ucret"]), _sonuc.bind(tur, KoyYasami.nakliye_teslim.bind(y), "Yük teslim edildi.")])
	if plan["koy"]:
		metin = _koy_secenekleri(tur, metin, d, ticaret)
	else:
		metin = _sehir_secenekleri(tur, metin, d, ticaret)
	d.append(["Haber sor", func(): mekan_ac(tur, Sohbet.soylenti(y, plan["mekanlar"].keys().find(tur) + 100))])
	d.append(["Çık", _kapat])
	arayuz._pencere_ac(Sohbet.unvan(tur), metin, d, 12.0)

func _koy_secenekleri(tur: String, metin: String, d: Array, ticaret: bool) -> String:
	var K := Kampanya
	var k := KoyYasami.hazirla(y)
	match tur:
		"muhtar":
			metin += "\n\n" + KoyYasami.ozet(y)
			if float(k["hasar"]) >= 1.0:
				metin += "\nBaskının yaraları sarılmadı. Onarım köyün yarasını kapatır, güvenini artırır."
				d.append(["Onarım: %d kereste ver" % KoyYasami.ONARIM_KERESTE, _sonuc.bind(tur, KoyYasami.onar.bind(y, true), "Ustalar işe koyuldu. Köy bunu unutmayacak.")])
				d.append(["Onarım: %d altın ver" % KoyYasami.ONARIM_ALTIN, _sonuc.bind(tur, KoyYasami.onar.bind(y, false), "Ustalar işe koyuldu. Köy bunu unutmayacak.")])
			d.append(["Asker topla", func(): arayuz._asker_penceresi(y)])
			if y.get("bagimsiz", false) and not K.himayede(y):
				d.append(["Himaye teklif et (%d altın)" % K.himaye_bedeli(y), _sonuc.bind(tur, K.himaye_al.bind(y), "Meclis seni hamisi seçti.")])
		"pazar" when ticaret:
			d.append(["Alışveriş yap", func(): arayuz._pazar_penceresi(y)])
			d.append(["Yiyecek al (5 gün, %d altın)" % K.yiyecek_fiyati(y, 5), _sonuc.bind(tur, K.yiyecek_al.bind(y, 5), "5 günlük yiyecek alındı.")])
		"tarla":
			var ekin := int(float(k["ekin"]) * 100.0)
			if KoyYasami.mevsim_gunu(K.gun()) >= 90:
				metin += "\n\nTarla kış uykusunda. Baharda yeniden ekilecek."
			elif int(k.get("hasat_yil", -1)) == KoyYasami.yil():
				metin += "\n\nBu yılın hasadı kalktı. Tarla dinleniyor."
			else:
				metin += "\n\nEkin %%%d olgunlaştı." % ekin
				var he := KoyYasami.hasat_engeli(y)
				if he != "":
					metin += " %s Yüzde %d olunca biçilir." % [he, int(KoyYasami.HASAT_ESIK * 100.0)] if ekin < int(KoyYasami.HASAT_ESIK * 100.0) else " " + he
				else:
					d.append(["Hasada yardım et (1 gün)", _hasat])
			if KoyYasami.kurak_mi(y["konum"], K.gun()):
				if KoyYasami.kuyu_var(y):
					metin += "\nKuraklık sürüyor ama açtırdığın kuyu tarlayı ayakta tutuyor."
				else:
					metin += "\nToprak çatlıyor, yağmur yok. Kuyu açılmazsa her gün hasattan eksiliyor."
					d.append(["Kuyu açtır (%d altın)" % KoyYasami.KUYU_ALTIN, _sonuc.bind(tur, KoyYasami.kuyu_kaz.bind(y), "Kuyudan su geldi! Köylü bayram ediyor.")])
		"agil":
			metin += "\n\nSürüde %d baş var." % int(k["suru"])
			d.append(["Koyun al (%d altın, +%d erzak)" % [KoyYasami.koyun_fiyati(y), int(KoyYasami.KOYUN_ERZAK)], _sonuc.bind(tur, KoyYasami.koyun_al.bind(y), "Koyun erzak arabasına bağlandı.")])
		"degirmen":
			var h := KoyYasami.nakliye_engeli(y)
			if h == "":
				var z := KoyYasami.nakliye_hedefi(y)
				metin += "\n\n%d birim %s %s şehrine gidecek. %d gün süren var." % [KoyYasami.NAKLIYE_ADET, String(K.MALLAR[y["uretim"][0]][0]).to_lower(), z["ad"], KoyYasami.NAKLIYE_GUN]
				d.append(["Yükü üstlen (ücret %d, güvence %d altın)" % [KoyYasami.nakliye_ucreti(y), KoyYasami.depozito(y)], _sonuc.bind(tur, KoyYasami.nakliye_al.bind(y), "Çuvallar arabana yüklendi. Yolun açık olsun.")])
			else:
				metin += "\n\n" + h
	return metin

## Ordu bir gün tarlada çalışır.
func _hasat() -> void:
	var once := Kampanya.moral
	var h := KoyYasami.hasada_yardim(y)
	Kampanya.kaydet()
	_saat_uygula()
	_koy_yenile()
	if _uygun() != "":
		cik()
	else:
		mekan_ac("tarla", h if h != "" else "Ambarlar doldu, eline sağlık! Payına düşen erzağı arabana koyduk.", _gun_ozeti(once) if h == "" else "")

## Geçen günün gerçek bilançosu: açlık, ödenmeyen maaş ya da firar gizlenmesin.
func _gun_ozeti(once: float) -> String:
	var K := Kampanya
	var metin := "Bir gün geçti. Moral %+d (%d)." % [roundi(K.moral - once), int(K.moral)]
	for h in K.olaylar.filter(func(o): return String(o).begins_with("Gün %d:" % K.gun())).slice(0, 4):
		metin += "\n" + h
	return metin

func _sehir_secenekleri(tur: String, metin: String, d: Array, ticaret: bool) -> String:
	var K := Kampanya
	match tur:
		"pazar" when ticaret:
			if K.Maliye.banker_engeli(y) == "":
				d.append(["Banker", func(): arayuz._banker_penceresi(y, func(): mekan_ac(tur))])
			d.append(["Alışveriş yap", func(): arayuz._pazar_penceresi(y)])
		"silahci", "zirhci":
			d.append(["Mallara bak", func(): arayuz.envanter_penceresi(y, "dukkan")])
		"demirci" when not ticaret:
			d.append(["Ocağa geç (silah döv)", _ocak])
		"demirci" when ticaret:
			d.append(["Ocağa geç (silah döv)", _ocak])
			d.append(["İşletme", func(): arayuz._atolye_penceresi(y)])
			metin += "\n\nŞehirde bir atölye kurup her gün üretim yaptırabilirsin."
		"han":
			d.append(["Yoldaş ara", func(): arayuz._taverna_penceresi(y)])
			d.append(["Şifahane", func(): arayuz._sifahane_penceresi(y)])
			d.append(["Geceyi geçir (%d altın)" % han_ucreti(), _gecele])
		"ahir":
			d.append(["Katır, araba, at ve ok", func(): arayuz._agirlik_penceresi(y, func(): arayuz.yerlesim_ac(y))])
			if ticaret:
				d.append(["Kervan kur (%d altın)" % K.KERVAN_FIYATI, _sonuc.bind(tur, K.kervan_kur.bind(y), "Kervanın yola çıktı.")])
		"arena":
			if K.turnuva_var_mi(y):
				metin += "\n\nTurnuva %d. güne kadar sürüyor." % K.Turnuva.bitis(y)
				d.append(["Turnuva", func(): arayuz._turnuva_penceresi(y)])
			else:
				metin += "\n\nŞu an turnuva yok."
		"saray":
			_saray_secenekleri(d)
		"kisla":
			d.append(["Asker topla", func(): arayuz._asker_penceresi(y)])
			metin += "\n\nGarnizon: %d asker · Gönüllü: %d" % [K.toplam(K.garnizon(y)), K.toplam(y["gonullu"])]
		"liman":
			if _yapi.has_node("Rihtim"):
				d.append(["Gemileri incele", _yapi.get_node("Rihtim").incele.bind(arayuz)])
			if K.deniz.liman_mi(y):
				d.append(["Deniz seferleri", K.deniz.pencere.bind(arayuz, y)])
			d.append(["Balık ve erzak al (5 gün, %d altın)" % K.yiyecek_fiyati(y, 5), _sonuc.bind(tur, K.yiyecek_al.bind(y, 5), "5 günlük erzak yüklendi.")])
		"yoksul":
			if sadaka_verildi():
				metin += "\n\nBugün buraya yardım ettin. Çocuklar seni tanıyor."
			else:
				d.append(["Sadaka dağıt (%d altın)" % SADAKA, _sonuc.bind(tur, sadaka_ver, "Ekmek dağıtıldı. Adın mahallede dolaşıyor.")])
		"zindan":
			var n: int = K.esirler().size()
			var burada: int = K.esirler().filter(func(x): return x.get("zindan", "") == y["ad"]).size()
			metin += "\n\n%s" % ("Esir lordlarından burada: %d · ordunla ya da başka yerde: %d." % [burada, n - burada] if n > 0 else "Esirin yok. Kendi şehrindeysen yendiğin lordları buraya kapatabilirsin.")
			if n > 0:
				d.append(["Esirler", func(): arayuz._esir_ac(func(): arayuz.yerlesim_ac(y))])
	return metin

func _ocak() -> void:
	load("res://kod/kampanya/demirci_arayuz.gd").ac(arayuz, y, func():
		_saat_uygula()
		if _uygun() != "":  # dövme sürerken şehir düşmana geçti
			cik()
		else:
			mekan_ac("demirci"))

func _sonuc(tur: String, f: Callable, basari: String) -> void:
	var hata: String = f.call()
	_koy_yenile()
	arayuz.kisa_mesaj(hata if hata != "" else basari)
	mekan_ac(tur, hata if hata != "" else basari)

func _saray_secenekleri(d: Array) -> void:
	var K := Kampanya
	if K.sehir_yonetilir(y):
		d.append(["Şehir yönetimi", func(): arayuz._sehir_yonet(y)])
	var k: int = K.yer_krallik(y)
	if k >= 0 and k < K.KRALLIKLAR.size():
		# Şehrin sahibi ya da yakındaki bir lord sarayda ise onunla görüşülür
		var lord := {}
		for o in K.ordular:
			if o["tur"] == "lord" and o["krallik"] == k and not o.get("esir", false) and o.get("durum", "") != "yenik" and (o["konum"] as Vector2).distance_to(y["konum"]) < 8.0:
				lord = o
				if o["ad"] == y["sahip"]:
					break
		d.append(["Huzura çık" if lord.is_empty() else "%s ile görüş" % lord["ad"], func(): arayuz._krallik_gorusme(k, lord)])

func han_ucreti() -> int:
	return 5 + int(Kampanya.toplam(Kampanya.oyuncu()["birlik"]) / 4.0)

func _gecele() -> void:
	var K := Kampanya
	if K.altin < han_ucreti():
		mekan_ac("han", "Önce kese, sonra yastık.")
		return
	K.altin -= han_ucreti()
	var once: float = K.moral
	K.saat_ekle(24.0)
	K.moral = minf(100.0, K.moral + 5.0)
	K.kaydet()
	_saat_uygula()
	_koy_yenile()
	var metin := _gun_ozeti(once)
	if _uygun() != "":
		cik()
	else:
		mekan_ac("han", "Günaydın.", metin)

func sadaka_verildi() -> bool:
	return int(y.get("sadaka_gun", -1)) == Kampanya.gun()

## Günde bir kez: refah +%0,5, şehrin krallığıyla ilişki +1 (en çok 15'e kadar).
func sadaka_ver() -> String:
	var K := Kampanya
	if sadaka_verildi():
		return "Bugün zaten yardım ettin."
	if K.altin < SADAKA:
		return "Yeterli altının yok."
	K.altin -= SADAKA
	y["sadaka_gun"] = K.gun()
	K.Yoldas.oldu("merhamet", 0.4)
	y["refah"] = minf(4000.0 * 1.6, K.refah(y) * 1.005)
	var k: int = K.yer_krallik(y)
	if k >= 0 and k < K.iliski.size() and int(K.iliski[k]) < SADAKA_ILISKI_SINIRI:
		K.iliski_degistir(k, 1)
	return ""

func _exit_tree() -> void:
	Ses.sehirde = false

func cik() -> void:
	if _cikiyor:
		return
	_cikiyor = true
	Kampanya.kaydet()
	Ses.sehirde = false
	Ses.ortam_muzik("", "sakin")
	get_tree().change_scene_to_file(HARITA)
