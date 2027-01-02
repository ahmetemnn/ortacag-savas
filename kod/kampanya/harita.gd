class_name HaritaSahne
extends Node3D
## Kampanya haritası: 3D kıta ve adalar, yerleşimler, gezen ordular.
## Dokunduğun yere ordun yol bulup gider; zaman Dur / Oynat / Hızlı ile yönetilir.
## Düşmanla karşılaşınca: kendin savaş / otomatik çöz / kaç.

const BIYOM_RENK := {
	"ova": Color(0.34, 0.42, 0.19), "orman": Color(0.2, 0.29, 0.13), "bozkir": Color(0.55, 0.5, 0.3),
	"col": Color(0.72, 0.6, 0.42), "kar": Color(0.92, 0.94, 0.97), "volkan": Color(0.3, 0.27, 0.24),
	"kiyi": Color(0.38, 0.43, 0.3), "dag": Color(0.36, 0.4, 0.26),
}

const Mimari := preload("res://kod/kampanya/mimari.gd")

static var ornek: HaritaSahne
static var _renkli: StandardMaterial3D

var K: Node
var kamera: Camera3D
var _atmosfer: Environment
var odak := Vector3.ZERO
const ZOOM_MIN := 35.0
const ZOOM_MAX := 1660.0
enum EtiketFiltre { TUMU, YERLESIM, ORDU, TICARET }
var etiket_filtre := EtiketFiltre.TUMU
var mesafe := 110.0

func yakinlastir(kat: float) -> void:
	if not is_finite(kat) or kat <= 0.0:
		return
	mesafe = clampf(mesafe * kat, ZOOM_MIN, ZOOM_MAX)

func etiketler(filtre: int) -> void:
	etiket_filtre = clampi(filtre, EtiketFiltre.TUMU, EtiketFiltre.TICARET)

func yer_etiketi(y: Dictionary) -> bool:
	return etiket_filtre != EtiketFiltre.ORDU and (etiket_filtre != EtiketFiltre.TICARET or Kampanya.pazar_var(y))

func ordu_etiketi(o: Dictionary) -> bool:
	return o.get("tur") == "oyuncu" or etiket_filtre in [EtiketFiltre.TUMU, EtiketFiltre.ORDU] or (etiket_filtre == EtiketFiltre.TICARET and o.get("tur") == "kervan")

var takip_et := true
var bekliyor := false  # eski; zaman_hizi kullanılır
var zaman_hizi := 0  # 0 durdu, 1 normal, 3 hızlı
var _yeni_emir := false
var _kart_kapandi := false
var duraklat := false  # pencere açıkken zaman durur
var _figurler := {}  # id -> HaritaOrdu
var _hedef_isareti: MeshInstance3D
var _arayuz: HaritaArayuz
var _karar_sayac := 0.0
var _kayit_sayac := 0.0
var _hedef_yer := {}  # oyuncunun gittiği yerleşim
var _saldiran_biz := false  # son karşılaşmayı oyuncu mu başlattı (söz tutma için)
var _hedef_ordu := -1  # oyuncunun kovaladığı ordu

# dokunmatik
var _dokunuslar := {}
var _bas_konum := Vector2.ZERO
var _bas_zaman := 0
var _surukledi := false
var _onceki_aralik := 0.0

var _test_dizin := ""
var _test_sure := 0.0
var _test_adim := 0

func _exit_tree() -> void:
	if ornek == self:
		ornek = null  # serbest bırakılmış haritaya erişilmesin

func _ready() -> void:
	Ses.savas_ugultusu(false)
	Ses.ortam_muzik("", "sakin")
	ornek = self
	K = Kampanya
	if OS.get_cmdline_user_args().has("--yol_testi"):
		set_process(false)
		_yol_testi()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--otomatik="):
			_test_dizin = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(_test_dizin)
			K.kayit_sil(K.yuva)
	# Çizilecek arazi kayıtla aynı atlasta olmalı. Karakter ekranını atlayan giriş de dahil.
	if not K.aktif and (not K.kayit_var() or not K.yukle()):
		K._atlas_sec(true)
	Ayarlar.vitrin(true)
	_ortam()
	_arazi()
	_deniz()
	_agaclar()
	_kopruler()
	kamera = Camera3D.new()
	kamera.fov = 42.0
	kamera.far = 3500.0
	add_child(kamera)
	kamera.current = true
	_hedef_isareti = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.7
	_hedef_isareti.mesh = tm
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(1.0, 0.85, 0.3)
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hedef_isareti.material_override = hm
	_hedef_isareti.visible = false
	add_child(_hedef_isareti)
	var katman := CanvasLayer.new()
	add_child(katman)
	_arayuz = HaritaArayuz.new()
	katman.add_child(_arayuz)
	if K.aktif:
		_dunyayi_kur()
	else:
		_arayuz.baslangic_sec()
	_kamera_guncelle()

func _dunyayi_kur() -> void:
	if K.yol_agi.doku != null:
		_zemin.set_shader_parameter("yol_izi", K.yol_agi.doku)
		_zemin.set_shader_parameter("harita_boyu", Vector2(K.yol_agi.boy))
	_son_dilim = -1
	_saati_uygula()
	_yerlesimler()
	_sinirlar()
	_nokta_imza = -1
	K.Kesif.guncelle()
	_kesif_konum = Vector2.INF
	_sis_guncelle()
	_noktalari_ciz()
	odak = _v3(K.oyuncu()["konum"])
	_figurleri_esle()
	if K.has_meta("limana_varis"):
		var liman: Dictionary = K.yerlesim_bul(K.get_meta("limana_varis"))
		K.remove_meta("limana_varis")
		if not liman.is_empty() and liman.konum.distance_to(K.oyuncu().konum) < 7.0:
			zaman_hizi = 0
			_arayuz.yerlesim_ac(liman)
	if K.has_meta("sonuc"):
		_arayuz.bilgi_goster(K.get_meta("sonuc"))
		K.remove_meta("sonuc")

func yeni_oyun(bas: String, krallik: int) -> void:
	K.yeni_oyun(bas, krallik)
	_dunyayi_kur()
	_kamera_guncelle()

func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(0.0, K.yukseklik(p.x, p.y)), p.y)

# ---------------------------------------------------------------- yapım

const GunIsigi := preload("res://kod/oyun/gun_isigi.gd")
var _isik: GunIsigi
const Yagis := preload("res://kod/oyun/yagis.gd")
var _yagis: Yagis
var _son_dilim := -1

func _saati_uygula() -> void:
	var dilim := floori(K.saat * 12.0)
	if dilim == _son_dilim:
		return
	_son_dilim = dilim
	var bolge := "ova"
	if not K.ordular.is_empty():
		var p: Vector2 = K.oyuncu().konum
		bolge = K.biyom(p.x, p.y)
	_yagis.uygula(_isik, K.saat, bolge, true)
	_sis_isigi()

func _ortam() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var gok := Sky.new()
	var gm := PanoramaSkyMaterial.new()  # fotoğraf gökyüzü (savaş alanıyla aynı)
	gm.panorama = load("res://assets/doga/gok/gok.png")
	gok.sky_material = gm
	e.background_mode = Environment.BG_SKY
	e.sky = gok
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	e.fog_enabled = true
	e.fog_light_color = Color("b9c7d1")
	e.fog_density = 0.0005
	e.fog_sky_affect = 0.3
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 0.88
	# Parıltı: güneşte parlayan su ve kar
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.05
	we.environment = e
	_atmosfer = e
	add_child(we)
	var g := DirectionalLight3D.new()
	add_child(g)
	g.rotation_degrees = Vector3(-50, -35, 0)
	g.light_energy = 1.15
	g.light_color = Color("fff0d8")
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 220.0
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	g.directional_shadow_blend_splits = true
	g.shadow_blur = 1.3
	g.shadow_bias = 0.05
	g.shadow_normal_bias = 1.5
	_gunes = g
	_yagis = Yagis.new()
	add_child(_yagis)
	_isik = GunIsigi.new(e, g)
	_isik.gece_poz = GECE_POZ  # bir gün 12 saniye: gece de okunur kalsın
	_harita_grafik(e)
	Ayarlar.degisti.connect(_harita_grafik.bind(e))

func _harita_grafik(e: Environment) -> void:
	var k: int = Ayarlar.kalite
	e.glow_enabled = k == 2
	_son_dilim = -1
	_saati_uygula()
	_gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if k == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_gunes.directional_shadow_blend_splits = k == 2
	_gunes.shadow_blur = 1.3 if k == 2 else 1.0

const Kaplama := preload("res://kod/oyun/kaplama.gd")
static var _yapi_mlz: StandardMaterial3D
## Haritadaki yerleşimler: taş dokulu, ışıkta patlamayan ton
static func yapi_malzemesi() -> StandardMaterial3D:
	if _yapi_mlz == null:
		_yapi_mlz = Kaplama.malzeme("tas_duvar", true, 0.55).duplicate()
		var c := Kaplama.carpan("tas_duvar", 0.6).srgb_to_linear() * (0.62 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0.8)
		_yapi_mlz.albedo_color = c.linear_to_srgb()
	return _yapi_mlz

static func renkli_malzeme() -> StandardMaterial3D:
	if _renkli == null:
		_renkli = StandardMaterial3D.new()
		_renkli.vertex_color_use_as_albedo = true
		_renkli.vertex_color_is_srgb = true
		_renkli.roughness = 0.9
		_renkli.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _renkli

var _gunes: DirectionalLight3D

var _zemin: ShaderMaterial

func _arazi() -> void:
	if K.arazi_mesh == null:
		K.arazi_mesh = _arazi_mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = K.arazi_mesh
	var m := ShaderMaterial.new()
	_zemin = m
	m.shader = load("res://assets/shader/harita_arazi.gdshader")
	m.set_shader_parameter("cimen", load("res://assets/doga/dokular/leafy_grass_diff.jpg"))
	m.set_shader_parameter("camur", load("res://dokular/cevre/camur/camur_diff.jpg"))
	m.set_shader_parameter("kaya", load("res://assets/doga/dokular/rocky_trail_diff.jpg"))
	m.set_shader_parameter("cimen_n", load("res://assets/doga/dokular/leafy_grass_nor_gl.jpg"))
	m.set_shader_parameter("kaya_n", load("res://assets/doga/dokular/rocky_trail_nor_gl.jpg"))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _arazi_mesh() -> ArrayMesh:
	var adim: float = 1.5 * K.olcek
	var nx := int(K.YARI.x * 2 / adim) + 1
	var nz := int(K.YARI.y * 2 / adim) + 1
	var yuk := PackedFloat32Array()
	yuk.resize(nx * nz)
	var renk := PackedColorArray()
	renk.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x: float = -K.YARI.x + i * adim
			var z: float = -K.YARI.y + j * adim
			var h: float = K.yukseklik(x, z)
			yuk[j * nx + i] = h
			var c: Color
			if h <= 0.15:
				c = Color(0.55, 0.5, 0.38).lerp(Color(0.25, 0.3, 0.3), clampf(-h / 3.0, 0.0, 1.0))
			else:
				var ag: PackedFloat32Array = K.bolge_agirliklari(x, z)
				var bk: String = "ova"
				c = Color(0, 0, 0)
				var en_w := 0.0
				for k in ag.size():
					if ag[k] < 0.01:
						continue
					var kb: String = K.KRALLIKLAR[k]["biyom"]
					c += BIYOM_RENK[kb] * ag[k]
					if ag[k] > en_w:
						en_w = ag[k]
						bk = kb
				var b: String = bk
				# Doğal benekler: tarla, kuru ot, koyu çayır
				var ben: float = Kampanya._n.get_noise_2d(x * 3.1 + 911.0, z * 3.1)
				var ben2: float = Kampanya._n2.get_noise_2d(x * 5.0, z * 5.0 + 333.0)
				c = c * (0.9 + ben * 0.22 + ben2 * 0.08)
				if bk in ["ova", "bozkir", "dag"]:
					c = c.lerp(Color(0.6, 0.55, 0.32), smoothstep(0.2, 0.55, ben2) * 0.35)
				if bk == "volkan":
					c = c.lerp(Color(0.45, 0.2, 0.12), smoothstep(0.35, 0.7, ben) * 0.4)
				# Yükseldikçe: çayır → kaya → kar
				if bk != "volkan":
					c = c.lerp(Color(0.42, 0.4, 0.36), smoothstep(5.0, 9.0, h) * 0.85)
					c = c.lerp(BIYOM_RENK["kar"], smoothstep(10.0, 12.5, h))
				# Nehir kıyıları yeşil ve verimli (çölde bile)
				var nd: float = K.nehir_uzakligi(Vector2(x, z))
				if nd < 12.0 and h < 3.0:
					c = c.lerp(Color(0.28, 0.4, 0.16), (1.0 - smoothstep(2.0, 12.0, nd)) * (0.85 if bk == "col" else 0.45))
				if h < 0.75:
					c = c.lerp(Color(0.62, 0.58, 0.44) if nd < 6.0 else Color(0.78, 0.7, 0.52), smoothstep(0.75, 0.35, h))
			renk[j * nx + i] = c
	# Bölge sınırlarında renkleri yumuşat
	for gecis in 2:
		var yeni := renk.duplicate()
		for j in range(1, nz - 1):
			for i in range(1, nx - 1):
				var t := Color(0, 0, 0, 0)
				for dj in [-1, 0, 1]:
					for di in [-1, 0, 1]:
						t += renk[(j + dj) * nx + i + di]
				yeni[j * nx + i] = t / 9.0
		renk = yeni
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz:
		for i in nx:
			var x: float = -K.YARI.x + i * adim
			var z: float = -K.YARI.y + j * adim
			var h := yuk[j * nx + i]
			# Eğim: dik yerler kayalık
			var hx := yuk[j * nx + mini(i + 1, nx - 1)] - yuk[j * nx + maxi(i - 1, 0)]
			var hz := yuk[mini(j + 1, nz - 1) * nx + i] - yuk[maxi(j - 1, 0) * nx + i]
			var egim := Vector2(hx, hz).length() / (adim * 2.0)
			var c := renk[j * nx + i]
			if h > 0.15:
				c = c.lerp(Color(0.38, 0.36, 0.33), smoothstep(0.35, 0.9, egim) * 0.8)
			st.set_color(c.srgb_to_linear())
			st.set_uv(Vector2(x, z) / 24.0)
			st.add_vertex(Vector3(x, h, z))
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			var b := a + 1
			var c := a + nx
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	return st.commit()

