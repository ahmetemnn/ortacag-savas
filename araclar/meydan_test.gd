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
	s.kurulum = {"t_gecen": 2}
	s._elenenler.assign([3, 1, 2])
	denetle(s.turnuva_sirasi([0]) == [0, 3], "Eş zamanlı eleme")
	denetle(Ayarlar.olcek_hesapla(20, 60, 1.5) >= 0.5, "Ölçek sınırı")
	sahne.free()
