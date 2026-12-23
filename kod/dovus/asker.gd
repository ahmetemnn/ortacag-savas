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

var _cekilme_suresi := 0.0
var _cekilme_bekle := 0.0
var _cekilme_ara := 0.0
var _cekilme_yon := Vector3.ZERO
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
static var tutma_yaricapi := 6.0

var durt_tercihi := 0.0
## OC-0030 · Yol düzeltmesi (testler kapatıp eski davranışla karşılaştırır).
static var yol_duzeltme := true
## Kapı açıklığı ±3,2 m. Kapsül (0,35 m) ve pay düşülünce askerin kapıya girdiği şerit.
const GECIT_SERIDI := 2.6
var _ceset: CesetUyku  # OC-0029: ölü gövdenin fizik uykusu

## Silah sınıfının dövüş değerleri (yapay zekâ ve oyuncu ortak kullanır).
static func sinif_uygula(s: Savasci, sinif: String) -> void:
	s.silah_sinifi = sinif
	match sinif:
		"topuz":
			s.hasar = 36.0
			s.menzil = 1.65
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
	a.savasci.tur_adi = {"topuz": "Topuzlu", "balta": "Baltalı", "mizrak": "Mızraklı", "iki_elli": "İki elli kılıçlı"}.get(sinif, "Kılıçlı")
	sinif_uygula(a.savasci, sinif)
	if model_adi == "sovalye":
		a.savasci.koruma = {"govde": 0.105, "bas": 0.09, "eldiven": 0.05, "bacak": 0.06}
		a.savasci.zirh_malzeme = {"govde": "levha", "bas": "levha", "eldiven": "zincir", "bacak": "zincir"}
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
	var geri := yarali_cekilme(delta)
	if savasci.kaciyor:
		yon = Asker.kacis_yonu(self, savasci)
		_yuz(yon, delta)
		h *= 1.1
	elif geri != Vector3.ZERO:
		yon = geri
		_yuz(-geri, delta)
		h *= 0.85
	elif has_meta("koc") and Dunya.koc != null and not Dunya.kapi_kirik:
		# Koçbaşı ekibi: kapı kırılana kadar koçu iter
		var i: int = get_meta("koc")
		var yer: Vector3 = Dunya.koc.position + Vector3(-1.7 if i % 2 == 0 else 1.7, 0, 0.8 + float(i / 2) * 1.6)
		var a := yer - global_position
		a.y = 0
		if a.length() > 0.3:
			yon = a.normalized() * clampf(a.length(), 0.3, 1.0)
		_yuz(Vector3(0, 0, -1), delta)
	elif has_meta("arac") and KusatmaAraci.gorev_yeri(self).is_finite():
		var a := KusatmaAraci.gorev_yeri(self) - global_position
		a.y = 0
		if a.length() > 0.3:
			yon = a.normalized() * clampf(a.length(), 0.3, 1.0)
		_yuz(Vector3(0, 0, -1), delta)
	else:
		# İç garnizon kapalı kapının önündeki düşmanın peşinden merdivene koşmaz.
		var kisit := _bolge_kisiti()
		if kisit >= 0 and _hedef != null and _hedef.savasiyor() and not _bolgede(_hedef, kisit):
			_hedef = null
		var serbest := birlik == null or birlik.emir == Birlik.Emir.SALDIR
		if serbest:
			_hedef_sayac -= delta
			if _hedef == null or not _hedef.savasiyor() or _hedef_sayac <= 0.0:
				_hedef = _hedef_sec(INF, global_position)
				_hedef_sayac = randf_range(0.6, 1.2) * savasci.zeka_tepki
		else:
			# Saf düzeni: yalnızca yuvanın yakınındaki düşmanla dövüş.
			var yuva_k := birlik.yuva_konumu(yuva)
			# Tutan saf komşusuna yardım eder ama hattı bırakmaz
			var yaricap := 6.0 if birlik.emir == Birlik.Emir.ILERLE else tutma_yaricapi
			_hedef_sayac -= delta
			if _hedef_sayac <= 0.0 or _hedef == null or not _hedef.savasiyor() \
					or _hedef.govde.global_position.distance_to(yuva_k) > yaricap + 2.5:
				_hedef = _hedef_sec(yaricap, yuva_k)
				_hedef_sayac = randf_range(0.3, 0.7) * savasci.zeka_tepki
			if _hedef == null:
				yon = _yuvaya_git(yuva_k, delta)
				var gecit := _sur_yolu(yuva_k)
				if gecit != Vector3.ZERO:
					yon = gecit
					_yuz(yon, delta)
				h = _yuva_hizi(yuva_k) * birlik.hiz_carpani()
				# Kalkan duvarı: yerindeki asker kalkanını kaldırır (önden gelen okları tutar)
				if birlik.kalkan_duzeni() and savasci.kalkan:
					if savasci.durum == Savasci.Durum.BOSTA:
						savasci.blok_baslat(Savasci.Yon.TEPE)
				elif savasci.durum == Savasci.Durum.BLOK and savasci.tehdit_bul((savasci.menzil + 1.2) * savasci.zeka_tehdit) == null:
					savasci.blok_birak()
		if _hedef != null:
			yon = _dovus(delta)
			# Kuşatma: hedef surun üstünde ya da ardındaysa merdivene/kapıya yönel
			if Dunya.kusatma != "" and (Dunya.taraf(global_position) != Dunya.taraf(_hedef.govde.global_position) \
					or Dunya.sur_gecisi(global_position, _hedef.govde.global_position)):
				yon = Dunya.kusatma_yolu(global_position, _hedef.govde.global_position)
				if Dunya.savunma and savasci.takim == 1 and Savas.ornek != null and not Savas.ornek.surdan_in and global_position.z < Dunya.SUR_Z + 0.8 \
						and Dunya.taraf(global_position) == 1 and Dunya.taraf(_hedef.govde.global_position) == 2:
					yon = Vector3.ZERO  # tek tek atlama, arkadaşlarını bekle
				_yuz(yon, delta)

	var tutuyor := not savasci.kaciyor and birlik != null and birlik.emir == Birlik.Emir.TUT and not birlik.kanat \
			and Vector2(velocity.x, velocity.z).length_squared() < 2.6
	savasci.durus(tutuyor, not tutuyor and not savasci.kaciyor and geri == Vector3.ZERO and yon.length_squared() > 0.6 and savasci.durum == Savasci.Durum.BOSTA and h > 2.6, delta)
	yon += _ayrilma()
	yon = yon.limit_length(1.0)
	if savasci.durum != Savasci.Durum.BOSTA:
		h *= 0.45 * savasci.saldiri_hareket_carpani()
	if savasci.durum == Savasci.Durum.SERSEM:
		h *= 0.3 / 0.45
	var itme := savasci.itme_hizi(delta)
	velocity.x = yon.x * h + itme.x
	velocity.z = yon.z * h + itme.z
	move_and_slide()
	global_position = Dunya.engelden_cik(global_position, 0.35)

