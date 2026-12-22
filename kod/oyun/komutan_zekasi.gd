extends RefCounted
## 0.59 düşman komutanının kişiliği: araziye bakıp yüksek mevzi, geçit, yedek, pusu ve sahte ricat kurar.
## Yalnız kampanyadaki açık arazi savaşlarında çalışır (kurulum "d_komutan"). Yarım saniyede bir karar verir;
## asker düzeyindeki hareket Birlik emirleriyle yürür, bu yüzden ek fizik yükü yoktur.

const KISILIK := {
	"atilgan": ["Atılgan", "Düşünmeden saldırır. İlk çarpışmayı karşılayan onu yorar."],
	"temkinli": ["Temkinli", "Yüksek yeri ya da geçidi tutar, üstüne gelinmesini bekler."],
	"kurnaz": ["Kurnaz", "Kaçar gibi yapıp döner, ormanda adam saklar. Peşinden koşma."],
	"kanatci": ["Kanatçı", "Önden oyalar, atlılarını iki yana birden yollar."],
	"nisanci": ["Nişancı", "Okçularını iyi yere koyar, piyadesini onların önüne duvar yapar."],
	"yedekci": ["Yedekçi", "Askerinin bir kısmını arkada tutar, saflar çarpışınca taze kuvvet sürer."],
}
const SIRA := ["atilgan", "temkinli", "kurnaz", "kanatci", "nisanci", "yedekci"]
const RICAT_MESAFE := 18.0
const RICAT_BOYU := 10.0
const YEDEK_ORAN := 0.3
const EN_AZ_BOLUNEN := 9

## Lordun kişiliği adından gelir, hiç değişmez. Haydut reisleri ya atılgan ya kurnazdır.
static func kisilik(d: Dictionary) -> String:
	if d.get("tur", "") == "haydut":
		return "kurnaz" if posmod(int(d.get("id", 0)), 3) == 0 else "atilgan"
	if d.get("tur", "") == "lord":
		return SIRA[posmod(hash(String(d.get("ad", ""))), SIRA.size())]
	return ""

var s: Savas
var tip := ""
var evre := 0
var _saat := 0.0
var _ilk := 0
var _yedek: Birlik
var _kaybetti := false
var tepe := Vector3.INF
var gecit := false

func _init(savas: Savas, tip_: String) -> void:
	s = savas
	tip = tip_
	gecit = Dunya.tepeler.size() >= 2
	if Dunya.tepeler.size() == 1:
		tepe = Vector3(Dunya.tepeler[0].x, 0, Dunya.tepeler[0].y)
	var piyade := s._canli_birlik(s.dusman_birlikleri, "piyade")
	_ilk = piyade._canli_sayisi() if piyade != null else 0
	match tip:
		"atilgan":
			s.dusman_plani = 0
			for b in s._dusman_grubu("piyade"):
				b.emir_ver(Birlik.Emir.ILERLE)
				b.ilerleme_carpani = 1.6
			for b in s._dusman_grubu("suvari"):
				b.emir_ver(Birlik.Emir.SALDIR)
		"temkinli":
			_savunma(piyade, mevki())
			var ok := s._canli_birlik(s.dusman_birlikleri, "okcu")
			if ok != null and piyade != null:
				ok.merkez = piyade.merkez + Vector3(0, 0, -5)
				_yerles(ok)
		"nisanci":
			_nisanci(piyade)
		"yedekci":
			_ilerlet(2)
			_yedek_ayir(piyade, Vector3(0, 0, 5))
		"kanatci":
			_ilerlet(2)
			for b in s._dusman_grubu("piyade"):
				b.ilerleme_carpani = 0.7
		"kurnaz":
			_ilerlet(2)
			if Dunya.biyom in ["orman", "dag", "kar", "volkan"] and not s.kurulum.get("pusu", false):
				_yedek_ayir(piyade, Vector3.ZERO)
				if _yedek != null:
					_pusuya_koy()

## Tutulacak yer: geçit varsa iki tepenin arası, tek tepe varsa üstü, yoksa bulunduğu hat.
func mevki() -> Vector3:
	if gecit:
		return Vector3(0, 0, -6)
	return tepe + Vector3(0, 0, -1.5) if tepe != Vector3.INF else Vector3(0, 0, -14)

## Piyade mevziyi ya da ricat hattını tutuyor: genel komutan onu çekmesin.
func mevzide(b: Birlik) -> bool:
	return b.emir == Birlik.Emir.TUT and b.korunan == null and (tip in ["temkinli", "nisanci"] or (tip == "kurnaz" and evre == 1))

func _ilerlet(plan: int) -> void:
	s.dusman_plani = plan
	for b in s._dusman_grubu("piyade"):
		b.emir_ver(Birlik.Emir.ILERLE)
	for b in s._dusman_grubu("suvari"):
		b.emir_ver(Birlik.Emir.TUT)

