class_name Savas
extends Node3D
## Bir meydan savaşını yönetir: iki orduyu saf düzeninde dizer, geri sayım,
## oyuncunun emirleri, moral ve bozgun, zafer / yenilgi, yeniden başlatma.

enum Evre { GERI_SAYIM, SAVAS, BITTI }

static var ornek: Savas

const MAVI := Color("3d5fb0")
const KIRMIZI := Color("a8322a")
## Bu kadar uzağa kaçan asker savaş alanını terk etmiş sayılır.
const KACIS_SINIRI := 62.0

var muttefik_sayisi := 10  # oyuncu hariç
var dusman_sayisi := 11
var muttefik_okcu := 5
var dusman_okcu := 5
var muttefik_atli := 4
var dusman_atli := 3
var dusman_atli_okcu := 3
var dusman_becerisi := 0.45
var muttefik_becerisi := 0.4

var evre := Evre.GERI_SAYIM
var evre_suresi := 0.0
var kazandi := false
var oldurulen := 0
var oyuncu: Oyuncu
## Son ölümler (sağ üstte öldürme listesi): [öldüren tür, takım, ölen tür, takım, süre]
var olumler: Array = []
var muttefik_canli := 0
var dusman_canli := 0
var muttefik_kacan := 0
var dusman_kacan := 0
var muttefik_birlikleri: Array[Birlik] = []
var dusman_birlikleri: Array[Birlik] = []
var emir := Birlik.Emir.TUT
## Ekranda kısa süre gösterilen duyuru ("Düşman kaçmaya başladı!" gibi)
var duyuru := ""
var duyuru_suresi := 0.0

var _kok: Node3D
var _oyuncu_olum := -1.0
var _moral_sayac := 0.0
var _bozgun_duyuruldu := [false, false]
var _baslangic := [1, 1]

func _ready() -> void:
	ornek = self

func savasiyor() -> bool: return evre == Evre.SAVAS
func geri_sayimda() -> bool: return evre == Evre.GERI_SAYIM
func bitti() -> bool: return evre == Evre.BITTI

func baslat() -> void:
	if _kok != null:
		remove_child(_kok)
		_kok.queue_free()
	_kok = Node3D.new()
	_kok.name = "Ordular"
	add_child(_kok)
	Efekt.kok = _kok
	oldurulen = 0
	olumler.clear()
	_oyuncu_olum = -1.0
	muttefik_kacan = 0
	dusman_kacan = 0
	_bozgun_duyuruldu = [false, false]
	duyuru = ""
	muttefik_birlikleri.clear()
	dusman_birlikleri.clear()

	oyuncu = Oyuncu.olustur(0, MAVI)
	_kok.add_child(oyuncu)
	oyuncu.global_position = Vector3(0, 0.1, 11.5)
	oyuncu.yedek_at_koy(Vector3(1.8, 0.0, 12.2), 0.0, MAVI)
	oyuncu.savasci.isabet_etti.connect(func(h: Savasci, _m): if not h.canli(): oldurulen += 1)

	var k: float = Ayarlar.asker_sayisi
	muttefik_birlikleri.append(_piyade(0, roundi(muttefik_sayisi * k), Vector3(0, 0, 14), 0.0, "paladin", MAVI, "Müttefik", muttefik_becerisi))
	muttefik_birlikleri.append(_okcular(0, roundi(muttefik_okcu * k), Vector3(0, 0, 21), 0.0, MAVI, "Müttefik okçu", 0.5))
	var dp := _piyade(1, roundi(dusman_sayisi * k), Vector3(0, 0, -14), PI, "sovalye", KIRMIZI, "Düşman", dusman_becerisi)
	dp.emir = Birlik.Emir.ILERLE
	dusman_birlikleri.append(dp)
	dusman_birlikleri.append(_okcular(1, roundi(dusman_okcu * k), Vector3(0, 0, -21), PI, KIRMIZI, "Düşman okçu", 0.55))
	# Süvari kanatları
	muttefik_birlikleri.append(_atlilar(0, roundi(muttefik_atli * k), Vector3(16, 0, 17), 0.0, "paladin", MAVI, "Müttefik süvari", 0.5, Atli.Tur.HUCUM))
	var da := _atlilar(1, roundi(dusman_atli * k), Vector3(-17, 0, -18), PI, "sovalye", KIRMIZI, "Düşman süvari", 0.5, Atli.Tur.HUCUM)
	da.emir = Birlik.Emir.SALDIR
	dusman_birlikleri.append(da)
	var dao := _atlilar(1, roundi(dusman_atli_okcu * k), Vector3(18, 0, -22), PI, "sovalye", KIRMIZI, "Düşman atlı okçu", 0.5, Atli.Tur.OKCU)
	dao.emir = Birlik.Emir.SALDIR
	dusman_birlikleri.append(dao)
	emir = Birlik.Emir.TUT

	for s in Savasci.hepsi:
		s.moral = randf_range(65.0, 90.0)
		s.oldu.connect(_birisi_oldu)
	_say()
	_baslangic = [maxi(1, muttefik_canli), maxi(1, dusman_canli)]
	evre = Evre.GERI_SAYIM
	evre_suresi = 0.0
	Ses.cal_2d("boru")
	Ses.savas_ugultusu(false)

