class_name Atli
extends CharacterBody3D
## Atlı asker. İki tür:
##  - HUCUM (süvari): düşman hattına dörtnala dalar, geçerken kılıç savurur, hızla
##    çarptığı yayaları devirir; hedefin ötesine geçip dönerek yeniden hücum eder.
##  - OKCU (atlı okçu): mesafeyi korur, düşmanın etrafında döner ve at üstünden ok atar.
## At modeli (CC0 Quaternius) iskeletli; binici atın sırt kemiğine bağlı olduğu için
## dörtnalda atla birlikte iner kalkar.

enum Tur { HUCUM, OKCU }

const AZAMI_HIZ := 9.5
const OKCU_HIZ := 7.0
const IVME := 5.0
const FREN := 9.0
const CIGNEME_HIZI := 5.0

var _acisal := 0.0
var _at_dinleniyor := false
var _yarali_cekilme := 0.0
var _yarali_bekle := 0.0
var _yarali_yon := Vector3.ZERO
var savasci: Savasci
var gorsel: AskerGorsel
var at: AtModeli
var eyer: Node3D
var tur := Tur.HUCUM
## Kargılı süvari: dörtnala mızrağını indirip saplar. Süvarilerin yarıya yakını taşır.
var kargili := false
var _kargi_sure := 0.0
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
var _olum_suresi := -1.0
var _kacis_yonu := Vector3.ZERO
var _donme_yonu := 1.0
var _bekleme := 0.0
var sadak := 1.0  # 0..1; atlı okçunun kalan oku
var _nisan := 0.6
var _model_adi := "paladin"
var _renk := Color.WHITE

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
	a.savasci.tur_adi = "Atlı okçu" if t == Tur.OKCU else "Süvari"
	a.savasci.azami_can = 150.0
	a.savasci.hasar = 44.0 * randf_range(0.9, 1.1)
	a.savasci.menzil = 2.5
	a.savasci.isabet_acisi = 150.0
	a.savasci.govde_alt = 0.3
	a.savasci.govde_ust = 2.75
	a.savasci.govde_yaricap = 0.6
	a.savasci.sersem_suresi *= 0.5
	a.add_child(a.savasci)

	a.at = AtModeli.olustur(renk)
	a.add_child(a.at)
	a.eyer = a.at.eyer
	a.at.profil_uygula("bozkir_ati" if t == Tur.OKCU else ("agir_savas_ati" if model_adi == "sovalye" else "hafif_savas_ati"))
	a.savasci.binek = a.at
	a.at.oldu.connect(a._at_oldu)
	a._model_adi = model_adi
	a._renk = renk

	a.gorsel = AskerGorsel.new()
	a.eyer.add_child(a.gorsel)
	a.gorsel.position = Vector3(0, -0.8, 0.05)
	a.gorsel.savasci = a.savasci
	a.gorsel.govde = a
	a.kargili = t == Tur.HUCUM and posmod(hash([ad, 143]), 100) < 45
	a.gorsel.kur("okcu" if t == Tur.OKCU else model_adi, renk, 0.3 if model_adi == "sovalye" else 0.15, false, "mizrak" if a.kargili else "kilic")
	a.gorsel.bindir()
	a.savasci.kalkan_kur(a.gorsel, 70.0 if t == Tur.HUCUM else 0.0)

	a.isabet = beceri
	a._saldiri_bekleme = randf_range(0.2, 0.8)
	a._donme_yonu = -1.0 if randf() < 0.5 else 1.0
	a.savasci.oldu.connect(a._oldu)
	return a

func _oldu(_s: Savasci) -> void:
	_olum_suresi = 0.0
	collision_layer = 0
	collision_mask = 1
	# Binici attan düşer: görseli dünyaya taşı, at başıboş kaçar.
	gorsel.binici = false
	var konum := global_position + global_transform.basis.x * 0.9
	var yon := global_rotation.y
	gorsel.reparent(get_parent())
	gorsel.global_position = Dunya.zemine(Vector3(konum.x, 0.0, konum.z), 0.0)
	gorsel.reset_physics_interpolation()
	gorsel.global_rotation = Vector3(0, yon, 0)
	gorsel.scale = Vector3.ONE
	_kacis_yonu = -global_transform.basis.z.rotated(Vector3.UP, randf_range(-1.2, 1.2))

