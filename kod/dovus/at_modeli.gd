class_name AtModeli
extends Node3D
## At modeli (CC0 Quaternius): rengi, takım renginde koşum, eyer noktası ve
## hıza göre yürüyüş / tırıs / dörtnala animasyonu. Hem yapay zekâ atlıları hem de
## oyuncunun bindiği at bunu kullanır.

const OLCEK := 0.42

var model: Node3D
var oynatici: AnimationPlayer
var iskelet: Skeleton3D
## Binicinin oturduğu nokta (atın gövde kemiğine bağlı, dörtnalda iner kalkar).
var eyer: Node3D
var _anim := ""
var _biriken := 0.0
var _bekleme := 0
static var _sayac := 0
var _adim := 0.0
var _adim_sira := 0
## Oyuncunun atı: toynak sesleri daha yüksek ve her zaman çalar.
var yakin_ses := false
var _toz: CPUParticles3D
## Dönüşe yatma (rad) ve son yön, yatmayı hesaplamak için.
var _yatma := 0.0
var _yokus := 0.0
var _son_yon := INF

## Atın canı. Biter ise at yana devrilir; binicisi yere düşer.
signal oldu
signal hasar_aldi(miktar: float)
var azami_can := 160.0
var can := 160.0
## At zırhı (koşum): gelen hasarı bu oranda azaltır (0..0.45).
var zirh := 0.0
## Binek dayanıklılığı biniciden ayrıdır, inip binince sıfırlanmaz.
var dayaniklilik_azami := 100.0
var dayaniklilik := 100.0
var binek_turu := "hafif_savas_ati"
var azami_hiz := 9.5
var ivme := 5.0
var donus := 2.4
var camur_hizi := 0.72
var yokus_hizi := 0.68

## Yalnız yeni bir binek oluşturulurken uygulanır.
func profil_uygula(tur: String) -> void:
	var p := Ayarlar.Binek.profil(tur)
	if p.is_empty():
		tur = "hafif_savas_ati"
		p = Ayarlar.Binek.profil(tur)
	binek_turu = tur
	azami_hiz = p.hiz
	ivme = p.ivme
	donus = p.donus
	can_ayarla(p.can)
	zirh = p.zirh
	dayaniklilik_azami = p.dayaniklilik
	dayaniklilik = dayaniklilik_azami
	camur_hizi = p.camur
	yokus_hizi = p.yokus

func dayaniklilik_orani() -> float:
	return clampf(dayaniklilik / maxf(1.0, dayaniklilik_azami), 0.0, 1.0)

## Zemin normalinin yatay bileşeni, eğimin sinüsüdür.
static func egim(govde: CharacterBody3D) -> float:
	return clampf(Vector2(govde.get_floor_normal().x, govde.get_floor_normal().z).length(), 0.0, 1.0) if govde.is_on_floor() else 0.0

func surus_carpani(camur: float, eg: float) -> float:
	var zemin := lerpf(1.0, camur_hizi, clampf(camur, 0.0, 1.0))
	zemin *= lerpf(1.0, yokus_hizi, clampf(eg * 2.0, 0.0, 1.0))
	var guc := lerpf(0.55, 1.0, clampf(dayaniklilik_orani() / 0.35, 0.0, 1.0))
	# Yaralı atın hız kapasitesi azalır.
	var saglik := lerpf(0.7, 1.0, clampf(can / maxf(1.0, azami_can), 0.0, 1.0))
	return zemin * guc * saglik

func dayaniklilik_isle(hiz: float, camur: float, eg: float, delta: float) -> void:
	if olu or delta <= 0.0:
		return
	var h := absf(hiz)
	var degisim := 0.0
	if h > 5.0:
		degisim = -(h - 5.0) * 1.8 * (1.0 + clampf(camur, 0.0, 1.0) * 0.5 + clampf(eg, 0.0, 1.0))
	elif h < 3.0:
		degisim = 6.0 * (1.0 - h / 3.0)
	dayaniklilik = clampf(dayaniklilik + degisim * delta, 0.0, dayaniklilik_azami)

var olu := false
var _olum := -1.0
var _olum_yan := 1.0

func canli() -> bool:
	return not olu

func can_ayarla(c: float) -> void:
	azami_can = c
	can = c

## Ata isabet: kan, ses; can biterse devrilir.
func darbe_al(miktar: float, nokta := Vector3.INF) -> void:
	if olu:
		return
	miktar = maxf(0.0, miktar) * (1.0 - clampf(zirh, 0.0, 0.6))
	can -= miktar
	if nokta == Vector3.INF:
		nokta = global_position + Vector3.UP * 1.2
	Efekt.kan(nokta, (nokta - global_position - Vector3.UP * 1.2).normalized(), 0.7)
	Ses.cal("darbe", nokta, -2.0, 0.75)
	hasar_aldi.emit(miktar)
	if can <= 0.0:
		can = 0.0
		_ol()

