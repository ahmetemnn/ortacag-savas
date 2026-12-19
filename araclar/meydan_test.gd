extends Node
## godot --headless res://araclar/meydan_test.tscn
## Yalnız test için ayrılmış, boş bir yuva kullanır. Var olan kayda dokunmaz.
const TEST_YUVASI := 902001
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	if K.kayit_var(TEST_YUVASI):
		printerr("Test yuvası dolu, işlem yapılmadı.")
		get_tree().quit(2)
		return
	K.yuva = TEST_YUVASI
	K.yeni_oyun("lord", 3)
	seed(7001)
	_kayit()
	_turnuva()
	_saha()
	K.kayit_sil(TEST_YUVASI)
	denetle(not K.kayit_var(), "Yedek dahil silme")
	print("MEYDAN · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kayit() -> void:
	K.altin = 1234
	denetle(K.kaydet(), "İlk kayıt")
	K.altin = 2345
	denetle(K.kaydet(), "Yedek döndürme")
	denetle(K.yukle() and K.altin == 2345, "Son sağlam kayıt")
	var yol := K.yuva_yolu(K.yuva)
	var f := FileAccess.open(yol, FileAccess.WRITE)
	f.store_32(111111)
	f.close()
	denetle(K.yuva_ozeti(K.yuva).get("yedek", false), "Yedek işareti")
	denetle(K.yukle() and K.altin == 1234, "Kesilmiş kayıt kurtarma")
	K.altin = 3456
	denetle(K.kaydet() and K.yukle() and K.altin == 3456, "Kurtarma sonrası kayıt")
	DirAccess.rename_absolute(yol, yol + ".yeni")
	denetle(K.yukle() and K.altin == 3456, "Kayıt değişimi sırasında kesinti")
	K.turnuva = {"katilimci": range(8)}
	K.bekleyen_savas = {"turnuva": true, "kurulum": {"turnuva": true}}
	denetle(K.kaydet() and K.yukle() and K.turnuva.is_empty() and K.bekleyen_savas.is_empty(), "Eski turnuva")
	var d: Dictionary = K.ordular[2]
	K.bekleyen_savas = {"dusman_id": d.id, "kurulum": K.savas_kurulumu(d)}
	denetle(K.kaydet() and K.yukle() and K.bekleyen_savas.dusman_id == d.id, "Bekleyen meydan savaşı")
	K.bekleyen_savas = {}

func _turnuva() -> void:
	var y: Dictionary = K.yerlesimler.filter(func(t): return t.tur == "sehir")[0]
	K.altin = 50
	denetle(K.turnuva_basla(y, 0) != "" and K.altin == 50, "Yetersiz altın")
	K.altin = 1000
	denetle(K.turnuva_basla(y, -100) != "" and K.altin == 1000, "Geçersiz bahis")
	for i in 100:
		var bahis: int = [0, 100, 300][i % 3]
		K.un = 0
		K.altin = 1000
		denetle(K.turnuva_basla(y, bahis) == "", "Katılım")
		denetle(K.turnuva_basla(y, 0) != "", "İkinci katılım engeli")
		if i == 0:
			K.turnuva_sonucu(true, [0, 0, -1, 88])
			denetle(K.turnuva.tur == 0 and K.un == 0, "Eksik takım tur atlamaz")
		for tur in 4:
			denetle(K._turnuva_gecerli() and K.turnuva.tur == tur, "Eşsiz, tam takımlar")
			if i == 4:
				var once: Dictionary = K.turnuva.duplicate(true)
				K.bekleyen_savas = {"turnuva": true, "kurulum": K.turnuva_kurulumu()}
				denetle(K.kaydet() and K.yukle() and K.turnuva == once and K.bekleyen_savas.kurulum.t_takimlar.size() == once.takimlar.size(), "Turu sürdür")
				K.bekleyen_savas = {}
			if i % 5 == tur:
				K.turnuva_sonucu(false)
				denetle(K.un == tur * 2 and K.altin == 900 - bahis, "Elenme ve ün")
				break
			K.turnuva_sonucu(true, [0, i % 3 + 1] if tur < 3 else [0])
		if i % 5 == 4:
			denetle(K.un == 21 and K.altin == 1500 + 3 * bahis, "Şampiyonluk ödülü")
		denetle(K.turnuva.is_empty(), "Turnuva kapandı")

func _saha() -> void:
	K.aktif = false
	K.bekleyen_savas = {}
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	var s := Savas.ornek
	var g := Dokunmatik.ornek
	var piyade := s.muttefik_birlikleri[0]
	var ok := s.muttefik_birlikleri[1]
	var at := s.muttefik_birlikleri[2]
	var m = s.mevzi
	denetle(m != null, "Meydan hazırlığı")
	if m == null:
		sahne.free()
		return
	s._process(6.0)
	denetle(s.geri_sayimda() and s.evre_suresi == 0.0 and not piyade.can_process(), "Hazırlık sırasında zaman durur")
	for boy in [Vector2(844,390), Vector2(1600,720), Vector2(1024,768)]:
		m.boyut(boy)
		denetle(Rect2(Vector2.ZERO,boy).encloses(m.harita) and Rect2(Vector2.ZERO,boy).encloses(m.dugme(5)), "Ekrana sığar")
	m.boyut(get_viewport().get_visible_rect().size)
	var ilk: Array = m.hedefler.duplicate()
	for nok in [Vector2(0,-10), Vector2(38,18), Vector2(0,21), Vector2(0,11)]:
		_bas(g, m.nokta(nok))
		denetle(m.hedefler == ilk and not m.uyari.is_empty(), "Geçersiz konum reddi")
	var cadir := Vector2(0,33)
	Dunya.engeller.append([cadir,2.0,3.0])
	_bas(g, m.nokta(Vector2(0,31)))
	denetle(m.hedefler == ilk and "Çadır" in m.uyari, "Çadır engeli")
	Dunya.engeller.pop_back()
	_bas(g, m.dugme(1).get_center())
	_bas(g, m.nokta(Vector2(-15,26)))
	denetle(m.hedefler[1] == Vector2(-15,26) and ok.merkez.x == 0, "Okçu önizlemesi")
	_bas(g, m.dugme(4).get_center())
	denetle(m.hedefler == ilk, "Dizilimi sıfırla")
	_bas(g, m.dugme(0).get_center())
	_bas(g, m.nokta(Vector2(-18,8)))
	_bas(g, m.dugme(5).get_center())
	denetle(s.mevzi == null and piyade.can_process() and piyade.merkez == Vector3(-18,0,8), "Başlat")
	for a in piyade.uyeler:
		denetle(a.global_position.is_equal_approx(piyade.yuva_konumu(a.yuva) + Vector3.UP * 0.1), "Asker konumu")
	s._process(3.1)
	denetle(s.savasiyor() and not g.saldiri_basildi, "Savaşa temiz geçiş")
	_panel(s, g, piyade, ok, at)
	for i in [2, 0, 1]:
		g.komut_acik = true
		var e := InputEventScreenTouch.new()
		e.position = g.taktik_alani(i).get_center()
		e.pressed = true
		g._dokunus(e)
		denetle(g.taktik == i and not g.komut_acik, "Dokunmatik emir")
		s._process(0.01)
		if i == 2:
			piyade._manevra(0.4)
			denetle(piyade.korunan == ok and piyade.merkez.distance_to(ok.canli_merkez()) < 4.1, "Okçu koruma")
		else:
			denetle(at.kanat and (at.merkez.x < 0) == (i == 0), "Kanat hedefi")
			at._manevra(13.0)
			denetle(not at.kanat and at.emir == Birlik.Emir.SALDIR, "Hücum geçişi")
	s.emir_ver(Birlik.Emir.TUT)
	denetle(piyade.korunan == null and not at.kanat, "Yeni emir")
	var a: Okcu = ok.uyeler[0]
	a._silah_degistir(true)
	denetle(a.gorsel._kilic_ek.visible and not a.gorsel._yay_ek.visible and a.savasci.menzil > 0.0, "Kılıç")
	a._silah_degistir(false)
	denetle(a.gorsel._yay_ek.visible and not a.gorsel._kilic_ek.visible and a.savasci.menzil == 0.0, "Yay")
	_darbe(s, at.uyeler[0])
	s.kurulum = {"t_gecen": 2}
	s._elenenler.assign([3, 1, 2])
	denetle(s.turnuva_sirasi([0]) == [0, 3], "Eş zamanlı eleme")
	denetle(Ayarlar.olcek_hesapla(20, 60, 1.5) >= 0.5, "Ölçek sınırı")
	s.kurulum = {"muttefik":{"suvari":10,"atli_okcu":2}, "dusman":{"piyade":2}, "m_boluk":Savas.BOLUK[0], "d_boluk":Savas.BOLUK[1]}
	s.baslat()
	denetle(s.mevzi != null and s.mevzi.hedefler.size() == 2, "Yeni savaşta plan yenilenir")
	denetle(s.mevzi.ad(s.muttefik_birlikleri[1]) == "Atlı okçu", "Atlı okçular ayrı")
	denetle(s.muttefik_birlikleri[0].sutun <= 7, "Geniş süvari kanadı")
	var fare := InputEventMouseButton.new()
	fare.button_index = MOUSE_BUTTON_LEFT
	fare.pressed = true
	s.mevzi.boyut(get_viewport().get_visible_rect().size)
	fare.position = s.mevzi.dugme(1).get_center()
	g._input(fare)
	denetle(s.mevzi.secim == 1, "Fare ile seçim")
	var tus := InputEventKey.new()
	tus.keycode = KEY_ENTER
	tus.pressed = true
	g._input(tus)
	denetle(s.mevzi == null and s.geri_sayimda(), "Enter ile başlat")
	s.kurulum["kusatma"] = true
	s.baslat()
	denetle(s.mevzi == null, "Kuşatmada plan yok")
	s.kurulum.erase("kusatma")
	s.kurulum["turnuva"] = true
	s.baslat()
	denetle(s.mevzi == null, "Turnuvada plan yok")
	sahne.free()

func _bas(g: Dokunmatik, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = true
	g._input(e)

func _darbe(s: Savas, at: Atli) -> void:
	var ileri := Vector3.FORWARD
	var merkez := Vector3(-25, 0.1, 1)
	at.global_position = merkez
	var hedef := Asker.olustur("sovalye", 1, Savas.KIRMIZI, "Denek", 0.5)
	s.add_child(hedef)
	var h := hedef.savasci
	denetle(h.kalkan and h.kalkan_can == 70.0 and at.savasci.kalkan_can > 0.0, "Piyade ve binicide kalkan")
	denetle(Atli.carpma_siddeti(9, 0) > Atli.carpma_siddeti(6, 0), "Hız etkisi")
	denetle(Atli.carpma_siddeti(9, 0.9) < Atli.carpma_siddeti(9, 0), "Sıyıran temas")
	var bekleme := {}
	for konum in [Vector3(0,0,1), Vector3(1.2,0,-0.7), Vector3(0,3,-1)]:
		hedef.global_position = merkez + konum
		denetle(Atli.hucum_darbesi(at.savasci, ileri, 9, bekleme, 0.01) == 9 and bekleme.is_empty(), "Temas alanı dışında")
	hedef.global_position = merkez + ileri
	denetle(Atli.hucum_darbesi(at.savasci, ileri, 4, bekleme, 0.01) == 4 and bekleme.is_empty(), "Yavaş atta darbe yok")
	hedef.rotation.y = PI
	h.blok_baslat(Savasci.Yon.TEPE)
	var ok := Ok.new()
	ok.hiz = ileri * 30
	denetle(ok._kalkanla_bloklandi(h), "Sağlam kalkan oku keser")
	var ilk := h.can
	var kalan := Atli.hucum_darbesi(at.savasci, ileri, 9, bekleme, 0.01)
	var korumali := ilk - h.can
	denetle(kalan < 9 and h.kalkan_can < 70 and korumali > 0, "Kalkan darbeyi emer")
	denetle(h.itme_hizi(0.1).z < 0 and h.savrulma.z < 0, "Birden çok kare savrulma")
	h.itme_hizi(1.0)
	denetle(h.savrulma == Vector3.ZERO, "İtme sönümlenir")
	denetle(Atli.hucum_darbesi(at.savasci, ileri, 9, bekleme, 0.1) == 9 and h.can == ilk - korumali, "Tekrarlı temas engeli")
	var say := [0]
	h.kalkan_kirildi.connect(func(): say[0] += 1)
	h.kalkan_yipran(100)
	h.kalkan_yipran(100)
	denetle(not h.kalkan and h.kalkan_can == 0 and not hedef.gorsel._kalkan_ek.visible and say[0] == 1, "Kalkan bir kez kırılır")
	h.durum = Savasci.Durum.BLOK
	denetle(not ok._kalkanla_bloklandi(h), "Kırık kalkanla ok durmaz")
	ok.free()
	ilk = h.can
	denetle(Atli.hucum_darbesi(at.savasci, ileri, 9, bekleme, 1.6) > kalan and ilk - h.can > korumali, "Kalkansız isabet")
	hedef.free()
	var mizrak := Asker.olustur("sovalye", 1, Savas.KIRMIZI, "Mızrak", 0.5, "mizrak")
	s.add_child(mizrak)
	mizrak.global_position = merkez + ileri
	mizrak.rotation.y = PI
	mizrak.velocity = Vector3.RIGHT * 3.0
	denetle(not Atli.mizrak_karsilar(mizrak.savasci, ileri, at.savasci, 9), "Koşan mızraklı hücumu durduramaz")
	mizrak.velocity = Vector3.ZERO
	denetle(Atli.hucum_darbesi(at.savasci, ileri, 9, bekleme, 0.01) == 1 and at.at.can < at.at.azami_can, "Hazır mızrak süvariyi durdurur")
	mizrak.free()
	var iki := Asker.olustur("sovalye", 1, Savas.KIRMIZI, "İki el", 0.5, "iki_elli")
	s.add_child(iki)
	denetle(not iki.savasci.kalkan and iki.savasci.kalkan_azami == 0, "İki elde kalkan yok")
	iki.free()
	var okcu := Atli.olustur("sovalye", 1, Savas.KIRMIZI, "Atlı okçu", 0.5, Atli.Tur.OKCU)
	s.add_child(okcu)
	denetle(not okcu.savasci.kalkan, "Atlı okçuda kalkan yok")
	okcu.free()
	var oyuncu := s.oyuncu
	var silah := oyuncu.sinif
	var dusman_at: Atli = s._dusman_grubu("suvari")[0].uyeler[0]
	oyuncu.sinif = "mizrak"
	oyuncu.velocity = Vector3.ZERO
	oyuncu.rotation.y = 0.0
	oyuncu.savasci.durum = Savasci.Durum.BOSTA
	denetle(not Atli.mizrak_karsilar(oyuncu.savasci, Vector3.BACK, dusman_at.savasci, 8), "Oyuncu mızrağı hazırlamalı")
	oyuncu.savasci.blok_baslat(Savasci.Yon.TEPE)
	denetle(not Atli.mizrak_karsilar(oyuncu.savasci, ileri, dusman_at.savasci, 8), "Arkadan hücum durdurulamaz")
	denetle(Atli.mizrak_karsilar(oyuncu.savasci, Vector3.BACK, dusman_at.savasci, 8), "Oyuncu mızrakla karşılar")
	Engine.time_scale = 1.0
	oyuncu.sinif = silah
	var birlik := at.birlik
	var i := birlik.uyeler.find(at)
	at.savasci.kalkan_yipran(500)
	at.at.darbe_al(1000)
	var yaya = birlik.uyeler[i]
	denetle(yaya is Asker and not yaya.savasci.kalkan and not yaya.gorsel._kalkan_ek.visible, "Attan düşen süvari kırık kalkanı yenilemez")

# Olaylar doğrudan düğme işleyicisine değil, sahnenin giriş hattına gider.
func _dokun(alan: Rect2) -> void:
	var p := alan.get_center()
	var d := InputEventScreenDrag.new()
	d.index = 2
	d.position = p + Vector2(4, 3)
	d.relative = d.position - p
	for basili in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 2
		e.position = p if basili else d.position
		e.pressed = basili
		get_viewport().push_input(e, true)
		if basili:
			get_viewport().push_input(d, true)

func _panel(s: Savas, g: Dokunmatik, pi: Birlik, ok: Birlik, at: Birlik) -> void:
	var eski := ok.emir
	_dokun(g.komut_alani())
	_dokun(g.grup_alani(3))
	_dokun(g.emir_alani(Birlik.Emir.TAKIP))
	s._process(0.01)
	denetle(s.secili_grup == 3 and at.emir == Birlik.Emir.TAKIP and ok.emir == eski and pi.emir == Birlik.Emir.TUT, "Aynı karede grup ve emir yalnız süvariyi etkiler")
	for i in [0, 1]:
		_dokun(g.komut_alani())
		_dokun(g.taktik_alani(i))
		s._process(0.01)
		denetle(at.kanat and (at.merkez.x < 0) == (i == 0) and not g.komut_acik, "Panelden kanat değişimi")
		denetle(s.grup_gorevi(3) == ["Sol kanat", "Sağ kanat"][i], "Panelde kanat yönü")
	var konumlar := []
	for a in at.uyeler:
		konumlar.append(a.global_position)
		a.global_position = at.merkez
	at._manevra(0.4)
	denetle(not at.kanat and at.emir == Birlik.Emir.SALDIR, "Hedefe ulaşınca süreyi beklemeden hücum")
	for i in at.uyeler.size():
		at.uyeler[i].global_position = konumlar[i]
	_dokun(g.komut_alani())
	_dokun(g.taktik_alani(2))
	s._process(0.01)
	pi._manevra(0.4)
	var once := pi.merkez
	for a in ok.uyeler:
		a.global_position.x += 12
	pi._manevra(0.4)
	denetle(s.grup_gorevi(1) == "Koruma", "Panelde koruma görevi")
	denetle(pi.korunan == ok and pi.duzen == Birlik.Duzen.KALKAN_DUVARI and once.distance_to(pi.merkez) > 4 and pi.merkez.distance_to(ok.canli_merkez()) <= 4.01, "Koruma hattı okçuları izler")
	for a in ok.uyeler:
		a.global_position.x -= 12
	_dokun(g.komut_alani())
	_dokun(g.grup_alani(1))
	_dokun(g.emir_alani(Birlik.Emir.ILERLE))
	s._process(0.01)
	denetle(pi.korunan == null and pi.emir == Birlik.Emir.ILERLE and at.emir == Birlik.Emir.SALDIR, "Piyade emri korumayı bitirir, süvariyi etkilemez")
	denetle(not g.saldiri_basildi and not g.saldiri_birakildi and not g.kamera_degisti and g.bakis == Vector2.ZERO and not g.joy_aktif, "Panel dokunuşu saldırı, kamera veya hareket başlatmaz")
	s.grup_sec(0)
	s.emir_ver(Birlik.Emir.TUT)