func _deniz() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8500, 6500)
	pm.subdivide_width = 1
	mi.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shader/deniz.gdshader")
	mi.material_override = sm
	mi.position.y = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _agac_mesh(cam: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	silindir(st, Vector3.ZERO, 0.18, 1.0, Color(0.32, 0.22, 0.14), 8)
	if cam:
		# Kademeli çam: dört kat, alttan üste daralan, tonu açılan
		koni(st, Vector3(0, 0.55, 0), 1.35, 1.7, Color(0.62, 0.74, 0.6), 12)
		koni(st, Vector3(0, 1.3, 0), 1.1, 1.6, Color(0.72, 0.84, 0.68), 12)
		koni(st, Vector3(0, 2.0, 0), 0.82, 1.45, Color(0.82, 0.92, 0.76), 12)
		koni(st, Vector3(0, 2.65, 0), 0.5, 1.15, Color(0.92, 1.0, 0.84), 10)
	else:
		# Yaprak kümesi: beş top, farklı tonlarda; dal görünsün diye gövde üstte de devam eder
		silindir(st, Vector3(0, 0.9, 0), 0.12, 0.9, Color(0.3, 0.21, 0.13), 6)
		kure(st, Vector3(0, 1.9, 0), 1.1, Color(0.78, 0.88, 0.68))
		kure(st, Vector3(0.6, 2.35, 0.25), 0.8, Color(0.95, 1.0, 0.8))
		kure(st, Vector3(-0.5, 2.25, -0.35), 0.78, Color(0.68, 0.8, 0.6))
		kure(st, Vector3(0.15, 2.75, -0.2), 0.7, Color(0.9, 0.98, 0.76))
		kure(st, Vector3(-0.35, 1.75, 0.55), 0.62, Color(0.6, 0.72, 0.52))
	return st.commit()

## Nehir köprüleri: tümü tek mesh, tek çizim çağrısı (mobil).
func _kopruler() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tahta := Color(0.42, 0.3, 0.18)
	var tas := Color(0.55, 0.52, 0.47)
	var adet := 0
	for k in K.kopruler():
		var a: Vector2 = k["a"]
		var b: Vector2 = k["b"]
		var uz := a.distance_to(b)
		var aci := -atan2(b.y - a.y, b.x - a.x)
		var ya := maxf(0.0, K.yukseklik(a.x, a.y))
		var yb := maxf(0.0, K.yukseklik(b.x, b.y))
		var m := Vector3((a.x + b.x) * 0.5, maxf(ya, yb) * 0.5 + 0.55, (a.y + b.y) * 0.5)
		var dik := Vector3(-(b.y - a.y), 0, b.x - a.x).normalized()
		kutu(st, m, Vector3(uz, 0.35, 2.6), tahta, aci)
		for s in [-1.0, 1.0]:
			kutu(st, m + dik * 1.2 * s + Vector3(0, 0.45, 0), Vector3(uz, 0.5, 0.18), tahta.darkened(0.2), aci)
		for s in [-0.5, 0.5]:
			var uc: Vector3 = m + Vector3(b.x - a.x, 0, b.y - a.y) * s
			kutu(st, uc - Vector3(0, 0.6, 0), Vector3(1.4, 1.4, 3.0), tas, aci)
		adet += 1
	if adet == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = renkli_malzeme()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Krallık sınırları: araziye yakın ince koyu şerit, tek mesh. Fetihle değişir; sahiplik imzası
## değişince yeniden kurulur (saniyede en çok bir denetim, ucuz).
var _sinir_mi: MeshInstance3D
var _sinir_imza := 0
var _sinir_denetim := 0.0

func _sinirlar() -> void:
	_sinir_imza = K.sinir_imzasi()
	var pr: PackedVector2Array = K.sinir_parcalari()
	if _sinir_mi == null:
		_sinir_mi = MeshInstance3D.new()
		_sinir_mi.material_override = renkli_malzeme()
		_sinir_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sinir_mi)
	if pr.is_empty():
		_sinir_mi.mesh = null
		return
	# Parça başına iki üçgen; yükseklik nokta başına bir kez hesaplanır
	var koseler := PackedVector3Array()
	var normaller := PackedVector3Array()
	var renkler := PackedColorArray()
	var renk := Color(0.32, 0.12, 0.1)
	for i in range(0, pr.size(), 2):
		var a: Vector2 = pr[i]
		var b: Vector2 = pr[i + 1]
		var yon := (b - a).normalized()
		var dik := Vector2(-yon.y, yon.x) * 0.24
		var ya := _sinir_yuksekligi(a)
		var yb := _sinir_yuksekligi(b)
		a -= yon * 0.1
		b += yon * 0.1
		var k0 := Vector3(a.x - dik.x, ya, a.y - dik.y)
		var k1 := Vector3(a.x + dik.x, ya, a.y + dik.y)
		var k2 := Vector3(b.x + dik.x, yb, b.y + dik.y)
		var k3 := Vector3(b.x - dik.x, yb, b.y - dik.y)
		for v in [k0, k3, k2, k0, k2, k1]:
			koseler.append(v)
			normaller.append(Vector3.UP)
			renkler.append(renk)
	var dizi := []
	dizi.resize(Mesh.ARRAY_MAX)
	dizi[Mesh.ARRAY_VERTEX] = koseler
	dizi[Mesh.ARRAY_NORMAL] = normaller
	dizi[Mesh.ARRAY_COLOR] = renkler
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi)
	_sinir_mi.mesh = am

var _sinir_h := {}

func _sinir_yuksekligi(p: Vector2) -> float:
	if not _sinir_h.has(p):
		_sinir_h[p] = maxf(0.0, K.yukseklik(p.x, p.y)) + 0.4
	return _sinir_h[p]

func _sinir_denetle(delta: float) -> void:
	_sinir_denetim -= delta
	if _sinir_denetim > 0.0:
		return
	_sinir_denetim = 1.0
	if K.sinir_imzasi() != _sinir_imza:
		_sinirlar()

func _agaclar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var cam_d: Array[Transform3D] = []
	var cam_r: Array[Color] = []
	var yap_d: Array[Transform3D] = []
	var yap_r: Array[Color] = []
	var oran := {"orman": 0.6, "dag": 0.28, "kiyi": 0.16, "ova": 0.022, "bozkir": 0.004, "kar": 0.05, "volkan": 0.015, "col": 0.0}
	var z: float = -K.YARI.y
	while z < K.YARI.y:
		var x: float = -K.YARI.x
		while x < K.YARI.x:
			var px: float = x + r.randf_range(-1.2, 1.2)
			var pz: float = z + r.randf_range(-1.2, 1.2)
			x += 2.6 * K.olcek
			var h: float = K.yukseklik(px, pz)
			if h < 0.5 or h > 11.0:
				continue
			var b: String = K._biyom(px, pz, h)
			var o: float = oran.get(b, 0.0)
			# Ormanlar öbek öbek
			var obek: float = Kampanya._n2.get_noise_2d(px * 1.5, pz * 1.5) * 0.5 + 0.5
			o *= smoothstep(0.3, 0.6, obek) * 1.8
			if r.randf() > o:
				continue
			var cam := b in ["dag", "kar", "kiyi"] or (b == "orman" and r.randf() < 0.55)
			var s := r.randf_range(0.8, 1.35)
			var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.9, 1.2), s)), Vector3(px, h - 0.2, pz))
			var renk := Color(0.22, 0.34, 0.18) * r.randf_range(0.8, 1.15)
			if b == "volkan":
				renk = Color(0.15, 0.13, 0.12)
			elif b == "bozkir" or b == "ova":
				renk = Color(0.3, 0.4, 0.18) * r.randf_range(0.85, 1.15)
			if cam:
				cam_d.append(t); cam_r.append(renk * 0.85)
			else:
				yap_d.append(t); yap_r.append(renk)
		z += 2.6 * K.olcek
	# Ağaçlar bölge bölge: tek örgü bütün haritayı kapladığında ekran dışındakiler de çiziliyordu
	for cesit in 2:
		var d: Array[Transform3D] = cam_d if cesit == 0 else yap_d
		var rr: Array[Color] = cam_r if cesit == 0 else yap_r
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shader/harita_agac.gdshader")
		m.set_shader_parameter("yaprak", load("res://assets/doga/dokular/forest_leaves_02_diff.jpg"))
		var orgu := _agac_mesh(cesit == 0)
		var bolgeler := {}
		for i in d.size():
			bolgeler.get_or_add(Vector2i((Vector2(d[i].origin.x, d[i].origin.z) / AGAC_BOLGE).floor()), []).append(i)
		for bolge in bolgeler:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = orgu
			mm.instance_count = bolgeler[bolge].size()
			for n in mm.instance_count:
				mm.set_instance_transform(n, d[bolgeler[bolge][n]])
				mm.set_instance_color(n, rr[bolgeler[bolge][n]])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = m
			mmi.add_to_group("harita_agac")
			# Telefonda ağaç gölgesi üçgeni ikiye katlar, bu uzaklıkta seçilmez
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Ayarlar.telefon() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mmi)

const AGAC_BOLGE := 45.0

# ---------------------------------------------------------------- yerleşimler

var _yerlesim_dugumleri := {}  # ad -> mesh, bütün etiketleri HaritaEtiketleri çizer
var _yer_v3_onbellek := {}  # ad -> Vector3; konum sabit, arazi gürültüsü her karede hesaplanmasın
var _sur_olcekleri := {}
var _surlar: Array = []  # [konum, yarıçap]

func yer_v3(y: Dictionary) -> Vector3:
	var p = _yer_v3_onbellek.get(y["ad"])
	if p == null:
		p = _v3(y["konum"])
		_yer_v3_onbellek[y["ad"]] = p
	return p

func nokta_v3(q: Vector2) -> Vector3:
	if not _yer_v3_onbellek.has(q):
		_yer_v3_onbellek[q] = _v3(q)
	return _yer_v3_onbellek[q]

func _yerlesimleri_yenile() -> void:
	_yerlesimler()

func _yerlesimler() -> void:
	for n in _yerlesim_dugumleri.values():
		n.queue_free()
	_yerlesim_dugumleri.clear()
	_yer_v3_onbellek.clear()
	_sur_olcekleri = Mimari.olcekler(K.yerlesimler)
	_surlar.clear()
	for y in K.yerlesimler:
		if _sur_olcekleri.has(y["ad"]):
			_surlar.append([y["konum"], Mimari.DIS_R[y["tur"]] * _sur_olcekleri[y["ad"]]])
	for y in K.yerlesimler:
		_yerlesim_kur(y)

## Fetihte yalnız el değiştiren yerleşim yeniden kurulur (tümünü kurmak oyunu duraksatıyordu).
func _yerlesim_yenile(y: Dictionary) -> void:
	if _yerlesim_dugumleri.has(y.ad):
		_yerlesim_dugumleri[y.ad].queue_free()
	_yerlesim_kur(y)

