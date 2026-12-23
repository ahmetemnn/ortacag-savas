class_name Birlik
extends Node
## Bir grup askerin saf düzeni ve emri.
## Askerler saftaki yerlerine (yuva) giderler; emre göre ya yerlerini korur, ya
## hattı ilerletir, ya da serbest saldırırlar.

enum Emir { TUT, ILERLE, SALDIR, TAKIP }
## Saf düzeni: sık saf, kalkan duvarı (omuz omuza, kalkanlar kalkık; oklara karşı),
## dağınık (geniş aralık; ok yağmurunda daha az kayıp, ama tek tek kalırlar).
## Kademeli düzende arka sıra öndekilerin arasından görüş kazanır.
enum Duzen { SAF, KALKAN_DUVARI, DAGINIK, KADEMELI, KAMA, CEMBER, KARE, HILAL, KAPLUMBAGA, MIZRAK, BOLME, SUTUN }
const Geometri := preload("res://kod/oyun/duzen_geometrisi.gd")
const Kama := preload("res://kod/oyun/kama.gd")
## Birliğin türü (emir verirken seçmek için).
var tur := "piyade"
var duzen := Duzen.SAF
var _temel_aralik := -1.0
var _temel_sira := -1.0

var takim := 0
var emir := Emir.TUT
var emirli := false  # oyuncu bu birliğe elle emir ya da düzen verdi
var korunan: Birlik
var kanat := false
var _sure := 0.0
var _karar := 0.0

func canli_merkez() -> Vector3:
	var p := Vector3.ZERO
	var n := 0
	for u in uyeler:
		if is_instance_valid(u) and u.savasci.savasiyor():
			p += u.global_position
			n += 1
	p.y = 0.0
	return p / n if n > 0 else merkez

func kanada_git(hedef: Vector3) -> void:
	emir_ver(Emir.TUT)
	kanat = true
	merkez = Vector3(clampf(hedef.x, -42.0, 42.0), 0, clampf(hedef.z, -39.0, 39.0))
	_sure = 12.0
	_karar = 0.0

func okcu_koru(okcular: Birlik) -> void:
	emir_ver(Emir.TUT)
	korunan = okcular
	duzen_ver(Duzen.KALKAN_DUVARI)
	_karar = 0.0

func _manevra(delta: float) -> void:
	_sure -= delta
	_karar -= delta
	if _karar > 0.0:
		return
	_karar = 0.35
	if kanat:
		if _sure <= 0.0 or canli_merkez().distance_to(merkez) < 5.0:
			emir_ver(Emir.SALDIR)
	elif is_instance_valid(korunan):
		if korunan._canli_sayisi() == 0:
			emir_ver(Emir.SALDIR)
			duzen_ver(Duzen.SAF)
			return
		var ok := korunan.canli_merkez()
		var tehdit := INF
		var cephe := ileri()
		for s in Savasci.hepsi:
			if s.takim == takim or not s.savasiyor():
				continue
			var fark := s.govde.global_position - ok
			fark.y = 0
			if fark.length_squared() < tehdit and fark.length_squared() > 0.01:
				tehdit = fark.length_squared()
				cephe = fark.normalized()
		merkez = ok + cephe * clampf(sqrt(tehdit) * 0.5, 1.5, 4.0)
		yon = atan2(-cephe.x, -cephe.z)

var uyeler: Array = []  # Asker veya Okcu
var giden_olu := 0    # gövdesi kaldırılan ölüler ve sahadan çıkan kaçaklar: skor tablosu için
var giden_kacan := 0
var merkez := Vector3.ZERO
var yon := 0.0  # saf cephesinin baktığı açı (rotation.y)
var sutun := 8
var aralik := 1.6
var sira_araligi := 1.8
var okcu_birligi := false
var ilerleme_hizi := 1.5
var ilerleme_carpani := 1.0
var ek_emir := -1
var odak: Savasci

func odak_hedefi() -> Savasci:
	return odak if is_instance_valid(odak) and odak.savasiyor() and odak.takim != takim else null
## ILERLE emrinde düşmana bu kadar yaklaşınca SALDIR'a geçer.
var hucum_mesafesi := 14.0

func kur(liste: Array, merkez_: Vector3, yon_: float) -> void:
	uyeler = liste
	_canli_onbellek = -1
	merkez = merkez_
	yon = yon_
	for i in uyeler.size():
		uyeler[i].birlik = self
		uyeler[i].yuva = i
		var s: Savasci = uyeler[i].savasci
		if not s.bozguna_ugradi.is_connected(yuvalari_sik):
			s.bozguna_ugradi.connect(yuvalari_sik)

