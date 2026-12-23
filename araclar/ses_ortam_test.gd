extends Node
var sayi := 0
var hata := 0
func d(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)
func _ready() -> void:
	Ses.set_process(false)
	d(Ses._katmanlar.size() == 2 and Ses._donguler.size() == Ses.ORTAM_TURLERI.size(), "iki katman, ortam önbelleği")
	for ad in Ses._donguler:
		var akis = Ses._donguler[ad]
		d(akis != null and (akis.loop if akis is AudioStreamOggVorbis else akis.loop_mode == AudioStreamWAV.LOOP_FORWARD), ad + " döngü")
	for ad in Ses.EFEKTLER:
		d(Ses._akislar[ad].size() == Ses.EFEKTLER[ad].size() and not Ses._akislar[ad].is_empty(), ad + " efekti yüklü")
	for tur in Ses.MUZIKLER:
		for f in Ses.MUZIKLER[tur]:
			var a: AudioStream = Ses._yukle(f)
			d(a != null and a.get_length() > 60.0 and a.get_length() < 260.0, "%s gerçek uzunlukta parça" % f)
	Ses._calanlar[1] = "sakin"
	Ses._parca["sakin"] = [0, 12.0]
	Ses._parca_bitti()
	d(Ses._parca["sakin"] == [1, 0.0] and Ses._katmanlar[1].stream != null, "parça bitince sıradaki başlar")
	Ses._calanlar[1] = ""
	Ses.sehirde = true
	Ses.ortam_muzik("sehir", "sakin")
	d(Ses._hedefler[1] == "sehir", "şehirde yol müziğine dönülmez")
	Ses.sehirde = false
	for p in Ses._katmanlar + [Ses._ugultu]:
		d(p.playback_type == AudioServer.PLAYBACK_TYPE_STREAM, "uzun ses akışla çalar, web'de donma yok")
	seed(3)
	var beklenen := randf()
	seed(3)
	Ses.insan("bagir", Vector3.ZERO, 1.0)
	d(randf() == beklenen, "insan sesi savaşın rastgele sayısını harcamaz")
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
	d(Ses._katmanlar[0].stream == Ses._donguler["ortam_pazar"] and absf(Ses._katmanlar[1].volume_db - Ses.MUZIK_DB - linear_to_db(Ayarlar.muzik)) < 0.01, "önbellek ve kazanç")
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
	# 1.4.1: web'de müzik ayrı paketten sonradan gelir
	var yol := OS.get_user_data_dir().path_join("muzik_dene.pck")
	var p := PCKPacker.new()
	p.pck_start(yol)
	p.add_file("res://assets/ses/muzik_yol1.ogg.import", "res://assets/ses/muzik_yol1.ogg.import")
	p.flush()
	Ses._calanlar[1] = "savas"
	Ses._katmanlar[1].stream = null
	d(Ses.muzik_paketi_ac(yol) and Ses._calanlar[1] == "", "paket gelince sessiz tür yeniden seçilir")
	d(not Ses.muzik_paketi_ac("/olmayan.pck"), "paket yoksa oyun sürer")
	d(Ses.MUZIKLER.keys().all(func(t): return Ses._parca_akisi(t) != null), "paketten sonra bütün türler çalar")
	DirAccess.remove_absolute(yol)
	var on := FileAccess.get_file_as_string("res://export_presets.cfg")
	var web := on.substr(on.find("platform=\"Web\"")).get_slice("exclude_filter=", 1).get_slice("\n", 0)
	var android := on.substr(on.find("platform=\"Android\"")).get_slice("exclude_filter=", 1).get_slice("\n", 0)
	d("muzik_*" in web and not "muzik_*" in android, "müzik yalnız web'de ayrı paket")
	d("ceviri/*" in web, "çeviri kaynağı pakete girmez")
	print("SES ORTAM · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