func _yerlesim_kur(y: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	var olcekler := _sur_olcekleri
	var surlar := _surlar
	r.seed = hash(y["ad"])
	var kr: Dictionary = K.kr(y["krallik"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var renk: Color = Color(0.5, 0.5, 0.52) if y.get("bagimsiz", false) else kr["renk"]
	var konum: Vector2 = y["konum"]
	var taban_y := _v3(konum).y
	var olcek_var := olcekler.has(y["ad"])
	var olcek: float = olcekler.get(y["ad"], 1.0)
	Mimari.kur(st, y["tur"], K.bolge(konum.x, konum.y), renk, r, func(p: Vector2) -> bool: return _ev_uygun(konum + p * olcek, taban_y) and (olcek_var or _sur_disi(konum + p, surlar, 1.5)))
	if y["tur"] == "koy":
		# Tarlalar
		for i in 4:
			var a := r.randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * r.randf_range(7.0, 10.0)
			var tarla := Color(0.5, 0.45, 0.22) if i % 2 == 0 else Color(0.32, 0.38, 0.17)
			if not _tarla_uygun(konum + Vector2(p.x, p.z)) or not _sur_disi(konum + Vector2(p.x, p.z), surlar, 3.0):
				continue
			kutu(st, p + Vector3(0, -0.12, 0), Vector3(r.randf_range(3.5, 5.5), 0.4, r.randf_range(2.5, 4.0)), tarla, a)
	# Sancak
	var bh := 9.0 if y["tur"] == "sehir" else 8.0
	kutu(st, Vector3(0, bh * 0.5, 0) + (Vector3(0, 0, 0) if y["tur"] != "koy" else Vector3(0, -2, 0)), Vector3(0.18, bh, 0.18), Color(0.3, 0.22, 0.15))
	kutu(st, Vector3(1.3, bh - 1.0 - (2.0 if y["tur"] == "koy" else 0.0), 0), Vector3(2.4, 1.5, 0.08), renk)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = yapi_malzemesi()
	var p3 := yer_v3(y)
	mi.position = p3 - Vector3(0, 0.3, 0)
	mi.scale = Vector3.ONE * olcek
	add_child(mi)
	_yerlesim_dugumleri[y["ad"]] = mi

## Tarla suya, nehre ve köprü başına taşmaz.
func _tarla_uygun(p: Vector2) -> bool:
	if K.yukseklik(p.x, p.y) < 0.4 or K.nehir_uzakligi(p) < 5.0:
		return false
	for k in K.kopruler():
		if (k["orta"] as Vector2).distance_to(p) < 9.0:
			return false
	return true

## Köy evi ve tarlası komşu şehrin surlarına girmez.
static func _sur_disi(p: Vector2, surlar: Array, pay: float) -> bool:
	for s in surlar:
		if p.distance_to(s[0]) < s[1] + pay:
			return false
	return true

## Ev suya konmaz, yerleşim zemininden çok alçakta havada kalmaz.
func _ev_uygun(p: Vector2, taban_y: float) -> bool:
	var h: float = K.yukseklik(p.x, p.y)
	return h > 0.3 and taban_y - h < 1.6

# ---------------------------------------------------------------- geometri yardımcıları

static func _yuz(st: SurfaceTool, v: Array, renk: Color, merkez: Vector3) -> void:
	# v: dörtgen ya da üçgen (sıralı). Normal dışa baksın.
	var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0]).normalized()
	if n.is_zero_approx() and v.size() > 3:  # küre tepesinde ilk iki köşe aynıdır
		n = (v[2] - v[0]).cross(v[3] - v[0]).normalized()
	var orta := Vector3.ZERO
	for q in v:
		orta += q
	orta /= v.size()
	# Çizici ön yüzü saat yönündeki köşe sırasından tanır; ters sıra ışığı arkadan aldırıyordu.
	var ters := n.dot(orta - merkez) >= 0.0
	if not ters:
		n = -n
	var uclu := [[0, 1, 2]] if v.size() == 3 else [[0, 1, 2], [0, 2, 3]]
	if ters:
		uclu = [[0, 2, 1]] if v.size() == 3 else [[0, 2, 1], [0, 3, 2]]
	for u in uclu:
		for k in u:
			st.set_color(renk)
			st.set_normal(n)
			st.add_vertex(v[k])

static func kutu(st: SurfaceTool, m: Vector3, b: Vector3, renk: Color, aci := 0.0) -> void:
	var bs := Basis(Vector3.UP, aci)
	var h := b * 0.5
	var k := []
	for i in 8:
		k.append(m + bs * Vector3(h.x * (1 if i & 1 else -1), h.y * (1 if i & 2 else -1), h.z * (1 if i & 4 else -1)))
	for y in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		_yuz(st, [k[y[0]], k[y[1]], k[y[2]], k[y[3]]], renk, m)

static func prizma(st: SurfaceTool, taban: Vector3, b: Vector3, renk: Color, aci := 0.0) -> void:
	var bs := Basis(Vector3.UP, aci)
	var hx := b.x * 0.5
	var hz := b.z * 0.5
	var a := [taban + bs * Vector3(-hx, 0, -hz), taban + bs * Vector3(hx, 0, -hz), taban + bs * Vector3(hx, 0, hz), taban + bs * Vector3(-hx, 0, hz)]
	var t0 := taban + bs * Vector3(0, b.y, -hz)
	var t1 := taban + bs * Vector3(0, b.y, hz)
	var m := taban + Vector3(0, b.y * 0.3, 0)
	_yuz(st, [a[0], a[1], t0], renk.darkened(0.1), m)
	_yuz(st, [a[3], a[2], t1], renk.darkened(0.1), m)
	_yuz(st, [a[0], t0, t1, a[3]], renk, m)
	_yuz(st, [a[1], t0, t1, a[2]], renk, m)

static func silindir(st: SurfaceTool, taban: Vector3, r: float, h: float, renk: Color, n := 8) -> void:
	var m := taban + Vector3(0, h * 0.5, 0)
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		var p0 := taban + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := taban + Vector3(cos(a1) * r, 0, sin(a1) * r)
		_yuz(st, [p0, p1, p1 + Vector3(0, h, 0), p0 + Vector3(0, h, 0)], renk, m)
		_yuz(st, [taban + Vector3(0, h, 0), p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)], renk.lightened(0.05), m)

static func koni(st: SurfaceTool, taban: Vector3, r: float, h: float, renk: Color, n := 8) -> void:
	var tepe := taban + Vector3(0, h, 0)
	var m := taban + Vector3(0, h * 0.3, 0)
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		var p0 := taban + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := taban + Vector3(cos(a1) * r, 0, sin(a1) * r)
		_yuz(st, [p0, p1, tepe], renk * (0.9 + 0.1 * cos(a0 - 0.8)), m)
		_yuz(st, [p0, p1, taban], renk.darkened(0.3), m + Vector3(0, 1, 0))

static func kure(st: SurfaceTool, m: Vector3, r: float, renk: Color) -> void:
	var halka := 4
	var dilim := 7
	for j in halka:
		var t0 := PI * j / halka
		var t1 := PI * (j + 1) / halka
		for i in dilim:
			var a0 := TAU * i / dilim
			var a1 := TAU * (i + 1) / dilim
			var v := [
				m + Vector3(sin(t0) * cos(a0), cos(t0), sin(t0) * sin(a0)) * r,
				m + Vector3(sin(t0) * cos(a1), cos(t0), sin(t0) * sin(a1)) * r,
				m + Vector3(sin(t1) * cos(a1), cos(t1), sin(t1) * sin(a1)) * r,
				m + Vector3(sin(t1) * cos(a0), cos(t1), sin(t1) * sin(a0)) * r,
			]
			_yuz(st, v, renk * (0.8 + 0.2 * cos(t0)), m)

# ---------------------------------------------------------------- ordular

func _figurleri_esle() -> void:
	var var_olan := {}
	for o in K.ordular:
		var_olan[o["id"]] = true
		if o.get("durum", "") == "yenik":
			if _figurler.has(o["id"]):
				_figurler[o["id"]].visible = false
			continue
		if _figurler.has(o["id"]) and _figurler[o["id"]].kurulu_renk != K.renk(o):  # saf değiştiren ordunun sancağı da değişir
			_figurler[o["id"]].queue_free()
			_figurler.erase(o["id"])
		if not _figurler.has(o["id"]):
			var f := HaritaOrdu.new()
			f.id = o["id"]
			add_child(f)
			f.global_position = _v3(o["konum"])
			f.kur(K.model(o), K.renk(o))
			f.kurulu_renk = K.renk(o)
			_figurler[o["id"]] = f
	for id in _figurler.keys():
		if not var_olan.has(id):
			_figurler[id].queue_free()
			_figurler.erase(id)

func _yerlesimde(p: Vector2) -> bool:
	for y in K.yerlesimler:
		if (y["konum"] as Vector2).distance_squared_to(p) < 64.0:
			return true
	return false

# ---------------------------------------------------------------- zaman ve yapay zekâ

func _cek(ad: String) -> void:
	get_viewport().get_texture().get_image().save_png(_test_dizin + "/" + ad + ".png")
	print("cekim ", ad)

