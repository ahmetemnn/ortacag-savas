class_name Oyuncu
extends CharacterBody3D
## Oyuncu: birinci şahıs (veya üçüncü şahıs) kamera, yürüme, yönlü saldırı ve blok.
## Kendi Mixamo gövdesini kullanır; birinci şahısta baş gizlenir, kollar ve kılıç görünür.

const GOZ := 1.62

var savasci: Savasci
var gorsel: AskerGorsel
var kamera: Camera3D
var pivot: Node3D
var son_yon := Savasci.Yon.SAG
var ucuncu_sahis := false

var yurume_hizi := 4.2
var _egim := 0.0
var _bekleyen := false
var _bekleme := 0.0
var _sarsinti := 0.0
var _olum := -1.0
## Yay: elde mi, çekme evresi (Okcu.Evre), kalan ok.
var yay_elde := false
var evre := Okcu.Evre.HAZIR
var evre_suresi := 0.0
var ok_sayisi := 30
const YAY_CEKME := 0.7
const YAY_HIZ := 50.0

static func olustur(takim: int, renk: Color) -> Oyuncu:
	var o := Oyuncu.new()
	o.name = "Oyuncu"
	var sekil := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new(); kapsul.radius = 0.35; kapsul.height = 1.8
	sekil.shape = kapsul
	sekil.position.y = 0.9
	o.add_child(sekil)

	o.savasci = Savasci.new()
	o.savasci.takim = takim
	o.savasci.ad = "Sen"
	o.savasci.oyuncu_mu = true
	o.savasci.azami_can = 130.0
	o.savasci.hasar = 40.0
	o.add_child(o.savasci)

	o.gorsel = AskerGorsel.new()
	o.add_child(o.gorsel)
	o.gorsel.savasci = o.savasci
	o.gorsel.govde = o
	o.gorsel.kur("paladin", renk, 0.15, true)

	o.pivot = Node3D.new()
	o.pivot.position = Vector3(0, GOZ, 0)
	o.add_child(o.pivot)
	o.kamera = Camera3D.new()
	o.kamera.fov = 72
	o.kamera.near = 0.08
	o.kamera.far = 400
	o.pivot.add_child(o.kamera)
	o.kamera.position = Vector3(0, 0, -0.1)  # gözler kaskın önünde
	o.kamera.current = true

	o.savasci.hasar_aldi.connect(func(_a, _m): o._sars(0.7); Ayarlar.titret(60))
	o.savasci.blokladi.connect(func(_a): o._sars(0.3); Ayarlar.titret(25))
	o.savasci.saldirisi_bloklandi.connect(func(_a): o._sars(0.4))
	o.savasci.isabet_etti.connect(func(_h, _m): o._vurus_donmasi())
	o.savasci.oldu.connect(func(_s): o._olum = 0.0)
	return o

func _sars(g: float) -> void:
	_sarsinti = maxf(_sarsinti, g * Ayarlar.kamera_sarsinti)

## Darbe anında oyunu bir anlığına yavaşlat: vuruşa ağırlık hissi verir.
func _vurus_donmasi() -> void:
	_sars(0.35)
	Ayarlar.titret(35)
	Engine.time_scale = 0.08
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0

