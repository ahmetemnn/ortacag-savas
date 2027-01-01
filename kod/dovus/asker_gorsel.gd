class_name AskerGorsel
extends Node3D
## Mixamo modelini yükler, silahları el kemiklerine takar, takım rengini uygular ve
## animasyonları savaşçının durumuna ve hızına göre oynatır.

const MODELLER := {
	"paladin": "res://assets/karakterler/paladin.fbx",
	"sovalye": "res://assets/karakterler/knight.fbx",
	"okcu": "res://assets/karakterler/erika.fbx",
}

var savasci: Savasci
var govde: CharacterBody3D
var model: Node3D
var iskelet: Skeleton3D
var oynatici: AnimationPlayer
var _anim := ""
var _onceki_durum := -1
var okcu_mu := false
## Atlı: bacaklar eyerde oturma pozuna sabitlenir, üst gövde animasyonları oynar.
var binici := false
var binici_acilar := [42.0, 62.0, -62.0, 15.0]  # uyluk ileri, uyluk dışa, diz, ayak
var _kemikler := {}
const AyakIK := preload("res://kod/dovus/ayak_ik.gd")
var _ayak_ik: SkeletonModifier3D
var _kilic_ek: Node3D
var _kalkan_ek: Node3D
var _yay_ek: Node3D
## Performans: uzaktaki askerlerin iskeleti her karede değil, birkaç karede bir güncellenir
## (bkz. _aralik). Yalnız görseldir: dövüş zamanlaması Savasci'nin kendi sayaçlarındadır.
var _seyrek := false
var _biriken := 0.0
var _bekleme := 0
static var _sayac := 0
## Ölçüm: toplam AnimationPlayer.advance çağrısı (araclar/performans_test.gd okur).
static var ilerletme_sayaci := 0
var _onceki_evre := -1
var _tam_hiz := false
## Zafer: kazanan taraf savaş bitince silahını kaldırıp haykırır (bir kez).
var _zafer := -1.0
## OC-0031 · Yakın dövüş saldırısında oynatma konumu Savasci'nin durum süresinden
## hesaplanır (yalnız görsel; dövüş zamanlaması Savasci'de kalır). Her ilerletmede hız,
## oynatma konumu bu kareye ait hedefe tam varacak şekilde ayarlanır: seyrek
## güncellemede biriken süre kaldırmayı tepe noktasının ötesine taşımaz, kılıç temas
## karesinde Anims.ATAK "vurus" pozundadır, toparlanma "son" pozunda biter.
var _atak_hedef := -1.0  # bu karede olması gereken konum (< 0: saldırı evresi yok)
var _atak_son := 0.0     # bir önceki karenin hedefi
var _atak_bas := 0.0     # evrenin başladığı konum (bırakma ya da toparlanma başı)
var _temas_gosterildi := false
## Görünen askerde bu karede iskelet beklemeden güncellenmeli (durum geçişi, temas).
var _hemen := false
## Bu karede yeni animasyon başladı: geçişten önce biriken süre yeni animasyona ve
## karışıma eklenmesin (darbe ilk karesinden, kaldırma "bas" pozundan başlasın).
var _yeni_anim := false
## Son ilerletmede hesaplanan ayrıntı aralığı (8: görüş dışı).
var _son_aralik := 1
var _dt := 0.0
var _onceki_sure := 0.0
## Yalnız görsel silah değişimi: saldırı/darbe/ölüm her zaman öncelikli, gecikme yok.
var _silah_gecis := ""
var _silah_gecis_kalan := 0.0
var _silah_gecis_yeni := false
var _havada_sure := 0.0
var _dusus_gosterildi := false
var _inis_kalan := 0.0
var _binek_dusus := false
var _binis_kalan := 0.0
const BINIS_SURE := 0.28


## Animasyon anahtarını savaşçının kümesine göre çevirir (iki elli için "ik_" önekli).
func _k(ad: String) -> String:
	if savasci != null and savasci.kume != "" and Anims.kutuphane.has_animation(savasci.kume + ad):
		return savasci.kume + ad
	return ad

var model_adi := ""
var sinif := "kilic"

# Örgü değiştirilirken çizici önceki malzemeyi de okuyabilir. Yüzey başına
# son malzemeyi üst düğümde tut. Aynı karakteri boyadıkça liste büyümez.
var _boyalar := {}

func _boya_ver(mi: MeshInstance3D, i: int, boya: Material) -> void:
	mi.set_surface_override_material(i, boya)
	if not _boyalar.has(mi):
		_boyalar[mi] = {}
	_boyalar[mi][i] = boya

