class_name Savasci
extends Node
## Oyuncu ve yapay zekâ askerlerinin ortak dövüş bileşeni:
## can, takım, yönlü saldırı / blok durum makinesi ve isabet hesabı.
## Girdi (dokunuş ya da yapay zekâ kararı) dışarıdan saldiri_baslat / saldiri_birak /
## blok_baslat / blok_birak ile verilir. Zamanlamalar animasyonlardan gelir (Anims.ATAK).

enum Yon { TEPE, SOL, SAG, DURT }
enum Durum { BOSTA, KALDIR, VURUS, TOPARLAN, BLOK, SERSEM, OLU }

static var hepsi: Array[Savasci] = []

signal hasar_aldi(saldiran: Savasci, miktar: float)
signal blokladi(saldiran: Savasci)
signal kalkan_kirildi
signal saldirisi_bloklandi(savunan: Savasci)
signal isabet_etti(hedef: Savasci, miktar: float)
signal oldu(kendisi: Savasci)
signal bozguna_ugradi
signal durum_degisti(yeni: int)
## Tam zamanında yapılan blok (saldıran uzun sendeler, savunan karşı saldırı fırsatı kazanır).
signal kusursuz_blok(saldiran: Savasci)
signal savusturuldu
signal kritik_vurdu(hedef: Savasci, miktar: float)
const Kritik := preload("res://kod/dovus/kritik.gd")
## Dayanıklılığı bitmişken darbe bloklandı: savunma çöktü.
signal savunma_coktu(saldiran: Savasci)

@export var takim := 0:
	set(deger):
		if takim != deger:
			takim = deger
			_rakipler.clear()

## Yalnız takım üyeliği önbellekte tutulur. Can, kaçış ve konum anlık okunur.
## Sıra hepsi ile aynıdır, böylece eşit puanlar ve rastgele seçim sırası korunur.
static var _rakipler := {}

func rakipler() -> Array[Savasci]:
	if not _rakipler.has(takim):
		var liste: Array[Savasci] = []
		for s in hepsi:
			if s.takim != takim:
				liste.append(s)
		liste.make_read_only()
		_rakipler[takim] = liste
	return _rakipler[takim]
@export var ad := "Asker"
## Öldürme listesinde görünen tür adı (Kılıçlı, Okçu, Süvari...).
var tur_adi := "Piyade"
@export var oyuncu_mu := false
@export var azami_can := 100.0
@export var hasar := 34.0
@export var menzil := 1.9
@export var isabet_acisi := 75.0
@export var sersem_suresi := 0.55
@export var blok_sersem_suresi := 0.65

var can := 100.0
var durum := Durum.BOSTA
var yon := Yon.TEPE
var durum_suresi := 0.0  # bu durumda geçen süre
var guc := 1.0
## Moral 0..100; düşünce asker bozguna uğrar ve kaçar (oyuncu hariç).
var moral := 80.0
var kaciyor := false
## Sınıf özellikleri: animasyon kümesi ("" ya da "ik_"), kalkanı var mı (okları tutar),
## blok kırıcı mı (balta: bloklansa bile savunanı sarsar), seçilen saldırı animasyonu.
var kume := ""
var kalkan := true
## Kalkanı olmayan sınıflar dayanıklılık kullanmaz.
var savrulma := Vector3.ZERO
var kalkan_can := -1.0
var kalkan_azami := 0.0
var blok_kirici := false
var atak_anahtar := "atak_tepe"
## Vuruş kapsülü (ok isabeti ve yakın dövüş menzili için); atlılarda daha büyük.
var govde_alt := 0.15
var govde_ust := 1.78
var govde_yaricap := 0.32

var govde: Node3D  # konum ve yön için (CharacterBody3D)
## Bindiği at (yaya ise null). Darbelerin bir kısmı ata gelir.
var binek: AtModeli = null
## Tekme: hasarı az ama bloğu deler, kalkanın arkasına saklanan rakibi sendeletir.
var tekmeliyor := false
var _birakildi := false
var _isabet_cozuldu := false
var _sersem := 0.0
var _zaman: Dictionary = {}