## Otomatik test: başlangıç ekranı, genel ve yakın görünüm, yürüyüş, karşılaşma penceresi
func _test(delta: float) -> void:
	_test_sure += delta
	var adimlar := [1.5, 3.5, 5.5, 7.5, 9.5, 16.0, 18.0, 20.0, 22.0, 24.0, 26.0, 28.0, 30.0, 32.0, 34.0, 36.0, 38.0, 40.0, 42.0, 45.0, 47.0, 49.0, 51.0, 53.0, 55.0, 57.0, 59.0, 61.0, 63.0, 64.5, 66.0, 67.5, 69.0, 70.5, 72.0, 73.5, 75.0, 76.5]
	if _test_adim >= adimlar.size() or _test_sure < adimlar[_test_adim]:
		return
	match _test_adim:
		0:
			_cek("h0_baslangic")
			_arayuz._krallik_sec()
		1:
			_cek("h1_krallik")
			_arayuz._pencere_kapat()
			yeni_oyun("lord", 7)
			mesafe = 120.0
		2:
			_cek("h2_genel")
			mesafe = 45.0
		3:
			_cek("h3_yakin")
			mesafe = 260.0
		4:
			_cek("h4_uzak")
			mesafe = 80.0
			# En yakın haydutlara doğru yürü
			var en := {}
			for d in K.ordular:
				if d["tur"] == "haydut" and (en.is_empty() or (d["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) < (en["konum"] as Vector2).distance_to(K.oyuncu()["konum"])):
					en = d
			_hedef_ordu = en["id"]
			_yeni_emir = true
		5:
			_cek("h5_yuruyus")
			var en := {}
			for d in K.ordular:
				if d["tur"] == "haydut":
					en = d
					break
			_karsilasma(en)
		6:
			_cek("h6_karsilasma")
			_arayuz._pencere_kapat()
			var dost: Array = K.yerlesimler.filter(func(y): return y["krallik"] == 7 and y["tur"] == "sehir")
			_arayuz.yerlesim_ac(dost[0])
		7:
			_cek("h7_yerlesim")
			var dost: Array = K.yerlesimler.filter(func(y): return y["krallik"] == 7 and y["tur"] == "sehir")
			_arayuz._asker_penceresi(dost[0])
		8:
			_cek("h8_asker")
			K.oyuncu()["tecrube"]["piyade"] = 30.0
			_arayuz._ordu_penceresi()
		9:
			_cek("h9_ordu")
			var dost: Array = K.yerlesimler.filter(func(y): return y["krallik"] == 7 and y["tur"] == "sehir")
			K.altin = 9000
			K.mal_al(dost[0], "kumas", 5)
			K.mal_al(dost[0], "tahil", 3)
			_arayuz._pazar_penceresi(dost[0])
		10:
			_cek("h10_pazar")
			var dost: Array = K.yerlesimler.filter(func(y): return y["krallik"] == 7 and y["tur"] == "sehir")
			_arayuz._atolye_penceresi(dost[0])
		11:
			_cek("h11_atolye")
			var dost: Array = K.yerlesimler.filter(func(y): return y["krallik"] == 7 and y["tur"] == "sehir")
			print("atolye: ", K.atolye_kur(dost[0], "dokuma"), " kervan: ", K.kervan_kur(dost[0]), " ", K.kervan_kur(dost[1]))
			_arayuz._pencere_kapat()
			var a0: int = K.altin
			# 10 gün simüle et: kervanlar yürüsün, pazar ve atölye çalışsın
			for i in 1200:
				var dt_h := 0.2
				K.saat_ekle(dt_h)
				for d in K.ordular.duplicate():
					if d["tur"] != "oyuncu":
						_yz(d, dt_h, i % 5 == 0)
				_carpismalar()
				if not _arayuz.pencere_acik():
					pass
				_arayuz._pencere_kapat()
			print("10 gün: altın ", a0, " -> ", K.altin, " kervanlar: ", K.kervanlar().map(func(k): return "%s kar=%d yuk=%s hedef=%s" % [k["ad"], k["kar"], k["yuk"], k.get("hedef_yer", "")]))
			print("haberler: ", K.olaylar, " atolye_son=", dost[0].get("atolye_son"), " kar=", K.atolye_kar(dost[0], "dokuma"))
			_arayuz.yerlesim_ac(dost[0])
		12:
			_cek("h12_sehir")
			_arayuz._krallik_penceresi()
		13:
			_cek("h13_krallik")
			# Bağımsız olarak görüşme ekranı
			K.statu = "bagimsiz"
			K.oyuncu_krallik = -1
			K.un = 60
			K.iliski[2] = 15
			_arayuz._krallik_gorusme(2, {})
		14:
			_cek("h14_gorusme")
			print("parali: ", K.parali_ol(2), " statu=", K.statu, " ucret=", K.parali_ucret())
			print("vasal: ", K.vasal_ol(2), " statu=", K.statu, " krallik=", K.oyuncu_krallik)
			print("ayril: ", K.ayril(), " statu=", K.statu)
			# 60 gün diplomasi simülasyonu
			print("savaslar once: ", K.savaslar)
			for i in 3000:
				var dt_h := 0.5
				K.saat_ekle(dt_h)
				for d in K.ordular.duplicate():
					if d["tur"] != "oyuncu":
						_yz(d, dt_h, i % 2 == 0)
				_carpismalar()
				_arayuz._pencere_kapat()
			print("savaslar sonra: ", K.savaslar, " yikik=", K.yikik)
			for k in 8:
				print(K.kr(k)["ad"], " toprak=", K.yerlesimler.filter(func(y): return y["krallik"] == k).size())
			print("haberler: ", K.olaylar)
			_yerlesimleri_yenile()
			_arayuz._krallik_penceresi()
		15:
			_cek("h15_sonra")
			# Kral ol, yoldaş al, lord yap
			if K.statu != "kral":
				var y0: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "kale")[0]
				y0["sahip"] = "Sen"
				K.krallik_kur("Deneme Beyliği")
				y0["krallik"] = K.OYUNCU_K
			var kendi: Array = K.yerlesimler.filter(func(y): return y["krallik"] == K.OYUNCU_K)
			if kendi.is_empty() or kendi.filter(func(y): return y["sahip"] == "Sen").is_empty():
				var y1: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir")[3]
				y1["krallik"] = K.OYUNCU_K
				y1["sahip"] = "Sen"
			K.altin = 9000
			var sehir: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir")[0]
			sehir.erase("yoldas")
			sehir["yoldas"] = K._yeni_yoldas()
			print("yoldas: ", K.yoldas_al(sehir), " ", K.yoldaslar)
			var verilecek: Dictionary = K.yerlesimler.filter(func(y): return y["sahip"] == "Sen" and y["krallik"] == K.OYUNCU_K)[0]
			print("lord_yap: ", K.lord_yap(0, verilecek), " lordlarim=", K.lordlarim().size())
			var lord: Dictionary = K.lordlarim()[0]
			lord["emir"] = "takip"
			# Bir düşman lordunu esir al
			var dl: Dictionary = K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] != K.OYUNCU_K and x["lord_no"] != 0 and x["durum"] != "yenik")[0]
			K.yenildi(dl)
			K.esir_al(dl)
			print("esirler=", K.esirler().size(), " ikna: '", K.esir_ikna(dl), "' lordlarim=", K.lordlarim().size())
			for i in 200:
				var dt_h := 0.3
				K.saat_ekle(dt_h)
				for d in K.ordular.duplicate():
					if d["tur"] != "oyuncu":
						_yz(d, dt_h, i % 2 == 0)
				_arayuz._pencere_kapat()
			print("takip mesafesi: ", (lord["konum"] as Vector2).distance_to(K.oyuncu()["konum"]), " durum=", lord["durum"], " yol=", lord["yol"].size(), " lord=", lord["konum"], " oyuncu=", K.oyuncu()["konum"], " test_yol=", K.yol_bul(lord["konum"], K.oyuncu()["konum"]).size(), " gecilir=", K.gecilir_mi(K.oyuncu()["konum"]))
			_yerlesimleri_yenile()
			_arayuz._lordlar_penceresi()
		16:
			_cek("h16_lordlar")
			_arayuz._lord_emir_penceresi(K.lordlarim()[0])
		17:
			_cek("h17_emir")
			var sehir: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir" and y["krallik"] != K.OYUNCU_K)[1]
			_arayuz._taverna_penceresi(sehir)
		18:
			_cek("h18_taverna")
			_arayuz.karakter_penceresi()
		19:
			_cek("h19_karakter")
			K.odak_puan = 2
			K.ozellik_puan = 1
			K.yetenek["tek_el"] = 82
			K.perk_sec("tek_el", 0, 1)
			K.yetenek_kazan("tek_el", 120.0)
			_arayuz._yetenek_penceresi()
		20:
			_cek("h20_yetenek")
			K.altin = 3000
			var sh: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir")[0]
			_arayuz.envanter_penceresi(sh, "dukkan")
		21:
			_cek("h21_silahci")
			var sh2: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir")[0]
			_arayuz._turnuva_penceresi(sh2)
		22:
			_cek("h22_turnuva")
			_arayuz._pencere_kapat()
			mesafe = 70.0
			takip_et = true
			var dost: Array = K.yerlesimler.filter(func(y): return y["tur"] == "sehir")
			dost.sort_custom(func(a, b): return (a["konum"] as Vector2).distance_to(K.oyuncu()["konum"]) < (b["konum"] as Vector2).distance_to(K.oyuncu()["konum"]))
			_arayuz.bilgi_karti(dost[0], true, get_viewport().get_visible_rect().size * 0.5)
		23:
			_cek("h23_kart_yer")
			var en := {}
			for d in K.ordular:
				if d["tur"] == "lord":
					en = d
					break
			_arayuz.bilgi_karti(en, false, get_viewport().get_visible_rect().size * Vector2(0.3, 0.5))
		24:
			_cek("h24_kart_ordu")
			_arayuz.kart_kapat()
			_arayuz.ipucu_goster("altin", _arayuz._durum["altin"][0])
		25:
			_cek("h25_ipucu")
			K.haber("Gün 3: Karvhal, Sereth'e savaş ilan etti.")
			K.haber("Gün 4: Aldrenor ile Tuvrak barış yaptı.")
			_arayuz.gunluk_penceresi()
		26:
			_cek("h26_gunluk")
			var y0: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "kale")[0]
			y0["sahip"] = "Sen"
			K.oyuncu()["konum"] = y0["konum"] + Vector2(0, 4)
			K.oyuncu()["birlik"] = {"piyade": 9, "okcu": 5, "suvari": 3, "atli_okcu": 0}
			K.kademe_esitle(K.oyuncu())
			K.oyuncu()["kademe"]["piyade"] = [4, 3, 2]
			K.oyuncu()["tecrube"]["piyade"] = 12.0
			_arayuz._ordu_penceresi()
		27:
			_cek("h27_ordu_garnizon")
			for id in ["kilic", "pul_zirh", "uzun_yay", "savas_ati", "zincir_eldiven", "agir_kilic"]:
				K.esya_ekle(id)
			_arayuz.envanter_penceresi()
		28:
			_cek("h28_envanter")
			Ansiklopedi.git(_arayuz, "krallik", 3)
		29:
			_cek("h29_ans_krallik")
			Ansiklopedi.git(_arayuz, "lord", K.LORDLAR[0][0])
		30:
			_cek("h30_ans_lord")
			Ansiklopedi.git(_arayuz, "yerlesim", K.yerlesimler[12]["ad"])
		31:
			_cek("h31_ans_yerlesim")
			Ansiklopedi.git(_arayuz, "asker", "piyade")
		32:
			_cek("h32_ans_asker")
			var sh2: Dictionary = K.yerlesimler.filter(func(y): return y["tur"] == "sehir")[1]
			K.altin += 3000
			K.kervan_kur(sh2)
			Klan.ac(_arayuz, "uyeler")
		33:
			_cek("h33_klan_uyeler")
			Klan.ac(_arayuz, "ordular")
		34:
			_cek("h34_klan_ordular")
			Klan.ac(_arayuz, "topraklar")
		35:
			_cek("h35_klan_topraklar")
			Klan.ac(_arayuz, "gelir")
		36:
			_cek("h36_klan_gelir")
			Klan.ac(_arayuz, "krallik")
		37:
			_cek("h37_klan_krallik")
			get_tree().quit()
	_test_adim += 1

var _pencere_vardi := false

## 1.1: dibe vuran oyuncuya dönenler (toparlanma.gd). Açık pencere varsa yalnız haber satırı kalır.
func toparlanma_goster(metin: String) -> void:
	if _arayuz != null and not _arayuz.pencere_acik():
		zaman_hizi = 0
		_arayuz.bilgi_goster(metin)

func _notification(o: int) -> void:
	if o in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready() and K != null and K.aktif and not K.ordular.is_empty():
		K.kaydet()

func _process(delta: float) -> void:
	if _test_dizin != "":
		_test(delta)
	if not K.aktif or K.ordular.is_empty():
		return
	# Zaman dururken yapılan alışveriş de kalsın: pencere kapanınca kaydet
	var pencere := _arayuz.pencere_acik()
	if _pencere_vardi and not pencere:
		_kayit_sayac = 0.0
		K.kaydet()
	_pencere_vardi = pencere
	_sinir_denetle(delta)
	var o: Dictionary = K.oyuncu()
	if _yeni_emir and not duraklat:
		_yeni_emir = false
		if zaman_hizi == 0 and (not o["yol"].is_empty() or _hedef_ordu >= 0):
			zaman_hizi = 1
	var akiyor: bool = not duraklat and zaman_hizi > 0
	if akiyor:
		var dt_h: float = delta * K.SAAT_HIZI * zaman_hizi
		K.saat_ekle(dt_h)
		_oyuncu_yuru(o, dt_h)
		if K.Kusatma.etkin():
			_kusatma_adimi(dt_h)
		K.Kusatma.savunma_denetle()
		_kesif_adimi(o, dt_h)
		_karar_sayac += dt_h
		var karar := _karar_sayac >= 1.0
		if karar:
			_karar_sayac = 0.0
		for d in K.ordular.duplicate():
			if d["tur"] != "oyuncu":
				_yz(d, dt_h, karar)
		if not _arayuz.pencere_acik():  # bu karede açılan olay penceresi ezilmesin
			_carpismalar()
		_kayit_sayac += delta
		if _kayit_sayac > 8.0:
			_kayit_sayac = 0.0
			K.kaydet()
	_saati_uygula()
	# Görünüm
	if takip_et:
		odak = odak.lerp(_v3(o["konum"]), minf(1.0, delta * 4.0))
	_kamera_guncelle()
	_gorus_sayac -= delta
	if _gorus_sayac <= 0.0:
		_gorus_sayac = 0.25
		_noktalari_ciz()  # onarılan kule, yıkılan kamp; liste aynıysa bir şey yapmaz
		_gorunen = K.Kesif.gorunen_ordular()
		if _hedef_ordu >= 0 and not _gorunen.has(_hedef_ordu):
			_hedef_ordu = -1  # iz kayboldu: son görülen yere kadar gider
			_arayuz.kisa_mesaj("Ordu gözden kayboldu")
	_figurleri_esle()
	var yakin_esik := 180.0
	for d in K.ordular:
		if not _figurler.has(d["id"]) or d.get("durum", "") == "yenik":
			continue
		var f: HaritaOrdu = _figurler[d["id"]]
		# Sis altındaki ordular simülasyonda yürür. Görseli bir kez uyutmak yeter.
		if not _gorunen.has(d["id"]):
			if f.visible:
				f.visible = false
				f.guncelle(f.global_position, false, delta)
			continue
		var p := _v3(d["konum"])
		if not f.visible:
			f.global_position = p  # sis kalkınca eski noktadan sıçrama animasyonu olmasın
		var iceride := false
		if d["tur"] == "lord" and d["yol"].is_empty():
			if f.durak != d["konum"]:  # aynı yerde beklerken 215 yerleşimi her karede tarama
				f.durak = d["konum"]
				f.durak_iceride = _yerlesimde(d["konum"])
			iceride = f.durak_iceride and d.get("durum", "") != "kusat"
		f.visible = not iceride
		f.guncelle(p, not iceride and kamera.global_position.distance_to(p) < yakin_esik, delta)
	_hedef_isareti.visible = not o["yol"].is_empty()
	if _hedef_isareti.visible:
		var son: Vector2 = o["yol"][o["yol"].size() - 1]
		_hedef_isareti.position = _v3(son) + Vector3(0, 0.3, 0)
		_hedef_isareti.rotate_y(delta)

func _yuru(o: Dictionary, mesafe_: float) -> void:
	var yol: PackedVector2Array = o["yol"]
	while mesafe_ > 0.0 and not yol.is_empty():
		var hedef := yol[0]
		var fark: Vector2 = hedef - o["konum"]
		var d := fark.length()
		if d <= mesafe_:
			o["konum"] = hedef
			mesafe_ -= d
			yol.remove_at(0)
		else:
			o["konum"] = o["konum"] + fark / d * mesafe_
			mesafe_ = 0.0
	o["yol"] = yol