## At öldü: binici yere düşer, sersemler ve yaya asker olarak savaşa devam eder.
## Eski atlı bileşeni (gövde + at cesedi) yerinde kalır, yerine yeni bir yaya gelir.
func _at_oldu() -> void:
	if not savasci.canli():
		return
	var yeni
	if tur == Tur.OKCU:
		yeni = Okcu.olustur(savasci.takim, _renk, savasci.ad, isabet)
		yeni.sadak = sadak
	else:
		yeni = Asker.olustur(_model_adi, savasci.takim, _renk, savasci.ad, isabet, "kilic")
	get_parent().add_child(yeni)
	var yan := global_transform.basis.x * (-at._olum_yan)
	yeni.global_position = Dunya.zemine(Dunya.engelden_cik(global_position + yan * 1.3 + Vector3.UP * 0.1, 0.35), 0.2)
	yeni.rotation.y = rotation.y
	yeni.reset_physics_interpolation()
	var ys: Savasci = yeni.savasci
	ys.tur_adi = savasci.tur_adi
	ys.zorluk_uygula({"tepki": savasci.zeka_tepki, "blok": savasci.zeka_blok,
		"isabet": savasci.zeka_isabet, "saldirganlik": savasci.zeka_saldirganlik, "tehdit": savasci.zeka_tehdit, "moral": savasci.zeka_moral})
	ys.zeka_tecrube = savasci.zeka_tecrube
	ys.birlik_lideri = savasci.birlik_lideri
	if Savas.ornek != null:
		ys.oldu.connect(Savas.ornek._birisi_oldu)
	if tur == Tur.HUCUM and ys.kalkan:
		ys.kalkan = savasci.kalkan
		ys.kalkan_can = savasci.kalkan_can
		yeni.gorsel._kalkan_ek.visible = ys.kalkan
	var oran := clampf(savasci.can / savasci.azami_can, 0.1, 1.0)
	ys.can = maxf(8.0, ys.azami_can * oran - 12.0)
	ys.moral = savasci.moral - 12.0
	ys.sersemle(1.5)
	yeni.gorsel.binek_dusus()
	if birlik != null:
		var i := birlik.uyeler.find(self)
		if i >= 0:
			birlik.uyeler[i] = yeni
			birlik.uyeler_degisti()
		yeni.birlik = birlik
		yeni.yuva = yuva
		ys.bozguna_ugradi.connect(birlik.yuvalari_sik)
	Ses.cal("dusme", global_position + Vector3.UP * 0.5, 2.0)
	savasci.sessiz_cik()
	gorsel.queue_free()
	if Savas.ornek != null:
		Savas.ornek.ceset_govde(self)
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	set_physics_process(false)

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
		var geri := yarali_manevra(delta)
		if geri != Vector3.ZERO:
			yon = geri
			istenen_hiz = AZAMI_HIZ * 0.8
			_hucum_noktasi = Vector3.INF
		else:
			var r := _karar(delta)
			yon = r[0]
			istenen_hiz = r[1]
	yon += _ayrilma() * 0.6
	_sur(yon, istenen_hiz, delta)
	if tur == Tur.HUCUM:
		if kargili and savasci.canli():
			_kargi(delta)
		_cigne(delta)
		if savasci.canli() and _kargi_sure <= 0.0:
			_kilic(delta)
	else:
		_ok_dongusu(delta)
	_at_animasyonu()

