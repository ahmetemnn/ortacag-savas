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
## Bu savaşçının darbesi rakibin kalkanını kırdı
signal kalkan_kirdi(hedef: Savasci)
## Kaldırdığı vuruşu bozdu (1.4.3)
signal sahte_yapti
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

## OC-0027 · Yakınlık ızgarası. 0.38'de 30 Hz fizik adımı 60 kare hızında her iki
## karede bir çalışır ve her yapay zekâ gövdesi itişme, tehdit ve çiğneme için bütün
## `hepsi` listesini tarar (O(n²)). 200 katılımcıda bu taramalar fizik karesini
## sıçratır. Izgara fizik adımı başına en çok bir kez, ilk sorguda kurulur.
## Sorgu, yarıçap + pay içindeki hücrelerdeki savaşçıları `hepsi` sırasıyla döndürür.
## Liste gerçek komşuların üst kümesidir, çağıran kod mesafe ve durum filtrelerini
## anlık konumla aynen uygular. Böylece toplama sırası, eşit puanlar ve rastgele sayı
## sırası tam tarama ile aynı kalır. Adım içindeki hareket (en hızlı at 9,5 m/sn,
## 1/30 sn'de 0,32 m) IZGARA_PAY ile karşılanır. Fizik adımı dışındaki ve küçük
## savaşlardaki sorgular doğrudan `hepsi` listesini kullanır.
const IZGARA_HUCRE := 4.0
const IZGARA_PAY := 2.0
## Bu sayının altında tam tarama zaten ucuzdur (düello, eğitim, küçük çatışma).
const IZGARA_ESIK := 48
## Daha büyük (veya INF/NaN) yarıçapta hücre taraması tam taramadan pahalıdır.
const IZGARA_AZAMI_YARICAP := 40.0
## Testler tam taramayla karşılaştırmak için kapatabilir (ayar dosyasına yazılmaz).
static var izgara_acik := true
static var _surum := 0
static var _izgara := {}
static var _izgara_liste: Array[Savasci] = []
static var _izgara_her_yer := PackedInt32Array()
static var _izgara_adim := -1
static var _izgara_surum := -1
static var izgara_kurulum := 0

static func _izgara_kur(adim: int) -> void:
	_izgara.clear()
	_izgara_liste = hepsi.duplicate()
	_izgara_her_yer.clear()
	for i in _izgara_liste.size():
		var g := _izgara_liste[i].govde as Node3D
		if g == null or not g.is_inside_tree():
			_izgara_her_yer.append(i)  # konumu bilinmeyen her sorguya eklenir
			continue
		var p := g.global_position
		var k := _hucre(floori(p.x / IZGARA_HUCRE), floori(p.z / IZGARA_HUCRE))
		var h: PackedInt32Array = _izgara.get(k, PackedInt32Array())
		h.append(i)
		_izgara[k] = h
	_izgara_adim = adim
	_izgara_surum = _surum
	izgara_kurulum += 1

static func _hucre(x: int, z: int) -> int:
	return (x + 32768) * 65536 + (z + 32768)

## `p` çevresinde `yaricap` içindeki savaşçıların üst kümesi, `hepsi` sırasıyla.
## Dönen dizi değiştirilmemelidir (küçük savaşta doğrudan `hepsi` döner).
static func yakindakiler(p: Vector3, yaricap: float) -> Array[Savasci]:
	if not izgara_acik or hepsi.size() < IZGARA_ESIK or not Engine.is_in_physics_frame() \
			or not (yaricap <= IZGARA_AZAMI_YARICAP):
		return hepsi
	var adim := Engine.get_physics_frames()
	if adim != _izgara_adim or _surum != _izgara_surum:
		_izgara_kur(adim)
	var r := yaricap + IZGARA_PAY
	var x0 := floori((p.x - r) / IZGARA_HUCRE)
	var x1 := floori((p.x + r) / IZGARA_HUCRE)
	var z0 := floori((p.z - r) / IZGARA_HUCRE)
	var z1 := floori((p.z + r) / IZGARA_HUCRE)
	var sira := _izgara_her_yer.duplicate()
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var h = _izgara.get(_hucre(x, z))
			if h != null:
				sira.append_array(h)
	sira.sort()
	var sonuc: Array[Savasci] = []
	sonuc.resize(sira.size())
	for i in sira.size():
		sonuc[i] = _izgara_liste[sira[i]]
	return sonuc

