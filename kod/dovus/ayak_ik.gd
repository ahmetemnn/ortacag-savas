extends SkeletonModifier3D
## Görsel ayak yerleşimi: yalnız yakın, yerdeki sakin savaşçı; fiziği ve saldırıyı değiştirmez.
## SkeletonModifier3D animasyon pozunu geri yükler; üst üste IK birikmez.
const UZAKLIK := 8.0
const BUTCE := 8 # kare başına en çok 8 gövde, 16 zemin ışını
const AZAMI_DUZELTME := 0.18
static var _kare := -1
static var _kullanilan := 0
static var _oyuncu_kare := -1
var gorsel: Node3D
var govde: CharacterBody3D
var _bacaklar: Array[Vector3i] = []
var _duzeltmeler := 0
var _isinlar := 0

func kur(g: Node3D, v: CharacterBody3D, s: Skeleton3D) -> void:
	gorsel = g
	govde = v
	for taraf in ["Left", "Right"]:
		var a := s.find_bone("mixamorig_" + taraf + "UpLeg")
		var b := s.find_bone("mixamorig_" + taraf + "Leg")
		var c := s.find_bone("mixamorig_" + taraf + "Foot")
		if a >= 0 and b >= 0 and c >= 0:
			_bacaklar.append(Vector3i(a, b, c))

func uygun() -> bool:
	if not is_instance_valid(gorsel) or not is_instance_valid(govde) or not govde.is_inside_tree():
		return false
	if gorsel.binici or not is_instance_valid(gorsel.savasci) or gorsel.savasci.durum != Savasci.Durum.BOSTA:
		return false
	if not govde.is_on_floor() or Vector2(govde.velocity.x, govde.velocity.z).length() > 1.6:
		return false
	if not gorsel._silah_gecis.is_empty() or gorsel._inis_kalan > 0.0 or gorsel._dusus_gosterildi:
		return false
	if gorsel.okcu_mu and govde.get("evre") != Okcu.Evre.HAZIR:
		return false
	if govde is Oyuncu:
		return true
	var kam := govde.get_viewport().get_camera_3d()
	return is_instance_valid(kam) and kam.global_position.distance_squared_to(govde.global_position) <= UZAKLIK * UZAKLIK and not kam.is_position_behind(govde.global_position + Vector3.UP)

## Skelet yerel/global pose uzayında çöz, dönüşleri ana ve alt kemiğe mutlak uygula.
## Ayak yönü korunur; yeni konum değişen bacak uzunluklarından gelir.
static func poz_uygula(s: Skeleton3D, b: Vector3i, hedef: Vector3, agirlik: float = 1.0) -> bool:
	var a := s.get_bone_global_pose(b.x)
	var o := s.get_bone_global_pose(b.y)
	var u := s.get_bone_global_pose(b.z)
	var sonuc := IkiKemikIK.coz(a.origin, o.origin, u.origin, hedef, o.origin, agirlik)
	if not sonuc.ok:
		return false
	a.basis = Basis(sonuc.kok_donus) * a.basis
	o.origin = sonuc.orta
	o.basis = Basis(sonuc.orta_donus) * o.basis
	u.origin = sonuc.uc
	s.set_bone_global_pose(b.x, a)
	s.set_bone_global_pose(b.y, o)
	s.set_bone_global_pose(b.z, u)
	return true

func _process_modification() -> void:
	if not uygun():
		return
	var s := get_skeleton()
	if s == null or not s.is_inside_tree():
		return
	var kare := Engine.get_process_frames()
	if _kare != kare:
		_kare = kare
		_kullanilan = 0
	# Oyuncu için bir yer saklanır; diğerleri toplam 7 ile sınırlı.
	if govde is Oyuncu:
		if _oyuncu_kare == kare:
			return
		_oyuncu_kare = kare
	else:
		if _kullanilan >= BUTCE - 1:
			return
		_kullanilan += 1
	var space := govde.get_world_3d().direct_space_state
	var taban := govde.global_position.y
	for b in _bacaklar:
		var p := s.to_global(s.get_bone_global_pose(b.z).origin)
		# Havaya kaldırılan ayağı zemine yapıştırma; animasyon yüksekliğini koru.
		if p.y - taban > 0.25 or p.y < taban - 0.10:
			continue
		var bas := Vector3(p.x, taban + 0.32, p.z)
		var son := Vector3(p.x, taban - 0.32, p.z)
		var q := PhysicsRayQueryParameters3D.create(bas, son, 1, [govde.get_rid()])
		var hit := space.intersect_ray(q)
		_isinlar += 1
		if hit.is_empty() or hit.normal.y < 0.6:
			continue
		var fark := clampf(float(hit.position.y) - taban, -AZAMI_DUZELTME, AZAMI_DUZELTME)
		if absf(fark) < 0.015:
			continue
		# Zemin farkını al, yürüyüşün ayak kaldırma yüksekliğini ve dönüşünü koru.
		if poz_uygula(s, b, s.to_local(p + Vector3.UP * fark), 0.8):
			_duzeltmeler += 1
