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
	if n < K.ordu_siniri() * 0.85 and K.altin > 60 and K.altin > K.gunluk_maas() * 3:
		var y := _yakin(K.yerlesimler, func(v): return acik.call(v) and K.toplam(v.get("gonullu", {})) >= 3)
		if not y.is_empty():
			if _git(y["konum"]):
				for t in ["suvari", "piyade", "okcu", "atli_okcu"]:
					while K.toplam(o["birlik"]) < K.ordu_siniri() and K.altin > K.gonullu_fiyat(y, t) + K.gunluk_maas() * 2 and K.asker_al(y, t) == "":
						pass
				if K.toplam(y.get("gonullu", {})) >= 3:
					y["_bot"] = K.gun()  # parası yetmedi: bugün yeniden deneme
			if int(y.get("_bot", -1)) != K.gun():
				return
	for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
		for k in 2:
			if K.altin > 400 and K.yukseltilebilir(o, t, k):
				K.yukselt(o, t, k)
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
	var av := _yakin(K.ordular, func(d): return d["tur"] in ["haydut", "lord"] and d.get("durum", "") != "yenik" and not d.get("esir", false) and K.dusman_mi(o, d) and K.guc(d) * 1.25 < K.guc(o) and (d["konum"] as Vector2).distance_to(o["konum"]) < 60.0)
	if not av.is_empty():
		if _git(av["konum"]) and float(o["kacis"]) <= K.saat:
			_savas(av)
		return
	# Boşta: rastgele dost yere git
	if o["yol"].is_empty():
		var l: Array = K.yerlesimler.filter(func(v): return (v["konum"] as Vector2).distance_to(o["konum"]) < 70.0)
		if not l.is_empty():
			_git(l[randi() % l.size()]["konum"])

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
			K.ayril()
	for z in K.zafer.get("kazanildi", {}):
		_tas("zafer: " + z)