## OC-0029 · `p` çevresinde `yaricap` (yatay) içinde, `haric` gövdesinin maskesiyle
## çarpışabilen başka bir savaşçı gövdesi var mı? Ceset uykusu için: yakınında itebilecek
## bir gövde olan ceset uyumaz. Izgarayı kullanır, dizi ayırmaz ve ilk eşleşmede döner.
static func govde_yakinda(p: Vector3, yaricap: float, haric: CollisionObject3D) -> bool:
	var r2 := yaricap * yaricap
	var maske := haric.collision_mask
	if not izgara_acik or hepsi.size() < IZGARA_ESIK or not Engine.is_in_physics_frame() \
			or not (yaricap <= IZGARA_AZAMI_YARICAP):
		for s in hepsi:
			if _carpan(s, p, r2, maske, haric):
				return true
		return false
	var adim := Engine.get_physics_frames()
	if adim != _izgara_adim or _surum != _izgara_surum:
		_izgara_kur(adim)
	for i in _izgara_her_yer:
		if _carpan(_izgara_liste[i], p, r2, maske, haric):
			return true
	var r := yaricap + IZGARA_PAY
	for x in range(floori((p.x - r) / IZGARA_HUCRE), floori((p.x + r) / IZGARA_HUCRE) + 1):
		for z in range(floori((p.z - r) / IZGARA_HUCRE), floori((p.z + r) / IZGARA_HUCRE) + 1):
			var h = _izgara.get(_hucre(x, z))
			if h == null:
				continue
			for i in h:
				if _carpan(_izgara_liste[i], p, r2, maske, haric):
					return true
	return false

static func _carpan(s: Savasci, p: Vector3, r2: float, maske: int, haric: CollisionObject3D) -> bool:
	if not is_instance_valid(s) or not is_instance_valid(s.govde):
		return false
	var g := s.govde as CollisionObject3D
	if g == null or g == haric or not g.is_inside_tree() \
			or (g.collision_layer & maske) == 0:
		return false
	var q := g.global_position
	return (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z) < r2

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
## OC-0027: ölüm/diriliş ve kaçış değişince `canlilik_surumu` artar. Birlik canlı
## sayısı önbelleği bu sayaçla geçersizlenir.
static var canlilik_surumu := 0
var durum := Durum.BOSTA:
	set(d):
		if (d == Durum.OLU) != (durum == Durum.OLU):
			canlilik_surumu += 1
		durum = d
var yon := Yon.TEPE
var durum_suresi := 0.0  # bu durumda geçen süre
const SilahDengesi := preload("res://kod/dovus/silah_dengesi.gd")
var silah_sinifi := ""
var guc := 1.0
## Moral 0..100; düşünce asker bozguna uğrar ve kaçar (oyuncu hariç).
var moral := 80.0
var zeka_tepki := 1.0
var zeka_blok := 1.0
var zeka_isabet := 1.0
var zeka_saldirganlik := 1.0
var zeka_tehdit := 1.0
var zeka_moral := 1.0
var zeka_tecrube := 0
var birlik_lideri := false

func zorluk_uygula(p: Dictionary) -> void:
	zeka_tepki = p.get("tepki", 1.0)
	zeka_blok = p.get("blok", 1.0)
	zeka_isabet = p.get("isabet", 1.0)
	zeka_saldirganlik = p.get("saldirganlik", 1.0)
	zeka_tehdit = p.get("tehdit", 1.0)
	zeka_moral = p.get("moral", 1.0)

func zeka_beceri(temel: float, carpan: float) -> float:
	return clampf(temel * carpan + float(zeka_tecrube) * 0.006, 0.0, 1.0)