func kur(model_adi: String, takim_rengi: Color, boya := 0.3, kafa_gizle := false, sinif := "kilic") -> void:
	self.model_adi = model_adi
	self.sinif = sinif
	add_to_group(&"temas_golgesi")
	model = load(MODELLER[model_adi]).instantiate()
	add_child(model)
	model.rotation.y = PI  # Mixamo +Z'ye bakar, Godot'da ileri -Z
	iskelet = model.find_children("*", "Skeleton3D", true, false)[0]
	oynatici = model.find_children("*", "AnimationPlayer", true, false)[0]
	oynatici.add_animation_library("a", Anims.kutuphane)
	oynatici.playback_default_blend_time = 0.15
	_tam_hiz = kafa_gizle
	if not kafa_gizle:  # oyuncunun kendi gövdesi her zaman tam hızda
		_seyrek = true
		oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_sayac += 1
		_bekleme = _sayac % 4  # güncellemeleri karelere yay

	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			_orm_bagla(mi.get_active_material(i))
	if model_adi == "sovalye":
		boya = minf(boya, 0.1)  # krallık rengini kumaş taşır, zırh ve ten boyanmaz
	if boya > 0.0:
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m = mi.get_active_material(i)
				if m is StandardMaterial3D:
					var d: StandardMaterial3D = m.duplicate()
					d.albedo_color = Color.WHITE.lerp(takim_rengi, boya)
					_kumas_boya(d, takim_rengi)
					_boya_ver(mi, i, d)

	if model_adi != "okcu":
		var silah: Node3D
		match sinif:
			"topuz": silah = Silahlar.topuz()
			"balta": silah = Silahlar.balta()
			"mizrak": silah = Silahlar.mizrak()
			"iki_elli": silah = Silahlar.kilic(true)
			_: silah = Silahlar.kilic()
		# Kabza avuçta, namlu başparmak tarafından (elin +X yönü) çıkar.
		_kilic_ek = _tak("mixamorig_RightHand", silah, Vector3(0, 0.08, 0.03), Vector3(0, 0, -90))
		if sinif != "iki_elli":
			_kalkan_ek = _tak("mixamorig_LeftForeArm", Silahlar.kalkan(takim_rengi, Color("e8dcc0"), sinif == "mizrak"), Vector3(0, 0.18, -0.08), Vector3(0, 180, 0))
	else:
		okcu_mu = true
		_yay_ek = _tak("mixamorig_LeftHand", Silahlar.yay(), Vector3(0, 0.05, 0.03), Vector3(0, 0, 90))

	if kafa_gizle:
		# Birinci şahıs: başı küçült ki kamera kaskın içini görmesin.
		var b := iskelet.find_bone("mixamorig_Head")
		if b >= 0:
			iskelet.set_bone_pose_scale(b, Vector3.ONE * 0.01)
		for mi: MeshInstance3D in model.find_children("*Helmet*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

	_bekle_anim = "ok_bekle" if okcu_mu else _k("bekle")
	if not okcu_mu and savasci != null and savasci.kume == "" and not kafa_gizle and randf() < 0.4:
		_bekle_anim = "bekle2"  # bazıları farklı bekler
	_oynat(_bekle_anim)
	if is_instance_valid(govde):
		_ayak_ik = AyakIK.new()
		_ayak_ik.kur(self, govde, iskelet)
		_ayak_ik.active = false
		iskelet.add_child(_ayak_ik)

## Faz 5: renk dokusuna göre metal/pürüz haritası (araclar/karakter_doku.py). Kaynak malzeme bir kez bağlanır,
## renk ve rütbe kopyaları haritayı kendiliğinden taşır.
const ORM := {"paladin_0.png": "paladin_orm.png", "knight_0.png": "knight_orm.png", "erika_2.png": "erika_orm.png"}
static func _orm_bagla(m: Material) -> void:
	if not m is StandardMaterial3D or m.metallic_texture != null or m.albedo_texture == null:
		return
	var ad: String = ORM.get(m.albedo_texture.resource_path.get_file(), "")
	if ad == "":
		return
	var t: Texture2D = load("res://assets/karakterler/" + ad)
	m.metallic = 0.85
	m.metallic_texture = t
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.roughness = 1.0
	m.roughness_texture = t
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN

## Şövalyenin renksiz kumaşı (karakter_doku.kumas_ayir) krallık rengini ayrıntı katmanından alır.
static var _kumas_doku := {}
static func _kumas_boya(d: StandardMaterial3D, renk: Color) -> void:
	if d.albedo_texture == null or d.albedo_texture.resource_path.get_file() != "knight_0.png":
		return
	var a := renk.to_html(false)
	if not _kumas_doku.has(a):
		var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
		im.fill(renk)
		_kumas_doku[a] = ImageTexture.create_from_image(im)
	d.detail_enabled = true
	d.detail_mask = d.metallic_texture
	d.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	d.detail_albedo = _kumas_doku[a]
	d.detail_normal = d.normal_texture
	d.set_meta(&"kumas", renk)

## Zırh kademesi (0 paslı, 1 bakımlı, 2+ parlak) metal parçaların ışıltısını ayarlar.
static func _parlaklik(d: StandardMaterial3D, kademe: int) -> void:
	if d.metallic_texture == null:
		return
	kademe = clampi(kademe, 0, 2)
	d.metallic = [0.5, 0.85, 1.0][kademe]
	d.roughness = [1.0, 0.95, 0.78][kademe]

var _bekle_anim := "bekle"
var _v_yumusak := Vector3.ZERO
var _loco_sure := 0.0

func _hareket_anim_mi(a: String) -> bool:
	return a.ends_with("yuru") or a.ends_with("kos") or a.ends_with("geri") or a.ends_with("yan_sol") or a.ends_with("yan_sag")

## Oyuncu ve yaya okçularda silah değişimi. Kısa kılıcı yalnız gerektiğinde üret.
func yay_kus(acik: bool) -> void:
	var degisti := okcu_mu != acik
	if _yay_ek == null:
		var tur := (govde as Oyuncu).menzil_turu if govde is Oyuncu else "kisa_yay"
		var sag := tur in ["cirit", "firlatma_baltasi"]
		_yay_ek = _tak("mixamorig_RightHand" if sag else "mixamorig_LeftHand", Silahlar.menzilli(tur), Vector3(0, 0.05, 0.03), Vector3(0, 0, -90 if sag else 90))
	if not acik and _kilic_ek == null and govde is Okcu:
		var kisa := Silahlar.kilic()
		kisa.scale = Vector3(0.9, 0.75, 0.9)
		_kilic_ek = _tak("mixamorig_RightHand", kisa, Vector3(0, 0.08, 0.03), Vector3(0, 0, -90))
	if govde is Okcu:
		_bekle_anim = "ok_bekle" if acik else "bekle"
	_yay_ek.visible = acik
	if _kilic_ek: _kilic_ek.visible = not acik
	if _kalkan_ek: _kalkan_ek.visible = not acik and (savasci == null or savasci.kalkan or savasci.kalkan_can < 0.0)
	okcu_mu = acik
	_anim = ""
	_onceki_durum = -1
	_oynat("ok_bekle" if acik else "bekle", 0.2)
	_silah_gecis = ""
	_silah_gecis_kalan = 0.0
	_silah_gecis_yeni = false
	if degisti and is_instance_valid(savasci) and is_instance_valid(govde) and not binici:
		var anahtar := "ok_kus" if acik else _k("kilic_cek")
		# Cirit/balta gibi yayı fiziksel olarak takmayan menzilli silahlar için yay animasyonu yok.
		var yay_mi := not govde is Oyuncu or (govde as Oyuncu).menzil_turu.ends_with("yay") or (govde as Oyuncu).menzil_turu.ends_with("yayi")
		if (not acik or yay_mi) and Anims.kutuphane.has_animation(anahtar):
			_silah_gecis = anahtar
			_silah_gecis_kalan = 0.55 if acik else 0.38
			_silah_gecis_yeni = true

## Görsel geçişi yalnız hazır durumda sürdür. Savaşçı durumu ve okçu evresi değiştirilmez.
func _silah_gecis_uygula() -> bool:
	if _silah_gecis.is_empty():
		return false
	var v := govde.velocity if is_instance_valid(govde) else Vector3.ZERO
	var ev = govde.get("evre") if is_instance_valid(govde) and okcu_mu else null
	if binici or savasci.durum != Savasci.Durum.BOSTA or (ev != null and ev != Okcu.Evre.HAZIR) or Vector2(v.x, v.z).length() > 2.8:
		_silah_gecis_kalan = 0.0
	if _silah_gecis_kalan <= 0.0:
		_silah_gecis = ""
		_silah_gecis_yeni = false
		return false
	if _silah_gecis_yeni:
		_silah_gecis_yeni = false
		_hemen = true
		_yeni_anim = true
		_oynat(_silah_gecis, 0.10)
		var uzunluk := Anims.kutuphane.get_animation(_silah_gecis).length
		oynatici.speed_scale = clampf(uzunluk / _silah_gecis_kalan, 0.8, 2.2)
	_silah_gecis_kalan = maxf(0.0, _silah_gecis_kalan - _dt)
	return true


func _tak(kemik: String, parca: Node3D, konum: Vector3, aci: Vector3) -> BoneAttachment3D:
	var ek := BoneAttachment3D.new()
	ek.bone_name = kemik
	iskelet.add_child(ek)
	ek.add_child(parca)
	parca.position = konum
	parca.rotation_degrees = aci
	return ek

func _oynat(anahtar: String, karisim := -1.0) -> void:
	if _anim == anahtar and (oynatici.is_playing() or anahtar == "ik_blok"):
		return
	_anim = anahtar
	oynatici.speed_scale = 1.0
	oynatici.play("a/" + anahtar, karisim)

## Ata bindir: animasyonu elle ilerlet ki bacak pozu animasyondan sonra uygulansın.
func bindir() -> void:
	binici = true
	_binis_kalan = BINIS_SURE
	_inis_kalan = 0.0
	_havada_sure = 0.0
	_dusus_gosterildi = false
	if not _seyrek:
		_seyrek = true
		oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for n in ["Hips", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
		_kemikler[n] = iskelet.find_bone("mixamorig_" + n)

## Attan in: oyuncunun gövdesi yeniden normal (otomatik) animasyona döner.
func indir() -> void:
	binici = false
	_binis_kalan = 0.0
	_inis_kalan = 0.24
	rotation = Vector3.ZERO
	if _tam_hiz:
		_seyrek = false
		oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_anim = ""

func _binici_pozu(delta := 1.0) -> void:
	_binis_kalan = maxf(0.0, _binis_kalan - delta)
	var agirlik := 1.0 - _binis_kalan / BINIS_SURE
	var a: Array = binici_acilar
	var h: int = _kemikler["Hips"]
	iskelet.set_bone_pose_position(h, iskelet.get_bone_pose_position(h).lerp(iskelet.get_bone_rest(h).origin, agirlik))
	for taraf in ["Left", "Right"]:
		var isaret := 1.0 if taraf == "Left" else -1.0
		var ul: int = _kemikler[taraf + "UpLeg"]
		var q := iskelet.get_bone_rest(ul).basis.get_rotation_quaternion()
		q = q * Quaternion(Vector3.RIGHT, deg_to_rad(a[0])) * Quaternion(Vector3.FORWARD, deg_to_rad(a[1]) * isaret)
		iskelet.set_bone_pose_rotation(ul, iskelet.get_bone_pose_rotation(ul).slerp(q, agirlik))
		var l: int = _kemikler[taraf + "Leg"]
		iskelet.set_bone_pose_rotation(l, iskelet.get_bone_pose_rotation(l).slerp(iskelet.get_bone_rest(l).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(a[2])), agirlik))
		var f: int = _kemikler[taraf + "Foot"]
		iskelet.set_bone_pose_rotation(f, iskelet.get_bone_pose_rotation(f).slerp(iskelet.get_bone_rest(f).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(a[3])), agirlik))