func _ol() -> void:
	olu = true
	_olum = 0.0
	_olum_yan = -1.0 if randf() < 0.5 else 1.0
	oynatici.speed_scale = 0.5
	_toz.emitting = false
	Ses.cal("darbe", global_position + Vector3.UP, 2.0, 0.6)
	get_tree().create_timer(0.55).timeout.connect(func():
		if is_instance_valid(self): Ses.cal("dusme", global_position + Vector3.UP * 0.3, 3.0, 0.7))
	get_tree().create_timer(1.4).timeout.connect(func():
		if is_instance_valid(self): Efekt.kan_golu(global_position + global_transform.basis.x * _olum_yan * 0.6))
	oldu.emit()

## Ölüm: at yana devrilir (modelde ölüm animasyonu yok, gövde döndürülür).
func _devril(delta: float) -> void:
	_olum += delta
	var t := clampf(_olum / 0.85, 0.0, 1.0)
	var e := t * t * (3.0 - 2.0 * t)
	if t > 0.5 and oynatici.is_playing():
		oynatici.pause()
	model.basis = Basis(Vector3(0, 0, 1), _olum_yan * 1.42 * e) * Basis(Vector3(1, 0, 0), -0.08 * e) \
		* Basis(Vector3.UP, PI).scaled(Vector3.ONE * OLCEK)
	model.position = Vector3(0, 0.34 * e, 0)
	if t >= 1.0:
		set_process(false)

static func olustur(renk: Color) -> AtModeli:
	var a := AtModeli.new()
	_sayac += 1
	a._bekleme = _sayac % 4  # güncellemeleri karelere yay
	a.name = "At"
	a.model = load("res://assets/at/at.glb").instantiate()
	a.add_child(a.model)
	a.model.scale = Vector3.ONE * OLCEK
	a.model.rotation.y = PI  # model +Z'ye bakar
	a.oynatici = a.model.find_children("*", "AnimationPlayer", true, false)[0]
	a.oynatici.playback_default_blend_time = 0.25
	# GLB'deki adım animasyonları döngüsüz gelir: bir kez oynayıp donuyordu
	# (dörtnalda at kayıyormuş gibi duruyordu).
	# Not: sahne değişince (harita → savaş) GLB yeniden yüklenir ve animasyonlar
	# döngüsüz gelir; bu yüzden her atta kontrol edilir (statik bayrak yetmiyordu).
	for ad in ["Idle", "Idle_2", "Idle_Headlow", "Walk", "Trot", "Gallop", "Eating"]:
		if a.oynatici.has_animation(ad):
			var an := a.oynatici.get_animation(ad)
			if an.loop_mode != Animation.LOOP_LINEAR:
				an.loop_mode = Animation.LOOP_LINEAR
	# Uzaktaki atların iskeleti birkaç karede bir güncellenir (askerlerdeki gibi)
	a.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	a.iskelet = a.model.find_children("*", "Skeleton3D", true, false)[0]
	a._boya()

	var ek := BoneAttachment3D.new()
	ek.bone_name = "Torso2"
	a.iskelet.add_child(ek)
	var kemik := a.iskelet.get_bone_global_rest(a.iskelet.find_bone("Torso2"))
	var istenen := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE / OLCEK), Vector3(0, 3.32, 0.05))
	a.eyer = Node3D.new()
	ek.add_child(a.eyer)
	a.eyer.transform = kemik.affine_inverse() * istenen
	a._eyer_ortusu(renk)
	a._toz = Efekt.toz_bulutu(a)
	a.anim(0.0)
	return a

## Atın rengi (doru, yağız, kır); dokudaki açık/koyu ayrımı korunur.
func _boya() -> void:
	var tonlar := [Color("5b3a24"), Color("2d2420"), Color("8a6a4a"), Color("6e4a2f"), Color("b9b2a6")]
	var ton: Color = tonlar[randi() % tonlar.size()]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				var d: StandardMaterial3D = m.duplicate()
				var parlak := d.albedo_color.get_luminance()
				d.albedo_color = ton.lerp(Color(0.12, 0.1, 0.09), 0.0 if parlak > 0.3 else 0.6)
				d.roughness = 0.6
				mi.set_surface_override_material(i, d)

