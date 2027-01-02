extends Node
## 0.77: kırılır sur parçaları, köşe kulesi, sokak yolu, iç kapı, son savunma, sur hasarı ve onarımı.
const YUVA := 902077
const Ku := preload("res://kod/kampanya/kusatma.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	var y := _kampanya()
	await _sahne(y)
	K.kayit_sil(YUVA)
	print("SUR · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _kampanya() -> Dictionary:
	K.yeni_oyun("lord", 0, false)
	seed(77)
	K.savaslar = [[0, 1, 1, 0, 0]]
	var o: Dictionary = K.oyuncu()
	o["birlik"] = {"piyade": 34, "okcu": 8, "suvari": 0, "atli_okcu": 0}
	K.kademe_esitle(o)
	K.altin = 5000
	var y: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == "sehir" and K.yer_krallik(q) == 1)[0]
	var c0: float = K.Yapi.sur_carpani(y)
	Ku.hasar_ver(y, 0.5)
	denetle(K.Yapi.sur_carpani(y) < c0 - 0.15 and K.Yapi.sur_carpani(y) >= 1.0, "yıkık sur zayıf")
	Ku.hasar_ver(y, 0.2)
	denetle(is_equal_approx(Ku.sur_hasar(y), 0.6), "hasar birikir")
	for i in 3:
		Ku.onarim_gunu()
	denetle(Ku.sur_hasar(y) < 0.55, "sahibi onarır")
	Ku.abluka_tut(y)
	var h: float = Ku.sur_hasar(y)
	Ku.onarim_gunu()
	denetle(Ku.sur_hasar(y) == h, "kuşatma altında onarım yok")
	y.erase("abluka")
	y["sahip"] = "Sen"
	var p: int = K.altin
	var bedel := Ku.onarim_bedeli(y)
	denetle(Ku.onar(y) == "" and K.altin == p - bedel and Ku.onar(y) != "", "onarım parayla başlar")
	Ku.hasar_ver(y, 0.0001)
	denetle(not y.has("sur_onarim"), "yeni hasar yeni onarım ister")
	Ku.onar(y)
	h = Ku.sur_hasar(y)
	denetle(K.kaydet() and K.yukle() and is_equal_approx(Ku.sur_hasar(K.yerlesim_bul(y["ad"])), h), "kayıt")
	y = K.yerlesim_bul(y["ad"])
	for i in 9:
		Ku.onarim_gunu()
	denetle(not y.has("sur_hasar") and not y.has("sur_onarim"), "onarım biter")
	y["sur_hasar"] = NAN
	y["sur_onarim"] = 4
	Ku.abluka_dogrula(y)
	denetle(y["sur_hasar"] == 0.0 and not y.has("sur_onarim"), "bozuk hasar kaydı")
	y.erase("sur_hasar")
	y["sahip"] = "X"
	K.oyuncu()["konum"] = y["konum"]
	K.oyuncu()["yol"] = PackedVector2Array()
	Ku.kur(y)
	K.kusatma["isler"]["merdiven"] = 100.0
	K.kusatma["arac"] = {"agir": 1}
	return y

## Yalnız iç avludakiler kalmışken merdivenle şehre giriş ve savaşın bitmesi
func _merdiven_kosusu(y: Dictionary) -> void:
	y.erase("sur_hasar")
	var k: Dictionary = K.kusatma_kurulumu(y)
	k["araclar"] = {"koc": 0, "sur": 0, "hasar": 0.0}
	K.bekleyen_savas = {"yerlesim": y["ad"], "kurulum": k}
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await _bekle(3)
	var s := Savas.ornek
	s.evre = Savas.Evre.SAVAS
	for b in s.muttefik_birlikleri:
		b.emir = Birlik.Emir.SALDIR
	var kacak: Savasci = null
	for x in Savasci.hepsi.duplicate():
		if x.takim == 0:
			x.azami_can = 1e5
			x.can = 1e5
			x.moral = 1e5
		elif Dunya.taraf(x.govde.global_position) != 3:
			if kacak == null and x.govde is Asker:
				kacak = x
				x.govde.global_position = Vector3(-0.4, 0.1, -26.2)
				x.moral = 0.0
				x.kaciyor = true
			else:
				x.darbe_al(null, 9999.0)
	Engine.time_scale = 5.0
	Engine.physics_ticks_per_second = 300
	Engine.max_physics_steps_per_frame = 30
	for i in 60 * 110:
		await get_tree().physics_frame
		if s.bitti():
			break
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	var ic := Savasci.hepsi.filter(func(x): return x.takim == 0 and x.savasiyor() and Dunya.taraf(x.govde.global_position) >= 2).size()
	denetle(s.bitti() and s.kazandi, "yalnız merdivenle savaş biter (içeride %d, iç kapı %.0f)" % [ic, Dunya.ic_kapi_can])
	sahne.free()

func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _isin(a: Vector3, b: Vector3) -> bool:
	return not Savas.ornek.oyuncu.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b)).is_empty()