var _gorunen := {}
var _durak := Vector2.INF
var _durak_iceride := false
var _gorus_sayac := 0.0
var _kesif_saat := 0.0
var _kesif_konum := Vector2.INF
var _kesif_gozcu := -1000.0
var _hedef_nokta := {}  # {"nokta": ...} ya da {"kamp": ...}
var _sis_mi: MeshInstance3D
var _sis_doku: ImageTexture
var _nokta_mi: MeshInstance3D
var _nokta_imza := -1
const KesifArayuz := preload("res://kod/kampanya/kesif_arayuz.gd")
const IslerArayuz := preload("res://kod/kampanya/isler_arayuz.gd")
const HikayeArayuz := preload("res://kod/kampanya/hikaye_arayuz.gd")
const ZaferArayuz := preload("res://kod/kampanya/zafer_arayuz.gd")
const ImparatorlukArayuz := preload("res://kod/kampanya/imparatorluk_arayuz.gd")
const KanunArayuz := preload("res://kod/kampanya/kanun_arayuz.gd")

## Keşif: yürüdükçe sis açılır, saat başı iz ve olay denetlenir, kampta dinlenilir.
func _kesif_adimi(o: Dictionary, dt_h: float) -> void:
	var Kesif = K.Kesif
	if not o["yol"].is_empty() and Kesif.hal() != "":
		Kesif.hal_sec("")
	Kesif.dinlen(dt_h)
	var yuruyor: bool = not o["yol"].is_empty()
	if not yuruyor and _durak != o["konum"]:  # dururken 215 yerleşimi her karede tarama
		_durak = o["konum"]
		_durak_iceride = _yerlesimde(_durak)
	K.Ikmal.yuru(dt_h, yuruyor, K.biyom(o["konum"].x, o["konum"].y) if yuruyor else "ova", not yuruyor and _durak_iceride, Kesif.hal() == "kamp")
	var p: Vector2 = o["konum"]
	# Gözcüler yerinde bekler: yola çıktıkları anda bir kez işlemek yeter
	var gozcu := float(Kesif.durum().get("gozcu", -1000.0)) if Kesif.gozcu_kalan() > 0.0 else -1000.0
	if p.distance_squared_to(_kesif_konum) > 4.0 or gozcu != _kesif_gozcu:
		_kesif_gozcu = gozcu
		_kesif_konum = p
		var bulunan: Array = Kesif.guncelle()
		_sis_guncelle()
		_noktalari_ciz()
		var iz: String = Kesif.iz_oku()
		var satir: Array[String] = []
		if not bulunan.is_empty():
			satir.append("Bulundu: " + ", ".join(bulunan.slice(0, 2)))
		if iz != "":
			satir.append(iz)
		if not satir.is_empty():
			_arayuz.kisa_mesaj("\n".join(satir), 4.5)
	_kesif_saat += dt_h
	if _kesif_saat >= 1.0:
		_kesif_saat = 0.0
		Kesif.iz_birak()
		if not _arayuz.pencere_acik():
			var hikaye: String = K.Hikaye.denetle()
			var is_karari: Dictionary = K.Isler.karar_bekleyen()
			var duyuru: bool = K.Zafer.bekleyen() != "" or K.Imparatorluk.sorulacak() >= 0  # olay ve kervan zarı boşa atılmasın
			var e: Dictionary = Kesif.olay_denetle(not o["yol"].is_empty()) if hikaye == "" and is_karari.is_empty() and not duyuru else {}
			var tuccar: Dictionary = K.Kanun.kervan_gecti() if e.is_empty() and hikaye == "" and is_karari.is_empty() and not duyuru else {}
			if K.Zafer.bekleyen() != "":
				zaman_hizi = 0
				ZaferArayuz.kutla(_arayuz)
			elif K.Imparatorluk.sorulacak() >= 0:
				zaman_hizi = 0
				ImparatorlukArayuz.talep_ac(_arayuz, K.Imparatorluk.sorulacak())
			elif not is_karari.is_empty() and hikaye in ["", "adim"]:
				zaman_hizi = 0
				IslerArayuz.karar(_arayuz, is_karari)
			elif hikaye != "":
				if hikaye != "adim":
					zaman_hizi = 0
				HikayeArayuz.ac(_arayuz, hikaye)
			elif not e.is_empty():
				zaman_hizi = 0  # yürüyüş emri durur ama silinmez: olaydan sonra kaldığı yerden sürer
				KesifArayuz.olay_ac(_arayuz, e)
			elif not tuccar.is_empty():
				zaman_hizi = 0
				KanunArayuz.kervan(_arayuz, tuccar)
			else:
				var sira: Dictionary = K.Yoldas.oyku_sirasi()
				if not sira.is_empty() and randf() < 0.12:
					zaman_hizi = 0
					KesifArayuz.yoldas_ac(_arayuz, sira)
	if not _hedef_nokta.is_empty() and o["yol"].is_empty() and not _arayuz.pencere_acik():  # açık kutlama ya da olay ezilmesin
		var h := _hedef_nokta
		_hedef_nokta = {}
		zaman_hizi = 0
		if h.has("durak"):
			if o.konum.distance_to(h.durak.konum) <= 5.0:
				K.yol_agi.pencere(_arayuz, h.durak)
		elif h.has("nokta"):
			KesifArayuz.nokta_ac(_arayuz, h["nokta"])
		elif h.has("siginak"):
			KanunArayuz.siginak_ac(_arayuz)
		elif K.Kesif.kamp_yasiyor(h["kamp"]["no"]):
			KesifArayuz.kamp_ac(_arayuz, h["kamp"])

## Bilinmeyen toprakların üstünde ince sis: tek dörtgen, ızgaradan üretilen küçük doku.
func _sis_guncelle() -> void:
	if _sis_mi == null:
		_sis_mi = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = K.YARI * 2.0
		_sis_mi.mesh = pm
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shader/harita_sis.gdshader")
		_sis_mi.material_override = sm
		sm.render_priority = -1
		_sis_mi.position.y = 9.0  # derinlik sınaması kapalı: yüksek dağlar sisten taşmaz
		_sis_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sis_mi)
	var b: Vector2i = K.Kesif.izgara()
	var s: PackedByteArray = K.Kesif._sis().duplicate()
	for i in s.size():
		s[i] = 255 if s[i] != 0 else 0
	var im := Image.create_from_data(b.x, b.y, false, Image.FORMAT_L8, s)
	if _sis_doku == null:
		_sis_doku = ImageTexture.create_from_image(im)
		(_sis_mi.material_override as ShaderMaterial).set_shader_parameter("bilinen", _sis_doku)
		_sis_isigi()
	else:
		_sis_doku.update(im)

func _sis_isigi() -> void:
	if _sis_mi != null:
		# Sis ışıktan etkilenmez ama pozlamadan etkilenir: gece artan pozlamayı geri al, alacakaranlıkta parlamasın
		var kat: float = _isik.ortam.tonemap_exposure / _isik.ilk_poz
		(_sis_mi.material_override as ShaderMaterial).set_shader_parameter("isik", sis_parlakligi(kat))

## Pozlama katına göre sis rengi çarpanı (gündüz 1, gece 0,2)
static func sis_parlakligi(kat: float) -> float:
	return remap(clampf(kat, 1.0, GECE_POZ), 1.0, GECE_POZ, 1.0, 0.8) / maxf(kat, 1.0)

const GECE_POZ := 4.0

var bilinen_duraklar: Array = []

## Bilinen kalıntılar ve kamplar tek mesh; yalnız liste değişince kurulur.
func _noktalari_ciz() -> void:
	bilinen_duraklar = K.yol_agi.bilinen()
	var nl: Array = K.Kesif.bilinen_noktalar()
	var kl: Array = K.Kesif.bilinen_kamplar()
	var ku := []
	for y in K.yerlesimler:
		if y.has("abluka") and not K.Kusatma.abluka(y).is_empty() and K.Kesif.biliniyor(y["konum"]):
			ku.append(y)
	var sg: Dictionary = K.Kanun.siginak()
	var imza := hash([bilinen_duraklar, sg.get("konum"), sg.get("seviye"), ku.map(func(y): return y["ad"]), nl.map(func(n): return [n["no"], K.Kesif.nokta_secildi(n)]), kl.map(func(k): return k["no"])])
	if imza == _nokta_imza:
		return
	_nokta_imza = imza
	if _nokta_mi == null:
		_nokta_mi = MeshInstance3D.new()
		_nokta_mi.material_override = renkli_malzeme()
		add_child(_nokta_mi)
	if bilinen_duraklar.is_empty() and nl.is_empty() and kl.is_empty() and ku.is_empty() and sg.is_empty():
		_nokta_mi.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tas := Color(0.56, 0.54, 0.5)
	var tahta := Color(0.36, 0.26, 0.17)
	for durak in bilinen_duraklar:
		K.YolAgi.model(st, nokta_v3(durak.konum), durak.tur)
	for n in nl:
		var m := _v3(n["konum"])
		match n["tur"]:
			"hoyuk":
				koni(st, m, 3.2, 2.2, Color(0.4, 0.44, 0.24), 10)
			"magara", "maden":
				kure(st, m + Vector3(0, 0.6, 0), 2.2, Color(0.38, 0.36, 0.35))
				kutu(st, m + Vector3(0, 0.8, 2.0), Vector3(1.4, 1.8, 0.8), Color(0.08, 0.07, 0.07))
			"kule":
				silindir(st, m, 1.3, 4.6 if K.Kesif.durum()["nokta"][n["no"]].get("secim", -1) == 0 else 2.6, tas, 8)
			"gemi":
				kutu(st, m + Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 5.0), tahta, 0.6)
				kutu(st, m + Vector3(0, 2.0, 0), Vector3(0.2, 3.4, 0.2), tahta, 0.6)
			"koru":
				for i in 5:
					var a := i * TAU / 5.0
					silindir(st, m + Vector3(cos(a), 0, sin(a)) * 1.8, 0.3, 2.4, tahta, 5)
					kure(st, m + Vector3(cos(a) * 1.8, 3.4, sin(a) * 1.8), 1.4, Color(0.2, 0.36, 0.16))
			"savas_alani":
				for i in 6:
					kutu(st, m + Vector3(sin(i * 2.1) * 2.0, 0.8, cos(i * 1.7) * 2.0), Vector3(0.12, 1.8, 0.12), tahta, i * 0.8)
			_:  # harabe, kervansaray: yarım duvarlar
				for i in 4:
					var a := i * PI / 2
					kutu(st, m + Vector3(cos(a) * 2.0, 0.7 + 0.25 * (i % 3), sin(a) * 2.0), Vector3(0.5, 1.4 + 0.5 * (i % 3), 3.2), tas, -a)
	for k in kl:
		var m := _v3(k["konum"])
		for i in 3:
			var a := i * TAU / 3.0
			koni(st, m + Vector3(cos(a), 0, sin(a)) * 2.0, 1.2, 1.8, Color(0.3, 0.24, 0.2), 6)
		koni(st, m, 0.4, 0.8, Color(1.0, 0.5, 0.15), 5)
	if not sg.is_empty():  # oyuncunun sığınağı: koyu yeşil çadırlar, büyüdükçe kütük çit ve gözcü direği
		var m := _v3(sg["konum"])
		for i in 2 + int(sg["seviye"]):
			var a := i * TAU / (2.0 + int(sg["seviye"]))
			koni(st, m + Vector3(cos(a), 0, sin(a)) * 1.9, 1.1, 1.7, Color(0.16, 0.26, 0.15), 6)
		koni(st, m, 0.4, 0.8, Color(1.0, 0.5, 0.15), 5)
		if int(sg["seviye"]) >= 2:
			for i in 10:
				var a := i * TAU / 10.0
				silindir(st, m + Vector3(cos(a), 0, sin(a)) * 3.4, 0.22, 1.5, tahta, 5)
		if int(sg["seviye"]) >= 3:
			silindir(st, m + Vector3(2.6, 0, 0), 0.5, 4.2, tahta, 6)
	for y in ku:  # kuşatma kampı: surların çevresinde çadırlar ve ateş
		for i in 9:
			var a := i * TAU / 9.0 + 0.2
			var yer := (y["konum"] as Vector2) + Vector2(cos(a), sin(a)) * 7.5
			koni(st, _v3(yer), 0.9, 1.5, Color(0.72, 0.64, 0.48) if i % 3 else Color(0.55, 0.2, 0.16), 6)
			if i % 3 == 0:
				koni(st, _v3(yer + Vector2(cos(a), sin(a)) * 1.6), 0.3, 0.7, Color(1.0, 0.5, 0.15), 5)
	_nokta_mi.mesh = st.commit()

var _kamptan_ayril := false

## Kuşatma ilerler; o gün bir şey olduysa pencere açılır.
func _kusatma_adimi(dt_h: float) -> void:
	if not K.Kusatma.ilerle(dt_h):
		_arayuz.kisa_mesaj("Kuşatma kalktı")
		return
	if K.oyuncu()["yol"].is_empty() and K.Kesif.hal() == "":
		K.Kesif.hal_sec("kamp")  # savaştan sonra kampa dönülür
	if K.kusatma["haber"] != "" and not _arayuz.pencere_acik():
		zaman_hizi = 0
		_arayuz._kusatma_penceresi(K.Kusatma.yeri())

