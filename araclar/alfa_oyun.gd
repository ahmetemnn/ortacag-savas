extends "res://araclar/dunya_sim.gd"
## 0.90: oyunu gerçek kurallarla oynayan bot. Yeni oyundan krallığa ve zafere akışı ölçer; hile yapmaz.
## Kullanım: alfa_oyun.tscn -- gun=400 t=1 bas=0 (bas: 0 lord, 1 paralı, 2 tüccar, 3 haydut)
const BAS := ["lord", "parali", "tuccar", "haydut"]
var taslar := {}  # kilometre taşı -> gün
var sayac := {"savas": 0, "zafer": 0, "yenilgi": 0, "kusatma": 0, "fetih": 0}

func _tas(ad: String) -> void:
	if not taslar.has(ad):
		taslar[ad] = K.gun()
		print("TAŞ g=%d %s · altın %d ün %d asker %d/%d" % [K.gun(), ad, K.altin, K.un, K.toplam(K.oyuncu()["birlik"]), K.ordu_siniri()])

func _kos() -> void:
	var a := {"gun": 300, "t": 1, "bas": 0}
	for x in OS.get_cmdline_user_args():
		if x.contains("="):
			a[x.get_slice("=", 0)] = float(x.get_slice("=", 1))
	K.yuva = 902100 + int(a["bas"]) * 10 + int(a["t"])
	seed(int(a["t"]))
	K.yeni_oyun(BAS[int(a["bas"])], 0 if int(a["bas"]) == 0 else -1, false)
	seed(int(a["t"]))
	h = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	h._arayuz.set_process(false)
	await get_tree().process_frame
	await oyna(int(a["gun"]))
	print("ALFA bas=%s t=%d g=%d statu=%s altin=%d un=%d asker=%d yer=%d zafer=%s sayac=%s taslar=%s hata=%s" % [BAS[int(a["bas"])], int(a["t"]), K.gun(), K.statu, K.altin, K.un, K.toplam(K.oyuncu()["birlik"]),
		K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size(), K.zafer.get("kazanildi", {}), sayac, taslar, hatalar])
	K.kayit_sil(K.yuva)
	get_tree().quit(1 if not hatalar.is_empty() else 0)

func oyna(gunler: int) -> void:
	var bitis: int = K.gun() + gunler
	var son_gun := -1
	while K.gun() < bitis:
		_karar()
		_saat(1.0)
		if K.gun() != son_gun:
			son_gun = K.gun()
			_gun_isi()
			_denetle()
			if son_gun % 10 == 0:
				await get_tree().process_frame

func _saat(dt: float) -> void:
	K.saat_ekle(dt)
	var o: Dictionary = K.oyuncu()
	if not o["yol"].is_empty():
		h._yuru(o, K.hiz(o) * dt)
	for d in K.ordular.duplicate():
		if d["tur"] != "oyuncu":
			h._yz(d, dt, true)
	h._carpismalar()
	if h._arayuz.pencere_acik():
		_pencere()

## Karşılaşma penceresi açıldıysa: güçlüysek savaş, değilse kaç. Öteki pencereler kapanır.
func _pencere() -> void:
	var en := {}
	var o: Dictionary = K.oyuncu()
	for d in K.ordular:
		if d["tur"] != "oyuncu" and d.get("durum", "") != "yenik" and K.dusman_mi(o, d) and (d["konum"] as Vector2).distance_to(o["konum"]) < 3.0:
			en = d
			break
	h._arayuz._pencere_kapat()
	if not en.is_empty() and float(o["kacis"]) <= K.saat:
		_savas(en)

func _savas(d: Dictionary) -> void:
	if K.guc(K.oyuncu()) < K.guc(d) * 1.05:
		h.savas_sec(d, "kac")
		h._arayuz._pencere_kapat()
		return
	var y: int = sayac["savas"]
	sayac["savas"] = y + 1
	var once: int = K.zafer.get("lord", 0)
	var id: int = d["id"]
	h.savas_sec(d, "otomatik")
	h._arayuz._pencere_kapat()
	var kaldi: Dictionary = K.ordu_bul(id)
	if kaldi.is_empty() or kaldi.get("durum", "") == "yenik" or int(K.zafer.get("lord", 0)) > once:
		sayac["zafer"] += 1
		_tas("ilk zafer")
	else:
		sayac["yenilgi"] += 1

func _git(p: Vector2) -> bool:
	var o: Dictionary = K.oyuncu()
	if (o["konum"] as Vector2).distance_to(p) < 3.0:
		return true
	if o["yol"].is_empty() or (o["yol"][o["yol"].size() - 1] as Vector2).distance_to(p) > 3.0:
		o["yol"] = K.yol_bul(o["konum"], p)
	return false

