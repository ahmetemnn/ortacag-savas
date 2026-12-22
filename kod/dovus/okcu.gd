class_name Okcu
extends CharacterBody3D
## Okçu yapay zekâsı: öncelikli ve açık atış hattı olan düşmanı seçer, menzile girer, ok çeker, nişan alır
## (hedefin hareketini hesaba katarak) ve atar. Düşman fazla yaklaşırsa geri kaçar.
## Yakalanırsa kısa kılıçla kendini savunur, güvenli mesafede yeniden yayına döner.

enum Evre { HAZIR, CEK, NISAN, AT }

const CEKME_SURESI := 0.95  # "draw arrow" animasyonunun bitişi
const ATIS_SURESI := 0.55   # "aim recoil" sonrası toparlanma
const OK_HIZI := 40.0
const MENZIL := 55.0
const KACIS := 7.0
const KILIC_CEK := 3.25
const YAY_DON := 5.8
var kilicta := false
var _degisim := 0.0
var _guvenli := 0.0
var _savunma_bekle := 0.0
var _tehlike: Savasci

var savasci: Savasci
var gorsel: AskerGorsel
var hiz := 3.8
var isabet := 0.5  # 0..1, nişan sapmasını belirler
var evre := Evre.HAZIR
var evre_suresi := 0.0

var _hedef: Savasci
var _hedef_sayac := 0.0
var _nisan_suresi := 0.8
var _bekleme := 0.0
var sadak := 1.0  # 0..1; ok azaldıkça okçu atışları seyreltir
var birlik: Birlik
var yuva := 0
var _ceset: CesetUyku  # OC-0029: ölü gövdenin fizik uykusu

static func olustur(takim: int, renk: Color, ad: String, beceri: float) -> Okcu:
	var o := Okcu.new()
	o.name = ad
	var sekil := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new(); kapsul.radius = 0.33; kapsul.height = 1.75
	sekil.shape = kapsul
	sekil.position.y = 0.88
	o.add_child(sekil)

	o.savasci = Savasci.new()
	o.savasci.takim = takim
	o.savasci.ad = ad
	o.savasci.tur_adi = "Okçu"
	o.savasci.azami_can = 70.0
	o.savasci.menzil = 0.0
	o.savasci.kalkan = false
	o.savasci.hasar = lerpf(17.0, 24.0, clampf(beceri, 0.0, 1.0))
	o.add_child(o.savasci)

	o.gorsel = AskerGorsel.new()
	o.add_child(o.gorsel)
	o.gorsel.savasci = o.savasci
	o.gorsel.govde = o
	o.gorsel.kur("okcu", renk, 0.3)

	o.isabet = beceri
	o.hiz *= randf_range(0.9, 1.1)
	o._bekleme = randf_range(0.2, 2.0)  # hepsi aynı anda atmasın
	o.savasci.oldu.connect(func(_s): o.velocity = Vector3.ZERO; o.collision_layer = 0)
	o.savasci.hasar_aldi.connect(func(_a, _m): o._evre(Evre.HAZIR); o._bekleme = 0.4)
	return o

