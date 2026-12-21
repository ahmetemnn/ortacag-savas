extends Node
## godot --headless res://araclar/komutan_test.tscn
## Açık arazi düşman komutanı: okçu koruması, tehdide göre süvari kanadı,
## karar bekleme süresi; kuşatma ve turnuvanın etkilenmediği denetlenir.
## Kayıt dosyalarına dokunmaz.
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	K.aktif = false
	K.bekleyen_savas = {}
	seed(9009)
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	var s := Savas.ornek
	_koruma(s)
	_binici(s)
	_kanat(s)
	_olcum(s)
	_kusatma_turnuva(s)
	_zorluk(s)
	_ek_emirler(s)
	_yeni_emirler(s)
	sahne.free()
	print("KOMUTAN · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

## Açık arazide savaşı başlatır; düşman beklemede (plan 1) olur.
func _savas(s: Savas, kurulum := {}) -> void:
	s.kurulum = kurulum
	s.baslat()
	if s.mevzi != null:
		s.mevzi_onayla()
	s._process(3.1)
	denetle(s.savasiyor(), "Savaş başladı")
	s.dusman_plani = 1
	for b in s.dusman_birlikleri:
		b.emir_ver(Birlik.Emir.TUT)

func _bul(liste: Array, t: String) -> Birlik:
	for b in liste:
		if b.tur == t:
			return b
	return null

func _tasi(b: Birlik, p: Vector3) -> void:
	for u in b.uyeler:
		if is_instance_valid(u):
			u.global_position = p + Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1))

func _komut(s: Savas, sure: float) -> void:
	s.evre_suresi = sure
	s._dusman_komutani()

func _koruma(s: Savas) -> void:
	_savas(s)
	var d_ok := _bul(s.dusman_birlikleri, "okcu")
	var d_pi := _bul(s.dusman_birlikleri, "piyade")
	var m_at := _bul(s.muttefik_birlikleri, "suvari")
	denetle(d_ok != null and d_pi != null and m_at != null, "Birlikler hazır")
	if d_ok == null or d_pi == null or m_at == null:
		return
	_tasi(m_at, Vector3(0, 0, 30))
	_komut(s, 1.0)
	denetle(d_pi.korunan == null, "Tehdit yokken koruma yok")
	var suvariler := s._dusman_grubu("suvari")
	denetle(suvariler.all(func(b): return b.emir == Birlik.Emir.TUT and not b.kanat), "Süvari erken davranmaz")
	# Oyuncu süvarisi düşman okçularına dalıyor
	_tasi(m_at, d_ok.canli_merkez() + Vector3(4, 0, 6))
	_komut(s, 2.0)
	denetle(d_pi.korunan == d_ok and d_pi.duzen == Birlik.Duzen.KALKAN_DUVARI, "Okçulara yakın atlıya koruma")
	var atilan := suvariler.filter(func(b): return b.emir == Birlik.Emir.SALDIR)
	denetle(atilan.size() == 1, "Bir süvari karşı hücuma geçer, öbürü beklemede (bekleme süresi)")
	d_pi._manevra(0.4)
	denetle(d_pi.merkez.distance_to(d_ok.canli_merkez()) < 4.1, "Piyade okçuların önüne geçer")
	# Tehdit hemen çekilse de bekleme süresi dolmadan karar değişmez
	_tasi(m_at, Vector3(0, 0, 35))
	_komut(s, 3.0)
	denetle(d_pi.korunan == d_ok, "Bekleme süresinde fikir değişmez")
	_komut(s, 2.0 + Savas.KARAR_BEKLEMESI + 0.1)
	denetle(d_pi.korunan == null and d_pi.emir == Birlik.Emir.ILERLE, "Tehdit geçince ilerler")
	_tasi(m_at, d_ok.canli_merkez() + Vector3(2, 0, 3))
	_komut(s, 6.5)
	denetle(d_pi.korunan == null, "Yeni koruma için de bekleme süresi")
	_komut(s, 6.1 + Savas.KARAR_BEKLEMESI + 0.1)
	denetle(d_pi.korunan == d_ok, "Süre dolunca yeniden korur")
	# Oyuncunun kanat manevrası: süvari hedefi okçulara yakınsa önceden korur
	_savas(s)
	d_ok = _bul(s.dusman_birlikleri, "okcu")
	d_pi = _bul(s.dusman_birlikleri, "piyade")
	m_at = _bul(s.muttefik_birlikleri, "suvari")
	_tasi(m_at, Vector3(30, 0, 30))
	m_at.kanada_git(d_ok.canli_merkez() + Vector3(10, 0, 0))
	_komut(s, 1.0)
	denetle(d_pi.korunan == d_ok, "Oyuncu kanat taktiğine önceden koruma")
	denetle(s._dusman_grubu("suvari").all(func(b): return b.emir == Birlik.Emir.TUT), "Uzak atlıya karşı hücum yok")

