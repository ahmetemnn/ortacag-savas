extends Node
## 0.98 kayıt dayanıklılığı: 100 kaydet-yükle döngüsü, bozulma, yarıda kesilme, yedekler, aktarma ve
## gerçek eski sürümlerin (0.28-0.90) koduyla üretilmiş kayıtların bu sürümde açılıp oynanması.
const Sim := preload("res://araclar/dunya_sim.gd")
const FIKSTUR := "res://araclar/kayitlar"
const Y := 902190
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _yaz(ek: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(K.yuva_yolu(Y) + ek, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()

func _oz(d: Dictionary) -> String:
	return var_to_str(d).sha256_text()

func _ready() -> void:
	K.kayit_sil(Y)
	K.yuva = Y
	K.yeni_oyun("lord", 0, false)
	seed(98)
	_dongu()
	_bozulma()
	_kesinti()
	_yedek()
	_ordu_omru()
	await _eski_surumler()
	K.kayit_sil(Y)
	print("KAYIT · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _dongu() -> void:
	denetle(K.kaydet() and K.yukle(Y), "ilk kayıt")
	K.kaydet()
	var once := K._kayit_verisi().duplicate(true)
	var boy0 := FileAccess.get_file_as_bytes(K.yuva_yolu(Y)).size()
	var t0 := Time.get_ticks_msec()
	var sapan := 0
	for i in 100:
		if not (K.kaydet() and K.yukle(Y)):
			sapan += 1
	var ms := (Time.get_ticks_msec() - t0) / 100.0
	var son := K._kayit_verisi()
	for a in once:
		denetle(var_to_str(once[a]) == var_to_str(son[a]), "100 döngüde değişmeyen alan: %s" % a)
	var boy1 := FileAccess.get_file_as_bytes(K.yuva_yolu(Y)).size()
	denetle(sapan == 0 and absi(boy1 - boy0) < 64, "100 döngü, dosya büyümez (%d → %d)" % [boy0, boy1])
	print("DÖNGÜ %.1f ms · %d KB" % [ms, boy1 / 1024])

func _bozulma() -> void:
	K.kaydet()
	K.kaydet()  # yedek de sağlam
	var iyi := FileAccess.get_file_as_bytes(K.yuva_yolu(Y))
	var kacan := 0
	for i in 200:  # tek bir bit bile bozulsa ana dosya kabul edilmez
		var b := iyi.duplicate()
		var n := randi() % b.size()
		b[n] = b[n] ^ (1 << (randi() % 8))
		if not K._coz(b).is_empty():
			kacan += 1
	denetle(kacan == 0, "bozuk bayt yakalanır (%d kaçtı)" % kacan)
	for n in [0, 3, 7, 40, iyi.size() / 2, iyi.size() - 37, iyi.size() - 35, iyi.size() - 1]:
		denetle(K._coz(iyi.slice(0, n)).is_empty(), "kısa dosya %d" % n)
	denetle(K._coz(iyi.slice(0, iyi.size() - 36)).size() > 0, "imzasız eski biçim açılır")
	var bozuk := iyi.duplicate()
	bozuk[bozuk.size() / 2] ^= 255
	_yaz("", bozuk)
	var oz := K.yuva_ozeti(Y)
	denetle(oz.get("uyumlu", false) and oz.get("yedek", false) and K.yukle(Y), "bozuk ana kayıtta yedek açılır")
	denetle(K.kaydet() and not K.yuva_ozeti(Y).get("yedek", true), "sonraki kayıt onarır")

func _kesinti() -> void:
	# Kaydın her adımında kesilme: geriye hep açılabilir bir dosya kalır
	K.altin = 111
	K.kaydet()
	var a := FileAccess.get_file_as_bytes(K.yuva_yolu(Y))
	K.altin = 222
	var b := K._paketle(K._kayit_verisi())
	for d in [["yarım geçici", {"": a, ".yeni": b.slice(0, b.size() / 3)}, 111], ["geçici tam, ana duruyor", {"": a, ".yeni": b}, 111],
			["ana yedeğe taşındı", {".yedek": a, ".yeni": b}, 222], ["yalnız yedek", {".yedek": a}, 111], ["sıfır baytlık ana", {"": PackedByteArray(), ".yedek": a}, 111]]:
		K.kayit_sil(Y)
		for ek in d[1]:
			_yaz(ek, d[1][ek])
		K.altin = 0
		denetle(K.yukle(Y) and K.altin == d[2], "%s: %d altın" % [d[0], K.altin])
		denetle(K.kaydet() and K.yukle(Y) and K.altin == d[2], "%s: sonra kaydedilir" % d[0])
	K.kayit_sil(Y)
	denetle(not K.yukle(Y) and not K.kayit_var(Y), "silinince kopya kalmaz")

func _yedek() -> void:
	K.yeni_oyun("lord", 0, false)
	for g in [1, 3, 6, 8, 12]:
		K.saat = (g - 1) * 24.0 + 8.0
		K.altin = g * 100
		K.kaydet()
		if g == 3:
			denetle(K.elle_kaydet(), "elle kayıt")
	var l := K.yedekler(Y)
	var gunler := {}
	for x in l:
		gunler[x[0]] = x[2]
	denetle(gunler.get(".elle") == 3 and gunler.get(".yedek") == 8 and gunler.has(".eski") and gunler[".eski"] <= 8, "yedek günleri %s" % gunler)
	denetle(K.yedege_don(Y, ".elle") and K.yukle(Y) and K.gun() == 3 and K.altin == 300, "elle kayda dönülür")
	# "Bıraktığın ilerleme" otomatik kayıtlarla silinmez
	for i in 4:
		K.saat += 48.0
		K.kaydet()
	denetle(K.yedekler(Y).any(func(x): return x[0] == ".onceki" and x[2] == 12), "bırakılan 12. gün dört kayıttan sonra da durur")
	denetle(K.yedege_don(Y, ".onceki") and K.yukle(Y) and K.gun() == 12, "geri dönüş de geri alınır")
	denetle(K.yedekler(Y).any(func(x): return x[0] == ".onceki" and x[2] == 11), "bu kez bırakılan da saklanır: %s" % [K.yedekler(Y)])
	# Aynı dosyayı iki kez almak kaybettirmez
	var on := K.kayit_baytlari(Y)
	K.yedege_don(Y, ".elle")
	K.yedege_don(Y, ".elle")
	denetle(K.yedekler(Y).any(func(x): return x[2] == 12), "iki kez alınca 12. gün kalır")
	denetle(K.kayit_al(Y, on) == "" and K.yukle(Y), "geri konur")
	# Tek güncel kopya .yeni iken alma onu ezmez
	var ana := FileAccess.get_file_as_bytes(K.yuva_yolu(Y))
	K.kayit_sil(Y)
	_yaz(".yeni", ana)
	K.saat = 24.0
	denetle(K.kayit_al(Y, K._paketle(K._kayit_verisi())) == "" and K.yedekler(Y).any(func(x): return x[2] == 12), "kurtarılan geçici kayıt saklanır")
	# Aynı yuvada yeni kampanya: eskisi adıyla ayrı durur, kopyaları karışmaz
	K.kayit_al(Y, ana)
	K.yukle(Y)
	K.oyuncu_adi = "Eski"
	K.elle_kaydet()
	K.yeni_oyun("tuccar", -1, false)
	K.oyuncu_adi = "Yeni"
	denetle(K.yeni_kampanya_kaydet(), "yeni kampanya kaydı")
	for i in 3:
		K.kaydet()
	var yl := K.yedekler(Y)
	denetle(yl.filter(func(x): return x[5] == "Eski").size() == 1 and yl[0][0] == ".onceki" and yl[0][2] == 12, "eski kampanya tek ve adıyla durur: %s" % [yl])
	# Yanlış türde alanlar
	for boz in [["altin", "x"], ["yerlesimler", [1]], ["ordular", [K.ordular[0], 7]], ["saat", null], ["iliski", 7], ["ekipman", []], ["ozet", 5], ["un", INF]]:
		var bz := K._kayit_verisi().duplicate()
		bz[boz[0]] = boz[1]
		denetle(K.kayit_al(Y, K._paketle(bz)) != "", "bozuk alan: %s" % boz[0])
	K.kayit_al(Y, ana)
	K.yukle(Y)
	K.saat = 11 * 24.0 + 8.0
	K.kaydet()
	denetle(not K.yedege_don(Y, "../x") and not K.yedege_don(Y, ""), "bilinmeyen uzantı")
	# Aktarma
	var v := K.kayit_baytlari(Y)
	K.kayit_sil(Y)
	denetle(K.kayit_al(Y, v) == "" and K.yukle(Y) and K.gun() == 12, "dosyadan alınır")
	for kotu in [PackedByteArray(), "merhaba dünya".to_utf8_buffer(), v.slice(0, 5000), var_to_bytes({"surum": 3})]:
		denetle(K.kayit_al(Y, kotu) != "" and K.yukle(Y) and K.gun() == 12, "geçersiz dosya mevcut kaydı bozmaz")
	var ad := KayitAktar.dosya_adi({"ad": "Çağrı Öz/..\\Ünlü", "gun": 7})
	denetle(ad == "ortacag-cagri-oz----unlu-gun7.ortacag", "dosya adı güvenli: %s" % ad)

## Renkli asker örgüleri kapanırken boş malzeme hatası da günlüğe düşmemeli.
func _ordu_omru() -> void:
	for tur in ["paladin", "sovalye"]:
		var o := HaritaOrdu.new()
		add_child(o)
		o.kur(tur, Color.BLUE)
		o.guncelle(Vector3.ONE, true, 0.05)
		denetle(not o._boyalar.is_empty(), "%s renkli ordu" % tur)
		if o._boyalar.is_empty():
			o.free()
			continue
		var boya: WeakRef = weakref(o._boyalar[0])
		o.free()
		denetle(boya.get_ref() == null, "%s boyası orduyla bırakılır" % tur)

func _eski_surumler() -> void:
	var l := Array(DirAccess.get_files_at(FIKSTUR)).filter(func(f): return f.ends_with(".gz"))
	denetle(l.size() >= 14, "eski sürüm kayıtları (%d)" % l.size())
	for f: String in l:
		var b := FileAccess.get_file_as_bytes(FIKSTUR + "/" + f).decompress_dynamic(20_000_000, FileAccess.COMPRESSION_GZIP)
		K.kayit_sil(Y)
		_yaz("", b)
		var g0 := int(float(K._oku(K.yuva_yolu(Y)).get("saat", 0.0)) / 24.0) + 1
		if not K.yukle(Y):
			denetle(false, "%s açılır" % f)
			continue
		var yer := K.yerlesimler.size()
		denetle(K.gun() == g0 and K.toplam(K.oyuncu()["birlik"]) >= 0, "%s açılır, %d. gün" % [f, K.gun()])
		# Açılan kampanya on gün ilerler, kaydedilir, yeniden açılır
		var sim := Sim.new()
		sim.set_meta("sinama", true)
		add_child(sim)
		sim.h = load("res://sahneler/harita.tscn").instantiate()
		sim.add_child(sim.h)
		sim.h.set_process(false)
		await get_tree().process_frame
		for i in 40:
			if not K.bekleyen_savas.is_empty():
				K.bekleyen_savas = {}
			sim.h.zaman_hizi = 3
			sim.h._process(0.5)
			if sim.h._arayuz.pencere_acik():
				sim.h._arayuz._pencere_kapat()
		# Oyun sahne değiştirirken olduğu gibi çizim kuyruğunu boşaltıp sonraki kareye geç.
		sim.queue_free()
		await get_tree().process_frame
		denetle(not is_instance_valid(sim), "%s eski harita kaldırıldı" % f)
		denetle(K.gun() >= g0 and K.yerlesimler.size() == yer, "%s ilerler (%d → %d)" % [f, g0, K.gun()])
		denetle(K.kaydet() and K.yukle(Y), "%s yeniden kaydedilir" % f)
		var bir := _oz(K._kayit_verisi())
		K.kaydet()
		K.yukle(Y)
		denetle(bir == _oz(K._kayit_verisi()), "%s ikinci yüklemede değişmez" % f)
