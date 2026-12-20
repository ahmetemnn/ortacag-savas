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
var birlik: Birlik
var yuva := 0

var durt_tercihi := 0.0
var _ceset: CesetUyku  # OC-0029: ölü gövdenin fizik uykusu

## Silah sınıfının dövüş değerleri (yapay zekâ ve oyuncu ortak kullanır).
static func sinif_uygula(s: Savasci, sinif: String) -> void:
	match sinif:
		"balta":
			s.hasar = 42.0
			s.menzil = 1.8
			s.blok_kirici = true
		"mizrak":
			s.hasar = 30.0
			s.menzil = 2.6
		"iki_elli":
			s.kume = "ik_"
			s.kalkan = false
			s.hasar = 52.0
			s.menzil = 2.3
			s.azami_can = 115.0
			s.isabet_acisi = 95.0

static func olustur(model_adi: String, takim: int, renk: Color, ad: String, beceri: float, sinif := "kilic") -> Asker:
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
	a.savasci.tur_adi = {"balta": "Baltalı", "mizrak": "Mızraklı", "iki_elli": "İki elli kılıçlı"}.get(sinif, "Kılıçlı")
	sinif_uygula(a.savasci, sinif)
	if sinif == "mizrak":
		a.durt_tercihi = 0.65
	a.savasci.hasar *= randf_range(0.9, 1.1)
	a.add_child(a.savasci)

	a.gorsel = AskerGorsel.new()
	a.add_child(a.gorsel)
	a.gorsel.savasci = a.savasci
	a.gorsel.govde = a
	a.gorsel.kur(model_adi, renk, 0.3 if model_adi == "sovalye" else 0.15, false, sinif)

	a.savasci.kalkan_kur(a.gorsel, 70.0)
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
		# OC-0029: kıpırtısız ceset sabit zeminde uyur (hareket ve engel taraması atlanır).
		if not savasci.canli():
			if _ceset == null:
				_ceset = CesetUyku.new()
			if _ceset.atla(self):
				return
		move_and_slide()
		global_position = Dunya.engelden_cik(global_position, 0.35)
		if _ceset != null and not savasci.canli():
			_ceset.sonra(self)
		return

	var yon := Vector3.ZERO
	var h := hiz
	if savasci.kaciyor:
		yon = Asker.kacis_yonu(self, savasci)
		_yuz(yon, delta)
		h *= 1.1
	elif has_meta("koc") and Dunya.koc != null and not Dunya.kapi_kirik:
		# Koçbaşı ekibi: kapı kırılana kadar koçu iter
		var i: int = get_meta("koc")
		var yer: Vector3 = Dunya.koc.position + Vector3(-1.7 if i % 2 == 0 else 1.7, 0, 0.8 + float(i / 2) * 1.6)
		var a := yer - global_position
		a.y = 0
		if a.length() > 0.3:
			yon = a.normalized() * clampf(a.length(), 0.3, 1.0)
		_yuz(Vector3(0, 0, -1), delta)
	else:
		# İç garnizon kapalı kapının önündeki düşmanın peşinden merdivene koşmaz.
		if _ic_garnizon() and _hedef != null and _hedef.savasiyor() and Dunya.taraf(_hedef.govde.global_position) != 2:
			_hedef = null
		var serbest := birlik == null or birlik.emir == Birlik.Emir.SALDIR
		if serbest:
			_hedef_sayac -= delta
			if _hedef == null or not _hedef.savasiyor() or _hedef_sayac <= 0.0:
				_hedef = _hedef_sec(INF, global_position)
				_hedef_sayac = randf_range(0.6, 1.2)
		else:
			# Saf düzeni: yalnızca yuvanın yakınındaki düşmanla dövüş.
			var yuva_k := birlik.yuva_konumu(yuva)
			var yaricap := 6.0 if birlik.emir == Birlik.Emir.ILERLE else 4.0
			_hedef_sayac -= delta
			if _hedef_sayac <= 0.0 or _hedef == null or not _hedef.savasiyor() \
					or _hedef.govde.global_position.distance_to(yuva_k) > yaricap + 2.5:
				_hedef = _hedef_sec(yaricap, yuva_k)
				_hedef_sayac = randf_range(0.3, 0.7)
			if _hedef == null:
				yon = _yuvaya_git(yuva_k, delta)
				h = _yuva_hizi(yuva_k) * birlik.hiz_carpani()
				# Kalkan duvarı: yerindeki asker kalkanını kaldırır (önden gelen okları tutar)
				if birlik.duzen == Birlik.Duzen.KALKAN_DUVARI and savasci.kalkan:
					if savasci.durum == Savasci.Durum.BOSTA:
						savasci.blok_baslat(Savasci.Yon.TEPE)
				elif savasci.durum == Savasci.Durum.BLOK and savasci.tehdit_bul(savasci.menzil + 1.2) == null:
					savasci.blok_birak()
		if _hedef != null:
			yon = _dovus(delta)
			# Kuşatma: hedef surun üstünde ya da ardındaysa merdivene/kapıya yönel
			if Dunya.kusatma != "" and Dunya.taraf(global_position) != Dunya.taraf(_hedef.govde.global_position):
				yon = Dunya.kusatma_yolu(global_position, _hedef.govde.global_position)
				_yuz(yon, delta)

	yon += _ayrilma()
	yon = yon.limit_length(1.0)
	if savasci.durum != Savasci.Durum.BOSTA:
		h *= 0.45
	if savasci.durum == Savasci.Durum.SERSEM:
		h *= 0.3 / 0.45
	var itme := savasci.itme_hizi(delta)
	velocity.x = yon.x * h + itme.x
	velocity.z = yon.z * h + itme.z
	move_and_slide()
	global_position = Dunya.engelden_cik(global_position, 0.35)