## Uzun hücumlarda yorulan atı bir süre tırıstan yavaş sür.
## Kaçış sırasında dinlenme zorunlu değildir.
func dinlenme_hizi(istenen: float, kacis: bool) -> float:
	if at.dayaniklilik_orani() <= 0.15:
		_at_dinleniyor = true
	elif at.dayaniklilik_orani() >= 0.45:
		_at_dinleniyor = false
	return minf(istenen, 1.8) if _at_dinleniyor and not kacis else istenen

## Atı sür: yalnız ileri gider, yönü dönerek değişir (hızlıyken geniş döner).
func _sur(yon: Vector3, istenen_hiz: float, delta: float) -> void:
	yon.y = 0
	if yon.length_squared() > 0.001:
		# Dönüş hızı birden değil, ivmeyle değişir: at yumuşak bir yay çizer.
		var donus := lerpf(at.donus, at.donus * 0.55, clampf(hiz / at.azami_hiz, 0.0, 1.0))
		var fark := wrapf(atan2(-yon.x, -yon.z) - rotation.y, -PI, PI)
		var istenen_acisal := clampf(fark * 2.5, -donus, donus)
		_acisal = move_toward(_acisal, istenen_acisal, 5.0 * delta)
		rotation.y += _acisal * delta
		# Keskin dönüşte yavaşla
		var aci := (-global_transform.basis.z).angle_to(yon.normalized())
		if aci > 1.2:
			istenen_hiz = minf(istenen_hiz, 3.5)
	var camur := Savas.camur_orani()
	var egim := AtModeli.egim(self)
	istenen_hiz = dinlenme_hizi(minf(istenen_hiz * at.azami_hiz / AZAMI_HIZ, at.azami_hiz), savasci.kaciyor or _olum_suresi >= 0.0)
	istenen_hiz *= at.surus_carpani(camur, egim)
	hiz = move_toward(hiz, istenen_hiz, (at.ivme if istenen_hiz > hiz else FREN) * delta)
	at.dayaniklilik_isle(hiz, camur, egim, delta)
	var ileri := -global_transform.basis.z
	velocity.x = ileri.x * hiz
	velocity.z = ileri.z * hiz
	move_and_slide()
	global_position = Dunya.engelden_cik(global_position, 1.0)
	if hiz > 2.0 and Atli.carpisti(self):
		hiz *= 0.97

## Canı azalmış süvari, hücum aralarında yeni bir hücum hattı açar.
func yarali_manevra(delta: float) -> Vector3:
	if savasci.kaciyor or not savasci.canli() or Dunya.kusatma != "" or (birlik != null and birlik.emir != Birlik.Emir.SALDIR):
		_yarali_cekilme = 0.0
		return Vector3.ZERO
	if _yarali_cekilme > 0.0:
		_yarali_cekilme = maxf(0.0, _yarali_cekilme - delta)
		return _yarali_yon
	_yarali_bekle = maxf(0.0, _yarali_bekle - delta)
	if _yarali_bekle > 0.0 or (savasci.can > savasci.azami_can * 0.28 and at.can > at.azami_can * 0.28):
		return Vector3.ZERO
	_yarali_bekle = 0.7
	var uzak := Vector3.ZERO
	for rakip in Savasci.yakindakiler(global_position, 8.0):
		if rakip.takim == savasci.takim or not rakip.savasiyor():
			continue
		var ara := global_position - rakip.govde.global_position
		if absf(ara.y) > 2.0:
			continue
		ara.y = 0.0
		var d := ara.length()
		if d > 0.01 and d < 8.0:
			uzak += ara.normalized() * (8.0 - d)
	if uzak.length_squared() < 0.01:
		return Vector3.ZERO
	_yarali_yon = uzak.normalized()
	_yarali_cekilme = 2.5
	_yarali_bekle = 9.0
	return _yarali_yon

