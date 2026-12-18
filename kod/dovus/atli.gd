class_name Atli
extends CharacterBody3D
## Atlı asker. İki tür:
##  - HUCUM (süvari): düşman hattına dörtnala dalar, geçerken kılıç savurur, hızla
##    çarptığı yayaları devirir; hedefin ötesine geçip dönerek yeniden hücum eder.
##  - OKCU (atlı okçu): mesafeyi korur, düşmanın etrafında döner ve at üstünden ok atar.
## At modeli (CC0 Quaternius) iskeletli; binici atın sırt kemiğine bağlı olduğu için
## dörtnalda atla birlikte iner kalkar.

enum Tur { HUCUM, OKCU }

const AT_OLCEK := 0.42
const AZAMI_HIZ := 9.5
const OKCU_HIZ := 7.0
const IVME := 5.0
const FREN := 9.0
const CIGNEME_HIZI := 5.0

var savasci: Savasci
var gorsel: AskerGorsel
var at: Node3D
var at_oynatici: AnimationPlayer
var eyer: Node3D
var tur := Tur.HUCUM
var birlik: Birlik
var yuva := 0
var isabet := 0.5

var hiz := 0.0
var evre := Okcu.Evre.HAZIR
var evre_suresi := 0.0

var _hedef: Savasci
var _hedef_sayac := 0.0
var _hucum_noktasi := Vector3.INF
var _hucum_suresi := 0.0
var _tutma := 0.0
var _saldiri_bekleme := 0.0
var _cignenen := {}
var _at_anim := ""
var _olum_suresi := -1.0
var _kacis_yonu := Vector3.ZERO
var _donme_yonu := 1.0
var _bekleme := 0.0
var _nisan := 0.6

static func olustur(model_adi: String, takim: int, renk: Color, ad: String, beceri: float, t: int) -> Atli:
	var a := Atli.new()
	a.name = ad
	a.tur = t
	# Gövde: atın uzunluğu boyunca iki kapsül
	for z in [-0.6, 0.6]:
		var sekil := CollisionShape3D.new()
		var kapsul := CapsuleShape3D.new(); kapsul.radius = 0.5; kapsul.height = 1.6
		sekil.shape = kapsul
		sekil.position = Vector3(0, 0.9, z)
		a.add_child(sekil)

	a.savasci = Savasci.new()
	a.savasci.takim = takim
	a.savasci.ad = ad
	a.savasci.azami_can = 150.0
	a.savasci.hasar = 44.0 * randf_range(0.9, 1.1)
	a.savasci.menzil = 2.5
	a.savasci.isabet_acisi = 150.0
	a.savasci.govde_alt = 0.3
	a.savasci.govde_ust = 2.75
	a.savasci.govde_yaricap = 0.6
	a.add_child(a.savasci)

	a.at = load("res://assets/at/at.glb").instantiate()
	a.add_child(a.at)
	a.at.scale = Vector3.ONE * AT_OLCEK
	a.at.rotation.y = PI  # model +Z'ye bakar
	a.at_oynatici = a.at.find_children("*", "AnimationPlayer", true, false)[0]
	a.at_oynatici.playback_default_blend_time = 0.25
	var at_iskelet: Skeleton3D = a.at.find_children("*", "Skeleton3D", true, false)[0]
	a._at_boya(renk, takim)

	# Eyer noktası: atın gövde kemiğine bağlı, ölçek ve kemik dönüşü telafi edilir.
	var ek := BoneAttachment3D.new()
	ek.bone_name = "Torso2"
	at_iskelet.add_child(ek)
	var kemik := at_iskelet.get_bone_global_rest(at_iskelet.find_bone("Torso2"))
	var istenen := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE / AT_OLCEK), Vector3(0, 3.32, 0.05))
	a.eyer = Node3D.new()
	ek.add_child(a.eyer)
	a.eyer.transform = kemik.affine_inverse() * istenen
	a._eyer_ortusu(renk)

	a.gorsel = AskerGorsel.new()
	a.eyer.add_child(a.gorsel)
	a.gorsel.position = Vector3(0, -0.8, 0.05)
	a.gorsel.savasci = a.savasci
	a.gorsel.govde = a
	a.gorsel.kur("okcu" if t == Tur.OKCU else model_adi, renk, 0.3 if model_adi == "sovalye" else 0.15)
	a.gorsel.bindir()

	a.isabet = beceri
	a._saldiri_bekleme = randf_range(0.2, 0.8)
	a._donme_yonu = -1.0 if randf() < 0.5 else 1.0
	a.savasci.oldu.connect(a._oldu)
	return a