func _savunma(b: Birlik, yer: Vector3) -> void:
	s.dusman_plani = 1
	for a in s._dusman_grubu("suvari"):
		a.emir_ver(Birlik.Emir.TUT)
	if b != null:
		b.emir_ver(Birlik.Emir.TUT)
		b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
		b.merkez = yer
		if gecit:
			b.sutun = clampi(ceili(b._canli_sayisi() / 2.0), 6, 14)  # iki tepe arasını doldur
		_yerles(b)

## Savaş başlarken mevzisinde hazır durur; yolda yakalanmaz.
func _yerles(b: Birlik) -> void:
	for u in b.uyeler:
		if is_instance_valid(u):
			u.global_position = Dunya.zemine(b.yuva_konumu(u.yuva) + Vector3(0, 0.2, 0), 0.3)

func _nisanci(b: Birlik) -> void:
	_savunma(b, mevki() if gecit else Vector3(0, 0, -13))
	var ok := s._canli_birlik(s.dusman_birlikleri, "okcu")
	if ok == null:
		return
	if tepe != Vector3.INF:
		ok.sutun = clampi(ok._canli_sayisi(), 1, 7)
		ok.merkez = tepe + Vector3(0, 0, -1)
		if b != null:
			b.merkez = tepe + Vector3(0, 0, 4)
	elif b != null:
		ok.merkez = b.merkez + Vector3(0, 0, -6)
	_yerles(ok)
	if b != null:
		_yerles(b)

## Piyadenin bir bölümünü ayrı birlik yapar. Küçük ordularda ayırmaz.
func _yedek_ayir(b: Birlik, geri: Vector3) -> void:
	if b == null or b._canli_sayisi() < EN_AZ_BOLUNEN:
		return
	var hepsi: Array = b.uyeler.filter(func(u): return is_instance_valid(u) and u.savasci.canli())
	var n := ceili(hepsi.size() * YEDEK_ORAN)
	var y := Birlik.new()
	y.takim = 1
	y.sutun = 6
	b.get_parent().add_child(y)
	var kalan: Array = hepsi.slice(0, hepsi.size() - n)
	b.kur(kalan, b.merkez, b.yon)
	y.kur(hepsi.slice(hepsi.size() - n), b.merkez - geri, b.yon)
	y.emir = Birlik.Emir.TUT
	y.set_meta("yedek", true)
	s.dusman_birlikleri.append(y)
	_yedek = y
	_ilk = kalan.size()

## Pusu kolu yan ağaçların arasında başlar; oyuncunun süvarisinin karşı yanında.
func _pusuya_koy() -> void:
	var yan := -1.0 if AraziProfili.akarsu_x(Dunya.arazi_tohumu, 0.0) > 0.0 else 1.0
	var atli_x := 0.0
	for x in Savasci.hepsi:
		if x.takim == 0 and x.binek_canli() and not x.oyuncu_mu:
			atli_x += x.govde.global_position.x
	if absf(atli_x) > 1.0:
		yan = -signf(atli_x)
	_yedek.merkez = Vector3(yan * 45.0, 0, -4)  # ağaç çizgisine en yakın yer, yerleştirme alanının dışı
	_yedek.set_meta("gizli", true)
	_yedek.yon = PI * 0.5 * yan
	for u in _yedek.uyeler:
		u.global_position = Dunya.zemine(_yedek.yuva_konumu(u.yuva) + Vector3(0, 0.2, 0), 0.3)
		u.rotation.y = _yedek.yon
		u.set_meta("gizli", true)
		u.visible = false

func _yedek_sur(metin: String) -> void:
	if _yedek == null or not is_instance_valid(_yedek) or _yedek.emir == Birlik.Emir.SALDIR:
		return
	_yedek.emir_ver(Birlik.Emir.SALDIR)
	_yedek.remove_meta("yedek")
	if _yedek.has_meta("gizli"):
		_yedek.remove_meta("gizli")
		for u in _yedek.uyeler:
			if is_instance_valid(u):
				u.visible = true
				u.remove_meta("gizli")
	s._duyur(metin, 2.5)

## Taze kuvvet ya da tutan oyun, düşman safını yüreklendirir
func _yureklendir(miktar: float) -> void:
	for x in Savasci.hepsi:
		if x.takim == 1 and x.savasiyor():
			x.moral_degis(miktar)

func _sars(yaricap: float, miktar: float, nokta: Vector3) -> void:
	for x in Savasci.hepsi:
		if x.takim == 0 and x.savasiyor() and x.govde.global_position.distance_to(nokta) < yaricap:
			x.moral_degis(-miktar)