func _kanat(s: Savas) -> void:
	for taraf in [1.0, -1.0]:
		_savas(s)
		var m_at := _bul(s.muttefik_birlikleri, "suvari")
		var m_pi := _bul(s.muttefik_birlikleri, "piyade")
		_tasi(m_pi, Vector3(0, 0, 14))
		_tasi(m_at, Vector3(16 * taraf, 0, 17))
		for b in s.muttefik_birlikleri:
			if b.tur == "okcu":
				_tasi(b, Vector3(0, 0, 20))
		_komut(s, 5.0)
		var suv: Array = s._dusman_grubu("suvari")
		denetle(suv.all(func(b): return not b.kanat), "Kanat için bekler")
		_komut(s, 13.0)
		var kanatta: Array = suv.filter(func(b): return b.kanat)
		denetle(kanatta.size() == 1, "Kanat kararı tek tek verilir")
		if kanatta.is_empty():
			continue
		# Oyuncu süvarisinin öbür yanından dolanır
		denetle(signf(kanatta[0].merkez.x) == -taraf, "Oyuncu süvarisinden uzak kanat (%s)" % taraf)
		_komut(s, 13.0 + Savas.KARAR_BEKLEMESI + 0.1)
		denetle(suv.all(func(b): return b.kanat or b.emir != Birlik.Emir.TUT), "Bekleme sonrası öbür süvari de dolanır")
		kanatta[0]._manevra(13.0)
		denetle(kanatta[0].emir == Birlik.Emir.SALDIR, "Dolanan süvari hücuma geçer")

func _olcum(s: Savas) -> void:
	_savas(s)
	var t0 := Time.get_ticks_usec()
	for i in 200:
		_komut(s, 1.0 + i * 0.5)
	var ort := (Time.get_ticks_usec() - t0) / 200.0
	print("KOMUTAN · karar başına %.1f µs" % ort)
	denetle(ort < 2000.0, "Komutan kararı ucuz")