func _yakin(l: Array, uygun: Callable) -> Dictionary:
	var en := {}
	var en_d := INF
	for y in l:
		var d: float = (y["konum"] as Vector2).distance_squared_to(K.oyuncu()["konum"])
		if d < en_d and uygun.call(y):
			en = y
			en_d = d
	return en

func _karar() -> void:
	var o: Dictionary = K.oyuncu()
	var n: int = K.toplam(o["birlik"])
	if K.Kusatma.etkin():
		_kusatma()
		return
	# Azık ve asker
	var acik := func(y): return not K.oyuncuya_dusman(K.yer_krallik(y)) and K.Kanun.kapi_engeli(y) == "" or (K.statu == "haydut" and y["tur"] == "koy")
	if K.yiyecek_gunu() < 3 and K.altin > 20:
		var y := _yakin(K.yerlesimler, acik)
		if not y.is_empty() and _git(y["konum"]):
			K.yiyecek_al(y, 8 if K.altin > K.yiyecek_fiyati(y, 8) * 2 else 3)
		return
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:  # tecrübe birikti: önce terfi
		for k in 2:
			if K.altin > 500 and K.yukseltilebilir(o, t, k):
				K.yukselt(o, t, k)
	if n < K.ordu_siniri() * 0.85 and _hedef_pazar == "" and K.altin > 60 and K.altin > (K.gunluk_maas() - K.gunluk_gelir()) * 12 + (300 if n >= 15 else 0):
		var y := _yakin(K.yerlesimler, func(v): return acik.call(v) and K.toplam(v.get("gonullu", {})) >= 3)
		if not y.is_empty():
			if _git(y["konum"]):
				for t in ["suvari", "piyade", "okcu", "atli_okcu"]:
					while K.toplam(o["birlik"]) < K.ordu_siniri() and K.altin > K.gonullu_fiyat(y, t) + maxi(40, (K.gunluk_maas() - K.gunluk_gelir()) * 10) and K.asker_al(y, t) == "":
						pass
				if K.toplam(y.get("gonullu", {})) >= 3:
					y["_bot"] = K.gun()  # parası yetmedi: bugün yeniden deneme
			if int(y.get("_bot", -1)) != K.gun():
				return
	if _hedef_pazar == "" and (n >= 20 or K.statu == "haydut"):
		# Kuşatma
		if n >= 35:
			var g: float = K.guc(o)
			var hedef := _yakin(K.yerlesimler, func(v): return K.kusatilabilir(v) and (v["konum"] as Vector2).distance_to(o["konum"]) < 90.0 and K.guc(K.garnizon_ordusu(v)) * K.sur_carpani(v) < g * 0.8)
			if not hedef.is_empty() and (K.statu != "bagimsiz" or K.un >= K.KRALLIK_UN):
				if _git(K.kapi_onu(hedef)) or (o["konum"] as Vector2).distance_to(hedef["konum"]) < K.Kusatma.MESAFE - 1.0:
					o["yol"] = PackedVector2Array()
					if K.Kusatma.kur(hedef) == "":
						sayac["kusatma"] += 1
				return
		# Av
		var av := _yakin(K.ordular, func(d): return d["tur"] in ["haydut", "lord"] and d.get("durum", "") != "yenik" and not d.get("esir", false) and K.dusman_mi(o, d) and K.guc(d) * 1.25 < K.guc(o) and (d["konum"] as Vector2).distance_to(o["konum"]) < 80.0)
		if not av.is_empty():
			if _git(av["konum"]) and float(o["kacis"]) <= K.saat:
				_savas(av)
			return
	if _haydut() if K.statu == "haydut" else _ticaret():
		return
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		for k in 2:
			if K.altin > 400 and K.yukseltilebilir(o, t, k):
				K.yukselt(o, t, k)
	# Boşta: rastgele dost yere git
	if o["yol"].is_empty():
		var l: Array = K.yerlesimler.filter(func(v): return (v["konum"] as Vector2).distance_to(o["konum"]) < 70.0)
		if not l.is_empty():
			_git(l[randi() % l.size()]["konum"])

var _hedef_pazar := ""
var _ticaret_kari := 0

