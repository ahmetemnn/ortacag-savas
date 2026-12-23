class_name Dunya
extends Node3D
## Savaş alanını kurar: fotoğraf gökyüzü, fotoğraf dokulu engebeli zemin, rüzgârda
## sallanan çimen, çam ormanı, gerçek taranmış kaya ve kütükler, ordugâhlar.
## Ağır parçalar Ayarlar'daki kaliteye göre azaltılır.

const DOGA := "res://assets/doga/"
const DOKU := DOGA + "dokular/"
## Düz savaş alanının yarı genişlikleri: bunun dışında tepeler başlar.
const ALAN := Vector2(50, 46)
## Gökyüzü fotoğrafı 180° döndürülür: güneş oyuncunun arkasında kalsın, düşman aydınlansın.
const GOK_DONUS := PI

var rng := RandomNumberGenerator.new()
var ortam: Environment
var gunes: DirectionalLight3D
var _yuk := FastNoiseLite.new()
var _makro: Image
var _makro_doku: ImageTexture
var _cimen_parcalari: Array[MultiMeshInstance3D] = []
## Savaş alanından uzaktaki orman ve kayalar: gölgeleri yalnız yüksek kalitede.
var _uzak_golge: Array[MultiMeshInstance3D] = []

## Çadır ve otağ gibi içinden geçilmeyen engeller: [merkez (xz), yarıçap, yükseklik]
static var engeller: Array = []
## Savaş alanının bölgesi (kampanyadan): ova, orman, bozkir, col, kar, volkan, kiyi, dag
static var biyom := "ova"
## Kuşatma savaşı: "sehir" ya da "kale" ise düşman tarafında surlar kurulur.
static var kusatma := ""
## Turnuva arenası: merkezde çitle çevrili kum alan, kamplar yok.
static var arena := false
## Doluysa yakın ordugâh bu renkte kurulur (karakter oluşturma sahnesi).
static var kamp_rengi := Color(0, 0, 0, 0)
## Doğruysa bu dünya en yüksek kalitede kurulur (ana menü, karakter oluşturma); kurulunca sıfırlanır.
static var vitrin := false
var _vitrin := false
const Arazi := preload("res://kod/oyun/arazi_profili.gd")
const Susler := preload("res://kod/oyun/arazi_susleri.gd")
static var arazi_tohumu := 7
static var akarsu_aktif := false
static var patika_aktif := false
## Kampanya savaşının tepeleri; ana sahne kurmadan önce yazar, başka sahnelerde boştur.
static var tepeler: Array[Vector3] = []
var _tepeler: Array[Vector3] = []
var _sus_plani: Array[Dictionary] = []
var _arazi_tohumu := 7
var _akarsu_aktif := false
var _patika_aktif := false
var _bitki_ayrinti: Array[MultiMeshInstance3D] = []
const ARENA_MERKEZ := Vector3(0, 0, 4)
const ARENA_R := 12.5
static var arena_r := ARENA_R  # atlı dövüş ve okçuluk daha geniş alanda yapılır
## Sur hattı (z), yüksekliği ve kapı yarı genişliği
const SUR_Z := -27.0
const SUR_H := 5.0
const KAPI := 3.2
## Merdivenlerin x konumları ve yatay uzunluğu (rampa ~37°)
const MERDIVENLER := [-13.0, 13.0, -33.0, 33.0]
const MERDIVEN_L := 6.5
## Kapı ve koçbaşı durumu (kuşatma savaşı)
const Mancinik := preload("res://kod/oyun/mancinik.gd")
const GEDIK := 18.0
static var batarya: Mancinik
## Kampta yapılan araçlar {"kule": 2, ...}; boşsa eski sabit düzen (araçsız denemeler) kurulur.
static var araclar := {}
static var kuleler := {}  # merdiven x -> henüz yanaşmamış olabilecek KusatmaAraci
static var gedik := false
## 0.77 kampanya kuşatması: iki kırılır sur parçası, yıkılan kuleler, sokaklar, iç sur ve iç kapı.
const IC_Z := -46.0
const IC_KAPI_AZAMI := 260.0
static var ic_duzen := false
## 0.78: oyuncu surların içinde. Saldıran takım 1 olur.
static var savunma := false

static func saldiran() -> int:
	return 1 if savunma else 0

static var gedikler: Array = []   # açılan gediklerin x'leri
static var yikilan_kule := 0
static var eski_gedik := 0        # önceki hücumdan açık başlayanlar
static var ic_kapi_can := 0.0
static var ic_kapi_kirik := true
static var _parcalar := {}        # x -> sur parçası
static var _kuleler_d := {}       # x -> köşe kulesi
static var _ic_kapi: Node3D = null
const KAPI_AZAMI := 600.0
const DARBE_SURESI := 2.2
static var koc_ekibi := 0
static var _kutuk: Node3D
static var kapi_can := 0.0
static var kapi_kirik := true
static var koc: Node3D = null
static var _kapi: Node3D = null
const BOLGE := {
	# zemin rengi, karışım, çimen alt, çimen üst (çimen yoksa null), ağaç çarpanı, sis rengi, sis yoğunluğu, yaprak rengi
	"ova": [Color.WHITE, 0.0, Color(0.2, 0.22, 0.1), Color(0.62, 0.62, 0.36), 1.0, Color("b4bfc9"), 0.0022, Color.WHITE],
	"orman": [Color(0.32, 0.36, 0.2), 0.25, Color(0.14, 0.18, 0.08), Color(0.42, 0.5, 0.26), 1.7, Color("9fae9f"), 0.004, Color(0.85, 0.95, 0.85)],
	"bozkir": [Color(0.66, 0.58, 0.36), 0.55, Color(0.38, 0.33, 0.16), Color(0.82, 0.72, 0.42), 0.2, Color("d0c6aa"), 0.0016, Color(0.95, 0.9, 0.7)],
	"col": [Color(0.86, 0.7, 0.47), 0.88, null, null, 0.0, Color("e0caa0"), 0.0025, Color.WHITE],
	"kar": [Color(0.93, 0.95, 1.0), 0.86, null, null, 0.9, Color("d8e0ea"), 0.0045, Color(0.8, 0.85, 0.85)],
	"volkan": [Color(0.22, 0.19, 0.18), 0.85, null, null, 0.12, Color("6e6460"), 0.004, Color(0.4, 0.38, 0.35)],
	"kiyi": [Color(0.5, 0.52, 0.42), 0.35, Color(0.2, 0.22, 0.14), Color(0.5, 0.55, 0.4), 0.6, Color("b9c3cc"), 0.0035, Color(0.85, 0.9, 0.85)],
	"dag": [Color(0.5, 0.5, 0.45), 0.4, Color(0.2, 0.22, 0.12), Color(0.5, 0.52, 0.34), 1.0, Color("b8c0c6"), 0.003, Color.WHITE],
}
var _zemin_mat: ShaderMaterial
var _cimen_mat: ShaderMaterial
var _yaprak_mat: ShaderMaterial