func _oyuncu_yuru(o: Dictionary, dt_h: float) -> void:
	if _hedef_ordu >= 0:
		var h: Dictionary = K.ordu_bul(_hedef_ordu)
		if h.is_empty() or h.get("durum", "") == "yenik":
			_hedef_ordu = -1
		elif o["yol"].is_empty() or (o["yol"][o["yol"].size() - 1] as Vector2).distance_to(h["konum"]) > 3.0:
			o["yol"] = K.yol_bul(o["konum"], h["konum"])
			if o["yol"].is_empty():
				_hedef_ordu = -1
				_arayuz.kisa_mesaj("Oraya giden bir yol yok")
	if o["yol"].is_empty():
		_kamptan_ayril = false
	elif K.Kusatma.etkin() and not _kamptan_ayril:
		# Yanlış dokunuş günlerin emeğini silmesin: kampı bırakacak yürüyüş önce sorulur
		var ky: Dictionary = K.Kusatma.yeri()
		if not ky.is_empty() and (o["yol"][o["yol"].size() - 1] as Vector2).distance_to(ky["konum"]) > K.Kusatma.MESAFE:
			zaman_hizi = 0
			_arayuz._pencere_ac("Kuşatmayı bırak", "Yola çıkarsan %s kuşatması kalkar, hazırlıkların boşa gider." % ky["ad"], [
				["Yola çık", func():
					_kamptan_ayril = true
					zaman_hizi = 1
					_arayuz._pencere_kapat()],
				["Kampta kal", func():
					emri_iptal()
					_arayuz._pencere_kapat()]], 10.0)
			return
	if not o["yol"].is_empty() and K.Kesif.hal() != "":
		K.Kesif.hal_sec("")  # yol bu karede bitecek kadar kısa olsa da yürüyüş kampı ve pusuyu bozar
	_yuru(o, K.hiz(o) * dt_h)
	if not _hedef_yer.is_empty() and o["yol"].is_empty():
		var y := _hedef_yer
		_hedef_yer = {}
		if o["konum"].distance_to(K.kapi_onu(y)) <= 6.0:
			_arayuz.yerlesim_ac(y)

func _yz(d: Dictionary, dt_h: float, karar: bool) -> void:
	if d.has("kamp_koyu") or d.has("gizli_kamp") or d.has("himaye_avi") or d.has("ayaklanma") or d.has("sabit") or d.get("taht", false):
		return
	if d.get("durum", "") == "yenik":
		if K.saat >= d["dirilis"]:
			var baskent: Array = K.yerlesimler.filter(func(y): return K.yer_krallik(y) == d["krallik"])
			if baskent.is_empty():
				return  # krallığın hiç toprağı kalmadı
			d["konum"] = baskent[0]["konum"] + Vector2(3, 2)
			d["birlik"] = K.krallik_birligi(d["krallik"], K.lord_donus_askeri(d))
			d["durum"] = "bekle"
			d["yol"] = PackedVector2Array()
		return
	if d["tur"] == "kervan":
		if karar:
			_yz_karar(d)
		_yuru(d, K.hiz(d) * dt_h)
		if d["yol"].is_empty():
			d["bekle"] -= dt_h
			if d["bekle"] <= 0.0:
				d["bekle"] = 3.0  # pazarda birkaç saat
				K.kervan_ticaret(d)
		return
	# Lordlar zamanla asker toplar
	if d["tur"] == "lord" and randf() < dt_h / 24.0 * (6.0 if d["krallik"] == K.OYUNCU_K and K.Maliye.odenek_var("lord") else 3.0) and Kampanya.toplam(d["birlik"]) < K.lord_asker_siniri(d):
		var ek: Dictionary = K.krallik_birligi(d["krallik"], 4)
		for k in ek:
			d["birlik"][k] += ek[k]
	if d["durum"] == "kurtar":
		var kh: Vector2 = K.Kusatma.kurtar_hedefi(d)
		if not kh.is_finite():
			d["durum"] = "bekle"
			d["yol"] = PackedVector2Array()
			return
		var ky: PackedVector2Array = d["yol"]
		if ky.is_empty() or ky[ky.size() - 1].distance_to(kh) > 3.0:
			d["yol"] = K.yol_bul(d["konum"], kh)
		_yuru(d, K.hiz(d) * dt_h)
		return
	if d["durum"] == "yardim":
		var hedef: Vector2 = K.Kusatma.yardim_hedefi(d)
		if not hedef.is_finite():
			d["durum"] = "bekle"
			d["yol"] = PackedVector2Array()
			return
		var yl: PackedVector2Array = d["yol"]
		if (d["konum"] as Vector2).distance_to(hedef) > 2.0 and (yl.is_empty() or yl[yl.size() - 1].distance_to(hedef) > 4.0):
			d["yol"] = K.yol_bul(d["konum"], hedef)
		_yuru(d, K.hiz(d) * dt_h)
		return
	if karar:
		_yz_karar(d)
		if d.get("emir", "") == "takip" and d["durum"] == "gez":
			var hedef: Vector2 = K.oyuncu()["konum"] + Vector2(-3, 3)
			var yol: PackedVector2Array = d["yol"]
			if (yol.is_empty() and (d["konum"] as Vector2).distance_to(hedef) > 4.0) or (not yol.is_empty() and yol[yol.size() - 1].distance_to(hedef) > 5.0):
				d["yol"] = K.yol_bul(d["konum"], hedef)
	if d["durum"] == "kusat":
		_yz_kusatma(d, dt_h)
		return
	if d["durum"] == "kovala":
		var h: Dictionary = K.ordu_bul(d["takip"])
		if h.is_empty() or h.get("durum", "") == "yenik" or h.get("esir", false) or not K.dusman_mi(d, h) or (h["tur"] == "oyuncu" and h["kacis"] > K.saat):
			d["durum"] = "bekle"
			d["yol"] = PackedVector2Array()
		elif d["yol"].is_empty() or (d["yol"][d["yol"].size() - 1] as Vector2).distance_to(h["konum"]) > 4.0:
			d["yol"] = K.yol_bul(d["konum"], h["konum"])
			if d["yol"].is_empty():
				d["durum"] = "bekle"
				d["takip"] = -1
				d["bekle"] = 3.0
	# Kaçan oyuncudan sonra kısa süre sersem; duran ordu için arazi hızı hesaplanmaz
	if d["kacis"] <= K.saat and not d["yol"].is_empty():
		_yuru(d, K.hiz(d) * dt_h)
	if d["durum"] != "kovala" and d["yol"].is_empty():
		d["bekle"] -= dt_h
		if d["bekle"] <= 0.0:
			_yeni_gezinti(d)

## Lord bir düşman kalesine/şehrine yürür, bir gün kuşatır, sonra saldırır.
func _yz_kusatma(d: Dictionary, dt_h: float) -> void:
	var y: Dictionary = K.yerlesim_bul(d.get("hedef_yer", ""))
	if y.is_empty() or not K.savasta(d["krallik"], y["krallik"]):
		d["kusat_sure"] = 0.0
		d["yol"] = PackedVector2Array()
		d["durum"] = "bekle"
		return
	if (d["konum"] as Vector2).distance_to(y["konum"]) > 5.0:
		if d["yol"].is_empty():
			d["yol"] = K.yol_bul(d["konum"], K.kapi_onu(y))
			if d["yol"].is_empty():
				d["durum"] = "bekle"
				d["bekle"] = 6.0
				d["kusat_sure"] = 0.0
				return
		_yuru(d, K.hiz(d) * dt_h)
		return
	if K.Kusatma.abluka(y).is_empty() and y["sahip"] == "Sen":
		K.haber("Gün %d: %s, %s surlarını kuşattı! %s" % [K.gun(), d["ad"], y["ad"], "İki gün içinde hücuma kalkabilir, yetiş!" if K.guc(d) >= K.guc(K.garnizon_ordusu(y)) * K.Yapi.sur_carpani(y) * 1.1 else "Ambar %d gün dayanır." % int(K.Kusatma.ambar_azami(y) / K.Kusatma.TUKETIM_YZ)])
	K.Kusatma.abluka_tut(y)
	if K.Kusatma.kurtarma(y) != "" and d["durum"] != "kusat":
		return
	if K.savunma.get("hucum", false) and K.Kusatma.savunmada(y) and is_same(K.Kusatma.kusatan(y), d):
		if not _arayuz.pencere_acik():  # ertelenmez: pencere kapatılsa da hücum sürer
			zaman_hizi = 0
			_arayuz.savunma_savasi(d, y)
		return
	var gunler := int(float(d.get("kusat_sure", 0.0)) / 24.0)
	d["kusat_sure"] = d.get("kusat_sure", 0.0) + dt_h
	if int(d["kusat_sure"] / 24.0) == gunler:
		return
	var karar: String = K.Kusatma.yz_gunu(d, y)
	if karar == "bekle":
		return
	if karar == "saldir" and K.Kusatma.savunmada(y):
		K.savunma["hucum"] = true
		if not _arayuz.pencere_acik():
			zaman_hizi = 0
			_arayuz.savunma_savasi(d, y)
		return
	d["kusat_sure"] = 0.0
	d["durum"] = "bekle"
	if karar == "kalk":
		K.haber("Gün %d: %s, %s kuşatmasını kaldırdı." % [K.gun(), d["ad"], y["ad"]])
		return
	if karar == "teslim":
		K.haber("Gün %d: Aç kalan %s kapılarını %s için açtı." % [K.gun(), y["ad"], d["ad"]])
		K.yz_ele_gecir(d, y)
		_yerlesim_yenile(y)
		return
	var g: Dictionary = K.garnizon_ordusu(y)
	var sur: float = K.Yapi.sur_carpani(y) * K.Kusatma.aclik_carpani(y)
	K.Kusatma.hasar_ver(y, 0.15)
	if K.otomatik_coz(d, g, sur):
		K.yz_ele_gecir(d, y)
		_yerlesim_yenile(y)
	else:
		y["garnizon"] = g["birlik"]
		K.haber("Gün %d: %s %s kuşatması başarısız oldu." % [K.gun(), Turkce.ek(d["ad"], "in"), y["ad"]])
		if Kampanya.toplam(d["birlik"]) <= 0:
			K.yenildi(d)

const LordHedef := preload("res://kod/kampanya/lord_hedef.gd")

func _kusatma_hedefi(d: Dictionary) -> Dictionary:
	return LordHedef.sec(d)

func _yeni_gezinti(d: Dictionary) -> void:
	# Oyuncunun lordlarına verilen emirler
	var emir: String = d.get("emir", "serbest")
	if emir == "takip":
		d["durum"] = "gez"
		d["bekle"] = 0.3
		d["yol"] = K.yol_bul(d["konum"], K.oyuncu()["konum"] + Vector2(-3, 3))
		return
	if emir.begins_with("koru:"):
		var y: Dictionary = K.yerlesim_bul(emir.substr(5))
		if not y.is_empty() and K.yer_krallik(y) == d.krallik:
			d["durum"] = "gez"
			d["bekle"] = randf_range(2.0, 6.0)
			d["yol"] = K.yol_bul(d["konum"], y["konum"] + Vector2(randf_range(-7, 7), randf_range(-7, 7)))
			return
		d["emir"] = "serbest"
	if emir.begins_with("kusat:"):
		var y: Dictionary = K.yerlesim_bul(emir.substr(6))
		d["emir"] = "serbest"
		if not y.is_empty() and K.savasta(d["krallik"], K.yer_krallik(y)):
			d["durum"] = "kusat"
			d["kusat_sure"] = 0.0
			d["hedef_yer"] = y["ad"]
			d["yol"] = K.yol_bul(d["konum"], K.kapi_onu(y))
			return
	if randf() < 0.35:
		var y := _kusatma_hedefi(d)
		if y.is_empty() and randf() < 0.3:
			y = K.Kusatma.abluka_hedefi(d)
		if not y.is_empty():
			d["durum"] = "kusat"
			d["kusat_sure"] = 0.0
			d["hedef_yer"] = y["ad"]
			d["yol"] = K.yol_bul(d["konum"], K.kapi_onu(y))
			return
	d["durum"] = "gez"
	d["bekle"] = randf_range(3.0, 14.0)
	var hedef: Vector2
	if d["tur"] == "lord":
		var evler: Array = K.yerlesimler.filter(func(y): return K.yer_krallik(y) == d["krallik"])
		if evler.is_empty():
			evler = K.yerlesimler
		hedef = evler[randi() % evler.size()]["konum"] + Vector2(randf_range(-6, 6), randf_range(-6, 6))
	else:
		var av: Dictionary = K.himaye_av_hedefi(d) if d["tur"] == "haydut" else {}
		hedef = av["konum"] + Vector2(randf_range(-5, 5), randf_range(-5, 5)) if not av.is_empty() else K._bos_kara(d["konum"], 40.0)
	d["yol"] = K.yol_bul(d["konum"], hedef)