## Takviye: yeni gelenler bu birliğe katılır, boş birlik silinir.
func kat(yeni: Birlik) -> void:
	for u in yeni.uyeler:
		uyeler.append(u)
		u.birlik = self
		var s: Savasci = u.savasci
		if s.bozguna_ugradi.is_connected(yeni.yuvalari_sik):
			s.bozguna_ugradi.disconnect(yeni.yuvalari_sik)
		if not s.bozguna_ugradi.is_connected(yuvalari_sik):
			s.bozguna_ugradi.connect(yuvalari_sik)
	var once := uyeler.size()
	uyeler = uyeler.filter(func(u): return is_instance_valid(u))
	giden_olu += once - uyeler.size()
	uyeler_degisti()
	yuvalari_sik()
	yeni.uyeler = []
	yeni.queue_free()

func ileri() -> Vector3:
	return Vector3(-sin(yon), 0, -cos(yon))

## Bir sırada iki iç ve iki dış sur parçası. Kapı kuleleri, gedik
## (x=16..20) ve yan kulelerin gövdeleri yuva olarak kullanılamaz.
const SUR_KAPASITE := 36
var sur_hatti := false
var sur_yani := 0  # savunmada tek yanın surunu tutan bölük: -1 sol, 1 sağ

static func sur_x(i: int) -> float:
	var sira := i >> 1
	var x := 8.0 + sira if sira < 8 else 28.0 + (sira - 8)
	return x if i % 2 == 0 else -x

## i. askerin saftaki yeri (canlı üyelere göre sıkışır ki saf boş kalmasın).
func yuva_konumu(i: int) -> Vector3:
	if sur_hatti:
		return Vector3(sur_x(i if sur_yani == 0 else i * 2 + (1 if sur_yani < 0 else 0)), merkez.y, merkez.z)
	var sag := ileri().cross(Vector3.UP)
	var toplam := _canli_sayisi()
	if duzen == Duzen.KAMA:
		var yer := Kama.yuva(i, toplam)
		return merkez + sag * yer.x * aralik - ileri() * yer.y * sira_araligi
	if duzen >= Duzen.CEMBER and toplam <= Geometri.MAKS_TOPLAM:
		var yer := Geometri.yuva(Geometri.KIMLIKLER[duzen - Duzen.CEMBER], i, toplam, sutun)
		return merkez + sag * yer.x * aralik - ileri() * yer.y * sira_araligi
	var genislik := sutun
	if duzen == Duzen.KADEMELI:
		genislik = clampi(ceili(toplam * 0.5), 1, 16)
	var r := i / genislik
	var n := clampi(toplam - r * genislik, 1, genislik)
	var x := i % genislik - (n - 1) * 0.5
	if duzen == Duzen.KADEMELI and toplam > 1:
		# Eksik son sıranın sütun sayısı tek/çift değişirse yarım kayma zaten vardır.
		var kayma := r % 2
		if (genislik - n) % 2 == 1:
			kayma = 1 - kayma
		x += -0.25 if kayma == 0 else 0.25
	return merkez + sag * x * aralik - ileri() * r * sira_araligi

## OC-0027: Saftaki her asker her fizik adımında yuva_konumu() üzerinden bunu çağırır.
## Önceden her çağrı bütün üyeleri sayıyordu (birlik başına O(üye²)). Sonuç artık
## önbellekte. Ölüm, diriliş, kaçış, savaşçı ekleme/çıkarma veya üye listesinin
## değişmesi önbelleği geçersizler, böylece değer her çağrıda tam sayımla aynıdır.
var _canli_onbellek := -1
var _canli_anahtar := PackedInt64Array([-1, -1, -1])

func _canli_sayisi() -> int:
	if _canli_onbellek >= 0 and _canli_anahtar[0] == Savasci.canlilik_surumu \
			and _canli_anahtar[1] == Savasci._surum and _canli_anahtar[2] == uyeler.size():
		return _canli_onbellek
	var n := 0
	for u in uyeler:
		if is_instance_valid(u) and u.savasci.canli() and not u.savasci.kaciyor:
			n += 1
	_canli_onbellek = n
	_canli_anahtar[0] = Savasci.canlilik_surumu
	_canli_anahtar[1] = Savasci._surum
	_canli_anahtar[2] = uyeler.size()
	return n