func _sahne(y: Dictionary) -> void:
	K.bekleyen_savas = {"yerlesim": y["ad"], "kurulum": K.kusatma_kurulumu(y)}
	K.aktif = true
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await _bekle(3)
	var s := Savas.ornek
	var d: Dunya = sahne.find_children("*", "Dunya", true, false)[0] if not sahne.find_children("*", "Dunya", true, false).is_empty() else KusatmaAraci.hepsi[0].get_parent()
	var dis: MeshInstance3D = Dunya._kapi.get_node("MeseKanatlar")
	var ic: MeshInstance3D = Dunya._ic_kapi.get_node("MeseKanatlar")
	denetle(dis.mesh == ic.mesh and dis.scale.is_equal_approx(Vector3.ONE) and ic.scale.is_equal_approx(Vector3(1, 1.2, 0.8)), "meşe kanatlar tek ağı iki ayrı kapı ölçüsünde kullanır")
	denetle(Dunya.ic_duzen and not Dunya.ic_kapi_kirik and Dunya.taraf(Vector3(0, 0, -52)) == 3 and Dunya.taraf(Vector3(0, 0, -34)) == 2, "iç düzen")
	denetle(absf(d.yukseklik(0, -58)) < 0.01 and absf(d.yukseklik(30, -40)) < 0.01, "şehrin zemini düz")
	var ik: Array = s.dusman_birlikleri.filter(func(b): return b.has_meta("ickale"))
	denetle(ik.size() == 1 and ik[0].uyeler.all(func(u): return Dunya.taraf(u.global_position) == 3), "son savunma iç avluda")
	denetle(s.dusman_canli <= int(K.toplam(K.garnizon(y))), "asker sayısı artmaz")
	denetle(_isin(Vector3(18, 1, -20), Vector3(18, 1, -34)) and _isin(Vector3(-18, 1, -20), Vector3(-18, 1, -34)) and _isin(Vector3(0, 1, -40), Vector3(0, 1, -50)), "surlar ve iç kapı kapalı")
	s.evre = Savas.Evre.SAVAS
	for x in Savasci.hepsi:
		x.azami_can = 1e6
		x.can = 1e6
		x.moral = 1e6
	ik[0].uyeler[0].savasci.moral = 3.0
	s._moral_tik()
	denetle(ik[0].uyeler[0].savasci.moral > 80.0 and not ik[0].uyeler[0].savasci.kaciyor, "kapı dururken son savunma kaçmaz")
	# Ağır mancınık sırayla iki sur parçasını ve kuleleri yıkar
	var ag: KusatmaAraci = KusatmaAraci.hepsi.filter(func(a): return a.tur == "agir")[0]
	var sur: KusatmaAraci = KusatmaAraci.hepsi.filter(func(a): return a.tur == "sur")[0]
	for i in 4:
		for v in 3:
			ag.ekip = 2
			ag._agir_tik(5.0)
	await _bekle(3)
	denetle(Dunya.gedikler == [18.0, -18.0] and Dunya.gedik, "iki gedik %s" % [Dunya.gedikler])
	denetle(Dunya.yikilan_kule == 2 and sur.bitti and ag.bitti, "kuleler çöker, balista susar")
	denetle(not _isin(Vector3(18, 1, -20), Vector3(18, 1, -34)) and not _isin(Vector3(-18, 1, -20), Vector3(-18, 1, -34)), "gediklerden geçilir")
	denetle(_isin(Vector3(24, 3, -20), Vector3(24, 3, -34)), "yıkıntı geçit vermez")
	denetle(Dunya.gedik_seridi(Vector3(-15, 0, -20)) == -18.0 and Dunya.gedik_seridi(Vector3(12, 0, -20)) == 18.0 and Dunya.gedik_seridi(Vector3(0, 0, -20)) == INF, "gedik şeritleri")
	denetle(Dunya.taraf(Vector3(0.4, 0, -26.2)) == 2, "kapalı kapının kemeri içeriden sayılır")
	# Merdiven: rampadaki düz çıkar, altına düşen dışarı çıkar
	var gd: Array = Dunya.gedikler.duplicate()
	Dunya.gedikler.clear()
	Dunya.gedik = false
	denetle(Dunya.kusatma_yolu(Vector3(33.3, 3.4, -22.8), Vector3(0, 0, -52)).z < -0.9, "rampada düz çıkılır")
	var alt := Vector3(33.2, 0, -23.5)
	for i in 120:
		alt += Dunya.kusatma_yolu(alt, Vector3(0, 0, -52)) * 0.1
		if alt.z > -18.6 and absf(alt.x - 33.0) < 1.0:
			break
	denetle(alt.z > -18.6, "rampa altından çıkılır %s" % alt)
	Dunya.gedikler = gd
	Dunya.gedik = true
	# Dışarıdan iç avluya yol: dış nokta → gedik → sokak → iç kapı
	for bas in [Vector3(18, 0, -15), Vector3(-19, 0, -14), Vector3(30, 0, -33), Vector3(-12, 0, -31)]:
		var p: Vector3 = bas
		for i in 900:
			p += Dunya.kusatma_yolu(p, Vector3(3, 0, -54)) * 0.1
		denetle(absf(p.x) < 2.6 and p.z < Dunya.IC_Z + 3.0 and p.z > Dunya.IC_Z, "yol iç kapıya çıkar %s → %s" % [bas, p])
	# Gerçek asker iç kapıya yürür ve kapıyı kırar
	var bizim: Array = Savasci.hepsi.filter(func(x): return x.takim == 0 and x.savasiyor() and x != s.oyuncu.savasci and x.govde is Asker)
	for b in s.muttefik_birlikleri:
		b.emir = Birlik.Emir.SALDIR
	for x in Savasci.hepsi:
		if x.takim == 1 and Dunya.taraf(x.govde.global_position) != 3:
			x.can = 0.5
			x.darbe_al(null, 9.0)
	for i in bizim.size():
		bizim[i].govde.global_position = Vector3(14.0 + (i % 5) * 1.2, 0.1, -32.0 - (i / 5) * 1.1)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	for i in 60 * 45:
		await get_tree().physics_frame
		if Dunya.ic_kapi_kirik:
			break
	denetle(Dunya.ic_kapi_kirik, "askerler iç kapıyı kırar (can %.0f)" % Dunya.ic_kapi_can)
	await _bekle(2)
	denetle(not is_instance_valid(ic), "iç kapı kırılınca görseli de kalkar")
	var girdi := false
	for i in 60 * 25:
		await get_tree().physics_frame
		if bizim.any(func(x): return is_instance_valid(x) and x.savasiyor() and Dunya.taraf(x.govde.global_position) == 3):
			girdi = true
			break
	denetle(girdi, "iç avluya girilir")
	s._dusman_komutani()
	denetle(ik[0].emir == Birlik.Emir.SALDIR, "son savunma karşı koyar")
	denetle(is_equal_approx(Dunya.sur_hasari(), 0.75 + (0.1 if Dunya.kapi_kirik else 0.0)), "savaş hasarı %.2f" % Dunya.sur_hasari())
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	# Kampanyaya yazılır; ikinci hücum açık gedikle başlar
	K.savas_sonucu(false, 0.1, 0.1)
	denetle(Ku.sur_hasar(y) > 0.7, "hasar kampanyada kalır")
	sahne.free()
	Ku.kur(y)
	K.oyuncu()["konum"] = y["konum"]
	Ku.kur(y)
	K.bekleyen_savas = {"yerlesim": y["ad"], "kurulum": K.kusatma_kurulumu(y)}
	sahne = preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await _bekle(3)
	denetle(Dunya.gedikler == [18.0, -18.0] and is_equal_approx(Dunya.sur_hasari(), 0.0) and not _isin(Vector3(18, 1, -20), Vector3(18, 1, -34)), "onarılmamış gedik açık başlar")
	sahne.free()
	await _merdiven_kosusu(y)
	Dunya.araclar = {}
	Dunya.ic_duzen = false
	Dunya.kusatma = ""
	K.bekleyen_savas = {}
	await get_tree().process_frame