## Atın rengi (doru, yağız, kır) ve takım renginde koşum.
func _at_boya(renk: Color, takim: int) -> void:
	var tonlar := [Color("5b3a24"), Color("2d2420"), Color("8a6a4a"), Color("6e4a2f"), Color("b9b2a6")]
	var ton: Color = tonlar[randi() % tonlar.size()]
	for mi: MeshInstance3D in at.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				var d: StandardMaterial3D = m.duplicate()
				# Asıl dokudaki açık/koyu ayrımı korunur, ana renk kaplanır.
				var parlak := d.albedo_color.get_luminance()
				d.albedo_color = ton.lerp(Color(0.12, 0.1, 0.09), 0.0 if parlak > 0.3 else 0.6)
				d.roughness = 0.75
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

func _oldu(_s: Savasci) -> void:
	_olum_suresi = 0.0
	collision_layer = 0
	collision_mask = 1
	# Binici attan düşer: görseli dünyaya taşı, at başıboş kaçar.
	gorsel.binici = false
	var konum := global_position + global_transform.basis.x * 0.9
	var yon := global_rotation.y
	gorsel.reparent(get_parent())
	gorsel.global_position = Vector3(konum.x, 0.0, konum.z)
	gorsel.global_rotation = Vector3(0, yon, 0)
	gorsel.scale = Vector3.ONE
	_kacis_yonu = -global_transform.basis.z.rotated(Vector3.UP, randf_range(-1.2, 1.2))

# ---------------------------------------------------------------- döngü

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5

	if _olum_suresi >= 0.0:
		_olum_suresi += delta
		if _olum_suresi > 7.0:
			at.visible = false
			set_physics_process(false)
			return
		_sur(_kacis_yonu, AZAMI_HIZ * 0.8, delta)
		_at_animasyonu()
		return

	var savas_var := Savas.ornek == null or Savas.ornek.savasiyor()
	if not savas_var:
		_sur(-global_transform.basis.z, 0.0, delta)
		_at_animasyonu()
		return

	var yon := -global_transform.basis.z
	var istenen_hiz := 0.0
	if savasci.kaciyor:
		yon = Asker.kacis_yonu(self, savasci)
		istenen_hiz = AZAMI_HIZ
	elif savasci.durum == Savasci.Durum.SERSEM:
		istenen_hiz = hiz * 0.5
	else:
		var r := _karar(delta)
		yon = r[0]
		istenen_hiz = r[1]
	yon += _ayrilma() * 0.6
	_sur(yon, istenen_hiz, delta)
	if tur == Tur.HUCUM:
		_cigne(delta)
		_kilic(delta)
	else:
		_ok_dongusu(delta)
	_at_animasyonu()

## Atı sür: yalnız ileri gider, yönü dönerek değişir (hızlıyken geniş döner).
func _sur(yon: Vector3, istenen_hiz: float, delta: float) -> void:
	yon.y = 0
	if yon.length_squared() > 0.001:
		var donus := lerpf(3.2, 1.6, clampf(hiz / AZAMI_HIZ, 0.0, 1.0))
		rotation.y = rotate_toward(rotation.y, atan2(-yon.x, -yon.z), donus * delta)
		# Keskin dönüşte yavaşla
		var aci := (-global_transform.basis.z).angle_to(yon.normalized())
		if aci > 1.2:
			istenen_hiz = minf(istenen_hiz, 3.5)
	hiz = move_toward(hiz, istenen_hiz, (IVME if istenen_hiz > hiz else FREN) * delta)
	var ileri := -global_transform.basis.z
	velocity.x = ileri.x * hiz
	velocity.z = ileri.z * hiz
	move_and_slide()
	if get_slide_collision_count() > 0 and hiz > 2.0:
		hiz *= 0.97

## Ne yapılacağına karar ver: [yön, hız]
func _karar(delta: float) -> Array:
	var emir := birlik.emir if birlik != null else Birlik.Emir.SALDIR
	var yuva_k := birlik.yuva_konumu(yuva) if birlik != null else global_position
	_hedef_sayac -= delta
	if _hedef == null or not _hedef.savasiyor() or _hedef_sayac <= 0.0:
		var yaricap := INF
		if emir == Birlik.Emir.TUT:
			yaricap = 22.0
		elif emir == Birlik.Emir.TAKIP:
			yaricap = 12.0
		_hedef = _hedef_sec(yaricap, yuva_k if emir != Birlik.Emir.SALDIR else global_position)
		_hedef_sayac = randf_range(1.5, 3.0) if tur == Tur.HUCUM else randf_range(0.8, 1.5)
	if _hedef == null:
		_hucum_noktasi = Vector3.INF
		return _yuvaya(yuva_k)
	if tur == Tur.OKCU:
		return _okcu_hareketi()
	return _hucum(delta)

