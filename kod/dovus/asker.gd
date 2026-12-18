class_name Asker
extends CharacterBody3D
## Yapay zekâ askeri: en yakın düşmanı seçer, yaklaşır, mesafeyi korur, rastgele
## yönlerden saldırır ve gelen saldırıları belli bir olasılıkla doğru yöne bloklar.

var savasci: Savasci
var gorsel: AskerGorsel
var hiz := 3.6
var donus_hizi := 5.5  # radyan/sn
var blok_becerisi := 0.45
var tepki_suresi := 0.28
var saldirganlik := 1.0

var _hedef: Savasci
var _hedef_sayac := 0.0
var _saldiri_bekleme := 1.0
var _tutma := 0.0
var _yan := 1.0
var _yan_sayac := 0.0
var _tehdit: Savasci
var _tehdit_karar := false
var _tehdit_sure := 0.0

static func olustur(model_adi: String, takim: int, renk: Color, ad: String, beceri: float) -> Asker:
	var a := Asker.new()
	a.name = ad
	var sekil := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new(); kapsul.radius = 0.35; kapsul.height = 1.8
	sekil.shape = kapsul
	sekil.position.y = 0.9
	a.add_child(sekil)

	a.savasci = Savasci.new()
	a.savasci.takim = takim
	a.savasci.ad = ad
	a.savasci.hasar *= randf_range(0.9, 1.1)
	a.add_child(a.savasci)

	a.gorsel = AskerGorsel.new()
	a.add_child(a.gorsel)
	a.gorsel.savasci = a.savasci
	a.gorsel.govde = a
	a.gorsel.kur(model_adi, renk, 0.3 if model_adi == "sovalye" else 0.15)

	a.blok_becerisi = beceri
	a.tepki_suresi = lerpf(0.42, 0.2, beceri)
	a.hiz *= randf_range(0.9, 1.1)
	a._saldiri_bekleme = randf_range(0.5, 1.5)
	a.savasci.oldu.connect(a._oldu)
	return a

func _oldu(_s: Savasci) -> void:
	velocity = Vector3.ZERO
	# Cesetler başkalarını engellemesin
	collision_layer = 0
	collision_mask = 1

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	if not savasci.canli() or (Savas.ornek != null and not Savas.ornek.savasiyor()):
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return

	_hedef_sayac -= delta
	if _hedef == null or not _hedef.canli() or _hedef_sayac <= 0.0:
		_hedef = _hedef_sec()
		_hedef_sayac = randf_range(0.6, 1.2)

	var yon := Vector3.ZERO
	if _hedef != null:
		var ara := _hedef.govde.global_position - global_position
		ara.y = 0
		var mesafe := ara.length()
		var hedefe := ara / mesafe if mesafe > 0.01 else -global_transform.basis.z

		# Hedefe dön (vuruş sırasında yavaş)
		var istenen := atan2(-hedefe.x, -hedefe.z)
		var donus := donus_hizi * (0.25 if savasci.durum == Savasci.Durum.VURUS else 1.0)
		rotation.y = rotate_toward(rotation.y, istenen, donus * delta)

		var ideal := savasci.menzil * 0.8
		if mesafe > ideal + 0.3:
			yon += hedefe
		elif mesafe < ideal - 0.5:
			yon -= hedefe * 0.6
		else:
			_yan_sayac -= delta
			if _yan_sayac <= 0.0:
				_yan = -1.0 if randf() < 0.5 else 1.0
				_yan_sayac = randf_range(0.8, 2.0)
			yon += hedefe.cross(Vector3.UP) * _yan * 0.35

		_savunma(delta)
		_saldiri(delta, mesafe)

	yon += _ayrilma()
	yon = yon.limit_length(1.0)
	var h := hiz * (1.0 if savasci.durum == Savasci.Durum.BOSTA else 0.45)
	if savasci.durum == Savasci.Durum.SERSEM:
		h *= 0.3
	velocity.x = yon.x * h
	velocity.z = yon.z * h
	move_and_slide()

func _savunma(delta: float) -> void:
	var t := savasci.tehdit_bul(savasci.menzil + 1.2)
	if t != _tehdit or (t != null and t.durum == Savasci.Durum.KALDIR and t.durum_suresi < delta * 1.5):
		_tehdit = t
		_tehdit_karar = false
		_tehdit_sure = 0.0
	if _tehdit == null:
		return
	_tehdit_sure += delta
	if not _tehdit_karar and _tehdit_sure >= tepki_suresi:
		_tehdit_karar = true
		var bloklasin := randf() < blok_becerisi
		if savasci.durum == Savasci.Durum.KALDIR and randf() < 0.5:
			bloklasin = false  # kendi saldırısına devam etmeyi seçti
		if bloklasin:
			if savasci.durum == Savasci.Durum.KALDIR:
				return  # kaldırırken bloğa geçemez
			var dogru := Savasci.dogru_blok(_tehdit.yon)
			savasci.blok_baslat(dogru if randf() < 0.85 else randi() % 4)

func _saldiri(delta: float, mesafe: float) -> void:
	if savasci.durum == Savasci.Durum.KALDIR:
		_tutma -= delta
		if _tutma <= 0.0:
			savasci.saldiri_birak()
		return
	# Tehdit geçtiyse bloğu bırak ve karşı saldırıya hazırlan
	if savasci.durum == Savasci.Durum.BLOK and (_tehdit == null or _tehdit.durum == Savasci.Durum.TOPARLAN or _tehdit.durum == Savasci.Durum.SERSEM):
		savasci.blok_birak()
		_saldiri_bekleme = minf(_saldiri_bekleme, randf_range(0.05, 0.3))
	_saldiri_bekleme -= delta * saldirganlik
	if _saldiri_bekleme > 0.0 or savasci.durum != Savasci.Durum.BOSTA:
		return
	if mesafe > savasci.menzil + 0.6:
		return
	savasci.saldiri_baslat(randi() % 4)
	_tutma = randf_range(0.35, 0.8)
	_saldiri_bekleme = randf_range(1.0, 2.4)

func _hedef_sec() -> Savasci:
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	for s in Savasci.hepsi:
		if s.takim == savasci.takim or not s.canli():
			continue
		var puan := global_position.distance_to(s.govde.global_position) + randf_range(0.0, 2.0)
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

func _ayrilma() -> Vector3:
	var it := Vector3.ZERO
	for s in Savasci.hepsi:
		if s == savasci or not s.canli():
			continue
		var d := global_position - s.govde.global_position
		d.y = 0
		var m := d.length()
		if m < 1.1 and m > 0.001:
			it += d / m * (1.1 - m) * 1.5
	return it
