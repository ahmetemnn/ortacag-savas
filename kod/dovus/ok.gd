class_name Ok
extends Node3D
## Atılan ok: yer çekimiyle uçar, her karede uçtuğu doğru parçasını askerlerin
## gövde kapsülleriyle karşılaştırır. Kalkanla bloklayan (yüzü oka dönük) askere
## işlemez. İsabet ettiği yere saplanır ve bir süre sonra kaybolur.

const YERCEKIMI := 9.8
const GOVDE_YARICAP := 0.32
const KAFA_YUKSEKLIK := 1.5

const UCUS_OMRU := 6.0
const SAPLI_OMUR := 10.0
## OC-0032: Bir savaş kökünde bekletilen en çok boş ok. Fazlası eskisi gibi silinir.
const HAVUZ_SINIRI := 128
const _HAVUZ_META := &"_ok_havuzu"

const Hava := preload("res://kod/oyun/hava.gd")
var hiz := Vector3.ZERO
var ivme := Vector3.DOWN * YERCEKIMI

## Yatay sapma ivmesi (m/sn²). Altı saatlik kampanya dilimi boyunca sabit.
static func cephe_ruzgari(saat: float, biyom: String) -> Vector3:
	if not is_finite(saat) or saat < 0.0 or saat >= Hava.AZAMI_SAAT or not Hava.AGIRLIK.has(biyom):
		return Vector3.ZERO
	var hava := Hava.durum(saat, biyom)
	var dilim := int(saat / Hava.DILIM_SAAT)
	var aci := float((dilim * 37 + Hava.BIYOMLAR.find(biyom) * 71) % 360) * PI / 180.0
	return Vector3(cos(aci), 0, sin(aci)) * clampf((0.4 + 1.1 * float(hava.yogunluk)) * float(hava.ruzgar), 0.3, 3.0)

static func ruzgar(kok: Node) -> Vector3:
	if not is_instance_valid(kok):
		return Vector3.ZERO
	return kok.get_meta(&"ok_ruzgari", Vector3.ZERO)
var muhimmat := ""

static func cephane_turu(tur: String) -> String:
	if tur in ["cirit", "firlatma_baltasi"]:
		return tur
	return "bolt" if tur.ends_with("arbalet") else "ok"

func _mermi_sec(tur: String) -> void:
	var yeni := cephane_turu(tur)
	if muhimmat == yeni:
		return
	if muhimmat != "":
		get_child(0).free()
	muhimmat = yeni
	if yeni in ["cirit", "firlatma_baltasi"]:
		var m := Silahlar.menzilli(yeni)
		m.rotation.x = -PI / 2
		m.position.z = 0.86 if yeni == "cirit" else 0.18
		add_child(m)
	else:
		var m := Silahlar.ok()
		if yeni == "bolt":
			m.scale.z = 0.6
			m.position.z = -0.16
		add_child(m)

var atan: Savasci
var hasar := 30.0
var _saplandi := false
var _omur := UCUS_OMRU
var _vizildadi := false

## OC-0032 · Ok havuzu. Ömrü biten ok silinmek yerine atıldığı savaş kökünün (Ok.at'a
## verilen `kok`) havuzuna döner ve sahne ağacından çıkarılır; aynı kökten bir sonraki
## atış onu sıfırlayıp yeniden kullanır. Havuz kökün meta verisinde tutulur: kök
## (savaşın "Ordular" düğümü) silinince havuz ve içindeki boş oklar da silinir, böylece
## art arda savaşlar ve sahne geçişleri arasında hiçbir ok taşınmaz. Okun yaşamı, hasar,
## rastgelelik ve işlem sırası değişmez: yeni ya da geri dönen ok kökün sonuna eklenir.
static var havuz_acik := true
## Ölçüm sayaçları (yalnız artar; test ve performans karşılaştırması içindir).
static var olusturulan := 0
static var yeniden_kullanilan := 0
static var havuza_donen := 0
static var silinen := 0