func _process(delta: float) -> void:
	if savasci == null or oynatici == null:
		return
	_dt = delta
	_hemen = false
	_yeni_anim = false
	_durum_guncelle()
	if is_instance_valid(_ayak_ik):
		_ayak_ik.active = _ayak_ik.uygun()
	if _seyrek:
		_biriken += delta
		# Ölü beden: ölüm animasyonu bitince son poz donar, iskelet artık ilerletilmez.
		if savasci.durum == Savasci.Durum.OLU and not oynatici.is_playing():
			_biriken = 0.0
			_sayac_olu += 1
			if _sayac_olu % 20 == 0:  # cesede yaklaşınca gölgesi dönsün
				ortak_guncelle(get_viewport())
				_golge_ayari()
			return
		ortak_guncelle(get_viewport())
		_sayim += 1
		_bekleme -= 1
		if _bekleme > 0 and _beklemeden():
			_bekleme = 0
		if _bekleme <= 0:
			_son_aralik = _aralik()
			_golge_ayari()
			_bekleme = _son_aralik
			ilerletme_sayaci += 1
			if _yeni_anim:
				_biriken = minf(_biriken, delta)
			_atak_hizi(_biriken)
			oynatici.advance(_biriken)
			if binici:
				_binici_pozu(_biriken)
			_biriken = 0.0
	else:
		_atak_hizi(delta)  # otomatik oynatıcı bu karede aynı süre kadar ilerler

## Telefonda uzaktaki askerin gölgesi çizilmez: 60 kişilik savaşta çizimin yüzde kırkı gölgeydi.
const GOLGE_UZAK := 16.0
var _golgeli := true
var temas := 0.0  # temas gölgesinin koyuluğu (temas_golgesi.gd)
var _sayac_olu := randi() % 20
var _golge_agi: Array = []

func _golge_ayari() -> void:
	if not _kam_var:
		return
	var esik := GOLGE_UZAK + (1.5 if _golgeli else -1.5)
	var ac := not _telefon or Ayarlar.kalite == 2 or _kam_konum.distance_squared_to(global_position) < esik * esik
	if ac == _golgeli:
		return
	_golgeli = ac
	if ac:
		for mi in _golge_agi:
			if is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_golge_agi.clear()
	else:
		for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_golge_agi.append(mi)

## Seyrek askerde sıradaki güncellemeyi beklemek yanlış poz gösterecekse true.
## Görüş dışındaki asker (aralık 8) görüşe girdiği karede güncellenir; görünen askerde
## durum geçişi ve temas karesi bekletilmez. Geçişler seyrek olduğundan ek maliyet küçük.
func _beklemeden() -> bool:
	# Binicilerde görüş dışı aralık _aralik() içinde 4 ile sınırlı.
	if _son_aralik >= 8 or (binici and _son_aralik == 4):
		return _kam_var and _gorunur(global_position + Vector3(0, 0.9, 0), 1.3)
	return _hemen