## Konumu engellerin dışına it (yarıçap: gövde). Değişmediyse aynısını döndürür.
## Tepe uzaktan seçilsin: doruğunda taş yığını ve eski bir işaret direği. Çarpışması yoktur.
func _tepe_isareti(t: Vector3) -> void:
	var y := yukseklik(t.x, t.y)
	var direk := CylinderMesh.new()
	direk.top_radius = 0.06
	direk.bottom_radius = 0.09
	direk.height = 4.2
	direk.radial_segments = 6
	var bez := BoxMesh.new()
	bez.size = Vector3(1.3, 0.8, 0.03)
	var tas := SphereMesh.new()
	tas.radius = 0.55
	tas.height = 0.75
	tas.radial_segments = 7
	tas.rings = 4
	for k in [[direk, Color(0.33, 0.24, 0.15), Vector3(0, 2.1, 0)], [bez, Color(0.72, 0.64, 0.42), Vector3(0.68, 3.7, 0)],
			[tas, Color(0.5, 0.49, 0.46), Vector3(0.3, 0.1, 0.2)], [tas, Color(0.46, 0.45, 0.43), Vector3(-0.5, 0.0, 0.1)], [tas, Color(0.53, 0.52, 0.49), Vector3(0.0, 0.0, -0.5)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = k[0]
		mi.material_override = _m(k[1])
		mi.position = Vector3(t.x, y, t.y) + k[2]
		add_child(mi)

## Tepenin altında doğan ya da yamaca ışınlanan gövde zeminden düşmesin: en az zemin yüksekliği.
static func zemine(p: Vector3, pay := 0.1) -> Vector3:
	if not tepeler.is_empty():
		p.y = maxf(p.y, Arazi.tepe_yuksekligi(tepeler, p.x, p.z) + pay)
	return p

static func engelden_cik(p: Vector3, r: float) -> Vector3:
	for e in engeller:
		var c: Vector2 = e[0]
		var d := Vector2(p.x, p.z) - c
		var en_az: float = e[1] + r
		var m := d.length()
		if m < en_az:
			var n := d / m if m > 0.001 else Vector2(1, 0)
			var q := c + n * en_az
			p.x = q.x; p.z = q.y
	return p

## Nokta bir engelin içinde mi (üçüncü şahıs kamerası için)?
static func engelde(p: Vector3) -> bool:
	for e in engeller:
		if p.y < e[2] and Vector2(p.x, p.z).distance_to(e[0]) < e[1] + 0.25:
			return true
	return false

func kur(tohum: int) -> void:
	batarya = null
	gedik = false
	ic_duzen = kusatma != "" and not araclar.is_empty() and not arena and not vitrin
	gedikler.clear()
	yikilan_kule = 0
	eski_gedik = 0
	ic_kapi_can = 0.0
	ic_kapi_kirik = true
	_parcalar.clear()
	_kuleler_d.clear()
	_ic_kapi = null
	kuleler.clear()
	KusatmaAraci.sifirla()
	_vitrin = vitrin
	vitrin = false
	_arazi_tohumu = tohum
	_akarsu_aktif = Arazi.akarsu_var(biyom, kusatma != "", arena, _vitrin)
	_patika_aktif = not arena and not _vitrin and kusatma == ""
	_tepeler.clear()
	if not arena and not _vitrin and kusatma == "":
		_tepeler.assign(tepeler)
	tepeler = _tepeler.duplicate()
	arazi_tohumu = _arazi_tohumu
	akarsu_aktif = _akarsu_aktif
	patika_aktif = _patika_aktif
	_sus_plani.clear()
	if _patika_aktif:
		_sus_plani = Susler.plan(tohum, biyom)
	engeller.clear()
	rng.seed = tohum
	_yuk.seed = tohum
	_yuk.frequency = 0.012
	_yuk.fractal_octaves = 4
	_makro_hazirla(tohum)
	add_child(preload("res://kod/oyun/temas_golgesi.gd").new())
	_ortam()
	_zemin()
	if _akarsu_aktif:
		_akarsu()
		_kopru()
		_sazlar()
	_cimen()
	_orman()
	_kayalar()
	for t in _tepeler:
		_tepe_isareti(t)
	if not _sus_plani.is_empty():
		var kok := Node3D.new()
		kok.name = "AraziSusleri"
		for i in _sus_plani.size():
			var tek: Array[Dictionary] = [_sus_plani[i]]
			var dekor := Susler.olustur(tek, Callable(self, "yukseklik"))
			dekor.name = "Yerlesim%d" % i
			# Başsız birim testinin kopyaları oyun sahnesinde tutulmaz.
			if dekor.has_meta("donusumler"):
				dekor.remove_meta("donusumler")
			kok.add_child(dekor)
		add_child(kok)
	if arena:
		koc = null
		kapi_kirik = true
		_arena()
		Ayarlar.degisti.connect(_ayarlar_uygula)
		_ayarlar_uygula()
		return
	_kamp(Vector3(0, 0, 33), kamp_rengi if kamp_rengi.a > 0.0 else Savas.MAVI)
	if kusatma == "":
		koc = null
		kapi_kirik = true
		_kamp(Vector3(0, 0, -33), Savas.KIRMIZI)
	else:
		_surlar()
	Ayarlar.degisti.connect(_ayarlar_uygula)
	_ayarlar_uygula()

## En yüksek kalite: yumuşak dört bölmeli gölgeler, uzak ağaçlar da gölge düşürür, tam çimen, parıltı.
func _vitrin_uygula() -> void:
	gunes.shadow_enabled = Ayarlar.golgeler
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gunes.directional_shadow_max_distance = 70.0
	gunes.directional_shadow_blend_splits = true
	gunes.shadow_blur = 1.2
	for m in _uzak_golge:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for p in _cimen_parcalari:
		var tam: int = p.get_meta("tam")
		p.multimesh.visible_instance_count = int(tam * clampf(Ayarlar.cimen, 0.0, 1.0))
		p.visible = Ayarlar.cimen > 0.01 and BOLGE[biyom][2] != null
	ortam.glow_enabled = true
	ortam.glow_intensity = 0.55
	ortam.glow_bloom = 0.06
	ortam.glow_hdr_threshold = 1.1

# ---------------------------------------------------------------- yardımcılar

## Zemin ve fizik aynı yüksekliği örnekler; yan kanatta sığ akarsu yatağı.
func yukseklik(x: float, z: float) -> float:
	var d := maxf(absf(x) / ALAN.x, absf(z) / (ALAN.y if z > 0.0 or not ic_duzen else 76.0))
	var t := smoothstep(1.0, 1.9, d)
	var yatak := Arazi.yatak(_arazi_tohumu, x, z) if _akarsu_aktif else 0.0
	if t <= 0.0:
		return yatak + (Arazi.tepe_yuksekligi(_tepeler, x, z) if not _tepeler.is_empty() else 0.0)
	var n := _yuk.get_noise_2d(x, z) * 0.5 + 0.5
	return yatak + t * (3.0 + n * 16.0 + smoothstep(1.9, 4.0, d) * 22.0)

func _makro_hazirla(tohum: int) -> void:
	var resimler: Array[Image] = []
	for i in 3:
		var n := FastNoiseLite.new()
		n.seed = tohum * 7 + i
		n.frequency = 0.02 if i != 2 else 0.05
		n.fractal_octaves = 4
		resimler.append(n.get_seamless_image(256, 256, false, false, 0.12, true))
	_makro = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			_makro.set_pixel(x, y, Color(resimler[0].get_pixel(x, y).r, resimler[1].get_pixel(x, y).r, resimler[2].get_pixel(x, y).r))
	var kopya := _makro.duplicate() as Image
	kopya.generate_mipmaps()
	_makro_doku = ImageTexture.create_from_image(kopya)

## Makro dokudan (zemin karışımıyla aynı) değeri okur.
func _makro_oku(x: float, z: float) -> Color:
	var u := fposmod(x / 70.0, 1.0)
	var v := fposmod(z / 70.0, 1.0)
	return _makro.get_pixel(int(u * 255.0), int(v * 255.0))

func _doku(ad: String) -> Texture2D:
	return load(DOKU + ad) as Texture2D

func _m(renk: Color, puruz := 0.95) -> StandardMaterial3D:
	return Silahlar.malzeme(renk, puruz)

func _coklu(mesh: Mesh, donusumler: Array[Transform3D], m: Material = null, golge := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = donusumler.size()
	for i in donusumler.size():
		mm.set_instance_transform(i, donusumler[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if m:
		mmi.material_override = m
	if not golge:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi

const Kaplama := preload("res://kod/oyun/kaplama.gd")
const Atmosfer := preload("res://kod/oyun/atmosfer.gd")
const GunIsigi := preload("res://kod/oyun/gun_isigi.gd")
var _isik: GunIsigi
const Yagis := preload("res://kod/oyun/yagis.gd")
var _yagis: Yagis
var _savas_saati := 12.0
var _saat_birikim := 0.0
const Hava := preload("res://kod/oyun/hava.gd")
const IZ_SINIRI := 64
var _izler: MultiMeshInstance3D
var _iz_no := 0
var _iz_sayisi := 0
var _iz_son := Vector3.INF
var _iz_sayac := 0.0
var _iz_oyuncu := 0
var _hava: Dictionary = {}

## Tek MultiMesh, sabit bellek; eski izlerin üzerine yazılır.
func _iz_kaydet(p: Vector3, yon: float, guc: float, kar: bool) -> void:
	if guc <= 0.0 or not p.is_finite():
		return
	var y := yukseklik(p.x, p.z)
	# Köprü, duvar, su yatağı ve havadaki oyuncu iz bırakmaz.
	if y < -0.08 or absf(p.y - y) > 0.15:
		return
	if _iz_son.distance_squared_to(p) < 0.65 * 0.65:
		return
	if _izler == null:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.0
		mesh.height = 0.01
		mesh.radial_segments = 8
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = IZ_SINIRI
		mm.visible_instance_count = 0
		_izler = MultiMeshInstance3D.new()
		_izler.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 1.0
		_izler.material_override = mat
		_izler.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_izler)
	var basis := Basis(Vector3.UP, yon).scaled(Vector3(0.085, 1.0, 0.15) * Vector3(0.8 + guc * 0.2, 1.0, 0.8 + guc * 0.2))
	var yan := Basis(Vector3.UP, yon).x * (0.10 if _iz_no % 2 == 0 else -0.10)
	var merkez := p + yan
	merkez.y = yukseklik(merkez.x, merkez.z) + 0.012
	var mm := _izler.multimesh
	mm.set_instance_transform(_iz_no, Transform3D(basis, merkez))
	mm.set_instance_color(_iz_no, Color("8996a1") if kar else Color("47372a"))
	_iz_son = p
	_iz_no = (_iz_no + 1) % IZ_SINIRI
	_iz_sayisi = mini(IZ_SINIRI, _iz_sayisi + 1)
	mm.visible_instance_count = _iz_sayisi

func _iz_guncelle(s: Savas, delta: float) -> void:
	if not is_instance_valid(s.oyuncu):
		return
	if _iz_oyuncu != s.oyuncu.get_instance_id():
		_iz_oyuncu = s.oyuncu.get_instance_id()
		_iz_no = 0
		_iz_sayisi = 0
		_iz_son = Vector3.INF
		if _izler != null:
			_izler.multimesh.visible_instance_count = 0
	_iz_sayac += delta
	if _iz_sayac < 0.2:
		return
	_iz_sayac = 0.0
	if s.oyuncu.is_on_floor() and not s.oyuncu.atta:
		_iz_kaydet(s.oyuncu.global_position, s.oyuncu.rotation.y, float(_hava.get("iz", 0.0)), _hava.get("tur", "") in ["kar", "tipi"])

func _process(delta: float) -> void:
	if _isik == null or not is_instance_valid(Savas.ornek):
		return
	var s := Savas.ornek
	if s.get_parent() != get_parent() or not s.savasiyor():
		return
	_iz_guncelle(s, delta)
	_saat_birikim += delta
	if _saat_birikim >= 1.0:
		var saat := _savas_saati + _saat_birikim / 60.0
		_saat_birikim = 0.0
		kampanya_isigi(saat)
		s.hava_uygula(saat, biyom)


func kampanya_isigi(saat: float) -> void:
	_savas_saati = saat
	if _isik == null:
		_isik = GunIsigi.new(ortam, gunes)
		_isik.gece_poz = 2.0
		_yagis = Yagis.new()
		add_child(_yagis)
	# Turnuva gündüz yapılır: hangi saatte girilirse girilsin arena öğle sonrası ışığındadır
	_yagis.uygula(_isik, floorf(saat / 24.0) * 24.0 + 13.0 if arena and is_finite(saat) else saat, biyom)
	_hava = Hava.durum(saat, biyom)
	if _zemin_mat != null:
		var h := _hava
		var ton: Vector3 = {"ilkbahar": Vector3(0.95, 1.05, 0.95), "yaz": Vector3(1.07, 1.0, 0.87), "sonbahar": Vector3(1.13, 0.86, 0.66), "kis": Vector3(0.88, 0.94, 1.12)}[h.mevsim]
		_zemin_mat.set_shader_parameter("renk_ayar", ton * (1.0 - 0.24 * float(h.camur)))


func _ayarlar_uygula() -> void:
	if _zemin_mat != null:
		_zemin_mat.set_shader_parameter("hafif", Ayarlar.kalite == 0)
	if _vitrin and Ayarlar.kalite == 2:
		_vitrin_uygula()
		return
	var k: int = Ayarlar.kalite
	gunes.shadow_enabled = Ayarlar.golgeler
	gunes.directional_shadow_blend_splits = false
	gunes.shadow_blur = 1.0
	gunes.directional_shadow_max_distance = [28.0, 40.0, 60.0][k]
	# Telefonda (uyumluluk çizicisi) tek gölge haritası: her nesne gölge için bir kez çizilir.
	var hafif := k == 0 or (k == 1 and RenderingServer.get_current_rendering_method() == "gl_compatibility")
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if hafif else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if hafif:
		gunes.directional_shadow_max_distance = 32.0 if k == 1 else 26.0
	for m in _uzak_golge:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in _bitki_ayrinti:
		m.visibility_range_end = [22.0, 32.0, 48.0][k] if m.has_meta("saz") else [85.0, 120.0, 185.0][k]
		m.visibility_range_end_margin = 10.0
	var yog: float = Ayarlar.cimen * ([0.3, 0.6, 1.0] if Ayarlar.telefon() else [0.45, 1.0, 1.4])[k]
	for p in _cimen_parcalari:
		var tam: int = p.get_meta("tam")
		p.multimesh.visible_instance_count = mini(tam, int(tam * yog / 1.4))
		p.visible = yog > 0.01 and BOLGE[biyom][2] != null
	ortam.glow_enabled = k > 0 and not Ayarlar.telefon()  # tam ekran efekt: telefonda pahalı

	if _isik != null:
		kampanya_isigi(_savas_saati)

# ---------------------------------------------------------------- gökyüzü ve ışık

func _ortam() -> void:
	var we := WorldEnvironment.new()
	var tur := "vitrin" if _vitrin else ("turnuva" if arena else "savas")
	ortam = Atmosfer.ortam(tur)
	ortam.sky_rotation = Vector3(0, GOK_DONUS, 0)
	if tur == "vitrin":
		ortam.fog_light_color = BOLGE[biyom][5]
		ortam.fog_density = BOLGE[biyom][6]
	elif tur == "savas":
		# Bölgenin kendi sisi, öğleden sonra pusuyla karışır
		ortam.fog_light_color = (BOLGE[biyom][5] as Color).lerp(ortam.fog_light_color, 0.5)
		ortam.fog_density = minf(0.0075, ortam.fog_density * 0.6 + float(BOLGE[biyom][6]))
	we.environment = ortam
	add_child(we)

	# Güneş: gökyüzü fotoğrafındaki güneşle aynı yönden (panorama u=0.599), biraz daha yüksekten.
	var a := (0.599 - 0.5) * TAU
	var yon := Vector3(sin(a), 0, -cos(a)).rotated(Vector3.UP, GOK_DONUS)
	var yuks := deg_to_rad(27.0)
	yon = (yon.normalized() * cos(yuks) + Vector3.UP * sin(yuks)).normalized()
	gunes = DirectionalLight3D.new()
	add_child(gunes)
	gunes.look_at_from_position(Vector3.ZERO, -yon, Vector3.UP)
	gunes.light_color = Color("ffe6c4")
	gunes.light_energy = 1.45
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		gunes.light_energy = 1.25
	gunes.shadow_enabled = true
	gunes.shadow_blur = 1.2
	gunes.directional_shadow_max_distance = 40
	if tur != "vitrin":
		Atmosfer.gunes(tur, gunes)

# ---------------------------------------------------------------- zemin

func _zemin() -> void:
	var boyut := 440.0
	var bolum := 150
	var adim := boyut / bolum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in bolum + 1:
		for i in bolum + 1:
			var x := -boyut / 2 + i * adim
			var z := -boyut / 2 + j * adim
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, yukseklik(x, z), z))
	for j in bolum:
		for i in bolum:
			var a := j * (bolum + 1) + i
			var b := a + 1
			var c := a + bolum + 1
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	var mesh := st.commit()

	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shader/zemin.gdshader")
	sm.set_shader_parameter("cimen_a", _doku("grass_ground_diff.jpg"))
	sm.set_shader_parameter("cimen_n", _doku("grass_ground_nor_gl.jpg"))
	sm.set_shader_parameter("yaprak_a", _doku("leafy_grass_diff.jpg"))
	sm.set_shader_parameter("yaprak_n", _doku("leafy_grass_nor_gl.jpg"))
	sm.set_shader_parameter("toprak_a", load("res://dokular/cevre/camur/camur_diff.jpg"))
	sm.set_shader_parameter("toprak_n", load("res://dokular/cevre/camur/camur_nor_gl.jpg"))
	sm.set_shader_parameter("patika_a", _doku("rocky_trail_diff.jpg"))
	sm.set_shader_parameter("patika_n", _doku("rocky_trail_nor_gl.jpg"))
	sm.set_shader_parameter("makro", _makro_doku)
	sm.set_shader_parameter("bolge_renk", BOLGE[biyom][0])
	sm.set_shader_parameter("bolge_karisim", BOLGE[biyom][1])
	sm.set_shader_parameter("patika_aktif", _patika_aktif)
	_zemin_mat = sm

	var zemin := StaticBody3D.new()
	zemin.name = "AraziZemin"
	zemin.add_to_group(&"ok_zemini")
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zemin.add_child(mi)
	# Çarpışma, görünen zeminle aynı ızgarayı kullanır: tepelere çıkan asker
	# ve atlar yerin içine gömülmez.
	var hm := HeightMapShape3D.new()
	hm.map_width = bolum + 1
	hm.map_depth = bolum + 1
	var veri := PackedFloat32Array()
	veri.resize((bolum + 1) * (bolum + 1))
	for j in bolum + 1:
		for i in bolum + 1:
			var x := -boyut / 2 + i * adim
			var z := -boyut / 2 + j * adim
			veri[j * (bolum + 1) + i] = yukseklik(x, z) / adim
	hm.map_data = veri
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3.ONE * adim
	zemin.add_child(cs)
	add_child(zemin)

## Yatağın, patikanın ve çevre dekorunun üstündeki rastgele bitki/taşları ele.
func _yerde_dekor_yasak(x: float, z: float, pay: float) -> bool:
	if ic_duzen and z < SUR_Z - 1.0 and z > -80.0 and absf(x) < 58.0:
		return true  # şehrin içi
	if _akarsu_aktif and absf(z) < Arazi.UZUNLUK + pay and absf(x - Arazi.akarsu_x(_arazi_tohumu, z)) < Arazi.YATAK_YARI + pay:
		return true
	if _patika_aktif and absf(x) < 50.0 + pay and Arazi.yol_mesafesi(x, z) < 1.25 + pay:
		return true
	for k in _sus_plani:
		if Vector2(x, z).distance_to(k["merkez"]) < float(k["yaricap"]) + pay:
			return true
	return false

## Bir su yüzeyi (tek mesh), yatak ve kıyı zemin örgüsüyle kesişir.
func _akarsu() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var adim := 2.0
	var bolum := int(2.0 * Arazi.UZUNLUK / adim)
	for i in bolum + 1:
		var z := -Arazi.UZUNLUK + i * adim
		var x := Arazi.akarsu_x(_arazi_tohumu, z)
		# Uçlar toprakta kaybolur; geniş örtü kesişen kıyıda boşluk bırakmaz.
		var yarim := Arazi.YATAK_YARI
		for yan in [-1.0, 1.0]:
			var p := Vector3(x + yan * yarim, Arazi.SU_YUKSEKLIK, z)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)
	for i in bolum:
		var a := i * 2
		st.add_index(a); st.add_index(a + 1); st.add_index(a + 2)
		st.add_index(a + 1); st.add_index(a + 3); st.add_index(a + 2)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Akarsu"
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://assets/shader/akarsu.gdshader")
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Sığ kıyı sazları: yerel tohum, dört küçük küme, çarpışma ve gölge yok.
func _sazlar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_arazi_tohumu, biyom, "saz"])
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.018
	mesh.bottom_radius = 0.05
	mesh.height = 1.0
	mesh.radial_segments = 4
	mesh.rings = 1
	var mat := _m(Color("a1a17a") if biyom == "kar" else Color("697b3d"))
	for bolum in 4:
		var liste: Array[Transform3D] = []
		var z0 := -40.0 + bolum * 20.0
		for i in 36:
			var z := r.randf_range(z0, z0 + 20.0)
			if absf(z) < 4.0:
				continue
			var x := Arazi.akarsu_x(_arazi_tohumu, z) + r.randf_range(4.7, 5.7) * (-1.0 if i % 2 == 0 else 1.0)
			var boy := r.randf_range(0.45, 0.95)
			var bas := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(-0.13, 0.13))
			liste.append(Transform3D(bas.scaled_local(Vector3(1.0, boy, 1.0)), Vector3(x, yukseklik(x, z) + boy * 0.42, z)))
		if liste.is_empty():
			continue
		var merkez := Vector3.ZERO
		for tr in liste:
			merkez += tr.origin
		merkez /= liste.size()
		for i in liste.size():
			var tr := liste[i]
			tr.origin -= merkez
			liste[i] = tr
		var mmi := _coklu(mesh, liste, mat, false)
		mmi.name = "KiyiSaz%d" % bolum
		mmi.position = merkez
		mmi.set_meta("saz", true)
		_bitki_ayrinti.append(mmi)