## Dayanıklılık (0..100): saldırı, tekme ve bloklanan her darbe harcar; boşta dolar.
## Bitince vuruşlar zayıflar ve gelen darbe bloğu çökertir.
const AZAMI_DAYANIKLILIK := 100.0
var dayaniklilik := AZAMI_DAYANIKLILIK
var _dinlenme := 0.0
## Blok bu süreden kısa bir süre önce kaldırıldıysa "kusursuz blok" sayılır.
const KUSURSUZ_PENCERE := 0.28
## Kusursuz bloktan sonra karşı saldırı penceresi (hızlı ve güçlü vuruş).
var karsi_firsat := 0.0
var _karsi_atak := false

func harca(miktar: float) -> void:
	dayaniklilik = maxf(0.0, dayaniklilik - miktar)
	_dinlenme = 0.7

func yorgun() -> bool:
	return dayaniklilik < 15.0

## Silahın ağırlığına göre saldırı bedeli.
func saldiri_bedeli() -> float:
	var temel := 16.0 if kume == "ik_" else (14.0 if blok_kirici else 11.0)
	match yon:
		Yon.TEPE: return temel + 3.0
		Yon.DURT: return temel - 2.0
	return temel

func savusturabilir() -> bool:
	return durum == Durum.BLOK and durum_suresi <= KUSURSUZ_PENCERE and not yorgun()

func _ready() -> void:
	can = azami_can
	govde = get_parent()

func _enter_tree() -> void:
	hepsi.append(self)
	_rakipler.clear()

func _exit_tree() -> void:
	hepsi.erase(self)
	_rakipler.clear()

## Oyuncu ölünce bir askerinin yerine geçer: savaşçı yeniden ayağa kalkar.
func dirilt(yeni_can: float) -> void:
	savrulma = Vector3.ZERO
	can = clampf(yeni_can, 1.0, azami_can)
	dayaniklilik = AZAMI_DAYANIKLILIK
	karsi_firsat = 0.0
	kaciyor = false
	_gec(Durum.BOSTA)

func canli() -> bool:
	return durum != Durum.OLU

## Savaşan (ölmemiş ve kaçmayan) mı?
func binek_canli() -> bool:
	return binek != null and is_instance_valid(binek) and not binek.olu

## Savaştan ölmeden çıkar (atı ölen atlı yaya askere dönüşürken eski bileşen).
func sessiz_cik() -> void:
	durum = Durum.OLU
	hepsi.erase(self)
	_rakipler.clear()

## Bu saldırının hedefin atına gelme olasılığı.
func _ata_gelme_sansi() -> float:
	if binek_canli():
		return 0.15  # atlıdan atlıya: çoğunlukla biniciye
	var sans := 0.25
	if yon == Yon.DURT: sans += 0.1
	if menzil >= 2.5: sans += 0.15  # mızrak atı hedefler
	return sans

func savasiyor() -> bool:
	return durum != Durum.OLU and not kaciyor

func moral_degis(miktar: float) -> void:
	if oyuncu_mu or not canli():
		return
	moral = clampf(moral + miktar, 0.0, 100.0)
	if moral < 18.0 and not kaciyor:
		kaciyor = true
		bozguna_ugradi.emit()
		if durum == Durum.BLOK or durum == Durum.KALDIR:
			_gec(Durum.BOSTA)

func hareket_edebilir() -> bool:
	return durum == Durum.BOSTA or durum == Durum.BLOK

## Kaldırma ilerlemesi 0..1 (arayüz için)
func kaldirma_orani() -> float:
	if durum != Durum.KALDIR or _zaman.is_empty():
		return 0.0
	return clampf(durum_suresi / (_zaman.tepe - _zaman.bas), 0.0, 1.0)

static func dogru_blok(saldiri: int) -> int:
	# Soldan gelen darbe savunanın sağına iner.
	match saldiri:
		Yon.SOL: return Yon.SAG
		Yon.SAG: return Yon.SOL
	return saldiri

static func yon_adi(y: int) -> String:
	return ["Tepeden", "Sol", "Sağ", "Dürtme"][y]

# ------------------------------------------------------------------ girdi