func _evre(e: int) -> void:
	evre = e
	evre_suresi = 0.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	if not savasci.canli() or (Savas.ornek != null and not Savas.ornek.savasiyor()):
		velocity.x = 0
		velocity.z = 0
		if not savasci.canli() or (Savas.ornek != null and Savas.ornek.bitti()):
			_evre(Evre.HAZIR)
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

	evre_suresi += delta
	_hedef_sayac -= delta
	if _hedef == null or not _hedef.canli() or _hedef_sayac <= 0.0:
		_hedef = _hedef_sec()
		_hedef_sayac = randf_range(0.8, 1.5) * savasci.zeka_tepki

	var yon := Vector3.ZERO
	var yakin := _en_yakin_dusman_mesafesi()
	_degisim = maxf(0.0, _degisim - delta)
	_savunma_bekle = maxf(0.0, _savunma_bekle - delta)
	_guvenli = _guvenli + delta if yakin > YAY_DON else 0.0
	if savasci.durum == Savasci.Durum.KALDIR:
		savasci.saldiri_birak()
	if not savasci.kaciyor and savasci.hareket_edebilir() and _degisim <= 0.0:
		if not kilicta and yakin <= KILIC_CEK:
			_silah_degistir(true)
		elif kilicta and _guvenli >= 1.2:
			_silah_degistir(false)
	var serbest := birlik == null or birlik.emir == Birlik.Emir.SALDIR
	var yuva_k := birlik.yuva_konumu(yuva) if birlik != null else global_position
	var yuvadan := Vector3(yuva_k.x - global_position.x, 0, yuva_k.z - global_position.z)
	if savasci.kaciyor:
		_evre(Evre.HAZIR)
		yon = Asker.kacis_yonu(self, savasci)
		rotation.y = rotate_toward(rotation.y, atan2(-yon.x, -yon.z), 6.0 * delta)
		_hedef = null
	elif savasci.durum == Savasci.Durum.SERSEM:
		pass
	elif kilicta:
		yon = _yakin_dovus(yakin)
	elif _degisim > 0.0:
		_evre(Evre.HAZIR)
	elif not serbest and yuvadan.length() > 1.2 and yakin >= kacis_mesafesi():
		# Emirle yer değiştir: atışı bırak, yuvaya git.
		_evre(Evre.HAZIR)
		yon = yuvadan.normalized()
		if Dunya.savunma and birlik.sur_hatti and (Dunya.taraf(global_position) == 2 or global_position.z < Dunya.SUR_Z - 2.05):
			yon = Dunya.kusatma_yolu(global_position, Vector3(yuva_k.x, Dunya.SUR_H, yuva_k.z))
	elif yakin < kacis_mesafesi():
		# Kılıçlı düşman yaklaştı: atışı bırak, geri kaç (yüzü düşmana dönük).
		_evre(Evre.HAZIR)
		if _tehlike != null:
			var uzak := global_position - _tehlike.govde.global_position
			uzak.y = 0
			yon = uzak.normalized()
	elif _hedef != null:
		var ara := _hedef.govde.global_position - global_position
		ara.y = 0
		var mesafe := ara.length()
		if mesafe > MENZIL * Savas.gorus_orani() and evre == Evre.HAZIR:
			if serbest:
				yon = ara / mesafe
		else:
			_atis_dongusu(delta)

	var bak := _tehlike if kilicta or yakin < kacis_mesafesi() else _hedef
	if bak != null and not savasci.kaciyor:
		var ara := bak.govde.global_position - global_position
		if yon.length_squared() > 0.01 and evre == Evre.HAZIR and yakin >= kacis_mesafesi() and yuvadan.length() > 3.0:
			ara = yon  # uzun yürüyüşte gittiği yöne baksın
		var istenen := atan2(-ara.x, -ara.z)
		rotation.y = rotate_toward(rotation.y, istenen, 4.0 * delta)

	yon += _ayrilma()
	yon = yon.limit_length(1.0)
	var h := hiz if evre == Evre.HAZIR else 0.0
	if savasci.kaciyor:
		h = hiz * 1.1
	if kilicta and not savasci.kaciyor:
		h *= 0.62
	if savasci.durum == Savasci.Durum.SERSEM:
		h *= 0.3
	var itme := savasci.itme_hizi(delta)
	velocity.x = yon.x * h + itme.x
	velocity.z = yon.z * h + itme.z
	move_and_slide()
	global_position = Dunya.engelden_cik(global_position, 0.35)

func _atis_dongusu(delta: float) -> void:
	match evre:
		Evre.HAZIR:
			_bekleme -= delta
			if _bekleme <= 0.0:
				_evre(Evre.CEK)
		Evre.CEK:
			if evre_suresi >= CEKME_SURESI:
				_nisan_suresi = randf_range(0.35, 1.0) * savasci.zeka_tepki
				_evre(Evre.NISAN)
		Evre.NISAN:
			if evre_suresi >= _nisan_suresi:
				_ok_at()
				_evre(Evre.AT)
		Evre.AT:
			if evre_suresi >= ATIS_SURESI:
				_bekleme = randf_range(0.6, 1.6) / savasci.zeka_saldirganlik + (1.0 - sadak) * 2.5
				_evre(Evre.HAZIR)