## Yaralı, serbest piyade kısa süre mesafe açar; bozgun değildir.
## Düzen/koçbaşı, eğitim, turnuva ve kuşatma görevleri bozulmaz.
func yarali_cekilme(delta: float) -> Vector3:
	if savasci.kaciyor or not savasci.canli() or Dunya.kusatma != "" or has_meta("koc") or (birlik != null and birlik.emir != Birlik.Emir.SALDIR) or (Savas.ornek != null and (Savas.ornek.kurulum.get("egitim", false) or Savas.ornek.kurulum.get("turnuva", false))):
		_cekilme_suresi = 0.0
		return Vector3.ZERO
	if _cekilme_suresi > 0.0:
		_cekilme_suresi = maxf(0.0, _cekilme_suresi - delta)
		return _cekilme_yon
	_cekilme_bekle = maxf(0.0, _cekilme_bekle - delta)
	_cekilme_ara = maxf(0.0, _cekilme_ara - delta)
	if _cekilme_bekle > 0.0 or _cekilme_ara > 0.0 or savasci.can / maxf(1.0, savasci.azami_can) > 0.28 or not savasci.hareket_edebilir():
		return Vector3.ZERO
	_cekilme_ara = 0.5
	var uzak := Vector3.ZERO
	for rakip in Savasci.yakindakiler(global_position, 5.0):
		if rakip.takim == savasci.takim or not rakip.savasiyor():
			continue
		var ara := global_position - rakip.govde.global_position
		if absf(ara.y) > 2.0:
			continue
		ara.y = 0
		var d := ara.length()
		if d > 0.01 and d < 5.0:
			uzak += ara.normalized() * (5.0 - d)
	if uzak.length_squared() < 0.01:
		return Vector3.ZERO
	_cekilme_yon = uzak.normalized()
	_cekilme_suresi = 2.0
	_cekilme_bekle = 8.0
	if savasci.kalkan and savasci.durum == Savasci.Durum.BOSTA:
		savasci.blok_baslat(Savasci.Yon.TEPE)
	return _cekilme_yon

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