## Eyer ve at örtüsü (takım renginde, kenarları sarkık).
func _eyer_ortusu(renk: Color) -> void:
	var kumas := Silahlar.malzeme(renk.darkened(0.15), 0.9)
	var deri := Silahlar.malzeme(Color("4a3020"), 0.7)
	var ust := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = Vector3(0.62, 0.05, 0.95)
	ust.mesh = b
	ust.material_override = kumas
	ust.position = Vector3(0, -0.04, 0.0)
	eyer.add_child(ust)
	for x in [-1, 1]:
		var yan := MeshInstance3D.new()
		var yb := BoxMesh.new(); yb.size = Vector3(0.03, 0.55, 0.95)
		yan.mesh = yb
		yan.material_override = kumas
		yan.position = Vector3(x * 0.33, -0.3, 0.0)
		yan.rotation.z = x * 0.12
		eyer.add_child(yan)
	var eyer_m := MeshInstance3D.new()
	var e := BoxMesh.new(); e.size = Vector3(0.36, 0.1, 0.5)
	eyer_m.mesh = e
	eyer_m.material_override = deri
	eyer_m.position = Vector3(0, 0.03, 0.05)
	eyer.add_child(eyer_m)
	var kas := MeshInstance3D.new()
	var k := BoxMesh.new(); k.size = Vector3(0.3, 0.2, 0.08)
	kas.mesh = k
	kas.material_override = deri
	kas.position = Vector3(0, 0.1, -0.2)
	eyer.add_child(kas)

## Hıza göre adım animasyonu (m/s); geri giderken yürüyüş tersten oynar.
func anim(hiz: float, delta := 0.0) -> void:
	if olu:
		return
	var a := "Idle"
	var olcek := 1.0
	var h := absf(hiz)
	if h > 6.0:
		a = "Gallop"; olcek = clampf(h / 9.0, 0.8, 1.3)
	elif h > 2.8:
		a = "Trot"; olcek = clampf(h / 4.5, 0.8, 1.3)
	elif h > 0.3:
		a = "Walk"; olcek = clampf(h / 1.6, 0.6, 1.5)
	if a != _anim:
		_anim = a
		oynatici.play(a)
	oynatici.speed_scale = -olcek if hiz < -0.3 else olcek
	_yat(h, delta)
	_toynak(absf(hiz), delta)
	_toz.emitting = h > 5.5 and Ayarlar.kalite > 0

## Dönüşte at içe doğru yatar, dörtnalda gövde hafifçe öne eğilir.
func _yat(h: float, delta: float) -> void:
	if delta <= 0.0:
		return
	var yon := global_rotation.y
	var acisal := 0.0
	if _son_yon != INF:
		acisal = wrapf(yon - _son_yon, -PI, PI) / delta
	_son_yon = yon
	var hedef := clampf(acisal * h * 0.03, -0.28, 0.28)
	_yatma = lerpf(_yatma, hedef, clampf(delta * 5.0, 0.0, 1.0))
	var egim := -0.05 if h > 6.0 else 0.0
	# Yokuşta gövde zemine uyar (burun yokuş yukarı kalkar)
	var g := get_parent() as CharacterBody3D
	if g != null and g.is_on_floor():
		var n := g.get_floor_normal()
		var ileri := -global_transform.basis.z
		ileri.y = 0
		_yokus = lerpf(_yokus, -asin(clampf(n.dot(ileri.normalized()), -0.6, 0.6)), clampf(delta * 6.0, 0.0, 1.0))
	egim += _yokus
	model.basis = Basis(Vector3(0, 0, 1), _yatma) * Basis(Vector3(1, 0, 0), egim) \
		* Basis(Vector3.UP, PI).scaled(Vector3.ONE * OLCEK)

## Toynak sesleri: dörtnalda üçlü vuruş, tırısta ikili, yürüyüşte tek tek.
func _toynak(h: float, delta: float) -> void:
	if h < 0.3 or delta <= 0.0:
		_adim = 0.0
		return
	var kam := get_viewport().get_camera_3d()
	if not yakin_ses and (kam == null or kam.global_position.distance_squared_to(global_position) > 28.0 * 28.0):
		return
	_adim -= delta
	if _adim > 0.0:
		return
	var aralik: Array
	if h > 6.0:
		aralik = [0.07, 0.08, 0.27]
		for i in aralik.size(): aralik[i] *= 9.0 / clampf(h, 7.0, 11.0)
	elif h > 2.8:
		aralik = [0.26, 0.26]
	else:
		aralik = [0.42, 0.42]
	_adim_sira = (_adim_sira + 1) % aralik.size()
	_adim = aralik[_adim_sira]
	var ses := -2.0 if yakin_ses else 0.0
	if h > 6.0: ses += 2.0
	Ses.cal("toynak", global_position, ses, randf_range(0.9, 1.1))

func _process(delta: float) -> void:
	if _olum >= 0.0:
		oynatici.advance(delta)
		_devril(delta)
		return
	if not get_parent() is CharacterBody3D:
		dayaniklilik_isle(0.0, 0.0, 0.0, delta)
	_biriken += delta
	_bekleme -= 1
	if yakin_ses or _bekleme <= 0:
		# Ayrıntı düzeyi askerlerle ortak (AskerGorsel.lod_araligi); oyuncunun atı her karede.
		_bekleme = 1
		if not yakin_ses:
			AskerGorsel.ortak_guncelle(get_viewport())
			_bekleme = AskerGorsel.lod_araligi(global_position + Vector3(0, 1.0, 0), 1.7)
		AskerGorsel.ilerletme_sayaci += 1
		oynatici.advance(_biriken)
		_biriken = 0.0
