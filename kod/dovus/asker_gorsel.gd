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
var _bekletiliyor := false
var _onceki_durum := -1
var okcu_mu := false
var _kilic_ek: Node3D
var _kalkan_ek: Node3D
var _yay_ek: Node3D
## Performans: uzaktaki askerlerin iskeleti her karede değil, birkaç karede bir güncellenir.
var _seyrek := false
var _biriken := 0.0
var _kare := 0
static var _sayac := 0
var _onceki_evre := -1

func kur(model_adi: String, takim_rengi: Color, boya := 0.3, kafa_gizle := false) -> void:
	model = load(MODELLER[model_adi]).instantiate()
	add_child(model)
	model.rotation.y = PI  # Mixamo +Z'ye bakar, Godot'da ileri -Z
	iskelet = model.find_children("*", "Skeleton3D", true, false)[0]
	oynatici = model.find_children("*", "AnimationPlayer", true, false)[0]
	oynatici.add_animation_library("a", Anims.kutuphane)
	oynatici.playback_default_blend_time = 0.15
	if not kafa_gizle:  # oyuncunun kendi gövdesi her zaman tam hızda
		_seyrek = true
		oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_sayac += 1
		_kare = _sayac  # güncellemeleri karelere yay

	if boya > 0.0:
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m = mi.get_active_material(i)
				if m is StandardMaterial3D:
					var d: StandardMaterial3D = m.duplicate()
					d.albedo_color = Color.WHITE.lerp(takim_rengi, boya)
					mi.set_surface_override_material(i, d)

	if model_adi != "okcu":
		_kilic_ek = _tak("mixamorig_RightHand", Silahlar.kilic(), Vector3(0, 0.08, 0.03), Vector3(-90, 0, 0))
		_kalkan_ek = _tak("mixamorig_LeftForeArm", Silahlar.kalkan(takim_rengi), Vector3(0, 0.18, -0.08), Vector3(0, -90, 0))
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

	_oynat("ok_bekle" if okcu_mu else "bekle")

## Kılıç-kalkan ile yay arasında geçiş (oyuncu için).
func yay_kus(acik: bool) -> void:
	if _yay_ek == null:
		_yay_ek = _tak("mixamorig_LeftHand", Silahlar.yay(), Vector3(0, 0.05, 0.03), Vector3(0, 0, 90))
	_yay_ek.visible = acik
	if _kilic_ek: _kilic_ek.visible = not acik
	if _kalkan_ek: _kalkan_ek.visible = not acik
	okcu_mu = acik
	_anim = ""
	_onceki_durum = -1
	_oynat("ok_bekle" if acik else "bekle", 0.2)

func _tak(kemik: String, parca: Node3D, konum: Vector3, aci: Vector3) -> BoneAttachment3D:
	var ek := BoneAttachment3D.new()
	ek.bone_name = kemik
	iskelet.add_child(ek)
	ek.add_child(parca)
	parca.position = konum
	parca.rotation_degrees = aci
	return ek

func _oynat(anahtar: String, karisim := -1.0) -> void:
	if _anim == anahtar and oynatici.is_playing():
		return
	_anim = anahtar
	oynatici.speed_scale = 1.0
	oynatici.play("a/" + anahtar, karisim)

func _process(delta: float) -> void:
	if savasci == null or oynatici == null:
		return
	_durum_guncelle()
	if _seyrek:
		_biriken += delta
		_kare += 1
		var aralik := 1
		var kam := get_viewport().get_camera_3d()
		if kam != null:
			var d := kam.global_position.distance_squared_to(global_position)
			if d > 35.0 * 35.0: aralik = 4
			elif d > 16.0 * 16.0: aralik = 2
		if _kare % aralik == 0:
			oynatici.advance(_biriken)
			_biriken = 0.0

func _durum_guncelle() -> void:
	var d := savasci.durum
	var yeni := d != _onceki_durum
	_onceki_durum = d
	if okcu_mu:
		_okcu_animasyonu(d, yeni)
		return

	match d:
		Savasci.Durum.KALDIR:
			var z: Dictionary = Anims.ATAK[Anims.atak_anahtari(savasci.yon)]
			if yeni:
				_anim = ""
				_oynat(Anims.atak_anahtari(savasci.yon), 0.1)
				oynatici.seek(z.bas, true)
				_bekletiliyor = false
			if not _bekletiliyor and oynatici.current_animation_position >= z.tepe:
				oynatici.pause()
				_bekletiliyor = true
		Savasci.Durum.VURUS:
			if yeni:
				var z: Dictionary = Anims.ATAK[Anims.atak_anahtari(savasci.yon)]
				var p := oynatici.current_animation_position
				oynatici.play()
				# Erken bırakıldıysa animasyonu hızlandır ki darbe anı savaşçıyla eşleşsin.
				oynatici.speed_scale = clampf((z.vurus - p) / maxf(0.05, z.vurus - z.tepe), 1.0, 3.0)
				_bekletiliyor = false
		Savasci.Durum.TOPARLAN:
			if yeni:
				oynatici.speed_scale = 1.0
		Savasci.Durum.BLOK:
			_oynat("blok", 0.1)
		Savasci.Durum.SERSEM:
			if yeni:
				_anim = ""
				_oynat("darbe" if savasci.can < savasci.azami_can and randf() < 0.6 else "darbe2", 0.05)
		Savasci.Durum.OLU:
			if yeni:
				_anim = ""
				_oynat("olum" if randf() < 0.5 else "olum2", 0.1)
		_:
			_hareket_animasyonu()

func _hareket_animasyonu() -> void:
	if govde == null:
		_oynat("bekle")
		return
	var v := govde.velocity
	v.y = 0
	var hiz := v.length()
	if hiz < 0.3:
		_oynat("bekle")
		return
	var yerel := govde.global_transform.basis.inverse() * v
	if yerel.z > 0.3 and absf(yerel.z) > absf(yerel.x):
		_oynat("geri")
	elif absf(yerel.x) > absf(yerel.z):
		_oynat("yan_sag" if yerel.x > 0 else "yan_sol")
	else:
		_oynat("kos" if hiz > 3.0 else "yuru")
	# Ayak kaymasını azaltmak için animasyon hızını gerçek hıza uydur.
	oynatici.speed_scale = clampf(hiz / (4.5 if _anim == "kos" else 1.6), 0.6, 1.5)

func _okcu_animasyonu(d: int, yeni: bool) -> void:
	match d:
		Savasci.Durum.SERSEM:
			if yeni:
				_anim = ""
				_oynat("ok_darbe", 0.05)
			return
		Savasci.Durum.OLU:
			if yeni:
				_anim = ""
				_oynat("ok_olum" if randf() < 0.5 else "ok_olum2", 0.1)
			return
	var ev = govde.get("evre")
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
			var v := govde.velocity
			v.y = 0
			var hiz := v.length()
			if hiz < 0.3:
				_oynat("ok_bekle")
				return
			var yerel := govde.global_transform.basis.inverse() * v
			_oynat("ok_geri" if yerel.z > 0.2 else "ok_kos")
			oynatici.speed_scale = clampf(hiz / 4.0, 0.6, 1.4)