## Saldırı evresinde oynatma hızını, önümüzdeki "sure" sonunda konum hedefe varacak
## şekilde ayarlar. Hedef gerideyse (tutma) hız sıfırdır: AnimationPlayer.pause()
## elle ilerletilen oynatıcıda advance() çağrısını durdurmaz, bu yüzden kullanılmaz.
func _atak_hizi(sure: float) -> void:
	if _atak_hedef < 0.0 or sure <= 0.0:
		return
	if _anim != savasci.atak_anahtar:
		return
	var fark := _atak_hedef - oynatici.current_animation_position
	oynatici.speed_scale = clampf(fark / sure, 0.0, 4.0)

## Kare başına bir kez hesaplanan ortak bilgiler: her asker kamerayı ayrı ayrı sormasın.
static var _ortak_kare := -1
static var _ortak_vp: Viewport
static var _kam_var := false
static var _kam_konum := Vector3.ZERO
static var _kam_duzlemler: Array[Plane] = []
static var _telefon := false
## Bir önceki karede seyrek güncellenen (ölü olmayan) görsel sayısı: kalabalık ölçüsü.
static var _kalabalik := 0
static var _sayim := 0

static func ortak_guncelle(vp: Viewport) -> void:
	var f := Engine.get_process_frames()
	if f == _ortak_kare and vp == _ortak_vp:
		return
	if f != _ortak_kare:
		_ortak_kare = f
		_kalabalik = _sayim
		_sayim = 0
		_telefon = Ayarlar.telefon()
	# Karakter oluşturma ekranı gibi alt görüntü alanları kendi kamerasıyla hesaplanır.
	_ortak_vp = vp
	var kam := vp.get_camera_3d() if vp != null else null
	_kam_var = kam != null
	if _kam_var:
		_kam_konum = kam.global_position
		_kam_duzlemler = kam.get_frustum()

## Görsel ayrıntı düzeyi (yalnız iskelet güncelleme sıklığı; oynanış etkilenmez):
## yakın askerler her karede, uzaklaştıkça 2, 4, 6 karede bir. Kalabalık savaşta orta
## ve uzak eşikler yaklaşır (yakın eşik sabit kalır). Yakın eşiğin dışında olup kamera
## görüş alanına girmeyenler 8 karede bir güncellenir.
func _aralik() -> int:
	if _tam_hiz:  # oyuncunun kendi gövdesi (atlıyken de) her karede
		return 1
	var a := lod_araligi(global_position + Vector3(0, 0.9, 0), 1.3, binici)
	if binici:
		a = mini(a, 4 if a == 8 else 2)  # atın üstündeki gövde atla birlikte akıcı kalsın
	return a

const KALABALIK_ESIK := 60
const EKRAN_DISI_YAKIN := 6.0

## Ortak ayrıntı düzeyi (AtModeli de kullanır). Önce ortak_guncelle çağrılmış olmalı.
## merkez/yaricap: görüş alanı testi için kabaca sınır küresi.
## yakin_tam: yakın eşiğin içinde ekran dışı olsa da her karede güncelle.
static func lod_araligi(merkez: Vector3, yaricap: float, yakin_tam := false) -> int:
	if not _kam_var:
		return 1
	var yakin := 9.0 if _telefon else 16.0
	# Çok kalabalıkta yakın dövüşün dışındaki iskeletler iki karede bir ilerler.
	if _kalabalik >= 120:
		yakin = 7.0 if _telefon else 10.0
	var orta := 28.0 if _telefon else 35.0
	var uzak := 42.0 if _telefon else 55.0
	if _kalabalik > KALABALIK_ESIK:
		var k := sqrt(float(KALABALIK_ESIK) / _kalabalik)
		orta = maxf(yakin + 4.0, orta * k)
		uzak = maxf(orta + 8.0, uzak * k)
	var d := _kam_konum.distance_squared_to(merkez)
	if d <= yakin * yakin:
		# Yakın ve görünen asker her karede. Kameranın hemen arkasındakiler (6 m dışı,
		# görüş alanı dışında) yalnız gölgeleriyle görünür: 2 karede bir yeter.
		if not yakin_tam and d > EKRAN_DISI_YAKIN * EKRAN_DISI_YAKIN and not _gorunur(merkez, yaricap):
			return 2
		return 1
	if not _gorunur(merkez, yaricap):
		return 8
	if d > uzak * uzak:
		return 6
	if d > orta * orta:
		return 4
	return 2

## Kabaca küre testi: sınır küresi kamera piramidiyle kesişiyor mu?
static func _gorunur(merkez: Vector3, yaricap: float) -> bool:
	for p in _kam_duzlemler:
		if p.distance_to(merkez) > yaricap:
			return false
	return true

## Gerçek düşme/iniş veya at kaybına ait görsel durum; savaş mantığına yazmaz.
func binek_dusus() -> void:
	_binek_dusus = true
	_inis_kalan = 0.0
	_anim = ""
	_onceki_durum = -1

func _hava_gecisi() -> bool:
	if not is_instance_valid(govde) or binici:
		_havada_sure = 0.0
		_dusus_gosterildi = false
		_inis_kalan = 0.0
		_binek_dusus = false
		return false
	var d := savasci.durum
	if _binek_dusus:
		if d == Savasci.Durum.SERSEM:
			# Yeni bağımsız darbe düşüşü keser.
			if _anim == "inis" and savasci.durum_suresi < _onceki_sure:
				_binek_dusus = false
				return false
			if _anim != "inis":
				_oynat("inis", 0.05)
				_hemen = true
				_yeni_anim = true
				oynatici.speed_scale = clampf(Anims.kutuphane.get_animation("inis").length / maxf(0.1, savasci._sersem), 0.6, 2.0)
			_onceki_durum = d
			_onceki_sure = savasci.durum_suresi
			return true
		_binek_dusus = false
	if d != Savasci.Durum.BOSTA or (okcu_mu and govde.get("evre") != Okcu.Evre.HAZIR):
		_havada_sure = 0.0
		_dusus_gosterildi = false
		_inis_kalan = 0.0
		return false
	if not govde.is_on_floor() and govde.velocity.y < -2.0:
		_havada_sure += _dt
		if _havada_sure >= 0.12:
			if not _dusus_gosterildi or _anim != "dusus":
				_oynat("dusus", 0.12)
				_hemen = true
				_yeni_anim = true
				_dusus_gosterildi = true
			return true
	elif govde.is_on_floor():
		_havada_sure = 0.0
		if _dusus_gosterildi:
			_dusus_gosterildi = false
			_inis_kalan = 0.28
		if _inis_kalan > 0.0:
			var yatay := Vector2(govde.velocity.x, govde.velocity.z).length()
			var ad := "inis_kos" if yatay > 2.2 else "inis"
			if _anim != ad:
				_oynat(ad, 0.1)
				_hemen = true
				_yeni_anim = true
				oynatici.speed_scale = clampf(Anims.kutuphane.get_animation(ad).length / 0.35, 0.8, 2.2)
			_inis_kalan = maxf(0.0, _inis_kalan - _dt)
			return true
	else:
		_havada_sure = 0.0
	return false