## Üye listesi yerinde değiştiğinde (ör. atı ölen atlının yaya hâli) önbelleği bırak.
func uyeler_degisti() -> void:
	_canli_onbellek = -1

## Ölen / kaçanların yerini doldurmak için yuvaları yeniden dağıt.
func yuvalari_sik() -> void:
	# Kayıp sonrası başka bir kuleye yürüyerek geçilemez.
	if sur_hatti:
		return
	var i := 0
	for u in uyeler:
		if is_instance_valid(u) and u.savasci.canli() and not u.savasci.kaciyor:
			u.yuva = i
			i += 1

func emir_ver(e: int) -> void:
	if e < 0 or e >= Emir.size():
		return
	ek_emir = -1
	odak = null
	ilerleme_carpani = 1.0
	if korunan != null:
		duzen_ver(Duzen.SAF)
	korunan = null
	kanat = false
	emir = e

func duzen_ver(d: int) -> void:
	if d < 0 or d >= Duzen.size():
		return
	if _temel_aralik < 0.0:
		_temel_aralik = aralik
		_temel_sira = sira_araligi
	duzen = d
	match d:
		Duzen.KALKAN_DUVARI:
			aralik = _temel_aralik * 0.7
			sira_araligi = _temel_sira * 0.8
		Duzen.KADEMELI:
			aralik = _temel_aralik * 1.3
			sira_araligi = _temel_sira * 1.4
		Duzen.DAGINIK:
			aralik = _temel_aralik * 1.7
			sira_araligi = _temel_sira * 1.6
		_:
			aralik = _temel_aralik
			sira_araligi = _temel_sira

## Kalkan duvarında saf yavaş yürür.
func hiz_carpani() -> float:
	return 0.6 if kalkan_duzeni() else 1.0

func kalkan_duzeni() -> bool:
	return duzen == Duzen.KALKAN_DUVARI or duzen == Duzen.KAPLUMBAGA

static func duzen_adi(d: int) -> String:
	return ["Sık saf", "Kalkan duvarı", "Dağınık", "Kademeli", "Kama", "Çember", "Kare", "Hilal", "Kaplumbağa", "Mızrak", "Bölme", "Sütun"][d] if d >= 0 and d < Duzen.size() else ""

static func tur_adi(t: String) -> String:
	return {"piyade": "Piyade", "okcu": "Okçular", "suvari": "Süvari"}.get(t, t)

func _physics_process(delta: float) -> void:
	if Savas.ornek == null or not Savas.ornek.savasiyor():
		return
	if ek_emir == 8 and odak_hedefi() == null:
		odak = null
		ek_emir = -1
	if kanat or korunan != null:
		_manevra(delta)
	match emir:
		Emir.ILERLE:
			var d := _en_yakin_dusman()
			if d != null:
				var ara := d.govde.global_position - merkez
				ara.y = 0
				var mesafe := ara.length()
				yon = lerp_angle(yon, atan2(-ara.x, -ara.z), delta * 0.8)
				if mesafe < hucum_mesafesi:
					emir_ver(Emir.SALDIR)
				else:
					merkez += ara.normalized() * ilerleme_hizi * ilerleme_carpani * hiz_carpani() * delta
		Emir.TAKIP:
			var o := Savas.ornek.oyuncu
			if o != null and o.savasci.canli():
				var o_ileri := -o.global_transform.basis.z
				o_ileri.y = 0
				o_ileri = o_ileri.normalized()
				var geri := 3.5 if not okcu_birligi else 9.0
				var hedef := o.global_position - o_ileri * (geri + (sira_araligi if not okcu_birligi else 0.0))
				hedef.y = 0
				merkez = merkez.lerp(hedef, clampf(delta * 1.5, 0.0, 1.0))
				yon = lerp_angle(yon, o.rotation.y, delta * 2.0)

func _en_yakin_dusman() -> Savasci:
	var en: Savasci = null
	var m := INF
	for s in Savasci.hepsi:
		if s.takim == takim or not s.canli():
			continue
		var d := merkez.distance_to(s.govde.global_position)
		if d < m:
			m = d
			en = s
	return en

static func emir_adi(e: int) -> String:
	return ["Hattı tut", "İlerle", "Saldır", "Beni takip et"][e] if e >= 0 and e < Emir.size() else ""
