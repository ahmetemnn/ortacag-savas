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
var son_kaydirmali := false  # son vuruşun yönünü oyuncu kaydırarak mı seçti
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
var menzil_turu := "kisa_yay"
var menzil_profili := Ayarlar.Menzil.profil("kisa_yay")
var ok_sayisi := 24
var ok_azami := 24
var _toplama_bekle := 0.0
const YAY_CEKME := 0.7
const YAY_HIZ := 50.0
const NEFES_SINIRI := 2.0
var nefes_suresi := 0.0
var nefes_tutuyor := false
## At: yanındaki boş ata binilir; binince joystick ileri = hızlan, geri = yavaşla,
## at bakış yönüne doğru (hıza göre geniş yay çizerek) döner.
const AT_AZAMI := 10.0
const AT_IVME := 4.5
const AT_FREN := 8.0
const ATTA_GOZ := 2.3
var at: AtModeli
var atta := false
var at_yon := 0.0
var _at_acisal := 0.0
var at_hiz := 0.0
var _sekil: CollisionShape3D
var _cignenen := {}
var _temel_hasar := 40.0
var _temel_menzil := 1.9
var sinif := "kilic"
var _kargi_ipucu := false
## Ekranın ortasında kısa süre beliren dövüş bildirimi ("Kusursuz blok!" gibi).
var bildirim := ""
var bildirim_rengi := Color.WHITE
var bildirim_suresi := 0.0
## Vuruş işareti (nişangâhta kısa çarpı): isabetin hissedilmesi için.
const HASAR_SURESI := 0.85
var hasar_suresi := 0.0
var hasar_kaynagi := Vector3.ZERO
var isabet_isareti := 0.0
var isabet_oldurdu := false
var isabet_sayisi := 0
## Kampanyadan gelen güç (ekipman, yetenek) ve savaşta kazanılan yetenek tecrübesi
var gelisim := {}
var kazanim := {}

func _kazan(ad: String, xp: float) -> void:
	kazanim[ad] = float(kazanim.get(ad, 0.0)) + xp

## Kampanya gelişimini uygula: hasar, can, görünüm.
func gelisim_uygula(g: Dictionary) -> void:
	gelisim = g
	savasci.koruma = g.get("koruma", {})
	savasci.zirh_malzeme = g.get("zirh_malzeme", {})
	savasci.hasar *= float(g.get("hasar", 1.0))
	savasci.azami_can += float(g.get("can", 0.0))
	if menzil_turu.ends_with("yay") or menzil_turu.ends_with("yayi"):
		ok_sayisi = int(menzil_profili.cephane) + maxi(0, int(g.get("ok_sayisi", 20)) - 20)
	ok_azami = maxi(1, ok_sayisi)
	savasci.kalkan_azami = maxf(40.0, float(g.get("kalkan", 70.0))) if savasci.kalkan else 0.0
	savasci.kalkan_can = savasci.kalkan_azami
	savasci.can = savasci.azami_can
	gorsel.ekipman_gorunumu(int(g.get("zirh", 1)), int(g.get("migfer", 1)))
	gorsel.beden_uygula(Kampanya.oyuncu_gorunus)

func bildir(metin: String, renk := Color.WHITE) -> void:
	bildirim = metin
	bildirim_rengi = renk
	bildirim_suresi = 1.3
var _eyer_dinlenme := 1.39