func _yuvaya(yuva_k: Vector3) -> Array:
	var ara := yuva_k - global_position
	ara.y = 0
	var m := ara.length()
	if m < 1.5:
		var cephe := birlik.ileri() if birlik != null else -global_transform.basis.z
		return [cephe, 0.0]
	return [ara / m, clampf(m * 0.8, 2.0, AZAMI_HIZ * 0.7)]

## Hücum: hedefin içinden geçip ötesindeki noktaya dörtnala sür, sonra dön ve tekrar.
func _hucum(delta: float) -> Array:
	var hp := _hedef.govde.global_position
	_hucum_suresi += delta
	if _hucum_noktasi == Vector3.INF or global_position.distance_to(_hucum_noktasi) < 4.0 or _hucum_suresi > 9.0:
		var ara := hp - global_position
		ara.y = 0
		if ara.length() < 6.0:
			# Çok yakın: önce açıl, sonra yeniden hücum et
			_hucum_noktasi = global_position - ara.normalized() * 14.0 + ara.cross(Vector3.UP).normalized() * 8.0 * _donme_yonu
		else:
			_hucum_noktasi = hp + ara.normalized() * 12.0
		_hucum_suresi = 0.0
	# Hedef ile hücum noktası arasındayken hedefe kilitlen (hedef kıpırdasa da)
	var hedefe := hp - global_position
	hedefe.y = 0
	var noktaya := _hucum_noktasi - global_position
	noktaya.y = 0
	var yon := noktaya
	if hedefe.length() > 5.0 and hedefe.dot(noktaya) > 0.0:
		yon = hedefe
	return [yon.normalized(), AZAMI_HIZ]

## Atlı okçu: 16-30 m arasında kal, hedefin etrafında dön.
func _okcu_hareketi() -> Array:
	var ara := _hedef.govde.global_position - global_position
	ara.y = 0
	var m := ara.length()
	var hedefe := ara / maxf(m, 0.01)
	var teget := hedefe.cross(Vector3.UP) * _donme_yonu
	if m < 15.0:
		return [(-hedefe * 0.8 + teget * 0.6).normalized(), OKCU_HIZ * 1.2]
	if m > 30.0:
		return [(hedefe * 0.8 + teget * 0.3).normalized(), OKCU_HIZ]
	return [(teget + hedefe * (m - 22.0) * 0.05).normalized(), OKCU_HIZ * 0.75]

## Hızla geçerken önündeki yayaları devirir.
func _cigne(delta: float) -> void:
	for k in _cignenen.keys():
		_cignenen[k] -= delta
		if _cignenen[k] <= 0.0:
			_cignenen.erase(k)
	if hiz < CIGNEME_HIZI:
		return
	var ileri := -global_transform.basis.z
	for s in Savasci.hepsi:
		if s.takim == savasci.takim or not s.canli() or s.govde is Atli or _cignenen.has(s):
			continue
		var ara := s.govde.global_position - global_position
		ara.y = 0
		if ara.length() > 1.9 or ara.dot(ileri) < 0.2:
			continue
		_cignenen[s] = 1.5
		var miktar := 14.0 + hiz * 2.2
		Ses.cal("darbe", s.govde.global_position + Vector3.UP)
		Efekt.kan(s.govde.global_position + Vector3.UP * 1.1, ileri, 0.8)
		s.darbe_al(savasci, miktar, 1.0)
		savasci.isabet_etti.emit(s, miktar)
		if s.govde is CharacterBody3D:
			(s.govde as CharacterBody3D).velocity += ileri * 4.0
		hiz *= 0.8

## Süvari kılıcı: menzile giren düşmana hızlı, kısa kaldırışlı vuruş.
func _kilic(delta: float) -> void:
	if savasci.durum == Savasci.Durum.KALDIR:
		_tutma -= delta
		if _tutma <= 0.0:
			savasci.saldiri_birak()
		return
	_saldiri_bekleme -= delta
	if _saldiri_bekleme > 0.0 or savasci.durum != Savasci.Durum.BOSTA or _hedef == null:
		return
	var ara := _hedef.govde.global_position - global_position
	ara.y = 0
	if ara.length() > savasci.menzil + 2.5:
		return
	var sag := ara.dot(global_transform.basis.x) > 0.0
	savasci.saldiri_baslat(Savasci.Yon.TEPE if randf() < 0.4 else (Savasci.Yon.SAG if sag else Savasci.Yon.SOL))
	_tutma = 0.1
	_saldiri_bekleme = randf_range(0.8, 1.6)