func _durum_guncelle() -> void:
	var d := savasci.durum
	_atak_hedef = -1.0
	if _zafer_kutlamasi(d):
		return
	if _hava_gecisi():
		return
	if _silah_gecis_uygula():
		return
	# Aynı duruma yeniden geçiş (sersemken yeni darbe) yalnız sürenin sıfırlanmasından
	# anlaşılır: Savasci.durum_suresi yalnız _gec'te sıfırlanır.
	var durum_degisti := d != _onceki_durum
	var yeni := durum_degisti or savasci.durum_suresi < _onceki_sure
	_onceki_durum = d
	_onceki_sure = savasci.durum_suresi
	if okcu_mu:
		_okcu_animasyonu(d, yeni)
		return

	match d:
		Savasci.Durum.KALDIR, Savasci.Durum.VURUS, Savasci.Durum.TOPARLAN:
			_atak_animasyonu(d, yeni)
		Savasci.Durum.BLOK:
			if yeni:
				_hemen = true
				_yeni_anim = true
			_oynat(_k("blok"), 0.1)
		Savasci.Durum.SERSEM:
			if yeni:
				_darbe_animasyonu(not durum_degisti)
		Savasci.Durum.OLU:
			if yeni:
				_anim = ""
				_hemen = true
				_yeni_anim = true
				_oynat(_k("olum" if randf() < 0.5 else "olum2"), 0.1)
		_:
			_hareket_animasyonu()

## Kaldır → vur → toparlan: hedef konum durum süresinden. Hız _atak_hizi'nda ayarlanır.
func _atak_animasyonu(d: int, yeni: bool) -> void:
	var anahtar := savasci.atak_anahtar
	var z: Dictionary = Anims.ATAK[anahtar]
	var t := savasci.durum_suresi
	# Saldırı animasyonu oynamıyorsa (ara durum kaçırıldı, oyuncu askeri devraldı)
	# evrenin başındaki pozdan başlat: başka animasyonun konumuyla devam etme.
	# Yeni kaldırma her zaman baştan başlar (önceki savuruşun toparlanması aynı animasyon olabilir).
	# (_anim yalnız _oynat'ta ve dışarıdan "" yapılarak değişir: her karede dize kurulmaz.)
	if (yeni and d == Savasci.Durum.KALDIR) or _anim != anahtar:
		_anim = ""
		_oynat(anahtar, 0.1)
		var bas: float = z.bas if d == Savasci.Durum.KALDIR else (z.tepe if d == Savasci.Durum.VURUS else z.vurus)
		oynatici.seek(bas, true)
		_atak_son = bas
		_hemen = true
		_yeni_anim = true
	match d:
		Savasci.Durum.KALDIR:
			if yeni:
				_hemen = true
			_atak_hedef = minf(z.bas + t, z.tepe)
		Savasci.Durum.VURUS:
			var esik: float = z.vurus - z.tepe
			if yeni:
				# Bırakma anındaki kaldırma pozu (seyrek askerde oynatıcının eski konumu değil).
				_atak_bas = clampf(_atak_son + _dt, z.bas, z.tepe)
				_temas_gosterildi = false
				_hemen = true
			if t < esik:
				_atak_hedef = lerpf(_atak_bas, z.vurus, t / esik)
			else:
				_atak_hedef = z.vurus + (t - esik)
				if not _temas_gosterildi:
					_temas_gosterildi = true
					_hemen = true  # darbe pozu temas karesinde ekranda
		Savasci.Durum.TOPARLAN:
			if yeni:
				_atak_bas = minf(_atak_son + _dt, z.son)
			# Savasci TOPARLAN'ı (son - vurus) * 0.8 sürede bitirir: animasyon da o anda
			# "son" pozuna varır, boşta geçişi yarım savuruştan değil duruştan başlar.
			var sure: float = maxf(0.05, (z.son - z.vurus) * 0.8)
			_atak_hedef = lerpf(_atak_bas, z.son, clampf(t / sure, 0.0, 1.0))
	_atak_son = _atak_hedef

## Darbe tepkisi: art arda darbede aynı animasyon seçilmez (aynı animasyona play()
## yeniden başlatmaz, tepki görünmezdi). Uzun sersemlemede animasyon süreye yayılır ki
## asker tepkinin son karesinde donup kalmasın; kısa sersemlemede değişiklik yok.
## Küresel rastgele sayı tüketimi eskisiyle aynıdır (SERSEM'e girişte tam bir randi(),
## sersemken gelen darbede hiç): oynanış akışı aynı tohumla değişmez.
func _darbe_animasyonu(ayni_durum: bool) -> void:
	var dl := ["darbe", "darbe2", "darbe3"] if savasci.kume == "" else ["darbe", "darbe2"]
	var simdiki := oynatici.assigned_animation
	var i := 0
	if ayni_durum:
		i = maxi(0, dl.map(func(a): return "a/" + _k(a)).find(simdiki)) + 1
	else:
		i = randi() % dl.size()
	if "a/" + _k(dl[i % dl.size()]) == simdiki:
		i += 1
	var secilen: String = _k(dl[i % dl.size()])
	_anim = ""
	_hemen = true
	_yeni_anim = true
	_oynat(secilen, 0.05)
	var uzunluk := Anims.kutuphane.get_animation(secilen).length
	oynatici.speed_scale = clampf(uzunluk / maxf(0.05, savasci._sersem), 0.75, 1.0)