func kamera_modu(ucuncu: bool) -> void:
	ucuncu_sahis = ucuncu
	var b := gorsel.iskelet.find_bone("mixamorig_Head")
	if b >= 0:
		gorsel.iskelet.set_bone_pose_scale(b, Vector3.ONE * (1.0 if ucuncu else 0.01))
	for mi: MeshInstance3D in gorsel.model.find_children("*Helmet*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ucuncu else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _physics_process(delta: float) -> void:
	var g := Dokunmatik.ornek
	if g == null:
		return

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5

	if _olum >= 0.0:
		_olum += delta
		velocity.x = 0; velocity.z = 0
		move_and_slide()
		var t := clampf(_olum / 1.4, 0.0, 1.0)
		if not ucuncu_sahis:
			kamera_modu(true)
		pivot.position = Vector3(0, GOZ + t * 1.5, 0)
		kamera.position = Vector3(0, 0, lerpf(-0.1, 4.0, t))
		pivot.rotation.x = lerpf(_egim, deg_to_rad(-35), t)
		g.kare_sonu()
		return

	if g.kamera_degisti:
		kamera_modu(not ucuncu_sahis)
	if g.silah_degisti and savasci.hareket_edebilir():
		yay_kus(not yay_elde)

	var savasiyor := Savas.ornek == null or Savas.ornek.savasiyor() or Savas.ornek.geri_sayimda()

	# --- Bakış
	rotation.y -= deg_to_rad(g.bakis.x)
	_egim = clampf(_egim - deg_to_rad(g.bakis.y), deg_to_rad(-70), deg_to_rad(70))
	if not yay_elde:
		rotation.y += _nisan_yardimi(delta)

	# --- Yürüme
	var h := yurume_hizi
	if savasci.durum != Savasci.Durum.BOSTA:
		h *= 0.5
	if yay_elde and evre != Okcu.Evre.HAZIR:
		h *= 0.45
	if savasci.durum == Savasci.Durum.SERSEM:
		h *= 0.5
	if not savasiyor:
		h = 0.0
	var ileri := -global_transform.basis.z
	var sag := global_transform.basis.x
	var v := (sag * g.hareket.x - ileri * g.hareket.y) * h
	velocity.x = v.x
	velocity.z = v.z
	move_and_slide()

	if Savas.ornek == null or Savas.ornek.savasiyor():
		if yay_elde:
			_yay_dovus(g, delta)
		else:
			_dovus(g, delta)

	# --- Kamera
	_sarsinti = move_toward(_sarsinti, 0.0, delta * 2.5)
	var s := _sarsinti * _sarsinti
	var zaman := Time.get_ticks_msec() / 1000.0
	pivot.rotation = Vector3(_egim + sin(zaman * 47.0) * s * 0.05, sin(zaman * 39.0) * s * 0.05, sin(zaman * 31.0) * s * 0.035)
	var hedef_fov := 72.0
	if yay_elde and evre == Okcu.Evre.NISAN:
		hedef_fov = 52.0
	kamera.fov = lerpf(kamera.fov, hedef_fov, clampf(delta * 8.0, 0.0, 1.0))
	if ucuncu_sahis:
		pivot.position = Vector3(0.45, 1.75, 0)
		kamera.position = Vector3(0, 0.15, 2.8)
	else:
		pivot.position = Vector3(0, GOZ, 0)
		kamera.position = Vector3(0, 0, -0.1)
	g.kare_sonu()

func _dovus(g: Dokunmatik, delta: float) -> void:
	# --- Saldırı: yön seçimi için kısa süre tanı
	if g.saldiri_basildi:
		_bekleyen = true
		_bekleme = 0.0
	if _bekleyen:
		_bekleme += delta
		var kaydirildi := g.saldiri_kaydirma.length() >= g.esik()
		if kaydirildi or _bekleme > 0.12 or g.saldiri_birakildi:
			var y := Dokunmatik.kaydirmadan_yon(g.saldiri_kaydirma) if kaydirildi else son_yon
			if savasci.hareket_edebilir():
				savasci.blok_birak()
				savasci.saldiri_baslat(y)
				son_yon = y
				_bekleyen = false
				if not g.saldiri_tutuluyor:
					savasci.saldiri_birak()
			elif g.saldiri_birakildi:
				_bekleyen = false
	if g.saldiri_birakildi:
		savasci.saldiri_birak()

	# --- Blok
	if g.blok_tutuluyor and not g.saldiri_tutuluyor:
		var by := Dokunmatik.kaydirmadan_yon(g.blok_kaydirma) if g.blok_kaydirma.length() >= g.esik() else Savasci.Yon.TEPE
		if savasci.durum == Savasci.Durum.BLOK:
			savasci.blok_yonu(by)
		else:
			savasci.blok_baslat(by)
	elif savasci.durum == Savasci.Durum.BLOK:
		savasci.blok_birak()

## Mobilde dövüşü kolaylaştırmak için yakındaki düşmana hafif dönüş.
func _nisan_yardimi(delta: float) -> float:
	var en_iyi: Savasci = null
	var en_iyi_aci := deg_to_rad(25.0)
	var ileri := -global_transform.basis.z
	for s in Savasci.hepsi:
		if s.takim == savasci.takim or not s.canli():
			continue
		var ara := s.govde.global_position - global_position
		ara.y = 0
		if ara.length() > 3.5:
			continue
		var a := ileri.angle_to(ara)
		if a < en_iyi_aci:
			en_iyi_aci = a
			en_iyi = s
	if en_iyi == null:
		return 0.0
	var ara2 := en_iyi.govde.global_position - global_position
	ara2.y = 0
	var isaretli := ileri.signed_angle_to(ara2, Vector3.UP)
	var azami := deg_to_rad(40.0) * delta
	return clampf(isaretli, -azami, azami)

func yay_kus(acik: bool) -> void:
	yay_elde = acik
	evre = Okcu.Evre.HAZIR
	evre_suresi = 0.0
	if savasci.durum == Savasci.Durum.BLOK:
		savasci.blok_birak()
	gorsel.yay_kus(acik)

## Nişan alırken yayın ne kadar gerildiği (0..1), HUD için.
func gerginlik() -> float:
	if not yay_elde:
		return 0.0
	match evre:
		Okcu.Evre.CEK: return clampf(evre_suresi / YAY_CEKME, 0.0, 1.0) * 0.8
		Okcu.Evre.NISAN: return 0.8 + clampf(evre_suresi / 0.4, 0.0, 1.0) * 0.2
	return 0.0

func _yay_evre(e: int) -> void:
	evre = e
	evre_suresi = 0.0

func _yay_dovus(g: Dokunmatik, delta: float) -> void:
	evre_suresi += delta
	if not savasci.hareket_edebilir():
		if evre != Okcu.Evre.HAZIR:
			_yay_evre(Okcu.Evre.HAZIR)
		return
	match evre:
		Okcu.Evre.HAZIR:
			if (g.saldiri_basildi or g.saldiri_tutuluyor) and ok_sayisi > 0:
				_yay_evre(Okcu.Evre.CEK)
				Ses.cal("savur", global_position, -10.0, 0.6)
		Okcu.Evre.CEK:
			if not g.saldiri_tutuluyor:
				_yay_evre(Okcu.Evre.HAZIR)  # erken bırakıldı: ok atılmaz
			elif evre_suresi >= YAY_CEKME:
				_yay_evre(Okcu.Evre.NISAN)
		Okcu.Evre.NISAN:
			if g.saldiri_birakildi or not g.saldiri_tutuluyor:
				_yay_at()
				_yay_evre(Okcu.Evre.AT)
		Okcu.Evre.AT:
			if evre_suresi >= 0.45:
				_yay_evre(Okcu.Evre.HAZIR)

func _yay_at() -> void:
	ok_sayisi -= 1
	var ileri := -kamera.global_transform.basis.z
	var cikis := global_position + Vector3.UP * 1.5 + (-global_transform.basis.z) * 0.5
	# Nişangâhın baktığı noktaya doğru at (üçüncü şahısta da doğru yere gitsin)
	var hedef := kamera.global_position + ileri * 70.0
	var yon := (hedef - cikis).normalized()
	# Uzun süre gergin tutulursa el titrer
	var titreme := clampf((evre_suresi - 3.0) * 0.6, 0.0, 2.0)
	if titreme > 0.0:
		yon = yon.rotated(Vector3.UP, deg_to_rad(randfn(0.0, titreme)))
	Ok.at(get_parent(), cikis, yon * YAY_HIZ, savasci, 42.0)
	Ses.cal("yay", cikis)
	_sars(0.15)