func _ok_at() -> void:
	if _hedef == null or not _hedef.canli():
		return
	if Savas.gorus_orani() < 1.0 and global_position.distance_to(_hedef.govde.global_position) > MENZIL * Savas.gorus_orani():
		return
	var ileri := -global_transform.basis.z
	var cikis := global_position + Vector3.UP * 1.45 + ileri * 0.6
	var hedef_govde := _hedef.govde as CharacterBody3D
	var hedef_nokta := hedef_govde.global_position + Vector3.UP * 1.15
	# Hedefin hareketini öngör
	var sure := cikis.distance_to(hedef_nokta) / OK_HIZI
	if hedef_govde != null:
		var v := hedef_govde.velocity
		v.y = 0
		hedef_nokta += v * sure * randf_range(0.6, 1.1)
	hedef_nokta -= Ok.ruzgar(get_parent()) * (0.5 * sure * sure * savasci.zeka_beceri(isabet, savasci.zeka_isabet))
	var ilk := Okcu.balistik_hiz(cikis, hedef_nokta, OK_HIZI)
	# Beceriye bağlı sapma
	var sapma := lerpf(3.5, 0.9, savasci.zeka_beceri(isabet, savasci.zeka_isabet))
	ilk = ilk.rotated(Vector3.UP, deg_to_rad(randfn(0.0, sapma)))
	var yan := ilk.cross(Vector3.UP).normalized()
	ilk = ilk.rotated(yan, deg_to_rad(randfn(0.0, sapma * 0.7)))
	if not _atis_hatti(cikis, ilk, hedef_nokta):
		_hedef_sayac = 0.0
		return
	var kok := get_parent()
	Ok.at(kok, cikis, ilk, savasci, 30.0)
	Ses.cal("yay", cikis)

## Verilen hızla hedefe ulaşmak için gereken ilk hız (düşük açılı yörünge).
static func balistik_hiz(bas: Vector3, hedef: Vector3, v: float) -> Vector3:
	var ara := hedef - bas
	var yatay := Vector3(ara.x, 0, ara.z)
	var d := yatay.length()
	var h := ara.y
	var g := Ok.YERCEKIMI
	var kok := v * v * v * v - g * (g * d * d + 2.0 * h * v * v)
	var aci: float
	if kok < 0.0 or d < 0.01:
		aci = deg_to_rad(45.0)  # menzil dışı: en uzağa at
	else:
		aci = atan((v * v - sqrt(kok)) / (g * d))
	var yon := yatay.normalized() if d > 0.01 else Vector3.FORWARD
	return yon * cos(aci) * v + Vector3.UP * sin(aci) * v

## Atış yolunu dört parçalı parabolle yaklaşık denetle. Dost ateşi kapalı
## olsa bile dost birliğinin içinden atış yapmamaya çalışır.
func _atis_hatti(bas: Vector3, ilk: Vector3, hedef: Vector3) -> bool:
	var yatay := Vector2(hedef.x - bas.x, hedef.z - bas.z)
	var hiz2 := Vector2(ilk.x, ilk.z)
	var sure := yatay.length() / maxf(0.01, hiz2.length())
	var ivme := Vector3.DOWN * Ok.YERCEKIMI + Ok.ruzgar(get_parent())
	var uzay := get_world_3d().direct_space_state
	var p := bas
	for i in range(1, 5):
		var t := sure * float(i) / 4.0
		var q := bas + ilk * t + ivme * (0.5 * t * t)
		var uzunluk := p.distance_to(q)
		if uzunluk < 0.001:
			continue
		if not Ok.kati_engel(uzay, p, q).is_empty():
			return false
		var yon := (q - p) / uzunluk
		for s in Savasci.yakindakiler((p + q) * 0.5, uzunluk * 0.5 + 2.0):
			if s == savasci or s.takim != savasci.takim or not s.canli():
				continue
			var g := s.govde.global_position
			if Ok._giris(p, yon, g + Vector3.UP * s.govde_alt, g + Vector3.UP * s.govde_ust, s.govde_yaricap) <= uzunluk:
				return false
		p = q
	return true