func _kusatma_turnuva(s: Savas) -> void:
	for tur in ["kusatma", "turnuva"]:
		var k := {"muttefik": {"piyade": 6, "okcu": 3, "suvari": 3, "atli_okcu": 0}, "dusman": {"piyade": 6, "okcu": 3, "suvari": 3, "atli_okcu": 2}, "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[1], tur: true}
		s.kurulum = k
		s.baslat()
		s._process(3.1)
		denetle(s.savasiyor() and s.mevzi == null, "Plan yok: %s" % tur)
		var d_ok := _bul(s.dusman_birlikleri, "okcu")
		var m_at := _bul(s.muttefik_birlikleri, "suvari")
		if d_ok != null and m_at != null:
			_tasi(m_at, d_ok.canli_merkez() + Vector3(2, 0, 2))
		_komut(s, 8.0)
		denetle(s._son_karar.is_empty(), "Açık arazi komutanı çalışmaz: %s" % tur)
		denetle(s.dusman_birlikleri.all(func(b): return b.korunan == null and not b.kanat), "Koruma/kanat yok: %s" % tur)

func _binici(s: Savas) -> void:
	_savas(s)
	var ok := _bul(s.dusman_birlikleri, "okcu")
	var pi := _bul(s.dusman_birlikleri, "piyade")
	var p := s.oyuncu
	var konum := ok.canli_merkez() + Vector3(15, 0.1, 0)
	p.global_position = konum
	_komut(s, 1.0)
	denetle(pi.korunan == null, "15 metrede yaya için koruma başlamaz")
	p.at.global_position = konum
	p.ata_bin()
	_komut(s, 2.0)
	denetle(pi.korunan == ok, "Aynı konumdaki biniciye karşı okçular korunur")
	denetle(s._dusman_grubu("suvari").any(func(b): return b.emir == Birlik.Emir.SALDIR), "Biniciye karşı hücum")
	p.attan_in()
	p.global_position = konum
	var t := s.komutan_tehdidi(ok.canli_merkez())
	denetle(t.atli > 20 and is_equal_approx(t.yaya, 15.0), "İnince oyuncu yaya sayılır, boş at tehdit oluşturmaz")


func _zorluk(s: Savas) -> void:
	var eski := Ayarlar.zorluk
	var k := {"ozel": true, "muttefik": {"piyade": 2, "okcu": 1}, "dusman": {"piyade": 2, "okcu": 1, "suvari": 1, "atli_okcu": 1}, "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[1]}
	for tur in Ayarlar.Zorluk.KIMLIKLER:
		Ayarlar.zorluk = tur
		_savas(s, k)
		var p := Ayarlar.Zorluk.profil(tur)
		var liderler := 0
		var roller := {}
		for u in Savasci.hepsi:
			if u.takim == 1:
				denetle(u.zeka_tepki == p.tepki and u.zeka_isabet == p.isabet and u.zeka_moral == p.moral, tur + " düşmanın gerçek profili")
				if u.birlik_lideri:
					liderler += 1
				roller[u.govde.get_script().resource_path] = true
			else:
				denetle(u.zeka_tepki == 1.0 and u.zeka_moral == 1.0, tur + " müttefik sabit")
		denetle(liderler == 1 and roller.size() == 3, tur + " tek lider ve üç rol")
	Ayarlar.zorluk = "cok_zor"
	var egitim := k.duplicate(true)
	egitim["egitim"] = true
	_savas(s, egitim)
	denetle(s.zorluk_profili.tepki == 1.0, "Eğitim zorluktan bağımsız")
	Ayarlar.zorluk = eski


func _ek_emirler(s: Savas) -> void:
	_savas(s)
	s.grup_sec(1)
	var b := _bul(s.muttefik_birlikleri, "piyade")
	var onde := b.canli_merkez()
	var ileri := b.ileri()
	s.emir_ver(4)
	denetle(b.emir == Birlik.Emir.TUT and b.ek_emir == 4 and (b.merkez - onde).dot(ileri) < -6.0, "Çekil emri")
	denetle(s.grup_gorevi(1) == "Çekil", "Çekilme HUD etiketi")
	s.emir_ver(5)
	denetle(b.merkez.is_equal_approx(b.canli_merkez()) and b.ek_emir == 5, "Toplan")
	s.emir_ver(6)
	denetle(b.emir == Birlik.Emir.ILERLE and b.ilerleme_carpani == 0.6, "Yavaş ilerle")
	s.emir_ver(7)
	denetle(b.ilerleme_carpani == 1.5, "Hızlı ilerle")
	s.emir_ver(Birlik.Emir.TUT)
	denetle(b.ek_emir == -1 and b.ilerleme_carpani == 1.0, "Temel emir ek emri iptal eder")
	s.emir_ver(999)
	denetle(b.emir == Birlik.Emir.TUT, "Geçersiz emir güvenli")
	s.emir_ver(6)
	var dusman := _bul(s.dusman_birlikleri, "piyade")
	_tasi(dusman, b.merkez + Vector3.FORWARD * 2.0)
	b._physics_process(0.1)
	denetle(b.emir == Birlik.Emir.SALDIR and b.ek_emir == -1 and b.ilerleme_carpani == 1.0, "Hücumda hız emri sona erer")


func _yeni_emirler(s: Savas) -> void:
	_savas(s)
	s.grup_sec(1)
	var p := _bul(s.muttefik_birlikleri, "piyade")
	var o := _bul(s.muttefik_birlikleri, "okcu")
	denetle(Savas.EMIR_ADLARI.size() == 20, "Yirmi emir")
	s.emir_ver(8)
	var odak := p.odak_hedefi()
	denetle(odak != null and p.emir == Birlik.Emir.SALDIR and p.ek_emir == 8, "Odak hedefi")
	if odak != null:
		denetle(p.uyeler[0]._hedef_sec(INF, p.merkez) == odak, "Piyade hedefi önceliklendirir")
	s.emir_ver(12)
	denetle(p.odak == null and p.emir == Birlik.Emir.TUT and p.ek_emir == 12, "Mevzi ve odak iptali")
	s.emir_ver(13)
	denetle(p.kalkan_duzeni() and p.merkez.is_equal_approx(p.canli_merkez()), "Savunma hattı")
	s.emir_ver(14)
	denetle(p.duzen == Birlik.Duzen.DAGINIK and p.emir == Birlik.Emir.ILERLE, "Açık ilerle")
	s.emir_ver(15)
	denetle(p.emir == Birlik.Emir.TUT and p.ek_emir == 15, "Yedek")
	s.emir_ver(16)
	denetle(p.ek_emir == 15, "Ok hattı piyadeyi değiştirmez")
	s.grup_sec(2)
	s.emir_ver(16)
	denetle(o.emir == Birlik.Emir.TUT and o.ek_emir == 16, "Ok hattı")
	s.grup_sec(1)
	s.emir_ver(17)
	denetle(p.ek_emir == 15, "Açık arazide kuşatma emri yok")
	s.emir_ver(18)
	denetle(p.emir == Birlik.Emir.TAKIP and p.kalkan_duzeni(), "Kalkanlı koruma")
	s.emir_ver(19)
	var d := p._en_yakin_dusman()
	var yon := d.govde.global_position - p.merkez
	yon.y = 0.0
	denetle(p.emir == Birlik.Emir.TUT and p.ileri().dot(yon.normalized()) > 0.99, "Düşmana yönel")
	s.grup_sec(0)
	s.emir_ver(11)
	denetle(p.korunan == o, "Panelden okçu koruma")
	for e in [9, 10]:
		s.emir_ver(e)
		var atli := _bul(s.muttefik_birlikleri, "suvari")
		denetle(atli != null and atli.kanat and atli.get_meta("yon_emri", -1) == e - 9, "Panelden kanat")
	var k := {"kusatma": true, "muttefik": {"piyade": 6, "okcu": 3, "suvari": 3}, "dusman": {"piyade": 6, "okcu": 3, "suvari": 0}, "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[1]}
	_savas(s, k)
	p = _bul(s.muttefik_birlikleri, "piyade")
	o = _bul(s.muttefik_birlikleri, "okcu")
	s.emir_ver(17)
	denetle(p.emir == Birlik.Emir.SALDIR and p.duzen == Birlik.Duzen.KAMA and p.ek_emir == 17, "Kuşatma hücumu")
	denetle(o.emir == Birlik.Emir.SALDIR and o.duzen == Birlik.Duzen.DAGINIK, "Kuşatma okçuları")