## OC-0030 · Yuva surun öbür yanındaysa `_yuvaya_git` düz çizgisi kapı kulesine veya
## sura dayanır ve asker orada takılı kalır (ilerleme emrinde kapıdan geçemeyen yan
## sıralar). Yerdeki asker hedefle dövüşte kullanılan açık kapı veya gedik yolunu izler.
## Sur üstündeki muhafızlar, kapalı geçit ve merdiven yolları eski davranışta kalır.
##
## Merdiven ve kuşatma kulesi rampalarının altı boştur (çarpışma yalnız rampa levhası
## ve siperler). Düz yürüyen asker rampanın altına girip alçalan tavana sıkışıyordu:
## rampanın altındaki asker yana çıkar. Rampaya çıkmış ve yuvası surun ardında olan
## asker kapıya dönüp sipere dayanmak yerine mazgal aralığına ortalanarak çıkar
## (rampa koridoru ±1,2 m, mazgal aralığı ±1,1 m; siper boyunca kayan asker köşeye
## takılıyordu).
func _sur_yolu(yuva_k: Vector3) -> Vector3:
	if not yol_duzeltme or Dunya.kusatma == "":
		return Vector3.ZERO
	var p := global_position
	if Dunya.savunma and birlik != null and birlik.sur_hatti:
		# Aşağı düşen sur askeri merdivenden yerine döner
		return Dunya.kusatma_yolu(p, Vector3(yuva_k.x, Dunya.SUR_H, yuva_k.z)) if Dunya.taraf(p) == 2 or p.z < Dunya.SUR_Z - 2.05 else Vector3.ZERO
	var y := Vector3(yuva_k.x, 0.0, yuva_k.z)
	var on_yuz := Dunya.SUR_Z + 2.0
	var acik := Dunya.kapi_kirik or Dunya.gedik
	if p.z > on_yuz - 1.0 and p.z < on_yuz + Dunya.MERDIVEN_L:
		for lx: float in Dunya.MERDIVENLER:
			if absf(p.x - lx) >= 1.55 or not Dunya.cikis_acik(lx):
				continue
			if p.y > 0.4:
				if acik and Dunya.taraf(y) == 2:
					return Vector3(clampf((lx - p.x) * 2.0, -0.4, 0.4), 0, -1).normalized()
			elif p.z < on_yuz + 5.2 and not (absf(y.x - lx) < 1.55 and y.z > on_yuz and y.z < on_yuz + 5.2):
				return Vector3(1.0 if p.x >= lx else -1.0, 0, 0)
			break
	if not acik:
		return Vector3.ZERO
	var tp := Dunya.taraf(p)
	if tp == 1 or Dunya.taraf(y) == tp:
		return Vector3.ZERO
	if tp == 3 or (tp == 2 and Dunya.taraf(y) == 3):
		return Dunya.kusatma_yolu(p, y)
	if tp == 2 and not Dunya.kapi_kirik:
		return Vector3.ZERO
	var gedikten := Dunya.gedik_seridi(p) < INF
	if tp == 0 and not Dunya.kapi_kirik and not gedikten:
		return Vector3.ZERO  # yalnız merdiven kalır: eski davranış
	if tp == 2 or gedikten:
		return Dunya.kusatma_yolu(p, y)
	# Dışarıdan kapıya: kapı kuleleri surun önüne 2,4 m taşar. Kulenin yanındaki
	# cebe düşen asker önce kule hizasının önüne çıkar, sonra kapı ağzına ve şeride girer.
	# Merdiven ve kuşatma kulesinin (x = ±13, rampa ayağı z = -18,5) dışındaki asker
	# önce rampa ayaklarının önüne çıkar, oradan kapı ağzına yürür.
	var on := Dunya.SUR_Z + 4.4  # kapı kulesi ön yüzü (z = -22,6)
	var dis := Dunya.SUR_Z + 2.0 + Dunya.MERDIVEN_L + 2.0  # rampa ayaklarının önü (z = -16,5)
	var sx := signf(p.x)
	var a: Vector3
	if absf(p.x) <= GECIT_SERIDI:
		a = Vector3(clampf(p.x, -GECIT_SERIDI + 0.4, GECIT_SERIDI - 0.4), 0, Dunya.SUR_Z - 4.0) - p
	elif absf(p.x) < 9.5:
		if p.z < on + 0.9:
			a = Vector3(-sx * 0.3, 0, 1)
		else:
			a = Vector3(sx * (GECIT_SERIDI - 0.6), 0, on + 1.6) - p
	elif p.z < dis - 0.3:
		a = Vector3(-sx * 0.3, 0, 1)
	else:
		a = Vector3(sx * 8.5, 0, dis) - p
	a.y = 0
	return a.normalized() if a.length_squared() > 0.0001 else Vector3.ZERO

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
	var geri := Vector3(0, 0, 1.0 if (s.takim == 0) != Dunya.savunma else -1.0)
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