## Ne yapılacağına karar ver: [yön, hız]
func _karar(delta: float) -> Array:
	var emir := birlik.emir if birlik != null else Birlik.Emir.SALDIR
	var yuva_k := birlik.yuva_konumu(yuva) if birlik != null else global_position
	if birlik != null and birlik.kanat:
		_hedef = null
		_hucum_noktasi = Vector3.INF
		return _yuvaya(yuva_k)
	_hedef_sayac -= delta
	if _hedef == null or not _hedef.savasiyor() or _hedef_sayac <= 0.0:
		var yaricap := INF
		if emir == Birlik.Emir.TUT:
			yaricap = 22.0
		elif emir == Birlik.Emir.TAKIP:
			yaricap = 12.0
		_hedef = _hedef_sec(yaricap, yuva_k if emir != Birlik.Emir.SALDIR else global_position)
		_hedef_sayac = (randf_range(1.5, 3.0) if tur == Tur.HUCUM else randf_range(0.8, 1.5)) * savasci.zeka_tepki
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
		if Dunya.arena:  # arenada duvara değil, kumun kenarına kadar sür
			var ck := _hucum_noktasi - Dunya.ARENA_MERKEZ
			ck.y = 0
			_hucum_noktasi = Dunya.ARENA_MERKEZ + ck.limit_length(Dunya.arena_r - 4.5)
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
	if m > maxf(16.0, 30.0 * Savas.gorus_orani()):
		return [(hedefe * 0.8 + teget * 0.3).normalized(), OKCU_HIZ]
	return [(teget + hedefe * (m - 22.0) * 0.05).normalized(), OKCU_HIZ * 0.75]

## Atlı dövüş turnuvası: elindeki kılıç yerine kargı
func kargi_ver() -> void:
	kargili = true
	for c in gorsel._kilic_ek.get_children():
		c.queue_free()
	gorsel._kilic_ek.add_child(Silahlar.mizrak())
	gorsel._kilic_ek.get_child(-1).transform = Transform3D(Basis.from_euler(Vector3(0, 0, -PI / 2)), Vector3(0, 0.08, 0.03))
	gorsel.sinif = "mizrak"

## Kargının önündeki en yakın düşman. Oyuncu ve yapay zekâ ortak kullanır.
static func kargi_hedefi(binici: Savasci, ileri: Vector3, haric: Dictionary) -> Savasci:
	var s: Savasci
	var en := INF
	var yer := binici.govde.global_position
	var bas := binici._ses_noktasi(1.65)
	for aday in Savasci.yakindakiler(yer, 5.0):
		if aday.takim == binici.takim or not aday.canli() or haric.has(aday):
			continue
		var ara := aday.govde.global_position - yer
		if absf(ara.y) > 1.6:
			continue
		ara.y = 0
		var m := ara.length()
		if m >= en or m > Savasci.SilahDengesi.KARGI_ERIMI + aday.govde_yaricap or m < 0.3 or ara.dot(ileri) < m * cos(deg_to_rad(22.0)):
			continue
		if binici._vurus_yolu_acik(bas, aday._ses_noktasi(1.25), aday.govde):
			en = m
			s = aday
	return s