## Düz zeminle aynı seviyede ahşap köprü. Tek katı güverte, kenarlar
## nehir yatağının dışına taşar; ayrı dekor kirişleri yolun içine girmez.
func _kopru() -> void:
	var p := Arazi.kopru(_arazi_tohumu)
	var boy := Arazi.KOPRU_YARI * 2.0
	var kopru := StaticBody3D.new()
	kopru.name = "AkarsuKoprusu"
	kopru.position = Vector3(p.x, -0.14, p.y)
	kopru.add_to_group(&"ok_zemini")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(boy.x, 0.28, boy.y)
	cs.shape = box
	kopru.add_child(cs)
	add_child(kopru)
	var ahsap := _m(Color("8c6842"))
	var koyu := _m(Color("5b432d"))
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.49, 0.28, boy.y)
	var d: Array[Transform3D] = []
	for i in 32:
		d.append(Transform3D(Basis.IDENTITY, Vector3(p.x - boy.x * 0.5 + (i + 0.5) * 0.5, -0.125, p.y)))
	var tahtalar := _coklu(mesh, d, ahsap, false)
	tahtalar.name = "KopruTahtalari"
	for z in [-boy.y * 0.5 - 0.14, boy.y * 0.5 + 0.14]:
		var kiris := _kutu(Vector3(boy.x, 0.28, 0.24), Vector3(p.x, -0.18, p.y + z), koyu)
		kiris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- çimen