## Şehirler arası mal taşır; ordu zayıf ya da kese boşken asıl geçim yolu. true: ticaretle meşgul.
func _ticaret() -> bool:
	if K.statu == "haydut" or (K.altin > 1500 and _hedef_pazar == ""):
		return false
	var o: Dictionary = K.oyuncu()
	var acik := func(v): return v["tur"] == "sehir" and not K.oyuncuya_dusman(K.yer_krallik(v)) and K.Ticaret.pazar_engeli(v) == ""
	if _hedef_pazar != "":
		var h_: Dictionary = K.yerlesim_bul(_hedef_pazar)
		if not acik.call(h_):
			_hedef_pazar = ""
			return false
		if not _git(h_["konum"]):
			return true
		K.kesfet(h_)
		_esya_sat(h_)
		var once: int = K.altin
		for m in K.yuk(o).keys():
			while int(K.yuk(o).get(m, 0)) > 0 and K.satis_fiyati(h_, m) > int(K.MALLAR[m][1]) * 0.6 and K.mal_sat(h_, m) == "":
				pass
		_ticaret_kari += K.altin - once
		_hedef_pazar = ""
		return true  # yeni karar: önce asker, av ve terfi
	var y := _yakin(K.yerlesimler, acik)
	if y.is_empty() or (K.altin < 60 and K.envanter.is_empty()):
		return false
	if not _git(y["konum"]):
		return true
	K.kesfet(y)
	_esya_sat(y)
	if K.altin < 60:
		return false
	var l: Array = K.Ticaret.rotalar(y)
	if l.is_empty():  # başka pazar tanımıyor: en yakın ikinci şehri keşfet
		var z := _yakin(K.yerlesimler, func(v): return acik.call(v) and v["ad"] != y["ad"] and not v.has("kesif_gunu"))
		if z.is_empty():
			return false
		_hedef_pazar = z["ad"]
		return true
	var kese: int = int(K.altin * 0.7)
	for r in l:
		if r["yer"] != l[0]["yer"]:
			continue
		while kese >= K.alis_fiyati(y, r["mal"]) and K.alis_fiyati(y, r["mal"]) < r["al"] + r["kar"] * 0.6:
			var f: int = K.alis_fiyati(y, r["mal"])
			if K.mal_al(y, r["mal"]) != "":
				break
			kese -= f
			_ticaret_kari -= f
	_hedef_pazar = l[0]["yer"]
	return true

## Ganimet eşyası şehirde satılır
func _esya_sat(y: Dictionary) -> void:
	for id in K.envanter.keys():
		while int(K.envanter.get(id, 0)) > 0 and K.esya_sat(y, id) == "":
			pass

## Haydut geçimi: kamptan adam, köyden haraç
func _haydut() -> bool:
	var o: Dictionary = K.oyuncu()
	var N := K.Kanun
	if K.toplam(o["birlik"]) < 8 and N.yandas_engeli() == "":
		var kamp := _yakin(K.Kesif.yasayan_kamplar(), func(_k): return true)
		if not kamp.is_empty() and _git(kamp["konum"]):
			N.yandas_al()
		return not kamp.is_empty()
	if K.altin < 500 and K.toplam(o["birlik"]) >= 6:
		var y := _yakin(K.yerlesimler, func(v): return v["tur"] == "koy" and N.koy_engeli(v) == "" and N.harac_sansi(v) > 0.2)
		if not y.is_empty():
			if _git(y["konum"]):
				N.harac_iste(y)
			return true
	return false

func _kusatma() -> void:
	var y: Dictionary = K.Kusatma.yeri()
	if not K.Kusatma.ilerle(1.0):
		return
	K.kusatma["haber"] = ""
	if K.Kusatma.hucum_engeli(y) != "" or K.saat - float(K.kusatma["basla"]) < 24.0:
		return
	var g: float = K.guc(K.garnizon_ordusu(y)) * K.sur_carpani(y)
	if K.guc(K.oyuncu()) < g * 1.05:
		if K.saat - float(K.kusatma["basla"]) > 24.0 * 12:
			K.Kusatma.kaldir("Vazgeçildi")
		return
	h.kusatma_sec(y, "otomatik")
	h._arayuz._pencere_kapat()
	if y["sahip"] == "Sen":
		sayac["fetih"] += 1
		_tas("ilk toprak")