## Kargı hücumu: hedefe dörtnala yaklaşırken mızrak iner, atın hızıyla saplanır.
## Yüzü dönük, yerinde duran mızraklı piyade atı yine durdurur; kalkan darbenin çoğunu alır.
func _kargi(delta: float) -> void:
	var hizli := hiz >= Savasci.SilahDengesi.KARGI_HIZI
	if _kargi_sure <= 0.0:
		if not hizli or savasci.durum != Savasci.Durum.BOSTA or _hedef == null or not _hedef.canli():
			return
		var ara := _hedef.govde.global_position - global_position
		ara.y = 0
		var m := ara.length()
		if m < 4.5 or m > 11.0 or ara.dot(-global_basis.z) < m * 0.93:
			return
		savasci.saldiri_baslat(Savasci.Yon.DURT)
		if savasci.durum == Savasci.Durum.KALDIR:
			_kargi_sure = 2.0
		return
	_kargi_sure -= delta
	if savasci.durum != Savasci.Durum.KALDIR:  # darbe yedi
		_kargi_sure = 0.0
		return
	if not hizli or _kargi_sure <= 0.0:
		_kargi_sure = 0.0
		savasci.hazirligi_iptal_et()
		return
	var ileri := -global_basis.z
	ileri.y = 0
	ileri = ileri.normalized()
	var s := kargi_hedefi(savasci, ileri, _cignenen)
	if s == null:
		return
	_kargi_sure = 0.0
	_cignenen[s] = 1.5
	if mizrak_karsilar(s, ileri, savasci, hiz):
		hiz = 1.0
		return
	savasci.kargi_vurdu()
	var miktar := Savasci.SilahDengesi.kargi_hasari(hiz, false)
	var kalkanla := s.kalkan and s.durum == Savasci.Durum.BLOK and s.govde.global_basis.z.dot(ileri) > 0.55
	if kalkanla:
		s.kalkan_yipran(miktar)
		miktar *= 0.35
		Ses.cal("temas_tahta", s._ses_noktasi(), 2.0, 0.8)
	else:
		Ses.cal("darbe", s._ses_noktasi(1.2), 2.0, 0.85)
		Efekt.kan(s._ses_noktasi(1.25), ileri)
	s.darbe_al(savasci, miktar, 0.5 if kalkanla else 0.9)
	savasci.isabet_etti.emit(s, miktar)
	if s.govde is CharacterBody3D and not s.govde is Atli and not (s.govde is Oyuncu and s.govde.atta):
		s.savrulma = ileri * (3.0 if kalkanla else 5.0)
	hiz *= 0.85

## Hızla geçerken önündeki yayaları devirir.
func _cigne(delta: float) -> void:
	hiz = hucum_darbesi(savasci, -global_transform.basis.z, hiz, _cignenen, delta)

## Aynı atın önündeki en yakın temas çözülür. Hedef sırası sonucu değiştirmez.
static func hucum_darbesi(binici: Savasci, ileri: Vector3, surat: float, bekleme: Dictionary, delta: float) -> float:
	for k in bekleme.keys():
		bekleme[k] -= delta
		if not is_instance_valid(k) or bekleme[k] <= 0.0:
			bekleme.erase(k)
	if surat < CIGNEME_HIZI or not binici.canli():
		return surat
	var hedef: Savasci
	var en := INF
	var yan := ileri.cross(Vector3.UP)
	var yanal := 0.0
	for s in Savasci.yakindakiler(binici.govde.global_position, 1.9):
		if s.takim == binici.takim or not s.canli() or s.govde is Atli or (s.govde is Oyuncu and s.govde.atta) or bekleme.has(s):
			continue
		var ara := s.govde.global_position - binici.govde.global_position
		if absf(ara.y) > 1.25:
			continue
		ara.y = 0.0
		var d := ara.length_squared()
		if d > 1.9 * 1.9 or d >= en or ara.dot(ileri) < 0.2 or absf(ara.dot(yan)) > 1.0:
			continue
		if not binici._vurus_yolu_acik(binici._ses_noktasi(1.0), s._ses_noktasi(1.0), s.govde):
			continue
		hedef = s
		en = d
		yanal = ara.dot(yan)
	if hedef == null:
		return surat
	bekleme[hedef] = 1.5
	if mizrak_karsilar(hedef, ileri, binici, surat):
		return 1.0
	var siddet := carpma_siddeti(surat, yanal)
	var koruma := hedef.kalkan and hedef.durum == Savasci.Durum.BLOK and hedef.govde.global_transform.basis.z.dot(ileri) > 0.55
	var miktar := lerpf(9.0, 38.0, siddet)
	var konum := hedef.govde.global_position + Vector3.UP
	if koruma:
		hedef.kalkan_yipran(miktar * 0.8)
		miktar *= 0.55
		Ses.cal("ok_kalkan", konum)
	else:
		Efekt.kan(konum, ileri, siddet)
	Ses.cal("darbe", konum)
	var itme := (ileri + yan * yanal).normalized()
	hedef.savrulma = itme * lerpf(2.0, 6.0, siddet) * (0.6 if koruma else 1.0)
	hedef.darbe_al(binici, miktar, lerpf(0.3, 1.0, siddet))
	binici.isabet_etti.emit(hedef, miktar)
	return surat * (1.0 - lerpf(0.12, 0.32, siddet) - (0.12 if koruma else 0.0))