## Bölük kompozisyonu: hangi sınıftan kaç asker (ön safta mızrak / kalkan, arkada ağırlar).
const BOLUK := {
	0: [["mizrak", 0.3], ["kilic", 0.45], ["balta", 0.25]],
	1: [["kilic", 0.35], ["balta", 0.3], ["iki_elli", 0.35]],
}

func _siniflar(takim: int, sayi: int) -> Array:
	var l := []
	for kayit in BOLUK[takim]:
		for i in roundi(sayi * kayit[1]):
			l.append(kayit[0])
	while l.size() < sayi:
		l.append("kilic")
	l.resize(sayi)
	return l

func _piyade(takim: int, sayi: int, merkez: Vector3, yon: float, model: String, renk: Color, ad: String, beceri: float) -> Birlik:
	var b := Birlik.new()
	b.takim = takim
	b.sutun = 6
	_kok.add_child(b)
	var liste := []
	var siniflar := _siniflar(takim, sayi)
	for i in sayi:
		var a := Asker.olustur(model, takim, renk, "%s %d" % [ad, i + 1], beceri, siniflar[i])
		_kok.add_child(a)
		liste.append(a)
	b.kur(liste, merkez, yon)
	for a in liste:
		a.global_position = b.yuva_konumu(a.yuva) + Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2))
		a.rotation.y = yon
	return b

func _atlilar(takim: int, sayi: int, merkez: Vector3, yon: float, model: String, renk: Color, ad: String, beceri: float, tur: int) -> Birlik:
	var b := Birlik.new()
	b.takim = takim
	b.sutun = maxi(1, sayi)
	b.aralik = 3.2
	_kok.add_child(b)
	var liste := []
	for i in sayi:
		var a := Atli.olustur(model, takim, renk, "%s %d" % [ad, i + 1], beceri, tur)
		_kok.add_child(a)
		liste.append(a)
	b.kur(liste, merkez, yon)
	for a in liste:
		a.global_position = b.yuva_konumu(a.yuva) + Vector3(0, 0.1, 0)
		a.rotation.y = yon
	return b

func _okcular(takim: int, sayi: int, merkez: Vector3, yon: float, renk: Color, ad: String, beceri: float) -> Birlik:
	var b := Birlik.new()
	b.takim = takim
	b.okcu_birligi = true
	b.sutun = sayi
	b.aralik = 2.6
	_kok.add_child(b)
	var liste := []
	for i in sayi:
		var o := Okcu.olustur(takim, renk, "%s %d" % [ad, i + 1], beceri)
		_kok.add_child(o)
		liste.append(o)
	b.kur(liste, merkez, yon)
	for o in liste:
		o.global_position = b.yuva_konumu(o.yuva) + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3))
		o.rotation.y = yon
	return b

## Oyuncunun müttefik birliklere emri.
func emir_ver(e: int) -> void:
	emir = e
	for b in muttefik_birlikleri:
		b.emir_ver(e)
	_duyur("Emir: " + Birlik.emir_adi(e), 1.6)

func _duyur(metin: String, sure := 2.5) -> void:
	duyuru = metin
	duyuru_suresi = sure