func _zafer_kutlamasi(d: int) -> bool:
	var s := Savas.ornek
	if s == null or not s.bitti() or d == Savasci.Durum.OLU or savasci.kaciyor or binici or _tam_hiz:
		return false
	if s.kurulum.has("t_takimlar"):
		if s.turnuva_gecen.size() != s.kurulum.t_gecen or not s.turnuva_gecen.has(savasci.takim):
			return false
	elif savasci.takim != (0 if s.kazandi else 1):
		return false
	if _zafer < 0.0:
		_zafer = randf_range(0.2, 1.8)  # herkes aynı anda değil
	if _zafer > 0.0:
		_zafer -= get_process_delta_time()
		if _zafer <= 0.0:
			_zafer = 0.0
			_anim = ""
			if not okcu_mu:
				_oynat(_k("zafer"), 0.2)
			else:
				_oynat("ok_zafer", 0.2)
				oynatici.speed_scale = randf_range(0.9, 1.1)
			return true
		return false
	return _anim.ends_with("zafer") and oynatici.is_playing()

func _hareket_animasyonu() -> void:
	if govde == null or binici:
		_oynat(_bekle_anim if not okcu_mu else "ok_bekle")
		return
	# Hızı yumuşat: itişip kakışmadan gelen anlık sarsıntılar animasyonu titretmesin.
	var dt := get_process_delta_time()
	var v := govde.velocity
	v.y = 0
	var yerel_ham := govde.global_transform.basis.inverse() * v
	_v_yumusak = _v_yumusak.lerp(yerel_ham, clampf(dt * 7.0, 0.0, 1.0))
	var yerel := _v_yumusak
	var hiz := Vector2(yerel.x, yerel.z).length()
	_loco_sure += dt
	var istenen: String
	if hiz < 0.35:
		istenen = _bekle_anim
	elif yerel.z > 0.3 and absf(yerel.z) > absf(yerel.x) * 1.2:
		istenen = _k("geri")
	elif absf(yerel.x) > absf(yerel.z) * 1.2:
		istenen = _k("yan_sag" if yerel.x > 0 else "yan_sol")
	else:
		istenen = _k("kos" if hiz > (2.4 if not _anim.ends_with("kos") else 2.0) else "yuru")
	# Kısa süreli yön değişimlerinde animasyonu değiştirme (en az 0.3 sn kalır)
	if istenen != _anim and (_loco_sure > 0.3 or not _hareket_anim_mi(_anim)):
		_loco_sure = 0.0
		_oynat(istenen, 0.3)
	# Ayak kaymasın: oynatma hızını animasyonun kendi adım hızına uydur.
	var dogal: float = Anims.dogal_hiz.get(_anim, 0.0)
	if dogal > 0.1:
		oynatici.speed_scale = clampf(hiz / dogal, 0.55, 1.8)

func _okcu_animasyonu(d: int, yeni: bool) -> void:
	match d:
		Savasci.Durum.SERSEM:
			if yeni:
				_anim = ""
				_oynat("ok_darbe_kafa" if savasci.get_meta("kafa", false) else "ok_darbe", 0.05)
				savasci.set_meta("kafa", false)
			return
		Savasci.Durum.OLU:
			if yeni:
				_anim = ""
				_oynat("ok_olum" if randf() < 0.5 else "ok_olum2", 0.1)
			return
	var ev = govde.get("evre") if govde != null else null
	var evre: int = ev if ev != null else 0
	var evre_yeni := evre != _onceki_evre or yeni
	_onceki_evre = evre
	match evre:
		Okcu.Evre.CEK:
			if evre_yeni:
				_anim = ""
				_oynat("ok_cek", 0.12)
		Okcu.Evre.NISAN:
			_oynat("ok_nisan", 0.1)
		Okcu.Evre.AT:
			if evre_yeni:
				_anim = ""
				_oynat("ok_at", 0.05)
		_:
			if govde == null:
				_oynat("ok_bekle")
				return
			var v := govde.velocity
			v.y = 0
			var hiz := v.length()
			if hiz < 0.3 or binici:
				_oynat("ok_bekle")
				return
			var yerel := govde.global_transform.basis.inverse() * v
			var ad := "ok_kos" if hiz > 2.4 else "ok_yuru"
			if yerel.z > 0.3 and absf(yerel.z) > absf(yerel.x) * 1.2:
				ad = "ok_geri" if hiz > 2.4 else "ok_yuru_geri"
			elif absf(yerel.x) > absf(yerel.z) * 1.2:
				ad = "ok_yan_sag" if yerel.x > 0 else "ok_yan_sol"
			_oynat(ad, 0.22)
			var dogal: float = Anims.dogal_hiz.get(ad, 0.0)
			oynatici.speed_scale = clampf(hiz / maxf(0.7, dogal), 0.55, 1.8)

## Kampanya ekipmanı: miğfer yoksa başlık gizlenir, zırh kademesi rengini değiştirir.
const ZIRH_TONU := [Color(0.62, 0.48, 0.34), Color(0.82, 0.82, 0.8), Color(1.0, 1.0, 1.0), Color(1.08, 0.98, 0.72)]

func ekipman_gorunumu(zirh: int, migfer: int) -> void:
	if model == null:
		return
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var basl := mi.name == "Paladin_J_Nordstrom"  # paladin'in kaskı (gövde "..._Helmet" adlı)
		if basl:
			mi.visible = migfer > 0
			if migfer == 0:
				continue
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				var d: StandardMaterial3D = m.duplicate()
				var ton: Color = ZIRH_TONU[clampi(migfer if basl else zirh, 0, 3)]
				d.albedo_color = Color(d.albedo_color.r * ton.r, d.albedo_color.g * ton.g, d.albedo_color.b * ton.b, d.albedo_color.a)
				_parlaklik(d, migfer if basl else zirh)
				_boya_ver(mi, i, d)

	if is_instance_valid(_sac_ek) or is_instance_valid(_sakal_ek):
		bas_parcalari_goster(not _kask_gorunur())