static func carpma_siddeti(surat: float, yanal: float) -> float:
	var oran := clampf(surat / AZAMI_HIZ, 0.0, 1.0)
	return oran * oran * (1.0 - 0.65 * clampf(absf(yanal), 0.0, 1.0))

## Süvari kılıcı: menzile giren düşmana hızlı, kısa kaldırışlı vuruş.
func _kilic(delta: float) -> void:
	if savasci.durum == Savasci.Durum.KALDIR:
		_tutma -= delta
		if _tutma <= 0.0:
			savasci.saldiri_birak()
		return
	_saldiri_bekleme -= delta * savasci.zeka_saldirganlik
	if _saldiri_bekleme > 0.0 or savasci.durum != Savasci.Durum.BOSTA or _hedef == null:
		return
	var ara := _hedef.govde.global_position - global_position
	ara.y = 0
	if ara.length() > savasci.menzil + 2.5:
		return
	var sag := ara.dot(global_transform.basis.x) > 0.0
	savasci.saldiri_baslat(Savasci.Yon.DURT if kargili else Savasci.Yon.TEPE if randf() < 0.4 else (Savasci.Yon.SAG if sag else Savasci.Yon.SOL))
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
			if _bekleme <= 0.0 and _hedef != null and global_position.distance_to(_hedef.govde.global_position) < 42.0 * Savas.gorus_orani():
				_evre(Okcu.Evre.CEK)
		Okcu.Evre.CEK:
			if evre_suresi >= Okcu.CEKME_SURESI:
				_nisan = randf_range(0.3, 0.8) * savasci.zeka_tepki
				_evre(Okcu.Evre.NISAN)
		Okcu.Evre.NISAN:
			if evre_suresi >= _nisan:
				_ok_at()
				_evre(Okcu.Evre.AT)
		Okcu.Evre.AT:
			if evre_suresi >= Okcu.ATIS_SURESI:
				_bekleme = randf_range(0.5, 1.4) / savasci.zeka_saldirganlik + (1.0 - sadak) * 2.5
				_evre(Okcu.Evre.HAZIR)

func _evre(e: int) -> void:
	evre = e
	evre_suresi = 0.0

func _ok_at() -> void:
	if _hedef == null or not _hedef.canli():
		return
	if Savas.gorus_orani() < 1.0 and global_position.distance_to(_hedef.govde.global_position) > 42.0 * Savas.gorus_orani():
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
	hedef_nokta -= Ok.ruzgar(get_parent()) * (0.5 * sure * sure * savasci.zeka_beceri(isabet, savasci.zeka_isabet))
	var ilk := Okcu.balistik_hiz(cikis, hedef_nokta, Okcu.OK_HIZI) - benim * 0.8
	var sapma := lerpf(4.5, 1.4, savasci.zeka_beceri(isabet, savasci.zeka_isabet)) + hiz * 0.15
	ilk = ilk.rotated(Vector3.UP, deg_to_rad(randfn(0.0, sapma)))
	var yan := ilk.cross(Vector3.UP).normalized()
	ilk = ilk.rotated(yan, deg_to_rad(randfn(0.0, sapma * 0.7)))
	Ok.at(get_parent(), cikis, ilk + benim, savasci, 28.0)
	Ses.cal("yay", cikis)

func _at_animasyonu() -> void:
	at.anim(hiz, get_physics_process_delta_time())