## Bir savaş kökünün boş okları. Oklar havuzu zayıf başvuruyla tanır (döngü yok);
## kök silinince bu nesne serbest kalır ve ağaç dışındaki boş okları siler.
class Havuz extends RefCounted:
	var bos: Array[Ok] = []

	func al() -> Ok:
		while not bos.is_empty():
			var o = bos.pop_back()
			if is_instance_valid(o) and not o.is_queued_for_deletion():
				return o
		return null

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for o in bos:
				if is_instance_valid(o) and not o.is_inside_tree():
					o.free()
			bos.clear()

var _havuz: WeakRef
var _bosta := false

static func at(kok: Node, konum: Vector3, ilk_hiz: Vector3, atan_savasci: Savasci, hasar_degeri: float, tur := "kisa_yay") -> Ok:
	var havuz: Havuz = _havuz_bul(kok) if havuz_acik else null
	var o: Ok = havuz.al() if havuz != null else null
	if o != null:
		yeniden_kullanilan += 1
		o._sifirla()
	else:
		o = Ok.new()
		olusturulan += 1
		if havuz != null:
			o._havuz = weakref(havuz)
	o.hiz = ilk_hiz
	o._mermi_sec(tur)
	o.ivme = Vector3.DOWN * YERCEKIMI + ruzgar(kok) * float(Ayarlar.Menzil.PROFILLER[tur].ruzgar)
	o.atan = atan_savasci
	o.hasar = hasar_degeri
	kok.add_child(o)
	Ses.ok_atildi(konum)
	o.global_position = konum
	o._yonel()
	# Önceki atışın son konumundan yeni yayın ucuna ara kare çizme.
	o.reset_physics_interpolation()
	return o

static func _havuz_bul(kok: Node) -> Havuz:
	if kok == null:
		return null
	var h = kok.get_meta(_HAVUZ_META) if kok.has_meta(_HAVUZ_META) else null
	if h is Havuz:
		return h
	var yeni := Havuz.new()
	kok.set_meta(_HAVUZ_META, yeni)
	return yeni

## Havuzdan alınan oku yeni atılmış hale getirir (konum, görünürlük, hasar, ömür,
## ses, atıcı ve fizik durumu). Ağaç dışındadır; at() hızı, atıcıyı ve hasarı yazar.
func _sifirla() -> void:
	_bosta = false
	_saplandi = false
	_omur = UCUS_OMRU
	_vizildadi = false
	hiz = Vector3.ZERO
	atan = null
	hasar = 30.0
	transform = Transform3D.IDENTITY
	visible = true
	set_physics_process(true)

## Eski queue_free() yerine: ok bu karede durur ve gizlenir, kare sonunda (queue_free
## ile aynı anda) ağaçtan çıkıp havuza döner. Havuz yoksa, kapalıysa ya da doluysa silinir.
func _birak() -> void:
	if _bosta:
		return
	_bosta = true
	if is_in_group(&"yerdeki_ok"):
		remove_from_group(&"yerdeki_ok")
	atan = null
	var havuz: Havuz = _havuz.get_ref() if _havuz != null else null
	if not havuz_acik or havuz == null or havuz.bos.size() >= HAVUZ_SINIRI:
		silinen += 1
		queue_free()
		return
	set_physics_process(false)
	visible = false
	_havuza_don.call_deferred()

func _havuza_don() -> void:
	if is_queued_for_deletion():
		return
	var havuz: Havuz = _havuz.get_ref() if _havuz != null else null
	if havuz == null or havuz.bos.size() >= HAVUZ_SINIRI:
		silinen += 1
		queue_free()
		return
	var ebeveyn := get_parent()
	if ebeveyn != null:
		ebeveyn.remove_child(self)
	havuza_donen += 1
	havuz.bos.append(self)

func _yonel() -> void:
	if hiz.length_squared() > 0.01:
		look_at(global_position + hiz, Vector3.UP if absf(hiz.normalized().y) < 0.99 else Vector3.RIGHT)