## Kültüre ve rütbeye göre görünüş (Kiyafet). rutbe: 0 acemi, 1 asker, 2 elit.
func gorunum_uygula(kultur: int, rutbe: int, renk: Color, renk2: Color, ton_uygula := true) -> void:
	if model == null:
		return
	var k := Kiyafet.kultur(kultur)
	rutbe = clampi(rutbe, 0, 2)
	# Boy-bos farkı
	var o := randf_range(0.95, 1.05)
	model.scale = Vector3(o * randf_range(0.97, 1.03), o, o * randf_range(0.97, 1.03))
	# Miğfer: kendi kaskımız varsa ya da acemi başı açıksa paladin'in kaskı gizlenir.
	var tip: String = k["migfer"][rutbe]
	if okcu_mu and tip in ["kapali", "sorguclu"]:
		tip = "sapka"  # okçular yüzü açık başlık takar
	if model_adi != "paladin" and tip == "kukulete":
		tip = ""  # modelin kendi kukuletası var
	for mi: MeshInstance3D in model.find_children("Paladin_J_Nordstrom", "MeshInstance3D", true, false):
		mi.visible = false
	var m := Kiyafet.migfer(tip, renk, renk2)
	if m != null:
		var kayma: Vector3 = Kiyafet.BAS_KAYMA.get(model_adi, Vector3.ZERO)
		_hafiflet(m, 45.0)
		var ek := _tak("mixamorig_Head", m, kayma, Vector3.ZERO)
		if Kiyafet.KUKULETA_OLCEK.has(model_adi):
			m.scale = Kiyafet.KUKULETA_OLCEK[model_adi]  # kukuletayı da içine alır
		ek.name = "MigferEk"
	# Tabard (göğüs + etek) asker ve elitlerde
	if rutbe >= 1 and not okcu_mu and model_adi != "sovalye":  # şövalyenin kendi cübbesi var
		var bicim: String = k["giysi"]
		if bicim in ["onluk", "sivri", "capraz"]:
			_tak("mixamorig_Spine2", _hafiflet(Kiyafet.tabard_gogus(renk, renk2, bicim), 30.0), Vector3.ZERO, Vector3.ZERO)
		if bicim == "kurk":
			_tak("mixamorig_Spine2", _hafiflet(Kiyafet.kurk_yaka(), 30.0), Vector3.ZERO, Vector3.ZERO)
		if bicim != "":
			var etek := _hafiflet(Kiyafet.tabard_etek(renk, renk2, bicim), 30.0)
			iskelet.add_child(etek)
			var em: MeshInstance3D = etek.get_child(0)
			em.skin = Kiyafet.etek_derisi(model_adi, iskelet)
			em.skeleton = em.get_path_to(iskelet)
	# Pelerin elitlerde
	if rutbe == 2 and k["pelerin"] != "" and not binici:
		_tak("mixamorig_Spine2", _hafiflet(Kiyafet.pelerin(k["pelerin"], renk), 35.0), Vector3.ZERO, Vector3.ZERO)
	# Kalkan şekli kültüre göre
	if _kalkan_ek != null:
		for c in _kalkan_ek.get_children():
			c.queue_free()
		var kal := Kiyafet.kalkan(k["kalkan"], renk, renk2, sinif == "mizrak")
		_kalkan_ek.add_child(kal)
		kal.position = Vector3(0, 0.18, -0.08)
		# Kol kemiği kalkanı yana yatırır: şekilli kalkanların sivri ucu aşağı baksın.
		kal.rotation_degrees = Vector3(0, 180, 0 if k["kalkan"] == "yuvarlak" else Kiyafet.KALKAN_Z)
	if is_instance_valid(_sac_ek) or is_instance_valid(_sakal_ek):
		bas_parcalari_goster(not _kask_gorunur())
	if not ton_uygula:  # beden_uygula malzemeyi zaten yeniden kuracak
		return
	# Zırh tonu: acemi soluk ve kumaş gibi, elit parlak çelik
	var ton: Color = [Color(0.72, 0.64, 0.55), Color(0.92, 0.92, 0.9), Color(1.05, 1.05, 1.05)][rutbe]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat = mi.get_active_material(i)
			if mat is StandardMaterial3D:
				var paylas := is_instance_valid(Savas.ornek) and mi.get_surface_override_material(i) == null
				if paylas and Savas.ornek.zirh_tonlari[rutbe].has(mat):
					_boya_ver(mi, i, Savas.ornek.zirh_tonlari[rutbe][mat])
					continue
				var d: StandardMaterial3D = mat.duplicate()
				if paylas:
					Savas.ornek.zirh_tonlari[rutbe][mat] = d
				d.albedo_color = Color(d.albedo_color.r * ton.r, d.albedo_color.g * ton.g, d.albedo_color.b * ton.b, d.albedo_color.a)
				_parlaklik(d, rutbe)
				_boya_ver(mi, i, d)

## Telefon için: küçük giysi parçaları gölge düşürmez ve uzakta çizilmez.
func _hafiflet(n: Node3D, uzaklik: float) -> Node3D:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = uzaklik
		mi.visibility_range_end_margin = 4.0
	return n

## Oyuncunun karakter oluşturmada seçtiği beden: yaş, boy, kilo, ten, saç, kaş, sakal ve göz.
const TENLER := [Vector3(1.06, 1.02, 1.0), Vector3(0.9, 0.78, 0.66), Vector3(0.72, 0.56, 0.44), Vector3(0.5, 0.38, 0.3)]
const KILLAR := [Color("1e1a17"), Color("4a3020"), Color("7a3416"), Color("b89458"), Color("9c9c98")]
const GOZLER := [Color("4a2c16"), Color("7a5a2a"), Color("3f6a34"), Color("3d6890"), Color("6c7880"), Color("1a1512")]
const YUZ_BOLGESI := {"paladin": Vector4(0.0, 0.645, 0.33, 0.795), "sovalye": Vector4(0.0, 0.0, 0.46, 0.56)}
const SAC_BOLGESI := {"paladin": [Vector4(0.005, 0.66, 0.163, 0.697), Vector4(0.168, 0.672, 0.3, 0.8)]}
const GOZ_YERI := {"paladin": Vector3(0.5356, 0.3232, 0.0066), "sovalye": Vector3(0.3877, 0.2451, 0.0068)}
static var _ten_shader: Shader
var _sac_ek: Node3D
var _sakal_ek: Node3D

static func _kil(i) -> Color:
	return KILLAR[clampi(int(i), 0, KILLAR.size() - 1)]