## Sahte hamle: becerisi düşük asker gardını o yönde kaldırıp öylece bekler, usta asker boşluğu görüp vurur.
func sahteye_kapil(yapan: Savasci) -> void:
	if savasci.durum not in [Savasci.Durum.BOSTA, Savasci.Durum.BLOK] or yapan != _hedef and yapan != _tehdit:
		return
	var beceri := savasci.zeka_beceri(blok_becerisi, savasci.zeka_blok)
	if randf() < 0.85 - 0.75 * beceri:
		savasci.blok_baslat(Savasci.dogru_blok(yapan.yon))
		savasci.aldandi = Savasci.ALDANMA_SURESI
		_tehdit = null  # toparlanınca yeni vuruşu baştan değerlendirsin
		_tehdit_karar = false
		_tehdit_sure = 0.0
	else:
		savasci.blok_birak()
		_saldiri_bekleme = minf(_saldiri_bekleme, 0.15)

func _savunma(delta: float) -> void:
	if savasci.aldandi > 0.0:
		return
	# Tehdit taraması iki fizik adımında bir (tepki süresi zaten ~0.2 sn)
	_tehdit_tik += 1
	var t: Savasci = _tehdit
	if _tehdit_tik % 2 == 0 or (_tehdit != null and not _tehdit.canli()):
		t = savasci.tehdit_bul((savasci.menzil + 1.2) * savasci.zeka_tehdit)
	if t != _tehdit or (t != null and t.durum == Savasci.Durum.KALDIR and t.durum_suresi < delta * 2.5 and _tehdit_sure > delta * 3.0):
		_tehdit = t
		_tehdit_karar = false
		_tehdit_sure = 0.0
	if _tehdit == null:
		return
	_tehdit_sure += delta
	if not _tehdit_karar and _tehdit_sure >= tepki_suresi * savasci.zeka_tepki:
		_tehdit_karar = true
		var beceri := savasci.zeka_beceri(blok_becerisi, savasci.zeka_blok)
		if birlik != null and birlik.kalkan_duzeni() and savasci.kalkan:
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
	if savasci.aldandi > 0.0:
		return
	# Kusursuz bloktan sonra becerili asker hemen karşı saldırır
	if savasci.karsi_firsat > 0.0 and savasci.durum == Savasci.Durum.BLOK and randf() < savasci.zeka_beceri(blok_becerisi, savasci.zeka_blok):
		savasci.blok_birak()
		_saldiri_bekleme = 0.0
	# Tehdit geçtiyse bloğu bırak ve karşı saldırıya hazırlan
	if savasci.durum == Savasci.Durum.BLOK and (_tehdit == null or _tehdit.durum == Savasci.Durum.TOPARLAN or _tehdit.durum == Savasci.Durum.SERSEM):
		savasci.blok_birak()
		_saldiri_bekleme = minf(_saldiri_bekleme, randf_range(0.05, 0.3))
	_saldiri_bekleme -= delta * saldirganlik * savasci.zeka_saldirganlik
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

