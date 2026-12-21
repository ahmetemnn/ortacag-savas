extends Node
## 0.60 ticaret: otuz mal, eski pazarların genişlemesi, geçmiş, talep, ambargo, imtiyaz, tekel, rota, kayıt.
const YUVA := 902062
const ESKI := ["tahil", "tuz", "balik", "peynir", "bal", "uzum", "sarap", "bira", "yun", "kumas", "deri", "kurk", "kereste", "comlek", "demir", "alet", "silah", "zirh", "baharat", "ipek"]
var K := Kampanya
var T := Kampanya.Ticaret
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 0, false)
	seed(6000)
	_mallar()
	_genisleme()
	_gecmis()
	_talep()
	_ambargo()
	_imtiyaz()
	_rota()
	_uzun()
	_kayit()
	_arayuz()
	K.kayit_sil(YUVA)
	print("TİCARET60 · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _sehirler() -> Array:
	return K.yerlesimler.filter(func(y): return y["tur"] == "sehir")

func _mallar() -> void:
	denetle(K.MALLAR.size() == 30, "otuz mal: %d" % K.MALLAR.size())
	var uretilen := {}
	for y in K.yerlesimler:
		if K.pazar_var(y):
			K.pazar_hazirla(y)
			for m in y["uretim"]:
				uretilen[m] = int(uretilen.get(m, 0)) + 1
				denetle(K.MALLAR.has(m), "tanımlı mal: " + m) if not K.MALLAR.has(m) else null
	for m in K.MALLAR:
		denetle(uretilen.has(m), "üreten yer var: " + m)
		denetle(Ikon.doku(m) != null and Ikon.RENK.has(m), "simgesi var: " + m)
	denetle(K.MALLAR.keys().slice(0, 20) == ESKI, "eski malların sırası değişmez")

func _genisleme() -> void:
	var y: Dictionary = _sehirler()[2]
	var stok := {}
	for m in ESKI:
		stok[m] = 7.0
	y["stok"] = stok.duplicate()
	y["uretim"] = ["silah", "alet"]
	K.pazar_hazirla(y)
	denetle(y["stok"].size() == 30 and ESKI.all(func(m): return y["stok"][m] == 7.0) and y["uretim"].slice(0, 2) == ["silah", "alet"] and y["uretim"].size() > 2, "eski pazar otuz mala çıkar, eskisi korunur")
	var s: Dictionary = y["stok"].duplicate()
	K.pazar_hazirla(y)
	denetle(y["stok"] == s, "ikinci kez genişlemez")

func _gecmis() -> void:
	var y: Dictionary = _sehirler()[0]
	K.ticaret = {}
	denetle(T.gecmis(y, "ipek").is_empty() and T.egilim(y, "ipek") == 1.0, "kayıtsız geçmiş boş")
	for i in 60:
		K.saat += 24.0
		T.ornekle()
	var g := T.gecmis(y, "ipek")
	denetle(g.size() == T.ORNEK_SAYI and absf(g[-1] - K.fiyat(y, "ipek")) < 5.0, "on iki örnek saklanır, son örnek doğru")
	y["stok"]["ipek"] = 0.0
	denetle(T.egilim(y, "ipek") > 1.1, "stok bitince eğilim yukarı")

func _talep() -> void:
	K.ticaret = {}
	var y: Dictionary = _sehirler()[1]
	var f := K.fiyat(y, "ot")
	T.durum()["talep"][y["ad"]] = {"mal": "ot", "neden": "salgin", "carpan": 1.8, "bitis": K.gun() + 3}
	denetle(is_equal_approx(K.fiyat(y, "ot"), f * 1.8) and T.talep_carpani(y, "mum") == 1.0, "talep yalnız aranan malı pahalandırır")
	denetle(K.satis_fiyati(y, "ot") < K.alis_fiyati(y, "ot"), "talepte de al-sat kazandırmaz")
	var gorulen := {}
	for i in 400:
		K.saat += 24.0
		T._talep_gunu()
		denetle(T.durum()["talep"].size() <= T.TALEP_AZAMI, "dalga sınırı") if i % 50 == 0 else null
		for t in T.durum()["talep"].values():
			gorulen[t["neden"]] = true
	denetle(gorulen.size() >= 5 and not T.durum()["talep"].values().any(func(t): return int(t["bitis"]) <= K.gun()), "dalgalar gelir geçer: %s" % str(gorulen.keys()))

func _ambargo() -> void:
	K.ticaret = {}
	K.altin = 5000
	var y: Dictionary = _sehirler().filter(func(x): return x["krallik"] == 3)[0]
	K.iliski[3] = -50
	T._ambargo_gunu()
	denetle(T.pazar_engeli(y) != "" and not K.satilabilir(y) and not K.alinabilir(y, y["uretim"][0]), "kötü ilişkide pazar kapanır")
	denetle(K.mal_al(y, y["uretim"][0]) != "" and K.altin == 5000, "kapalı pazarda alım yok")
	denetle(T.kefaret_ode(3) == "" and T.pazar_engeli(y) == "" and K.altin == 5000 - 800, "kefaret pazarı açar: %d" % K.altin)
	T._ambargo_gunu()
	denetle(T.pazar_engeli(y) == "", "kefaretten sonra hemen dönmez")
	# Kral ambargosu yolu keser
	denetle(T.ambargo_degistir(2) != "", "kral olmadan ambargo yok")
	K.statu = "kral"
	K.oyuncu_krallik = K.OYUNCU_K
	var benim: Dictionary = _sehirler()[4]
	benim["krallik"] = K.OYUNCU_K
	var onun: Dictionary = _sehirler().filter(func(x): return x["krallik"] == 2)[0]
	denetle(K.akis_acik(benim, onun), "barışta yol açık")
	K.iliski[2] = 0
	denetle(T.ambargo_degistir(2) == "" and not K.akis_acik(benim, onun) and int(K.iliski[2]) == -10, "ambargo yolu keser")
	denetle(T.ambargo_degistir(2) != "", "ferman hemen geri alınmaz")
	K.saat += 24.0 * 6
	denetle(T.ambargo_degistir(2) == "" and K.akis_acik(benim, onun), "ambargo kalkar")
	K.statu = "bagimsiz"
	K.oyuncu_krallik = -1

func _imtiyaz() -> void:
	K.ticaret = {}
	K.altin = 20000
	for k in 8:
		K.iliski[k] = 20
	var l := _sehirler().filter(func(x): return x["krallik"] != 8).slice(0, 4)
	var a := K.altin
	denetle(T.imtiyaz_al(l[0], "sarap") == "" and K.altin < a and T.gunluk_gelir() > 0, "imtiyaz gelir getirir: %d/gün, bedel %d" % [T.gunluk_gelir(), a - K.altin])
	var tek := T.imtiyaz_geliri(l[0]["ad"])
	denetle(tek * T.IMTIYAZ_GUN < (a - K.altin) * 2.2, "imtiyaz bedava para değil: %d/%d" % [tek * T.IMTIYAZ_GUN, a - K.altin])
	denetle(T.imtiyaz_al(l[0], "bira") != "", "şehirde tek imtiyaz")
	T.imtiyaz_al(l[1], "sarap")
	T.imtiyaz_al(l[2], "sarap")
	denetle(T.tekel_derecesi("sarap") == 3 and T.imtiyaz_geliri(l[0]["ad"]) > tek, "üç şehir tekel kurar")
	denetle(T.imtiyaz_al(l[3], "sarap") != "", "imtiyaz sınırı")
	for y in l:
		for m in K.MALLAR:
			if K.satis_fiyati(y, m) > K.alis_fiyati(y, m):
				denetle(false, "imtiyazda al-sat döngüsü: %s %s" % [y["ad"], m])
	K.saat += 24.0 * (T.IMTIYAZ_GUN + 1)
	T._imtiyaz_gunu()
	denetle(T.durum()["imtiyaz"].is_empty(), "imtiyaz süresi biter")

func _rota() -> void:
	K.ticaret = {}
	for y in _sehirler():
		y["kesif_gunu"] = 1
		K.pazar_hazirla(y)
	K.saat = floorf(K.saat / 72.0) * 72.0 + 72.0 + 1.0
	while K.gun() % 3 != 0:
		K.saat += 24.0
	T.ornekle()
	var y: Dictionary = _sehirler()[0]
	var r := T.rotalar(y, 5)
	denetle(r.size() == 5 and r.all(func(x): return x["kar"] > 0 and K.MALLAR.has(x["mal"])), "beş kârlı rota")
	var z: Dictionary = K.yerlesim_bul(r[0]["yer"])
	denetle(absi(K.satis_fiyati(z, r[0]["mal"]) - r[0]["al"] - r[0]["kar"]) <= maxi(8, int(r[0]["kar"] * 0.3)), "önerilen kâr gerçeğe yakın")
	# Kervan rotada kalır
	K.altin = 9000
	denetle(K.kervan_kur(y) == "", "kervan")
	var k: Dictionary = K.kervanlar()[-1]
	var es: Dictionary = _sehirler().filter(func(x): return x != y and (x["konum"] as Vector2).distance_to(y["konum"]) < 110.0 and not K.oyuncuya_dusman(x["krallik"]))[0]
	denetle(T.rota_ver(k, y["ad"], y["ad"]) != "" and T.rota_ver(k, y["ad"], es["ad"]) == "", "rota verilir")
	var gidilen := {}
	for i in 12:
		K.kervan_ticaret(k)
		if k.has("hedef_yer"):
			gidilen[k["hedef_yer"]] = true
			k["konum"] = K.yerlesim_bul(k["hedef_yer"])["konum"]
	denetle(gidilen.size() == 2 and gidilen.has(y["ad"]) and gidilen.has(es["ad"]), "kervan iki uç arasında çalışır: %s" % str(gidilen.keys()))
	k.erase("rota")

func _uzun() -> void:
	# Yüz gün: fiyatlar sınırlı, stok bozulmaz, gün süresi makul
	var bas := Time.get_ticks_usec()
	for i in 100:
		K.saat += 24.0
		K._pazar_gunu()
	var ms := (Time.get_ticks_usec() - bas) / 100000.0
	print("  pazar günü %.2f ms" % ms)
	var bozuk := 0
	for y in K.yerlesimler:
		if y.has("stok"):
			for m in K.MALLAR:
				var o: float = K.fiyat(y, m) / float(K.MALLAR[m][1])
				if not is_finite(o) or o < 0.55 or o > 3.7 or float(y["stok"].get(m, 0.0)) < 0.0:
					bozuk += 1
	denetle(bozuk == 0, "yüz günde bozuk fiyat yok: %d" % bozuk)

func _kayit() -> void:
	T.durum()["yasak"][2] = 5
	T.durum()["imtiyaz"]["Aldrenhal"] = {"mal": "ipek", "bitis": K.gun() + 5}
	var n: int = T.durum()["gecmis"].size()
	denetle(K.kaydet() and K.yukle(YUVA) and T.durum()["yasak"].has(2) and T.durum()["gecmis"].size() == n and T.durum()["imtiyaz"].has("Aldrenhal"), "kayda geçer")
	K.ticaret = {"gecmis": {"x": [1, PackedByteArray([1])]}, "talep": {"y": {"mal": "yok"}}, "yasak": {"a": 1, 99: 2}, "imtiyaz": 4}
	denetle(K.kaydet() and K.yukle(YUVA) and T.durum()["gecmis"].is_empty() and T.durum()["yasak"].is_empty(), "bozuk kayıt ayıklanır")
	K.ticaret = {}
	denetle(K.kaydet() and K.yukle(YUVA), "eski kayıt açılır")

func _arayuz() -> void:
	var y: Dictionary = _sehirler()[0]
	K.iliski[y["krallik"]] = 20
	K.altin = 9000
	for i in 9:
		K.saat += 24.0
		T.ornekle()
	var e := HaritaArayuz.new()
	add_child(e)
	var bas := func(ad: String) -> bool:
		for b in e._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with(ad) and not b.disabled:
				b.pressed.emit()
				return true
		return false
	e._pazar_penceresi(y)
	denetle(bas.call("Rotalar") and bas.call("Geri"), "rota penceresi")
	e._mal_penceresi(y, "sarap", 0)
	denetle(bas.call("İmtiyaz al") and T.durum()["imtiyaz"].has(y["ad"]), "imtiyaz düğmesi")
	T.durum()["yasak"][int(y["krallik"])] = K.gun()
	e._pazar_penceresi(y)
	denetle(bas.call("Kefaret") and T.pazar_engeli(y) == "", "ambargo penceresi")
	e._kervan_rotasi(K.kervanlar()[0], e._pencere_kapat)
	denetle(e.pencere_acik(), "kervan rotası penceresi")
	e._krallik_gorusme(1, {})
	e.free()