func _zeka_isabet(hedef: Savasci, miktar: float) -> void:
	if not oyuncu_mu and hedef != null and hedef.takim != takim and miktar > 0.0 and canli():
		zeka_tecrube = mini(10, zeka_tecrube + 1)

var kaciyor := false:
	set(k):
		if k != kaciyor:
			canlilik_surumu += 1
		kaciyor = k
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
var olmez := false  # eğitmen, düello dersine kadar yıkılmaz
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

## Siper: yerini tutan yaya önden geleni daha az yarayla karşılar ve sert vurur. Koşan nefesini tüketir.
const SIPER_SURE := 1.2
const SIPER_VURUS := 1.2
const SIPER_KORUMA := 0.78
const KOSU_BEDELI := 9.0  # saniyede; dinlenme hızından bağımsız
const KOSU_TABAN := 30.0
var siper := 0.0
var kosu := 0.0

## Fizik adımında bir çağrılır: tutuyor (saftaki yerinde duruyor), kosuyor (düşmana doğru serbest koşu)
func durus(tutuyor: bool, kosuyor: bool, delta: float) -> void:
	siper = minf(SIPER_SURE, siper + delta) if tutuyor else maxf(0.0, siper - delta * 1.5)
	if kosuyor:
		kosu += delta
		if kosu > 1.5 and dayaniklilik > KOSU_TABAN:
			harca(KOSU_BEDELI * delta)
	else:
		kosu = 0.0

func siperde() -> bool:
	return siper >= SIPER_SURE * 0.5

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
	isabet_etti.connect(_zeka_isabet)

func _enter_tree() -> void:
	hepsi.append(self)
	_surum += 1
	_rakipler.clear()

func _exit_tree() -> void:
	hepsi.erase(self)
	_surum += 1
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
## Atı ölen binicinin eski bileşeni de OLU olur ama kendisi yaya sürer; öldürme sayılmaz.
var attan_dustu := false

func oldu_mu() -> bool:
	return not canli() and not attan_dustu

func sessiz_cik() -> void:
	attan_dustu = true
	durum = Durum.OLU
	hepsi.erase(self)
	_surum += 1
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
	moral = clampf(moral + (miktar * zeka_moral if miktar < 0.0 else miktar), 0.0, 100.0)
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

const SAHTE_EN_AZ := 0.12  # rakibin görebileceği kadar kaldırılmış olmalı
const SAHTE_BEDEL := 8.0
const ALDANMA_SURESI := 0.7
## Sahte hamleye kapıldı: gardını eski yönde tutar, yeni yöne çevirmez.
var aldandi := 0.0

## Kaldırılmış vuruşu bozar. Vuruşu izleyen becerisiz rakip gardını o yönde bırakır.
func sahte_hamle() -> bool:
	if durum != Durum.KALDIR or _birakildi or tekmeliyor or durum_suresi < SAHTE_EN_AZ or yorgun():
		return false
	harca(SAHTE_BEDEL)
	_karsi_atak = false
	for s in yakindakiler(govde.global_position, menzil + 1.6):
		if s.takim == takim or not s.canli():
			continue
		s.sahteye_bak(self)
	_gec(Durum.BOSTA)
	Ses.cal("savur", _ses_noktasi(), -9.0, 1.25)
	sahte_yapti.emit()
	return true

func sahteye_bak(yapan: Savasci) -> void:
	if oyuncu_mu or govde is Atli or not govde.has_method("sahteye_kapil"):
		return
	var ara := yapan.govde.global_position - govde.global_position
	ara.y = 0.0
	if (-govde.global_basis.z).dot(ara.normalized()) < 0.5:
		return
	govde.sahteye_kapil(yapan)

func kargi_hazir() -> bool:
	return durum == Durum.KALDIR and not tekmeliyor and not _birakildi and not _isabet_cozuldu

## Animasyon devam eder, temas bu saldırının tek isabeti olarak sayılır.
func kargi_vurdu() -> void:
	_isabet_cozuldu = true
	saldiri_birak()