## Yarım saniyede bir. true: piyade kararını bu komutan verdi, genel komutan karışmasın.
func adim(yakin: float) -> bool:
	var t := s.evre_suresi
	var b: Birlik = null
	for x in s._dusman_grubu("piyade"):
		if not x.has_meta("yedek") and x._canli_sayisi() > 0 and (b == null or x._canli_sayisi() > b._canli_sayisi()):
			b = x
	if b == null:
		_yedek_sur("Düşmanın son askerleri atılıyor!")
		return false
	match tip:
		"temkinli":
			if b.korunan != null:
				return true
			if b.emir == Birlik.Emir.TUT and (yakin < 8.0 or t > 55.0 or b._canli_sayisi() < _ilk * 0.6):
				b.emir_ver(Birlik.Emir.SALDIR if yakin < 12.0 else Birlik.Emir.ILERLE)
				b.duzen_ver(Birlik.Duzen.SAF)
				s._duyur("Düşman yamaçtan aşağı iniyor!" if tepe != Vector3.INF else "Düşman mevzisinden çıkıyor!", 2.0)
			return b.emir == Birlik.Emir.TUT
		"nisanci":
			if b.korunan != null:
				return true
			if b.emir == Birlik.Emir.TUT and (yakin < 8.0 or t > 60.0):
				b.emir_ver(Birlik.Emir.SALDIR if yakin < 12.0 else Birlik.Emir.ILERLE)
				b.duzen_ver(Birlik.Duzen.SAF)
			return b.emir == Birlik.Emir.TUT
		"yedekci":
			if evre == 0 and _yedek != null and (b._canli_sayisi() < _ilk * 0.85 or _temas(yakin, t) > 0.5 or t > 50.0 or _yakin_mi(_yedek.canli_merkez(), 9.0)):
				evre = 1
				_yedek_sur("Düşman yedekleri savaşa giriyor!")
				_yureklendir(15.0)
				_sars(16.0, 8.0, b.canli_merkez())
		"kanatci":
			if evre == 0 and (yakin < 18.0 or t > 5.0):
				evre = 1
				_iki_kanat()
		"kurnaz":
			_kurnaz(b, yakin, t)
			return evre == 1
	return false

## Saflar kaç saniyedir çarpışıyor
func _temas(yakin: float, t: float) -> float:
	if yakin < 9.0 and _saat == 0.0:
		_saat = t
	return t - _saat if _saat > 0.0 else 0.0

func _yakin_mi(p: Vector3, r: float) -> bool:
	return Savasci.hepsi.any(func(x): return x.takim == 0 and x.savasiyor() and x.govde.global_position.distance_to(p) < r)

func _iki_kanat(sessiz := false) -> void:
	# Yola çıkmış ya da hücumdaki atlılar geri çağrılmaz
	var l := s._dusman_grubu("suvari").filter(func(x): return x._canli_sayisi() > 0 and x.emir == Birlik.Emir.TUT and not x.kanat)
	if l.is_empty():
		return
	var h := s.kanat_hedefi(l[0].canli_merkez())
	for i in l.size():
		l[i].kanada_git(h if i % 2 == 0 else Vector3(-h.x, 0, h.z))
	if not sessiz:
		s._duyur("Düşman atlıları iki kanattan geliyor!" if l.size() > 1 else "Düşman süvarisi kanattan dolaşıyor!", 2.5)

func _kurnaz(b: Birlik, yakin: float, t: float) -> void:
	if _yedek != null and _yedek.has_meta("yedek") and (yakin < 9.0 or t > 14.0 or _yakin_mi(_yedek.canli_merkez(), 12.0)):
		_yedek_sur("Pusu! Ağaçların arasından adamlar çıkıyor!")
		_sars(14.0, 8.0, _yedek.canli_merkez())
		return  # ricat aynı anda başlamasın, haber de ezilmesin
	match evre:
		0:
			if yakin < RICAT_MESAFE and t > 2.0 and b._canli_sayisi() >= 5:
				evre = 1
				_saat = t
				b.emir_ver(Birlik.Emir.TUT)
				b.duzen_ver(Birlik.Duzen.SAF)
				b.merkez = b.canli_merkez() + Vector3(0, 0, -RICAT_BOYU)
				b.merkez.z = maxf(b.merkez.z, -36.0)
				s._duyur("Düşman safı bozulup geri çekiliyor!", 2.0)
		1:
			# Peşinden gelen olursa ya da yerine varınca döner
			var kovalayan := _yakin_mi(b.canli_merkez(), 8.0)
			if t - _saat > 1.5 and (kovalayan or t - _saat > 9.0):
				evre = 2
				b.emir_ver(Birlik.Emir.SALDIR if kovalayan else Birlik.Emir.ILERLE)
				if kovalayan:
					s._duyur("Sahte ricat! Düşman geri döndü!", 2.5)
					_sars(12.0, 10.0, b.canli_merkez())
					_yureklendir(12.0)
				_iki_kanat(kovalayan)

## Savaş başındaki duyuru
func tanit() -> String:
	var yer := ""
	if gecit:
		yer = " İki tepe arasında dar bir geçit var."
	elif tepe != Vector3.INF:
		yer = " %s yanda bir tepe var: yukarıdan vuran üstündür." % ("Sağ" if tepe.x > 0.0 else "Sol")
	return "%s karşında.%s" % [s.kurulum.get("dusman_adi", "Düşman"), yer]
