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
var dusman_sayisi := 12
var muttefik_okcu := 5
var dusman_okcu := 5
var muttefik_atli := 4
var dusman_atli := 3
var dusman_atli_okcu := 3
var dusman_becerisi := 0.5
var muttefik_becerisi := 0.45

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
	_plan_sec()
	_kok.call_deferred("reset_physics_interpolation")
	emir = Birlik.Emir.TUT

	for s in Savasci.hepsi:
		s.moral = randf_range(65.0, 90.0)
		s.oldu.connect(_birisi_oldu)
	_say()
	_baslangic = [maxi(1, muttefik_canli), maxi(1, dusman_canli)]
	evre = Evre.GERI_SAYIM
	evre_suresi = 0.0
	nara_bekleme = 0.0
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
	b.tur = "suvari"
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
	b.tur = "okcu"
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

# ---------------------------------------------------------------- düşman komutanı

## Düşmanın savaş planı: 0 hücum, 1 savunma (kalkan duvarında bekler), 2 kanat (süvari bekler, sonra dolanır).
var dusman_plani := 0
var _komuta_sayac := 0.0

func _dusman_grubu(t: String) -> Array:
	return dusman_birlikleri.filter(func(b): return b.tur == t)

func _plan_sec() -> void:
	dusman_plani = randi() % 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--plan="):
			dusman_plani = int(arg.substr(7))
	for b in _dusman_grubu("piyade"):
		match dusman_plani:
			0:
				b.emir = Birlik.Emir.ILERLE
			1:
				b.emir = Birlik.Emir.TUT
				b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
			2:
				b.emir = Birlik.Emir.ILERLE
	for b in _dusman_grubu("suvari"):
		b.emir = Birlik.Emir.TUT if dusman_plani != 0 else Birlik.Emir.SALDIR

func plan_adi() -> String:
	return ["Düşman hücuma geçiyor!", "Düşman kalkan duvarı kurup bekliyor", "Düşman süvarisi geride bekliyor: kanatlara dikkat"][dusman_plani]

## Yarım saniyede bir: düşman birliklerine durum gereği emir ver.
func _dusman_komutani() -> void:
	var piyadeler := _dusman_grubu("piyade")
	# Bizim yayalara en yakın düşman yaya mesafesi
	var yakin := INF
	for s in Savasci.hepsi:
		if s.takim != 0 or not s.savasiyor() or s.govde is Atli:
			continue
		for b in piyadeler:
			yakin = minf(yakin, s.govde.global_position.distance_to(b.merkez))
	for b in piyadeler:
		if dusman_plani == 1 and b.emir == Birlik.Emir.TUT and (yakin < 9.0 or evre_suresi > 30.0):
			b.emir = Birlik.Emir.ILERLE  # beklemekten vazgeç / üstüne gelene karşı çık
		# İlerlerken okçularımızın menzilindeyse kalkanları kaldır; çarpışmaya yakın saf aç
		if b.emir == Birlik.Emir.ILERLE:
			var okcu_var := muttefik_birlikleri.any(func(m): return m.tur == "okcu" and m._canli_sayisi() > 0)
			var istenen := Birlik.Duzen.KALKAN_DUVARI if okcu_var and yakin > 16.0 else Birlik.Duzen.SAF
			if b.duzen != istenen:
				b.duzen_ver(istenen)
		elif b.emir == Birlik.Emir.SALDIR and b.duzen != Birlik.Duzen.SAF:
			b.duzen_ver(Birlik.Duzen.SAF)
	# Süvari: piyadeler çarpışınca (ya da bir süre sonra) kanattan saldırır
	for b in _dusman_grubu("suvari"):
		# Kanat planı: süvari önce geniş bir yay çizip yan tarafa geçer
		if dusman_plani == 2 and b.emir == Birlik.Emir.TUT and evre_suresi > 6.0 and b.get_meta("kanat", false) == false:
			b.set_meta("kanat", true)
			var taraf := -1.0 if b.merkez.x < 0.0 else 1.0
			b.merkez = Vector3(30.0 * taraf, 0, 6.0)
			b.yon = PI * 0.5 * taraf
		if b.emir == Birlik.Emir.TUT and (yakin < 6.0 or evre_suresi > (17.0 if dusman_plani == 2 else 22.0)):
			b.emir = Birlik.Emir.SALDIR
			if dusman_plani == 2:
				_duyur("Düşman süvarisi kanattan saldırıyor!", 2.0)

## Nara (savaş çığlığı): yakındaki dostların morali yükselir, kaçanlar geri döner,
## yakındaki düşmanlar sarsılır. Bekleme süresi var.
const NARA_BEKLEME := 25.0
var nara_bekleme := 0.0

