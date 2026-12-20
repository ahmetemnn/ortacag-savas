class_name CesetUyku
extends RefCounted
## OC-0029 · Ölü yaya gövdesinin fizik uykusu.
##
## Ölen asker ve okçu yatay hızını her adımda sıfırlar; ceset yalnız yerçekimi ve
## engelden çıkma ile hareket eder. Sabit bir zeminde (arazi, sur, kule) birkaç adım
## kıpırdamadan durduktan sonra `move_and_slide` ve engel taraması atlanır. Bu, ceset
## sayısı arttıkça fizik adımına binen sabit maliyeti kaldırır. Uyku, gerçek hareketin
## konumu birebir değiştirmediği durumlarla sınırlıdır; aynı tohumla oyun izi aynı kalır.
##
## Uyanma koşulları (aynı adımda gerçek hareket yeniden çalışır):
## - Yakında (YAKIN) cesedi itebilecek bir gövde var (canlı asker, atlı, oyuncu).
## - Altındaki zemin gövdesi silindi (mancınıkla yıkılan sur parçası, kırılan kapı).
## - Gövde dışarıdan taşındı (konum değişti).
## - Engel listesi değişti (yeni bir harita/engel kuruldu).
## - Güvenlik için her YOKLAMA adımında bir kez gerçek hareket denenir; bu adımda
##   ceset yer değiştirirse uyku bozulur, değiştirmezse hemen yeniden uyur.
## Hareketli ya da canlı bir gövdenin (AnimatableBody3D, başka bir asker) üstündeki
## ceset uyumaz. Canlı gövdelere dokunmaz: itişme ve çarpışma aynen kalır.

## Uykuya geçmek için gereken kıpırtısız adım sayısı (30 Hz'de 0,1 sn).
const ESIK := 3
## Uyurken her bu kadar adımda bir gerçek hareketle yoklama (30 Hz'de ~1 sn).
const YOKLAMA := 30
## Bu yatay yarıçapta çarpışabilen bir gövde varken ceset uyumaz ve uyuyorsa uyanır.
## En geniş gövde (atlı: 0,6 m uzaklıkta 0,5 m kapsül) ile ceset kapsülü (0,35 m) en çok
## 1,45 m'de değer; 0,35 m pay bırakılır. Denetim cesedin kendi hareket anında yapılır,
## o anda başka gövdelerin konumu sabittir. Canlıların cesedi itmesi böylece aynen kalır.
const YAKIN := 1.8

## Açıkken ceset uykusu uygulanır (karşılaştırma testleri kapatabilir).
static var acik := true
## Atlanan hareket adımı sayısı (test ve ölçüm için; yalnız artar).
static var atlanan := 0

var zemin_id := 0
var konum := Vector3.INF
var sakin := 0
var tik := 0
var engel_sayisi := -1

func uyuyor() -> bool:
	return zemin_id != 0

## Bu adımda hareket atlanabilir mi? Uyanma koşullarından biri oluşursa uyandırır.
func atla(g: CharacterBody3D) -> bool:
	if zemin_id == 0 or not acik:
		return false
	tik += 1
	if g.global_position != konum or Dunya.engeller.size() != engel_sayisi \
			or not is_instance_id_valid(zemin_id) \
			or Savasci.govde_yakinda(konum, YAKIN, g):
		uyandir()
		return false
	if tik % YOKLAMA == 0:
		# Yoklama: bu adım gerçek hareket çalışır. Ceset kıpırdamazsa sonra() aynı adımda
		# yeniden uyutur (sakin korunur); kıpırdarsa sayaç sıfırlanır.
		zemin_id = 0
		return false
	atlanan += 1
	return true

func uyandir() -> void:
	zemin_id = 0
	sakin = 0

## Gerçek hareketten sonra çağrılır: kıpırtısız adımları sayar, sabit zeminde uyutur.
func sonra(g: CharacterBody3D) -> void:
	var p := g.global_position
	var z := 0
	# Yalnız birebir aynı konumda kalan ceset sayılır: uyku hiçbir kaymayı dondurmaz.
	if acik and g.is_on_floor() and p == konum:
		z = sabit_zemin(g)
	konum = p
	if z == 0:
		sakin = 0
		return
	sakin += 1
	if sakin >= ESIK:
		zemin_id = z
		engel_sayisi = Dunya.engeller.size()
		tik = 0

## Son kaymada üstünde durulan sabit gövdenin kimliği; yoksa 0.
static func sabit_zemin(g: CharacterBody3D) -> int:
	for i in g.get_slide_collision_count():
		var c := g.get_slide_collision(i)
		if c.get_normal().y < 0.5:
			continue
		var o := c.get_collider()
		if o is StaticBody3D and not o is AnimatableBody3D:
			return o.get_instance_id()
	return 0