func _hedef_sec() -> Savasci:
	var adaylar: Array[Savasci] = []
	var puanlar: Array[float] = []
	for s in savasci.rakipler():
		if not s.canli():
			continue
		var puan := global_position.distance_to(s.govde.global_position)
		if birlik != null and s == birlik.odak_hedefi():
			puan -= 200.0
		if s.kaciyor:
			puan += 20.0
		elif s.govde is Okcu:
			puan -= 8.0
		elif s.binek_canli():
			puan -= 4.0
		# Yalnız en iyi dört adayda pahalı fizik sorgusu yap.
		var i := puanlar.bsearch(puan)
		if i < 4:
			puanlar.insert(i, puan)
			adaylar.insert(i, s)
			if adaylar.size() > 4:
				adaylar.pop_back()
				puanlar.pop_back()
	if adaylar.is_empty():
		return null
	var bas := global_position + Vector3.UP * 1.45
	for s in adaylar:
		var hedef := s.govde.global_position + Vector3.UP * 1.15
		if bas.distance_to(hedef) <= MENZIL * Savas.gorus_orani() and _atis_hatti(bas, balistik_hiz(bas, hedef, OK_HIZI), hedef):
			return s
	# Açık hedef yoksa yaklaşmayı sürdür. Atış anında hat yeniden denetlenir.
	return adaylar[0]

var _yakin_tik := randi() % 3

func kacis_mesafesi() -> float:
	var yarali := savasci.can / maxf(1.0, savasci.azami_can) <= 0.28
	return KACIS * savasci.zeka_tehdit * (1.35 if yarali else 1.0)

func _en_yakin_dusman_mesafesi() -> float:
	_yakin_tik += 1
	if _yakin_tik % 3 == 0 or (_tehlike != null and not _tehlike.savasiyor()):
		_tehlike = null
		var en := INF
		for s in savasci.rakipler():
			if not s.savasiyor():
				continue
			var p := s.govde.global_position
			if absf(p.y - global_position.y) > 2.1:
				continue  # Surun altında duran düşman okçuyu surdan indirmesin.
			var d := global_position.distance_squared_to(p)
			if d < en:
				en = d
				_tehlike = s
	return global_position.distance_to(_tehlike.govde.global_position) if _tehlike != null else INF

func _silah_degistir(kilic: bool) -> void:
	kilicta = kilic
	_degisim = 0.38 if kilic else 0.55
	_guvenli = 0.0
	_bekleme = 0.25
	_evre(Evre.HAZIR)
	savasci.blok_birak()
	savasci.menzil = 1.48 if kilic else 0.0
	if gorsel != null:
		gorsel.yay_kus(not kilic)

func _yakin_dovus(mesafe: float) -> Vector3:
	if _tehlike == null:
		savasci.blok_birak()
		return Vector3.ZERO
	var ara := _tehlike.govde.global_position - global_position
	ara.y = 0.0
	var yon := ara.normalized()
	if _degisim > 0.0:
		return -yon * 0.55
	if mesafe > KILIC_CEK + 0.4:
		savasci.blok_birak()
		return -yon * 0.82
	var karsida := (-global_transform.basis.z).dot(yon) > 0.78
	if savasci.durum == Savasci.Durum.BLOK and savasci.durum_suresi > 0.42:
		savasci.blok_birak()
	if karsida and savasci.durum == Savasci.Durum.BOSTA and _savunma_bekle <= 0.0:
		if _tehlike.durum == Savasci.Durum.KALDIR and mesafe < 2.6 and randf() < savasci.zeka_beceri(isabet, savasci.zeka_blok):
			savasci.blok_baslat(Savasci.dogru_blok(_tehlike.yon))
			_savunma_bekle = 0.55
		elif mesafe < 1.78 and not savasci.yorgun():
			savasci.saldiri_baslat(Savasci.Yon.DURT if randf() < 0.5 else Savasci.Yon.SAG)
			_savunma_bekle = randf_range(1.1, 1.7)
		else:
			_savunma_bekle = 0.18
	if mesafe < 1.0 or savasci.yorgun():
		return -yon * 0.75
	return yon * 0.7 if mesafe > 1.4 else Vector3.ZERO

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
	for s in Savasci.yakindakiler(merkez, 1.2):
		if s == savasci or not s.canli():
			continue
		var d := merkez - s.govde.global_position
		if absf(d.y) > 1.8 or absf(d.x) >= 1.2 or absf(d.z) >= 1.2:
			continue
		d.y = 0
		var m := d.length()
		if m < 1.2 and m > 0.001:
			it += d / m * (1.2 - m) * 1.5
	return it.limit_length(1.5)