func saldiri_baslat(y: int) -> void:
	if not hareket_edebilir() or y < Yon.TEPE or y > Yon.DURT:
		return
	yon = y
	tekmeliyor = false
	_karsi_atak = karsi_firsat > 0.0
	karsi_firsat = 0.0
	harca(saldiri_bedeli() * (0.5 if _karsi_atak else 1.0))
	atak_anahtar = Anims.atak_sec(kume, y)
	_zaman = Anims.ATAK[atak_anahtar]
	_birakildi = false
	_gec(Durum.KALDIR)

func tekme() -> void:
	if not hareket_edebilir():
		return
	if durum == Durum.BLOK:
		_gec(Durum.BOSTA)
	yon = Yon.DURT
	tekmeliyor = true
	_karsi_atak = false
	harca(14.0)
	atak_anahtar = "tekme"
	_zaman = Anims.ATAK["tekme"]
	_birakildi = true
	_gec(Durum.KALDIR)

# Sistemin iptal ettiği dokunuş vuruş başlatmaz. Başlamış vuruşu geri alma.
func hazirligi_iptal_et() -> void:
	if durum == Durum.KALDIR and not _birakildi:
		_gec(Durum.BOSTA)

func saldiri_birak() -> void:
	if durum == Durum.KALDIR:
		_birakildi = true

func blok_baslat(y: int) -> void:
	if durum == Durum.BOSTA or durum == Durum.BLOK:
		yon = y
		if durum != Durum.BLOK:
			_gec(Durum.BLOK)

func blok_yonu(y: int) -> void:
	if durum == Durum.BLOK:
		yon = y

func blok_birak() -> void:
	if durum == Durum.BLOK:
		_gec(Durum.BOSTA)

# ------------------------------------------------------------------ döngü

func _process(delta: float) -> void:
	if durum == Durum.OLU:
		return
	durum_suresi += delta
	karsi_firsat = maxf(0.0, karsi_firsat - delta)
	_dinlenme -= delta
	if _dinlenme <= 0.0 and dayaniklilik < AZAMI_DAYANIKLILIK:
		var dolum := 10.0 if durum == Durum.BLOK else (18.0 if durum == Durum.BOSTA else 4.0)
		dayaniklilik = minf(AZAMI_DAYANIKLILIK, dayaniklilik + dolum * delta)
	match durum:
		Durum.KALDIR:
			var tam: float = _zaman.tepe - _zaman.bas
			# En az yarısı kaldırılmadan vurulamaz; tam kaldırılınca bırakılana kadar bekler.
			# Karşı saldırıda kaldırma kısa sürer ve vuruş tam güçtedir.
			var en_az := 0.2 if _karsi_atak else 0.5
			if _birakildi and durum_suresi >= tam * en_az:
				guc = 1.0 if _karsi_atak else lerpf(0.6, 1.0, clampf(durum_suresi / tam, 0.0, 1.0))
				if yorgun():
					guc *= 0.7
				_isabet_cozuldu = false
				_gec(Durum.VURUS)
		Durum.VURUS:
			if not _isabet_cozuldu and durum_suresi >= _zaman.vurus - _zaman.tepe:
				_isabet_cozuldu = true
				_isabet_coz()
			if durum == Durum.VURUS and durum_suresi >= _zaman.vurus - _zaman.tepe + 0.08:
				_gec(Durum.TOPARLAN)
		Durum.TOPARLAN:
			if durum_suresi >= (_zaman.son - _zaman.vurus) * 0.8:
				_gec(Durum.BOSTA)
		Durum.SERSEM:
			if durum_suresi >= _sersem:
				_gec(Durum.BOSTA)

func _gec(d: int) -> void:
	durum = d
	durum_suresi = 0.0
	if d == Durum.VURUS:
		Ses.cal("savur", _ses_noktasi(), lerpf(-4.0, 0.0, guc))
	durum_degisti.emit(d)

func _ses_noktasi(yukseklik := 1.3) -> Vector3:
	return govde.global_position + Vector3.UP * yukseklik