func saldiri_birak() -> void:
	if durum == Durum.KALDIR:
		if not _birakildi:
			Ses.insan("bagir", _ses_noktasi(1.6), 0.16)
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
	aldandi = maxf(0.0, aldandi - delta)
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
	if d == Durum.KALDIR:
		_isabet_cozuldu = false
	if d == Durum.VURUS:
		Ses.cal("savur", _ses_noktasi(), lerpf(-4.0, 0.0, guc))
	durum_degisti.emit(d)

func _ses_noktasi(yukseklik := 1.3) -> Vector3:
	return govde.global_position + Vector3.UP * yukseklik

func saldiri_hareket_carpani() -> float:
	if durum != Durum.KALDIR and durum != Durum.VURUS and durum != Durum.TOPARLAN:
		return 1.0
	if tekmeliyor or binek_canli():
		return 1.0
	return SilahDengesi.hareket_carpani(silah_sinifi)

func _silah_carpani(hedef: Savasci) -> float:
	if silah_sinifi.is_empty() or binek_canli() or hedef.binek_canli():
		return 1.0
	var ara := hedef.govde.global_position - govde.global_position
	ara.y = 0.0
	var mesafe := ara.length()
	var hiz := 0.0
	if mesafe > 0.001 and govde is CharacterBody3D:
		hiz = (govde as CharacterBody3D).velocity.dot(ara / mesafe)
	return SilahDengesi.hasar_carpani(silah_sinifi, mesafe, menzil, hiz, yon == Yon.DURT)

enum Bolge { GOVDE, BAS, KOL, BACAK }
const ZIRH_YUVASI := ["govde", "bas", "eldiven", "bacak"]
var koruma := {}
var zirh_malzeme := {}
const TemasSesi := preload("res://kod/oyun/temas_sesi.gd")

## Balta, topuz ve iki elli silahın darbesi daha tok duyulur
func agir_silah() -> bool:
	return kume == "ik_" or silah_sinifi in ["balta", "topuz", "iki_elli"]

func bolge_sesi(bolge: Bolge, varsayilan := "darbe") -> String:
	return TemasSesi.efekt(zirh_malzeme.get(ZIRH_YUVASI[bolge], ""), varsayilan)

func _zirh_carpani(hedef: Savasci, bolge: Bolge) -> float:
	var oran := clampf(float(hedef.koruma.get(ZIRH_YUVASI[bolge], 0.0)), 0.0, 0.15)
	if silah_sinifi == "topuz":
		oran *= 0.25
	elif silah_sinifi == "mizrak" and yon == Yon.DURT:
		oran *= 0.75
	return 1.0 - oran


const BOLGE_HASARI := [1.0, 1.15, 0.90, 0.80]

## Yaya silahı kot farkının yarısını takip eder. Işın ve kan aynı noktayı kullanır.
func _temas_orani(hedef: Savasci) -> float:
	if tekmeliyor or binek_canli() or hedef.binek_canli():
		return 0.65
	var kot := govde.global_position.y - hedef.govde.global_position.y
	var boy := maxf(0.01, hedef.govde_ust - hedef.govde_alt)
	var oran := 0.93 if yon == Yon.TEPE else 0.65
	return clampf(oran + 0.5 * kot / boy, 0.05, 0.98)

func _bolge(oran: float, arkadan: bool) -> Bolge:
	if oran >= 0.85:
		return Bolge.BAS
	if oran < 0.42:
		return Bolge.BACAK
	if not arkadan and (yon == Yon.SOL or yon == Yon.SAG):
		return Bolge.KOL
	return Bolge.GOVDE

