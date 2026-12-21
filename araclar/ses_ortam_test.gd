extends Node
const OM := preload("res://kod/oyun/ortam_muzik.gd")
var sayi := 0
var hata := 0
func d(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)
func _ready() -> void:
	Ses.set_process(false)
	d(Ses._katmanlar.size() == 2 and Ses._donguler.size() == 6, "iki katman, altı önbellek")
	var bellek := 0
	for ad in Ses._donguler:
		var akis: AudioStreamWAV = Ses._donguler[ad]
		var kaynak := OM.ortam(ad.trim_prefix("ortam_")) if ad.begins_with("ortam_") else OM.muzik(ad.trim_prefix("muzik_"))
		d(akis.data == kaynak.data and akis.mix_rate == kaynak.mix_rate, ad + " çevrimdışı birebir PCM")
		d(akis.loop_mode == AudioStreamWAV.LOOP_FORWARD and akis.loop_end == akis.data.size() / 2, ad + " döngü")
		bellek += akis.data.size()
	d(bellek <= 1600000, "PCM bellek sınırı")
	Ses.ortam_muzik("kamp", "sakin")
	Ses._process(0.1)
	Ses._process(Ses.GECIS_SN)
	d(Ses._calanlar == ["kamp", "sakin"] and Ses._agirliklar == [1.0, 1.0], "ilk açılış")
	var onceki := Ses._katmanlar[0].stream
	Ses.ortam_muzik("kamp", "sakin")
	Ses._process(0.1)
	d(Ses._katmanlar[0].stream == onceki and Ses._agirliklar[0] == 1.0, "aynı hedef yeniden başlamaz")
	Ses.ortam_muzik("sehir", "gerilim")
	Ses._process(Ses.GECIS_SN / 2.0)
	d(Ses._calanlar[0] == "kamp" and is_equal_approx(Ses._agirliklar[0], 0.5), "kademeli kapanış")
	Ses.ortam_muzik("pazar", "savas")
	Ses._process(Ses.GECIS_SN / 2.0)
	d(Ses._calanlar == ["pazar", "savas"] and Ses._agirliklar == [0.0, 0.0], "son istek sessizde")
	Ses._process(Ses.GECIS_SN)
	d(Ses._katmanlar[0].stream == Ses._donguler["ortam_pazar"] and is_equal_approx(Ses._katmanlar[1].volume_db, Ses.MUZIK_DB), "önbellek ve kazanç")
	Ses.ortam_muzik("?", "?")
	Ses._process(Ses.GECIS_SN)
	d(Ses._calanlar == ["", ""] and Ses._katmanlar[0].stream == null, "geçersiz hedef sessizlik")
	Kampanya.yeni_oyun("lord", 3)
	var y: Dictionary = Kampanya.yerlesimler.filter(func(z): return z.tur == "sehir" and not Kampanya.oyuncuya_dusman(z.krallik))[0]
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.yerlesim_ac(y)
	d(Ses._hedefler == ["sehir", "sakin"], "gerçek yerleşim menüsü")
	ui._pazar_penceresi(y)
	d(Ses._hedefler == ["pazar", "sakin"], "gerçek pazar")
	ui._pazar_penceresi(y)
	d(Ses._hedefler == ["pazar", "sakin"], "pazar yenileme")
	ui._kusatma_penceresi(y)
	d(Ses._hedefler == ["kamp", "gerilim"], "kuşatma kampı")
	ui._pencere_kapat()
	d(Ses._hedefler == ["", "sakin"], "haritaya dönüş")
	ui.free()
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	var saha := preload("res://sahneler/ana.tscn").instantiate()
	add_child(saha)
	var s := Savas.ornek
	d(Ses._hedefler == ["", "gerilim"], "gerçek savaş hazırlığı")
	if s.mevzi != null:
		s.mevzi_onayla()
	s._process(3.1)
	d(Ses._hedefler == ["", "savas"], "gerçek savaş")
	s._bitir(true)
	d(Ses._hedefler == ["", "sakin"], "savaş sonu")
	saha.free()
	d(Ses._katmanlar.size() == 2, "oynatıcılar sabit")
	print("SES ORTAM · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