func _isabet_coz() -> void:
	var hedef := _hedef_bul()
	if hedef == null:
		return
	if tekmeliyor:
		var ara := hedef.govde.global_position - govde.global_position
		ara.y = 0
		if ara.length() > 1.6 + (hedef.govde_yaricap - 0.32) or hedef.govde is Atli:
			return
		Ses.cal("darbe", hedef._ses_noktasi(1.0), -4.0, 0.8)
		hedef.darbe_al(self, 6.0, 1.0)
		isabet_etti.emit(hedef, 6.0)
		if hedef.govde is CharacterBody3D:
			(hedef.govde as CharacterBody3D).velocity += ara.normalized() * 3.5
		return
	# Atlıya yapılan darbe bazen ata gelir (binicinin bloğu atı korumaz).
	if hedef.binek_canli() and randf() < _ata_gelme_sansi():
		var am := hasar * guc
		if yon == Yon.DURT: am *= 1.1
		if menzil >= 2.5: am *= 1.35
		var ara_at := govde.global_position - hedef.binek.global_position
		ara_at.y = 0
		hedef.binek.darbe_al(am, hedef.binek.global_position + Vector3.UP * 1.15 + ara_at.normalized() * 0.45)
		isabet_etti.emit(hedef, am * 0.5)
		return
	# Yandan / arkadan gelen darbe bloklanamaz ve daha ağır yaralar.
	var arkadan := _arkadan_mi(hedef)
	if hedef.durum == Durum.BLOK and hedef.yon == dogru_blok(yon) and not arkadan:
		Ses.cal("celik", hedef._ses_noktasi())
		Efekt.kivilcim(hedef._ses_noktasi(1.35) - hedef.govde.global_transform.basis.z * 0.45)
		var bedel := 7.0 * guc
		if blok_kirici or kume == "ik_": bedel *= 1.4
		if not hedef.kalkan: bedel *= 1.2
		elif hedef.kalkan_can >= 0.0: hedef.kalkan_yipran(bedel * 1.3)
		var tam_blok := hedef.savusturabilir()
		if tam_blok:
			hedef.harca(bedel * 0.35)
			hedef.karsi_firsat = 1.1
		hedef.blokladi.emit(self)
		saldirisi_bloklandi.emit(hedef)
		if tam_blok:
			# Tam zamanında blok: saldıran dengesini kaybeder, savunan karşılık verir.
			hedef.kusursuz_blok.emit(self)
			savusturuldu.emit()
			sersemle(blok_sersem_suresi + 0.45)
			return
		if hedef.dayaniklilik < bedel:
			# Yorgun savunma çöker: kalkan/silah düşer gibi açılır, savunan sendeler.
			hedef.harca(bedel)
			hedef.karsi_firsat = 0.0
			hedef.savunma_coktu.emit(self)
			hedef.sersemle(0.6)
			return
		hedef.harca(bedel)
		if blok_kirici:
			# Ağır balta kalkanı sarsar: savunan kısa süre sendeler, saldıran pek etkilenmez.
			hedef.sersemle(0.5)
			sersemle(0.2)
		else:
			sersemle(blok_sersem_suresi)
		return
	var miktar := hasar * guc
	if yon == Yon.TEPE: miktar *= 1.15
	elif yon == Yon.DURT: miktar *= 0.9
	if _karsi_atak: miktar *= 1.25
	if arkadan:
		miktar *= 1.15
		hedef.moral_degis(-3.0)
	# Sendeleyen ya da saldırı kaldırırken yakalanan rakip daha ağır yara alır.
	var acik := hedef.durum == Durum.SERSEM or hedef.durum == Durum.KALDIR
	if acik:
		miktar *= 1.15
	var kritik := Kritik.carpan(guc, dayaniklilik, _karsi_atak, arkadan, acik)
	miktar *= kritik
	Ses.cal("darbe", hedef._ses_noktasi(1.2))
	Efekt.kan(hedef._ses_noktasi(1.25), -govde.global_transform.basis.z)
	hedef.darbe_al(self, miktar)
	isabet_etti.emit(hedef, miktar)
	if kritik > 1.0:
		kritik_vurdu.emit(hedef, miktar)