func _isabet_coz() -> void:
	var hedef := _hedef_bul()
	if hedef == null:
		return
	if tekmeliyor:
		var ara := hedef.govde.global_position - govde.global_position
		ara.y = 0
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
		Ses.cal("temas_tahta" if hedef.kalkan else "celik", hedef._ses_noktasi())
		Efekt.kivilcim(hedef._ses_noktasi(1.35) - hedef.govde.global_transform.basis.z * 0.45)
		var bedel := 7.0 * guc
		if blok_kirici or kume == "ik_": bedel *= 1.4
		elif silah_sinifi == "topuz": bedel *= 1.3
		if not hedef.kalkan: bedel *= 1.2
		elif hedef.kalkan_can >= 0.0:
			hedef.kalkan_yipran(bedel * 1.3)
			if not hedef.kalkan:
				kalkan_kirdi.emit(hedef)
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
	var miktar := hasar * guc * _silah_carpani(hedef)
	var oran := _temas_orani(hedef)
	if binek_canli() or hedef.binek_canli():
		if yon == Yon.TEPE:
			miktar *= 1.15
	else:
		var bolge := _bolge(oran, arkadan)
		miktar *= BOLGE_HASARI[bolge] * _zirh_carpani(hedef, bolge)
	if yon == Yon.DURT:
		miktar *= 0.9
	if _karsi_atak: miktar *= 1.25
	if not binek_canli() and siperde():
		miktar *= SIPER_VURUS
	if not arkadan and not hedef.binek_canli() and hedef.siperde():
		miktar *= SIPER_KORUMA
	if arkadan:
		miktar *= 1.15
		hedef.moral_degis(-3.0)
	# Sendeleyen ya da saldırı kaldırırken yakalanan rakip daha ağır yara alır.
	var acik := hedef.durum == Durum.SERSEM or hedef.durum == Durum.KALDIR
	if acik:
		miktar *= 1.15
	miktar *= yamac_carpani(govde.global_position.y - hedef.govde.global_position.y)
	if Dunya.savunma and hedef.takim != takim:
		# Yalnız saldıran takım tırmanır; surdaki savunan ön kenarda da sağlam basar
		if hedef.takim == Dunya.saldiran():
			miktar *= tirmanan_carpani(Vector3.ZERO, hedef.govde.global_position)
		else:
			miktar *= tirmanan_carpani(govde.global_position, Vector3.ZERO)
	var kritik := Kritik.carpan(guc, dayaniklilik, _karsi_atak, arkadan, acik)
	miktar *= kritik
	Ses.cal(hedef.bolge_sesi(_bolge(oran, arkadan)), hedef._ses_noktasi(1.2), lerpf(-3.0, 1.0, guc) + (1.5 if agir_silah() else 0.0), 0.8 if agir_silah() else 1.0)
	Efekt.kan(hedef._ses_noktasi(lerpf(hedef.govde_alt, hedef.govde_ust, oran)), -govde.global_transform.basis.z)
	hedef.darbe_al(self, miktar)
	isabet_etti.emit(hedef, miktar)
	if kritik > 1.0:
		kritik_vurdu.emit(hedef, miktar)

## Merdivende ya da mazgal ağzında dövüşen saldıran dengesizdir: çok yara alır, zayıf vurur.
static func _tirmaniyor(p: Vector3) -> bool:
	return p.y > 0.6 and p.z > Dunya.SUR_Z + 0.2

static func tirmanan_carpani(vuran: Vector3, vurulan: Vector3) -> float:
	return (3.0 if _tirmaniyor(vurulan) else 1.0) * (0.45 if _tirmaniyor(vuran) else 1.0)

## Yamaçta yukarıdan vuran üstündür. Sur ve merdivende geçerli değildir.
static func yamac_carpani(fark: float) -> float:
	if Dunya.tepeler.is_empty() or not is_finite(fark):
		return 1.0
	return 1.0 + 0.15 * clampf(fark / 0.8, -1.0, 1.0)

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
	var cikis := konum + Vector3.UP * lerpf(govde_alt, govde_ust, 0.65)
	var ileri := -govde.global_transform.basis.z
	ileri.y = 0
	ileri = ileri.normalized()
	for s in rakipler():
		if not s.canli():
			continue
		var hedef := s.govde.global_position
		var ara := hedef - konum
		ara.y = 0
		var mesafe := ara.length()
		var erisim := (1.6 if tekmeliyor else menzil + 0.35) + (s.govde_yaricap - 0.32)
		if mesafe > erisim or (tekmeliyor and s.govde is Atli):
			continue
		var aci := 0.0 if mesafe < 0.01 else rad_to_deg(ileri.angle_to(ara))
		if aci > isabet_acisi * 0.5:
			continue
		# Silahın erişimi üç boyutlu, yön seçimi yatay kalır.
		var temas := hedef + Vector3.UP * lerpf(s.govde_alt, s.govde_ust, 0.65)
		var uzaklik := cikis.distance_squared_to(temas)
		if uzaklik > erisim * erisim:
			continue
		# Önce gövdeler arası erişimi koru, ardından asıl darbe hattını denetle.
		temas.y = hedef.y + lerpf(s.govde_alt, s.govde_ust, _temas_orani(s))
		if cikis.distance_squared_to(temas) > erisim * erisim:
			continue
		var puan := sqrt(uzaklik) + aci * 0.02
		if puan < en_iyi_puan and _vurus_yolu_acik(cikis, temas, s.govde):
			en_iyi_puan = puan
			en_iyi = s
	return en_iyi