## Ölüm moral etkisi: yakındaki dostlar sarsılır, düşmanlar cesaretlenir.
func _birisi_oldu(olen: Savasci) -> void:
	var p := olen.govde.global_position
	for s in Savasci.hepsi:
		if not s.savasiyor():
			continue
		var d := s.govde.global_position.distance_to(p)
		if s.takim == olen.takim:
			if olen.oyuncu_mu:
				s.moral_degis(-20.0)
			elif d < 12.0:
				s.moral_degis(-6.0)
		elif d < 12.0:
			s.moral_degis(2.0)
	for b in muttefik_birlikleri + dusman_birlikleri:
		b.yuvalari_sik()

func _say() -> void:
	var m := 0
	var d := 0
	for s in Savasci.hepsi:
		if not s.savasiyor():
			continue
		if s.takim == 0: m += 1
		else: d += 1
	muttefik_canli = m
	dusman_canli = d

## Her saniye: kayıp oranına göre moral; kaçanları savaş alanından çıkar.
func _moral_tik() -> void:
	var canli := [muttefik_canli, dusman_canli]
	for takim in 2:
		var biz: float = canli[takim]
		var onlar: float = canli[1 - takim]
		var oran := biz / maxf(1.0, onlar)
		var kalan := biz / float(_baslangic[takim])
		var degisim := 0.0
		if oran < 0.5: degisim -= 4.0
		elif oran < 0.75: degisim -= 1.5
		elif oran > 1.5: degisim += 1.0
		if kalan < 0.35: degisim -= 3.0
		if degisim != 0.0:
			for s in Savasci.hepsi:
				if s.takim == takim and s.savasiyor():
					s.moral_degis(degisim)
	for s in Savasci.hepsi.duplicate():
		if s.kaciyor and s.canli() and s.govde.global_position.length() > KACIS_SINIRI:
			if s.takim == 0: muttefik_kacan += 1
			else: dusman_kacan += 1
			s.govde.queue_free()
	# Bozgun duyurusu
	var kacan_sayisi := [0, 0]
	for s in Savasci.hepsi:
		if s.kaciyor and s.canli():
			kacan_sayisi[s.takim] += 1
	if not _bozgun_duyuruldu[1] and kacan_sayisi[1] + dusman_kacan >= 3:
		_bozgun_duyuruldu[1] = true
		_duyur("Düşman kaçmaya başladı!")
	if not _bozgun_duyuruldu[0] and kacan_sayisi[0] + muttefik_kacan >= 3:
		_bozgun_duyuruldu[0] = true
		_duyur("Askerlerimiz kaçıyor!")

func _process(delta: float) -> void:
	for k in olumler:
		k[4] -= delta
	while not olumler.is_empty() and olumler.back()[4] <= 0.0:
		olumler.pop_back()
	evre_suresi += delta
	if duyuru_suresi > 0.0:
		duyuru_suresi -= delta
	var g := Dokunmatik.ornek
	if g != null and g.emir_secimi >= 0:
		if evre != Evre.BITTI:
			emir_ver(g.emir_secimi)
		g.emir_secimi = -1
	match evre:
		Evre.GERI_SAYIM:
			if evre_suresi >= 3.0:
				evre = Evre.SAVAS
				evre_suresi = 0.0
				Ses.savas_ugultusu(true)
		Evre.SAVAS:
			_say()
			_moral_sayac -= delta
			if _moral_sayac <= 0.0:
				_moral_sayac = 1.0
				_moral_tik()
			if dusman_canli == 0:
				_bitir(true)
			elif muttefik_canli == 0:
				_bitir(false)
			elif not oyuncu.savasci.canli():
				if _oyuncu_olum < 0.0:
					_oyuncu_olum = 0.0
				_oyuncu_olum += delta
				if _oyuncu_olum > 3.0:
					_bitir(false)

func _bitir(k: bool) -> void:
	kazandi = k
	for s in Savasci.hepsi:
		if s.kaciyor and s.canli():
			if s.takim == 0: muttefik_kacan += 1
			else: dusman_kacan += 1
	evre = Evre.BITTI
	evre_suresi = 0.0
	Ses.savas_ugultusu(false)
	Ses.cal_2d("zafer" if k else "yenilgi")

func olum_kaydi(olduren: Savasci, olen: Savasci) -> void:
	var o_ad := olduren.tur_adi if olduren != null else "?"
	var o_tk := olduren.takim if olduren != null else -1
	olumler.push_front([o_ad, o_tk, olen.tur_adi, olen.takim, 6.0])
	if olumler.size() > 5:
		olumler.pop_back()