func _yuz(yon: Vector3, delta: float) -> void:
	if yon.length_squared() > 0.01:
		rotation.y = rotate_toward(rotation.y, atan2(-yon.x, -yon.z), donus_hizi * delta)

## Saftaki yerine yürü; vardığında cepheye dön.
func _yuvaya_git(yuva_k: Vector3, delta: float) -> Vector3:
	var ara := yuva_k - global_position
	ara.y = 0
	var m := ara.length()
	if m < 0.35:
		_yuz(birlik.ileri(), delta)
		return Vector3.ZERO
	if m > 3.0:
		_yuz(ara, delta)
	else:
		_yuz(birlik.ileri(), delta)
	return ara / m * clampf(m, 0.0, 1.0)

func _yuva_hizi(yuva_k: Vector3) -> float:
	var m := global_position.distance_to(yuva_k)
	# Uzaktaysa koş, yakındaysa safla birlikte yürü.
	return hiz if m > 3.0 else maxf(1.7, birlik.ilerleme_hizi + 0.4)

## Hedefle dövüş: yaklaş, mesafeyi koru, yanlara kay, savun ve saldır.
func _dovus(delta: float) -> Vector3:
	var yon := Vector3.ZERO
	var ara := _hedef.govde.global_position - global_position
	ara.y = 0
	var mesafe := ara.length()
	var hedefe := ara / mesafe if mesafe > 0.01 else -global_transform.basis.z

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
	return yon

## Kaçan asker: en yakın düşmandan uzaklaş, kendi tarafının arkasına koş.
static func kacis_yonu(govde: Node3D, s: Savasci) -> Vector3:
	var geri := Vector3(0, 0, 1.0 if s.takim == 0 else -1.0)
	var uzak := Vector3.ZERO
	for d in s.rakipler():
		if not d.savasiyor():
			continue
		var a := govde.global_position - d.govde.global_position
		a.y = 0
		var m := a.length()
		if m < 8.0 and m > 0.01:
			uzak += a / m * (8.0 - m) / 8.0
	return (geri + uzak * 1.5).normalized()

var _tehdit_tik := randi() % 2