## Yalnız isabet anında ve daha iyi aday için sorgula. Birlikler arasındaki
## hedef tercihi korunur, taş duvar ve kapılar darbenin geçmesini engeller.
func _vurus_yolu_acik(bas: Vector3, son: Vector3, hedef: Node3D) -> bool:
	if bas.is_equal_approx(son):
		return true
	var haric: Array[RID] = []
	if govde is CollisionObject3D:
		haric.append(govde.get_rid())
	if hedef is CollisionObject3D:
		haric.append(hedef.get_rid())
	var sorgu := PhysicsRayQueryParameters3D.create(bas, son, 1, haric)
	sorgu.hit_from_inside = true
	var uzay := govde.get_world_3d().direct_space_state
	while true:
		var temas := uzay.intersect_ray(sorgu)
		if temas.is_empty():
			return true
		if not (temas.collider is CharacterBody3D) or haric.has(temas.rid):
			return false
		haric.append(temas.rid)
		sorgu.exclude = haric
	return false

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
		Ses.cal("kalkan_kir", _ses_noktasi())
		Efekt.kiymik(_ses_noktasi(1.25) - govde.global_basis.z * 0.45))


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
	can = can - miktar if not olmez else maxf(1.0, can - miktar)
	hasar_aldi.emit(saldiran, miktar)
	if can > 0.0 and miktar > 8.0:
		Ses.insan("aci", _ses_noktasi(1.5), 0.3)
	if can <= 0.0:
		can = 0.0
		_gec(Durum.OLU)
		Ses.insan("olum", _ses_noktasi(1.5), 0.7)
		if Savas.ornek != null:
			Savas.ornek.olum_kaydi(saldiran, self)
		oldu.emit(self)
		# Eski ordu ağaçtan çıkarıldıktan sonra queue_free henüz bitmemiş olabilir.
		if not is_inside_tree():
			return
		var kok := Efekt.kok
		get_tree().create_timer(0.75).timeout.connect(func():
			if _olum_efekti_gecerli(kok):
				Ses.cal("dusme", govde.global_position + Vector3.UP * 0.3))
		get_tree().create_timer(1.3).timeout.connect(func():
			if _olum_efekti_gecerli(kok) and not (govde is Atli):
				Efekt.kan_golu(govde.global_position - govde.global_transform.basis.z * randf_range(-0.6, 0.6)))
		return
	sersemle(sersem_suresi if sersem < 0.0 else sersem)

func _olum_efekti_gecerli(kok: Node3D) -> bool:
	return durum == Durum.OLU and is_inside_tree() and is_instance_valid(govde) \
		and govde.is_inside_tree() and kok == Efekt.kok

func sersemle(sure: float) -> void:
	karsi_firsat = 0.0
	_sersem = sure
	_birakildi = false
	_gec(Durum.SERSEM)

## Bu savaşçıya kılıç kaldırmış en yakın düşman (gösterge ve yapay zekâ için).
func tehdit_bul(azami: float) -> Savasci:
	var en_iyi: Savasci = null
	var en_yakin := azami
	for s in yakindakiler(govde.global_position, azami):
		if s.takim == takim or not s.canli():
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