func nara_at() -> void:
	if nara_bekleme > 0.0 or oyuncu == null or not oyuncu.savasci.canli():
		return
	nara_bekleme = NARA_BEKLEME
	var p := oyuncu.global_position
	var donen := 0
	for s in Savasci.hepsi:
		if not s.canli() or s.oyuncu_mu:
			continue
		var d := s.govde.global_position.distance_to(p)
		if s.takim == oyuncu.savasci.takim and d < 20.0:
			s.moral = clampf(s.moral + 25.0, 0.0, 100.0)
			if s.kaciyor and s.moral >= 35.0:
				s.kaciyor = false
				donen += 1
		elif s.takim != oyuncu.savasci.takim and d < 9.0:
			s.moral_degis(-6.0)
	for b in muttefik_birlikleri:
		b.yuvalari_sik()
	Ses.cal_2d("boru", 2.0)
	Ayarlar.titret(80)
	_duyur("Nara! %d asker geri döndü" % donen if donen > 0 else "Nara! Askerler coştu", 2.0)

## Emir verilecek grup: 0 hepsi, 1 piyade, 2 okçular, 3 süvari.
var secili_grup := 0
## Oyuncu ölünce yerine geçebileceği asker (yoksa null).
var devir_adayi: Asker = null
const GRUPLAR := ["", "piyade", "okcu", "suvari"]
const GRUP_ADLARI := ["Hepsi", "Piyade", "Okçu", "Süvari"]

func _secili_birlikler() -> Array:
	if secili_grup == 0:
		return muttefik_birlikleri
	return muttefik_birlikleri.filter(func(b): return b.tur == GRUPLAR[secili_grup])

## Bir grubun şu anki emri (grubun ilk birliğine göre); yoksa -1.
func grup_emri(g: int) -> int:
	if g == 0:
		return emir
	for b in muttefik_birlikleri:
		if b.tur == GRUPLAR[g]:
			return b.emir
	return -1

func grup_duzeni(g: int) -> int:
	for b in muttefik_birlikleri:
		if (g == 0 and b.tur == "piyade") or b.tur == GRUPLAR[g]:
			return b.duzen
	return -1

func grup_sec(g: int) -> void:
	secili_grup = g
	if g > 0 and grup_emri(g) < 0:
		_duyur(GRUP_ADLARI[g] + " yok", 1.2)

## Oyuncunun seçili gruba emri.
func emir_ver(e: int) -> void:
	var hedef := _secili_birlikler()
	if hedef.is_empty():
		return
	if secili_grup == 0:
		emir = e
	for b in hedef:
		b.emir_ver(e)
	var kim: String = "" if secili_grup == 0 else GRUP_ADLARI[secili_grup] + ": "
	_duyur(kim + Birlik.emir_adi(e), 1.6)

## Seçili grubun saf düzenini sırayla değiştir (süvaride düzen yok).
func duzen_degistir() -> void:
	var hedef := _secili_birlikler().filter(func(b): return b.tur != "suvari")
	if hedef.is_empty():
		_duyur("Süvaride saf düzeni yok", 1.2)
		return
	var yeni: int = (hedef[0].duzen + 1) % 3
	if hedef.any(func(b): return b.tur == "okcu") and not hedef.any(func(b): return b.tur == "piyade") and yeni == Birlik.Duzen.KALKAN_DUVARI:
		yeni = Birlik.Duzen.DAGINIK  # okçuların kalkanı yok
	for b in hedef:
		var d := yeni
		if b.tur == "okcu" and d == Birlik.Duzen.KALKAN_DUVARI:
			d = Birlik.Duzen.SAF
		b.duzen_ver(d)
	_duyur("Düzen: " + Birlik.duzen_adi(yeni), 1.6)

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
	if g != null and g.grup_secimi >= 0:
		grup_sec(g.grup_secimi)
		g.grup_secimi = -1
	nara_bekleme = maxf(0.0, nara_bekleme - delta)
	if g != null and g.nara_istendi:
		g.nara_istendi = false
		if evre == Evre.SAVAS:
			nara_at()
	if g != null and g.duzen_istendi:
		g.duzen_istendi = false
		if evre != Evre.BITTI:
			duzen_degistir()
	match evre:
		Evre.GERI_SAYIM:
			if evre_suresi >= 3.0:
				evre = Evre.SAVAS
				evre_suresi = 0.0
				_duyur(plan_adi(), 2.5)
				Ses.savas_ugultusu(true)
		Evre.SAVAS:
			_say()
			_komuta_sayac -= delta
			if _komuta_sayac <= 0.0:
				_komuta_sayac = 0.5
				_dusman_komutani()
			_moral_sayac -= delta
			if _moral_sayac <= 0.0:
				_moral_sayac = 1.0
				_moral_tik()
			if dusman_canli == 0:
				_bitir(true)
			elif muttefik_canli == 0:
				_bitir(false)
			elif not oyuncu.savasci.canli():
				# Oyuncu öldü: geçecek piyade kalmadıysa yenilgi, yoksa "askerine geç" düğmesi.
				if _oyuncu_olum < 0.0:
					_oyuncu_olum = 0.0
				_oyuncu_olum += delta
				devir_adayi = oyuncu.devralinacak() if _oyuncu_olum > 1.5 else null
				if g != null and g.devral_istendi:
					g.devral_istendi = false
					if devir_adayi != null:
						oyuncu.devral(devir_adayi)
						devir_adayi = null
						_oyuncu_olum = -1.0
				if _oyuncu_olum > 3.0 and oyuncu.devralinacak() == null:
					_bitir(false)
			else:
				_oyuncu_olum = -1.0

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