func _ok_dongusu(delta: float) -> void:
	evre_suresi += delta
	if savasci.durum == Savasci.Durum.SERSEM:
		evre = Okcu.Evre.HAZIR
		evre_suresi = 0.0
		return
	# Binici hedefe döner (at başka yöne giderken bile)
	if _hedef != null:
		var ara := _hedef.govde.global_position - global_position
		var yerel := global_transform.basis.inverse() * ara
		var aci := atan2(-yerel.x, -yerel.z)
		gorsel.rotation.y = lerp_angle(gorsel.rotation.y, clampf(aci, -1.6, 1.6), delta * 4.0)
	match evre:
		Okcu.Evre.HAZIR:
			_bekleme -= delta
			if _bekleme <= 0.0 and _hedef != null and global_position.distance_to(_hedef.govde.global_position) < 42.0:
				_evre(Okcu.Evre.CEK)
		Okcu.Evre.CEK:
			if evre_suresi >= Okcu.CEKME_SURESI:
				_nisan = randf_range(0.3, 0.8)
				_evre(Okcu.Evre.NISAN)
		Okcu.Evre.NISAN:
			if evre_suresi >= _nisan:
				_ok_at()
				_evre(Okcu.Evre.AT)
		Okcu.Evre.AT:
			if evre_suresi >= Okcu.ATIS_SURESI:
				_bekleme = randf_range(0.5, 1.4)
				_evre(Okcu.Evre.HAZIR)

func _evre(e: int) -> void:
	evre = e
	evre_suresi = 0.0

func _ok_at() -> void:
	if _hedef == null or not _hedef.canli():
		return
	var cikis := global_position + Vector3.UP * 2.3
	var hg := _hedef.govde as CharacterBody3D
	var hedef_nokta := hg.global_position + Vector3.UP * 1.15
	var sure := cikis.distance_to(hedef_nokta) / Okcu.OK_HIZI
	var v := hg.velocity
	v.y = 0
	hedef_nokta += v * sure * randf_range(0.6, 1.1)
	# Atın hızı oka eklenir: telafi et
	var benim := velocity
	benim.y = 0
	var ilk := Okcu.balistik_hiz(cikis, hedef_nokta, Okcu.OK_HIZI) - benim * 0.8
	var sapma := lerpf(4.5, 1.4, isabet) + hiz * 0.15
	ilk = ilk.rotated(Vector3.UP, deg_to_rad(randfn(0.0, sapma)))
	var yan := ilk.cross(Vector3.UP).normalized()
	ilk = ilk.rotated(yan, deg_to_rad(randfn(0.0, sapma * 0.7)))
	Ok.at(get_parent(), cikis, ilk + benim, savasci, 28.0)
	Ses.cal("yay", cikis)

func _at_animasyonu() -> void:
	var a := "Idle"
	var olcek := 1.0
	if hiz > 6.0:
		a = "Gallop"; olcek = clampf(hiz / 9.0, 0.8, 1.3)
	elif hiz > 2.8:
		a = "Trot"; olcek = clampf(hiz / 4.5, 0.8, 1.3)
	elif hiz > 0.3:
		a = "Walk"; olcek = clampf(hiz / 1.6, 0.6, 1.5)
	if a != _at_anim:
		_at_anim = a
		at_oynatici.play(a)
	at_oynatici.speed_scale = olcek

func _hedef_sec(yaricap: float, merkez: Vector3) -> Savasci:
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	for s in Savasci.hepsi:
		if s.takim == savasci.takim or not s.savasiyor():
			continue
		var d := s.govde.global_position.distance_to(merkez)
		if d > yaricap:
			continue
		var puan := global_position.distance_to(s.govde.global_position) + randf_range(0.0, 6.0)
		# Süvari okçuları ve dağınık yayaları sever; atlı okçu herkesi
		if tur == Tur.HUCUM and s.govde is Okcu:
			puan -= 8.0
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

func _ayrilma() -> Vector3:
	var it := Vector3.ZERO
	for s in Savasci.hepsi:
		if s == savasci or not s.canli() or not (s.govde is Atli) or s.takim != savasci.takim:
			continue
		var d := global_position - s.govde.global_position
		d.y = 0
		var m := d.length()
		if m < 3.0 and m > 0.001:
			it += d / m * (3.0 - m)
	return it