## Günde bir: diplomasi, taht, eyalet, imparatorluk
func _gun_isi() -> void:
	# Oyunda çeteler kare başına şansla çıkar; saatlik adımda günde bir tamamlanır (dunya_sim ile aynı)
	var cete: int = K.ordular.filter(func(x): return x["tur"] == "haydut" and not x.has("gizli_kamp") and not x.has("ayaklanma") and not x.has("sabit") and not x.has("avci")).size()
	for i in mini(4, K.Kesif.cete_hedefi() - cete):
		K._haydut_cikar()
	if K.statu == "kral":
		_tas("krallık")
		var T := K.Yonetim
		if not T.durum()["kuruldu"]:
			var a: Array = T.baskent_adaylari()
			if not a.is_empty() and T.kur("Bot Krallığı", a[0]["ad"], "feodal") == "":
				_tas("taht")
		elif int(T.durum()["tac"]) == 0 and K.altin > T.TAC_BEDELI + 300 and not K.Kusatma.etkin():
			var b: Dictionary = K.yerlesim_bul(T.durum()["baskent"])
			if not b.is_empty() and _git(b["konum"]) and T.tac_giy() == "":
				_tas("taç")
		var I := K.Imparatorluk
		for e in I.N:
			if K.altin > 900 and I.kur(e) == "":
				_tas("eyalet")
		for e in I.eyaletler():
			var l: Array = I.adaylar()
			if I.eyalet(e)["vali"] == "" and not l.is_empty():
				I.vali_ata(e, l[0])
			if int(I.eyalet(e)["talep"]) > 0 and I.ihsan_dagit(e) != "":
				I.ozerklik_ver(e)
		if I.ilan_et() == "":
			_tas("imparatorluk")
		if K.savaslar.filter(func(s): return s[0] == K.OYUNCU_K or s[1] == K.OYUNCU_K).is_empty() and K.gun() % 10 == 0 and K.toplam(K.oyuncu()["birlik"]) > 40:
			var l: Array = range(8).filter(func(k): return K.yasiyor(k))
			l.sort_custom(func(x, z): return K.krallik_gucu(x) < K.krallik_gucu(z))
			K.savas_ilan_et(l[0])
	elif K.statu == "bagimsiz":
		if K.un < K.VASAL_UN and K.altin < 600:  # parasız başlangıç: kılıcını kiraya verir
			for k in 8:
				if K.yasiyor(k) and K.krallik_savasta(k) and K.parali_ol(k) == "":
					_tas("paralı asker")
					break
		if K.un >= K.VASAL_UN and K.gun() % 5 == 0:
			for k in 8:
				if K.yasiyor(k) and K.vasal_ol(k) == "":
					_tas("vasal")
					break
		if K.statu == "bagimsiz" and K.un >= K.KRALLIK_UN and K.kisisel_dusman.is_empty() and K.toplam(K.oyuncu()["birlik"]) >= 35:
			var y := _yakin(K.yerlesimler, func(v): return v["tur"] == "kale" and K.yer_krallik(v) >= 0)
			if not y.is_empty():
				K.savas_ilan_et(K.yer_krallik(y))
	elif K.statu == "parali":
		if K.un >= K.VASAL_UN and K.vasal_ol(K.oyuncu_krallik) == "":
			_tas("vasal")
	elif K.statu == "vasal":
		if K.yerlesimler.filter(func(y): return y["sahip"] == "Sen").size() >= 4 and K.un >= 150:
			if K.tac_engeli() == "":
				K.ayril()
	if K.gun() % 25 == 0:
		var l := []
		for d in K.ordular:
			if d["tur"] != "oyuncu" and d.get("durum", "") != "yenik" and K.dusman_mi(K.oyuncu(), d) and not d.has("sabit"):
				l.append("%s%d/%.0f@%d" % [String(d["tur"]).left(1), K.toplam(d["birlik"]), K.guc(d), (d["konum"] as Vector2).distance_to(K.oyuncu()["konum"])])
		l.sort()
		print("RAKİP ", K.gun(), " ben ", K.toplam(K.oyuncu()["birlik"]), "/%.0f " % K.guc(K.oyuncu()), l.slice(0, 16))
	for d in K.ordular:
		var p: Vector2 = d["konum"]
		if absf(p.x) > K.YARI.x or absf(p.y) > K.YARI.y:
			print("DIŞ ", K.gun(), " ", d["ad"], " ", d["tur"], " ", d.get("durum"), " ", p, " yol ", d["yol"].slice(0, 2), " anahtar ", d.keys())
	if K.gun() % 10 == 0:
		var o: Dictionary = K.oyuncu()
		print("GÜN %d %s altın %d gelir %d maaş %d yemek %d asker %d güç %.0f ün %d moral %.0f ticaret %d sayaç %s" % [K.gun(), K.statu, K.altin, K.gunluk_gelir(), K.gunluk_maas(), K.yiyecek_gunu(), K.toplam(o["birlik"]), K.guc(o), K.un, K.moral, _ticaret_kari, sayac])
	for z in K.zafer.get("kazanildi", {}):
		_tas("zafer: " + z)