## Ödül avcısı güç tartmaz: izini gördüğü sürece oyuncunun peşinden gider. Pusu ve sığınak izi kaybettirir.
func _avci_karar(d: Dictionary) -> void:
	var o: Dictionary = K.oyuncu()
	var dist: float = (d["konum"] as Vector2).distance_to(o["konum"])
	if (K.Kesif.pusuda() and dist > 4.0) or K.Kanun.siginakta() or o["kacis"] > K.saat or not K.dusman_mi(d, o):
		if d["durum"] == "kovala":
			d["durum"] = "bekle"
			d["yol"] = PackedVector2Array()
		return
	d["durum"] = "kovala"
	d["takip"] = o["id"]

func _yz_karar(d: Dictionary) -> void:
	if d.has("avci"):
		_avci_karar(d)
		return
	var g: float = K.guc(d)
	var en_iyi := {}
	var en_d := 30.0
	var tehdit := {}
	var risk := 0.0
	var emir: String = d.get("emir", "serbest")
	var konum: Vector2 = d["konum"]
	var pusuda: bool = K.Kesif.pusuda()
	var merkez := konum
	var sinir := INF
	if emir == "takip":
		merkez = K.oyuncu().konum
		sinir = 10.0
	elif emir.begins_with("koru:"):
		var yer: Dictionary = K.yerlesim_bul(emir.substr(5))
		if yer.is_empty() or K.yer_krallik(yer) != d.krallik:
			d.emir = "serbest"
			d.yol = PackedVector2Array()
			d.bekle = 0.0
		else:
			merkez = yer.konum
			sinir = 14.0
	for e in K.ordular:
		# Ucuz mesafe elemesi önce: 120 orduda karar karesi ~8 kat hafifler
		var dist2: float = konum.distance_squared_to(e["konum"])
		if dist2 > 900.0 or is_same(e, d) or e.get("durum", "") == "yenik" or e.get("esir", false) or not K.dusman_mi(d, e):
			continue
		var dist := sqrt(dist2)
		# Pusudaki oyuncuyu ancak dibine gelen fark eder
		if e["tur"] == "oyuncu" and dist > 4.0 and pusuda:
			continue
		var ge: float = K.guc(e)
		if e["tur"] == "oyuncu" and d["tur"] == "lord":
			ge *= K.Hafiza.gozunde(d["ad"])
		if e["tur"] == "oyuncu" and e["kacis"] > K.saat:
			continue
		# Haydutlar yüklü tüccarlara daha cesur saldırır
		var cesaret := 0.85
		if d["tur"] == "haydut" and (e["tur"] == "oyuncu" or e["tur"] == "kervan"):
			cesaret += clampf(float(K.yuk_degeri(e)) / 4000.0, 0.0, 0.5)
		if d["tur"] == "kervan":
			cesaret = 0.0  # kervan kimseyi kovalamaz
		# Kuşatmayı ve oyuncu görevini uzaktaki zayıf hedefler için terk etme.
		if ge < g * cesaret and dist < en_d and d.durum != "kusat" and not emir.begins_with("kusat:") and merkez.distance_to(e.konum) <= sinir:
			en_d = dist
			en_iyi = e
		elif ge > g * 1.25 and dist < 16.0:
			var puan := ge / maxf(1.0, dist)
			if puan > risk or (puan == risk and e.id < tehdit.id):
				tehdit = e
				risk = puan
	if not tehdit.is_empty():
		var kac: Vector2 = d["konum"] + ((d["konum"] as Vector2) - tehdit["konum"]).normalized() * 25.0
		d["durum"] = "kac"
		d["yol"] = K.yol_bul(d["konum"], kac)
	elif not en_iyi.is_empty():
		d["durum"] = "kovala"
		d["takip"] = en_iyi["id"]
	elif d["durum"] == "kovala" or d["durum"] == "kac":
		d["yol"] = PackedVector2Array()
		d["durum"] = "bekle"
		d["bekle"] = 0.0

func _carpismalar() -> void:
	var liste: Array = K.ordular.filter(func(x): return x.get("durum", "") != "yenik")
	var n := liste.size()
	var yerler := PackedVector2Array()
	yerler.resize(n)
	for i in n:
		yerler[i] = liste[i]["konum"]
	for i in n:
		var ak := yerler[i]
		for j in range(i + 1, n):
			if ak.distance_squared_to(yerler[j]) > 7.84:
				continue
			var a: Dictionary = liste[i]
			var b: Dictionary = liste[j]
			if not K.dusman_mi(a, b):
				continue
			if a["tur"] == "oyuncu" or b["tur"] == "oyuncu":
				var dusman: Dictionary = b if a["tur"] == "oyuncu" else a
				if K.oyuncu()["kacis"] > K.saat:
					continue
				if dusman.get("durum", "") == "kusat" and K.savunma.get("yer", "?") == dusman.get("hedef_yer", "") and K.Kusatma.savunmada(K.yerlesim_bul(K.savunma["yer"])):
					continue  # surların içindesin: kuşatan ancak hücumda ya da huruçta karşına çıkar
				_karsilasma(dusman)
				return
			# İki yapay zekâ ordusu: arka planda çözülür
			var a_kazandi: bool = K.otomatik_coz(a, b)
			var kazanan := a if a_kazandi else b
			var kaybeden := b if a_kazandi else a
			if kazanan["tur"] == "lord" or kaybeden["tur"] == "lord":
				K.haber("Gün %d: %s, %s ordusunu yendi." % [K.gun(), kazanan["ad"], kaybeden["ad"]])
			# Küçük bölüklerin yenilgisi krallığı yormaz; eşikler üç büyük lorda göre ayarlı
			if kaybeden["tur"] == "lord" and not K.ek_lord(kaybeden):
				K.yorgunluk_ekle(kaybeden["krallik"], 1)
			K.yenildi(kaybeden)
			if Kampanya.toplam(kazanan["birlik"]) <= 0:
				K.yenildi(kazanan)
			return
	# Haydutlar azaldıysa yenileri çıkar
	if K.ordular.filter(func(x): return x["tur"] == "haydut" and not x.has("kamp_koyu") and not x.has("himaye_avi") and not x.has("gizli_kamp") and not x.has("taht") and not x.has("ayaklanma") and not x.has("sabit") and not x.has("avci")).size() < K.Kesif.cete_hedefi() and randf() < 0.02:
		K._haydut_cikar()

## Yürüyüş emrini bütün hedefleriyle iptal eder. Yalnız yolu silmek "vardı" sayılır ve
## uzaktaki yerin penceresini açar.
func emri_iptal() -> void:
	K.oyuncu()["yol"] = PackedVector2Array()
	_hedef_yer = {}
	_hedef_nokta = {}
	_hedef_ordu = -1

func _karsilasma(d: Dictionary) -> void:
	_saldiran_biz = _hedef_ordu == d["id"] or K.Kesif.pusuya_dustu(d)
	emri_iptal()
	bekliyor = false
	zaman_hizi = 0
	_arayuz.karsilasma_ac(d)

## Arayüzden: kuşatma saldırısı
func kusatma_sec(y: Dictionary, nasil: String) -> void:
	if K.Kusatma.hucum_engeli(y) != "":
		return
	var o: Dictionary = K.oyuncu()
	if nasil in ["kendin", "otomatik"]:
		K.Hafiza.saldirdin(y["sahip"])
	match nasil:
		"kendin":
			K.bekleyen_savas = {"yerlesim": y["ad"], "kurulum": K.kusatma_kurulumu(y)}
			K.kaydet()
			get_tree().change_scene_to_file("res://sahneler/ana.tscn")
		"otomatik":
			var once: int = Kampanya.toplam(o["birlik"])
			var g: Dictionary = K.garnizon_ordusu(y)
			var metin := ""
			var once_g: float = K.guc(g)
			var once_o: Dictionary = {"birlik": o["birlik"].duplicate()}
			var once_g_say: int = Kampanya.toplam(g["birlik"])
			var g_once: Dictionary = g["birlik"].duplicate()
			var g_k: int = K.yer_krallik(y)
			K._savas_once = K.Sifa.cek(o)
			var aldi: bool = K.otomatik_coz(o, g, K.sur_carpani(y))
			K.Kusatma.hasar_ver(y, 0.1 + K.Kusatma.arac_payi())
			K.Ikmal.savas_bitti(once_o, once_g_say, aldi)
			if aldi:
				var kayip: int = once - Kampanya.toplam(o["birlik"])
				var yarali: int = K.Sifa.yarali_ayir(o, K._savas_once, true)
				K.tecrube_ver(o, once_g)
				metin = K.kusatma_kazanildi(y) + "\nKaybın: %d ölü, %d yaralı" % [kayip - yarali, yarali] + K.Sifa.saha(g_k, g_once)
				_yerlesimleri_yenile()
			else:
				y["garnizon"] = g["birlik"]
				K.yetenek_kazan("kusatma", 20.0)
				metin = K.yenilgi_uygula(g)
			o["kacis"] = K.saat + 2.0
			K.Kesif.hal_sec("")
			_arayuz.bilgi_goster(metin)
			K.kaydet()

## Arayüzden: surlarda savunma savaşı
func savunma_sec(d: Dictionary, y: Dictionary, nasil: String) -> void:
	if not K.Kusatma.savunmada(y):
		return
	K.Hafiza.saldirdi(d["ad"])
	if nasil == "kendin":
		K.bekleyen_savas = {"savunma_yeri": y["ad"], "dusman_id": d["id"], "kurulum": K.Kusatma.savunma_kurulumu(d, y)}
		K.Kesif.hal_sec("")
		K.kaydet()
		get_tree().change_scene_to_file("res://sahneler/ana.tscn")
		return
	var metin: String = K.Kusatma.savunma_otomatik(d, y)
	K.oyuncu()["kacis"] = K.saat + 2.0
	_yerlesimleri_yenile()
	_arayuz.bilgi_goster(metin)
	K.kaydet()

## Arayüzden: savaş seçimi
func savas_sec(d: Dictionary, nasil: String) -> void:
	var o: Dictionary = K.oyuncu()
	if nasil != "kac":
		K.Kusatma.yardim_vardi(d)
	if d["tur"] == "lord" and nasil != "kac":
		if _saldiran_biz: K.Hafiza.saldirdin(d["ad"])
		else: K.Hafiza.saldirdi(d["ad"])
	match nasil:
		"kendin":
			K.bekleyen_savas = {"dusman_id": d["id"], "kurulum": K.savas_kurulumu(d)}
			K.Kesif.hal_sec("")
			K.kaydet()
			get_tree().change_scene_to_file("res://sahneler/ana.tscn")
		"otomatik":
			var once_m: int = Kampanya.toplam(o["birlik"])
			var once_d: int = Kampanya.toplam(d["birlik"])
			var once_g: float = K.guc(d)
			var once_o: Dictionary = {"birlik": o["birlik"].duplicate()}
			var d_once: Dictionary = d["birlik"].duplicate()
			var tam: Dictionary = d.duplicate()  # ganimet, savaştan önceki mevcuda göre
			tam["birlik"] = d_once
			K._savas_once = K.Sifa.cek(o)
			var pusu: bool = K.Kesif.pusuya_dustu(d)
			var kazandi: bool = K.otomatik_coz(o, d, (0.72 - K.Beceri.deger("gizlilik") * 0.6 if pusu else 1.0) * K.Kusatma.savas_carpani(d))
			if pusu and kazandi:
				K.yetenek_kazan("gizlilik", 12.0)
			K.Ikmal.savas_bitti(once_o, once_d, kazandi)
			K.yetenek_kazan("taktik", 6.0 + once_d * 0.4)
			var metin := ""
			if kazandi:
				var kayip: int = once_m - Kampanya.toplam(o["birlik"])
				var yarali: int = K.Sifa.yarali_ayir(o, K._savas_once, true)
				metin = "ZAFER! %s yenildi.\nKaybın: %d ölü, %d yaralı · Düşman kaybı: %d asker" % [d["ad"], kayip - yarali, yarali, once_d]
				K.tecrube_ver(o, once_g)
				var pay: int = K.Sifa.paylas(_ganimet(tam))
				K.Maliye.kalem = "savas"
				K.altin += pay
				metin += "\nGanimet: %d altın" % pay + K.Sifa.saha(d["krallik"], d_once)
				var ge: Array = K.ganimet_esyasi(tam)
				if not ge.is_empty():
					metin += "\nEşya: " + ", ".join(ge)
				K.oyuncu_yendi(d)
				K.yenildi(d)
				K.esir_al(d)
				K.haber("Gün %d: %s ordusunu yendin." % [K.gun(), d["ad"]])
			else:
				metin = K.yenilgi_uygula(d)
				K.Kesif.kampa_don(d)
			o["kacis"] = K.saat + 2.0
			K.Kesif.hal_sec("")
			_arayuz.bilgi_goster(metin)
			K.kaydet()
		"kac":
			if K.Kusatma.kusatan(K.yerlesim_bul(d.get("hedef_yer", ""))) == d and K.savunma.get("yer", "") == d.get("hedef_yer", "?"):
				return  # surların içindeki oyuncu kampa çıkmaktan vazgeçti
			var yakalandi: bool = K.hiz(d) > K.hiz(o) and randf() < 0.6
			var metin := "Düşmandan kaçtın."
			if K.Kusatma.etkin():
				metin += " %s kuşatması kalktı." % K.kusatma["yer"]
			K.Kusatma.kaldir("Düşmandan kaçarken kuşatma kampını bıraktın.")
			if yakalandi:
				var n := maxi(1, int(Kampanya.toplam(o["birlik"]) * 0.12))
				K._kayip(o, n)
				metin += "\nKaçarken artçıların yakalandı: %d asker kaybettin." % n
			o["kacis"] = K.saat + 2.5
			d["kacis"] = K.saat + 1.0
			if d.get("durum", "") != "kusat":  # oyuncunun kaçması başkasının kuşatmasını kaldırmaz
				d["durum"] = "bekle"
				d["yol"] = PackedVector2Array()
			K.Kesif.hal_sec("")
			K.Kesif.kampa_don(d)
			_arayuz.bilgi_goster(metin)

