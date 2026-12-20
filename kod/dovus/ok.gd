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
	return Vector3(cos(aci), 0, sin(aci)) * (0.4 + 1.6 * float(hava.yogunluk))

static func ruzgar(kok: Node) -> Vector3:
	if not is_instance_valid(kok):
		return Vector3.ZERO
	return kok.get_meta(&"ok_ruzgari", Vector3.ZERO)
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

static func at(kok: Node, konum: Vector3, ilk_hiz: Vector3, atan_savasci: Savasci, hasar_degeri: float) -> Ok:
	var havuz: Havuz = _havuz_bul(kok) if havuz_acik else null
	var o: Ok = havuz.al() if havuz != null else null
	if o != null:
		yeniden_kullanilan += 1
		o._sifirla()
	else:
		o = Ok.new()
		o.add_child(Silahlar.ok())
		olusturulan += 1
		if havuz != null:
			o._havuz = weakref(havuz)
	o.hiz = ilk_hiz
	o.ivme = Vector3.DOWN * YERCEKIMI + ruzgar(kok)
	o.atan = atan_savasci
	o.hasar = hasar_degeri
	kok.add_child(o)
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
	if p1.y <= 0.0:
		var t := p0.y / maxf(p0.y - p1.y, 0.0001)
		global_position = p0.lerp(p1, clampf(t, 0.0, 1.0)) - yon * 0.25
		_saplan(null, "ok_yer")
		return
	global_position = p1
	_yonel()
	_vizilti_kontrol()

func _carpisma(p0: Vector3, p1: Vector3) -> bool:
	if not is_instance_valid(atan):
		_birak()
		return true
	for s in atan.rakipler():
		if not s.canli():
			continue
		var g := s.govde.global_position
		# Hızlı eleme
		if absf(p0.x - g.x) > 3.0 and absf(p1.x - g.x) > 3.0 and signf(p0.x - g.x) == signf(p1.x - g.x):
			continue
		if absf(p0.z - g.z) > 3.0 and absf(p1.z - g.z) > 3.0 and signf(p0.z - g.z) == signf(p1.z - g.z):
			continue
		var a := g + Vector3.UP * s.govde_alt
		var b := g + Vector3.UP * s.govde_ust
		if s.binek_canli():
			# Atlı: binici (eyerden yukarısı) ve at gövdesi ayrı ayrı denenir.
			a = g + Vector3.UP * 1.6
			var at_isabet := _at_carpisma(s, p0, p1)
			if at_isabet != Vector3.INF:
				var bn := Geometry3D.get_closest_points_between_segments(p0, p1, a, b)
				if bn[0].distance_to(bn[1]) > 0.4 or p0.distance_to(at_isabet) < p0.distance_to(bn[0]):
					global_position = at_isabet - hiz.normalized() * 0.3
					Ses.cal("ok_beden", at_isabet)
					s.binek.darbe_al(hasar * randf_range(0.85, 1.15), at_isabet)
					if is_instance_valid(atan):
						atan.isabet_etti.emit(s, hasar * 0.4)
					_saplan(s.binek, "")
					return true
		var nokta := Geometry3D.get_closest_points_between_segments(p0, p1, a, b)
		if nokta[0].distance_to(nokta[1]) > (0.4 if s.binek_canli() else s.govde_yaricap):
			continue
		var carpma: Vector3 = nokta[0]
		global_position = carpma - hiz.normalized() * 0.3
		if _kalkanla_bloklandi(s):
			Ses.cal("ok_kalkan", carpma)
			Efekt.kivilcim(carpma, 0.5)
			s.blokladi.emit(atan)
			s.kalkan_yipran(hasar * 0.35)
			_saplan(s.govde, "")
			return true
		var miktar := hasar * randf_range(0.85, 1.15)
		var kafa := carpma.y - g.y > s.govde_ust - 0.28
		if kafa:
			miktar *= 1.6
		s.set_meta("kafa", kafa)
		Ses.cal("ok_beden", carpma)
		Efekt.kan(carpma, hiz.normalized(), 0.6)
		s.darbe_al(atan, miktar, 0.25)
		if is_instance_valid(atan):
			atan.isabet_etti.emit(s, miktar)
		_saplan(s.govde, "")
		return true
	return false

## Okun yolu atın gövdesine (boyun–sağrı arası yatay kapsül) değiyor mu? Değiyorsa nokta.
func _at_carpisma(s: Savasci, p0: Vector3, p1: Vector3) -> Vector3:
	var at := s.binek
	var ileri := -at.global_transform.basis.z
	ileri.y = 0
	ileri = ileri.normalized()
	var m := at.global_position + Vector3.UP * 1.15
	var n := Geometry3D.get_closest_points_between_segments(p0, p1, m - ileri * 0.95, m + ileri * 1.05)
	if n[0].distance_to(n[1]) > 0.5:
		return Vector3.INF
	return n[0]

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