func _physics_process(delta: float) -> void:
	_omur -= delta
	if _omur <= 0.0:
		_birak()
		return
	if _saplandi:
		return
	var p0 := global_position
	# Sabit ivme için adım ortasındaki hız, fizik sıklığından bağımsız konum verir.
	var p1 := p0 + (hiz + ivme * (0.5 * delta)) * delta
	hiz += ivme * delta
	# Uç noktası, okun ön ucu
	var yon := hiz.normalized()

	if _carpisma(p0, p1 + yon * 0.4):
		return
	global_position = p1
	_yonel()
	_vizilti_kontrol()

func _carpisma(p0: Vector3, p1: Vector3) -> bool:
	if not is_instance_valid(atan):
		_birak()
		return true
	var yol := p1 - p0
	var uzunluk := yol.length()
	if uzunluk < 0.00001:
		return false
	var yon := yol / uzunluk
	var engel := _engel(p0, p1)
	var en := p0.distance_to(engel.position) if not engel.is_empty() else INF
	var yerde: bool = not engel.is_empty() and engel.collider.is_in_group(&"ok_zemini")
	# Fizik zemini olmayan eğitim ve test sahnelerinde düzlem kullan.
	if p1.y <= 0.0 and not get_tree().has_group(&"ok_zemini"):
		var zemin := maxf(0.0, p0.y) / maxf(0.00001, -yon.y)
		if zemin < en and zemin <= uzunluk:
			en = zemin
			yerde = true
	var hedef: Savasci
	var ata := false
	var orta := (p0 + p1) * 0.5
	var pay := uzunluk * 0.5 + 2.0
	for aday in Savasci.yakindakiler(orta, pay):
		if aday == atan or not aday.canli() or (aday.takim == atan.takim and not Ayarlar.dost_atesi):
			continue
		var g := aday.govde.global_position
		if absf(orta.x - g.x) > pay or absf(orta.z - g.z) > pay:
			continue
		var binici := aday.binek_canli()
		var alt := g + Vector3.UP * (1.6 if binici else aday.govde_alt)
		var ust := g + Vector3.UP * aday.govde_ust
		var d := _giris(p0, yon, alt, ust, 0.4 if binici else aday.govde_yaricap)
		if d <= uzunluk and d < en:
			hedef = aday
			en = d
			ata = false
		if binici:
			var ileri := -aday.binek.global_transform.basis.z
			ileri.y = 0
			ileri = ileri.normalized()
			var m := aday.binek.global_position + Vector3.UP * 1.15
			d = _giris(p0, yon, m - ileri * 0.95, m + ileri * 1.05, 0.5)
			if d <= uzunluk and d < en:
				hedef = aday
				en = d
				ata = true
	if en == INF:
		return false
	var carpma := p0 + yon * en
	global_position = carpma - yon * 0.3
	if hedef == null:
		if yerde:
			add_to_group(&"yerdeki_ok")
		var ses := "ok_yer"
		if not yerde and not engel.is_empty() and engel.collider.has_meta("hedef_tahtasi") and Savas.ornek != null:
			Savas.ornek.hedef_vuruldu(engel.collider, carpma)
			_saplan(engel.collider, "ok_yer" if not engel.collider.has_meta("temas_malzeme") else Savasci.TemasSesi.efekt(str(engel.collider.get_meta("temas_malzeme")), ses))
			return true  # ok sallanan tahtayla birlikte gider
		if not yerde and not engel.is_empty():
			ses = Savasci.TemasSesi.efekt(str(engel.collider.get_meta("temas_malzeme", "")), ses)
		_saplan(null, ses)
		return true
	if ata:
		var binek := hedef.binek
		Ses.cal("ok_beden", carpma)
		binek.darbe_al(hasar * randf_range(0.85, 1.15), carpma)
		if is_instance_valid(atan) and atan.takim != hedef.takim:
			atan.isabet_etti.emit(hedef, hasar * 0.4)
		_saplan(binek, "")
		return true
	var s := hedef
	if _kalkanla_bloklandi(s):
		Ses.cal("ok_kalkan", carpma)
		Efekt.kivilcim(carpma, 0.5)
		s.blokladi.emit(atan)
		s.kalkan_yipran(hasar * 0.35)
		_saplan(s.govde, "")
		return true
	var miktar := hasar * randf_range(0.85, 1.15)
	var kafa := carpma.y - s.govde.global_position.y > s.govde_ust - 0.28
	if kafa:
		miktar *= 1.6
	s.set_meta("kafa", kafa)
	Ses.cal(s.bolge_sesi(Savasci.Bolge.BAS if kafa else Savasci.Bolge.GOVDE, "ok_beden"), carpma)
	Efekt.kan(carpma, hiz.normalized(), 0.6)
	s.darbe_al(atan, miktar, 0.25)
	if is_instance_valid(atan) and atan.takim != s.takim:
		atan.isabet_etti.emit(s, miktar)
	_saplan(s.govde, "")
	return true