static func olustur(takim: int, renk: Color) -> Oyuncu:
	var o := Oyuncu.new()
	o.name = "Oyuncu"
	var sekil := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new(); kapsul.radius = 0.35; kapsul.height = 1.8
	sekil.shape = kapsul
	sekil.position.y = 0.9
	o.add_child(sekil)
	o._sekil = sekil

	o.menzil_turu = Ayarlar.menzilli_silah if Ayarlar.Menzil.PROFILLER.has(Ayarlar.menzilli_silah) else "kisa_yay"
	o.menzil_profili = Ayarlar.Menzil.profil(o.menzil_turu)
	o.ok_azami = o.menzil_profili.cephane
	o.ok_sayisi = o.ok_azami
	o.savasci = Savasci.new()
	o.savasci.takim = takim
	o.savasci.ad = "Sen"
	o.savasci.tur_adi = "Sen"
	o.savasci.oyuncu_mu = true
	var sinif: String = Ayarlar.SILAH_SINIFLARI[Ayarlar.silah_indisi()]
	Asker.sinif_uygula(o.savasci, sinif)
	o.savasci.hasar = 40.0 if sinif == "kilic" else o.savasci.hasar * 1.15
	o.savasci.azami_can = 145.0 if sinif == "iki_elli" else 130.0
	# Dokunmatikte isabet: daha geniş vuruş yayı ve biraz daha uzun erim.
	o.savasci.isabet_acisi = 140.0
	o.savasci.menzil += 0.45
	o._temel_menzil = o.savasci.menzil
	o.sinif = sinif
	o.savasci.tur_adi = "Sen"
	o.add_child(o.savasci)

	o.gorsel = AskerGorsel.new()
	o.add_child(o.gorsel)
	o.gorsel.savasci = o.savasci
	o.gorsel.govde = o
	o.gorsel.kur(Kampanya.oyuncu_model if Kampanya.aktif else "paladin", renk, 0.15, true, sinif)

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

	o.savasci.hasar_aldi.connect(o._darbe_aldi)
	o.savasci.blokladi.connect(func(_a): o._sars(0.3); Ayarlar.titret(25))
	o.savasci.kalkan_kur(o.gorsel, 70.0)
	o.savasci.kalkan_kirildi.connect(func():
		o._sars(1.0)
		Ayarlar.titret(120)
		o.bildir("Kalkanın kırıldı!", Color(1, 0.45, 0.35)))
	o.savasci.saldirisi_bloklandi.connect(func(_a): o._sars(0.4))
	o.savasci.isabet_etti.connect(func(h: Savasci, mk):
		# Hafif vuruş yalnız sarsar; tam güçte ya da öldüren vuruş oyunu bir an tutar
		if not o.yay_elde and not o.savasci.tekmeliyor and (h.oldu_mu() or o.savasci.guc >= 0.95):
			o._vurus_donmasi()
		else:
			o._sars(0.2)
			Ayarlar.titret(20)
		o.isabet_isareti = 0.3
		o.isabet_sayisi += 1
		o.isabet_oldurdu = h.oldu_mu()
		# Yetenek tecrübesi (kampanyaya taşınır)
		var yt: String = "okculuk" if o.yay_elde else Kampanya.SILAH_YETENEGI.get(o.sinif, "tek_el")
		o._kazan(yt, float(mk) * 0.08 + (4.0 if h.oldu_mu() else 0.0))
		if o.atta:
			o._kazan("binicilik", float(mk) * 0.04))
	o.savasci.kalkan_kirdi.connect(func(_h):
		o.bildir("Kalkanını kırdın!", Color(1.0, 0.85, 0.35))
		o._vurus_donmasi())
	o.savasci.sahte_yapti.connect(func(): o.bildir("Sahte hamle", Color(0.8, 0.85, 1.0)))
	o.savasci.kritik_vurdu.connect(func(_hedef, miktar):
		o._vurus_donmasi()
		o.bildir("Kritik vuruş · %d hasar" % roundi(miktar), Color("ffbc62")))
	o.savasci.kusursuz_blok.connect(func(_a):
		o.bildir("Kusursuz blok! Karşı saldır", Color(1.0, 0.85, 0.35))
		o._vurus_donmasi())
	o.savasci.savunma_coktu.connect(func(_a):
		o.bildir("Savunman çöktü: yorgunsun!", Color(1.0, 0.45, 0.35))
		o._sars(0.8))
	o.savasci.savusturuldu.connect(func():
		o.bildir("Rakip tam zamanında blokladı!", Color(1.0, 0.6, 0.4)))
	o.savasci.oldu.connect(func(_s):
		o._olum = 0.0
		if o.atta:
			o._attan_dus())
	return o

## Ölünce yerine geçilebilecek en yakın müttefik piyade.
## Işınlanma / yeniden bağlama sonrası fizik ara değerlemesini sıfırla (kayarak gelmesin).
func _interp_sifirla() -> void:
	reset_physics_interpolation()
	if is_instance_valid(at):
		at.reset_physics_interpolation()

func devralinacak() -> Asker:
	var en: Asker = null
	var m := INF
	for s in Savasci.hepsi:
		if s.takim != savasci.takim or not s.savasiyor() or not (s.govde is Asker):
			continue
		var d := global_position.distance_squared_to(s.govde.global_position)
		if d < m:
			m = d
			en = s.govde
	return en

## Askerin bedenine geç: oyuncu onun yerinde, onun canıyla savaşa döner.
func devral(a: Asker) -> void:
	call_deferred("_interp_sifirla")
	if is_instance_valid(Dokunmatik.ornek):
		Dokunmatik.ornek.blok_birak()  # kilitli blok yeni bedene taşınmasın
	var asker_cani := a.savasci.can  # onun canıyla: zırhının can payı her geçişte yeniden dolmaz
	var konum := a.global_position
	var yon := a.rotation.y
	a.queue_free()
	global_position = konum + Vector3(0, 0.05, 0)
	rotation.y = yon
	velocity = Vector3.ZERO
	_olum = -1.0
	_egim = 0.0
	pivot.position = Vector3(0, GOZ, 0)
	pivot.rotation = Vector3.ZERO
	kamera.position = Vector3(0, 0, -0.1)
	kamera_modu(ucuncu_sahis)
	if yay_elde:
		yay_kus(false)
	savasci.dirilt(minf(asker_cani, savasci.azami_can))
	gorsel._anim = ""
	gorsel._onceki_durum = -1
	bildir("Bir askerinin yerine geçtin", Color(0.6, 0.85, 1.0))

func _darbe_aldi(saldiran: Savasci, miktar: float) -> void:
	_sars(0.7)
	Ayarlar.titret(60)
	hasar_suresi = 0.0
	if not Ayarlar.hasar_yonu or miktar <= 0 or not is_instance_valid(saldiran):
		return
	if not is_instance_valid(saldiran.govde) or not saldiran.govde.is_inside_tree():
		return
	# Saldırganı izleme. Darbe anındaki doğrultuyu kamera döndükçe yeniden yansıt.
	var fark := saldiran.govde.global_position - global_position
	fark.y = 0.0
	if fark.is_finite() and fark.length_squared() > 0.0001:
		hasar_kaynagi = fark.normalized()
		hasar_suresi = HASAR_SURESI