func _cimen_dokusu() -> ImageTexture:
	var w := 128
	var h := 128
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.35, 0.4, 0.2, 0.0))
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for b in 40:
		var x0 := r.randf_range(8, w - 8)
		var boy := r.randf_range(0.45, 1.0) * h
		var egik := r.randf_range(-0.5, 0.5)
		var kalin := r.randf_range(0.9, 1.8)
		var ton := r.randf_range(0.75, 1.15)
		var sari := r.randf_range(0.0, 0.25)
		for yy in int(boy):
			var t := yy / boy
			var x := x0 + egik * yy * (0.6 + t)
			var k := kalin * (1.0 - t) + 0.4
			var y := h - 1 - yy
			for xx in range(int(x - k), int(x + k) + 1):
				if xx < 0 or xx >= w:
					continue
				var c := Color(0.42 + sari * 0.4, 0.52 + sari * 0.15, 0.26) * (ton * (0.7 + 0.3 * t))
				c.a = 1.0
				im.set_pixel(xx, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _cimen_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gen := 0.55
	var boy := 0.42
	for k in 3:
		var a := k * PI / 3.0
		var s := Vector3(cos(a), 0, sin(a)) * gen * 0.5
		var u := Vector3(0, boy, 0)
		var v := [-s, s, s + u, -s + u]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.add_vertex(v[i])
	return st.commit()

func _cimen() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shader/cimen.gdshader")
	sm.set_shader_parameter("doku", _cimen_dokusu())
	sm.set_shader_parameter("makro", _makro_doku)
	if BOLGE[biyom][2] != null:
		sm.set_shader_parameter("renk_alt", BOLGE[biyom][2])
		sm.set_shader_parameter("renk_ust", BOLGE[biyom][3])
	var mesh := _cimen_mesh()
	var parca := 10.0
	var yaricap := Vector2(ALAN.x + 6, ALAN.y + 6)
	var yogunluk := 2.2  # öbek / m² (en yüksek ayar)
	var pz := -yaricap.y
	while pz < yaricap.y:
		var px := -yaricap.x
		while px < yaricap.x:
			var d: Array[Transform3D] = []
			var adet := int(parca * parca * yogunluk)
			for i in adet:
				var x := px + rng.randf() * parca
				var z := pz + rng.randf() * parca
				var m := _makro_oku(x, z)
				# Toprak açıklıklarında seyrek, yapraklı çimende iri
				if m.r > 0.62 and rng.randf() < 0.85:
					continue
				if arena and Vector2(x - ARENA_MERKEZ.x, z - ARENA_MERKEZ.z).length() < arena_r + 70.0:
					continue
				var s := rng.randf_range(0.7, 1.35) * (1.25 if m.r < 0.35 else 1.0)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
				if not _yerde_dekor_yasak(x, z, 0.3):
					d.append(Transform3D(b, Vector3(x, yukseklik(x, z) - 0.02, z)))
			# Karıştır: görünür sayı azaltıldığında öbekler eşit seyrelsin.
			d.shuffle()
			var mmi := _coklu(mesh, d, sm, false)
			mmi.visibility_range_end = 24.0 if Ayarlar.telefon() else 38.0
			mmi.set_meta("tam", d.size())
			_cimen_parcalari.append(mmi)
			px += parca
		pz += parca

# ---------------------------------------------------------------- çam ağaçları

func _igne_dokusu() -> ImageTexture:
	# Bir çam dalı: ortada dal, iki yana yoğun iğne öbekleri; uca doğru daralır.
	var w := 256
	var h := 128
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.1, 0.15, 0.08, 0.0))
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var orta := h * 0.5
	for i in 2600:
		var x := r.randf_range(4, w - 4)
		var t := x / w
		var genis := orta * (0.95 - t * 0.75) * sqrt(r.randf())
		var y := orta + (genis if r.randf() < 0.5 else -genis)
		var aci := r.randf_range(0.3, 1.0) * (1.0 if y > orta else -1.0)
		var uz := r.randf_range(5, 12) * (1.0 - t * 0.4)
		var ton := r.randf_range(0.65, 1.25) * lerpf(0.8, 1.15, t)
		var c := Color(0.11 * ton, 0.19 * ton, 0.085 * ton, 1.0)
		for q in int(uz):
			var nx := int(x + q * cos(aci) * 0.8)
			var ny := int(y + q * sin(aci) * 0.6)
			if nx >= 0 and nx < w and ny >= 0 and ny < h:
				im.set_pixel(nx, ny, c)
	for x in w:
		var t := float(x) / w
		var k := 2.5 * (1.0 - t) + 0.5
		for y in range(int(orta - k), int(orta + k) + 1):
			im.set_pixel(x, y, Color(0.2, 0.14, 0.08, 1.0))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _cam_mesh(tohum: int, kabuk: Material, yaprak: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var boy := r.randf_range(11.0, 15.0)
	var kok_r := 0.32
	var mesh := ArrayMesh.new()
	# Gövde
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dilim := 7
	var kat := 6
	for j in kat:
		for i in dilim:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a := float(i + q[0]) / dilim * TAU
				var t := float(j + q[1]) / kat
				var rr := lerpf(kok_r, 0.04, t) * (1.25 if j + q[1] == 0 else 1.0)
				st.set_normal(Vector3(cos(a), 0.15, sin(a)).normalized())
				st.set_uv(Vector2(float(i + q[0]) / dilim * 2.0, t * boy / 1.6))
				st.add_vertex(Vector3(cos(a) * rr, t * boy, sin(a) * rr))
	st.commit(mesh)
	mesh.surface_set_material(0, kabuk)
	# Dallar: her katta etrafa dizilmiş, aşağı sarkan çapraz kartlar
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var katlar := 14
	var alt := boy * 0.28
	for k in katlar:
		var t := float(k) / (katlar - 1)
		var y := lerpf(alt, boy * 0.97, t) + r.randf_range(-0.2, 0.2)
		var uz := lerpf(3.3, 0.7, pow(t, 0.9)) * r.randf_range(0.85, 1.1)
		var adet := int(lerpf(11, 5, t))
		var ofset := r.randf() * TAU
		var golge := lerpf(0.55, 1.0, t)
		for b in adet:
			var a := ofset + float(b) / adet * TAU + r.randf_range(-0.25, 0.25)
			var sark := deg_to_rad(r.randf_range(8, 26) * (1.0 - t * 0.5))
			var d := Vector3(cos(a) * cos(sark), -sin(sark), sin(a) * cos(sark))
			var yan := Vector3(-sin(a), 0, cos(a))
			var gen := uz * 0.85
			var p0 := Vector3(0, y, 0)
			var p1 := p0 + d * uz
			var dikey := d.cross(yan).normalized()
			var renk := Color(golge, golge, golge) * r.randf_range(0.85, 1.1)
			for kart in 2:
				var s: Vector3 = (yan if kart == 0 else (yan * 0.5 + dikey * 0.85).normalized()) * gen * 0.5
				var nrm := (Vector3.UP * 0.7 + d * 0.5).normalized()
				var v := [p0 - s * 0.4, p1 - s, p1 + s, p0 + s * 0.4]
				var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
				for i in [0, 1, 2, 0, 2, 3]:
					st.set_color(renk)
					st.set_normal(nrm)
					st.set_uv(uv[i])
					st.add_vertex(v[i])
	st.commit(mesh)
	mesh.surface_set_material(1, yaprak)
	return mesh

func _orman() -> void:
	var kabuk := StandardMaterial3D.new()
	kabuk.albedo_texture = _doku("pine_bark_diff.jpg")
	kabuk.normal_enabled = true
	kabuk.normal_texture = _doku("pine_bark_nor_gl.jpg")
	kabuk.roughness = 0.95
	var yaprak := ShaderMaterial.new()
	yaprak.shader = load("res://assets/shader/yaprak.gdshader")
	yaprak.set_shader_parameter("doku", _igne_dokusu())
	yaprak.set_shader_parameter("renk", BOLGE[biyom][7])
	var cesitler: Array[ArrayMesh] = []
	for i in 3:
		cesitler.append(_cam_mesh(31 + i * 17, kabuk, yaprak))
	var donusumler: Array = [[], [], []]
	var orman := FastNoiseLite.new()
	orman.seed = 99
	orman.frequency = 0.02
	var deneme := 0
	var sayi := 0
	var hedef_sayi := int((230 if Ayarlar.telefon() else 420) * float(BOLGE[biyom][4]))
	while sayi < hedef_sayi and deneme < 8000:
		deneme += 1
		var x := rng.randf_range(-200, 200)
		var z := rng.randf_range(-200, 200)
		var d := maxf(absf(x) / ALAN.x, absf(z) / ALAN.y)
		if d < 1.12:
			continue
		# Ordugâhların arkasında açıklık bırak, yanlarda sık orman
		var sik := orman.get_noise_2d(x, z) * 0.5 + 0.5
		if absf(x) < 40 and rng.randf() < 0.7:
			continue
		if sik < 0.42 and rng.randf() < 0.8:
			continue
		var s := rng.randf_range(0.75, 1.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
		if not _yerde_dekor_yasak(x, z, 3.0):
			(donusumler[sayi % 3] as Array).append(Transform3D(b, Vector3(x, yukseklik(x, z) - 0.2, z)))
		sayi += 1
	for i in 3:
		var dz: Array[Transform3D] = []
		dz.assign(donusumler[i])
		var mmi := _coklu(cesitler[i], dz)
		_uzak_golge.append(mmi)

# ---------------------------------------------------------------- kaya ve kütükler

## Bir glTF sahnesindeki ağları (sahne köküne göre dönüşümleriyle) döndürür.
func _aglar(yol: String) -> Array:
	var sahne := (load(yol) as PackedScene).instantiate()
	var sonuc := []
	var yigin: Array[Node] = [sahne]
	while not yigin.is_empty():
		var n: Node = yigin.pop_back()
		if n is MeshInstance3D:
			var tr := Transform3D()
			var p: Node = n
			while p != null and p != sahne:
				tr = (p as Node3D).transform * tr
				p = p.get_parent()
			sonuc.append([(n as MeshInstance3D).mesh, tr])
		for c in n.get_children():
			yigin.append(c)
	sahne.free()
	return sonuc

func _dagit(yol: String, adet: int, en_az: float, en_cok: float, olcek: Vector2, gom := 0.1, kucuk := false) -> void:
	var aglar := _aglar(yol)
	var listeler := []
	for a in aglar:
		var bos: Array[Transform3D] = []
		listeler.append(bos)
	for i in adet:
		var p := Vector3.ZERO
		for deneme in 20:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(en_az * en_az, en_cok * en_cok))
			p = Vector3(cos(a) * r * 1.1, 0, sin(a) * r)
			# Askerlerin dövüştüğü orta alanı ve ordugâhları boş bırak
			if absf(p.x) > 26 or absf(p.z) > 42:
				break
		p.y = yukseklik(p.x, p.z) - gom
		var s := rng.randf_range(olcek.x, olcek.y)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
		var t := Transform3D(b, p)
		if _yerde_dekor_yasak(p.x, p.z, 2.5):
			continue
		for k in aglar.size():
			(listeler[k] as Array[Transform3D]).append(t * (aglar[k][1] as Transform3D))
	for k in aglar.size():
		if kucuk:
			_kucuk_coklu(aglar[k][0], listeler[k])
		else:
			_uzak_detay_coklu(aglar[k][0], listeler[k])

## Kaya/kütük ayrıntılarını dört bölgeye ayır; görünürlük mesafesi
## sahne merkezine değil bölgesel örneklerin ortasına uygulanır.
func _uzak_detay_coklu(mesh: Mesh, liste: Array[Transform3D]) -> void:
	var gruplar: Array = [[], [], [], []]
	for tr in liste:
		var i := int(tr.origin.x >= 0.0) + 2 * int(tr.origin.z >= 0.0)
		gruplar[i].append(tr)
	for grup in gruplar:
		if grup.is_empty():
			continue
		var merkez := Vector3.ZERO
		for tr in grup:
			merkez += tr.origin
		merkez /= grup.size()
		var yerel: Array[Transform3D] = []
		for tr in grup:
			var y: Transform3D = tr
			y.origin -= merkez
			yerel.append(y)
		var mmi := _coklu(mesh, yerel)
		mmi.position = merkez
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bitki_ayrinti.append(mmi)

const KUCUK_MENZIL := 60.0
const KUCUK_HUCRE := 40.0
## Küçük dekor (taş, kütük, fıçı): gölge düşürmez, uzakta çizilmez. Mesafe örgü merkezine
## ölçüldüğünden hücrelere bölünür; yoksa yakındaki taş, uzak öbeğin merkeziyle birlikte silinirdi.
func _kucuk_coklu(mesh: Mesh, liste: Array[Transform3D]) -> void:
	var hucreler := {}
	for t in liste:
		var h := Vector2i(floori(t.origin.x / KUCUK_HUCRE), floori(t.origin.z / KUCUK_HUCRE))
		if not hucreler.has(h):
			hucreler[h] = []
		hucreler[h].append(t)
	for h in hucreler:
		var o := Vector3.ZERO
		for t: Transform3D in hucreler[h]:
			o += t.origin
		o /= hucreler[h].size()
		var yerel: Array[Transform3D] = []
		for t: Transform3D in hucreler[h]:
			yerel.append(t.translated(-o))
		var mmi := _coklu(mesh, yerel, null, false)
		mmi.position = o
		mmi.visibility_range_end = KUCUK_MENZIL
		mmi.visibility_range_end_margin = 5.0
		mmi.add_to_group(&"kucuk_dekor")

## Aynı malzemeli kutuları tek örgüde toplar: [boyut, dönüşüm]
func _toplu(kutular: Array, m: Material, golge := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in kutular:
		var bm := BoxMesh.new()
		bm.size = k[0]
		st.append_from(bm, 0, k[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	if not golge:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _kayalar() -> void:
	_dagit(DOGA + "boulder_01/boulder_01.gltf", 34, 26, 150, Vector2(0.6, 2.2), 0.25)
	_dagit(DOGA + "rock_moss_set_01/rock_moss_set_01.gltf", 22, 22, 120, Vector2(0.8, 1.6), 0.05, true)
	_dagit(DOGA + "tree_stump_01/tree_stump_01.gltf", 26, 30, 110, Vector2(0.8, 1.2), 0.05, true)
	_dagit(DOGA + "dead_tree_trunk/dead_tree_trunk.gltf", 12, 30, 110, Vector2(0.8, 1.1), 0.05, true)
	if not arena and not _vitrin:
		# Savaş alanının sınırını taş öbekleri çizer; rastgele akış değişmesin diye durum geri alınır
		var akis := rng.state
		_dagit(DOGA + "rock_moss_set_01/rock_moss_set_01.gltf", 26, 48, 66, Vector2(1.3, 2.6), 0.12, true)
		rng.state = akis

# ---------------------------------------------------------------- ordugâh

func _kanvas(renk: Color, seritli: bool) -> StandardMaterial3D:
	var im := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.frequency = 0.08
	for y in 128:
		for x in 128:
			var c := renk * (0.92 + n.get_noise_2d(x, y) * 0.08 + ((x + y) % 2) * 0.02)
			if seritli and (x / 10) % 3 == 0:
				c = c.lerp(Color("d8ccb0"), 0.75)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# ---------------------------------------------------------------- kuşatma surları

func _surlar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var tas := Color(0.72, 0.69, 0.62)
	if biyom == "col":
		tas = Color(0.76, 0.65, 0.48)
	elif biyom == "volkan":
		tas = Color(0.33, 0.3, 0.29)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var govde := StaticBody3D.new()
	govde.set_meta("temas_malzeme", "tas")
	add_child(govde)
	var carp := func(m: Vector3, b: Vector3):
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b
		cs.shape = bs
		cs.position = m
		govde.add_child(cs)
	var d := 4.0  # sur kalınlığı
	var uzun := 64.0
	# Sol ve sağ duvar, kapının üstünde kemer
	gedik = false
	var gler: Array = [GEDIK, -GEDIK] if ic_duzen else [GEDIK]
	var parca: StaticBody3D
	for gx: float in gler:
		var pr := StaticBody3D.new()
		pr.set_meta("temas_malzeme", "tas")
		pr.position = Vector3(gx, SUR_H * 0.5, SUR_Z)
		add_child(pr)
		var cs := CollisionShape3D.new()
		var kutu := BoxShape3D.new()
		kutu.size = Vector3(4, SUR_H, d)
		cs.shape = kutu
		pr.add_child(cs)
		var blok := _kutu(kutu.size, pr.position, _m(tas))
		blok.reparent(pr)
		for dx in [-1.5, 0.5]:
			var dis := _kutu(Vector3(1, 1.2, 0.6), Vector3(gx + dx, SUR_H + 0.6, SUR_Z + 1.7), _m(tas))
			dis.reparent(pr)
		_parcalar[gx] = pr
		if parca == null:
			parca = pr
	if araclar.is_empty() or int(araclar.get("agir", 0)) > 0:
		batarya = Mancinik.new()
		add_child(batarya)
		batarya.kur(parca, _ahsap_malzeme())
	var sinirlar := [Vector2(-uzun, -KAPI), Vector2(KAPI, GEDIK - 2), Vector2(GEDIK + 2, uzun)]
	if ic_duzen:
		sinirlar = [Vector2(-uzun, -GEDIK - 2), Vector2(-GEDIK + 2, -KAPI), Vector2(KAPI, GEDIK - 2), Vector2(GEDIK + 2, uzun)]
	for sinir in sinirlar:
		var orta := Vector3((sinir.x + sinir.y) * 0.5, SUR_H * 0.5, SUR_Z)
		var b := Vector3(sinir.y - sinir.x, SUR_H, d)
		HaritaSahne.kutu(st, orta, b, tas)
		carp.call(orta, b)
	HaritaSahne.kutu(st, Vector3(0, SUR_H - 0.75, SUR_Z), Vector3(KAPI * 2, 1.5, d), tas * 0.95)
	carp.call(Vector3(0, SUR_H - 0.75, SUR_Z), Vector3(KAPI * 2, 1.5, d))
	# Mazgallar (ön kenar) ve arka korkuluk
	var x := -uzun
	while x < uzun:
		if gler.any(func(gx): return absf(x + 0.5 - gx) < 2) or absf(absf(x + 0.5) - 13.0) < 1.5:
			x += 2.0
			continue
		HaritaSahne.kutu(st, Vector3(x + 0.5, SUR_H + 0.6, SUR_Z + d * 0.5 - 0.3), Vector3(1.0, 1.2, 0.6), tas * r.randf_range(0.9, 1.0))
		x += 2.0
	# Mazgal çarpışması merdiven başlarında açık
	var bos: Array = MERDIVENLER.duplicate()
	bos.append_array(gler)
	bos.sort()
	var bas := -uzun
	for lx: float in bos:
		var yari := 2.0 if gler.has(lx) else 1.1
		var son := lx - yari
		carp.call(Vector3((bas + son) * 0.5, SUR_H + 0.6, SUR_Z + d * 0.5 - 0.3), Vector3(son - bas, 1.2, 0.6))
		bas = lx + yari
	carp.call(Vector3((bas + uzun) * 0.5, SUR_H + 0.6, SUR_Z + d * 0.5 - 0.3), Vector3(uzun - bas, 1.2, 0.6))
	for aralik in ([Vector2(-uzun, GEDIK - 2), Vector2(GEDIK + 2, uzun)] if not ic_duzen else [Vector2(-uzun, -GEDIK - 2), Vector2(-GEDIK + 2, GEDIK - 2), Vector2(GEDIK + 2, uzun)]):
		HaritaSahne.kutu(st, Vector3((aralik.x + aralik.y) * 0.5, SUR_H + 0.35, SUR_Z - 1.85), Vector3(aralik.y - aralik.x, 0.7, 0.3), tas * 0.85)
	# Kuleler (okçuların dışında)
	for kx: float in [-24.0, 24.0, -46.0, 46.0]:
		var b := Vector3(6.5, SUR_H + 4.0, 6.5)
		if ic_duzen and absf(kx) == 24.0:
			_yikilir_kule(kx, b, tas)
			continue
		HaritaSahne.kutu(st, Vector3(kx, b.y * 0.5, SUR_Z), b, tas * 0.92)
		carp.call(Vector3(kx, b.y * 0.5, SUR_Z), b)
		for i in 4:
			var a := i * PI * 0.5
			HaritaSahne.kutu(st, Vector3(kx, b.y + 0.6, SUR_Z) + Vector3(cos(a), 0, sin(a)) * 2.8, Vector3(1.4, 1.2, 1.4), tas)
	# Kapı kuleleri: kemerin iki yanında, duvardan öne taşar
	for kx: float in [-KAPI - 1.6, KAPI + 1.6]:
		HaritaSahne.kutu(st, Vector3(kx, (SUR_H + 2.5) * 0.5, SUR_Z + 1.2), Vector3(3.2, SUR_H + 2.5, d + 2.4), tas * 0.9)
		carp.call(Vector3(kx, (SUR_H + 2.5) * 0.5, SUR_Z + 1.2), Vector3(3.2, SUR_H + 2.5, d + 2.4))
	var tahta := Color(0.36, 0.25, 0.15)
	# Merdivenler: tırmanılabilir rampa (görsel: iki direk ve basamaklar)
	var egim := atan2(SUR_H, MERDIVEN_L)
	var boy := sqrt(SUR_H * SUR_H + MERDIVEN_L * MERDIVEN_L)
	var on_yuz := SUR_Z + d * 0.5
	for lx: float in MERDIVENLER:
		if absf(lx) == 13.0 and not araclar.is_empty() and int(araclar.get("kule", 0)) > (0 if lx < 0.0 else 1):
			kuleler[lx] = KusatmaAraci.kur(self, "kule", Vector3(lx, 0, on_yuz + KusatmaAraci.KULE_YOL))
			continue
		if absf(lx) == 13.0 and araclar.is_empty():
			var kule := preload("res://kod/oyun/kusatma_kulesi.gd").kur()
			kule.position = Vector3(lx, 0, on_yuz)
			add_child(kule)
			continue
		var orta := Vector3(lx, SUR_H * 0.5, on_yuz + MERDIVEN_L * 0.5)
		var rampa := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 0.2, boy)
		rampa.shape = bs
		rampa.position = orta
		rampa.rotation.x = egim
		govde.add_child(rampa)
		for yan: float in [-0.7, 0.7]:
			var dm := MeshInstance3D.new()
			var dk := BoxMesh.new()
			dk.size = Vector3(0.14, 0.14, boy + 0.6)
			dm.mesh = dk
			dm.position = orta + Vector3(yan, 0.1, 0)
			dm.rotation.x = egim
			dm.material_override = _ahsap_malzeme()
			add_child(dm)
		for i in 10:
			var t := (i + 0.5) / 10.0
			HaritaSahne.kutu(st, Vector3(lx, SUR_H * t + 0.08, on_yuz + MERDIVEN_L * (1.0 - t)), Vector3(1.4, 0.08, 0.16), tahta)
	# Savunmada içeriden sura çıkan iki rampa
	if savunma:
		for lx: float in [-10.0, 10.0]:
			var orta := Vector3(lx, SUR_H * 0.5, SUR_Z - 2.0 - MERDIVEN_L * 0.5)
			var rampa := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(2.4, 0.2, boy)
			rampa.shape = bs
			rampa.position = orta
			rampa.rotation.x = -egim
			govde.add_child(rampa)
			for i in 12:
				var t := (i + 0.5) / 12.0
				HaritaSahne.kutu(st, Vector3(lx, SUR_H * t * 0.5 + 0.04, SUR_Z - 2.0 - MERDIVEN_L * (1.0 - t)), Vector3(2.4, SUR_H * t + 0.08, MERDIVEN_L / 12.0), tas * 0.9)
	# Kapı: koçbaşı kırana kadar kapalı
	kapi_can = KAPI_AZAMI
	koc_ekibi = 0
	_vurus = 0.0
	kapi_kirik = false
	var kapi := StaticBody3D.new()
	kapi.set_meta("temas_malzeme", "tahta")
	add_child(kapi)
	var kc := CollisionShape3D.new()
	var kb := BoxShape3D.new()
	kb.size = Vector3(KAPI * 2, SUR_H - 1.5, 0.5)
	kc.shape = kb
	kapi.add_child(kc)
	kapi.position = Vector3(0, (SUR_H - 1.5) * 0.5, on_yuz - 0.6)
	var km := MeshInstance3D.new()
	var kbm := BoxMesh.new()
	kbm.size = kb.size
	km.mesh = kbm
	km.material_override = _ahsap_malzeme()
	kapi.add_child(km)
	for yy: float in [0.8, 2.6]:
		var demir := MeshInstance3D.new()
		var dbm := BoxMesh.new()
		dbm.size = Vector3(KAPI * 2, 0.18, 0.6)
		demir.mesh = dbm
		demir.position.y = yy - (SUR_H - 1.5) * 0.5
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(0.2, 0.2, 0.22)
		dmat.metallic = 0.6
		demir.material_override = dmat
		kapi.add_child(demir)
	_kapi = kapi
	_araclari_kur()
	# Koçbaşı: çatılı, tekerlekli kütük
	koc = Node3D.new()
	koc.position = Vector3(0, 0, 4.0)
	add_child(koc)
	var catim := MeshInstance3D.new()
	var prizma := PrismMesh.new()
	prizma.size = Vector3(2.6, 1.4, 5.0)
	catim.mesh = prizma
	catim.position.y = 2.6
	catim.material_override = _ahsap_malzeme()
	koc.add_child(catim)
	for kx: float in [-1.2, 1.2]:
		for kz: float in [-2.0, 2.0]:
			var direk := MeshInstance3D.new()
			var dbm2 := BoxMesh.new()
			dbm2.size = Vector3(0.18, 2.0, 0.18)
			direk.mesh = dbm2
			direk.position = Vector3(kx, 1.4, kz)
			direk.material_override = _ahsap_malzeme()
			koc.add_child(direk)
			var teker := MeshInstance3D.new()
			var tc := CylinderMesh.new()
			tc.top_radius = 0.4
			tc.bottom_radius = 0.4
			tc.height = 0.18
			teker.mesh = tc
			teker.rotation.z = PI * 0.5
			teker.position = Vector3(kx * 1.1, 0.4, kz)
			teker.material_override = _ahsap_malzeme()
			koc.add_child(teker)
	var kutuk := MeshInstance3D.new()
	var kcm := CylinderMesh.new()
	kcm.top_radius = 0.28
	kcm.bottom_radius = 0.32
	kcm.height = 6.0
	kutuk.mesh = kcm
	kutuk.rotation.x = PI * 0.5
	kutuk.position = Vector3(0, 1.3, -0.6)
	kutuk.material_override = _ahsap_malzeme()
	koc.add_child(kutuk)
	_kutuk = kutuk
	if not araclar.is_empty() and int(araclar.get("koc", 1)) == 0:
		koc.free()
		koc = null
	# Surların ardında şehir
	var catilar := [Color(0.55, 0.25, 0.18), Color(0.45, 0.22, 0.16), Color(0.35, 0.28, 0.22)]
	if biyom == "col":
		catilar = [Color(0.85, 0.78, 0.62)]
	if ic_duzen:
		_ic_sehir(st, r, tas, catilar, carp)
	var ev_sayisi := (34 if kusatma == "sehir" else 10) if not ic_duzen else 0
	for i in ev_sayisi:
		var p := Vector3(r.randf_range(-55, 55), 0, r.randf_range(-36, -75))
		p.y = yukseklik(p.x, p.z)
		var w := r.randf_range(4, 7)
		var dd := r.randf_range(5, 8)
		var h := r.randf_range(3.5, 6.5)
		var a := r.randf_range(-0.2, 0.2)
		HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(w, h, dd), tas * r.randf_range(0.85, 1.05), a)
		HaritaSahne.prizma(st, p + Vector3(0, h, 0), Vector3(w * 1.1, h * 0.55, dd * 1.08), catilar[r.randi() % catilar.size()], a)
	# İç kale
	var ic := Vector3(0, yukseklik(0, -58), -58) if not ic_duzen else Vector3(0, 0, -67)
	HaritaSahne.kutu(st, ic + Vector3(0, 8, 0), Vector3(14, 16, 14), tas * 0.95)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		HaritaSahne.kutu(st, ic + Vector3(cos(a) * 9.5, 10, sin(a) * 9.5), Vector3(4.5, 20, 4.5), tas * 0.9)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kaplama.malzeme("tas_duvar", true, 0.3)
	add_child(mi)
	# Sancaklar
	var renk: Color = Kampanya.bekleyen_savas.get("kurulum", {}).get("d_renk", Savas.KIRMIZI)
	for sx: float in [-24.0, 24.0]:
		_sancak(Vector3(sx, SUR_H + 4.0, SUR_Z), renk, 4.0)
	if ic_duzen:
		_sancak(Vector3(0, 16.0, -67), renk, 5.0)
		for sx: float in [-24.0, 24.0]:  # sancak kuleyle birlikte iner
			for c in get_children().filter(func(n): return n is MeshInstance3D and absf(n.position.x - sx) < 1.0 and n.position.y > SUR_H + 4.5 and absf(n.position.z - SUR_Z) < 0.5):
				c.reparent(_kuleler_d[sx])
		# Önceki hücumun onarılmamış gedikleri açık başlar
		var h := float(araclar.get("hasar", 0.0))
		if h >= 0.15:
			sur_yik(GEDIK)
		if h >= 0.35:
			sur_yik(-GEDIK)
		eski_gedik = gedikler.size()
		var ah := agir_hedef()
		if eski_gedik > 0 and is_instance_valid(batarya) and not ah.is_empty():
			if ah[0] == "gedik":
				batarya.yonel(Vector3(ah[1], 3.0, SUR_Z + 2.0), _parcalar[ah[1]])
			else:
				batarya.yonel(Vector3(ah[1], 5.0, SUR_Z + 3.0), null)

func _yikilir_kule(kx: float, b: Vector3, tas: Color) -> void:
	var g := StaticBody3D.new()
	g.set_meta("temas_malzeme", "tas")
	g.position = Vector3(kx, 0, SUR_Z)
	add_child(g)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b
	cs.shape = bs
	cs.position.y = b.y * 0.5
	g.add_child(cs)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	HaritaSahne.kutu(st, Vector3(0, b.y * 0.5, 0), b, tas * 0.92)
	for i in 4:
		var a := i * PI * 0.5
		HaritaSahne.kutu(st, Vector3(cos(a) * 2.8, b.y + 0.6, sin(a) * 2.8), Vector3(1.4, 1.2, 1.4), tas)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kaplama.malzeme("tas_duvar", true, 0.3)
	g.add_child(mi)
	_kuleler_d[kx] = g

## Sokaklar, iç sur ve iç kapı. Ana sokak (|x| < 6) kapıdan iç kapıya çıkar.
func _ic_sehir(st: SurfaceTool, r: RandomNumberGenerator, tas: Color, catilar: Array, carp: Callable) -> void:
	for yan: float in [-1.0, 1.0]:
		for i in 7 if kusatma == "sehir" else 4:
			var w := 5.0
			var x := yan * (8.6 + i * 6.6)
			var h := r.randf_range(3.6, 5.6)
			HaritaSahne.kutu(st, Vector3(x, h * 0.5, -41.6), Vector3(w, h, 4.6), tas * r.randf_range(0.85, 1.05))
			HaritaSahne.prizma(st, Vector3(x, h, -41.6), Vector3(w * 1.12, h * 0.5, 5.2), catilar[r.randi() % catilar.size()])
			carp.call(Vector3(x, h * 0.5, -41.6), Vector3(w, h, 4.6))
	# İç kalenin iki yanındaki uzak evler (çarpışmasız, avlunun dışında)
	for i in 16 if kusatma == "sehir" else 5:
		var p := Vector3(r.randf_range(18, 52) * (1.0 if i % 2 == 0 else -1.0), 0, r.randf_range(-54, -76))
		p.y = yukseklik(p.x, p.z)
		var h := r.randf_range(3.5, 6.5)
		var w := r.randf_range(4, 7)
		HaritaSahne.kutu(st, p + Vector3(0, h * 0.5, 0), Vector3(w, h, 6.0), tas * r.randf_range(0.85, 1.05), r.randf_range(-0.2, 0.2))
		HaritaSahne.prizma(st, p + Vector3(0, h, 0), Vector3(w * 1.1, h * 0.55, 6.5), catilar[r.randi() % catilar.size()])
		carp.call(p + Vector3(0, h * 0.5, 0), Vector3(w, h, 6.0))
	# İç kale
	carp.call(Vector3(0, 8, -67), Vector3(20, 16, 20))
	var ih := 4.4
	for yan: float in [-1.0, 1.0]:
		var m := Vector3(yan * (KAPI + 64.0) * 0.5, ih * 0.5, IC_Z)
		HaritaSahne.kutu(st, m, Vector3(64.0 - KAPI, ih, 1.6), tas * 0.88)
		carp.call(m + Vector3(0, 1.5, 0), Vector3(64.0 - KAPI, ih + 3.0, 1.6))
		HaritaSahne.kutu(st, Vector3(yan * (KAPI + 1.2), 3.2, IC_Z), Vector3(2.4, 6.4, 3.0), tas * 0.95)
		carp.call(Vector3(yan * (KAPI + 1.2), 3.2, IC_Z), Vector3(2.4, 6.4, 3.0))
	HaritaSahne.kutu(st, Vector3(0, 4.9, IC_Z), Vector3(KAPI * 2, 1.4, 1.6), tas * 0.95)
	var x := -40.0
	while x < 40.0:
		if absf(x) > KAPI + 3.0:
			HaritaSahne.kutu(st, Vector3(x, ih + 0.4, IC_Z + 0.5), Vector3(1.0, 0.8, 0.5), tas * 0.95)
		x += 2.0
	_ic_kapi = StaticBody3D.new()
	_ic_kapi.set_meta("temas_malzeme", "ahsap")
	_ic_kapi.position = Vector3(0, 2.1, IC_Z)
	add_child(_ic_kapi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(KAPI * 2, 4.2, 0.4)
	cs.shape = bs
	_ic_kapi.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	mi.material_override = _ahsap_malzeme()
	_ic_kapi.add_child(mi)
	ic_kapi_can = IC_KAPI_AZAMI
	ic_kapi_kirik = false

func _moloz(m: Vector3, genis: float, tas: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = int(m.x * 10.0)
	for i in 16:
		var b := Vector3(r.randf_range(0.4, 1.3), r.randf_range(0.2, 0.55), r.randf_range(0.4, 1.2))
		HaritaSahne.kutu(st, Vector3(r.randf_range(-genis, genis), b.y * 0.4, r.randf_range(-2.6, 3.4)), b, tas * r.randf_range(0.75, 1.0), r.randf() * TAU)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kaplama.malzeme("tas_duvar", true, 0.3)
	mi.position = m
	add_child(mi)

## Sur parçası çöker: gedik açılır.
func sur_yik(x: float) -> void:
	if gedikler.has(x):
		return
	var pr = _parcalar.get(x)
	if is_instance_valid(pr):
		pr.queue_free()
	gedikler.append(x)
	for a in KusatmaAraci.hepsi.duplicate():
		if a.tur == "sur" and absf(a.position.x - x) < 2.5:
			a.cok()  # üstündeki balista da düşer
	gedik = true
	_moloz(Vector3(x, 0, SUR_Z), 1.9, Color(0.66, 0.63, 0.57))

## Köşe kulesi çöker; üstündeki balista da gider. Yıkıntı geçit vermez.
func kule_yik(x: float) -> void:
	var g = _kuleler_d.get(x)
	if not is_instance_valid(g) or g.is_queued_for_deletion():
		return
	g.queue_free()
	yikilan_kule += 1
	var y := StaticBody3D.new()
	y.set_meta("temas_malzeme", "tas")
	y.position = Vector3(x, 1.1, SUR_Z)
	add_child(y)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(6.5, 12.0, 6.5)
	cs.shape = bs
	y.add_child(cs)
	var k := _kutu(Vector3(6.3, 2.2, 6.3), y.position, Kaplama.malzeme("tas_duvar"))
	k.rotation_degrees = Vector3(3, 0, -4)
	_moloz(Vector3(x, 1.9, SUR_Z), 2.6, Color(0.66, 0.63, 0.57))
	for a in KusatmaAraci.hepsi.duplicate():
		if a.tur == "sur" and absf(a.position.x - x) < 3.0:
			a.cok()

## Ağır mancınığın sıradaki hedefi: [tür, x]; bitmişse boş.
static func agir_hedef() -> Array:
	for x in [GEDIK, -GEDIK]:
		if not gedikler.has(x) and (ic_duzen or x > 0.0):
			return ["gedik", x]
	if ic_duzen:
		for x in [-24.0, 24.0]:
			if is_instance_valid(_kuleler_d.get(x)) and not _kuleler_d[x].is_queued_for_deletion():
				return ["kule", x]
	return []

## İç kapıya balta ve omuz vuranlar; true: şimdi kırıldı.
static func ic_kapi_vur(kisi: int, delta: float) -> bool:
	if ic_kapi_kirik or kisi <= 0:
		return false
	ic_kapi_can = maxf(0.0, ic_kapi_can - 7.0 * mini(kisi, 6) * delta)
	if ic_kapi_can > 0.0:
		return false
	ic_kapi_kirik = true
	if is_instance_valid(_ic_kapi):
		_ic_kapi.queue_free()
	return true

## Bu savaşta surların aldığı hasar (0..1); kampanyaya yazılır.
static func sur_hasari() -> float:
	if not ic_duzen:
		return 0.0
	return 0.2 * maxi(0, gedikler.size() - eski_gedik) + 0.15 * yikilan_kule + (0.1 if kapi_kirik else 0.0) + (0.05 if ic_kapi_kirik else 0.0)

## p noktasından geçilecek açık gedik; yoksa INF.
static func gedik_seridi(p: Vector3) -> float:
	if not gedik:
		return INF
	for x in gedikler if not gedikler.is_empty() else [GEDIK]:
		var yan: float = p.x * signf(x)
		if yan > 7.5 and yan < 22.0:
			return x
	return INF

static func ic_kapi_yolu(p: Vector3) -> Vector3:
	var a := Vector3(clampf(p.x, -1.6, 1.6), 0, IC_Z + 1.4 if not ic_kapi_kirik else IC_Z - 3.0)
	if absf(p.x) > 4.5:
		a = Vector3(0, 0, -36.5)  # evlerin önünden ana sokağa
	elif absf(p.x) > 1.8 and p.z < IC_Z + 3.0:
		a = Vector3(0, 0, IC_Z + 3.0)
	a -= p
	a.y = 0
	return a.normalized() if a.length() > 0.5 else Vector3.ZERO

## Kampta yapılan mancınık ve balistalar ile garnizonun sur balistaları
func _araclari_kur() -> void:
	if araclar.is_empty():
		return
	if is_instance_valid(batarya):
		KusatmaAraci.kur(self, "agir", batarya.position)
	for i in mini(2, int(araclar.get("mancinik", 0))):
		KusatmaAraci.kur(self, "mancinik", Vector3(-8.0 if i == 0 else 8.0, 0, 9.0))
	for i in mini(2, int(araclar.get("balista", 0))):
		KusatmaAraci.kur(self, "balista", Vector3(-19.0 if i == 0 else 24.0, 0, 3.0))
	for i in mini(2, int(araclar.get("sur", 0))):
		KusatmaAraci.kur(self, "sur", Vector3(-24.0 if i == 0 else 24.0, SUR_H + 4.0, SUR_Z + 2.3) if not savunma else Vector3(17.2 if i == 0 else -17.2, SUR_H, SUR_Z + 0.6)).rotation.y = PI

## Kule yanaşmadan bu noktadan sura çıkılmaz.
static func cikis_acik(lx: float) -> bool:
	return not kuleler.has(lx) or not is_instance_valid(kuleler[lx]) or kuleler[lx].bitti

var _ahsap: StandardMaterial3D

func _ahsap_malzeme() -> StandardMaterial3D:
	if _ahsap == null:
		_ahsap = Kaplama.malzeme("ahsap_kalas").duplicate()
		_ahsap.vertex_color_use_as_albedo = false
		_ahsap.albedo_color = (Color(0.42, 0.3, 0.19).srgb_to_linear() * Kaplama.carpan("ahsap_kalas").srgb_to_linear()).linear_to_srgb()
	return _ahsap

## Koçbaşının ön ucu kapıya ne kadar uzak?
static func koc_kapiya() -> float:
	if koc == null:
		return INF
	return koc.position.z - (SUR_Z + 2.0 + 2.6)

## Koçbaşı ilerler (iticiler yanındaysa) ve kapıya vurur. Savaş her karede çağırır.
static var _vurus := 0.0
static func koc_durumu() -> String:
	if kapi_kirik:
		return "Geçit açık"
	var kalan := koc_kapiya()
	var durum := "Ekip bekliyor"
	if koc_ekibi > 0:
		durum = "%d m" % ceili(kalan) if kalan > 0.001 else "Darbe %%%d" % int(100 * _vurus / DARBE_SURESI)
	return "Kapı %%%d  ·  Koçbaşı %d/4  ·  %s" % [ceili(100 * kapi_can / KAPI_AZAMI), koc_ekibi, durum]

static func koc_guncelle(delta: float, itici: int) -> bool:
	if not is_instance_valid(koc) or kapi_kirik:
		return false
	koc_ekibi = clampi(itici, 0, 4)
	if koc_ekibi == 0:
		# Ekip dağılırsa hazırlanan darbe yavaşça boşa gider.
		_vurus = maxf(0.0, _vurus - delta)
	else:
		var hiz := 0.5 + 0.25 * koc_ekibi
		var yol := clampf(koc_kapiya(), 0.0, hiz * delta)
		koc.position.z -= yol
		_vurus += maxf(0.0, delta - yol / hiz)
		while _vurus + 0.000001 >= DARBE_SURESI:
			_vurus = maxf(0.0, _vurus - DARBE_SURESI)
			kapi_can = maxf(0.0, kapi_can - 90.0 * (0.6 + 0.1 * koc_ekibi))
			Ses.cal("temas_tahta", Vector3(0, 2, SUR_Z + 2.0), 4.0, 0.6)
			if kapi_can <= 0.0:
				kapi_kirik = true
				_vurus = 0.0
				if is_instance_valid(_kapi):
					_kapi.queue_free()
				break
	# Kütük geri çekilir, son çeyrekte kapıya hızla döner.
	var oran := _vurus / DARBE_SURESI
	_kutuk.position.z = -0.6 + 0.85 * minf(oran / 0.75, (1.0 - oran) / 0.25)
	return kapi_kirik

## Kuşatmada yükseltiye (sura) ya da surun ardına giden yol: merdiven ya da kırık kapı.
## 0: surun önünde, 1: sur tepesinde, 2: surun ardında, 3: iç avluda
static func taraf(p: Vector3) -> int:
	if p.y > 3.0:
		return 1
	# Kapalı dış kapının kemeri şehrin içinden sayılır: orada sıkışana içeriden ulaşılır
	if p.z > (SUR_Z if not ic_duzen or kapi_kirik or absf(p.x) > KAPI else SUR_Z + 1.4):
		return 0
	return 3 if ic_duzen and p.z < IC_Z else 2

## Kuleler suru dört bağımsız bölüme ayırır.
static func sur_merdiveni(x: float) -> float:
	return signf(x if x != 0.0 else 1.0) * (13.0 if absf(x) < 24.0 else 33.0)

static func sur_gecisi(p: Vector3, hedef: Vector3) -> bool:
	return taraf(hedef) == 1 and p.y > 0.4 and (sur_merdiveni(p.x) != sur_merdiveni(hedef.x) or p.z > SUR_Z + 1.0)

const IC_RAMPA := 10.0

## Savunmada içerideki taş merdivenler: sokaktan sura çıkış. Merdivende değilse ve
## gerek yoksa Vector3.INF döner.
static func _ic_rampa_yolu(p: Vector3, hedef: Vector3) -> Vector3:
	var ust := SUR_Z - 2.0
	var ayak := ust - MERDIVEN_L
	var rx := IC_RAMPA * signf(p.x if absf(p.x) > 1.0 else (hedef.x if hedef.x != 0.0 else 1.0))
	var dx := absf(p.x - rx)
	var cikar := taraf(hedef) == 1
	if p.y > 0.35 and p.z < ust and p.z > ayak - 0.5 and dx < 1.7:  # merdivenin üstünde
		return Vector3(clampf((rx - p.x) * 2.0, -0.4, 0.4), 0, 1.0 if cikar else -1.0).normalized()
	if not cikar or taraf(p) != 2:
		return Vector3.INF
	if dx < 1.0 and p.z < ayak + 0.6 and p.z > ayak - 1.6:
		return Vector3(clampf((rx - p.x) * 2.0, -0.4, 0.4), 0, 1.0).normalized()
	if p.z > ayak - 0.4 and dx < 1.8:  # merdivenin altında ya da dibinde: önce yana
		return Vector3(1.0 if p.x >= rx else -1.0, 0, -0.3).normalized()
	if p.z > ayak - 0.4:
		return Vector3(0, 0, -1)
	var a := Vector3(rx, 0, ayak - 0.9) - p
	a.y = 0
	return a.normalized() if a.length() > 0.1 else Vector3(0, 0, 1)

static func kusatma_yolu(p: Vector3, hedef: Vector3) -> Vector3:
	if savunma:
		var ry := _ic_rampa_yolu(p, hedef)
		if ry.is_finite():
			return ry
	var on_yuz := SUR_Z + 2.0
	var tp := taraf(p)
	var th := taraf(hedef)
	if tp == 2 and th == 3:
		return ic_kapi_yolu(p)
	if tp == 3:
		if th == 3 or not ic_kapi_kirik:
			return Vector3.ZERO
		var c := Vector3(0, 0, IC_Z + 3.0 if absf(p.x) < 1.8 else IC_Z - 3.0) - p
		c.y = 0
		return c.normalized()
	if th == 3:  # önce şehre gir
		hedef = Vector3(0, 0, SUR_Z - 8.0)
		th = 2
	if ic_duzen and th == 2 and p.z > SUR_Z + 0.6 and p.z < on_yuz + 5.6:
		for lx: float in MERDIVENLER:
			if absf(p.x - lx) > 3.0 or not cikis_acik(lx):
				continue
			if p.y > 0.4:
				if absf(p.x - lx) < 1.7:  # rampada: mazgalı geçene kadar düz çık
					return Vector3(clampf((lx - p.x) * 2.0, -0.4, 0.4), 0, -1).normalized()
			elif gedik_seridi(p) == INF and not kapi_kirik:
				# Rampanın altına düşen önce yana, sonra ayağın önüne çıkar
				return Vector3(1.0 if p.x >= lx else -1.0, 0, 0.3).normalized() if absf(p.x - lx) < 1.7 else Vector3(0, 0, 1)
	if sur_gecisi(p, hedef):
		# Üst yarıda taraf() zaten 1. Mazgaldan geçmeden yana kırma.
		var lx := sur_merdiveni(p.x)
		var inis := lx != sur_merdiveni(hedef.x)
		if inis and p.z <= on_yuz - 1.0 and absf(lx - p.x) > 0.4:
			return Vector3(lx - p.x, 0, SUR_Z - p.z).normalized()
		return Vector3(clampf((lx - p.x) * 2.0, -0.4, 0.4), 0, 1 if inis else -1).normalized()
	if tp == 2:
		# İçeriden dışarı yalnız kırık kapıdan
		if th == 0 and kapi_kirik:
			var a := Vector3(0, 0, on_yuz + 2.0) - p
			if p.z < SUR_Z - 2.5 and absf(p.x) > 1.2:
				a = Vector3(0, 0, SUR_Z - 3.5) - p
			a.y = 0
			return a.normalized()
		return Vector3.ZERO
	if tp == 1:
		if th == 0:
			# En yakın merdivenin başına, sonra aşağı
			var en: float = MERDIVENLER[0]
			for lx: float in MERDIVENLER:
				if absf(lx - p.x) < absf(en - p.x):
					en = lx
			if absf(p.x - en) < 0.7:
				return Vector3(0, 0, 1)
			var a := Vector3(en, p.y, on_yuz - 1.0) - p
			a.y = 0
			return a.normalized()
		var a := hedef - p
		a.y = 0
		return a.normalized() if a.length() > 0.01 else Vector3.ZERO
	var gx := gedik_seridi(p)
	if gx < INF and th == 2:
		var nokta := Vector3(gx, p.y, SUR_Z - 4.0 if absf(p.x - gx) < 1.2 else SUR_Z + 4.0)
		return (nokta - p).normalized()
	if kapi_kirik and th != 1 and (hedef.y < 2.5 or absf(hedef.x) < 8.0):
		# Kapıdan geç
		var kapi_on := Vector3(0, 0, on_yuz + 2.0)
		if absf(p.x) > 1.6 and p.z < on_yuz + 4.0 and p.z > on_yuz - 0.5:
			return (kapi_on - p).normalized() * Vector3(1, 0, 1)
		var ic := Vector3(clampf(p.x, -1.5, 1.5), 0, on_yuz - 6.0)
		var hedef_n := kapi_on if absf(p.x) > 1.6 else ic
		var a := hedef_n - p
		a.y = 0
		return a.normalized()
	# En yakın merdiven
	var en := 0.0
	var en_d := INF
	for lx: float in MERDIVENLER:
		if th != 1 and not cikis_acik(lx):
			continue
		# Sur parçaları kulelerle ayrılır. Hedefin merdivenini kullan.
		var dd := absf(lx - hedef.x) if th == 1 else absf(lx - p.x) + absf(lx - hedef.x) * 0.5
		if dd < en_d:
			en_d = dd
			en = lx
	if not cikis_acik(en):  # kule yürürken ardında bekle
		var ard := Vector3(en + clampf(p.x - en, -2.0, 2.0), 0, kuleler[en].position.z + MERDIVEN_L + 3.0) - p
		ard.y = 0
		return ard.normalized() if ard.length() > 1.0 else Vector3.ZERO
	var taban := Vector3(en, 0, on_yuz + MERDIVEN_L + 0.8)
	if absf(p.x - en) < 1.0 and p.z < taban.z + 0.5:
		return Vector3(clampf((en - p.x) * 2.0, -0.4, 0.4), 0, -1).normalized()  # tırman
	var a := taban - p
	a.y = 0
	return a.normalized()

func _kutu(boyut: Vector3, konum: Vector3, m: Material, aci := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = boyut
	mi.mesh = bm
	mi.material_override = m
	mi.position = konum
	mi.rotation_degrees = aci
	add_child(mi)
	return mi

func _silindir(r1: float, r2: float, boy: float, konum: Vector3, m: Material, dilim := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r2; cm.height = boy; cm.radial_segments = dilim; cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = konum
	add_child(mi)
	return mi

var _bayrak_s: Shader
func _bayrak_shader() -> Shader:
	if _bayrak_s:
		return _bayrak_s
	_bayrak_s = Shader.new()
	_bayrak_s.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 renk : source_color;
void vertex() {
	float u = UV.x;
	float t = TIME * 3.0;
	VERTEX.z += (sin(t + u * 5.0) * 0.12 + sin(t * 1.7 + u * 9.0 + UV.y * 2.0) * 0.04) * u;
}
void fragment() {
	float serit = step(0.82, UV.y) + step(UV.y, 0.18);
	vec3 c = mix(renk, renk * 0.45 + vec3(0.35, 0.3, 0.2), serit * 0.6);
	ALBEDO = c * (0.9 + 0.1 * sin(UV.x * 60.0));
	ROUGHNESS = 0.9;
	BACKLIGHT = renk * 0.3;
}
"""
	return _bayrak_s

func _sancak(konum: Vector3, renk: Color, boy := 6.0) -> void:
	_silindir(0.06, 0.08, boy, konum + Vector3(0, boy * 0.5, 0), _m(Color("4e3726")), 6)
	var bayrak := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.6, 2.4)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	pm.orientation = PlaneMesh.FACE_Z
	bayrak.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = _bayrak_shader()
	sm.set_shader_parameter("renk", renk)
	bayrak.material_override = sm
	bayrak.position = konum + Vector3(0.82, boy - 1.5, 0)
	add_child(bayrak)

func _kamp(merkez: Vector3, renk: Color) -> void:
	var bez := _kanvas(Color("cbbf9e"), false)
	var takim := _kanvas(renk.darkened(0.25), true)
	var takim_cadir := _kanvas(renk.darkened(0.3), false)
	var yon := signf(merkez.z)
	var cadirlar := [[], []]
	# Sırt çadırları
	for i in range(-3, 4):
		var yer := merkez + Vector3(i * 6.5 + rng.randf_range(-1, 1), 1.25, absf(i) * 1.6 * yon)
		cadirlar[posmod(i, 2)].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), yer))
		engeller.append([Vector2(yer.x, yer.z), 1.9, 2.5])
	for k in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pm := PrismMesh.new(); pm.size = Vector3(3.2, 2.5, 4.4)
		for t: Transform3D in cadirlar[k]:
			st.append_from(pm, 0, t)
		var cadir := MeshInstance3D.new()
		cadir.mesh = st.commit()
		cadir.material_override = bez if k == 0 else takim_cadir
		add_child(cadir)
	# Komutan otağı: yuvarlak, çizgili
	var otag := merkez + Vector3(0, 0, 9 * yon)
	_silindir(3.6, 3.6, 2.4, otag + Vector3(0, 1.2, 0), takim, 16)
	engeller.append([Vector2(otag.x, otag.z), 3.7, 5.0])
	_silindir(0.2, 3.9, 2.6, otag + Vector3(0, 3.7, 0), bez, 16)
	_sancak(otag + Vector3(0, 4.6, 0), renk, 3.5)
	for i in [-1, 1]:
		_sancak(merkez + Vector3(i * 12, 0, -yon * 9), renk)
	# Kamp ateşi
	var ates := merkez + Vector3(-14, 0, -2 * yon)
	var odun := []
	var tas := []
	for k in 5:
		odun.append([Vector3(0.14, 0.14, 1.1), Transform3D(Basis.from_euler(Vector3(0.35, k * TAU / 5.0, 0)), ates + Vector3(0, 0.12, 0))])
	for k in 8:
		var a := k * TAU / 8.0
		tas.append([Vector3(0.35, 0.25, 0.3), Transform3D(Basis(Vector3.UP, a), ates + Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75))])
	for mi: MeshInstance3D in [_toplu(odun, _m(Color("3a2a1c"))), _toplu(tas, _m(Color("6d6a64"), 0.9))]:
		mi.visibility_range_end = KUCUK_MENZIL
	Efekt.ates(self, ates + Vector3(0, 0.2, 0))
	# Fıçılar ve sandıklar
	var fici: Array[Transform3D] = []
	var sandik: Array[Transform3D] = []
	for k in 6:
		var p := merkez + Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-3, 5) * yon)
		if k % 2 == 0:
			for j in 3:  # üçlü öbek: ikisi ayakta, biri devrik
				var dn := Basis(Vector3.UP, k * 1.3 + j * 2.0)
				var yer := p + Vector3(cos(j * 2.1 + k), 0, sin(j * 2.1 + k)) * 0.55
				fici.append(Transform3D(dn if j < 2 else dn * Basis(Vector3.RIGHT, PI * 0.5), yer + (Vector3.ZERO if j < 2 else Vector3(0, 0.37, 0.4))))
		else:
			var d := Basis(Vector3.UP, deg_to_rad(rng.randf_range(0, 90)))
			sandik.append(Transform3D(d, p))
			sandik.append(Transform3D(d * Basis(Vector3.UP, 0.25), p + Vector3(0, 0.455, 0)))
			sandik.append(Transform3D(d * Basis(Vector3.UP, -0.1), p + d * Vector3(0.75, 0, 0)))
	_kucuk_coklu(load("res://modeller/cevre/varil/varil_hafif.res"), fici)
	_kucuk_coklu(load("res://modeller/cevre/sandik/sandik_hafif.res"), sandik)
	# Çit (ortada geçit)
	var cit: Array[Transform3D] = []
	for i in range(-9, 9):
		if absi(i) > 1 and i != -2:
			cit.append(Transform3D(Basis.IDENTITY, merkez + Vector3(i * 2.4 + 1.2, 0, -yon * 6.5)))
	_kucuk_coklu(load("res://modeller/cevre/cit/cit.res"), cit)

## Turnuva arenası: taş bariyerli kum meydan, kademeli taş tribünler ve kalabalık,
## iki kapı kulesi, onur locası, surlarda sancaklar, arkada şehir evleri.
const ARENA_KADEME := 7
const ARENA_KAPI := [PI * 0.5, PI * 1.5]  # kapı kulelerinin açıları (±z)
func _arena() -> void:
	var C := ARENA_MERKEZ
	var R := arena_r
	# Kum zemin: dokulu, normal haritalı
	var kum := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(R + 1.5, R + 1.5) * 2.0
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	kum.mesh = pm
	var km := ShaderMaterial.new()
	km.shader = load("res://assets/shader/arena_kum.gdshader")
	km.set_shader_parameter("toprak", load("res://dokular/cevre/arena_kumu/arena_kumu_diff.jpg"))
	km.set_shader_parameter("toprak_n", load("res://dokular/cevre/arena_kumu/arena_kumu_nor_gl.jpg"))
	km.set_shader_parameter("kaya", load("res://assets/doga/dokular/rocky_trail_diff.jpg"))
	km.set_shader_parameter("yaricap", R)
	km.set_shader_parameter("kenar", 1.0)
	kum.material_override = km
	kum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kum.position = C + Vector3(0, 0.025, 0)
	add_child(kum)

	var r := RandomNumberGenerator.new()
	r.seed = 11
	var tas := Color(0.62, 0.58, 0.51)
	var st := SurfaceTool.new()  # bütün taş yapı tek örgüde
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var govde := StaticBody3D.new()
	govde.set_meta("temas_malzeme", "tas")
	add_child(govde)
	var u := func(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
	var kapida := func(a: float, genis: float) -> bool:
		for k: float in ARENA_KAPI:
			if absf(wrapf(a - k, -PI, PI)) < genis:
				return true
		return false

	# 1) Bariyer duvarı: dövüş alanını çevreleyen 2 m'lik taş halka (çarpışmalı)
	var n := 48
	var bar_r := R + 0.45
	for i in n:
		var a := TAU * (i + 0.5) / n
		var uz := TAU * bar_r / n + 0.06
		var m: Vector3 = C + u.call(a) * bar_r
		HaritaSahne.kutu(st, m + Vector3(0, 1.0, 0), Vector3(uz, 2.0, 0.8), tas * r.randf_range(0.88, 1.0), -a + PI * 0.5)
		# Üst kenar taşı
		HaritaSahne.kutu(st, m + Vector3(0, 2.08, 0), Vector3(uz, 0.16, 1.0), tas * 1.05, -a + PI * 0.5)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(uz, 3.5, 0.8)
		cs.shape = bs
		cs.position = m + Vector3(0, 1.75, 0)
		cs.rotation.y = -a + PI * 0.5
		govde.add_child(cs)

	# 2) Tribünler: kademe kademe yükselen taş basamaklar (kapı kulelerinde boşluk)
	var t0 := R + 1.3
	var derin := 1.1
	var yuk := 0.55
	n = 64
	for k in ARENA_KADEME:
		var rr := t0 + derin * (k + 0.5)
		var h := 2.0 + yuk * (k + 1)
		for i in n:
			var a := TAU * (i + 0.5) / n
			if kapida.call(a, 0.24):
				continue
			var uz := TAU * rr / n + 0.08
			var ton: float = 0.92 if k % 2 == 0 else 1.0
			HaritaSahne.kutu(st, C + u.call(a) * rr + Vector3(0, h * 0.5, 0), Vector3(uz, h, derin + 0.02), tas * ton * r.randf_range(0.93, 1.0), -a + PI * 0.5)
	# 3) Dış sur: tribünlerin ardında yüksek duvar, mazgallar ve payandalar
	var dis_r := t0 + derin * ARENA_KADEME + 0.6
	var dis_h := 2.0 + yuk * ARENA_KADEME + 2.4
	n = 72
	for i in n:
		var a := TAU * (i + 0.5) / n
		if kapida.call(a, 0.2):
			continue
		var uz := TAU * dis_r / n + 0.1
		var m: Vector3 = C + u.call(a) * dis_r
		HaritaSahne.kutu(st, m + Vector3(0, dis_h * 0.5, 0), Vector3(uz, dis_h, 1.2), tas * r.randf_range(0.86, 0.98), -a + PI * 0.5)
		if i % 2 == 0:
			HaritaSahne.kutu(st, m + Vector3(0, dis_h + 0.45, 0) + u.call(a) * 0.3, Vector3(uz * 0.55, 0.9, 0.6), tas * 0.95, -a + PI * 0.5)
		if i % 6 == 0:
			HaritaSahne.kutu(st, m + u.call(a) * 1.0 + Vector3(0, dis_h * 0.4, 0), Vector3(1.2, dis_h * 0.8, 1.0), tas * 0.84, -a + PI * 0.5)
	# 4) Kapı kuleleri: içte kemerli karanlık giriş ve demir parmaklık
	var demir := _m(Color(0.16, 0.15, 0.14), 0.6)
	var parmaklik := []
	for ka: float in ARENA_KAPI:
		var d: Vector3 = u.call(ka)
		var yan := Vector3(-d.z, 0, d.x)
		var orta := C + d * (t0 + (dis_r - t0) * 0.5)
		var boy := dis_h + 3.0
		HaritaSahne.kutu(st, orta + Vector3(0, boy * 0.5, 0), Vector3(7.5, boy, dis_r - t0 + 1.6), tas * 0.9, -ka + PI * 0.5)
		# Mazgallar: kulenin iç ve dış kenarında üçer diş
		var kd := (dis_r - t0 + 1.6) * 0.5 - 0.4
		for sx: float in [-1.0, 1.0]:
			for j in 3:
				HaritaSahne.kutu(st, orta + yan * ((j - 1) * 2.9) + d * sx * kd + Vector3(0, boy + 0.5, 0), Vector3(1.2, 1.0, 0.8), tas * 0.95, -ka + PI * 0.5)
		# Kapı boşluğu (içe bakan yüzde karanlık giriş) ve parmaklık
		var yuz := C + d * (t0 - 0.82)
		_kutu(Vector3(3.2, 3.6, 0.1), yuz + Vector3(0, 1.8, 0), _m(Color(0.05, 0.045, 0.04)), Vector3(0, rad_to_deg(-ka + PI * 0.5), 0))
		HaritaSahne.kutu(st, yuz + Vector3(0, 3.9, 0) - d * 0.05, Vector3(4.0, 0.6, 0.3), tas * 1.1, -ka + PI * 0.5)
		for b in 7:
			var bx := (b - 3) * 0.48
			parmaklik.append([Vector3(0.07, 3.5, 0.07), Transform3D(Basis.IDENTITY, yuz + yan * bx + Vector3(0, 1.75, 0) - d * 0.1)])
		for b in 4:
			parmaklik.append([Vector3(3.2, 0.07, 0.07), Transform3D(Basis(Vector3.UP, -ka + PI * 0.5), yuz + Vector3(0, 0.5 + b * 0.95, 0) - d * 0.1)])
		_sancak(orta + Vector3(0, boy + 1.0, 0), Savas.MAVI if ka < PI else Savas.KIRMIZI, 5.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var tm := Kaplama.malzeme("tas_duvar", true, 0.4)
	mi.material_override = tm
	add_child(mi)
	_toplu(parmaklik, demir)

	_arena_susleri(C, R, t0, kapida)

	# 5) Onur locası: kırmızı örtülü, gölgelikli, en üst kademenin önünde
	var la := 0.0
	var ld: Vector3 = u.call(la)
	var lyan := Vector3(-ld.z, 0, ld.x)
	var lp := C + ld * (t0 + derin * 2.5)
	var lh := 2.0 + yuk * 3.0
	var ortu := _m(Color(0.42, 0.13, 0.11))
	var altin := _m(Color(0.62, 0.48, 0.22), 0.5)
	_kutu(Vector3(0.15, 2.2, 6.4), lp + Vector3(0, lh - 0.6, 0) - ld * 1.7, ortu, Vector3(0, rad_to_deg(-la), 0))
	for sx: float in [-1.0, 1.0]:
		_kutu(Vector3(0.22, 3.2, 0.22), lp + lyan * sx * 3.0 - ld * 1.5 + Vector3(0, lh + 1.6, 0), altin)
		_kutu(Vector3(0.22, 3.2, 0.22), lp + lyan * sx * 3.0 + ld * 1.0 + Vector3(0, lh + 1.6, 0), altin)
	_kutu(Vector3(3.0, 0.12, 6.8), lp + Vector3(0, lh + 3.25, 0) - ld * 0.25, ortu, Vector3(0, rad_to_deg(-la), 0))
	_kutu(Vector3(0.1, 0.7, 6.8), lp - ld * 1.75 + Vector3(0, lh + 2.9, 0), _m(Color(0.6, 0.47, 0.22)), Vector3(0, rad_to_deg(-la), 0))
	for sx: float in [-1.0, 1.0]:
		_sancak(lp + lyan * sx * 3.8 + Vector3(0, lh, 0), Color(0.42, 0.13, 0.11), 4.5)

	# 6) Surların üstünde sancaklar
	var renkler := [Color("7e3a2c"), Color("3f5274"), Color("a3843e"), Color("4a5a34"), Color("5d3f5a")]
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		if kapida.call(a, 0.3):
			continue
		_sancak(C + u.call(a) * (dis_r + 0.2) + Vector3(0, dis_h + 0.9, 0), renkler[k % renkler.size()], 4.0)

	# 7) Seyirciler: tek çizim çağrısında yüzlerce oturan kişi, hafif kıpırdanma
	_seyirciler(C, t0, derin, yuk, kapida, Vector3(la, 0, 0))

	# 8) Arenanın ardında şehir: sıvalı evler ve kırmızı çatılar, uzakta bir kule
	_arena_sehri(C, dis_r)

## Taş halkanın içini kaplayan ahşap bariyer ve üstünden sarkan sancaklar: iki çizim çağrısı.
func _arena_susleri(C: Vector3, R: float, t0: float, kapida: Callable) -> void:
	var yerler: Array[Transform3D] = []
	var n := int(TAU * R / 2.4)
	var gen := TAU * R / n / 2.4
	for i in n:
		var a := TAU * (i + 0.5) / n
		if kapida.call(a, 0.17):
			continue
		var y := Vector3(cos(a), 0, sin(a))
		yerler.append(Transform3D(Basis(Vector3.UP, -a - PI * 0.5).scaled_local(Vector3(gen, 1.15, 1)), C + y * (R - 0.06)))
	var mmi := _coklu(load("res://modeller/cevre/bariyer/bariyer.res"), yerler, null, false)
	mmi.name = "AhsapBariyer"
	mmi.visibility_range_end = KUCUK_MENZIL
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var renkler := [Color("8e3a2c"), Color("d8c9a0"), Color("39507a"), Color("b08a35"), Color("4c6238")]
	var k := 28
	for i in k:
		var a := TAU * (i + 0.5) / k
		if kapida.call(a, 0.26):
			continue
		var y := Vector3(cos(a), 0, sin(a))
		var d := Vector3(-y.z, 0, y.x)
		var o := C + y * (t0 - 0.02 - 1.34) + Vector3(0, 2.02, 0)
		var renk: Color = renkler[i % renkler.size()]
		# Kırlangıç kuyruğu flama ve ortasında açık şerit
		for f in [[0.42, 0.0, renk], [0.12, 0.012, renkler[(i + 1) % renkler.size()]]]:
			var g: float = f[0]
			var p: Vector3 = o - y * float(f[1])
			HaritaSahne._yuz(st, [p - d * g, p + d * g, p + d * g + Vector3(0, -0.8, 0), p - d * g + Vector3(0, -0.8, 0)], f[2], p + y)
			if g > 0.3:
				HaritaSahne._yuz(st, [p - d * g + Vector3(0, -0.8, 0), p + Vector3(0, -0.8, 0), p - d * g * 0.7 + Vector3(0, -1.12, 0)], f[2], p + y)
				HaritaSahne._yuz(st, [p + d * g + Vector3(0, -0.8, 0), p + Vector3(0, -0.8, 0), p + d * g * 0.7 + Vector3(0, -1.12, 0)], f[2], p + y)
	var mi := MeshInstance3D.new()
	mi.name = "Flamalar"
	mi.mesh = Kaplama.uv_yaz(st)
	mi.material_override = Kaplama.malzeme("keten", false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _seyirciler(C: Vector3, t0: float, derin: float, yuk: float, kapida: Callable, loca: Vector3) -> void:
	# Bütün seyirciler tek örgüde: köşe rengi kişinin rengi, UV.x kişinin salınım evresi,
	# UV.y parçanın yüksekliği (ayaklar oynamaz, gövde ve baş kıpırdar).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var kiyafet := [Color("6b4a32"), Color("56653f"), Color("8a7858"), Color("74403a"), Color("475872"), Color("9a8a6a"), Color("6e5a72"), Color("3c3530"), Color("a89270"), Color("7c6a3e")]
	var tenler := [Color(0.82, 0.64, 0.5), Color(0.72, 0.54, 0.4), Color(0.58, 0.42, 0.3), Color(0.86, 0.7, 0.58)]
	var saclar := [Color(0.16, 0.12, 0.09), Color(0.3, 0.2, 0.12), Color(0.45, 0.32, 0.18), Color(0.55, 0.5, 0.45)]
	var dolu := 0.72 if not Ayarlar.telefon() else 0.55
	# Parçalar: [merkez, boyut, renk türü (0 giysi, 1 koyu giysi, 2 ten, 3 saç), yükseklik etkisi]
	var parcalar := [
		[Vector3(0, 0.22, -0.18), Vector3(0.36, 0.16, 0.42), 1, 0.0],
		[Vector3(0, -0.05, -0.38), Vector3(0.32, 0.44, 0.14), 1, 0.0],
		[Vector3(0, 0.58, 0.02), Vector3(0.42, 0.58, 0.26), 0, 0.6],
		[Vector3(-0.27, 0.52, -0.05), Vector3(0.11, 0.42, 0.13), 0, 0.6],
		[Vector3(0.27, 0.52, -0.05), Vector3(0.11, 0.42, 0.13), 0, 0.6],
		[Vector3(0, 0.92, 0.0), Vector3(0.12, 0.1, 0.12), 2, 1.0],
		[Vector3(0, 1.07, -0.01), Vector3(0.2, 0.24, 0.22), 2, 1.0],
		[Vector3(0, 1.19, 0.02), Vector3(0.22, 0.08, 0.24), 3, 1.0],
	]
	for k in ARENA_KADEME:
		var rr := t0 + derin * (k + 0.5)
		var h := 2.0 + yuk * (k + 1)
		var adet := int(TAU * rr / 0.62)
		for i in adet:
			var a := TAU * (i + r.randf_range(-0.2, 0.2)) / adet
			if kapida.call(a, 0.27) or r.randf() > dolu:
				continue
			if absf(wrapf(a - loca.x, -PI, PI)) < 0.2 and k >= 1 and k <= 4:
				continue
			var p := C + Vector3(cos(a), 0, sin(a)) * (rr + 0.1) + Vector3(0, h + 0.02, 0)
			var o := r.randf_range(0.92, 1.08)
			var bas := Basis(Vector3.UP, -a - PI * 0.5 + r.randf_range(-0.35, 0.35)).scaled(Vector3(o, o, o))
			var renkler := [kiyafet[r.randi() % kiyafet.size()], kiyafet[r.randi() % kiyafet.size()].darkened(0.3), tenler[r.randi() % 4], saclar[r.randi() % 4]]
			var evre := r.randf()
			for pr in parcalar:
				_seyirci_kutu(st, p, bas, pr[0], pr[1], renkler[pr[2]], Vector2(evre, pr[3]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley;
void vertex() {
	// Kıpırdanma: öne eğilip doğrulma; ara sıra coşup yükselme
	float faz = UV.x * 6.283;
	float dalga = sin(TIME * 1.3 + faz) * 0.5 + 0.5;
	float coskun = smoothstep(0.7, 1.0, sin(TIME * 0.35 + faz * 0.5)) * step(0.5, fract(UV.x * 7.13));
	VERTEX.y += (dalga * 0.02 + coskun * 0.12) * UV.y;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
"""
	sm.shader = sh
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

const _KUTU_YUZLER := [
	[Vector3(0, 0, 1), [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
	[Vector3(0, 0, -1), [Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)]],
	[Vector3(1, 0, 0), [Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1)]],
	[Vector3(-1, 0, 0), [Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)]],
	[Vector3(0, 1, 0), [Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)]],
	[Vector3(0, -1, 0), [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1)]],
]
static func _seyirci_kutu(st: SurfaceTool, p: Vector3, bas: Basis, m: Vector3, b: Vector3, renk: Color, uv: Vector2) -> void:
	var h := b * 0.5
	for y in _KUTU_YUZLER:
		var nrm: Vector3 = (bas * (y[0] as Vector3)).normalized()
		var k: Array = []
		for c: Vector3 in y[1]:
			k.append(p + bas * (m + c * h))
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_color(renk)
			st.set_uv(uv)
			st.set_normal(nrm)
			st.add_vertex(k[idx])

func _arena_sehri(C: Vector3, dis_r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var sivalar := [Color("d8cbb0"), Color("cdbb98"), Color("b9a684"), Color("e0d5bf")]
	var catilar := [Color("8a4632"), Color("7a3e2e"), Color("6b4a3a"), Color("94553c")]
	for i in 46:
		var a := r.randf() * TAU
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.35:
			continue  # oyuncunun baktığı kapı yönü açık kalsın
		var d := dis_r + r.randf_range(4.0, 22.0)
		var p := C + Vector3(cos(a), 0, sin(a)) * d
		var g := Vector3(r.randf_range(4.0, 7.0), r.randf_range(3.5, 7.5), r.randf_range(4.0, 6.5))
		var aci := r.randf() * TAU
		HaritaSahne.kutu(st, p + Vector3(0, g.y * 0.5, 0), g, sivalar[r.randi() % 4] * r.randf_range(0.85, 1.0), aci)
		HaritaSahne.prizma(st, p + Vector3(0, g.y, 0), Vector3(g.x + 0.6, g.x * 0.45, g.z + 0.6), catilar[r.randi() % 4], aci)
	# İki kule
	for a: float in [PI * 0.15, PI * 1.25]:
		var p := C + Vector3(cos(a), 0, sin(a)) * (dis_r + 26.0)
		HaritaSahne.kutu(st, p + Vector3(0, 9, 0), Vector3(5, 18, 5), Color(0.7, 0.66, 0.6))
		HaritaSahne.prizma(st, p + Vector3(0, 18, 0), Vector3(6, 5, 6), Color("5e3a2e"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kaplama.malzeme("siva_duvar", true, 0.3)
	add_child(mi)