## Karakter kapsüllerini ayrı hesapla. Fizik dünyasından yalnız ilk katı engeli al.
func _engel(p0: Vector3, p1: Vector3) -> Dictionary:
	return kati_engel(get_world_3d().direct_space_state, p0, p1)

static func kati_engel(uzay: PhysicsDirectSpaceState3D, p0: Vector3, p1: Vector3) -> Dictionary:
	var sorgu := PhysicsRayQueryParameters3D.create(p0, p1, 1)
	sorgu.hit_from_inside = true
	var haric: Array[RID] = []
	while true:
		var temas := uzay.intersect_ray(sorgu)
		if temas.is_empty():
			return {}
		if not (temas.collider is CharacterBody3D) or haric.has(temas.rid):
			return temas
		haric.append(temas.rid)
		sorgu.exclude = haric
	return {}

## Birim yönlü ışının kapsüle ilk giriş uzaklığı. Uç küreleri de hesaba kat.
static func _giris(p: Vector3, yon: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var eksen := b - a
	var boy := eksen.length()
	if boy < 0.00001:
		return _kure(p - a, yon, r)
	eksen /= boy
	var v := p - a
	var h := v.dot(eksen)
	var dik := v - eksen * h
	if h >= 0 and h <= boy and dik.length_squared() <= r * r:
		return 0.0
	var dh := yon.dot(eksen)
	var yatay := yon - eksen * dh
	var k := yatay.length_squared()
	if k > 0.000001:
		var u := dik.dot(yatay)
		var fark := u * u - k * (dik.length_squared() - r * r)
		if fark >= 0:
			var t := (-u - sqrt(fark)) / k
			if t >= 0 and h + t * dh >= 0 and h + t * dh <= boy:
				return t
	return minf(_kure(v, yon, r), _kure(p - b, yon, r))

static func _kure(v: Vector3, yon: Vector3, r: float) -> float:
	var c := v.length_squared() - r * r
	if c <= 0:
		return 0.0
	var u := v.dot(yon)
	var fark := u * u - c
	return -u - sqrt(fark) if u < 0 and fark >= 0 else INF

## Bloklayan asker oka yüzünü dönmüşse kalkan oku tutar (yön fark etmez).
func _kalkanla_bloklandi(s: Savasci) -> bool:
	if s.durum != Savasci.Durum.BLOK or not s.kalkan:
		return false
	var ileri := -s.govde.global_transform.basis.z
	var gelis := -hiz
	ileri.y = 0
	gelis.y = 0
	return ileri.angle_to(gelis) < deg_to_rad(65.0)

func _saplan(hedef: Node3D, ses: String) -> void:
	_saplandi = true
	_omur = SAPLI_OMUR
	if ses != "":
		Ses.cal(ses, global_position)
	if hedef is Oyuncu:
		_birak()  # oyuncuya saplanan ok birinci şahısta görüşü kapatmasın
	elif hedef != null and is_instance_valid(hedef):
		reparent.call_deferred(hedef, true)

## Ok kameranın yakınından geçerse vızıltı duyulsun.
func _vizilti_kontrol() -> void:
	if _vizildadi:
		return
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	if global_position.distance_to(kam.global_position) < 3.0:
		_vizildadi = true
		Ses.cal("ok_vizilti", global_position)
