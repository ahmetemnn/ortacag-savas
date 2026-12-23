extends Node
## 1.1 kampanya temposu: tac hazırlığı, vasal payı, dibe vuranın kalkışı. Savaş: siper, koşu, karşılama.
const Y := 902211
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _benim() -> int:
	return K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size()

func _ready() -> void:
	K.yuva = Y
	_tac()
	_pay()
	_kalkis()
	await _savas()
	K.kayit_sil(Y)
	print("TEMPO · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _tac() -> void:
	K.yeni_oyun("lord", 0, false)
	K.un = 150
	K.altin = 100
	denetle(K.ayril() != "" and K.statu == "vasal" and _benim() == 1, "hazırlıksız taç yok")
	K.altin = K.TAC_ALTIN
	K.oyuncu()["birlik"] = {"piyade": 40, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	denetle(K.tac_engeli() == "" and K.ayril() == "" and K.statu == "kral" and K.altin == K.TAC_ALTIN, "hazırlıklı vasal taç takar, parası kalır")
	K.yeni_oyun("lord", 0, false)
	K.altin = 0
	denetle(K.ayril(true) == "" and K.statu == "bagimsiz" and _benim() == 0, "toprağını bırakan ayrılır")
	denetle(K.yerlesimler.filter(func(y): return y["sahip"] == K.IcSavas.hukumdar(0)).size() >= 1, "bırakılan yer hükümdara geçer")

func _pay() -> void:
	K.yeni_oyun("lord", 0, false)
	K.un = 40
	var l: Array = K.yerlesimler.filter(func(y): return y["tur"] == "kale" and K.yer_krallik(y) == 7)
	K.kusatma_kazanildi(l[0])
	denetle(_benim() == 2 and l[0]["sahip"] == "Sen", "ilk kale vasalın olur")
	K.un = 40
	var altin: int = K.altin
	var metin: String = K.kusatma_kazanildi(l[1])
	denetle(l[1]["sahip"] != "Sen" and l[1]["krallik"] == 0 and K.altin > altin + 300 and "payları böldü" in metin, "payı dolan vasal altın alır")
	K.un = 200
	K.kusatma_kazanildi(l[2])
	denetle(l[2]["sahip"] == "Sen", "ünü artan daha çok yer tutar")

func _kalkis() -> void:
	K.yeni_oyun("parali", -1, false)
	var T := K.Toparlanma
	K.saat = 24.0 * 20
	K.altin = 0
	K.oyuncu()["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	T.gunluk()
	var n: int = K.toplam(K.oyuncu()["birlik"])
	denetle(n >= 12 and K.altin == 300 and K.yiyecek_gunu() >= 5, "dibe vurana eski askerler döner (%d)" % n)
	K.altin = 0
	K.oyuncu()["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	T.gunluk()
	denetle(K.toplam(K.oyuncu()["birlik"]) == 0, "aynı ay yinelenmez")
	K.kaydet()
	denetle(K.yukle(Y) and T.son_gun() == K.gun(), "son dönüş günü kayda girer")
	K.saat += 24.0 * T.ARA
	T.gunluk()
	denetle(K.toplam(K.oyuncu()["birlik"]) >= 12, "otuz gün sonra yeniden")
	K.saat += 24.0 * T.ARA
	K.oyuncu()["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	K.altin = 0
	K.Maliye.durum()["kasa"] = 5000
	denetle(not T.dipte(), "parasını kasaya saklayana yardım gelmez")
	K.Maliye.durum()["kasa"] = 0
	denetle(T.dipte(), "gerçekten tükenen dibe vurmuştur")
	K.statu = "kral"
	K.oyuncu_krallik = K.OYUNCU_K
	for y in K.yerlesimler.slice(0, 5):
		y["krallik"] = K.OYUNCU_K
		y["sahip"] = "Bir lord"
	K.savaslar = [[2, K.OYUNCU_K, K.gun(), 0, 0]]
	denetle(T._ates_kes().is_empty() and K.savaslar.size() == 1, "geniş krallığın savaşı bedava bitmez")
	K.yeni_oyun("parali", -1, false)
	K.saat = 24.0 * 20
	K.altin = 100
	K.oyuncu()["birlik"] = {"piyade": 9, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	var hy: Dictionary = K.ordular.filter(func(q): return q["tur"] == "haydut")[0]
	var rapor: String = K.yenilgi_uygula(hy)
	var kalan := int(rapor.get_slice("→ ", 1).get_slice(" ", 0))
	denetle("(9 → " in rapor and kalan < 9 and "Yeniden başlarız" in rapor, "yenilgi raporu kaybı doğru yazar, dönenleri sonda anar")
	K.altin = 5000
	K.oyuncu()["birlik"] = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(K.oyuncu())
	K.saat += 24.0 * T.ARA
	T.gunluk()
	denetle(K.toplam(K.oyuncu()["birlik"]) == 0, "parası olana dönmezler")

func _savas() -> void:
	var a := Savasci.new()
	var g := CharacterBody3D.new()
	add_child(g)
	g.add_child(a)
	for i in 30:
		a.durus(true, false, 0.05)
	denetle(a.siperde(), "yerini tutan siperdedir")
	for i in 40:
		a.durus(false, true, 0.1)
	denetle(not a.siperde() and a.dayaniklilik < 85.0 and a.dayaniklilik >= Savasci.KOSU_TABAN - 1.0, "koşan nefes tüketir (%.0f)" % a.dayaniklilik)
	g.queue_free()
	K.aktif = false
	K.bekleyen_savas = {}
	AnaSahne.mod = ""
	add_child(load("res://sahneler/ana.tscn").instantiate())
	await get_tree().process_frame
	var s := Savas.ornek
	var zor: String = Ayarlar.zorluk
	for z in ["normal", "cok_kolay"]:
		Ayarlar.zorluk = z
		s.kurulum = {"ozel": true, "muttefik": {"piyade": 8, "okcu": 0, "suvari": 0}, "dusman": {"piyade": 8, "okcu": 0, "suvari": 0}, "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[0]}
		s.baslat()
		if s.mevzi != null:
			s.mevzi_onayla()
		s._process(3.1)
		denetle(not s._hucumu_karsila(20.0), z + ": hücum yokken karşılamaz")
		s.grup_sec(0)
		s.emir_ver(Birlik.Emir.SALDIR)
		denetle(s._hucumu_karsila(20.0) == (z == "normal"), z + ": toplu hücumu karşılar")
		if z == "normal":
			var b: Birlik = s.dusman_birlikleri[0]
			denetle(b.emir == Birlik.Emir.TUT and b.duzen == Birlik.Duzen.KALKAN_DUVARI, "kalkan duvarı kurar")
			Ayarlar.zorluk = "kolay"
			s.evre_suresi += 20.0
			denetle(not s._hucumu_karsila(20.0) and s.karsilama == 2 and b.emir != Birlik.Emir.TUT or s._karsila_once.is_empty(), "zorluk değişse de sonsuza dek beklemez")
			s.karsilama = 0
			for u in b.uyeler:
				u.global_position = s.muttefik_birlikleri[0].uyeler[0].global_position + Vector3(1, 0, 0)
			denetle(not s._hucumu_karsila(20.0), "çarpışma başlamışken saf tutmaz")
	Ayarlar.zorluk = zor