func _sars(g: float) -> void:
	_sarsinti = maxf(_sarsinti, g * Ayarlar.kamera_sarsinti)

## Darbe anında oyunu bir anlığına yavaşlat: vuruşa ağırlık hissi verir.
func _vurus_donmasi() -> void:
	_sars(0.35)
	Ayarlar.titret(35)
	Ayarlar.vurus_yavaslat()

func kamera_modu(ucuncu: bool) -> void:
	ucuncu_sahis = ucuncu
	var b := gorsel.iskelet.find_bone("mixamorig_Head")
	if b >= 0:
		gorsel.iskelet.set_bone_pose_scale(b, Vector3.ONE * (1.0 if ucuncu else 0.01))
	for mi: MeshInstance3D in gorsel.model.find_children("*Helmet*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ucuncu else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _girdi_iptal() -> void:
	_bekleyen = false
	savasci.hazirligi_iptal_et()
	if arac != null:
		arac.guc = 0.0
	if evre == Okcu.Evre.CEK or evre == Okcu.Evre.NISAN:
		_yay_evre(Okcu.Evre.HAZIR)

func _physics_process(delta: float) -> void:
	bildirim_suresi = maxf(0.0, bildirim_suresi - delta)
	isabet_isareti = maxf(0.0, isabet_isareti - delta)
	hasar_suresi = maxf(0.0, hasar_suresi - delta) if Ayarlar.hasar_yonu else 0.0
	var g := Dokunmatik.ornek
	if g == null:
		return
	if g.saldiri_iptal:
		_girdi_iptal()

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5

	if _olum >= 0.0:
		if arac != null:
			arac.birak()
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
	if g.silah_istegi >= 0:  # 1 yakın silah, 2 yay
		g.silah_degisti = g.silah_degisti or (g.silah_istegi == 1) != yay_elde
		g.silah_istegi = -1
	if g.silah_degisti and arac == null and savasci.hareket_edebilir() and not Savas.ornek.kurulum.get("turnuva", false) and not Savas.ornek.kurulum.get("egitim", false):
		yay_kus(not yay_elde)
	var yakin_arac: KusatmaAraci = KusatmaAraci.yakin(self) if arac == null and not atta and not ata_yakin() and not KusatmaAraci.hepsi.is_empty() else null
	g.binek_gorunur = atta or ata_yakin() or arac != null or yakin_arac != null
	if g.binek_degisti and savasci.hareket_edebilir():
		if arac != null:
			arac.birak()
		elif yakin_arac != null:
			if yay_elde:
				yay_kus(false)
			_girdi_iptal()
			yakin_arac.gec(self)
		elif atta:
			if absf(at_hiz) < 2.5:
				attan_in()
		elif ata_yakin():
			ata_bin()

	var savasiyor := Savas.ornek == null or Savas.ornek.savasiyor() or Savas.ornek.geri_sayimda()

	# --- Bakış
	rotation.y -= deg_to_rad(g.bakis.x)
	_egim = clampf(_egim - deg_to_rad(g.bakis.y), deg_to_rad(-70), deg_to_rad(70))
	if not yay_elde and not atta and arac == null:
		rotation.y += _nisan_yardimi(delta)
	else:
		hedef_kilit = null

	if arac != null:
		velocity.x = 0.0
		velocity.z = 0.0
	elif atta:
		_at_sur(g, delta, savasiyor)
	else:
		_yuru(g, savasiyor, delta)

	if Savas.ornek == null or Savas.ornek.savasiyor():
		_toplama_bekle -= delta
		if _toplama_bekle <= 0:
			_toplama_bekle = 0.25
			_ok_topla()
		if arac != null:
			arac.kullan(-kamera.global_transform.basis.z, g.saldiri_tutuluyor, g.saldiri_birakildi, delta)
		elif yay_elde:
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
	elif atta:
		hedef_fov += clampf((at_hiz - 6.0) * 1.2, 0.0, 5.0)  # dörtnalda hız hissi
	kamera.fov = lerpf(kamera.fov, hedef_fov, clampf(delta * 8.0, 0.0, 1.0))
	var goz := GOZ
	if atta:
		# Binicinin başı eyerle birlikte iner kalkar
		goz = ATTA_GOZ + (at.eyer.global_position.y - global_position.y - _eyer_dinlenme) * 0.6
	if ucuncu_sahis:
		pivot.position = Vector3(0.45, goz + 0.13 + (0.5 if atta else 0.0), 0)
		var uzak := 4.2 if atta else 2.8
		kamera.position = Vector3(0, 0.15, uzak)
		# Çadırın içine girmesin: engele değene kadar yaklaştır
		var adim := uzak
		while adim > 0.6 and Dunya.engelde(pivot.global_transform * Vector3(0, 0.15, adim)):
			adim -= 0.3
		# Şehirde duvarın ve evin içine girmesin
		if Dunya.ic_duzen:
			var kq := PhysicsRayQueryParameters3D.create(pivot.global_position, pivot.global_transform * Vector3(0, 0.15, adim), 1, [get_rid()])
			var kz := get_world_3d().direct_space_state.intersect_ray(kq)
			if not kz.is_empty() and kz.collider is StaticBody3D:
				adim = clampf(pivot.global_position.distance_to(kz.position) - 0.3, 0.4, adim)
		# Yamaçta geriye bakan kamera toprağa girmesin
		if not Dunya.tepeler.is_empty():
			while adim > 0.6:
				var kp := pivot.global_transform * Vector3(0, 0.15, adim)
				if kp.y > Dunya.zemine(Vector3(kp.x, -99.0, kp.z), 0.3).y:
					break
				adim -= 0.3
		kamera.position.z = adim
	else:
		pivot.position = Vector3(0, goz, 0)
		kamera.position = Vector3(0, 0, -0.1)
	_kalkan_indir(delta)
	g.kare_sonu()

## Birinci şahısta blok yokken kalkan aşağı iner, görüşü kapatmaz. Yalnız görüntü; blok hesabı değişmez.
const KALKAN_INIK := 0.09
var _inik := 0.0
var _kalkan_yeri := {}

func _kalkan_indir(delta: float) -> void:
	var ek: Node3D = gorsel._kalkan_ek
	if not is_instance_valid(ek) or ek.get_child_count() == 0:
		return
	var hedef := 0.0 if ucuncu_sahis or savasci.durum == Savasci.Durum.BLOK else 1.0
	_inik = move_toward(_inik, hedef, delta * (9.0 if hedef == 0.0 else 4.0))
	for c: Node3D in ek.get_children():
		if not _kalkan_yeri.has(c.get_instance_id()):
			_kalkan_yeri[c.get_instance_id()] = c.position
		c.position = _kalkan_yeri[c.get_instance_id()] + ek.global_basis.inverse() * (Vector3.DOWN * KALKAN_INIK * _inik)

func _yuru(g: Dokunmatik, savasiyor: bool, delta: float) -> void:
	var h := yurume_hizi
	if savasci.durum != Savasci.Durum.BOSTA:
		h *= 0.5 * savasci.saldiri_hareket_carpani()
	if yay_elde and evre != Okcu.Evre.HAZIR:
		h *= 0.45
	if savasci.durum == Savasci.Durum.SERSEM:
		h *= 0.5
	if not savasiyor:
		h = 0.0
	var ileri := -global_transform.basis.z
	var sag := global_transform.basis.x
	var v := (sag * g.hareket.x - ileri * g.hareket.y) * h
	v += savasci.itme_hizi(delta)
	velocity.x = v.x
	velocity.z = v.z
	move_and_slide()
	global_position = Dunya.engelden_cik(global_position, 1.0 if atta else 0.35)

func _dovus(g: Dokunmatik, delta: float) -> void:
	if g.tekme_basildi and not atta and savasci.hareket_edebilir():
		savasci.tekme()
		_bekleyen = false
		return
	# --- Saldırı: yön seçimi için kısa süre tanı
	if g.saldiri_basildi:
		_bekleyen = true
		_bekleme = 0.0
	if _bekleyen:
		_bekleme += delta
		var kaydirildi := g.saldiri_kaydirma.length() >= g.esik()
		if kaydirildi or _bekleme > 0.12 or g.saldiri_birakildi:
			var y := Dokunmatik.kaydirmadan_yon(g.saldiri_kaydirma) if kaydirildi else (_akilli_yon() if Ayarlar.kolay_kontrol else son_yon)
			if savasci.hareket_edebilir():
				savasci.blok_birak()
				son_kaydirmali = kaydirildi
				savasci.saldiri_baslat(y)
				son_yon = y
				_bekleyen = false
				if not g.saldiri_tutuluyor:
					savasci.saldiri_birak()
			elif g.saldiri_birakildi:
				_bekleyen = false
	if g.saldiri_birakildi:
		_sahte = false
		savasci.saldiri_birak()

	# --- Sahte hamle: vuruş kaldırılmışken BLOK'a yeni basılırsa vuruş bozulur, gard alınır
	if not g.saldiri_tutuluyor or atta or savasci.yorgun():
		_sahte_istek = false
	elif g.blok_basildi or (g.blok_tutuluyor and not _blok_onceki):
		_sahte_istek = true
	if _sahte_istek and savasci.sahte_hamle():
		_sahte_istek = false
		_sahte = true
	_blok_onceki = g.blok_tutuluyor

	# --- Blok
	if g.blok_tutuluyor and (not g.saldiri_tutuluyor or _sahte):
		var by := Dokunmatik.kaydirmadan_yon(g.blok_kaydirma) if g.blok_kaydirma.length() >= g.esik() else Savasci.Yon.TEPE
		if Ayarlar.kolay_kontrol:
			var t := savasci.tehdit_bul(savasci.menzil + 2.0)
			if t != null:
				by = Savasci.dogru_blok(t.yon)
			elif savasci.durum == Savasci.Durum.BLOK:
				by = savasci.yon
		if savasci.durum == Savasci.Durum.BLOK:
			savasci.blok_yonu(by)
		else:
			savasci.blok_baslat(by)
	elif savasci.durum == Savasci.Durum.BLOK:
		savasci.blok_birak()

## Kolay kontrol: rakip bir yönü blokluyorsa açık bir yön seç.
func _akilli_yon() -> int:
	var h: Savasci = savasci.call("_hedef_bul")
	var secenek := [Savasci.Yon.TEPE, Savasci.Yon.SOL, Savasci.Yon.SAG, Savasci.Yon.DURT]
	if h != null and h.durum == Savasci.Durum.BLOK:
		secenek = secenek.filter(func(y): return Savasci.dogru_blok(y) != h.yon)
	return secenek[randi() % secenek.size()]

## Mobilde dövüşü kolaylaştırmak için yakındaki düşmana hafif dönüş.
## Kilitlenilen hedef (HUD'da işaretlenir).
var hedef_kilit: Savasci = null
var _blok_onceki := false
var _sahte_istek := false  # BLOK erken basıldı, vuruş yeterince kalkınca bozulacak
var _sahte := false  # SALDIR hâlâ basılı ama vuruş bozuldu

func _saldiriyor() -> bool:
	return savasci.durum == Savasci.Durum.KALDIR or savasci.durum == Savasci.Durum.VURUS

func hedef_sec() -> Savasci:
	var kolay := Ayarlar.kolay_kontrol
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	var ileri := -global_transform.basis.z
	var aci_siniri := deg_to_rad(65.0 if kolay else 35.0)
	for s in Savasci.hepsi:
		if s.takim == savasci.takim or not s.canli():
			continue
		var ara := s.govde.global_position - global_position
		ara.y = 0
		var m := ara.length()
		if m > (5.0 if kolay else 3.8):
			continue
		var a := ileri.angle_to(ara)
		if a > aci_siniri:
			continue
		var puan := m + a * 3.0 - (1.5 if s == hedef_kilit else 0.0)
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

func _nisan_yardimi(delta: float) -> float:
	var kolay := Ayarlar.kolay_kontrol
	hedef_kilit = hedef_sec()
	var en_iyi := hedef_kilit
	if en_iyi == null:
		return 0.0
	var ileri := -global_transform.basis.z
	var ara2 := en_iyi.govde.global_position - global_position
	ara2.y = 0
	# Saldırırken hedefe atıl: biraz uzaktaysa ona doğru bir adım
	if kolay and _saldiriyor() and ara2.length() > savasci.menzil - 0.3 and ara2.length() < savasci.menzil + 1.8:
		velocity += ara2.normalized() * 3.0
		move_and_slide()
	var isaretli := ileri.signed_angle_to(ara2, Vector3.UP)
	var hiz := 90.0 if kolay else 40.0
	if _saldiriyor():
		hiz = 420.0 if kolay else 150.0  # saldırıda hedefe kilitlen
	var azami := deg_to_rad(hiz) * delta
	return clampf(isaretli, -azami, azami)

## Yalnız yaya ve aynı savaş kökünde. Gövde, kalkan ve duvar okları toplanamaz.
func _ok_topla() -> void:
	if atta or ok_sayisi >= ok_azami or not savasci.canli() or (Savas.ornek != null and Savas.ornek.kurulum.get("t_cesit", "") == "okculuk"):
		return
	for ok: Ok in get_tree().get_nodes_in_group(&"yerdeki_ok"):
		if ok.get_parent() != get_parent() or ok.is_queued_for_deletion() or ok.muhimmat != Ok.cephane_turu(menzil_turu):
			continue
		if global_position.distance_squared_to(ok.global_position) > 2.25:
			continue
		if not savasci._vurus_yolu_acik(global_position + Vector3.UP, ok.global_position + Vector3.UP * 0.2, ok):
			continue
		ok._birak()
		ok_sayisi += 1
		if bildirim_suresi <= 0:
			bildir("Mühimmat toplandı · %d/%d" % [ok_sayisi, ok_azami])
		return

func yay_kus(acik: bool) -> void:
	if acik and atta and not menzil_profili.atli:
		bildir("Bu silahı kullanmak için attan in.")
		return
	yay_elde = acik
	if is_instance_valid(Dokunmatik.ornek):
		Dokunmatik.ornek.blok_birak()
	_yay_evre(Okcu.Evre.HAZIR)
	if savasci.durum == Savasci.Durum.BLOK:
		savasci.blok_birak()
	gorsel.yay_kus(acik)

## Nişan alırken yayın ne kadar gerildiği (0..1), HUD için.
func gerginlik() -> float:
	if not yay_elde:
		return 0.0
	match evre:
		Okcu.Evre.CEK: return clampf(evre_suresi / float(menzil_profili.germe), 0.0, 1.0) * 0.8
		Okcu.Evre.NISAN: return 0.8 + clampf(evre_suresi / 0.4, 0.0, 1.0) * 0.2
	return 0.0

func _yay_evre(e: int) -> void:
	nefes_tutuyor = false
	nefes_suresi = 0.0
	evre = e
	evre_suresi = 0.0

## Her gerişte toplam iki saniye. Düğmeyi bırakıp basmak süreyi yenilemez.
func _nefes(tut: bool, delta: float) -> void:
	nefes_tutuyor = false
	if not tut or evre != Okcu.Evre.NISAN or savasci.yorgun() or delta <= 0.0:
		return
	var sure := minf(delta, NEFES_SINIRI - nefes_suresi)
	if sure <= 0.0:
		return
	nefes_suresi += sure
	savasci.harca(12.0 * sure)
	nefes_tutuyor = not savasci.yorgun() and nefes_suresi < NEFES_SINIRI

func _yay_dovus(g: Dokunmatik, delta: float) -> void:
	evre_suresi += delta
	if not savasci.hareket_edebilir():
		if evre != Okcu.Evre.HAZIR:
			_yay_evre(Okcu.Evre.HAZIR)
		return
	_ok_nisan_yardimi(delta)
	match evre:
		Okcu.Evre.HAZIR:
			if (g.saldiri_basildi or g.saldiri_tutuluyor) and ok_sayisi > 0:
				_yay_evre(Okcu.Evre.CEK)
				Ses.cal("savur", global_position, -10.0, 0.6)
		Okcu.Evre.CEK:
			if not g.saldiri_tutuluyor:
				_yay_evre(Okcu.Evre.HAZIR)  # erken bırakıldı: ok atılmaz
			elif evre_suresi >= menzil_profili.germe:
				_yay_evre(Okcu.Evre.NISAN)
		Okcu.Evre.NISAN:
			_nefes(g.blok_tutuluyor, delta)
			if g.saldiri_birakildi or not g.saldiri_tutuluyor:
				_yay_at()
				_yay_evre(Okcu.Evre.AT)
		Okcu.Evre.AT:
			if evre_suresi >= menzil_profili.toparlanma:
				_yay_evre(Okcu.Evre.HAZIR)

## Yayla nişan yardımı: nişangâha yakın düşman (hafif mıknatıs, her ok isabet etmez).
var ok_hedefi: Savasci = null

func _ok_hedefi_sec() -> Savasci:
	var kolay := Ayarlar.kolay_kontrol
	var ileri := -kamera.global_transform.basis.z
	var en_iyi: Savasci = null
	var en_aci := deg_to_rad(12.0 if kolay else 6.0)
	for s in Savasci.hepsi:
		if s.takim == savasci.takim or not s.canli():
			continue
		var ara := s.govde.global_position + Vector3.UP * 1.3 - kamera.global_position
		var m := ara.length()
		if m < 4.0 or m > 85.0:
			continue
		var a := ileri.angle_to(ara)
		if a < en_aci:
			en_aci = a
			en_iyi = s
	return en_iyi

## Hedefin hareketi ve okun düşüşü hesaba katılmış nişan noktası.
func _ok_nisan_noktasi(s: Savasci, cikis: Vector3) -> Vector3:
	var p := s.govde.global_position + Vector3.UP * 1.25
	var t := cikis.distance_to(p) / float(menzil_profili.hiz)
	var v := Vector3.ZERO
	if s.govde is CharacterBody3D:
		v = (s.govde as CharacterBody3D).velocity
		v.y = 0
	p += v * t
	return p + (Vector3.UP * Ok.YERCEKIMI - Ok.ruzgar(get_parent()) * float(menzil_profili.ruzgar)) * (0.5 * t * t)

## Gerilirken nişangâh hedefe doğru yavaşça kayar.
func _ok_nisan_yardimi(delta: float) -> void:
	ok_hedefi = _ok_hedefi_sec() if evre in [Okcu.Evre.CEK, Okcu.Evre.NISAN] else null
	if ok_hedefi == null:
		return
	var nokta := _ok_nisan_noktasi(ok_hedefi, kamera.global_position)
	var ara := nokta - kamera.global_position
	var ileri := -kamera.global_transform.basis.z
	var yatay := Vector3(ileri.x, 0, ileri.z)
	var yaw := yatay.signed_angle_to(Vector3(ara.x, 0, ara.z), Vector3.UP)
	var pitch := atan2(ara.y, Vector2(ara.x, ara.z).length()) - atan2(ileri.y, Vector2(ileri.x, ileri.z).length())
	var hiz := deg_to_rad(9.0 if Ayarlar.kolay_kontrol else 4.0) * delta
	rotation.y += clampf(yaw, -hiz, hiz)
	_egim = clampf(_egim + clampf(pitch, -hiz, hiz), deg_to_rad(-70), deg_to_rad(70))

func _yay_at() -> void:
	if ok_sayisi <= 0 or (atta and not menzil_profili.atli):
		return
	ok_sayisi -= 1
	var ileri := -kamera.global_transform.basis.z
	var cikis := global_position + Vector3.UP * (2.3 if atta else 1.5) + (-global_transform.basis.z) * 0.5
	# Nişangâhın baktığı noktaya doğru at (üçüncü şahısta da doğru yere gitsin)
	var hedef := kamera.global_position + ileri * 70.0
	var yon := (hedef - cikis).normalized()
	# Nişan yardımı: oku kısmen hedefe yönelt, ama dağılım kalsın (her ok vurmaz)
	var hs := _ok_hedefi_sec()
	if hs != null:
		var dogru := (_ok_nisan_noktasi(hs, cikis) - cikis).normalized()
		yon = yon.slerp(dogru, 0.7 if Ayarlar.kolay_kontrol else 0.4).normalized()
	var sapma := float(menzil_profili.sapma) * float(gelisim.get("sapma", 1.0))
	if nefes_tutuyor:
		sapma *= 0.45
	var sag := yon.cross(Vector3.UP).normalized()
	yon = yon.rotated(Vector3.UP, deg_to_rad(randf_range(-sapma, sapma))).rotated(sag, deg_to_rad(randf_range(-sapma, sapma))).normalized()
	# Uzun süre gergin tutulursa el titrer
	var titreme := clampf((evre_suresi - 3.0) * 0.6, 0.0, 2.0)
	if titreme > 0.0 and not nefes_tutuyor:
		yon = yon.rotated(Vector3.UP, deg_to_rad(randfn(0.0, titreme)))
	var guc := float(menzil_profili.hasar) * float(gelisim.get("ok", 1.0))
	Ok.at(get_parent(), cikis, yon * float(menzil_profili.hiz), savasci, guc, menzil_turu)
	Ses.cal("yay", cikis)
	_sars(0.15)

# ---------------------------------------------------------------- at

## Oyuncunun yanına binilmeyi bekleyen bir at koy.
func yedek_at_koy(konum: Vector3, yon: float, renk: Color) -> void:
	call_deferred("_interp_sifirla")
	at = AtModeli.olustur(renk, "", Kampanya.oyuncu_adi.hash() if Kampanya.aktif else -1)  # kampanyada atın hep aynı renk
	at.yakin_ses = true
	get_parent().add_child(at)
	at.global_position = konum
	at.global_rotation = Vector3(0, yon, 0)
	at.profil_uygula(Ayarlar.binek_turu)
	at.can_ayarla(at.azami_can + maxf(0.0, float(gelisim.get("at_can", 120.0)) - 120.0))
	at.zirh = clampf(at.zirh + float(gelisim.get("at_zirh", 0.0)), 0.0, 0.6)
	at.kosum_yenile()  # kuşanılan at zırhı görünsün
	at.oldu.connect(_at_oldu)
	at.hasar_aldi.connect(func(_m):
		if atta:
			_sars(0.35)
			Ayarlar.titret(40))

## Altındaki at öldü: yere düşersin, sersemlersin ve yaya devam edersin.
func _at_oldu() -> void:
	if not atta:
		return
	if not savasci.canli():
		return
	var yan: float = at._olum_yan
	attan_in()
	# Atın devrildiği yönün tersine düş
	global_position += at.global_transform.basis.x * 1.1 + at.global_transform.basis.x * -yan * 1.2
	global_position = Dunya.engelden_cik(global_position, 0.35)
	savasci.darbe_al(null, 8.0, 1.3)
	if savasci.canli():
		gorsel.binek_dusus()
	_sars(1.0)
	Ayarlar.titret(150)
	bildir("Atın öldü! Yere düştün.", Color(1.0, 0.5, 0.4))

var arac: KusatmaAraci = null  # başında durduğu mancınık ya da balista

func ata_yakin() -> bool:
	return at != null and not atta and is_instance_valid(at) and not at.olu \
		and global_position.distance_to(at.global_position) < 3.2

func ata_bin() -> void:
	if not ata_yakin():
		return
	call_deferred("_interp_sifirla")
	if yay_elde and not menzil_profili.atli:
		yay_kus(false)
	atta = true
	_temel_hasar = savasci.hasar
	at_yon = at.global_rotation.y
	at_hiz = 0.0
	global_position = Dunya.zemine(Vector3(at.global_position.x, global_position.y, at.global_position.z), 0.15)
	at.reparent(self, false)
	at.position = Vector3.ZERO
	at.rotation = Vector3(0, at_yon - rotation.y, 0)
	_eyer_dinlenme = at.eyer.global_position.y - global_position.y
	gorsel.reparent(at.eyer, false)
	gorsel.transform = Transform3D(Basis(), Vector3(0, -0.8, 0.05))
	gorsel.bindir()
	var k := _sekil.shape as CapsuleShape3D
	k.radius = 0.6; k.height = 2.5
	_sekil.position.y = 1.25
	savasci.govde_alt = 0.3
	savasci.govde_ust = 2.75
	savasci.govde_yaricap = 0.6
	savasci.menzil = maxf(2.4, _temel_menzil + 0.4)
	savasci.sersem_suresi *= 0.5  # eyerde sarsılsan da düşmezsin
	savasci.binek = at
	if savasci.durum == Savasci.Durum.BLOK:
		savasci.blok_birak()
	Ses.cal("toynak", global_position, 0.0, 0.8)

## Eyerdeki hasar, menzil ve gövde ölçüleri yaya hale döner; inerken de attan düşerken de.
func _yaya_degerleri() -> void:
	at_hiz = 0.0
	savasci.hasar = _temel_hasar
	savasci.govde_alt = 0.15
	savasci.govde_ust = 1.78
	savasci.govde_yaricap = 0.32
	savasci.menzil = _temel_menzil
	savasci.sersem_suresi *= 2.0
	savasci.binek = null

func attan_in() -> void:
	if not atta or not is_instance_valid(at):
		return
	call_deferred("_interp_sifirla")
	atta = false
	_yaya_degerleri()
	var at_kuresel := at.global_transform
	at.reparent(get_parent(), false)
	at.global_transform = at_kuresel
	at.anim(0.0)
	gorsel.reparent(self, false)
	gorsel.transform = Transform3D.IDENTITY
	gorsel.indir()
	var k := _sekil.shape as CapsuleShape3D
	k.radius = 0.35; k.height = 1.8
	_sekil.position.y = 0.9
	# Atın soluna in
	var sol := -at.global_transform.basis.x
	global_position += sol * 1.1
	kamera_modu(ucuncu_sahis)

## Öldün: gövde attan düşer, at başıboş kalır.
func _attan_dus() -> void:
	call_deferred("_interp_sifirla")
	_yaya_degerleri()
	var konum := global_position + at.global_transform.basis.x * 0.9
	atta = false
	var at_kuresel := at.global_transform
	at.reparent(get_parent(), false)
	at.global_transform = at_kuresel
	at.anim(0.0)
	gorsel.reparent(self, false)
	gorsel.indir()
	global_position = Vector3(konum.x, global_position.y, konum.z)
	gorsel.transform = Transform3D.IDENTITY
	var k := _sekil.shape as CapsuleShape3D
	k.radius = 0.35; k.height = 1.8
	_sekil.position.y = 0.9

func _at_sur(g: Dokunmatik, delta: float, savasiyor: bool) -> void:
	# Joystick yatay ekseni dizginle yön verir (bakış da onunla döner).
	rotation.y -= g.hareket.x * lerpf(2.0, 1.3, clampf(at_hiz / at.azami_hiz, 0.0, 1.0)) * delta
	var gaz := -g.hareket.y
	var istenen := 0.0
	if gaz > 0.15:
		istenen = gaz * at.azami_hiz
	elif gaz < -0.3:
		istenen = -1.8  # geri geri adım
	if not savasiyor:
		istenen = 0.0
	if savasci.durum == Savasci.Durum.SERSEM:
		istenen = minf(istenen, at_hiz * 0.6)
	# At bakış yönüne döner; hızlıyken daha geniş döner. Arkaya bakınca dönmez.
	var fark := wrapf(rotation.y - at_yon, -PI, PI)
	if absf(fark) < 2.0 and (absf(at_hiz) > 0.5 or gaz > 0.15):
		var donus := lerpf(at.donus, at.donus * 0.55, clampf(at_hiz / at.azami_hiz, 0.0, 1.0))
		_at_acisal = move_toward(_at_acisal, clampf(fark * 3.0, -donus, donus), 6.0 * delta)
		if absf(fark) > 1.2:
			istenen = minf(istenen, 4.0)
	else:
		_at_acisal = move_toward(_at_acisal, 0.0, 6.0 * delta)
	at_yon += _at_acisal * delta
	var camur := Savas.camur_orani()
	var egim := AtModeli.egim(self)
	istenen *= float(gelisim.get("at", 1.0)) * at.surus_carpani(camur, egim)
	at_hiz = move_toward(at_hiz, istenen, (at.ivme if istenen > at_hiz else AT_FREN) * delta)
	at.dayaniklilik_isle(at_hiz, camur, egim, delta)
	_kazan("binicilik", absf(at_hiz) * delta * 0.012)
	var ileri := Vector3(-sin(at_yon), 0, -cos(at_yon))
	velocity.x = ileri.x * at_hiz
	velocity.z = ileri.z * at_hiz
	move_and_slide()
	global_position = Dunya.engelden_cik(global_position, 1.0 if atta else 0.35)
	if at_hiz > 2.0 and Atli.carpisti(self):
		at_hiz *= 0.96
	at.rotation.y = at_yon - rotation.y
	# Binici bakış yönüne gövdesini çevirir (atın üstünde en fazla ~90°)
	var bakis_farki := wrapf(rotation.y - at_yon, -PI, PI)
	gorsel.rotation.y = clampf(bakis_farki, -1.7, 1.7)
	at.anim(at_hiz, delta)
	# Hızlı giderken vuruş daha ağır, çarptığın yaya devrilir
	savasci.hasar = _temel_hasar + maxf(0.0, at_hiz - 3.0) * 3.0
	_cigne(delta, ileri)
	_kargi(ileri, g.saldiri_tutuluyor)

## Kargı hücumu: mızraklı oyuncu dörtnala giderken SALDIR'ı basılı tutarsa
## önüne gelen düşmana atın hızıyla saplanır.
func _kargi(ileri: Vector3, basili: bool) -> void:
	if sinif != "mizrak" or yay_elde or at_hiz < Savasci.SilahDengesi.KARGI_HIZI:
		return
	if not _kargi_ipucu:
		_kargi_ipucu = true
		bildir("Dörtnalda SALDIR'ı basılı tut: kargı hücumu", Color(0.9, 0.9, 1.0))
	if not basili or not savasci.kargi_hazir():
		return
	var s := Atli.kargi_hedefi(savasci, ileri, _cignenen)
	if s == null:
		return
	savasci.kargi_vurdu()
	_cignenen[s] = 1.5
	var miktar := Savasci.SilahDengesi.kargi_hasari(at_hiz, true)
	Ses.cal("darbe", s._ses_noktasi(1.2), 3.0, 0.8)
	Efekt.kan(s._ses_noktasi(1.25), ileri)
	s.darbe_al(savasci, miktar, 1.2)
	savasci.isabet_etti.emit(s, miktar)
	if s.govde is CharacterBody3D:
		s.savrulma = ileri * 6.0 if not s.govde is Atli else Vector3.ZERO
	at_hiz *= 0.85
	bildir("Kargı darbesi!", Color(1.0, 0.85, 0.35))
	_vurus_donmasi()
	_sars(0.6)

func _cigne(delta: float, ileri: Vector3) -> void:
	var once := at_hiz
	at_hiz = Atli.hucum_darbesi(savasci, ileri, at_hiz, _cignenen, delta)
	if at_hiz < once:
		if at_hiz == 1.0:
			bildir("Mızrak duvarına çarptın!", Color(1.0, 0.5, 0.4))
			_sars(0.9)
		else:
			_sars(0.4)