func _hedef_sec(yaricap: float, merkez: Vector3) -> Savasci:
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	# Yarıçaplı seçimde ızgara aynı sırayla üst küme verir (rastgele sayı yalnız
	# yarıçap içindekiler için çekildiğinden sıra korunur).
	var adaylar := savasci.rakipler() if yaricap == INF else Savasci.yakindakiler(merkez, yaricap)
	for s in adaylar:
		if s.takim == savasci.takim or not s.savasiyor():
			continue
		var d := s.govde.global_position.distance_to(merkez)
		if d > yaricap:
			continue
		var puan := global_position.distance_to(s.govde.global_position) + randf_range(0.0, 6.0)
		if birlik != null and s == birlik.odak_hedefi():
			puan -= 200.0
		# Süvari okçuları ve dağınık yayaları sever; atlı okçu herkesi
		if tur == Tur.HUCUM and s.govde is Okcu:
			puan -= 8.0
		# Başkasıyla boğuşan yayanın arkası açıktır: süvari onu seçer
		if tur == Tur.HUCUM and (s.durum == Savasci.Durum.KALDIR or s.durum == Savasci.Durum.VURUS or s.durum == Savasci.Durum.BLOK):
			var ileri := -s.govde.global_transform.basis.z
			var bana := global_position - s.govde.global_position
			bana.y = 0
			if ileri.dot(bana.normalized()) < 0.0:
				puan -= 6.0
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

## Yüzü ata dönük, yerinde duran mızraklı süvariyi karşılar: at durur, binici yaralanır.
static func mizrak_karsilar(s: Savasci, ileri: Vector3, binici: Savasci, h: float) -> bool:
	if s.kaciyor or not s.canli():
		return false
	if s.govde is Oyuncu:
		var o := s.govde as Oyuncu
		if o.sinif != "mizrak" or o.atta or o.yay_elde or s.durum != Savasci.Durum.BLOK:
			return false
	elif not (s.govde is Asker) or s.govde.gorsel.sinif != "mizrak":
		return false
	var v: Vector3 = s.govde.velocity
	if Vector2(v.x, v.z).length_squared() > 1.5 * 1.5:
		return false
	if s.durum != Savasci.Durum.BOSTA and s.durum != Savasci.Durum.BLOK and s.durum != Savasci.Durum.KALDIR:
		return false
	var yuz := -s.govde.global_transform.basis.z
	yuz.y = 0
	if yuz.normalized().dot(-ileri) < 0.5:
		return false
	var miktar := 25.0 + h * 2.5
	Ses.cal("celik", s._ses_noktasi(), 2.0)
	if binici.binek_canli():
		# Mızrak önce atın göğsüne saplanır: at ağır yaralanır, binici sarsılır.
		var bn := binici.binek
		bn.darbe_al(45.0 + h * 5.0, bn.global_position + Vector3.UP * 1.2 + ileri * 1.0)
		miktar *= 0.45
	Ses.cal("darbe", binici._ses_noktasi(1.6))
	Efekt.kan(binici._ses_noktasi(1.8), -ileri, 0.8)
	binici.darbe_al(s, miktar, 0.9)
	s.isabet_etti.emit(binici, miktar)
	if s.govde is CharacterBody3D:
		s.savrulma = ileri * 2.0
	return true

## Yer dışında bir şeye (asker, at, engel) çarptı mı?
static func carpisti(g: CharacterBody3D) -> bool:
	for i in g.get_slide_collision_count():
		if g.get_slide_collision(i).get_normal().y < 0.5:
			return true
	return false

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
	for s in Savasci.yakindakiler(merkez, 3.0):
		if s == savasci or not s.canli() or not (s.govde is Atli) or s.takim != savasci.takim:
			continue
		var d := merkez - s.govde.global_position
		if absf(d.y) > 1.8 or absf(d.x) >= 3.0 or absf(d.z) >= 3.0:
			continue
		d.y = 0
		var m := d.length()
		if m < 3.0 and m > 0.001:
			it += d / m * (3.0 - m)
	return it.limit_length(1.5)