func beden_uygula(g: Dictionary) -> void:
	if model == null or g.is_empty():
		return
	g = GorunumProfili.duzelt(g, model_adi)
	var uyum := GorunumProfili.uyum(model_adi, g, _kask_gorunur())
	var boy := float(g.get("boy", 1.0))
	var iri := float(g.get("irilik", 1.0))
	model.scale = Vector3(iri, boy, iri)
	# Kemik ölçekleri: baş, boyun, omuz genişliği (birinci şahısta baş küçük kalmalı)
	if iskelet != null:
		var hb := iskelet.find_bone("mixamorig_Head")
		if hb >= 0 and not _tam_hiz:
			iskelet.set_bone_pose_scale(hb, Vector3.ONE * float(g.get("bas", 1.0)))
		var nb := iskelet.find_bone("mixamorig_Neck")
		if nb >= 0:
			var bo := float(g.get("boyun", 1.0))
			iskelet.set_bone_pose_scale(nb, Vector3(bo, 1.0, bo))
		var sb2 := iskelet.find_bone("mixamorig_Spine2")
		if sb2 >= 0:
			var om := float(g.get("omuz", 1.0))
			iskelet.set_bone_pose_scale(sb2, Vector3(om, 1.0, lerpf(1.0, om, 0.4)))
	if not uyum.yuz:
		return
	if _ten_shader == null:
		_ten_shader = load("res://assets/shader/ten.gdshader")
	var yas := int(g.get("yas", 1))
	var tenv: Vector3 = TENLER[clampi(int(g.get("ten", 0)), 0, 3)]
	if yas == 2:
		tenv *= 0.96
	var sac_r := _kil(g.get("sac", 1))
	var kas_r := _kil(g.get("kas", g.get("sac", 1)))
	var sakal_r := _kil(g.get("sakal_renk", g.get("sac", 1)))
	if yas == 2:  # yaşlılık: saç, kaş ve sakal kırlaşır
		var kir := Color(0.62, 0.61, 0.58)
		sac_r = sac_r.lerp(kir, 0.45)
		kas_r = kas_r.lerp(kir, 0.4)
		sakal_r = sakal_r.lerp(kir, 0.5)
	var goz_r: Color = GOZLER[clampi(int(g.get("goz", 0)), 0, GOZLER.size() - 1)]
	var sac_tip := int(g.get("sac_tipi", 0))
	var sakal_tip := int(g.get("sakal_tipi", 0))
	var sb: Array = SAC_BOLGESI.get(model_adi, [Vector4(-1, -1, -1, -1), Vector4(-1, -1, -1, -1)])
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat = mi.get_active_material(i)
			if mat is ShaderMaterial and mat.shader == _ten_shader:
				mat = mat.get_meta("asil")
			# Kaplama malzemeli ekler (miğfer, tabard, silah) bedene ait değildir. Köşe rengi ayırt etmez:
			# içe aktarılan beden malzemesinde de açıktır.
			if not mat is StandardMaterial3D or (mat as StandardMaterial3D).albedo_texture == null or mat.has_meta(&"kaplama"):
				continue
			var sm := ShaderMaterial.new()
			sm.shader = _ten_shader
			sm.set_meta("asil", mat)
			sm.set_shader_parameter("doku", mat.albedo_texture)
			sm.set_shader_parameter("boya", mat.albedo_color)
			sm.set_shader_parameter("bolge", YUZ_BOLGESI[model_adi])
			sm.set_shader_parameter("sac1", sb[0])
			sm.set_shader_parameter("sac2", sb[1])
			sm.set_shader_parameter("ten", tenv)
			# Şövalyenin dokusunda sakal çizili: kıl rengi sakalı da boyar.
			var kil: Color = sakal_r if model_adi == "sovalye" else kas_r
			sm.set_shader_parameter("kil", Vector3(kil.r, kil.g, kil.b))
			sm.set_shader_parameter("kil_guc", 0.9)
			sm.set_shader_parameter("sac_renk", Vector3(sac_r.r, sac_r.g, sac_r.b))
			sm.set_shader_parameter("sac_mod", 1.0 if sac_tip == 1 else 0.0)
			sm.set_shader_parameter("goz", Vector3(goz_r.r, goz_r.g, goz_r.b))
			sm.set_shader_parameter("goz_merkez", GOZ_YERI[model_adi])
			sm.set_shader_parameter("ifade", int(g.ifade) if uyum.ifade else 0)
			if model_adi == "paladin":
				sm.set_shader_parameter("sakal_tip", sakal_tip)
				sm.set_shader_parameter("sakal_renk", Vector3(sakal_r.r, sakal_r.g, sakal_r.b))
				sm.set_shader_parameter("sakal_yer", Vector4(0.083, 0.765, 0.019, 0.0125))
				sm.set_shader_parameter("yara", int(g.get("yara", 0)))
				sm.set_shader_parameter("dovme", int(g.get("dovme", 0)))
				sm.set_shader_parameter("kirisik", 1.0 if yas == 2 else 0.0)
			if mat.has_meta(&"kumas"):
				sm.set_shader_parameter("kumas", mat.get_meta(&"kumas"))
			else:
				sm.set_shader_parameter("kumas", Color.WHITE)
			sm.set_shader_parameter("metal", mat.metallic)
			sm.set_shader_parameter("puruz", mat.roughness)
			if mat.metallic_texture != null:
				sm.set_shader_parameter("orm", mat.metallic_texture)
				sm.set_shader_parameter("orm_var", true)
			if mat.normal_enabled and mat.normal_texture != null:
				sm.set_shader_parameter("normal_doku", mat.normal_texture)
				sm.set_shader_parameter("normal_var", true)
			_boya_ver(mi, i, sm)
	# Saç ve sakal parçaları yalnızca paladin başında (şövalyenin başı kukuleta altında, sakalı modelde)
	for ek in [_sac_ek, _sakal_ek]:
		if is_instance_valid(ek):
			# Aynı karede arka arkaya önizleme güncellemeleri eski ekleri sahnede tutmasın.
			ek.hide()
			if ek.get_parent() != null:
				ek.get_parent().remove_child(ek)
			ek.queue_free()
	_sac_ek = null
	_sakal_ek = null
	if uyum.sac_bicim and is_instance_valid(iskelet):
		var sn := Kiyafet.sac(sac_tip, sac_r)
		if sn != null:
			_sac_ek = _tak("mixamorig_Head", sn, Vector3.ZERO, Vector3.ZERO)
		var kn := Kiyafet.sakal(sakal_tip, sakal_r)
		if kn != null:
			_sakal_ek = _tak("mixamorig_Head", kn, Vector3.ZERO, Vector3.ZERO)
	bas_parcalari_goster(not _kask_gorunur())

func _kask_gorunur() -> bool:
	if not is_instance_valid(model):
		return false
	for mi: MeshInstance3D in model.find_children("Paladin_J_Nordstrom", "MeshInstance3D", true, false):
		if mi.visible:
			return true
	# Kültür miğferi (bez dahil) saç ve uzun sakal ile çakışabilir.
	for ek in model.find_children("MigferEk", "BoneAttachment3D", true, false):
		if ek.visible:
			return true
	return false

## Kask takılıyken saç ve sakal kaskın içinden taşmasın.
func bas_parcalari_goster(acik: bool) -> void:
	for ek in [_sac_ek, _sakal_ek]:
		if ek != null and is_instance_valid(ek):
			ek.visible = acik