## Arayüzden: bir orduyu kovalamaya başla
func ordu_kovala(d: Dictionary) -> void:
	K.Kesif.hal_sec("")
	_hedef_yer = {}
	_hedef_nokta = {}
	_hedef_ordu = d["id"]
	K.oyuncu()["yol"] = K.yol_bul(K.oyuncu()["konum"], d["konum"])
	takip_et = true

func _ganimet(d: Dictionary) -> int:
	return K.savas_ganimeti(d)

# ---------------------------------------------------------------- kamera ve girdi

func _kamera_guncelle() -> void:
	# Gölge mesafesi yakınlaştırmaya göre: yakındayken keskin, uzaktayken geniş
	if _gunes != null:
		_gunes.directional_shadow_max_distance = clampf(mesafe * 1.9, 60.0, [110.0, 180.0, 260.0][Ayarlar.kalite])  # kamera yukarıda: araziye ulaşmayan menzil gölgeyi siler
	if _atmosfer:
		_atmosfer.fog_density = 0.0005 * minf(1.0, 260.0 / mesafe)
	var egim := deg_to_rad(lerpf(48.0, 62.0, clampf(inverse_lerp(40.0, 260.0, mesafe), 0.0, 1.0)) + 22.0 * smoothstep(260.0, ZOOM_MAX, mesafe))
	kamera.position = odak + Vector3(0, sin(egim), cos(egim)) * mesafe
	kamera.look_at(odak)

## Pencere açılırken basılı kalan parmakların kalkışı haritaya ulaşmaz; hayalet parmak dokunmayı kilitlemesin.
func _parmaklari_birak() -> void:
	_dokunuslar.clear()
	_onceki_aralik = 0.0
	_surukledi = true

func _unhandled_input(e: InputEvent) -> void:
	if not K.aktif or _arayuz.pencere_acik():
		_parmaklari_birak()
		return
	if _arayuz.kart_acik() and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index <= 2)):
		_arayuz.kart_kapat()
		_kart_kapandi = true
		if e is InputEventScreenTouch:  # aynı parmak kaydırmayı sürdürebilsin
			_dokunuslar[e.index] = e.position
			_bas_konum = e.position
			_surukledi = false
		return
	if _kart_kapandi and ((e is InputEventScreenTouch and not e.pressed) or (e is InputEventMouseButton and not e.pressed)):
		_kart_kapandi = false
		_dokunuslar.clear()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_dokunuslar[e.index] = e.position
			if _dokunuslar.size() == 1:
				_bas_konum = e.position
				_bas_zaman = Time.get_ticks_msec()
				_surukledi = false
			else:
				_surukledi = true
				_onceki_aralik = _aralik()
		else:
			if not _dokunuslar.erase(e.index):
				return  # basışı görülmemiş parmak
			if _dokunuslar.is_empty() and not _surukledi:
				if Time.get_ticks_msec() - _bas_zaman < 450:
					_dokun(e.position)
				else:
					_uzun_bas(e.position)
	elif e is InputEventScreenDrag:
		if not _dokunuslar.has(e.index):
			return
		_dokunuslar[e.index] = e.position
		if _dokunuslar.size() >= 2:
			var a := _aralik()
			if _onceki_aralik > 0.0:
				yakinlastir(_onceki_aralik / maxf(a, 1.0))
			_onceki_aralik = a
		elif e.position.distance_to(_bas_konum) > 14.0 or _surukledi:
			_surukledi = true
			_kaydir(e.relative)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			yakinlastir(0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			yakinlastir(1.1)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_uzun_bas(e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_bas_konum = e.position
				_bas_zaman = Time.get_ticks_msec()
				_surukledi = false
			elif not _surukledi:
				_dokun(e.position)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if e.position.distance_to(_bas_konum) > 8.0 or _surukledi:
			_surukledi = true
			_kaydir(e.relative)

## Basılı tutma: altındaki ordu ya da yerleşimin bilgi kartı
func _uzun_bas(ekran: Vector2) -> void:
	var u := GuvenliAlan.arayuz_birimi(get_viewport().get_visible_rect().size)
	var en := {}
	var en_d := u * 1.1
	for d in K.ordular:
		if d.get("durum", "") == "yenik" or not _figurler.has(d["id"]) or not _figurler[d["id"]].visible:
			continue
		var p3: Vector3 = _figurler[d["id"]].global_position + Vector3(0, 2.0, 0)
		if kamera.is_position_behind(p3):
			continue
		var sd := _ekran(p3).distance_to(ekran)
		if sd < en_d:
			en_d = sd
			en = d
	if not en.is_empty():
		_arayuz.bilgi_karti(en, false, ekran)
		return
	var yer := {}
	en_d = u * 1.5
	for y in K.yerlesimler:
		var p3 := yer_v3(y) + Vector3(0, 3.0, 0)
		if kamera.is_position_behind(p3):
			continue
		var sd := _ekran(p3).distance_to(ekran)
		if sd < en_d:
			en_d = sd
			yer = y
	if not yer.is_empty():
		_arayuz.bilgi_karti(yer, true, ekran)

func _aralik() -> float:
	var v := _dokunuslar.values()
	return (v[0] as Vector2).distance_to(v[1]) if v.size() >= 2 else 0.0

func _kaydir(r: Vector2) -> void:
	takip_et = false
	var olcek := mesafe / get_viewport().get_visible_rect().size.y * 1.1
	odak += Vector3(-r.x, 0, -r.y) * olcek
	odak.x = clampf(odak.x, -K.YARI.x, K.YARI.x)
	odak.z = clampf(odak.z, -K.YARI.y, K.YARI.y)

func ordumu_goster() -> void:
	takip_et = true

func _ekran(p: Vector3) -> Vector2:
	return kamera.unproject_position(p)

func _dokun(ekran: Vector2) -> void:
	_yeni_emir = true
	var u := GuvenliAlan.arayuz_birimi(get_viewport().get_visible_rect().size)
	# Önce ordular, sonra yerleşimler
	var en_iyi := {}
	var en_d := u * 0.7
	for d in K.ordular:
		if d["tur"] == "oyuncu" or d.get("durum", "") == "yenik" or not _gorunen.has(d["id"]) or (_figurler.has(d["id"]) and not _figurler[d["id"]].visible):
			continue  # şehrin içindeki lord dokunma hedefi değildir
		var p := _v3(d["konum"]) + Vector3(0, 2.0, 0)
		if kamera.is_position_behind(p):
			continue
		var sd := _ekran(p).distance_to(ekran)
		if sd < en_d:
			en_d = sd
			en_iyi = d
	if not en_iyi.is_empty():
		if K.dusman_mi(K.oyuncu(), en_iyi):
			_hedef_yer = {}
			_hedef_nokta = {}
			_hedef_ordu = en_iyi["id"]
			K.oyuncu()["yol"] = K.yol_bul(K.oyuncu()["konum"], en_iyi["konum"])
			takip_et = true
		else:
			_arayuz.ordu_bilgisi(en_iyi)
		return
	var yer := {}
	en_d = u * 0.8
	for y in K.yerlesimler:
		var p := yer_v3(y) + Vector3(0, 3.0, 0)
		if kamera.is_position_behind(p):
			continue
		var sd := _ekran(p).distance_to(ekran)
		if sd < en_d:
			en_d = sd
			yer = y
	# Kalıntı ve kamplar yerleşimlerle yarışır: dokunuşa en yakın olan seçilir
	var nokta := {}
	en_d = minf(en_d, u * 0.7)
	for cift in [["durak", bilinen_duraklar], ["nokta", K.Kesif.bilinen_noktalar()], ["kamp", K.Kesif.bilinen_kamplar()], ["siginak", [] if K.Kanun.siginak().is_empty() else [K.Kanun.siginak()]]]:
		for n in cift[1]:
			var p := nokta_v3(n["konum"]) + Vector3(0, 1.5, 0)
			if kamera.is_position_behind(p):
				continue
			var sd := _ekran(p).distance_to(ekran)
			if sd < en_d:
				en_d = sd
				nokta = {cift[0]: n}
	if not yer.is_empty() and nokta.is_empty():
		_hedef_ordu = -1
		_hedef_nokta = {}
		_hedef_yer = yer
		K.oyuncu()["yol"] = K.yol_bul(K.oyuncu()["konum"], K.kapi_onu(yer))
		if K.oyuncu()["yol"].is_empty():
			_hedef_yer = {}
			_arayuz.kisa_mesaj("Oraya giden bir yol yok")
		else:
			_yol_ozeti()
		takip_et = true
		return
	if not nokta.is_empty():
		var q: Vector2 = nokta.values()[0]["konum"]
		var yol: PackedVector2Array = K.yol_bul(K.oyuncu()["konum"], q)
		if yol.is_empty() or yol[yol.size() - 1].distance_to(q) > 6.0:
			_arayuz.kisa_mesaj("Oraya giden bir yol yok")
			return
		_hedef_ordu = -1
		_hedef_yer = {}
		_hedef_nokta = nokta
		K.oyuncu()["yol"] = yol
		_yol_ozeti()
		takip_et = true
		return
	var dunya := _isin(ekran)
	if dunya == Vector3.INF:
		return
	var hedef := Vector2(dunya.x, dunya.z)
	if not K.gecilir_mi(hedef):
		_arayuz.kisa_mesaj("Oraya gidilemez")
		return
	_hedef_ordu = -1
	_hedef_yer = {}
	_hedef_nokta = {}
	K.oyuncu()["yol"] = K.yol_bul(K.oyuncu()["konum"], hedef)
	if K.oyuncu()["yol"].is_empty():
		_arayuz.kisa_mesaj("Oraya giden bir yol yok")
		return
	_yol_ozeti()
	bekliyor = false
	takip_et = true

func _yol_ozeti() -> void:
	var o: Dictionary = K.oyuncu()
	if K.olcek > 1.0 and o.konum.distance_to(o.yol[-1]) >= 25.0:
		_arayuz.kisa_mesaj(K.Sefer.ozet(o, o.yol), 3.5)

## Ekrandaki noktanın altındaki arazi
func _isin(ekran: Vector2) -> Vector3:
	var o := kamera.project_ray_origin(ekran)
	var y := kamera.project_ray_normal(ekran)
	# Işını en yüksek zirvenin üstüne kadar doğrudan indir.
	if y.y >= -0.001:
		return Vector3.INF
	var t := maxf(0.0, (o.y - 48.0) / -y.y)
	var adim := 1.0
	for i in 1200:
		var p := o + y * t
		var h: float = maxf(0.0, K.yukseklik(p.x, p.z))
		if p.y <= h:
			return p
		t += adim
	return Vector3.INF

## Test: her adımda yolu yeniden bulup (kovalamadaki gibi) kısa yürü; hedefe varılmalı.
func _yol_testi() -> void:
	K.yeni_oyun("parali", -1)
	seed(5)
	var o: Dictionary = K.oyuncu()
	var varan := 0
	var deneme := 0
	var geri_adim := 0
	while deneme < 40:
		var h: Vector2 = o["konum"] + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		if not K.gecilir_mi(h):
			continue
		deneme += 1
		var vardi := false
		for i in 600:
			o["yol"] = K.yol_bul(o["konum"], h)
			if o["yol"].is_empty():
				break
			var once: Vector2 = o["konum"]
			var ilk: Vector2 = o["yol"][0]
			_yuru(o, 0.4)
			# hedefe giden ilk ara noktaya yaklaşmalı, uzaklaşmamalı
			if (o["konum"] as Vector2).distance_to(ilk) > once.distance_to(ilk) + 0.01:
				geri_adim += 1
			if (o["konum"] as Vector2).distance_to(h) < 0.5:
				vardi = true
				break
		if vardi:
			varan += 1
		else:
			print("  kalan=", snappedf((o["konum"] as Vector2).distance_to(h), 0.1), " konum=", o["konum"], " hedef=", h, " yol=", K.yol_bul(o["konum"], h), " acik=", K.gecilir_mi(o["konum"]), " solid=", K.izgara.is_point_solid(K.hucre(o["konum"])))
	print("YOL_TESTI varan=", varan, "/", deneme, " geri_adim=", geri_adim)
	get_tree().quit()
