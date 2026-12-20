class_name Ok
extends Node3D
## Atılan ok: yer çekimiyle uçar, her karede uçtuğu doğru parçasını askerlerin
## gövde kapsülleriyle karşılaştırır. Kalkanla bloklayan (yüzü oka dönük) askere
## işlemez. İsabet ettiği yere saplanır ve bir süre sonra kaybolur.

const YERCEKIMI := 9.8
const GOVDE_YARICAP := 0.32
const KAFA_YUKSEKLIK := 1.5

var hiz := Vector3.ZERO
var atan: Savasci
var hasar := 30.0
var _saplandi := false
var _omur := 6.0
var _vizildadi := false

static func at(kok: Node, konum: Vector3, ilk_hiz: Vector3, atan_savasci: Savasci, hasar_degeri: float) -> Ok:
	var o := Ok.new()
	o.add_child(Silahlar.ok())
	o.hiz = ilk_hiz
	o.atan = atan_savasci
	o.hasar = hasar_degeri
	kok.add_child(o)
	o.global_position = konum
	o._yonel()
	return o

func _yonel() -> void:
	if hiz.length_squared() > 0.01:
		look_at(global_position + hiz, Vector3.UP if absf(hiz.normalized().y) < 0.99 else Vector3.RIGHT)

func _physics_process(delta: float) -> void:
	_omur -= delta
	if _omur <= 0.0:
		queue_free()
		return
	if _saplandi:
		return
	var p0 := global_position
	hiz.y -= YERCEKIMI * delta
	var p1 := p0 + hiz * delta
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
		queue_free()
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
	_omur = 10.0
	if ses != "":
		Ses.cal(ses, global_position)
	if hedef is Oyuncu:
		queue_free()  # oyuncuya saplanan ok birinci şahısta görüşü kapatmasın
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