func _savunma(delta: float) -> void:
	# Tehdit taraması iki fizik adımında bir (tepki süresi zaten ~0.2 sn)
	_tehdit_tik += 1
	var t: Savasci = _tehdit
	if _tehdit_tik % 2 == 0 or (_tehdit != null and not _tehdit.canli()):
		t = savasci.tehdit_bul(savasci.menzil + 1.2)
	if t != _tehdit or (t != null and t.durum == Savasci.Durum.KALDIR and t.durum_suresi < delta * 2.5 and _tehdit_sure > delta * 3.0):
		_tehdit = t
		_tehdit_karar = false
		_tehdit_sure = 0.0
	if _tehdit == null:
		return
	_tehdit_sure += delta
	if not _tehdit_karar and _tehdit_sure >= tepki_suresi:
		_tehdit_karar = true
		var beceri := blok_becerisi
		if birlik != null and birlik.duzen == Birlik.Duzen.KALKAN_DUVARI and savasci.kalkan:
			beceri = minf(0.9, beceri + 0.15)
		var bloklasin := randf() < beceri
		if savasci.durum == Savasci.Durum.KALDIR and randf() < 0.5:
			bloklasin = false  # kendi saldırısına devam etmeyi seçti
		if bloklasin:
			if savasci.durum == Savasci.Durum.BLOK and savasci.durum_suresi > 1.0 and randf() < 0.5:
				# Kalkanı hep kalkık tutan, darbe anında yeniden toplanır (kusursuz blok şansı)
				savasci.blok_birak()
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
	# Kusursuz bloktan sonra becerili asker hemen karşı saldırır
	if savasci.karsi_firsat > 0.0 and savasci.durum == Savasci.Durum.BLOK and randf() < blok_becerisi:
		savasci.blok_birak()
		_saldiri_bekleme = 0.0
	# Tehdit geçtiyse bloğu bırak ve karşı saldırıya hazırlan
	if savasci.durum == Savasci.Durum.BLOK and (_tehdit == null or _tehdit.durum == Savasci.Durum.TOPARLAN or _tehdit.durum == Savasci.Durum.SERSEM):
		savasci.blok_birak()
		_saldiri_bekleme = minf(_saldiri_bekleme, randf_range(0.05, 0.3))
	_saldiri_bekleme -= delta * saldirganlik
	if _saldiri_bekleme > 0.0 or savasci.durum != Savasci.Durum.BOSTA:
		return
	if mesafe > savasci.menzil + 0.6:
		return
	# Yorgunken soluklan (karşı saldırı fırsatı hariç)
	if savasci.dayaniklilik < 25.0 and savasci.karsi_firsat <= 0.0 and randf() < 0.75:
		_saldiri_bekleme = randf_range(0.4, 0.9)
		return
	# Kalkanının arkasına saklanan rakibe ara sıra tekme
	if _hedef != null and _hedef.durum == Savasci.Durum.BLOK and _hedef.durum_suresi > 0.4 \
			and mesafe < 1.5 and savasci.kume == "" and randf() < 0.35:
		savasci.tekme()
		_saldiri_bekleme = randf_range(1.2, 2.2)
		return
	savasci.saldiri_baslat(Savasci.Yon.DURT if randf() < durt_tercihi else randi() % 4)
	_tutma = randf_range(0.35, 0.8)
	_saldiri_bekleme = randf_range(1.0, 2.4)

## merkezden en fazla `yaricap` uzaktaki en yakın (savaşan veya kaçan) düşman.
func _ic_garnizon() -> bool:
	return not Dunya.kapi_kirik and birlik != null and birlik.has_meta("garnizon")

func _hedef_sec(yaricap: float, merkez: Vector3) -> Savasci:
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	var ic := _ic_garnizon()
	# Yarıçaplı seçimde ızgara aynı sırayla üst küme verir (rastgele sayı yalnız
	# yarıçap içindekiler için çekildiğinden sıra korunur).
	var adaylar := savasci.rakipler() if yaricap == INF else Savasci.yakindakiler(merkez, yaricap)
	for s in adaylar:
		if s.takim == savasci.takim or not s.canli():
			continue
		if ic and (s.kaciyor or Dunya.taraf(s.govde.global_position) != 2):
			continue
		if yaricap < INF and s.govde.global_position.distance_to(merkez) > yaricap:
			continue
		var puan := global_position.distance_to(s.govde.global_position) + randf_range(0.0, 2.0)
		if Dunya.kusatma != "" and Dunya.taraf(global_position) != Dunya.taraf(s.govde.global_position):
			puan += 25.0
		if s.kaciyor:
			puan += 4.0
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

## İtişme kuvveti her karede değil, 3 fizik adımında bir hesaplanır (telefonda işlemci yükü).
var _ayr_onbellek := Vector3.ZERO
var _ayr_tik := randi() % 3

func _ayrilma() -> Vector3:
	_ayr_tik += 1
	if _ayr_tik % 3 != 0:
		return _ayr_onbellek
	_ayr_onbellek = _ayrilma_hesap()
	return _ayr_onbellek

func _ayrilma_hesap() -> Vector3:
	var it := Vector3.ZERO
	var merkez := global_position
	for s in Savasci.yakindakiler(merkez, 1.1):
		if s == savasci or not s.canli():
			continue
		var d := merkez - s.govde.global_position
		if absf(d.x) >= 1.1 or absf(d.z) >= 1.1:
			continue
		d.y = 0
		var m := d.length()
		if m < 1.1 and m > 0.001:
			it += d / m * (1.1 - m) * 1.5
	return it