## Saldıran, hedefin önündeki ~140°'lik yayın dışında mı?
func _arkadan_mi(hedef: Savasci) -> bool:
	var ara := govde.global_position - hedef.govde.global_position
	ara.y = 0
	if ara.length_squared() < 0.0001:
		return false
	var ileri := -hedef.govde.global_transform.basis.z
	ileri.y = 0
	return ileri.normalized().dot(ara.normalized()) < cos(deg_to_rad(85.0))

func _hedef_bul() -> Savasci:
	var en_iyi: Savasci = null
	var en_iyi_puan := INF
	var konum := govde.global_position
	var ileri := -govde.global_transform.basis.z
	ileri.y = 0
	ileri = ileri.normalized()
	for s in rakipler():
		if not s.canli():
			continue
		var ara := s.govde.global_position - konum
		ara.y = 0
		var mesafe := ara.length()
		if mesafe > menzil + 0.35 + (s.govde_yaricap - 0.32):
			continue
		var aci := 0.0 if mesafe < 0.01 else rad_to_deg(ileri.angle_to(ara))
		if aci > isabet_acisi * 0.5:
			continue
		var puan := mesafe + aci * 0.02
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

## Hareket kodu her karede hızı yeniden kurar. Darbe hızını ayrıca sönümle.
func itme_hizi(delta: float) -> Vector3:
	var v := savrulma
	savrulma = savrulma.move_toward(Vector3.ZERO, 14.0 * delta)
	return v

func kalkan_kur(gorsel: AskerGorsel, guc: float) -> void:
	kalkan = guc > 0.0 and gorsel._kalkan_ek != null
	kalkan_azami = guc if kalkan else 0.0
	kalkan_can = kalkan_azami
	if not kalkan:
		return
	kalkan_kirildi.connect(func():
		if is_instance_valid(gorsel) and is_instance_valid(gorsel._kalkan_ek):
			gorsel._kalkan_ek.visible = false
		Ses.cal("celik", _ses_noktasi(), 1.0, 0.6))


func kalkan_yipran(m: float) -> void:
	if m <= 0.0 or kalkan_can < 0.0 or not kalkan:
		return
	kalkan_can = maxf(0.0, kalkan_can - m)
	if kalkan_can <= 0.0:
		kalkan = false
		kalkan_kirildi.emit()

func darbe_al(saldiran: Savasci, miktar: float, sersem := -1.0) -> void:
	if not canli():
		return
	can -= miktar
	hasar_aldi.emit(saldiran, miktar)
	if can <= 0.0:
		can = 0.0
		_gec(Durum.OLU)
		if Savas.ornek != null:
			Savas.ornek.olum_kaydi(saldiran, self)
		oldu.emit(self)
		get_tree().create_timer(0.75).timeout.connect(func():
			if is_instance_valid(govde): Ses.cal("dusme", govde.global_position + Vector3.UP * 0.3))
		get_tree().create_timer(1.3).timeout.connect(func():
			if is_instance_valid(govde) and not (govde is Atli):
				Efekt.kan_golu(govde.global_position - govde.global_transform.basis.z * randf_range(-0.6, 0.6)))
		return
	sersemle(sersem_suresi if sersem < 0.0 else sersem)

func sersemle(sure: float) -> void:
	_sersem = sure
	_birakildi = false
	_gec(Durum.SERSEM)

## Bu savaşçıya kılıç kaldırmış en yakın düşman (gösterge ve yapay zekâ için).
func tehdit_bul(azami: float) -> Savasci:
	var en_iyi: Savasci = null
	var en_yakin := azami
	for s in rakipler():
		if not s.canli():
			continue
		if s.durum != Durum.KALDIR and s.durum != Durum.VURUS:
			continue
		var ara := govde.global_position - s.govde.global_position
		ara.y = 0
		var d := ara.length()
		if d > en_yakin:
			continue
		var s_ileri := -s.govde.global_transform.basis.z
		s_ileri.y = 0
		if rad_to_deg(s_ileri.angle_to(ara)) > 50.0:
			continue
		en_yakin = d
		en_iyi = s
	return en_iyi