## Yalnız bu bölgedeki düşmanla ilgilenir: -1 serbest, 2 surun ardı, 3 iç avlu.
func _bolge_kisiti() -> int:
	if birlik != null and birlik.has_meta("ickale"):
		return 3
	return 2 if _ic_garnizon() else -1

## İç kapı kırılınca şehirdeki garnizon avluya girenlerle de ilgilenir.
func _bolgede(s: Savasci, kisit: int) -> bool:
	var t := Dunya.taraf(s.govde.global_position)
	return t == kisit or (kisit == 2 and t == 3 and Dunya.ic_kapi_kirik)

func _hedef_sec(yaricap: float, merkez: Vector3) -> Savasci:
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	var kisit := _bolge_kisiti()
	# Yarıçaplı seçimde ızgara aynı sırayla üst küme verir (rastgele sayı yalnız
	# yarıçap içindekiler için çekildiğinden sıra korunur).
	var adaylar := savasci.rakipler() if yaricap == INF else Savasci.yakindakiler(merkez, yaricap)
	for s in adaylar:
		if s.takim == savasci.takim or not s.canli():
			continue
		if kisit >= 0 and (s.kaciyor or not _bolgede(s, kisit)):
			continue
		if yaricap < INF and s.govde.global_position.distance_to(merkez) > yaricap:
			continue
		var puan := global_position.distance_to(s.govde.global_position) + randf_range(0.0, 2.0)
		if birlik != null and s == birlik.odak_hedefi():
			puan -= 200.0
		if Dunya.kusatma != "" and Dunya.taraf(global_position) != Dunya.taraf(s.govde.global_position):
			puan += 25.0
		elif Dunya.kusatma != "" and Dunya.taraf(global_position) == 1 and Dunya.sur_merdiveni(global_position.x) != Dunya.sur_merdiveni(s.govde.global_position.x):
			# Karşı kule çok yakın görünse de önce inip yeniden tırmanmak gerekir.
			puan += 45.0
		if s.kaciyor:
			puan += 4.0 if not Dunya.ic_duzen else 60.0  # şehirde kaçanı kovalamak orduyu durdurmasın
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
		if absf(d.y) > 1.8 or absf(d.x) >= 1.1 or absf(d.z) >= 1.1:
			continue
		d.y = 0
		var m := d.length()
		if m < 1.1 and m > 0.001:
			it += d / m * (1.1 - m) * 1.5
	return it.limit_length(1.5)
